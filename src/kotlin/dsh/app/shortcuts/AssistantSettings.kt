package dsh.app.shortcuts

import android.app.Activity
import android.app.role.RoleManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings

private val assistantPage = Regex("""(?i:dshgo://open)/([a-z][a-z0-9]*(?:-[a-z0-9]+)*)/?""")

/** Only an unescaped page slug can reach the app. Flutter's pageLinkId owns the page allowlist. */
internal fun assistantPageId(url: String): String? =
    if (url.length > 256) null else assistantPage.matchEntire(url)?.groupValues?.get(1)

/** Android owns both the assistant choice and the assignment of the power button. */
internal object AssistantSettings {
    /** Null means the platform cannot report this role. */
    fun isDefault(context: Context): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        return try {
            val roles = context.getSystemService(RoleManager::class.java) ?: return null
            if (roles.isRoleAvailable(RoleManager.ROLE_ASSISTANT)) roles.isRoleHeld(RoleManager.ROLE_ASSISTANT) else null
        } catch (_: RuntimeException) {
            null
        }
    }

    /** AOSP marks ASSISTANT non-requestable. Opening Settings does not grant the role. */
    fun open(activity: Activity): Boolean {
        for (action in listOf(Settings.ACTION_VOICE_INPUT_SETTINGS, Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS)) {
            try {
                activity.startActivity(Intent(action))
                return true
            } catch (_: RuntimeException) {
                // Some vendors omit the dedicated assistant page or restrict who may open it.
            }
        }
        return false
    }
}
