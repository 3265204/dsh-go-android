package dsh.app.runtime

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import dsh.app.files.saf.SafDocumentId
import dsh.app.files.saf.SafDocumentInfo
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.InputStream
import java.util.concurrent.atomic.AtomicBoolean

private const val OLD_APP = "dsh.go.android"
private const val AUTHORITY = "$OLD_APP.documents"
private const val PICK_HOME = 0x4d31

/** A temporary picker grant from the original, equally signed application. Never persist or write it. */
internal class LegacyImportPlugin : FlutterPlugin, ActivityAware,
    MethodChannel.MethodCallHandler, PluginRegistry.ActivityResultListener {
    private lateinit var app: Context
    private lateinit var channel: MethodChannel
    private var host: ActivityPluginBinding? = null
    private var request: MethodChannel.Result? = null
    private var copying: AtomicBoolean? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        app = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "dsh/legacy-import")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        copying?.set(true)
        request = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        host = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        host?.removeActivityResultListener(this)
        host = null
    }

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
        if (copying == null) complete("cancelled") else copying?.set(true)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    private fun sourceStatus(): String {
        if (app.packageName != "app.littlefish.android") return "missing"
        val pm = app.packageManager
        val source = pm.resolveContentProvider(AUTHORITY, PackageManager.GET_META_DATA)
        if (source?.packageName != OLD_APP) return "missing"
        if (pm.checkSignatures(app.packageName, OLD_APP) != PackageManager.SIGNATURE_MATCH) return "signature"
        return if (source.metaData?.getBoolean(SafDocumentInfo.IMPORT_CAPABILITY) == true) "ready" else "upgrade"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(sourceStatus())
            "cancel" -> {
                copying?.set(true)
                result.success(null)
            }
            "pick" -> {
                if (request != null) return result.error("busy", null, null)
                val activity = host?.activity ?: return result.error("unavailable", null, null)
                val status = sourceStatus()
                if (status != "ready") return result.error(status, null, null)
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                    .putExtra(DocumentsContract.EXTRA_INITIAL_URI,
                        DocumentsContract.buildDocumentUri(AUTHORITY, LegacyHomeImport.HOME.toString()))
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                request = result
                try {
                    activity.startActivityForResult(intent, PICK_HOME)
                } catch (_: RuntimeException) {
                    complete("unavailable")
                }
            }
            else -> result.notImplemented()
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_HOME || request == null || copying != null) return false
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            complete("cancelled")
        } else if (tree != DocumentsContract.buildTreeDocumentUri(AUTHORITY, LegacyHomeImport.HOME.toString()) ||
            data.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION == 0) {
            complete("folder")
        } else {
            val status = sourceStatus()
            if (status != "ready") {
                complete(status)
                return true
            }
            val cancel = AtomicBoolean()
            copying = cancel
            channel.invokeMethod("copying", null)
            RuntimeController.withReady(app) { controller ->
                controller.importLegacyHome(SelectedHome(app.contentResolver, tree), cancel::get, ::complete)
            }
        }
        return true
    }

    private fun complete(error: String?, files: Int = 0) {
        val result = request ?: return
        request = null
        copying = null
        if (error == null) result.success(files) else result.error(error, null, null)
    }
}

private class SelectedHome(private val resolver: ContentResolver, private val tree: Uri) : LegacyHomeSource {
    override fun children(parent: SafDocumentId): List<LegacyHomeSource.Entry> {
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parent.toString())
        val columns = arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE, Document.COLUMN_SIZE, Document.COLUMN_LAST_MODIFIED, SafDocumentInfo.IMPORT_COLUMN)
        return resolver.query(uri, columns, null, null, null)?.use { cursor ->
            val entries = ArrayList<LegacyHomeSource.Entry>()
            while (cursor.moveToNext()) {
                if (cursor.isNull(5)) throw ImportFailure("upgrade")
                if (cursor.getInt(5) != 1) continue
                val name = cursor.getString(1) ?: throw ImportFailure("unreadable")
                if (cursor.getString(0) != parent.child(name).toString()) throw ImportFailure("unreadable")
                val directory = cursor.getString(2) == Document.MIME_TYPE_DIR
                if (!directory && cursor.isNull(3)) throw ImportFailure("unreadable")
                entries.add(LegacyHomeSource.Entry(name, directory, cursor.getLong(3), cursor.getLong(4)))
            }
            if (cursor.extras.getBoolean(DocumentsContract.EXTRA_LOADING)) throw ImportFailure("changed")
            entries
        } ?: throw ImportFailure("unreadable")
    }

    override fun open(file: SafDocumentId): InputStream =
        resolver.openInputStream(DocumentsContract.buildDocumentUriUsingTree(tree, file.toString()))
            ?: throw ImportFailure("unreadable")
}
