package dsh.app.phone.a11y

import org.junit.Assert.*
import org.junit.Test

class LocalOcrRefinementTest {
    private val label = LocalOcrResult.Line("系统更亲", 100, 60, 180, 82, .55f)
    private val original = LocalOcrResult.Recognized(listOf(label))
    private val clearer = label.copy(text = "系统更新", left = 102, top = 61, confidence = .74f)

    @Test fun improvesOnlyTheTextOfTheSameLabelInTheOriginalFrame() {
        var passes = 0
        val result = LocalOcrRefinement.refine(original, 1000, 3500) {
            assertEquals(1350L, it)
            passes++
            LocalOcrResult.Recognized(listOf(clearer))
        }
        val padded = clearer.copy(left = 90, right = 190, top = 58, bottom = 84)
        assertEquals(result, LocalOcrRefinement.refine(original, 1000, 3500) {
            LocalOcrResult.Recognized(listOf(padded))
        })
        val inserted = LocalOcrResult.Recognized(listOf(label.copy(text = "系统更前新")))
        assertEquals(result, LocalOcrRefinement.refine(inserted, 1000, 3500) {
            LocalOcrResult.Recognized(listOf(clearer))
        })
        assertEquals(1, passes)
        assertEquals(LocalOcrResult.Recognized(listOf(label.copy(text = clearer.text, confidence = clearer.confidence))), result)
    }

    @Test fun twoUncertainReadingsRequireIndependentGeometryEvidence() {
        val uncertain = LocalOcrResult.Recognized(listOf(clearer.copy(confidence = .62f)))
        assertSame(original, LocalOcrRefinement.refine(original, 0, 2500) { uncertain })
        val extra = LocalOcrResult.Recognized(listOf(label.copy(text = "系统更前新")))
        assertEquals(clearer.text,
            (LocalOcrRefinement.refine(extra, 0, 2500) { uncertain } as LocalOcrResult.Recognized).lines.single().text)
        val unrelated = LocalOcrResult.Recognized(listOf(label.copy(text = "状态更新")))
        assertSame(unrelated, LocalOcrRefinement.refine(unrelated, 0, 2500) { uncertain })
    }

    @Test fun doesNotSpendAnotherPassOnOrdinaryPagesHighConfidenceOrPrivateText() {
        val skip = listOf(
            LocalOcrResult.Unavailable(LocalOcrResult.Reason.DISABLED),
            LocalOcrResult.Failed(LocalOcrResult.Failure.ENGINE),
            LocalOcrResult.Recognized(emptyList()),
            LocalOcrResult.Recognized(listOf(label, clearer)),
        ) + listOf(
            label.copy(confidence = .95f), label.copy(confidence = null), label.copy(confidence = 0f),
            label.copy(text = "验证码"), label.copy(text = "密 码"), label.copy(text = "删除"),
            label.copy(text = "123456"), label.copy(text = "Payment"), label.copy(text = "An entire paragraph"),
        ).map { LocalOcrResult.Recognized(listOf(it)) }
        for (item in skip) assertSame(item, LocalOcrRefinement.refine(item, 0, 2500) { error("unexpected pass") })
        assertSame(original, LocalOcrRefinement.refine(original, 2300, 2500) { error("insufficient time") })
    }

    @Test fun ambiguousOrLatePassNeverMovesAnElementOrLosesTheFirstReading() {
        val other = listOf(
            clearer.copy(confidence = .56f), clearer.copy(confidence = null),
            clearer.copy(left = 171, right = 250), clearer.copy(top = 90, bottom = 112),
            clearer.copy(right = 400), clearer.copy(text = "123456"), clearer.copy(text = "其他页面"),
        ).map { LocalOcrResult.Recognized(listOf(it)) } + listOf(
            LocalOcrResult.Recognized(emptyList()),
            LocalOcrResult.Recognized(listOf(label, clearer)),
            LocalOcrResult.Unavailable(LocalOcrResult.Reason.DEADLINE),
            LocalOcrResult.Failed(LocalOcrResult.Failure.ENGINE),
        )
        for (item in other) assertSame(original, LocalOcrRefinement.refine(original, 0, 2500) { item })
    }

    private val title = label.copy(text = "Information", top = 10, bottom = 31, confidence = .94f)
    private val page = LocalOcrResult.Recognized(listOf(title, label))

    @Test fun sparsePageChecksOnlyOneUncertainLabelAndKeepsTheOriginalBounds() {
        val passes = mutableListOf<Int>()
        val result = LocalOcrRefinement.reviewPage(page, 100L, 2_500L) { limit, source, size ->
            assertSame(label, source)
            assertEquals(450L, limit)
            passes += size
            LocalOcrResult.Recognized(listOf(clearer.copy(confidence = if (size == 32) .61f else .63f)))
        }
        assertEquals(listOf(24, 32), passes)
        assertEquals(LocalOcrResult.Recognized(listOf(title,
            label.copy(text = clearer.text, confidence = .61f))), result)
    }

