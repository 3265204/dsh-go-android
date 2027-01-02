package dsh.app.runtime

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings

/** Direct file paths need a legacy write grant through Android 10, then all-files access. */
internal class PhoneStorageAccess(sdk: Int, legacyMode: Boolean, writePermission: Boolean, allFiles: Boolean) {
    val requiresAllFilesAccess = sdk >= Build.VERSION_CODES.R
    val legacy = sdk < Build.VERSION_CODES.Q || (sdk == Build.VERSION_CODES.Q && legacyMode)
    val permission = !requiresAllFilesAccess && writePermission
    val granted = if (requiresAllFilesAccess) allFiles else legacy && permission
    val canRequestWrite = legacy && !permission
}

/** Optional access to the phone's shared storage from Android Node. */
object PhoneStorage {
    /** Shared storage alias used in DSH file references. */
    const val GUEST_PATH = "/sdcard"

    fun hostRoot(): String = Environment.getExternalStorageDirectory().absolutePath // /storage/emulated/0

    internal fun access(context: Context): PhoneStorageAccess {
        val sdk = Build.VERSION.SDK_INT
        return PhoneStorageAccess(
            sdk = sdk,
            legacyMode = sdk == Build.VERSION_CODES.Q && Environment.isExternalStorageLegacy(),
            writePermission = sdk < Build.VERSION_CODES.R &&
                context.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED,
            allFiles = sdk >= Build.VERSION_CODES.R && Environment.isExternalStorageManager(),
        )
    }

    /** Whether the engine can use shared storage through ordinary file paths. */
    fun isGranted(context: Context): Boolean = access(context).granted

    /** Exposes the applicable grant separately from the actual access decision. */
    fun status(context: Context): Map<String, Any?> = with(access(context)) {
        mapOf(
            "granted" to granted,
            "permission" to permission,
            "legacy" to legacy,
            "requiresAllFilesAccess" to requiresAllFilesAccess,
            "guestPath" to GUEST_PATH,
            "hostPath" to hostRoot(),
        )
    }

    /** Try the app-specific settings first. Some devices expose only the full list. */
    internal fun allFilesAccessIntents(context: Context): List<Intent> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return emptyList()
        return listOf(
            Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:${context.packageName}")),
            Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION),
        )
    }
}
