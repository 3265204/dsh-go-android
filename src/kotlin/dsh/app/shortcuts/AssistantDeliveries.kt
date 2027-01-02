package dsh.app.shortcuts

/** An explicit send belongs to a turn, not to the Activity that collected it. */
internal class AssistantDeliveries {
    private class Turn(var payload: Map<String, Any>?) {
        var session: String? = null
        var accepted = false
    }

    private val turns = linkedMapOf<String, Turn>()
    private val tasks = linkedMapOf<Long, String>()

    @Synchronized
    fun enqueue(id: String, payload: Map<String, Any>): Boolean {
        if (id in turns) return false
        turns[id] = Turn(payload)
        return true
    }

    @Synchronized
    fun waiting(): List<String> = turns.filterValues { it.payload != null }.keys.toList()

    /** Release the prompt and JPEG as soon as the channel takes them. Never replay a dispatched send. */
    @Synchronized
    fun take(id: String): Map<String, Any>? {
        val turn = turns[id] ?: return null
        return turn.payload.also { turn.payload = null }
    }

    @Synchronized
    fun update(id: String, session: String?, accepted: Boolean, finished: Boolean): Boolean {
        val turn = turns[id] ?: return false
        if (turn.payload != null) return false
        if (!session.isNullOrBlank()) {
            if (turn.session != null && turn.session != session) return false
            turn.session = session
        }
        if (accepted) turn.accepted = true
        if (finished) turns.remove(id)
        return true
    }

    @Synchronized
    fun expire(id: String): Boolean {
        if (turns[id]?.payload == null) return false
        turns.remove(id)
        return true
    }

    @Synchronized
    fun reset(): List<String> {
        val unsent = turns.filterValues { !it.accepted }.keys.toList()
        turns.clear()
        return unsent
    }

    @Synchronized
    fun owns(session: String?): Boolean = !session.isNullOrBlank() && turns.values.any { it.session == session }

    // The phone worker can start after dismissal and finish after the chat's terminal update.
    @Synchronized
    fun onTask(session: String?, taskId: Long) {
        if (session == null || !owns(session)) return
        tasks[taskId] = session
        if (tasks.size > 32) tasks.remove(tasks.keys.first())
    }

    @Synchronized
    fun ownsTask(session: String?, taskId: Long?): Boolean =
        taskId != null && session != null && tasks[taskId] == session
}
