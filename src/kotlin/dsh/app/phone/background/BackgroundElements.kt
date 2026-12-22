package dsh.app.phone.background

import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.PhonePolicies
import dsh.app.phone.SafetyRules
import dsh.app.phone.TargetInfo
import dsh.app.phone.WriteKind

/** Host decoding of the ordinary observation arrays. Foreground app identity alone is not node evidence. */
internal object BackgroundElements {
    const val TAP_OWNER_VERSION = 1
    const val DIALOG_TAP_OWNER_VERSION = 2
    const val APP_OWNER_VERSION = 1

    data class TapWindow(val area: BackgroundVisualObservation.Window, val version: Int)
    data class DialogLayer(val id: Int, val layer: Int, val packageName: String?)

    /** A top same-app dialog may offer a semantic click, never a pass-through coordinate tap. */
    fun ownsTopDialog(app: String, selected: Int, layers: List<DialogLayer>): Boolean {
        if (layers.size !in 2..8 || !PhonePolicies.knownPackage(app) ||
            layers.any { it.id < 0 || it.packageName != app } || layers.map { it.id }.toSet().size != layers.size)
            return false
        val top = layers.singleOrNull { it.id == selected } ?: return false
        return layers.none { it.id != selected && it.layer >= top.layer }
    }

    /** A platform-reported action name can distinguish calendar navigation from a nameless button. */
    fun ordinaryActionLabel(label: CharSequence?): String? =
        label?.toString()?.trim()?.takeIf { it.lowercase() in calendarNavigation }

    private val calendarNavigation = setOf("上个月", "下个月", "上一月", "下一月", "切换到上个月", "切换到下个月",
        "previous month", "next month", "go to previous month", "go to next month")

    private fun routineTapFlags(flags: Int): Boolean =
        flags and Proto.FLAG_CLICKABLE != 0 && flags and (Proto.FLAG_EDITABLE or Proto.FLAG_PASSWORD or
            Proto.FLAG_SECRET or Proto.FLAG_SENSITIVE) == 0

    fun canProveTapOwner(app: String?, window: BackgroundVisualObservation.Window?, nodePackage: String?,
                         nodeWindowId: Int?, flags: Int, bounds: ElementBounds): Boolean =
        routineTapFlags(flags) && canProveAppOwner(app, window, nodePackage, nodeWindowId, flags, bounds)

    fun canProveAppOwner(app: String?, window: BackgroundVisualObservation.Window?, nodePackage: String?,
                         nodeWindowId: Int?, flags: Int, bounds: ElementBounds): Boolean {
        // Numbered taps still dispatch through the existing touch path. Require a native clickable
        // node from the sole captured app window; never infer this from view IDs, text or pixels.
        if (window == null || window.id < 0 || !PhonePolicies.knownPackage(app) ||
            nodePackage != app || nodeWindowId != window.id || !appActionFlags(flags) ||
            bounds.left >= bounds.right || bounds.top >= bounds.bottom) return false
        val x = (bounds.left.toLong() + bounds.right) / 2
        val y = (bounds.top.toLong() + bounds.bottom) / 2
        return x >= window.left && x < window.right && y >= window.top && y < window.bottom
    }

    private fun appActionFlags(flags: Int): Boolean =
        flags and (Proto.FLAG_CLICKABLE or Proto.FLAG_LONGCLICK or Proto.FLAG_EDITABLE) != 0 &&
            flags and (Proto.FLAG_PASSWORD or Proto.FLAG_SECRET) == 0

    fun target(screenId: String, element: Element, tapOwner: PhoneAppIdentity?, appLabel: String?): TargetInfo {
        val proved = element.numberedTapOwner?.takeIf { it == tapOwner }
        return with(element) {
            TargetInfo(screenId, id, role, label, proved?.packageName ?: packageName,
                appLabel.takeIf { proved != null }, isPassword, isSecretField, isEditable,
                viewId = viewId, inputLabel = inputLabel, isSearchField = isSearchField)
        }
    }

    fun appTarget(screenId: String, element: Element, owner: PhoneAppIdentity?, appLabel: String?, kind: WriteKind): TargetInfo {
        val base = target(screenId, element, owner.takeIf { kind == WriteKind.TAP }, appLabel)
        if (owner == null || element.numberedAppOwner != owner || kind == WriteKind.TYPE && !element.isEditable) return base
        return base.copy(packageName = owner.packageName, appLabel = appLabel)
    }

