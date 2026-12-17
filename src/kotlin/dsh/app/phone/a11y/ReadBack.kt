package dsh.app.phone.a11y

/** Null belongs to a published image; OCR-only evidence must retain exactly its original ON epoch. */
internal fun mainOcrEpochCurrent(observationEpoch: Long?, enabledEpoch: Long?): Boolean =
    observationEpoch == null || observationEpoch == enabledEpoch

internal enum class ReadBackMatch { SAME, FORMATTED, EMPTY, DIFFERENT, UNKNOWN }

/**
 * How a `type` read-back compares with the requested text; null means the node could not be
 * refreshed. Submitted text keeps word and line boundaries, but padding and repeated spaces
 * do not make an otherwise matching read-back fail.
 */
internal fun readBackMatch(got: String?, expected: String, ignoreSpaces: Boolean = true): ReadBackMatch = when {
    got == null -> ReadBackMatch.UNKNOWN
    got == expected -> ReadBackMatch.SAME
    got.isEmpty() -> ReadBackMatch.EMPTY
    typedForm(got, ignoreSpaces) == typedForm(expected, ignoreSpaces) -> ReadBackMatch.FORMATTED
    else -> ReadBackMatch.DIFFERENT
}

/** Fields reformat what they get (138 0013 8000, 12×3, full-width digits); compare without that. */
private fun typedForm(s: String, ignoreSpaces: Boolean): String = buildString {
    for ((i, c) in s.withIndex()) {
        // Invisible marks such as U+200E; the joiners U+200C/U+200D change what is shown, so they count.
        if (Character.getType(c) == Character.FORMAT.toInt() && c != '‌' && c != '‍') continue
        if (!ignoreSpaces && c in "\n\r\u000B\u000C\u0085\u2028\u2029") {
            // A CRLF is one line break; every other vertical separator stands on its own.
            if (c != '\r' || s.getOrNull(i + 1) != '\n') append('\n')
            continue
        }
        if (c.isWhitespace()) {
            if (!ignoreSpaces && isNotEmpty() && last() != ' ') append(' ')
            continue
        }
        append(when (c) {
            in '\uFF01'..'\uFF5E' -> c - 0xFEE0
            '\u2212', '\u2010', '\u2011' -> '-'
            '\u00D7' -> '*'
            '\u00F7' -> '/'
            else -> c
        })
    }
}.trim(' ')

/** What `type` says before any submit, for a read-back that did not contradict the text. */
internal fun typedNote(name: String, match: ReadBackMatch): String = when (match) {
    // l10n:keep agent screen result
    ReadBackMatch.SAME -> "已在「$name」输入，回读一致。"
    // l10n:keep agent screen result
    ReadBackMatch.FORMATTED -> "已在「$name」输入，回读一致（应用调整了写法）。"
    // vivo's calculator display reads "" while showing 12+30: empty is "cannot see", not "nothing there".
    // l10n:keep agent screen result
    else -> "已在「$name」输入，但读回来是空的：这个应用可能不把框里的字交给读屏（比如计算器的显示屏），无法确认内容。不要重复输入，能截图就截图核对。"
}

/** Bind the bounded original-wrapper sample to the observed absolute node/F1 selection. */
internal fun focusSampleMatchesSelection(sample: FocusReadback.Sample?, start: Int, end: Int): Boolean {
    if (sample == null || sample.offset < 0 || start < 0 || end < 0 || sample.text.length > 4096 ||
        sample.selectionStart !in 0..sample.text.length || sample.selectionEnd !in 0..sample.text.length) return false
    fun boundary(at: Int): Boolean = when (at) {
        0 -> sample.text.isEmpty() || !Character.isLowSurrogate(sample.text[0])
        sample.text.length -> !Character.isHighSurrogate(sample.text[at - 1])
        else -> !(Character.isHighSurrogate(sample.text[at - 1]) && Character.isLowSurrogate(sample.text[at]))
    }
    return boundary(sample.selectionStart) && boundary(sample.selectionEnd) &&
        sample.offset.toLong() + sample.selectionStart == start.toLong() &&
        sample.offset.toLong() + sample.selectionEnd == end.toLong()
}
