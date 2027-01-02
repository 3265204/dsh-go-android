@file:Suppress("DEPRECATION")

package dsh.app.phone

import android.os.Bundle
import android.os.Parcel
import android.os.PowerManager
import android.os.SystemClock
import android.test.InstrumentationTestCase
import dsh.app.phone.a11y.MlKitLocalOcr
import dsh.app.phone.background.BackgroundDisplay
import dsh.app.phone.background.PrivilegedChannel
import dsh.app.phone.background.Proto
import java.io.DataInputStream
import java.io.File

/** Run verified synthetic VD receipts through the app's actual decoder, OCR and publication rules. */
class DndPageReadTest : InstrumentationTestCase() {
    private class Page(private val response: Bundle) : PrivilegedChannel {
        override val backgroundLimit = 1
        override fun alive() = true
        override fun close() = Unit

        override fun execute(request: Bundle, beforeSend: () -> Unit): Bundle {
            beforeSend()
            return Bundle().apply {
                putBoolean(Proto.OK, true)
                when (request.getString(Proto.OP)) {
                    Proto.OP_PROBE -> putInt(Proto.BACKGROUND_COORDINATES, 1)
                    Proto.OP_LAUNCH -> {
                        putBoolean(Proto.SCOPE_ACCEPTED, true)
                        putInt(Proto.DISPLAY_ID, response.getInt(Proto.DISPLAY_ID))
                        putInt(Proto.TARGET_IDENTITY_VERSION, 1)
                        putString(Proto.PKG, response.getString(Proto.PKG))
                        putInt(Proto.TARGET_UID, response.getInt(Proto.TARGET_UID))
                        putInt(Proto.BACKGROUND_OPEN_EVIDENCE, 1)
                    }
                    Proto.OP_OBSERVE -> {
                        check(request.getBoolean(Proto.WANT_IMAGE))
                        check(request.getString(Proto.PKG) == response.getString(Proto.PKG))
                        putAll(response)
                    }
                    Proto.OP_RELEASE -> {
                        putInt(Proto.RELEASE_RECEIPT, 1)
                        putBoolean("released", true)
                        putBoolean(Proto.TASK_SCOPE_EMPTY, true)
                    }
                    else -> error("Only fixture reads are permitted")
                }
                putString(Proto.OWNER, request.getString(Proto.OWNER))
                putInt(Proto.OWNER_SCOPE_VERSION, 1)
            }
        }
    }

    fun testFixturePages() {
        val context = instrumentation.targetContext
        check(context.packageName == "app.littlefish.android.test")
        val inputs = listOf("portrait", "landscape").associateWith {
            File(context.dataDir, "dnd-pages-$it.bin")
        }.filterValues { it.exists() }
        if (inputs.isEmpty()) return // The host runner verifies the exact set of requested pages.
        val power = context.getSystemService(PowerManager::class.java)
        val cpu = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "dsh.test:pages")
        cpu.acquire(80_000)
        try {
            val host = MlKitLocalOcr.get(context)
            val latePages = mutableListOf<Bundle>()
            val missing = inputs.mapValues { (direction, file) -> checkPages(host, direction, file, latePages) }
            assertTrue("Incomplete page matches $missing", missing.values.all { it.isEmpty() })
            host.setEnabled(false)
            try {
                for (page in latePages) withPage(host, page) { driver ->
                    val noOcr = driver.observe(detail = false, image = false, automaticImage = true)
                    assertNotNull(noOcr.image)
                    assertFalse(noOcr.text.filterNot(Char::isWhitespace).contains("系统更新"))
                }
            } finally { host.setEnabled(true) }
        } finally {
            if (cpu.isHeld) cpu.release()
            inputs.values.forEach { it.delete() }
        }
    }

    private fun withPage(host: MlKitLocalOcr, response: Bundle, check: (BackgroundDisplay) -> Unit) {
        val app = PhoneAppIdentity(checkNotNull(response.getString(Proto.PKG)), response.getInt(Proto.TARGET_UID))
        val peer = Page(response)
        val driver = BackgroundDisplay({ peer }, { true }, { it(); true },
            localOcr = host, localOcrAllowed = { it == app })
        try {
            assertTrue(driver.open(app).backgroundOpenConfirmed)
            check(driver)
        } finally { assertTrue(driver.release()) }
    }

    private fun checkPages(host: MlKitLocalOcr, direction: String, input: File,
                           latePages: MutableList<Bundle>): Set<Int> {
        val apps = listOf("readable", "canvas", "mixed", "late").map { "dsh.fixture.$it" }
        val passed = mutableSetOf<Int>()
        val seen = mutableSetOf<Int>()
        DataInputStream(input.inputStream().buffered()).use { stream ->
            while (stream.available() > 0) {
                val index = stream.readInt()
                check(index in apps.indices && seen.add(index))
                val size = stream.readInt()
                check(size in 1..(8 * 1024 * 1024))
                val bytes = ByteArray(size)
                stream.readFully(bytes)
                val parcel = Parcel.obtain()
                val response = try {
                    parcel.unmarshall(bytes, 0, size)
                    parcel.setDataPosition(0)
                    checkNotNull(parcel.readBundle(javaClass.classLoader))
                } finally { parcel.recycle() }
                check(response.getString(Proto.PKG) == apps[index] && response.getBoolean(Proto.COORDINATE_SCOPE_KNOWN))
                check(response.getBoolean(Proto.TREE_COMPLETE) && !response.getBoolean(Proto.SECURE))
                withPage(host, response) { driver ->
                    val start = SystemClock.uptimeMillis()
                    val frame = driver.observe(detail = false, image = false, automaticImage = true)
                    val duration = SystemClock.uptimeMillis() - start
                    val text = frame.text.filterNot(Char::isWhitespace)
                    val title = text.contains("OpenCamera", ignoreCase = true)
                    val body = text.contains("系统更新")
                    val needsImage = index != 0
                    if (title && body && frame.poorTree == needsImage && (frame.image != null) == needsImage)
                        passed += index
                    instrumentation.sendStatus(2, Bundle().apply {
                        putString("dndPage", "$direction $index $duration $title $body ${frame.poorTree} ${frame.image != null}")
                    })
                    if (index == apps.lastIndex) {
                        // Explicit text-only reads may use the local model but cannot publish pixels.
                        val textOnly = driver.observe(detail = false, image = false)
                        assertNull(textOnly.image)
                        assertTrue(textOnly.text.filterNot(Char::isWhitespace).contains("系统更新"))
                        latePages += response
                    }
                }
            }
        }
        return apps.indices.toSet() - passed
    }
}
