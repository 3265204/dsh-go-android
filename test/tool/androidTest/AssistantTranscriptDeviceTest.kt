@file:Suppress("DEPRECATION")

package dsh.app.shortcuts

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.SystemClock
import android.test.InstrumentationTestCase
import android.text.Spanned
import android.text.style.ClickableSpan
import android.text.style.StrikethroughSpan
import android.view.ContextThemeWrapper
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import dsh.app.R
import dsh.app.theme.NativePopupPalette
import io.noties.markwon.core.spans.BlockQuoteSpan
import io.noties.markwon.core.spans.BulletListItemSpan
import io.noties.markwon.core.spans.CodeBlockSpan
import io.noties.markwon.core.spans.CodeSpan
import io.noties.markwon.core.spans.HeadingSpan
import io.noties.markwon.core.spans.StrongEmphasisSpan
import io.noties.markwon.ext.tables.TableSpan
import java.util.concurrent.Executor

/** Synthetic text only, with no assistant, network, microphone or screenshot permissions. */
class AssistantTranscriptDeviceTest : InstrumentationTestCase() {
    private fun transcript(
        worker: Executor = Executor { it.run() },
        onPage: (String) -> Unit = {},
    ): AssistantTranscript {
        val context = ContextThemeWrapper(instrumentation.targetContext, R.style.AssistantTheme)
        val palette = NativePopupPalette(Color.WHITE, Color.BLACK, Color.BLUE, Color.WHITE)
        return AssistantTranscript(context, palette, Color.GRAY, onPage, worker)
    }

    private fun AssistantTranscript.layoutAt(h: Int = 390) {
        fun exact(px: Int) = View.MeasureSpec.makeMeasureSpec(px, View.MeasureSpec.EXACTLY)
        measure(exact(740), exact(h))
        layout(0, 0, 740, h)
    }

    fun testStatusNeverReplacesHistoryAndIdenticalPromptsStayDistinct() = runTestOnUiThread {
        val chat = transcript()
        val rows = chat.getChildAt(0) as LinearLayout
        fun shown() = (0 until rows.childCount).map { rows.getChildAt(it) as TextView }
            .filter { it.visibility == View.VISIBLE }.map { it.text.toString() }
        chat.update("Again", "First", "")
        chat.update(null, null, "Waiting")
        chat.update(null, null, "Failed")
        assertEquals(listOf("Again", "First", "Failed"), shown())
        chat.update("Again", "", "Running")
        chat.update(null, "Se", "")
        chat.update(null, "Second", "")
        assertEquals(listOf("Again", "First", "Again", "Second"), shown())
        assertEquals(View.GONE, transcript().visibility)
    }

    fun testOnlyAnswersRenderMarkdownAndOnlyPageLinksAreInteractive() = runTestOnUiThread {
        val opened = mutableListOf<String>()
        val chat = transcript { opened.add(it) }
        val rows = chat.getChildAt(0) as LinearLayout
        val source = """
            ## Heading
            - **Bold** and `inline` and ~~removed~~

            > Quoted text

            ```kotlin
            val literal = "**source**"
            ```

            | Left | Right |
            | --- | --- |
            | A | B |

            [Settings](dshgo://open/settings) [Blocked](intent://other)
            ![alt](https://example.invalid/image.png)
        """.trimIndent()
        chat.update("**question**", source, "*notice*")
        val answer = rows.getChildAt(1) as TextView
        assertEquals("**question**", (rows.getChildAt(0) as TextView).text.toString())
        assertEquals("*notice*", (rows.getChildAt(2) as TextView).text.toString())
        assertTrue(answer.isTextSelectable)
        val text = answer.text as Spanned
        for (kind in listOf(HeadingSpan::class.java, BulletListItemSpan::class.java, StrongEmphasisSpan::class.java,
            CodeSpan::class.java, StrikethroughSpan::class.java, BlockQuoteSpan::class.java,
            CodeBlockSpan::class.java, TableSpan::class.java)) {
            assertTrue("Missing ${kind.simpleName}", text.getSpans(0, text.length, kind).isNotEmpty())
        }
        assertTrue("**source**" in text && "alt" in text && "##" !in text && "**Bold**" !in text)
        assertTrue(opened.isEmpty())
        val link = text.getSpans(0, text.length, ClickableSpan::class.java).single()
        link.onClick(answer)
        assertEquals(listOf("dshgo://open/settings"), opened)
    }

