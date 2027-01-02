package dsh.app.shortcuts

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.service.voice.VoiceInteractionService
import android.service.voice.VoiceInteractionSession
import android.service.voice.VoiceInteractionSessionService
import androidx.annotation.RequiresApi
import java.util.UUID
import java.util.concurrent.Executors

/** Only the selected system assistant receives a session. Dictation still uses the local recorder. */
@RequiresApi(31)
class AssistantService : VoiceInteractionService()

@RequiresApi(31)
class AssistantSessionService : VoiceInteractionSessionService() {
    override fun onNewSession(args: Bundle?): VoiceInteractionSession = AssistantSession(this)
}

/** Keep one window for both entry points. Android captures the preceding app before onShow. */
@RequiresApi(31)
private class AssistantSession(context: Context) : VoiceInteractionSession(context) {
    private var capture: AssistantCapture? = null

    override fun onPrepareShow(args: Bundle?, showFlags: Int) {
        super.onPrepareShow(args, showFlags)
        setUiEnabled(false)
    }

    override fun onShow(args: Bundle?, showFlags: Int) {
        super.onShow(args, showFlags)
        if (capture != null) return
        if (context.getSystemService(KeyguardManager::class.java)?.isKeyguardLocked != false ||
            AssistantSettings.isDefault(context) != true
        ) return finish()
        val disabled = runCatching {
            userDisabledShowContext and (SHOW_WITH_ASSIST or SHOW_WITH_SCREENSHOT) != 0
        }.getOrDefault(false)
        val source = AssistantCapture(context.applicationContext, disabled) {
            capture = null
            finish()
        }
        capture = source
        source.register()
        try {
            startAssistantActivity(Intent(context, AssistantActivity::class.java)
                .setAction(Intent.ACTION_ASSIST).putExtra(AssistantCapture.EXTRA, source.id))
        } catch (_: RuntimeException) {
            source.close()
        }
    }

    override fun onHandleAssist(state: AssistState) {
        if (state.isFocused) capture?.accept(state)
    }

    override fun onHandleScreenshot(screenshot: Bitmap?) {
        capture?.image(screenshot)
    }

    override fun onHide() {
        capture?.clear()
        capture = null
        super.onHide()
    }

    override fun onDestroy() {
        capture?.clear()
        capture = null
        super.onDestroy()
    }
}

/** Per-invocation, process-local handoff. No pixels, view data or app-supplied extras travel in an intent. */
internal class AssistantCapture(
    private val app: Context,
    val disabled: Boolean,
    private val finish: () -> Unit,
) {
    val id = UUID.randomUUID().toString()
    private val main = Handler(Looper.getMainLooper())
    private var screen: AssistantScreen? = null
    private var bitmap: Bitmap? = null
    private var shot: AssistantScreenshot? = null
    private var listener: ((Bitmap?) -> Unit)? = null
    private var handled = false
    @Volatile private var consumed = false
    private var closed = false
    private val abandoned = Runnable { if (listener == null) close() }
    private val timeout = Runnable { if (shot == null) unavailable() }

    fun register() {
        active?.clear()
        active = this
        main.postDelayed(abandoned, 5000)
        if (!disabled) main.postDelayed(timeout, 2500)
    }

    fun listen(update: (Bitmap?) -> Unit) {
        main.removeCallbacks(abandoned)
        listener = update
        if (shot != null || disabled || consumed) update(shot?.preview)
    }

    @RequiresApi(31)
    fun accept(state: VoiceInteractionSession.AssistState) {
        if (disabled || consumed || handled) return
        handled = true
        if (state.count != 1) return unavailable()
        val structure = state.assistStructure ?: return unavailable()
        val source = runCatching { state.assistData?.getString(Intent.EXTRA_ASSIST_PACKAGE) }.getOrNull()
        worker.execute {
            val result = runCatching { AssistantScreenReader.read(app, structure) }.getOrNull()
            main.post {
                if (consumed) return@post
                if (result == null || source != null && source != result.packageName) return@post unavailable()
                screen = result
                prepareImage()
            }
        }
    }

    fun image(value: Bitmap?) {
        if (disabled || consumed) return
        bitmap = value ?: return unavailable()
        prepareImage()
    }

    private fun prepareImage() {
        val data = screen ?: return
        val raw = bitmap ?: return
        bitmap = null
        worker.execute {
            if (consumed) return@execute
            val encoded = runCatching { AssistantScreenshot.prepare(raw, data) }.getOrNull()
            main.post {
                if (consumed) return@post
                if (encoded == null) return@post unavailable()
                main.removeCallbacks(timeout)
                shot = encoded
                listener?.invoke(encoded.preview)
            }
        }
    }

    private fun unavailable() {
        listener?.invoke(null)
        discard()
    }

    /** Fail closed if the role, keyguard or app policy changed after opening. */
    fun attachment(): AssistantScreenshot? {
        val data = screen ?: return null
        if (closed || active !== this || AssistantSettings.isDefault(app) != true ||
            !AssistantScreenReader.allowed(app, data.packageName)
        ) return null
        return shot
    }

    fun applyEdit(source: AssistantScreenshot, result: AssistantScreenshot): Boolean {
        if (attachment() !== source || result.original !== source.original) return false
        shot = result
        return true
    }

    fun discard() {
        consumed = true
        main.removeCallbacks(timeout)
        screen = null
        bitmap = null
        shot = null
        listener = null
    }

    fun clear() {
        if (closed) return
        closed = true
        main.removeCallbacks(abandoned)
        if (active === this) active = null
        unavailable()
    }

    fun close() {
        if (closed) return
        clear()
        finish()
    }

    companion object {
        const val EXTRA = "dsh.assistant.window"
        private var active: AssistantCapture? = null
        internal val worker = Executors.newSingleThreadExecutor()

        fun from(intent: Intent): AssistantCapture? = active?.takeIf {
            it.listener == null && it.id == intent.getStringExtra(EXTRA)
        }
    }
}
