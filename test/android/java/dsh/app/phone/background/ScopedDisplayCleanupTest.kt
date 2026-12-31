package dsh.app.phone.background

import dsh.app.phone.PhoneTasks
import java.io.IOException
import java.util.concurrent.CompletableFuture
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit.SECONDS
import org.junit.Assert.*
import org.junit.Test

class ScopedDisplayCleanupTest {
    private fun releaseReceipt(owner: String) = mapOf(
        Proto.OWNER_SCOPE_VERSION to 1, Proto.OWNER to owner, Proto.OK to true,
        Proto.RELEASE_RECEIPT to 1, "released" to true, Proto.TASK_SCOPE_EMPTY to true,
    )

    private fun confirm(owner: String, reply: Map<String, Any?>, displayObserved: Boolean = true) =
        OwnerScopeReply.released(owner, displayObserved, reply.keys, reply::get)

    @Test fun onlyAnAbsentDisplayWithNoRemainingActivitiesCanHaveEmptyTaskRecords() {
        val empty = ReleasedDisplayTask(17, running = false, visible = false, activities = 0, hasTop = false)
        assertTrue(ReleasedDisplayTask.empty(17, true, List(3) { empty }))
        assertFalse(ReleasedDisplayTask.empty(17, false, listOf(empty)))
        assertFalse(ReleasedDisplayTask.empty(0, true, listOf(empty.copy(displayId = 0))))
        for (live in listOf(empty.copy(displayId = 12), empty.copy(running = true), empty.copy(visible = true),
            empty.copy(activities = 1), empty.copy(activities = -1), empty.copy(hasTop = true))) {
            assertFalse(ReleasedDisplayTask.empty(17, true, listOf(empty, live)))
        }
    }

    @Test fun releaseRequiresExactOwnerAndAffirmativeTypedAck() {
        val reply = releaseReceipt("original")
        assertTrue(confirm("original", reply))
        assertFalse(confirm("successor", reply))
        assertFalse(confirm("original", reply + (Proto.OWNER_SCOPE_VERSION to 1L)))
        assertFalse(confirm("original", reply + (Proto.RELEASE_RECEIPT to 1L)))
        assertFalse(confirm("original", reply + (Proto.SCOPE_ACCEPTED to null)))
        assertFalse(confirm("original", reply + (Proto.ERROR to null)))
        assertFalse(confirm("original", reply - Proto.TASK_SCOPE_EMPTY))
        assertFalse(confirm("original", reply + (Proto.OK to false)))
    }

    @Test fun neverCreatedCannotOverrideAnObservedDisplayOrContradictoryReceipt() {
        val reply = releaseReceipt("original") - "released" - Proto.TASK_SCOPE_EMPTY + ("neverCreated" to true)
        assertTrue(confirm("original", reply, displayObserved = false))
        assertFalse(confirm("original", reply))
        assertFalse(confirm("original", reply + ("released" to false), displayObserved = false))
        assertFalse(confirm("original", reply + (Proto.TASK_SCOPE_EMPTY to true), displayObserved = false))
    }

    @Test fun originalPinSurvivesFirstExchangeLossAndUnconfirmedRelease() {
        val original = Any()
        val io = BackgroundDisplayIo<Any>()
        val failure = assertThrows(IOException::class.java) {
            io.call {
                io.startResource<Any>(original, { beforeSend ->
                    beforeSend() // The peer may have created a display before the reply failed.
                    throw IOException("lost write receipt")
                }, { null })
            }
        }
        assertEquals("lost write receipt", failure.message)
        assertFalse(io.wasNotAdmitted())
        assertFalse(io.release { peer -> assertSame(original, peer); false })
        assertThrows(IllegalStateException::class.java) { io.call { fail("sealed business lane") } }
        assertTrue(io.release { peer -> assertSame(original, peer); true })
        assertTrue(io.release { fail("completed release must not repeat"); false })
    }

    @Test fun cannotReleaseUntilTheOriginalBusinessCallDrains() {
        val peer = Any()
        val io = BackgroundDisplayIo<Any>()
        val started = CountDownLatch(1)
        val finish = CountDownLatch(1)
        val work = CompletableFuture.supplyAsync {
            io.call {
                io.startResource(peer, { beforeSend -> beforeSend(); true }, { it })
                started.countDown()
                check(finish.await(5, SECONDS))
            }
        }
        try {
            assertTrue(started.await(5, SECONDS))
            assertFalse(io.release { fail("release overtook in-flight business"); false })
            assertTrue(io.previewClosed())
            assertThrows(IllegalStateException::class.java) { io.call { fail("new business after seal") } }
        } finally {
            finish.countDown()
            work.get(5, SECONDS)
        }
        assertTrue(io.release { actual -> assertSame(peer, actual); true })
    }

    @Test fun liveRetirementIsNotPeerDeathAndKeepsCapacityUntilMatchingRelease() {
        val slots = BackgroundTaskSlot<Any, Any>(Any())
        val peer = Any()
        val replacement = Any()
        val tasks = PhoneTasks()
        val first = (tasks.begin() as PhoneTasks.Begin.Go).owner
        val record = checkNotNull(slots.acquire(first, peer, 1, { true }) { Any() })
        assertEquals(listOf(first), slots.ownersOn(peer))
        assertTrue(slots.ownersOn(replacement).isEmpty())
        assertTrue(slots.deadPeerOwners { false }.isEmpty())
        val sealed = slots.seal(first.taskId)
        assertFalse(slots.releaseSealed(sealed) {
            confirm("original", releaseReceipt("different owner"))
        })
        val other = (PhoneTasks(idSource = { first.taskId + 1 }).begin() as PhoneTasks.Begin.Go).owner
        assertNull(slots.acquire(other, replacement, 1, { true }) { Any() })
        assertSame(record, slots.owned(first))
        assertTrue(slots.releaseSealed(sealed) { confirm("original", releaseReceipt("original")) })
        assertFalse(slots.occupied)
    }
}
