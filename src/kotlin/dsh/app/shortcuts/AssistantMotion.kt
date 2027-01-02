package dsh.app.shortcuts

import android.animation.ValueAnimator
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.View
import android.view.animation.PathInterpolator
import android.widget.FrameLayout
import androidx.core.animation.doOnEnd
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsAnimationCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout

/** The parent tracks the IME. Only the card and the dim behind it participate in the sheet motion. */
internal class AssistantMotion(private val panel: View, private val card: View) {
    private val scrim = ColorDrawable(Color.BLACK).apply { alpha = 0 }
    private var animator: ValueAnimator? = null
    private var entered = false
    var closing = false
        private set

    fun install(root: FrameLayout) {
        root.background = scrim
        root.clipToPadding = false
        card.alpha = 0f
        val ime = WindowInsetsCompat.Type.ime()
        val types = WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout() or ime
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val safe = insets.getInsets(types)
            view.setPadding(safe.left, safe.top, safe.right, safe.bottom)
            insets
        }
        ViewCompat.setWindowInsetsAnimationCallback(root, object : WindowInsetsAnimationCompat.Callback(DISPATCH_MODE_STOP) {
            override fun onProgress(
                insets: WindowInsetsCompat,
                runningAnimations: MutableList<WindowInsetsAnimationCompat>,
            ): WindowInsetsCompat {
                if (runningAnimations.any { it.typeMask and ime != 0 }) {
                    panel.translationY = (root.paddingBottom - insets.getInsets(types).bottom).toFloat()
                }
                return insets
            }

            override fun onEnd(animation: WindowInsetsAnimationCompat) {
                if (animation.typeMask and ime != 0) panel.translationY = 0f
            }
        })
    }

    fun enter() {
        if (entered || closing) return
        entered = true
        card.doOnLayout {
            // Start on the first focused frame. A cold launch can spend several frames in layout.
            card.postOnAnimation {
                if (!closing && card.isAttachedToWindow) move(1f, 380, PathInterpolator(.2f, 0f, 0f, 1f)) {}
            }
        }
    }

    fun exit(done: () -> Unit) {
        closing = true
        move(0f, 260, PathInterpolator(.3f, 0f, .8f, .15f), done)
    }

    private fun move(to: Float, millis: Long, curve: PathInterpolator, done: () -> Unit) {
        cancel()
        card.pivotX = card.width / 2f
        card.pivotY = card.height.toFloat()
        val distance = card.height + 16 * card.resources.displayMetrics.density
        fun position(progress: Float) {
            card.translationY = (1f - progress) * distance
            card.alpha = progress
            card.scaleX = .93f + .07f * progress
            card.scaleY = card.scaleX
            scrim.alpha = (72 * progress).toInt()
        }
        if (!ValueAnimator.areAnimatorsEnabled() || card.alpha == to || !card.isAttachedToWindow) {
            position(to)
            return done()
        }
        position(card.alpha)
        animator = ValueAnimator.ofFloat(card.alpha, to).apply {
            duration = millis
            interpolator = curve
            addUpdateListener { position(it.animatedValue as Float) }
            doOnEnd { done() }
            start()
        }
    }

    private fun cancel() {
        animator?.removeAllListeners()
        animator?.cancel()
        animator = null
    }

    fun dispose() {
        closing = true
        cancel()
    }
}
