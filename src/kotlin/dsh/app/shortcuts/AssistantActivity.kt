package dsh.app.shortcuts

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.Toast
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.links.LinkTrampolineActivity
import java.io.File
import java.util.UUID
import java.util.concurrent.CountDownLatch

/** Receives only a local window handle. Screen data never comes from the launching intent. */
class AssistantActivity : Activity() {
    internal val windowId = UUID.randomUUID().toString()
    internal val hidden = CountDownLatch(1)
    @Volatile internal var sessionId: String? = null
        private set
    private lateinit var panel: AssistantPanel
    private var capture: AssistantCapture? = null
    private var editor: AssistantEditor? = null
    private var resumeKeyboard = false
    private var submitted = ""
    private var pendingDraft: String? = null
    private var recorder: AssistantRecorder? = null
    private var awaitingMic = false
    private var voiceAtLaunch = false
    private var resumed = false
    private var take: Any? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null || intent.action != Intent.ACTION_ASSIST ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0 ||
            getSystemService(KeyguardManager::class.java)?.isDeviceLocked == true
        ) {
            return finish()
        }
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val dictate = if (File(filesDir, "assistant-voice/sensevoice-v1/ready").isFile) ::dictate else null
        voiceAtLaunch = dictate != null &&
            getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getBoolean("flutter.assistant_voice_mode", false) &&
            AssistantSettings.isDefault(this) == true
        if (voiceAtLaunch) {
            window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE or
                WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_HIDDEN)
        }
        panel = AssistantPanel(this, ::dismissPanel, ::expand, ::send, dictate, onPage = ::openPage) {
            AssistantBridge.stop(this)
        }
        capture = AssistantCapture.from(intent)?.also {
            val automatic = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getBoolean("flutter.assistant_attach_screen", false)
            panel.bindScreen(it, automatic, ::editScreen) {
                if (!closing && AssistantSettings.open(this)) dismissPanel()
            }
        }
        val root = FrameLayout(this)
        root.addView(panel, FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)
        panel.motion.install(root)
        setContentView(root)
        if (Build.VERSION.SDK_INT >= 33) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT) {
                handleBack()
            }
        }
        AssistantBridge.attach(this)
        if (!voiceAtLaunch) panel.focusInput()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_ASSIST && !closing && editor == null && take == null && !awaitingMic) {
            panel.focusInput()
        }
    }

    private fun editScreen() {
        if (closing || editor != null) return
        val capture = capture ?: return
        val source = capture.attachment() ?: return
        val root = panel.parent as FrameLayout
        resumeKeyboard = ViewCompat.getRootWindowInsets(root)?.isVisible(WindowInsetsCompat.Type.ime()) == true
        recorder?.stop()
        getSystemService(InputMethodManager::class.java)?.hideSoftInputFromWindow(panel.windowToken, 0)
        val view = AssistantEditor(this, source) { result ->
            if (result != null && capture.applyEdit(source, result)) panel.edited(result)
            closeEditor()
        }
        editor = view
        panel.visibility = View.INVISIBLE
        root.addView(view, FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)
        view.requestFocus()
    }

    private fun closeEditor() {
        val view = editor ?: return
        editor = null
        (view.parent as FrameLayout).removeView(view)
        panel.visibility = View.VISIBLE
        if (resumeKeyboard && !closing) panel.focusInput()
    }

    private fun send(text: String) {
        if (closing || editor != null) return
        val attach = panel.attachScreen
        val attachment = if (attach) capture?.attachment() else null
        if (attach && attachment == null) {
            panel.clearScreen()
            panel.voiceStatus(AppStrings.get(this, R.string.assistant_screen_changed))
            return
        }
        submitted = text
        pendingDraft = panel.draft
        render("starting")
        AssistantBridge.send(this, text, attachment)
    }

    private fun dictate() {
        if (!resumed || closing || !hasWindowFocus() || awaitingMic) return
        recorder?.let {
            it.stop()
            return
        }
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            awaitingMic = true
            requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MIC_REQUEST)
        } else startRecording()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != MIC_REQUEST || !awaitingMic || closing) return
        if (grantResults.firstOrNull() != PackageManager.PERMISSION_GRANTED) {
            awaitingMic = false
            panel.voiceStatus(AppStrings.get(this, R.string.assistant_mic_denied), onNotice = {
                openTarget(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
            })
            panel.focusInput()
        } else maybeStartVoice()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        maybeStartVoice()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) maybeStartVoice()
        else if (recorder != null) cancelVoice()
    }

    private fun maybeStartVoice() {
        if (!resumed || !hasWindowFocus() || closing) return
        // A permission dialog, rotation or a repeated assist gesture must not start a second take.
        if (voiceAtLaunch) {
            voiceAtLaunch = false
            dictate()
            return
        }
        if (awaitingMic && checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            startRecording()
        }
    }

    private fun startRecording() {
        awaitingMic = false
        if (isFinishing || getSystemService(KeyguardManager::class.java)?.isKeyguardLocked == true ||
            getSystemService(PowerManager::class.java)?.isInteractive != true
        ) return
        val recording = Any()
        take = recording
        val input = AssistantRecorder(onLevel = panel::voiceLevel) { pcm ->
            recorder = null
            if (pcm == null) {
                take = null
                panel.voiceStatus(AppStrings.get(this, R.string.assistant_mic_error))
            } else {
                panel.voiceStatus(AppStrings.get(this, R.string.assistant_decoding), decoding = true)
                AssistantBridge.transcribe(this, pcm) { text ->
                    if (recording !== take || !resumed) return@transcribe
                    take = null
                    if (text.isNullOrBlank()) panel.voiceStatus(AppStrings.get(this, R.string.assistant_mic_error))
                    else {
                        panel.voiceStatus()
                        panel.insertDictation(text)
                    }
                }
            }
        }
        if (input.start()) {
            recorder = input
            panel.voiceStatus(AppStrings.get(this, R.string.assistant_listening), listening = true)
        } else {
            take = null
            panel.voiceStatus(AppStrings.get(this, R.string.assistant_mic_error))
        }
    }

    private fun cancelVoice() {
        if (take != null) {
            take = null
            recorder?.cancel()
            recorder = null
            panel.voiceStatus()
        }
    }

    override fun onPause() {
        resumed = false
        voiceAtLaunch = false
        cancelVoice()
        super.onPause()
    }

    private fun expand() {
        if (closing) return
        val target = sessionId?.let { EntryActivity.openChat(this, it, null) } ?: EntryActivity.openApp(this)
        startActivity(target)
        dismissPanel()
    }

    private fun openPage(url: String) {
        val id = assistantPageId(url) ?: return
        // The normal page router waits for Home (including first-run onboarding).
        val uri = Uri.parse("dshgo://open/$id")
        openTarget(Intent(Intent.ACTION_VIEW, uri, this, LinkTrampolineActivity::class.java))
    }

    private fun openTarget(target: Intent) {
        if (!resumed || closing || editor != null) return
        try {
            startActivity(target)
        } catch (_: RuntimeException) {
            Toast.makeText(this, AppStrings.get(this, R.string.assistant_open_failed), Toast.LENGTH_SHORT).show()
            return
        }
        dismissPanel()
    }

    internal fun render(
        phase: String,
        session: String? = null,
        reply: String = "",
        accepted: Boolean = false,
        canStop: Boolean = false,
    ) {
        if (closing) return
        if (!session.isNullOrBlank()) sessionId = session
        // Only an acknowledged send starts a row. Two consecutive questions can be identical.
        val newQuestion = submitted.takeIf { accepted && pendingDraft != null }
        if (newQuestion != null) {
            capture?.discard()
            panel.clearScreen()
            if (panel.draft == pendingDraft) panel.clearInput()
            pendingDraft = null
        }
        val status = when (phase) {
            "starting" -> R.string.assistant_starting
            "sending" -> R.string.assistant_sending
            "running" -> if (reply.isEmpty()) R.string.assistant_working else null
            "confirm" -> R.string.assistant_confirm
            "done" -> if (reply.isEmpty()) R.string.assistant_no_text else null
            "stopped" -> R.string.assistant_stopped
            "setup" -> R.string.assistant_setup
            "imageUnsupported" -> {
                capture?.discard()
                panel.clearScreen()
                R.string.assistant_choose_model
            }
            "error" -> if (accepted) R.string.assistant_failed else R.string.assistant_check_engine
            else -> R.string.assistant_failed
        }
        val page = when (status) {
            R.string.assistant_setup -> "dshgo://open/settings"
            R.string.assistant_choose_model -> "dshgo://open/models"
            R.string.assistant_check_engine -> "dshgo://open/engine"
            else -> null
        }
        val busy = phase == "starting" || phase == "sending" || phase == "running" || phase == "confirm"
        panel.render(newQuestion, reply.takeIf { accepted }, status?.let { AppStrings.get(this, it) }.orEmpty(),
            busy, canStop, onNotice = page?.let { url -> { openPage(url) } })
    }

    internal val closing get() = isFinishing || !::panel.isInitialized || panel.motion.closing

    override fun dispatchTouchEvent(ev: MotionEvent): Boolean = closing || super.dispatchTouchEvent(ev)

    @Deprecated("Legacy back dispatch through Android 12")
    override fun onBackPressed() = handleBack()

    private fun handleBack() = if (editor != null) closeEditor() else dismissPanel()

    internal fun dismissPanel() {
        if (closing) return
        cancelVoice()
        getSystemService(InputMethodManager::class.java)?.hideSoftInputFromWindow(panel.windowToken, 0)
        panel.motion.exit {
            finish()
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    override fun onStop() {
        super.onStop()
        // A permission screen can temporarily cover the entire activity.
        if (awaitingMic && !isFinishing) return
        capture?.close()
        capture = null
        if (!isFinishing) finish()
        AssistantBridge.detach(this)
        hidden.countDown()
    }

    override fun onDestroy() {
        if (::panel.isInitialized) panel.motion.dispose()
        AssistantBridge.detach(this)
        hidden.countDown()
        super.onDestroy()
    }

    private companion object {
        const val MIC_REQUEST = 271
    }
}
