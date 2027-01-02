package dsh.app.shortcuts

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import dsh.app.DshFlutterEngine
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.notify.ChatNotifier
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

/** Routes the current system window to the app's one process engine, including a cold start. */
internal object AssistantBridge : FlutterPlugin, MethodChannel.MethodCallHandler {
    private val main by lazy { Handler(Looper.getMainLooper()) }
    private var channel: MethodChannel? = null
    private var ready = false
    private val deliveries = AssistantDeliveries()
    private lateinit var app: Context
    private var pendingVoice: ((MethodChannel?) -> Unit)? = null
    @Volatile private var current: AssistantActivity? = null
    private val voiceTimeout = Runnable {
        val request = pendingVoice
        pendingVoice = null
        request?.invoke(null)
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        app = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "dsh/assistant").also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        ready = false
        main.removeCallbacks(voiceTimeout)
        voiceTimeout.run()
        for (id in deliveries.reset()) {
            main.removeCallbacksAndMessages(id)
            failed(id)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ready" -> {
                ready = true
                result.success(null)
                for (id in deliveries.waiting()) dispatch(id)
                val request = pendingVoice
                pendingVoice = null
                main.removeCallbacks(voiceTimeout)
                request?.invoke(channel)
            }
            "update" -> {
                val id = call.argument<String>("id")
                val session = call.argument<String>("sessionId")
                val phase = call.argument<String>("phase") ?: "error"
                val accepted = call.argument<Boolean>("accepted") == true
                val finished = call.argument<Boolean>("finished") == true
                if (id == null || !deliveries.update(id, session, accepted, finished)) {
                    result.success(false)
                    return
                }
                val window = visible(id)
                if (window != null) {
                    window.render(phase, session, call.argument<String>("reply").orEmpty(),
                        accepted, call.argument<Boolean>("canStop") == true)
                } else if (finished && !accepted && phase != "confirm") {
                    failed(id, phase, session)
                }
                // This acknowledges the turn's identity, even after the user has closed its window.
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    fun attach(window: AssistantActivity) {
        current?.let { detach(it) }
        current = window
    }

    fun detach(window: AssistantActivity) {
        if (current !== window) return
        current = null
        main.removeCallbacks(voiceTimeout)
        voiceTimeout.run()
        if (ready) channel?.invokeMethod("close", mapOf("id" to window.windowId))
    }

    private fun visible(id: String) = current?.takeIf { it.windowId == id && !it.closing }

    fun send(window: AssistantActivity, text: String, attachment: AssistantScreenshot?) {
        if (current !== window || window.closing) return
        val id = window.windowId
        val args = mutableMapOf<String, Any>("id" to id, "text" to text)
        if (attachment != null) {
            args["screenImage"] = attachment.bytes
            args["screenMarked"] = attachment.marks.isNotEmpty()
        }
        if (!deliveries.enqueue(id, args)) return
        if (ready) return dispatch(id)
        app = window.applicationContext
        main.postAtTime({ if (deliveries.expire(id)) failed(id) }, id, SystemClock.uptimeMillis() + 45_000)
        if (channel != null || deliveries.waiting().size > 1) return
        // On first launch Flutter may still be extracting resources. Do not block the
        // close gesture on that work or retain an Activity until the engine is ready.
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(app)
            loader.ensureInitializationCompleteAsync(app, null, main) {
                if (channel == null && deliveries.waiting().isNotEmpty()) {
                    try {
                        DshFlutterEngine.getOrCreate(app)
                    } catch (_: Exception) {
                        startupFailed()
                    }
                }
            }
        } catch (_: Exception) {
            startupFailed()
        }
    }

    private fun startupFailed() {
        for (id in deliveries.waiting()) {
            main.removeCallbacksAndMessages(id)
            if (deliveries.expire(id)) failed(id)
        }
    }

    private fun dispatch(id: String) {
        val messenger = channel ?: return
        val args = deliveries.take(id) ?: return
        main.removeCallbacksAndMessages(id)
        messenger.invokeMethod("send", args, object : MethodChannel.Result {
            override fun success(result: Any?) {
                if (result != true && deliveries.update(id, null, accepted = false, finished = true)) failed(id)
            }
            override fun error(code: String, message: String?, details: Any?) = success(null)
            override fun notImplemented() = success(null)
        })
        // A cold start can take longer than the sheet exit. Preserve channel ordering.
        if (current?.windowId != id) messenger.invokeMethod("close", mapOf("id" to id))
    }

    /** Before the host accepts a prompt there is no turn-end event to notify about. */
    private fun failed(id: String, phase: String = "error", session: String? = null) {
        visible(id)?.let { return it.render(phase, session) }
        val message = when (phase) {
            "setup" -> R.string.assistant_notify_setup
            "imageUnsupported" -> R.string.assistant_screen_need_vision
            else -> R.string.assistant_notify_failed
        }
        runCatching {
            val prefs = app.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            if (!prefs.getBoolean("flutter.notify_enabled", true) || !prefs.getBoolean("flutter.notify_failed", true)) return
            val text = AppStrings.get(app, message)
            ChatNotifier(app).show(ChatNotifier.Post(
                group = if (session.isNullOrEmpty()) "assistant" else "local:local|$session",
                key = "assistant-$id", attention = false, title = AppStrings.appName(app), text = text,
                publicText = AppStrings.get(app, R.string.notify_new_reminder),
                sessionId = session.orEmpty(), host = "", kind = "failed", eventId = null,
            ))
        }
    }

    fun transcribe(window: AssistantActivity, pcm: ByteArray, complete: (String?) -> Unit) {
        fun finish(text: String?) {
            pcm.fill(0)
            if (current === window && !window.closing) complete(text)
        }
        if (current !== window || window.closing) return finish(null)
        try {
            DshFlutterEngine.getOrCreate(window.applicationContext)
        } catch (_: Exception) {
            return finish(null)
        }
        fun dispatchVoice(messenger: MethodChannel?) {
            if (current !== window || window.closing || messenger == null) return finish(null)
            messenger.invokeMethod("transcribe", pcm, object : MethodChannel.Result {
                override fun success(result: Any?) = finish(result as? String)
                override fun error(code: String, message: String?, details: Any?) = finish(null)
                override fun notImplemented() = finish(null)
            })
        }
        if (ready) dispatchVoice(channel) else {
            pendingVoice = ::dispatchVoice
            main.postDelayed(voiceTimeout, 15_000)
        }
    }

    fun stop(window: AssistantActivity) {
        if (current === window) channel?.invokeMethod("stop", mapOf("id" to window.windowId))
    }

    fun onPhoneTask(sessionId: String?, taskId: Long) = deliveries.onTask(sessionId, taskId)
    fun isAssistantSession(sessionId: String?) = deliveries.owns(sessionId)
    fun isAssistantTask(sessionId: String?, taskId: Long?) = deliveries.ownsTask(sessionId, taskId)

    /** Only the phone tool worker may wait. Never read or act through a still-visible panel. */
    fun beforeMainScreen(sessionId: String?): Boolean {
        val window = current ?: return true
        if (sessionId.isNullOrEmpty() || window.sessionId != sessionId) return !isAssistantSession(sessionId)
        if (Looper.myLooper() == Looper.getMainLooper()) return false
        main.post { if (current === window && window.sessionId == sessionId) window.dismissPanel() }
        return try {
            window.hidden.await(2, TimeUnit.SECONDS) && current == null
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            false
        }
    }
}