    @Suppress("UNCHECKED_CAST")
    fun decode(value: (String) -> Any?, markNew: Boolean, previousLabels: Set<String>, hasNativeMetadata: Boolean,
               expected: PhoneAppIdentity? = null): List<Element> {
        val n = value(Proto.COUNT) as? Int ?: 0
        val role = (value(Proto.A_ROLE) as? Array<String?>) ?: return emptyList()
        val label = (value(Proto.A_LABEL) as? Array<String?>) ?: return emptyList()
        val viewIds = (value(Proto.A_VIEW_ID) as? Array<String?>)
        val inputLabels = (value(Proto.A_INPUT_LABEL) as? Array<String?>)
        val states = (value(Proto.A_STATES) as? Array<String?>) ?: arrayOfNulls(n)
        val flags = (value(Proto.A_FLAGS) as? IntArray) ?: IntArray(n)
        val region = (value(Proto.A_REGION) as? IntArray) ?: IntArray(n)
        val indent = (value(Proto.A_INDENT) as? IntArray) ?: IntArray(n)
        val bounds = (value(Proto.A_BOUNDS) as? IntArray)?.takeIf { it.size == n * 4 }
        val native = BackgroundTargetMatch.native(n, value)
        if (hasNativeMetadata && native == null) return emptyList()
        val tapVersion = (value(Proto.NUMBERED_TAP_OWNER_VERSION) as? Int)
            ?.takeIf { it == TAP_OWNER_VERSION || it == DIALOG_TAP_OWNER_VERSION }
        val capturedOwner = expected?.takeIf {
            native != null && flags.size == n && value(Proto.OK) == true &&
                PhonePolicies.knownPackage(it.packageName) &&
                TargetIdentity.receipt(it, value(Proto.TARGET_IDENTITY_VERSION), value(Proto.PKG), value(Proto.TARGET_UID))
        }
        val tapOwner = capturedOwner?.takeIf { tapVersion != null }
        val appOwner = capturedOwner?.takeIf { value(Proto.NUMBERED_APP_OWNER_VERSION) == APP_OWNER_VERSION }
        val out = ArrayList<Element>(n)
        for (i in 0 until n) {
            val lbl = label[i].orEmpty()
            val f = flags.getOrElse(i) { 0 }
            val nativeRow = native?.get(i)
            val owner = tapOwner?.takeIf {
                f and Proto.FLAG_NUMBERED_TAP_OWNED != 0 && routineTapFlags(f) && (nativeRow?.windowId ?: -1) >= 0 &&
                    (tapVersion != DIALOG_TAP_OWNER_VERSION || SafetyRules.namedTapTarget(lbl, viewIds?.getOrNull(i)))
            }
            out.add(
                Element(
                    id = i + 1,
                    role = role[i].orEmpty(),
                    label = lbl,
                    region = regionOf(region.getOrElse(i) { 1 }),
                    indent = indent.getOrElse(i) { 0 },
                    states = states[i]?.split('\u0001')?.filter { it.isNotEmpty() } ?: emptyList(),
                    sensitive = f and Proto.FLAG_SENSITIVE != 0,
                    isNew = markNew && lbl.isNotEmpty() && lbl !in previousLabels,
                    isPassword = f and Proto.FLAG_PASSWORD != 0,
                    isSecretField = f and Proto.FLAG_SECRET != 0,
                    isEditable = f and Proto.FLAG_EDITABLE != 0,
                    viewId = viewIds?.getOrNull(i),
                    isScrollable = f and Proto.FLAG_SCROLLABLE != 0,
                    bounds = bounds?.let { ElementBounds(it[i * 4], it[i * 4 + 1], it[i * 4 + 2], it[i * 4 + 3]) },
                    inputLabel = inputLabels?.getOrNull(i),
                    isSearchField = f and Proto.FLAG_SEARCH_FIELD != 0,
                    nativeWindowId = native?.get(i)?.windowId,
                    nativeBounds = native?.get(i)?.bounds,
                    nativeChecked = native?.get(i)?.checked,
                    nativeLabelHash = native?.get(i)?.labelHash,
                    nativeClassName = native?.get(i)?.className,
                    nativeIdentityCount = native?.get(i)?.identityCount,
                    nativeCaptureComplete = native?.get(i)?.complete == true,
                    numberedTapOwner = owner,
                    numberedTapOwnerVersion = tapVersion.takeIf { owner != null },
                    numberedAppOwner = appOwner?.takeIf {
                        f and Proto.FLAG_NUMBERED_APP_OWNED != 0 && appActionFlags(f) &&
                            nativeRow != null && nativeRow.windowId >= 0 && nativeRow.complete && nativeRow.identityCount == 1
                    },
                ),
            )
        }
        return out
    }

    private fun regionOf(code: Int): Region = when (code) {
        0 -> Region.TOP
        2 -> Region.BOTTOM
        else -> Region.MIDDLE
    }

}
