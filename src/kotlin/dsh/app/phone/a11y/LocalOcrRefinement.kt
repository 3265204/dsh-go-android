package dsh.app.phone.a11y

import dsh.app.phone.SafetyRules
import kotlin.math.abs

/** Optional checks for one uncertain label. Never recapture, combine frames or move a target. */
internal object LocalOcrRefinement {
    private const val CHECK_MS = 350L
    private const val RESERVE_MS = 100L
    private const val CONFIDENCE_LIMIT = .65f
    private const val MIN_GAIN = .02f

    fun refine(first: LocalOcrResult, now: Long, deadline: Long, enhance: (Long) -> LocalOcrResult): LocalOcrResult {
        val line = (first as? LocalOcrResult.Recognized)?.lines?.singleOrNull() ?: return first
        val confidence = line.confidence ?: return first
        if (deadline - now < CHECK_MS + RESERVE_MS || !confidence.isFinite() ||
            confidence <= 0f || confidence >= CONFIDENCE_LIMIT || !ordinaryLabel(line.text)) return first
        val second = enhance(now + CHECK_MS)
        if (second is LocalOcrResult.Unavailable &&
            (second.reason == LocalOcrResult.Reason.CANCELLED || second.reason == LocalOcrResult.Reason.DISABLED)) return second
        if (second !is LocalOcrResult.Recognized) return first
        // Privacy and confirmation clues from the same pixels always go through the usual masking path.
        if (second.lines.any { isProtected(it.text) }) return second
        val candidate = second.lines.singleOrNull() ?: return first
        val score = candidate.confidence ?: return first
        if (!score.isFinite() || score < confidence + MIN_GAIN ||
            !ordinaryLabel(candidate.text) || !sameRegion(line, candidate) ||
            !singleCorrection(line, candidate, score)) return first
        return LocalOcrResult.Recognized(listOf(line.copy(text = candidate.text, confidence = candidate.confidence)))
    }

    /** A private resampling of the same pixels. Project every box back before safety checks. */
    class Crop private constructor(val left: Int, val top: Int, val right: Int, val bottom: Int,
                                   val width: Int, val height: Int) {
        fun restore(result: LocalOcrResult): LocalOcrResult {
            if (result !is LocalOcrResult.Recognized) return result
            val w = (right - left).toLong()
            val h = (bottom - top).toLong()
            // Round outwards so a privacy box cannot shrink in the inverse transform.
            return LocalOcrResult.Recognized(result.lines.map { line ->
                line.copy(left = left + (line.left * w / width).toInt(),
                    top = top + (line.top * h / height).toInt(),
                    right = left + ((line.right * w + width - 1) / width).toInt(),
                    bottom = top + ((line.bottom * h + height - 1) / height).toInt())
            })
        }

        companion object {
            fun around(label: LocalOcrResult.Line, frameWidth: Int, frameHeight: Int, textHeight: Int): Crop? {
                if (label.left < 0 || label.top < 0 || label.right > frameWidth || label.bottom > frameHeight ||
                    label.right <= label.left || label.bottom <= label.top) return null
                val h = label.bottom - label.top
                val left = (label.left - h / 2).coerceAtLeast(0)
                val top = (label.top - h / 3).coerceAtLeast(0)
                val right = label.right + minOf(h / 2, frameWidth - label.right)
                val bottom = label.bottom + minOf(h / 3, frameHeight - label.bottom)
                val scale = textHeight.toFloat() / h
                val width = ((right - left) * scale).toInt()
                val height = ((bottom - top) * scale).toInt()
                if (width !in 32..512 || height !in 32..64) return null
                return Crop(left, top, right, bottom, width, height)
            }
        }
    }

