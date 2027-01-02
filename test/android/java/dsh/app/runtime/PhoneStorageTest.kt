package dsh.app.runtime

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

class PhoneStorageTest {
    @Test fun directPathsUseLegacyWriteOnlyOnDevicesWhereItWorks() {
        for (sdk in listOf(26, 28, 29)) {
            val initial = PhoneStorageAccess(sdk, legacyMode = sdk == 29, writePermission = false, allFiles = false)
            assertTrue(initial.canRequestWrite)
            assertFalse(initial.granted)
            assertFalse(initial.requiresAllFilesAccess)
            val allowed = PhoneStorageAccess(sdk, legacyMode = sdk == 29, writePermission = true, allFiles = false)
            assertTrue(allowed.granted)
            assertFalse(allowed.canRequestWrite)
        }
        val scoped = PhoneStorageAccess(29, legacyMode = false, writePermission = true, allFiles = false)
        assertFalse(scoped.granted)
        assertFalse(scoped.canRequestWrite)
        assertFalse(scoped.requiresAllFilesAccess)
    }

    @Test fun android11Through16IgnoreStaleLegacyGrantsAndNeverRetryTheWritePrompt() {
        for (sdk in listOf(30, 32, 33, 34, 35, 36)) {
            for (write in listOf(false, true)) {
                val denied = PhoneStorageAccess(sdk, legacyMode = true, writePermission = write, allFiles = false)
                assertTrue(denied.requiresAllFilesAccess)
                assertFalse(denied.granted)
                assertFalse(denied.permission)
                assertFalse(denied.legacy)
                assertFalse(denied.canRequestWrite)
            }
            val allowed = PhoneStorageAccess(sdk, legacyMode = false, writePermission = false, allFiles = true)
            assertTrue(allowed.granted)
            assertFalse(allowed.canRequestWrite)
        }
    }

    @Test fun manifestKeepsAndroid10LegacyAccessAndLimitsObsoletePermissions() {
        val manifest = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val nodes = manifest.getElementsByTagName("uses-permission")
        val limits = (0 until nodes.length).map { nodes.item(it) as Element }
            .associate { it.getAttribute("android:name") to it.getAttribute("android:maxSdkVersion") }
        assertEquals("29", limits["android.permission.WRITE_EXTERNAL_STORAGE"])
        assertEquals("32", limits["android.permission.READ_EXTERNAL_STORAGE"])
        assertEquals("", limits["android.permission.MANAGE_EXTERNAL_STORAGE"])
        val app = manifest.getElementsByTagName("application").item(0) as Element
        assertEquals("true", app.getAttribute("android:requestLegacyExternalStorage"))
    }
}
