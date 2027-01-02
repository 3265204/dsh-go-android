package dsh.app.shortcuts

import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

class AssistantActivityTest {
    @Test fun sessionIsSystemBoundAndCanProvideUnlockedAssistOnAndroid12AndLater() {
        val parser = DocumentBuilderFactory.newInstance().newDocumentBuilder()
        val services = parser.parse(File("src/main/AndroidManifest.xml")).getElementsByTagName("service")
        val entries = (0 until services.length).map { services.item(it) as Element }
        for (name in listOf("AssistantService", "AssistantSessionService")) {
            val service = entries.single { it.getAttribute("android:name") == ".shortcuts.$name" }
            assertEquals("android.permission.BIND_VOICE_INTERACTION", service.getAttribute("android:permission"))
            assertEquals("@bool/assistant_session_enabled", service.getAttribute("android:enabled"))
            if (name == "AssistantService") {
                val metadata = service.getElementsByTagName("meta-data").item(0) as Element
                assertEquals("android.voice_interaction", metadata.getAttribute("android:name"))
                assertEquals("@xml/assistant_service", metadata.getAttribute("android:resource"))
            }
        }
        val info = parser.parse(File("src/main/res/xml/assistant_service.xml")).documentElement
        assertEquals("voice-interaction-service", info.tagName)
        assertEquals("dsh.app.shortcuts.AssistantSessionService", info.getAttribute("android:sessionService"))
        assertEquals("true", info.getAttribute("android:supportsAssist"))
        assertEquals("false", info.getAttribute("android:supportsLaunchVoiceAssistFromKeyguard"))
        assertEquals(true, info.getAttribute("android:recognitionService").isNotBlank())
        for ((path, enabled) in listOf("values/assistant_theme" to "false", "values-v31/assistant" to "true")) {
            val gate = parser.parse(File("src/main/res/$path.xml")).getElementsByTagName("bool").item(0) as Element
            assertEquals("assistant_session_enabled", gate.getAttribute("name"))
            assertEquals(enabled, gate.textContent)
        }
    }

    @Test fun onlyTheDedicatedActivityAcceptsPublicAssistRequests() {
        val xml = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        fun Element.names(tag: String): List<String> {
            val nodes = getElementsByTagName(tag)
            return (0 until nodes.length).map { (nodes.item(it) as Element).getAttribute("android:name") }
        }
        val nodes = xml.getElementsByTagName("activity")
        val activities = (0 until nodes.length).map { nodes.item(it) as Element }
        val assistant = activities.single { Intent.ACTION_ASSIST in it.names("action") }
        assertEquals(".shortcuts.AssistantActivity", assistant.getAttribute("android:name"))
        assertEquals("true", assistant.getAttribute("android:exported"))
        assertEquals("android.permission.ACCESS_VOICE_INTERACTION_SERVICE", assistant.getAttribute("android:permission"))
        assertEquals("true", assistant.getAttribute("android:excludeFromRecents"))
        assertEquals(false, assistant.getAttribute("android:noHistory").toBoolean())
        assertEquals("singleTask", assistant.getAttribute("android:launchMode"))
        assertEquals("\${applicationId}.assistant", assistant.getAttribute("android:taskAffinity"))
        assertEquals("@style/AssistantTheme", assistant.getAttribute("android:theme"))
        assertEquals(listOf(Intent.ACTION_ASSIST), assistant.names("action"))
        assertEquals(listOf(Intent.CATEGORY_DEFAULT), assistant.names("category"))
        val shortcuts = activities.single { it.getAttribute("android:name") == ".shortcuts.EntryActivity" }
        assertEquals("false", shortcuts.getAttribute("android:exported"))
    }
}