    /** Sparse mixed-language pages can have one doubtful label under a clear heading.
     * Both independent checks share one allowance and must agree on the same location. */
    fun reviewPage(first: LocalOcrResult, now: Long, deadline: Long,
                   review: (limit: Long, label: LocalOcrResult.Line, textHeight: Int) -> LocalOcrResult): LocalOcrResult {
        val lines = (first as? LocalOcrResult.Recognized)?.lines ?: return first
        if (lines.size !in 2..8 || deadline - now < CHECK_MS + RESERVE_MS) return first
        val label = lines.singleOrNull { line ->
            val score = line.confidence
            score != null && score > 0f && score < CONFIDENCE_LIMIT && line.text.length in 2..8 &&
                line.text.all { Character.isIdeographic(it.code) }
        } ?: return first
        if (lines.any { isProtected(it.text) || isProtected(it.text.replace(" ", "")) ||
                it !== label && it.left < label.right && label.left < it.right &&
                    it.top < label.bottom && label.top < it.bottom }) return first
        val original = checkNotNull(label.confidence)
        var correction: LocalOcrResult.Line? = null
        for (size in intArrayOf(24, 32)) {
            val result = review(now + CHECK_MS, label, size)
            if (result is LocalOcrResult.Unavailable &&
                (result.reason == LocalOcrResult.Reason.CANCELLED || result.reason == LocalOcrResult.Reason.DISABLED)) return result
            if (result !is LocalOcrResult.Recognized) return first
            if (result.lines.any { isProtected(it.text) || isProtected(it.text.replace(" ", "")) }) return result
            val candidate = result.lines.singleOrNull()?.takeIf { sameRegion(it, label) } ?: return first
            val score = candidate.confidence ?: return first
            if (!score.isFinite() || score !in 0f..1f || candidate.text.length != label.text.length ||
                !candidate.text.all { Character.isIdeographic(it.code) } ||
                candidate.text.indices.count { candidate.text[it] != label.text[it] } != 1) return first
            val previous = correction
            if (previous == null) {
                if (score < original + MIN_GAIN) return first
                correction = candidate
            } else {
                if (candidate.text != previous.text) return first
                val primary = checkNotNull(previous.confidence)
                // A weaker corroboration needs a strong first correction and a net gain across scales.
                if (score < original + MIN_GAIN &&
                    (primary < CONFIDENCE_LIMIT || score < .5f || (primary + score) / 2 < original + MIN_GAIN)) return first
                val confirmed = label.copy(text = candidate.text, confidence = minOf(score, primary))
                return LocalOcrResult.Recognized(lines.map { if (it === label) confirmed else it })
            }
        }
        return first
    }

    private fun isProtected(text: String): Boolean = LocalOcrVisual.hasSecretLabel(text) ||
        SafetyRules.sensitiveWord(text) != null || ScreenMask.mask(text) != text

    private fun ordinaryLabel(text: String): Boolean = text.length in 2..12 &&
        text.all { it.isLetter() || it == ' ' } && !isProtected(text) && !isProtected(text.replace(" ", ""))

    private fun singleCorrection(first: LocalOcrResult.Line, second: LocalOcrResult.Line, score: Float): Boolean {
        val a = first.text.replace(" ", "")
        val b = second.text.replace(" ", "")
        if (a == b || abs(a.length - b.length) > 1 ||
            a.commonPrefixWith(b).length + a.commonSuffixWith(b).length < maxOf(a.length, b.length) - 1) return false
        if (score >= CONFIDENCE_LIMIT) return true
        // Two uncertain readings cannot settle a substitution. For full-width ideographs only,
        // the original box also gives evidence for a missing or duplicated glyph.
        if (a.length == b.length || !(a + b).all { Character.isIdeographic(it.code) }) return false
        val width = first.right - first.left
        val height = first.bottom - first.top
        return abs(width - b.length * height) < abs(width - a.length * height)
    }

    private fun sameRegion(a: LocalOcrResult.Line, b: LocalOcrResult.Line): Boolean {
        val width = minOf(a.right, b.right) - maxOf(a.left, b.left)
        val height = minOf(a.bottom, b.bottom) - maxOf(a.top, b.top)
        // Extra padding on all four edges can shrink area overlap despite identical text centres.
        return width.toLong() * 4 >= maxOf(a.right - a.left, b.right - b.left) * 3L &&
            height.toLong() * 4 >= maxOf(a.bottom - a.top, b.bottom - b.top) * 3L
    }
}