    fun testWideTablesWrapAsRowsAndKeepTheLastCellLink() = runTestOnUiThread {
        val chat = transcript()
        val values = (1..32).joinToString(" | ")
        val separator = (1..32).joinToString(" | ") { "---" }
        chat.update("Table", "$values | End\n$separator | ---\n$values | [Settings](dshgo://open/settings)", "")
        chat.layoutAt()
        val text = ((chat.getChildAt(0) as LinearLayout).getChildAt(1) as TextView).text as Spanned
        assertTrue("End" in text && "Settings" in text)
        assertEquals(0, text.getSpans(0, text.length, TableSpan::class.java).size)
        assertEquals(1, text.getSpans(0, text.length, ClickableSpan::class.java).size)
    }

    fun testTappingALinkAndReplacingASettingsNotice() = runTestOnUiThread {
        val opened = mutableListOf<String>()
        val chat = transcript { opened.add(it) }
        chat.update("Question", "[Engine](dshgo://open/engine)", "Setup") { opened.add("setup") }
        chat.layoutAt(620)
        val rows = chat.getChildAt(0) as LinearLayout
        val view = rows.getChildAt(1) as TextView
        val y = view.totalPaddingTop + view.layout.getLineBottom(0) / 2f
        fun tap(x: Float) {
            val now = SystemClock.uptimeMillis()
            for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)) {
                val event = MotionEvent.obtain(now, now, action, x, y, 0)
                view.dispatchTouchEvent(event)
                event.recycle()
            }
        }
        tap(view.width - 2f)
        assertTrue(opened.isEmpty())
        tap(view.layout.getLineRight(0) / 2)
        assertEquals(listOf("dshgo://open/engine"), opened)
        val notice = rows.getChildAt(2)
        assertTrue(notice.performClick())
        chat.update(null, null, "Working")
        assertFalse(notice.isClickable)
        assertFalse(notice.performClick())
        assertEquals(listOf("dshgo://open/engine", "setup"), opened)
    }

    fun testStreamingCoalescesWorkAndNeverOverwritesTheNextAnswer() = runTestOnUiThread {
        val jobs = ArrayDeque<Runnable>()
        val chat = transcript(Executor { jobs.addLast(it) })
        val rows = chat.getChildAt(0) as LinearLayout
        chat.update("Q1", "Fir", "")
        chat.update(null, "First **a**", "")
        chat.update(null, "First **answer**", "")
        assertEquals(1, jobs.size)
        chat.update("Q2", "Second", "")
        while (jobs.isNotEmpty()) jobs.removeFirst().run()
        assertEquals("First answer", (rows.getChildAt(1) as TextView).text.toString())
        assertEquals("Second", (rows.getChildAt(3) as TextView).text.toString())
        chat.update(null, "Second", "Done")
        assertTrue(jobs.isEmpty())
    }

    fun testOnlyScrolledHistoryFadesAndReadingPositionSurvivesStreaming() = runTestOnUiThread {
        val chat = transcript()
        val lines = (1..40).joinToString("\n") { "Line $it" }
        chat.update("First", lines, "")
        chat.layoutAt()
        assertTrue(chat.scrollY > chat.verticalFadingEdgeLength)
        chat.scrollTo(0, 0)
        chat.update(null, "$lines\nMore", "")
        chat.layoutAt()
        assertEquals(0, chat.scrollY)

        // A uniform background lets us sample the actual fade independently of font metrics.
        chat.getChildAt(0).setBackgroundColor(Color.BLACK)
        val bitmap = Bitmap.createBitmap(chat.width, chat.height, Bitmap.Config.ARGB_8888)
        fun sample(y: Int) = Color.red(bitmap.getPixel(1, y))
        fun draw() {
            // A parent normally supplies the canvas in the child's scrolled coordinate system.
            chat.draw(Canvas(bitmap).apply { translate(0f, -chat.scrollY.toFloat()) })
        }
        draw()
        assertEquals(0, sample(2))
        chat.update("Next", "Answer", "")
        chat.layoutAt()
        assertFalse(chat.canScrollVertically(1))
        draw()
        val middle = sample(chat.verticalFadingEdgeLength / 2)
        assertTrue("Expected a fade, got ${sample(2)}, $middle", sample(2) > middle && middle > 0)
        assertEquals(0, sample(chat.verticalFadingEdgeLength + 1))
        assertEquals(0, sample(chat.height - 3))
        bitmap.recycle()
        chat.layoutAt(300)
        assertFalse(chat.canScrollVertically(1))
    }
}
