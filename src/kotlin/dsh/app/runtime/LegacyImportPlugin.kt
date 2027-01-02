package dsh.app.runtime

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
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
import java.io.File
import java.io.InputStream
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

private const val AUTHORITY = "$OLD_APP.documents"
private const val OPEN_HANDOFF = "dsh.open_migration"
private const val PICK_HOME = 0x4d31
private const val PICK_ZIP = 0x4d32
private const val SAVE_ZIP = 0x4d33

/** The original package exports. Only the new package can import, before its first engine install. */
internal class LegacyImportPlugin : FlutterPlugin, ActivityAware,
    MethodChannel.MethodCallHandler, PluginRegistry.ActivityResultListener, PluginRegistry.NewIntentListener {
    private lateinit var app: Context
    private lateinit var channel: MethodChannel
    private val main = Handler(Looper.getMainLooper())
    private var host: ActivityPluginBinding? = null
    private var request: MethodChannel.Result? = null
    private var picker: Int? = null
    private var copying: AtomicBoolean? = null
    private var staged: File? = null
    private var awaitingHandoff = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        app = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "dsh/legacy-import")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        copying?.set(true)
        request = null
        discard()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        host = binding
        binding.addActivityResultListener(this)
        binding.addOnNewIntentListener(this)
        binding.activity.intent?.let(::onNewIntent)
    }

    // An intent can only wake the UI. Never accept a URI or file from the launcher.
    override fun onNewIntent(intent: Intent): Boolean {
        if (app.packageName != MINNOW || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0 ||
            !intent.getBooleanExtra(OPEN_HANDOFF, false)) return false
        intent.removeExtra(OPEN_HANDOFF)
        awaitingHandoff = true
        return true
    }

    override fun onDetachedFromActivityForConfigChanges() {
        host?.removeActivityResultListener(this)
        host?.removeOnNewIntentListener(this)
        host = null
    }

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
        if (copying == null) complete("cancelled") else copying?.set(true)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    private fun sourceStatus(): String {
        if (app.packageName != MINNOW) return "missing"
        val pm = app.packageManager
        val source = pm.resolveContentProvider(AUTHORITY, PackageManager.GET_META_DATA)
        if (source?.packageName != OLD_APP) return "file"
        if (pm.checkSignatures(app.packageName, OLD_APP) != PackageManager.SIGNATURE_MATCH) return "signature"
        return if (source.metaData?.getBoolean(SafDocumentInfo.IMPORT_CAPABILITY) == true) "ready" else "upgrade"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status", "takeHandoff" -> {
                val automatic = call.method == "takeHandoff"
                if (automatic) {
                    if (!awaitingHandoff || request != null) return result.success(false)
                    awaitingHandoff = false
                }
                thread(name = "dsh-backup-status") {
                    val status = runCatching {
                        if (!automatic && app.packageName == MINNOW &&
                            File(runtimeBaseDir(app.filesDir), "rootfs/root").isDirectory) {
                            // A completed import survives leaving setup or killing the process before install.
                            "done"
                        } else {
                            val source = sourceStatus()
                            if (source == "ready" && LegacyTransferProvider.prepared(app)) "prepared" else source
                        }
                    }.getOrDefault("missing")
                    main.post { result.success(if (automatic) status == "prepared" else status) }
                }
                return
            }
            "canSend" -> return result.success(LegacyTransferProvider.canSend(app))
            "cancel" -> {
                copying?.set(true)
                return result.success(null)
            }
        }
        if (request != null) return result.error("busy", null, null)
        if (app.packageName == OLD_APP) {
            when (call.method) {
                "export" -> export(result)
                "publish" -> {
                    val file = staged ?: return result.error("empty", null, null)
                    try {
                        LegacyTransferProvider.publish(app, file)
                        staged = null
                        result.success(true)
                    } catch (e: Exception) {
                        discard()
                        result.error((e as? ImportFailure)?.reason ?: "unreadable", null, null)
                    }
                }
                "openMinnow" -> {
                    val activity = host?.activity
                    val intent = app.packageManager.getLaunchIntentForPackage(MINNOW)
                    result.success(activity != null && intent != null && LegacyTransferProvider.canSend(app) &&
                        runCatching { activity.startActivity(intent.putExtra(OPEN_HANDOFF, true)) }.isSuccess)
                }
                "save" -> {
                    if (staged == null) return result.error("empty", null, null)
                    pick(result, SAVE_ZIP, Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/zip")
                        .putExtra(Intent.EXTRA_TITLE, "DSH-backup.zip")
                        .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION))
                }
                "discard" -> {
                    discard()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
            return
        }
        if (app.packageName != MINNOW) return result.notImplemented()
        when (call.method) {
            "receive" -> {
                if (sourceStatus() != "ready") return result.error("signature", null, null)
                request = result
                importArchive(LegacyTransferProvider.backupUri)
            }
            "importZip" -> pick(result, PICK_ZIP, Intent(Intent.ACTION_OPEN_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("*/*")
                .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/zip", "application/x-zip-compressed",
                    "application/octet-stream"))
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            "pick" -> {
                val status = sourceStatus()
                if (status != "ready") return result.error(status, null, null)
                pick(result, PICK_HOME, Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    .putExtra(DocumentsContract.EXTRA_INITIAL_URI,
                        DocumentsContract.buildDocumentUri(AUTHORITY, LegacyHomeImport.HOME.toString()))
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            }
            else -> result.notImplemented()
        }
    }

    private fun export(result: MethodChannel.Result) {
        discard()
        val file = try {
            File.createTempFile("dsh-export-", ".tmp", app.cacheDir)
        } catch (_: Exception) {
            return result.error("storage", null, null)
        }
        request = result
        val cancel = AtomicBoolean()
        copying = cancel
        RuntimeController.withReady(app) { controller ->
            controller.exportLegacyBackup({ file.outputStream() }, cancel::get) { error, count ->
                if (error == null && !cancel.get() && request != null) staged = file else file.delete()
                complete(if (cancel.get()) "cancelled" else error, count)
            }
        }
    }

    private fun discard() {
        staged?.delete()
        staged = null
    }

    private fun pick(result: MethodChannel.Result, code: Int, intent: Intent) {
        request = result
        picker = code
        val activity = host?.activity ?: return complete("unavailable")
        try {
            activity.startActivityForResult(intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true), code)
        } catch (_: RuntimeException) {
            complete("unavailable")
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != picker || request == null || copying != null) return false
        val uri = data?.data
        val grant = if (requestCode == SAVE_ZIP) Intent.FLAG_GRANT_WRITE_URI_PERMISSION else Intent.FLAG_GRANT_READ_URI_PERMISSION
        if (resultCode != Activity.RESULT_OK || uri == null) {
            complete("cancelled")
        } else if (uri.scheme != ContentResolver.SCHEME_CONTENT || data.flags and grant == 0) {
            complete("unreadable")
        } else if (requestCode == SAVE_ZIP) {
            save(uri)
        } else if (requestCode == PICK_ZIP) {
            importArchive(uri)
        } else if (uri != DocumentsContract.buildTreeDocumentUri(AUTHORITY, LegacyHomeImport.HOME.toString())) {
            complete("folder")
        } else if (sourceStatus() != "ready") {
            complete("signature")
        } else {
            val cancel = beginCopy()
            RuntimeController.withReady(app) { controller ->
                controller.importLegacyHome(SelectedHome(app.contentResolver, uri), cancel::get, ::complete)
            }
        }
        return true
    }

    private fun beginCopy(): AtomicBoolean {
        val cancel = AtomicBoolean()
        copying = cancel
        channel.invokeMethod("copying", null)
        return cancel
    }

    private fun importArchive(uri: Uri) {
        val cancel = beginCopy()
        RuntimeController.withReady(app) { controller ->
            controller.importLegacyBackup({
                if (uri == LegacyTransferProvider.backupUri && !LegacyTransferProvider.prepared(app)) {
                    throw ImportFailure("expired")
                }
                app.contentResolver.openInputStream(uri) ?: throw ImportFailure("unreadable")
            }, cancel::get, ::complete)
        }
    }

    private fun save(uri: Uri) {
        val file = staged ?: return complete("empty")
        val cancel = AtomicBoolean()
        copying = cancel
        thread(name = "dsh-backup-save") {
            val failure = try {
                file.inputStream().use { input ->
                    val output = app.contentResolver.openOutputStream(uri, "wt") ?: throw ImportFailure("unreadable")
                    output.use {
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            if (cancel.get()) throw ImportFailure("cancelled")
                            val n = input.read(buffer)
                            if (n < 0) break
                            it.write(buffer, 0, n)
                        }
                    }
                }
                null
            } catch (e: Exception) {
                (e as? ImportFailure)?.reason ?: "unreadable"
            }
            main.post { complete(failure, true) }
        }
    }

    private fun complete(error: String?, value: Any? = null) {
        val result = request ?: return
        if (picker == SAVE_ZIP) discard()
        request = null
        picker = null
        copying = null
        if (error == null) result.success(value) else result.error(error, null, null)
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
