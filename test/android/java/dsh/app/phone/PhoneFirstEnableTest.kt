package dsh.app.phone

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PhoneFirstEnableTest {
    @Test fun consentIsOnlyADefaultForTheFirstActivation() {
        assertEquals(ConfirmMode.ALWAYS, initialPhoneConfirmMode(useRoutineDefault = true, hasStoredState = false))
        assertNull(initialPhoneConfirmMode(useRoutineDefault = false, hasStoredState = false))
        assertNull(initialPhoneConfirmMode(useRoutineDefault = true, hasStoredState = true))
        assertEquals(ConfirmMode.ASK, PhonePolicies().confirmMode)
    }
}
