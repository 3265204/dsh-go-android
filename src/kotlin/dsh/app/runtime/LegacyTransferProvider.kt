package dsh.app.runtime

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.Binder
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.StandardCopyOption.ATOMIC_MOVE

internal const val OLD_APP = "dsh.go.android"
internal const val MINNOW = "app.littlefish.android"

/** One private, read-only handoff. The grant covers just the completed ZIP, never the home. */
class LegacyTransferProvider : ContentProvider() {
    override fun onCreate() = true

    private fun authorize(uri: Uri): Context {
        val app = requireNotNull(context)
        if (uri != backupUri || !canSend(app) || Binder.getCallingUid() != app.packageManager.getPackageUid(MINNOW, 0)) {
            throw SecurityException("Invalid backup recipient")
        }
        return app
    }

    override fun getType(uri: Uri): String? = if (uri == backupUri) "application/zip" else null

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?,
                       selectionArgs: Array<out String>?, sortOrder: String?): Cursor {
        val app = authorize(uri)
        return synchronized(lock) {
            val cursor = MatrixCursor(arrayOf(OpenableColumns.SIZE))
            available(app)?.let { cursor.addRow(arrayOf(it.length())) }
            cursor
        }
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        if (mode != "r") throw SecurityException("Read only")
        val app = authorize(uri)
        return synchronized(lock) {
            val file = available(app) ?: throw FileNotFoundException()
            val fd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            // The open descriptor stays readable after unlink. A retry requires a new export.
            if (!file.delete()) {
                fd.close()
                throw FileNotFoundException()
            }
            fd
        }
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri = throw UnsupportedOperationException()
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException()
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException()

    internal companion object {
        private val lock = Any()
        val backupUri: Uri = Uri.parse("content://$OLD_APP.migration/backup")
        private fun published(app: Context) = File(app.cacheDir, "minnow-handoff.zip")

        fun canSend(app: Context): Boolean {
            if (app.packageName != OLD_APP) return false
            val pm = app.packageManager
            if (pm.checkSignatures(OLD_APP, MINNOW) != PackageManager.SIGNATURE_MATCH) return false
            return try {
                pm.getApplicationInfo(MINNOW, PackageManager.GET_META_DATA)
                    .metaData?.getBoolean("dsh.one_tap_v1") == true
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
        }

        private fun available(app: Context): File? {
            val file = published(app)
            if (!Files.isRegularFile(file.toPath(), NOFOLLOW_LINKS)) return null
            if (System.currentTimeMillis() - file.lastModified() !in 0..1_800_000L || file.length() <= 0) {
                file.delete()
                return null
            }
            return file
        }

        fun publish(app: Context, staged: File) = synchronized(lock) {
            if (!canSend(app)) throw ImportFailure("signature")
            val file = published(app)
            Files.move(staged.toPath(), file.toPath(), ATOMIC_MOVE)
            try {
                app.grantUriPermission(MINNOW, backupUri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (failure: RuntimeException) {
                file.delete()
                throw failure
            }
        }

        fun prepared(app: Context): Boolean {
            if (app.packageName != MINNOW || app.checkUriPermission(backupUri, android.os.Process.myPid(),
                    android.os.Process.myUid(), Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) {
                return false
            }
            return try {
                app.contentResolver.query(backupUri, arrayOf(OpenableColumns.SIZE), null, null, null)
                    ?.use { it.moveToFirst() && it.getLong(0) > 0 } == true
            } catch (_: RuntimeException) {
                false
            }
        }
    }
}
