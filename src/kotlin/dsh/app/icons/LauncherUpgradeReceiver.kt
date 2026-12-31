package dsh.app.icons

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.util.Log
import dsh.app.MainActivity

/** Notify launchers without replacing any user-selected alias or pinned shortcut. */
class LauncherUpgradeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val main = ComponentName(context, MainActivity::class.java)
        val pm = context.packageManager
        try {
            val state = LauncherIcons.upgradeRefresh(pm.getComponentEnabledSetting(main)) ?: return
            pm.setComponentEnabledSetting(main, state, PackageManager.DONT_KILL_APP)
        } catch (_: RuntimeException) {
            Log.w("LauncherUpgrade", "Launcher refresh unavailable after app update")
        }
    }
}
