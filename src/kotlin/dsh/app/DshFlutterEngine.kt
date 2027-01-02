package dsh.app

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import dsh.app.files.FilesPlugin
import dsh.app.links.LinksPlugin
import dsh.app.notify.NotifyPlugin
import dsh.app.phone.PhonePlugin
import dsh.app.runtime.LegacyImportPlugin
import dsh.app.runtime.RuntimePlugin
import dsh.app.share.SharePlugin
import dsh.app.shortcuts.AssistantBridge
import dsh.app.shortcuts.ShortcutsPlugin
import dsh.app.update.UpdatePlugin

/** MainActivity owns a lease on this same process engine. */
object DshFlutterEngine {
    const val ENGINE_ID = "dsh-main"

    @Synchronized
    fun getOrCreate(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        cache.get(ENGINE_ID)?.let { return it }
        val appContext = context.applicationContext
        return FlutterEngine(appContext).also { engine ->
            val runtime = RuntimePlugin()
            engine.plugins.add(runtime)
            engine.plugins.add(LegacyImportPlugin())
            engine.plugins.add(PhonePlugin())
            engine.plugins.add(NotifyPlugin())
            engine.plugins.add(FilesPlugin())
            engine.plugins.add(LinksPlugin())
            engine.plugins.add(UpdatePlugin())
            engine.plugins.add(SharePlugin())
            engine.plugins.add(ShortcutsPlugin())
            engine.plugins.add(AssistantBridge)
            engine.plugins.add(dsh.app.diagnostics.DiagnosticsPlugin())
            engine.plugins.add(dsh.app.media.MediaPlugin())
            engine.plugins.add(dsh.app.media.MediaVideoPlugin())
            engine.plugins.add(dsh.app.icons.LauncherIconPlugin())
            engine.plugins.add(dsh.app.theme.DynamicColorPlugin())
            engine.plugins.add(dsh.app.feel.FeelPlugin())
            engine.plugins.add(dsh.app.performance.PerformancePlugin())
            engine.plugins.add(dsh.app.islands.IslandsPlugin())
            engine.plugins.add(dsh.app.nativemedia.NativeMediaPlugin())
            engine.plugins.add(dsh.app.nativefiles.NativeFilesPlugin())
            engine.plugins.add(dsh.app.web.WebFilesPlugin())
            engine.plugins.add(dsh.app.launch.LaunchPlugin())
            engine.plugins.add(dsh.app.launch.LaunchClipPlugin())
            engine.plugins.add(dsh.app.icons.PictureShortcutPlugin())
            engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
            cache.put(ENGINE_ID, engine)
        }
    }

}
