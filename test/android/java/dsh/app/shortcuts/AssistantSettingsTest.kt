package dsh.app.shortcuts

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AssistantSettingsTest {
    @Test fun acceptsCanonicalPageLinksAndNormalizesOnlyTheSchemeAndHost() {
        for (id in listOf("settings", "engine", "models", "system-permissions", "agent-team", "phone-unlocks")) {
            assertEquals(id, assistantPageId("dshgo://open/$id"))
        }
        assertEquals("settings", assistantPageId("DSHGO://OPEN/settings/"))
    }

    @Test fun rejectsOtherSchemesHostsAndAuthorities() {
        for (url in listOf(
            "https://open/settings", "intent://open/settings", "file:///settings", "dshgo:open/settings",
            "dshgo://install/settings", "dshgo://open.example/settings", "dshgo://open./settings",
            "dshgo://name@open/settings", "dshgo://open@host/settings", "dshgo://open:443/settings",
        )) assertNull(url, assistantPageId(url))
    }

    @Test fun rejectsExtraSegmentsQueriesFragmentsAndEncodedOrMalformedPaths() {
        for (path in listOf(
            "", "/", "//settings", "/settings//", "/settings/engine", "/settings/../engine",
            "/settings?", "/settings?next=engine", "/settings#", "/settings#models",
            "/%73ettings", "/settings%2Fengine", "/settings%3Fok", "/settings\\engine",
            "/Settings", "/-settings", "/settings-", "/settings--engine", "/settings ", "/settings\n",
            "/" + "x".repeat(300),
        )) assertNull(path, assistantPageId("dshgo://open$path"))
        assertNull(assistantPageId(" dshgo://open/settings"))
    }
}
