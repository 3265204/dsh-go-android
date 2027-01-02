package dsh.app.shortcuts

import dsh.app.phone.PhonePolicies
import dsh.app.phone.PhoneUnlocks
import dsh.app.phone.a11y.Box
import dsh.app.shortcuts.AssistantScreenReader.Node
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AssistantScreenReaderTest {
    private val screen = Box(0, 0, 200, 100)
    private fun read(root: Node, window: Box = screen) =
        AssistantScreenReader.collect("example.app", screen, window, root)

    private fun column(vararg children: Node) = Node(200, 100, count = children.size) { children[it] }

    @Test fun packagePolicyIsIndependentOfPhoneControlUnlocks() {
        val policy = PhonePolicies(denyPackages = listOf("example.private"), unlocks = PhoneUnlocks(ownApp = true))
        fun allowed(pkg: String) = AssistantScreenReader.accepts(pkg, "example.debug", policy)
        assertFalse(allowed("example.private"))
        assertFalse(allowed("app.littlefish.android"))
        assertFalse(allowed("app.littlefish.android.test"))
        assertFalse(allowed("app.littlefish.android.run"))
        assertTrue(allowed("app.littlefish.android.test.other"))
        assertFalse(allowed("example.debug"))
        assertFalse(allowed(""))
        assertFalse(AssistantScreenReader.accepts("com.unionpay", "example.debug", PhonePolicies()))
        assertTrue(allowed("example.app"))
    }

    @Test fun secureAndAmbiguousWindowsRejectedButOrdinaryCanvasIsAvailable() {
        assertNull(read(Node(200, 100, blocked = true)))
        assertNull(read(Node(200, 100, visible = false)))
        assertNull(read(Node(0, 0)))
        assertNull(read(Node(200, 100, sensitive = { true })))
        assertNull(read(Node(100, 100), Box(0, 0, 100, 100)))
        assertEquals(AssistantScreen("example.app", screen, screen, emptyList()), read(Node(200, 100)))
    }

    @Test fun onlyVisibleRowsInsideTheScrolledParentRequireRedaction() {
        val rows = listOf(
            Node(180, 20, top = 0, sensitive = { error("above") }),
            Node(180, 20, top = 20, sensitive = { true }),
            Node(180, 20, top = 60, sensitive = { error("below") }),
            Node(180, 20, top = 40, visible = false, sensitive = { error("hidden") }),
            Node(180, 20, top = 40, left = 180, sensitive = { error("outside") }),
        )
        val list = Node(180, 40, left = 10, top = 10, scrollY = 20, count = rows.size) { rows[it] }
        assertEquals(listOf(Box(10, 10, 190, 30)), read(column(list))!!.masks)
    }

    @Test fun systemBarsCropTheWindowWithoutMovingMasksToLocalCoordinates() {
        val window = Box(3, 9, 198, 89)
        val snapshot = read(Node(195, 80, count = 1) {
            Node(75, 20, left = 10, top = 65, sensitive = { true })
        }, window)!!
        assertEquals(window, snapshot.crop)
        assertEquals(screen, snapshot.display)
        assertEquals(listOf(Box(13, 74, 88, 89)), snapshot.masks)
    }

    @Test fun privateControlsHideTheWholeSubtreeWhileLeavingTheRestOfTheImage() {
        val snapshot = read(column(
            Node(120, 10, blocked = true, count = 1) { error("blocked subtree") },
            Node(120, 10, top = 20, sensitive = { true }, count = 1) { error("private subtree") },
        ))
        assertEquals(listOf(Box(0, 0, 120, 10), Box(0, 20, 120, 30)), snapshot!!.masks)
    }

    @Test fun longTextIsOnlyCheckedForRedactionIncludingAcrossChunkBoundaries() {
        val paragraph = "a".repeat(8190) + " "
        assertFalse(AssistantScreenReader.needsMask(paragraph.repeat(4)))
        assertTrue(AssistantScreenReader.needsMask(paragraph + "OTP 123456"))
        assertTrue(AssistantScreenReader.needsMask(paragraph + "4111 1111 1111 1111"))
        assertTrue(AssistantScreenReader.needsMask("password"))
    }

    @Test fun nestedScaleScrollAndFractionalTranslationRoundMasksOutwards() {
        val scale = floatArrayOf(2f, 0f, 1.25f, 0f, 1.5f, 2.5f, 0f, 0f, 1f)
        val translate = floatArrayOf(1f, 0f, 0.25f, 0f, 1f, 0.5f, 0f, 0f, 1f)
        val group = Node(80, 40, left = 10, top = 5, scrollX = 2, scrollY = 3, matrix = scale, count = 2) {
            if (it == 0) Node(40, 10, left = 5, top = 3)
            else Node(8, 10, left = 5, top = 9, matrix = translate, sensitive = { true })
        }
        val snapshot = read(column(group))!!
        assertEquals(listOf(Box(17, 17, 34, 33)), snapshot.masks)
    }

    @Test fun rotationAndUnknownPerspectiveRedactOnlyTheBoundedSubtree() {
        val rotation = floatArrayOf(0f, -1f, 20f, 1f, 0f, 0f, 0f, 0f, 1f)
        val perspective = floatArrayOf(1f, 0f, 0f, 0f, 1f, 0f, .1f, 0f, 1f)
        val snapshot = read(column(
            Node(40, 20, left = 3, top = 8, matrix = rotation, sensitive = { true }),
            Node(120, 30, top = 60, count = 1) { Node(50, 10, matrix = perspective, sensitive = { true }) },
        ))!!
        assertEquals(listOf(Box(3, 8, 23, 48), Box(0, 60, 120, 90)), snapshot.masks)
    }

    @Test fun exhaustionOfTheVisitBudgetMasksTheUninspectedRegion() {
        var reads = 0
        val large = Node(200, 100, count = Int.MAX_VALUE) {
            check(++reads < 2000)
            Node(20, 10)
        }
        assertNull(read(large))
        fun deep(): Node = Node(20, 10, count = 1) { deep() }
        val deepScreen = read(column(deep()))!!
        assertEquals(listOf(Box(0, 0, 20, 10)), deepScreen.masks)
    }
}
