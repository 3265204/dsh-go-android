package dsh.app.phone.background

import dsh.app.phone.ActionDeadline
import dsh.app.phone.background.BackgroundOpenTasks.Absent
import dsh.app.phone.background.BackgroundOpenTasks.Found
import dsh.app.phone.background.BackgroundOpenTasks.IdentityChanged
import dsh.app.phone.background.BackgroundOpenTasks.Row
import dsh.app.phone.background.BackgroundOpenTasks.Unconfirmed
import org.junit.Assert.*
import org.junit.Test

class BackgroundOpenTasksTest {
    @Test fun singleInstanceSwitchCannotPullInAWindowFromAnotherDisplay() {
        val target = "example.editor"
        val home = 0 to setOf("example.home")
        val anotherDisplay = 8 to setOf(target)
        val owned = 7 to setOf("example.notes")
        assertTrue(BackgroundOpenTasks.separateLaunchAllowed(target, 7, listOf(home, owned)))
        assertFalse(BackgroundOpenTasks.separateLaunchAllowed(target, 7, listOf(0 to setOf(target), owned)))
        assertFalse(BackgroundOpenTasks.separateLaunchAllowed(target, 7, listOf(home, anotherDisplay, owned)))
        assertFalse(BackgroundOpenTasks.separateLaunchAllowed(target, 7, null))
        assertFalse(BackgroundOpenTasks.separateLaunchAllowed(target, 7, List(BackgroundOpenTasks.TASK_ROWS_LIMIT) { home }))
    }

    private val display = 7
    private val a = Row(11, display, "example.notes", "example.notes", 10011,
        focused = true, visible = true, token = Any())
    private val b = Row(12, display, "example.reader", "example.reader", 10012,
        focused = true, visible = true, token = Any())
    private fun select(target: Row, vararg rows: Row): BackgroundOpenTasks =
        BackgroundOpenTasks.select(display, checkNotNull(target.basePackage), checkNotNull(target.uid), 0,
            rows.associate { it.id to 0 }, rows.toList())

    private class Timeline(private vararg val samples: BackgroundOpenTasks) {
        var now = 0L
        var calls = 0
        fun await(expected: Found? = null, requireFront: Boolean = false, timeout: Long = 600) =
            BackgroundOpenTasks.await(timeout, { now }, { now += it }, expected, requireFront) {
                samples[minOf(calls++, samples.lastIndex)]
            }
    }

    @Test fun switchesAtoBtoAWithoutChangingDisplayOrTaskTokens() {
        val aInFront = select(a, a) as Found
        val bInFront = select(b, b, a.copy(focused = false, visible = false)) as Found
        val aInBack = select(a, b, a.copy(focused = false, visible = false)) as Found
        val bInBack = select(b, a, b.copy(focused = false, visible = false)) as Found
        assertFalse(aInBack.inFront)
        assertSame(a.token, aInBack.token)
        assertSame(b.token, bInBack.token)
        assertEquals(bInFront, Timeline(Unconfirmed, Absent, bInBack, bInFront).await(bInBack, requireFront = true))
        assertEquals(aInFront, Timeline(Absent, Unconfirmed, aInBack, aInFront).await(aInBack, requireFront = true))
    }

    @Test fun independentDisplayCanConfirmAnUnfocusedTaskOnlyWithUnambiguousVisibility() {
        fun local(vararg rows: Row, id: Int = display, ownFocus: Boolean = true) =
            BackgroundOpenTasks.select(id, checkNotNull(a.topPackage), checkNotNull(a.uid), 0,
                rows.associate { it.id to 0 }, rows.toList(), ownFocus) as Found
        val front = a.copy(focused = false)
        val behind = b.copy(focused = false, visible = false)
        assertTrue(local(front).inFront)
        assertTrue(local(front, behind).inFront)
        assertFalse(local(front, ownFocus = false).inFront)
        assertFalse(local(front.copy(display = 0), id = 0).inFront)
        assertFalse(local(front.copy(visible = false)).inFront)
        assertFalse(local(front.copy(uid = null)).inFront)
        assertFalse(local(front, b.copy(focused = false)).inFront)
        assertFalse(local(front, behind.copy(focused = true)).inFront)
        assertFalse(local(behind, front).inFront)
        val pending = local(front, b.copy(focused = false))
        val timeline = Timeline(pending, local(front, behind))
        assertEquals(local(front), timeline.await(pending, requireFront = true))
        assertEquals(2, timeline.calls)
    }

    @Test fun incompleteSnapshotMaySettleButCannotAuthorizeNewLaunch() {
        val incomplete = BackgroundOpenTasks.select(display, "example.notes", 10011, 0,
            mapOf(a.id to 0), emptyList())
        assertSame(Unconfirmed, incomplete)
        val known = select(a, a)
        assertEquals(known, Timeline(incomplete, known).await())
        assertSame(Unconfirmed, Timeline(incomplete).await())
        assertSame(Absent, Timeline(incomplete, Absent).await())
    }

    @Test fun explicitIdentityChangeDoesNotPollForPermission() {
        val original = select(a, a) as Found
        val newToken = select(a, a.copy(token = Any()))
        val mismatch = listOf(
            newToken,
            select(a, a.copy(id = 31)),
            select(a, a.copy(uid = 10222)),
            select(a, a.copy(topPackage = "example.login")),
        )
        for (sample in mismatch) {
            val timeline = Timeline(sample, original)
            assertSame(IdentityChanged, timeline.await(original, requireFront = true))
            assertEquals(1, timeline.calls)
        }
    }

    @Test fun backgroundTaskMustBeVisibleFocusedAndOnTheOwnedDisplay() {
        val original = select(a, a) as Found
        for (sample in listOf(
            select(a, a.copy(focused = false)),
            select(a, a.copy(visible = false)),
            select(a, a.copy(display = display + 1)),
            select(a, a.copy(display = 0)),
            Absent,
        )) {
            val timeline = Timeline(sample)
            assertSame(Unconfirmed, timeline.await(original, requireFront = true))
            assertEquals(600L, timeline.now)
        }
    }

    @Test fun lateQueryCannotConfirmEvenIfItShowsTheRightTask() {
        var now = 0L
        val original = select(a, a) as Found
        val result = BackgroundOpenTasks.await(600, { now }, { now += it }, original, requireFront = true) {
            now += 601
            original
        }
        assertSame(Unconfirmed, result)
    }

    @Test fun absoluteDeadlineKeepsAlreadyAttemptedFact() {
        var now = 0L
        val original = select(a, a) as Found
        val deadline = ActionDeadline(200L) { now }
        deadline.beforeAction()
        val reached = assertThrows(ActionDeadline.Reached::class.java) {
            BackgroundOpenTasks.await(600, { now }, { now += it }, original, requireFront = true) {
                deadline.check()
                Unconfirmed
            }
        }
        assertTrue(reached.actionAttempted)
        assertTrue(now in 200L..320L)
    }
}
