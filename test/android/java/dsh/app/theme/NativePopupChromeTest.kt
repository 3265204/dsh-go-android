package dsh.app.theme

import dsh.app.phone.PhonePromptUi
import dsh.app.phone.PromptChoice
import org.junit.Assert.*
import org.junit.Test

class NativePopupChromeTest {
    @Test fun viewportFitsMeasuredWindowEvenAfterRotationOrKeyboardResize() {
        // A stale portrait report never overrides the newly measured landscape window.
        assertEquals(328, NativePopupChrome.heightLimit(328, 768))
        // The app-owned overlay has a tighter safe region above the keyboard.
        assertEquals(158, NativePopupChrome.heightLimit(328, 158))
        assertEquals(158, NativePopupChrome.heightLimit(null, 158))
        assertEquals(0, NativePopupChrome.heightLimit(0, 158))
        assertEquals(178, NativePopupChrome.popupBottom(320, 20, keyboardTop = 178, minRoom = 120))
        // Do not leave a live consent card squashed behind a large keyboard.
        assertEquals(320, NativePopupChrome.popupBottom(320, 20, keyboardTop = 85, minRoom = 120))
    }

    @Test fun narrowerConsentGetsTheFilledButtonWithoutChangingAvailableAnswers() {
        fun primary(vararg choices: PromptChoice) = PhonePromptUi.primaryChoice(choices.toList())
        assertEquals(PromptChoice.ALLOW_ONCE, primary(PromptChoice.ALLOW_APP, PromptChoice.ALLOW_ONCE, PromptChoice.REJECT))
        assertEquals(PromptChoice.ALLOW_ONCE, primary(PromptChoice.ALLOW_VISUAL, PromptChoice.ALLOW_ONCE, PromptChoice.REJECT))
        assertEquals(PromptChoice.ALLOW_APP, primary(PromptChoice.ALLOW_APP, PromptChoice.REJECT))
        assertEquals(PromptChoice.CONTINUE, primary(PromptChoice.CONTINUE, PromptChoice.STOP))
        assertEquals(PromptChoice.OPEN, primary(PromptChoice.OPEN, PromptChoice.LATER))
    }
}