    @Test fun normalizedLabelUsesTheOriginalPixelsAndRoundsPrivacyBoundsOutward() {
        val source = label.copy(left = 281, top = 775, right = 441, bottom = 814)
        val crop = checkNotNull(LocalOcrRefinement.Crop.around(source, 720, 1600, 24))
        assertEquals(listOf(262, 762, 460, 827), listOf(crop.left, crop.top, crop.right, crop.bottom))
        assertEquals(121, crop.width)
        assertEquals(40, crop.height)
        val box = source.copy(text = "验证码", left = 12, top = 8, right = 109, bottom = 32)
        val restored = crop.restore(LocalOcrResult.Recognized(listOf(box))) as LocalOcrResult.Recognized
        assertEquals(box.copy(left = 281, top = 775, right = 441, bottom = 814), restored.lines.single())
        assertTrue(LocalOcrVisual.redactions(restored, 720, 1600, 720, 1600).omitImage)
        val corner = checkNotNull(LocalOcrRefinement.Crop.around(label.copy(left = 0, top = 0,
            right = 80, bottom = 22), 80, 22, 32))
        assertEquals(0, corner.left)
        assertEquals(22, corner.bottom)
        assertNull(LocalOcrRefinement.Crop.around(label, 120, 200, 24))
        assertNull(LocalOcrRefinement.Crop.around(label.copy(right = 5000), 6000, 200, 32))
        assertNull(LocalOcrRefinement.Crop.around(label.copy(bottom = 60), 200, 200, 32))
    }

    @Test fun mixedConfidenceNeedsAgreementStrongPrimaryAndImprovedAverage() {
        fun pair(a: Float, b: Float) = LocalOcrRefinement.reviewPage(page, 0, 2500) { _, _, size ->
            LocalOcrResult.Recognized(listOf(clearer.copy(confidence = if (size == 24) a else b)))
        }
        assertEquals(label.copy(text = clearer.text, confidence = .52f),
            (pair(.70f, .52f) as LocalOcrResult.Recognized).lines.last())
        assertSame(page, pair(.62f, .55f))
        assertSame(page, pair(.90f, .48f))
        assertSame(page, pair(.54f, .91f))
        assertSame(page, pair(.70f, Float.NaN))
        val stronger = label.copy(confidence = .62f)
        val initial = LocalOcrResult.Recognized(listOf(title, stronger))
        assertSame(initial, LocalOcrRefinement.reviewPage(initial, 0, 2500) { _, _, size ->
            LocalOcrResult.Recognized(listOf(clearer.copy(confidence = if (size == 24) .68f else .52f)))
        })
    }

    @Test fun aConflictingOrWeakerSecondReadingCannotChangeAnotherLine() {
        val alternatives = listOf(
            listOf(clearer.copy(text = "系统更正")), listOf(clearer.copy(left = 1100, right = 1200)),
            listOf(clearer.copy(confidence = .22f)), listOf(clearer, clearer), listOf(clearer.copy(text = "其他页面")))
        for (other in alternatives) {
            assertSame(page, LocalOcrRefinement.reviewPage(page, 0L, 2_500L) { _, _, size ->
                LocalOcrResult.Recognized(if (size == 32) other else listOf(clearer))
            })
        }
        assertSame(page, LocalOcrRefinement.reviewPage(page, 0L, 2_500L) { _, _, size ->
            assertEquals(24, size)
            page
        })
    }

    @Test fun aPrivateCrowdedOrAmbiguousPageDoesNotTriggerAnExtraRead() {
        for (other in listOf(listOf(label), List(9) { title } + label, listOf(title, label, clearer.copy(confidence = .4f)),
            listOf(title.copy(text = "验证码"), label), listOf(title, clearer), listOf(title.copy(top = 60, bottom = 80), label))) {
            val first = LocalOcrResult.Recognized(other)
            assertSame(first, LocalOcrRefinement.reviewPage(first, 0L, 2_500L) { _, _, _ -> error("unexpected retry") })
        }
        assertSame(page, LocalOcrRefinement.reviewPage(page, 0L, 430L) { _, _, _ -> error("too late") })
    }

    @Test fun aNewPrivacyClueOrRevocationAlwaysSurvivesTheExtraRead() {
        val secret = LocalOcrResult.Recognized(listOf(title.copy(text = "验证码"), clearer))
        val cancelled = LocalOcrResult.Unavailable(LocalOcrResult.Reason.CANCELLED)
        for (item in listOf(secret, cancelled)) {
            assertSame(item, LocalOcrRefinement.reviewPage(page, 0L, 2_500L) { _, _, size ->
                if (size == 32) item else LocalOcrResult.Recognized(listOf(clearer))
            })
        }
    }

    @Test fun cancellationAndPrivacyEvidenceOverrideTheEarlierLabel() {
        for (reason in listOf(LocalOcrResult.Reason.DISABLED, LocalOcrResult.Reason.CANCELLED)) {
            val revoked = LocalOcrResult.Unavailable(reason)
            assertSame(revoked, LocalOcrRefinement.refine(original, 0, 2500) { revoked })
        }
        val secret = LocalOcrResult.Recognized(listOf(label.copy(text = "验证码", confidence = .3f)))
        val result = LocalOcrRefinement.refine(original, 0, 2500) { secret }
        assertSame(secret, result)
        assertTrue(LocalOcrVisual.redactions(result, 720, 1600, 720, 1600).omitImage)
        val sensitive = LocalOcrResult.Recognized(listOf(label.copy(text = "付款", confidence = .2f)))
        assertSame(sensitive, LocalOcrRefinement.refine(original, 0, 2500) { sensitive })
    }
}
