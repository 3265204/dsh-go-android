package dsh.app.icons

import dsh.app.icons.LauncherIcons.MIST
import dsh.app.icons.LauncherIcons.STATE_DEFAULT
import dsh.app.icons.LauncherIcons.STATE_DISABLED
import dsh.app.icons.LauncherIcons.STATE_ENABLED
import dsh.app.icons.LauncherIcons.appearanceRefresh
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.w3c.dom.Element

class LauncherIconsTest {
    @Test fun bothRefreshStatesKeepTheCommonTargetEnabled() {
        val xml = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val activities = xml.getElementsByTagName("activity")
        val main = (0 until activities.length).map { activities.item(it) as Element }
            .single { it.getAttribute("android:name") == ".MainActivity" }
        assertTrue(main.getAttribute("android:enabled") in listOf("", "true"))
        val aliases = xml.getElementsByTagName("activity-alias")
        val targets = (0 until aliases.length).map { aliases.item(it) as Element }
            .associate { "dsh.app" + it.getAttribute("android:name") to it.getAttribute("android:targetActivity") }
        for (alias in LauncherIcons.aliases) assertEquals(".MainActivity", targets[alias.className])
    }

    @Test fun onlyRealModeChangesRequestARefresh() {
        assertEquals(STATE_ENABLED, appearanceRefresh(MIST, true, STATE_DEFAULT))
        assertEquals(STATE_DEFAULT, appearanceRefresh(MIST, false, STATE_ENABLED))
        assertNull(appearanceRefresh(MIST, true, STATE_ENABLED))
        assertNull(appearanceRefresh(MIST, false, STATE_DEFAULT))
        for (dark in listOf(true, false)) {
            for (state in listOf(STATE_DISABLED, 3, 4, -1)) assertNull(appearanceRefresh(MIST, dark, state))
        }
    }

    @Test fun fixedIconsIgnoreModeChangesAndReturningToAutomaticCatchesUp() {
        for (fixed in LauncherIcons.variants - MIST) {
            assertNull(appearanceRefresh(fixed, true, STATE_DEFAULT))
            assertNull(appearanceRefresh(fixed, false, STATE_ENABLED))
        }
        assertEquals(STATE_ENABLED, appearanceRefresh(MIST, true, STATE_DEFAULT))
    }

    @Test fun bothAutomaticEntriesKeepTheirLauncherComponentAndShortcuts() {
        for (active in listOf(LauncherIcons.ORIGINAL, LauncherIcons.MIST_ALT)) {
            val state = { name: String ->
                when {
                    active === LauncherIcons.ORIGINAL -> STATE_DEFAULT
                    name == LauncherIcons.ORIGINAL.className -> STATE_DISABLED
                    name == active.className -> STATE_ENABLED
                    else -> STATE_DEFAULT
                }
            }
            var main = STATE_DEFAULT
            for (dark in listOf(true, true, false, true, false)) {
                val plan = LauncherIcons.settlePlan(state, MIST, originalInUse = true)
                assertTrue(plan.isEmpty)
                assertSame(active, plan.target)
                main = appearanceRefresh(plan.target.variant, dark, main) ?: main
                assertEquals(if (dark) STATE_ENABLED else STATE_DEFAULT, main)
            }
        }
    }
}
