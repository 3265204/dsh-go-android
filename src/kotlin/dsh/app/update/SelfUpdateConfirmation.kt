package dsh.app.update

import android.app.Activity
import android.app.Dialog
import android.os.Handler
import android.widget.Button
import dsh.app.i18n.AppStrings
import dsh.app.theme.NativePopupChrome
import java.util.concurrent.CompletableFuture
import java.util.concurrent.TimeUnit

/** A foreground, one-attempt native confirmation; never inherits phone-task waivers. */
internal class SelfUpdateConfirmation(
    private val main: Handler,
    private val activity: () -> Activity?,
) {
    private class Request(val host: Activity, val answer: CompletableFuture<Boolean>) {
        var dialog: Dialog? = null
    }
    // Only the main thread owns the visible request.
    private var visible: Request? = null

    fun ask(title: Int, message: String, positive: Int, allowed: () -> Boolean = { true }): Boolean {
        val answer = CompletableFuture<Boolean>()
        var request: Request? = null
        main.post {
            val host = activity()
            if (answer.isDone || !allowed() || visible != null || host == null || host.isFinishing ||
                host.isDestroyed || !host.hasWindowFocus()) {
                answer.complete(false)
                return@post
            }
            val current = Request(host, answer)
            request = current
            visible = current
            try {
                val chrome = NativePopupChrome(host)
                val dialog = Dialog(host)
                current.dialog = dialog
                chrome.prepareWindow(dialog)
                dialog.setContentView(chrome.card {
                    addView(chrome.heading(AppStrings.get(host, title)))
                    addView(chrome.body(message))
                    addView(chrome.action(Button(host).apply {
                        text = AppStrings.get(host, positive)
                        isAllCaps = false
                        setOnClickListener {
                            val valid = allowed() && visible === current && activity() === host &&
                                !host.isFinishing && !host.isDestroyed
                            answer.complete(valid)
                            dialog.dismiss()
                        }
                    }, primary = true), chrome.actionLayout())
                    addView(chrome.action(Button(host).apply {
                        text = AppStrings.context(host).getString(android.R.string.cancel)
                        isAllCaps = false
                        setOnClickListener { answer.complete(false); dialog.dismiss() }
                    }, primary = false), chrome.actionLayout())
                })
                dialog.setCanceledOnTouchOutside(true)
                dialog.setOnCancelListener { answer.complete(false) }
                dialog.setOnDismissListener {
                    answer.complete(false)
                    if (visible === current) visible = null
                }
                dialog.show()
                chrome.fitWindow(dialog)
            } catch (_: RuntimeException) {
                if (visible === current) visible = null
                answer.complete(false)
            }
        }
        return try {
            answer.get(90, TimeUnit.SECONDS) && allowed() && request?.let {
                activity() === it.host && !it.host.isFinishing && !it.host.isDestroyed
            } == true
        } catch (_: Exception) {
            false
        } finally {
            answer.complete(false)
            main.post {
                val current = request
                if (current != null && visible === current) {
                    visible = null
                    current.dialog?.dismiss()
                }
            }
        }
    }

    fun cancelPending() {
        main.post {
            val current = visible ?: return@post
            visible = null
            current.answer.complete(false)
            current.dialog?.dismiss()
        }
    }
}
