package dsh.app.shortcuts

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import dsh.app.BuildConfig
import dsh.app.MainActivity
import dsh.app.phone.PhoneControl

/**
 * Launcher shortcuts, the Quick Settings tile and live phone notifications enter here.
 * Hands the entry to the app's own task as
 * [ShortcutsPlugin.ACTION_ENTRY], stamped with [ShortcutsPlugin.token].
 *
 * Not exported. Launchers start shortcuts as the publishing app and the PendingIntents are
 * ours. MainActivity is exported (it is the launcher entry), so the
 * token is what tells the plugin an entry really came through here — another app cannot forge a launcher shortcut entry.
 */
class EntryActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val source = if (intent.action == ACTION_PHONE_BACK) phoneEntry() else intent
        if (source != null) forward(source)
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }

    // A notification must launch an activity directly. Pause only the task the user tapped.
    private fun phoneEntry(): Intent? {
        val id = intent.data?.takeIf { it.scheme == PHONE_TASK_SCHEME }?.schemeSpecificPart?.toLongOrNull()
            ?: return null
        val control = PhoneControl.get(this)
        val task = control.liveTask()
        if (shouldPauseOnReturn(id, task) { control.background.previewTarget(id) != null }) {
            control.pauseTask(id, true)
        }
        if (control.isLocked()) return null
        return control.taskSession(id)?.let { openChat(this, it, null) } ?: openApp(this)
    }

    private fun forward(source: Intent) {
        val kind = kindOf(source.action)
        if (kind != null || source.action == ACTION_OPEN_APP) {
            val forward = Intent(this, MainActivity::class.java).apply {
                if (kind != null) {
                    action = ShortcutsPlugin.ACTION_ENTRY
                    putExtra(ShortcutsPlugin.EXTRA_KIND, kind)
                    source.getStringExtra(EXTRA_SESSION)?.let { putExtra(ShortcutsPlugin.EXTRA_SESSION, it) }
                    source.getStringExtra(EXTRA_HOST)?.let { putExtra(ShortcutsPlugin.EXTRA_HOST, it) }
                    if (kind == ShortcutsPlugin.KIND_CHAT) {
                        source.getStringExtra(ShortcutsPlugin.EXTRA_DRAFT)?.let { putExtra(ShortcutsPlugin.EXTRA_DRAFT, it) }
                    }
                    putExtra(ShortcutsPlugin.EXTRA_TOKEN, ShortcutsPlugin.token)
                }
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            try {
                startActivity(forward)
            } catch (_: Exception) {
            }
        }
    }

    companion object {
        const val ACTION_NEW_CHAT = "${BuildConfig.APPLICATION_ID}.action.NEW_CHAT"
        const val ACTION_OPEN_CHAT = "${BuildConfig.APPLICATION_ID}.action.OPEN_CHAT"
        private const val ACTION_ACCESSIBILITY = "${BuildConfig.APPLICATION_ID}.action.ACCESSIBILITY_GUIDE"
        private const val ACTION_OPEN_APP = "${BuildConfig.APPLICATION_ID}.action.OPEN_APP"
        private const val ACTION_PHONE_BACK = "${BuildConfig.APPLICATION_ID}.PHONE_BACK"
        private const val PHONE_TASK_SCHEME = "dsh-phone-task"
        const val EXTRA_SESSION = "session_id"
        const val EXTRA_HOST = "host"

        fun kindOf(action: String?): String? = when (action) {
            ACTION_ACCESSIBILITY -> ShortcutsPlugin.KIND_ACCESSIBILITY
            ACTION_NEW_CHAT -> ShortcutsPlugin.KIND_NEW
            ACTION_OPEN_CHAT -> ShortcutsPlugin.KIND_CHAT
            else -> null
        }

        /** The data URI keeps simultaneous task notifications distinct across updates. */
        fun phoneBack(context: Context, taskId: Long): Intent = Intent(context, EntryActivity::class.java)
            .setAction(ACTION_PHONE_BACK).setData(Uri.fromParts(PHONE_TASK_SCHEME, taskId.toString(), null))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        fun newChat(context: Context): Intent = Intent(context, EntryActivity::class.java).setAction(ACTION_NEW_CHAT)

        fun accessibilityGuide(context: Context): Intent =
            Intent(context, EntryActivity::class.java).setAction(ACTION_ACCESSIBILITY)

        fun openApp(context: Context): Intent = Intent(context, EntryActivity::class.java).setAction(ACTION_OPEN_APP)

        fun openChat(context: Context, sessionId: String, host: String?, draftId: String? = null): Intent =
            Intent(context, EntryActivity::class.java).setAction(ACTION_OPEN_CHAT).apply {
                putExtra(EXTRA_SESSION, sessionId)
                if (host != null) putExtra(EXTRA_HOST, host)
                if (draftId != null) putExtra(ShortcutsPlugin.EXTRA_DRAFT, draftId)
            }
    }
}

internal inline fun shouldPauseOnReturn(id: Long, task: PhoneControl.LiveTask?, background: () -> Boolean): Boolean =
    task != null && task.id == id && !task.paused && !background()
