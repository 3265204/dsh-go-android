package dsh.app.phone.background

import android.content.Intent
import android.graphics.Rect
import android.os.Bundle
import android.view.accessibility.AccessibilityNodeInfo
import dsh.app.phone.ActionDeadline
import dsh.app.phone.PhoneAppIdentity

internal class Fault(val code: String, val shown: String? = null) : Exception()

/** Some systems retain empty task records after the display and all activities are gone. */
internal data class ReleasedDisplayTask(
    val displayId: Int, val running: Boolean, val visible: Boolean, val activities: Int, val hasTop: Boolean,
) {
    companion object {
        fun empty(id: Int, removed: Boolean, records: List<ReleasedDisplayTask>): Boolean =
            id > 0 && removed && records.all {
                it.displayId == id && !it.running && !it.visible && it.activities == 0 && !it.hasTop
            }
    }
}

internal class TargetReply(val code: String, val detail: String?, val frame: Bundle) : Exception()

internal data class TargetSnapshot(val run: String, val windowId: Int, val index: Int, val element: BgNode)

internal data class OpenTarget(val intent: Intent?, val uid: Int, val mayReuseOtherTask: Boolean)

internal class Shown(val packageName: String, val uid: Int?, val uidFromTask: Boolean,
                     val taskId: Int, val activity: String) {
    val identity: PhoneAppIdentity? get() = uid?.let { PhoneAppIdentity(packageName, it) }
}

internal data class TextInputIdentity(val window: Int, val viewId: String?, val inputType: Int,
                                     val bounds: Rect, val inputLabel: String?)

internal data class PendingTextSubmit(val token: String, val owner: String, val pkg: String,
    val uid: Int?, val displayId: Int, val witness: AccessibilityNodeInfo, val identity: TextInputIdentity,
    val element: BgNode, val text: String, val inputApplied: Boolean, val deadline: ActionDeadline?,
    val requiresPreparedFocus: Boolean)
