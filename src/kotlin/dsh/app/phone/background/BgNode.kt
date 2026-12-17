package dsh.app.phone.background

/** Live-tree node captured during a read; carries what the driver needs to build a TargetInfo. */
class BgNode(
    val role: String,
    val label: String,
    val states: List<String>,
    val flags: Int,
    val indent: Int,
    val bounds: android.graphics.Rect,
    val packageName: String?,
    val viewId: String? = null,
    val inputLabel: String? = null,
    internal val labelSource: String? = null,
    val windowId: Int,
    val checked: Boolean?,
    val labelHash: String,
    val className: String = "",
    internal val readNode: Int = -1,
    /** Android's ID for the node itself; [windowId] is the traversal's root window. */
    internal val sourceWindowId: Int? = null,
    internal val routineNativeClick: Boolean = false,
) {
    var region: Int = 1
}
