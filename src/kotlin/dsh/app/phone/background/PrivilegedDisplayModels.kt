package dsh.app.phone.background

import android.content.Intent
import android.graphics.Rect
import android.os.Bundle
import android.view.accessibility.AccessibilityNodeInfo
import dsh.app.phone.ActionDeadline
import dsh.app.phone.PhoneAppIdentity

internal class Fault(val code: String, val shown: String? = null) : Exception()

internal class TargetReply(val code: String, val detail: String?, val frame: Bundle) : Exception()

internal data class TargetSnapshot(val run: String, val windowId: Int, val index: Int, val element: BgNode)

internal data class OpenTarget(val intent: Intent?, val uid: Int)

internal class Shown(val packageName: String, val uid: Int?, val uidFromTask: Boolean) {
    val identity: PhoneAppIdentity? get() = uid?.let { PhoneAppIdentity(packageName, it) }
}

internal data class TextInputIdentity(val window: Int, val viewId: String?, val inputType: Int,
                                     val bounds: Rect, val inputLabel: String?)

internal data class PendingTextSubmit(val token: String, val owner: String, val pkg: String,
    val uid: Int?, val displayId: Int, val witness: AccessibilityNodeInfo, val identity: TextInputIdentity,
    val element: BgNode, val text: String, val inputApplied: Boolean, val deadline: ActionDeadline?,
    val requiresPreparedFocus: Boolean)
