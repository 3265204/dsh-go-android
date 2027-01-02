package dsh.app.icons

import dsh.app.BuildConfig
import dsh.app.icons.LauncherIcons.MIST
import dsh.app.icons.LauncherIcons.STATE_DEFAULT
import dsh.app.icons.LauncherIcons.STATE_DISABLED
import dsh.app.icons.LauncherIcons.STATE_ENABLED
import dsh.app.icons.LauncherIcons.appearanceRefresh
import dsh.app.shortcuts.EntryActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.w3c.dom.Element

class LauncherIconsTest {
    @Test fun upgradeNotifiesTheLauncherWithoutChangingTheAlias() {
        assertEquals(STATE_ENABLED, LauncherIcons.upgradeRefresh(STATE_DEFAULT))
        assertEquals(STATE_DEFAULT, LauncherIcons.upgradeRefresh(STATE_ENABLED))
        for (blocked in listOf(STATE_DISABLED, 3, 4, -1)) assertNull(LauncherIcons.upgradeRefresh(blocked))
        val xml = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val receivers = xml.getElementsByTagName("receiver")
        val upgrade = (0 until receivers.length).map { receivers.item(it) as Element }
            .single { it.getAttribute("android:name") == ".icons.LauncherUpgradeReceiver" }
        assertEquals("false", upgrade.getAttribute("android:exported"))
        val action = upgrade.getElementsByTagName("action").item(0) as Element
        assertEquals("android.intent.action.MY_PACKAGE_REPLACED", action.getAttribute("android:name"))
    }

    @Test fun launcherEntriesUseTheShortNameAndCurrentWhale() {
        val parser = DocumentBuilderFactory.newInstance().newDocumentBuilder()
        val xml = parser.parse(File("src/main/AndroidManifest.xml"))
        val app = xml.getElementsByTagName("application").item(0) as Element
        assertEquals("\${appLabel}", app.getAttribute("android:label"))
        for ((dir, name) in listOf("values" to "Minnow", "values-zh" to "小鱼同学")) {
            val labels = parser.parse(File("src/main/res/$dir/entry_strings.xml")).getElementsByTagName("string")
            val names = (0 until labels.length).map { labels.item(it) as Element }
                .associate { it.getAttribute("name") to it.textContent }
            assertEquals(name, names["app_name"])
            assertEquals("$name Dev", names["test_app_name"])
            assertEquals("$name Run", names["run_app_name"])
        }
        val aliases = xml.getElementsByTagName("activity-alias")
        assertEquals(LauncherIcons.aliases.size, aliases.length)
        for (i in 0 until aliases.length) {
            val alias = aliases.item(i) as Element
            assertEquals("\${launcherLabel}", alias.getAttribute("android:label"))
            for (attr in listOf("android:icon", "android:roundIcon")) {
                val icon = alias.getAttribute(attr).removePrefix("@mipmap/")
                val adaptive = parser.parse(File("src/main/res/mipmap-anydpi-v26/$icon.xml"))
                for (part in listOf("foreground", "monochrome")) {
                    val layer = adaptive.getElementsByTagName(part).item(0) as Element
                    val asset = layer.getAttribute("android:drawable").removePrefix("@drawable/")
                    val path = File("src/main/res/drawable/$asset.xml").readText()
                    assertTrue(asset, path.contains("@string/brand_whale_dorsal"))
                    assertTrue(asset, path.contains("@string/brand_whale_eye"))
                }
            }
        }
    }

    @Test fun staticShortcutAndNativeActionsBelongToTheSelectedPackage() {
        val base = BuildConfig.BASE_APPLICATION_ID
        val pkg = BuildConfig.APPLICATION_ID
        assertEquals(if (BuildConfig.LEGACY_BUILD) "dsh.go.android" else "app.littlefish.android", base)
        if (BuildConfig.LEGACY_BUILD) {
            assertEquals(base, pkg)
            assertEquals("1.1.4", BuildConfig.VERSION_NAME)
        } else {
            val version = File("../../pubspec.yaml").readLines().single { it.startsWith("version:") }
            assertEquals(version.substringAfter(':').substringBefore('+').trim(), BuildConfig.VERSION_NAME)
        }
        assertTrue(pkg in setOf(base, "$base.test", "$base.run"))
        assertEquals(pkg != "$base.test", BuildConfig.SELF_UPDATE_ENABLED)
        assertEquals("$pkg.action.NEW_CHAT", EntryActivity.ACTION_NEW_CHAT)
        val shortcuts = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/res/xml/shortcuts.xml"))
        val intent = shortcuts.getElementsByTagName("intent").item(0) as Element
        assertEquals("app.littlefish.android", intent.getAttribute("android:targetPackage"))
        assertEquals("app.littlefish.android.action.NEW_CHAT", intent.getAttribute("android:action"))
    }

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
