package dsh.app.phone.background

/** A black frame is uncertain, never evidence of FLAG_SECURE. Used by the actual capture loop. */
internal object BackgroundFrameReadiness {
    const val CAPTURE_TIMEOUT_MS = 2_500L
    const val RETRY_WAIT_MS = 200L

    enum class Next { READY, RETRY, NOT_READY }

    /** attempt is 0 for the first acquired frame, 1 for the only additional frame. */
    fun next(black: Boolean, attempt: Int, remainingMs: Long): Next = when {
        !black -> Next.READY
        attempt == 0 && remainingMs > 0 -> Next.RETRY
        else -> Next.NOT_READY
    }

    fun retryWaitMs(remainingMs: Long): Long = minOf(RETRY_WAIT_MS, remainingMs.coerceAtLeast(0))

    /** Never join a pre-launch frame to a tree that only became readable after waiting. */
    fun <Frame, Tree> observe(
        checkLaunch: (() -> Unit)?,
        clock: () -> Long,
        sleep: (Long) -> Unit,
        capture: (Long) -> Frame?,
        read: (Frame?) -> Tree,
        populated: (Tree) -> Boolean,
    ): Pair<Result<Frame?>, Result<Tree>> {
        fun pixels(timeout: Long) = runCatching { capture(timeout) }.also {
            val failure = it.exceptionOrNull()
            if (failure is InterruptedException || failure is Fault && failure.code == "cancelled") throw failure
        }
        fun Result<Tree>.terminal(): Boolean = when (val failure = exceptionOrNull()) {
            is InterruptedException -> true
            is Fault -> failure.code != "treeUnavailable"
            else -> false
        }
        var image = pixels(CAPTURE_TIMEOUT_MS)
        checkLaunch?.invoke()
        var tree = runCatching { read(image.getOrNull()) }
        if (checkLaunch == null || tree.terminal() || tree.getOrNull()?.let(populated) == true) return image to tree

        // Drop the splash frame. Poll only the tree, reserving the last 500 ms for
        // a fresh capture even on canvas-only pages. No UI action is repeated.
        image = Result.success(null)
        val until = clock() + 3_500L
        while (until - clock() > 500L) {
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            sleep(250L)
            checkLaunch()
            tree = runCatching { read(null) }
            if (tree.terminal()) return image to tree
            if (tree.getOrNull()?.let(populated) == true) break
        }
        checkLaunch()
        val remaining = until - clock()
        if (remaining <= 0L) return image to tree
        image = pixels(minOf(remaining, CAPTURE_TIMEOUT_MS))
        checkLaunch()
        // Only this final tree may authorize publication of the new pixels.
        return image to runCatching { read(image.getOrNull()) }
    }
}
