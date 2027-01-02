package dsh.app.shortcuts

import android.app.KeyguardManager
import android.app.assist.AssistStructure
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.PowerManager
import android.text.InputType
import android.util.DisplayMetrics
import android.view.Display
import android.view.View
import dsh.app.phone.Json
import dsh.app.phone.PhoneControl
import dsh.app.phone.PhonePolicies
import dsh.app.phone.SafetyRules
import dsh.app.phone.SensitiveWords
import dsh.app.phone.a11y.Box
import dsh.app.phone.a11y.ScreenMask
import kotlin.math.ceil
import kotlin.math.floor

/** Crop and opaque redactions are absolute, half-open rectangles in display pixels. */
internal data class AssistantScreen(
    val packageName: String,
    val display: Box,
    val crop: Box,
    val masks: List<Box>,
)

/** Reads just the snapshot supplied for this invocation. Never starts phone control. */
internal object AssistantScreenReader {
    private const val MAX_NODES = 1600
    private const val MAX_DEPTH = 48
    private const val MAX_MASKS = 128

    /** Recheck at delivery, even if this package was allowed when the snapshot arrived. */
    fun allowed(context: Context, packageName: String): Boolean = runCatching {
        val lock = context.getSystemService(KeyguardManager::class.java) ?: return false
        if (lock.isKeyguardLocked || lock.isDeviceLocked ||
            context.getSystemService(PowerManager::class.java)?.isInteractive != true ||
            display(context)?.state != Display.STATE_ON) return false
        val policy = PhoneControl.peek()?.policies() ?: run {
            // PhoneControl stores these preferences even when its service is disabled.
            val json = context.getSharedPreferences("dsh_phone", Context.MODE_PRIVATE).getString("policies", null)
            if (json == null) PhonePolicies() else PhonePolicies.fromMap(Json.parseStrict(json) as Map<*, *>)
        }
        accepts(packageName, context.packageName, policy)
    }.getOrDefault(false)

    internal fun accepts(pkg: String, host: String, policy: PhonePolicies) =
        PhonePolicies.knownPackage(pkg) && !SafetyRules.isOwnCollectPackage(pkg, host) && pkg !in policy.denyPackages

    private fun display(context: Context) =
        context.getSystemService(DisplayManager::class.java)?.getDisplay(Display.DEFAULT_DISPLAY)

    /** AssistStructure fetches its hierarchy lazily over Binder. Call on a worker. */
    @Suppress("DEPRECATION")
    fun read(context: Context, structure: AssistStructure): AssistantScreen? = runCatching {
        val pkg = structure.activityComponent?.packageName ?: return null
        // Multiple roots can include a dialog over another page. No reliable occlusion map is available.
        if (!allowed(context, pkg) || structure.windowNodeCount != 1) return null
        val window = structure.getWindowNodeAt(0)
        if (window.displayId != Display.DEFAULT_DISPLAY) return null
        val metrics = DisplayMetrics()
        display(context)?.getRealMetrics(metrics) ?: return null
        val screen = Box(0, 0, metrics.widthPixels, metrics.heightPixels)
        val bounds = Box(window.left, window.top, Math.addExact(window.left, window.width),
            Math.addExact(window.top, window.height))
        var remaining = 512 * 1024
        fun inspect(value: CharSequence?): Boolean {
            if (value.isNullOrEmpty()) return false
            if (value.length > remaining) return true
            remaining -= value.length
            return needsMask(value)
        }
        collect(pkg, screen, bounds, node(window.rootViewNode, ::inspect))
    }.getOrNull()

    // Children stay lazy so an oversized tree cannot bypass the visit budget.
    internal class Node(
        val width: Int, val height: Int, val left: Int = 0, val top: Int = 0,
        val scrollX: Int = 0, val scrollY: Int = 0,
        val visible: Boolean = true, val blocked: Boolean = false, val matrix: FloatArray? = null,
        val sensitive: () -> Boolean = { false },
        val count: Int = 0, val child: (Int) -> Node = { error("No children") },
    )

    private fun node(view: AssistStructure.ViewNode, inspect: (CharSequence?) -> Boolean): Node = Node(
        view.width, view.height, view.left, view.top, view.scrollX, view.scrollY,
        visible = view.visibility == View.VISIBLE && view.alpha > 0f, blocked = view.isAssistBlocked,
        matrix = view.transformation?.takeUnless { it.isIdentity }?.let { FloatArray(9).also(it::getValues) },
        sensitive = {
            view.inputType != InputType.TYPE_NULL || view.autofillType == View.AUTOFILL_TYPE_TEXT ||
                !view.autofillHints.isNullOrEmpty() || view.className?.endsWith("EditText") == true ||
                SafetyRules.isSearchInput(view.className) || (view.idEntry?.length ?: 0) > 512 ||
                SensitiveWords.secretHit(null, null, view.idEntry) != null || inspect(view.hint) ||
                inspect(view.contentDescription) || inspect(view.text)
        },
        count = view.childCount,
    ) { node(view.getChildAt(it), inspect) }

