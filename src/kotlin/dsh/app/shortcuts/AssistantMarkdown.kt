package dsh.app.shortcuts

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.text.Spannable
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ClickableSpan
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.View
import android.widget.TextView
import androidx.core.graphics.ColorUtils
import dsh.app.theme.NativePopupPalette
import io.noties.markwon.AbstractMarkwonPlugin
import io.noties.markwon.Markwon
import io.noties.markwon.MarkwonSpansFactory
import io.noties.markwon.SoftBreakAddsNewLinePlugin
import io.noties.markwon.core.CoreProps
import io.noties.markwon.core.MarkwonTheme
import io.noties.markwon.ext.strikethrough.StrikethroughPlugin
import io.noties.markwon.ext.tables.TableAwareMovementMethod
import io.noties.markwon.ext.tables.TablePlugin
import io.noties.markwon.ext.tables.TableTheme
import org.commonmark.ext.gfm.tables.TableBlock
import org.commonmark.ext.gfm.tables.TableHead
import org.commonmark.node.AbstractVisitor
import org.commonmark.node.CustomBlock
import org.commonmark.node.Link
import org.commonmark.node.Node
import org.commonmark.node.Paragraph
import org.commonmark.node.StrongEmphasis
import org.commonmark.node.Text
import java.util.concurrent.Executor
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/** Text spans only. Do not fetch images, execute rich fences or dispatch model URLs to Android. */
internal class AssistantMarkdown(
    context: Context,
    palette: NativePopupPalette,
    openPage: (String) -> Unit,
    private val executor: Executor,
) {
    private val renderer by lazy {
        val density = context.resources.displayMetrics.density
        fun dp(value: Int) = (density * value).roundToInt()
        val tint = ColorUtils.blendARGB(palette.surface, palette.accent, .12f)
        val table = TableTheme.buildWithDefaults(context)
            .tableCellPadding(dp(6))
            .tableHeaderRowBackgroundColor(tint)
            .tableBorderColor(ColorUtils.blendARGB(palette.surface, palette.ink, .18f))
            .build()
        Markwon.builder(context)
            .usePlugin(SoftBreakAddsNewLinePlugin.create())
            .usePlugin(StrikethroughPlugin.create())
            .usePlugin(TablePlugin.create(table))
            .usePlugin(object : AbstractMarkwonPlugin() {
                override fun beforeRender(node: Node) = node.accept(WideTables)

                override fun configureTheme(builder: MarkwonTheme.Builder) {
                    builder.headingTextSizeMultipliers(floatArrayOf(1.36f, 1.25f, 1.15f, 1.1f, 1f, 1f))
                        .headingBreakHeight(0)
                        .blockMargin(dp(20))
                        .blockQuoteWidth(dp(3))
                        .blockQuoteColor(palette.accent)
                        .listItemColor(palette.accent)
                        .codeTextColor(palette.ink)
                        .codeBackgroundColor(tint)
                        .codeBlockMargin(dp(10))
                        .codeBlockBackgroundColor(ColorUtils.blendARGB(palette.surface, palette.ink, .06f))
                }

                override fun configureSpansFactory(builder: MarkwonSpansFactory.Builder) {
                    builder.setFactory(Link::class.java) { _, props ->
                        val url = CoreProps.LINK_DESTINATION.require(props)
                        if (assistantPageId(url) == null) null else object : ClickableSpan() {
                            override fun onClick(widget: View) = openPage(url)
                        }
                    }
                }
            })
            .build()
    }

    fun render(source: String, apply: (Spanned) -> Unit) {
        executor.execute {
            // The fallback is the same already-redacted reply, never the original host message.
            val parsed = try {
                renderer.toMarkdown(source)
            } catch (_: RuntimeException) {
                SpannableString(source)
            } catch (_: StackOverflowError) {
                SpannableString(source)
            }
            if (Looper.myLooper() === Looper.getMainLooper()) apply(parsed) else main.post { apply(parsed) }
        }
    }

    fun bind(view: TextView, parsed: Spanned) = renderer.setParsedMarkdown(view, parsed)

    companion object {
        private val main = Handler(Looper.getMainLooper())
        // The tables plugin has a stateful visitor. Render one document at a time off the UI thread.
        val worker: Executor = Executors.newSingleThreadExecutor { Thread(it, "dsh-assistant-markdown") }
    }
}

// Markwon divides the available width by the column count before subtracting cell padding.
// On a phone, wider tables need wrapping rows so every cell still has room for its text.
private object WideTables : AbstractVisitor() {
    private fun Node.children() = generateSequence(firstChild) { it.next }

    override fun visit(block: CustomBlock) {
        if (block !is TableBlock) return super.visit(block)
        val header = block.firstChild?.firstChild ?: return
        if (header.children().take(6).count() <= 5) return
        for (section in block.children()) {
            for (row in section.children()) {
                val line = Paragraph()
                val content = if (section is TableHead) StrongEmphasis().also { line.appendChild(it) } else line
                for (cell in row.children()) {
                    if (cell.previous != null) content.appendChild(Text("   /   "))
                    while (cell.firstChild != null) content.appendChild(cell.firstChild)
                }
                block.insertBefore(line)
            }
        }
        block.unlink()
    }
}

/** One view per accepted turn. A late parse can never overwrite the next turn's reply. */
internal class AssistantAnswer(context: Context, private val markdown: AssistantMarkdown) : TextView(context) {
    private var latest: String? = null
    private var rendering = false

    fun showReply(value: String) {
        if (latest == value) return
        latest = value
        if (!rendering) display(value)
    }

    private fun display(source: String) {
        if (source.isEmpty()) {
            text = ""
            visibility = GONE
            return
        }
        rendering = true
        markdown.render(source) { parsed ->
            rendering = false
            val next = latest ?: return@render
            // Coalesce stream deltas instead of queuing a full parse per token.
            if (next.startsWith(source)) {
                markdown.bind(this, parsed)
                visibility = if (parsed.isEmpty()) GONE else VISIBLE
            }
            if (next != source) display(next)
        }
    }

    override fun onDetachedFromWindow() {
        latest = null
        super.onDetachedFromWindow()
    }

    // Leave Android's selectable-text movement method intact. Only a short tap on link text
    // opens a page, never a drag, long press or tap on empty space after the last word.
    private val taps = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
        override fun onSingleTapUp(event: MotionEvent): Boolean {
            val buffer = text as? Spannable ?: return false
            val lines = layout ?: return false
            val x = event.x - totalPaddingLeft + scrollX
            val y = event.y - totalPaddingTop + scrollY
            if (y < 0 || y >= lines.height) return false
            val line = lines.getLineForVertical(y.toInt())
            if (x < lines.getLineLeft(line) || x > lines.getLineRight(line)) return false
            if (TableAwareMovementMethod.handleTableRowTouchEvent(this@AssistantAnswer, buffer, event)) return true
            val offset = lines.getOffsetForHorizontal(line, x)
            val link = buffer.getSpans(offset, offset, ClickableSpan::class.java).singleOrNull() ?: return false
            link.onClick(this@AssistantAnswer)
            return true
        }
    })

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val handled = super.onTouchEvent(event)
        return taps.onTouchEvent(event) || handled
    }
}
