package dsh.app.phone.background

import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.PhonePolicies
import dsh.app.phone.TargetInfo

/** Host decoding of the ordinary observation arrays. Foreground app identity alone is not node evidence. */
internal object BackgroundElements {
    const val TAP_OWNER_VERSION = 1

    private fun routineTapFlags(flags: Int): Boolean =
        flags and Proto.FLAG_CLICKABLE != 0 && flags and (Proto.FLAG_EDITABLE or Proto.FLAG_PASSWORD or
            Proto.FLAG_SECRET or Proto.FLAG_SENSITIVE) == 0

    fun canProveTapOwner(app: String?, window: BackgroundVisualObservation.Window?, nodePackage: String?,
                         nodeWindowId: Int?, flags: Int, bounds: ElementBounds): Boolean {
        // Numbered taps still dispatch through the existing touch path. Require a native clickable
        // node from the sole captured app window; never infer this from view IDs, text or pixels.
        if (window == null || window.id < 0 || !PhonePolicies.knownPackage(app) ||
            nodePackage != app || nodeWindowId != window.id || !routineTapFlags(flags) ||
            bounds.left >= bounds.right || bounds.top >= bounds.bottom) return false
        val x = (bounds.left.toLong() + bounds.right) / 2
        val y = (bounds.top.toLong() + bounds.bottom) / 2
        return x >= window.left && x < window.right && y >= window.top && y < window.bottom
    }

    fun target(screenId: String, element: Element, tapOwner: PhoneAppIdentity?, appLabel: String?): TargetInfo {
        val proved = element.numberedTapOwner?.takeIf { it == tapOwner }
        return with(element) {
            TargetInfo(screenId, id, role, label, proved?.packageName ?: packageName,
                appLabel.takeIf { proved != null }, isPassword, isSecretField, isEditable,
                viewId = viewId, inputLabel = inputLabel, isSearchField = isSearchField)
        }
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
        val tapOwner = expected?.takeIf {
            native != null && flags.size == n && value(Proto.OK) == true &&
                value(Proto.NUMBERED_TAP_OWNER_VERSION) == TAP_OWNER_VERSION &&
                PhonePolicies.knownPackage(it.packageName) &&
                TargetIdentity.receipt(it, value(Proto.TARGET_IDENTITY_VERSION), value(Proto.PKG), value(Proto.TARGET_UID))
        }
        val out = ArrayList<Element>(n)
        for (i in 0 until n) {
            val lbl = label[i].orEmpty()
            val f = flags.getOrElse(i) { 0 }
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
                    numberedTapOwner = tapOwner?.takeIf {
                        f and Proto.FLAG_NUMBERED_TAP_OWNED != 0 && routineTapFlags(f) &&
                            (native?.get(i)?.windowId ?: -1) >= 0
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
