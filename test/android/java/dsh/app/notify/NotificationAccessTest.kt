package dsh.app.notify

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NotificationAccessTest {
    @Test fun onlyTheFirstAppWideTapRequestsPermissionOnAndroid13AndLater() {
        for (sdk in listOf(33, 34, 35, 36)) {
            val denied = NotificationAccess(sdk, granted = false, appEnabled = false)
            assertTrue(denied.shouldRequest(channel = null, asked = false))
            assertFalse(denied.shouldRequest(channel = "attention", asked = false))
            assertFalse(denied.shouldRequest(channel = null, asked = true))
            assertFalse(denied.enabled)
            assertFalse(denied.copy(appEnabled = true).enabled)
            val granted = denied.copy(granted = true, appEnabled = true)
            assertTrue(granted.enabled)
            assertFalse(granted.shouldRequest(channel = null, asked = false))
            assertFalse(granted.copy(appEnabled = false).enabled)
        }
    }

    @Test fun olderPhonesOnlyUseTheNotificationSwitch() {
        for (sdk in listOf(26, 29, 32)) {
            val access = NotificationAccess(sdk, granted = false, appEnabled = true)
            assertFalse(access.shouldRequest(channel = null, asked = false))
            assertTrue(access.enabled)
            assertFalse(access.copy(appEnabled = false).enabled)
        }
    }
}