    // Only classify local content. The overlap keeps a secret or a card spanning two chunks detectable.
    internal fun needsMask(value: CharSequence): Boolean {
        var start = 0
        while (start < value.length) {
            val end = minOf(value.length, start + 8192)
            val part = value.subSequence(start, end).toString()
            if (SensitiveWords.secretHit(part, null, null) != null || ScreenMask.mask(part) != part) return true
            if (end == value.length) break
            start = end - 64
        }
        return false
    }

    internal fun collect(pkg: String, screen: Box, window: Box, root: Node): AssistantScreen? {
        val clip = window.intersect(screen)
        if (clip.isEmpty || root.blocked || !root.visible || root.width <= 0 || root.height <= 0) return null
        val rootFrame = Frame(window.left.toDouble(), window.top.toDouble()).child(root) ?: return null
        val crop = rootFrame.bounds(root).intersect(clip)
        // System bars and cutouts may leave a smaller single app window. Avoid a partial
        // source resembling split screen or a floating panel.
        if (crop.width < screen.width * .75 || crop.height < screen.height * .75) return null
        val scan = Scan(crop)
        if (!scan.visit(root, rootFrame, crop, 0)) return null
        return AssistantScreen(pkg, screen, crop, scan.masks)
    }

    // Compose local view matrices with parent scroll offsets before rounding out to pixels.
    private class Frame(
        val x: Double, val y: Double, val sx: Double = 1.0, val sy: Double = 1.0,
        val skewX: Double = 0.0, val skewY: Double = 0.0,
    ) {
        fun child(v: Node, scrollX: Int = 0, scrollY: Int = 0): Frame? {
            val dx = v.left.toDouble() - scrollX
            val dy = v.top.toDouble() - scrollY
            val left = x + dx * sx + dy * skewX
            val top = y + dx * skewY + dy * sy
            val m = v.matrix ?: return Frame(left, top, sx, sy, skewX, skewY)
            // Android Matrix is row-major. Perspective has no reliable affine bounds.
            if (m.size != 9 || m.any { !it.isFinite() } || m[6] != 0f || m[7] != 0f || m[8] != 1f) return null
            return Frame(
                left + sx * m[2] + skewX * m[5], top + skewY * m[2] + sy * m[5],
                sx * m[0] + skewX * m[3], skewY * m[1] + sy * m[4],
                sx * m[1] + skewX * m[4], skewY * m[0] + sy * m[3],
            )
        }

        fun bounds(v: Node): Box {
            val dx = sx * v.width
            val dy = sy * v.height
            val crossX = skewX * v.height
            val crossY = skewY * v.width
            return Box(
                floor(x + minOf(0.0, dx) + minOf(0.0, crossX)).toInt(),
                floor(y + minOf(0.0, dy) + minOf(0.0, crossY)).toInt(),
                ceil(x + maxOf(0.0, dx) + maxOf(0.0, crossX)).toInt(),
                ceil(y + maxOf(0.0, dy) + maxOf(0.0, crossY)).toInt(),
            )
        }
    }

    private class Scan(val crop: Box) {
        val masks = mutableListOf<Box>()
        private var remaining = MAX_NODES

        private fun mask(box: Box): Boolean {
            if (box in masks) return true
            if (box == crop || masks.size >= MAX_MASKS) return false
            masks += box
            return true
        }

        fun visit(v: Node, frame: Frame?, clip: Box, depth: Int): Boolean {
            remaining--
            if (!v.visible) return true
            if (frame == null) return mask(clip)
            if (v.width <= 0 || v.height <= 0) return !v.blocked || mask(clip)
            val visible = frame.bounds(v).intersect(clip)
            if (visible.isEmpty) return true
            if (v.blocked || v.sensitive()) return mask(visible)
            for (index in 0 until v.count) {
                if (remaining <= 0 || depth >= MAX_DEPTH) return mask(visible)
                val child = v.child(index)
                if (!visit(child, frame.child(child, v.scrollX, v.scrollY), visible, depth + 1)) return false
            }
            return true
        }
    }
}
