package dsh.app.phone

import org.junit.Assert.assertEquals
import org.junit.Test

class PhoneFirstEnableTest {
    @Test fun legacyChoicesDoNotGrantFullAccess() {
        for (key in listOf("always", "silent", "task", "unknown")) {
            assertEquals(ConfirmMode.ASK, PhonePolicies.fromMap(mapOf("confirmMode" to key)).confirmMode)
        }
        assertEquals(ConfirmMode.ASK, PhonePolicies().confirmMode)
    }
}
