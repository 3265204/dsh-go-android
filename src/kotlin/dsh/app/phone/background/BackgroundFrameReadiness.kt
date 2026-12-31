package dsh.app.phone.background

/** A row of navigation labels does not describe the content between the bars. */
internal class BackgroundPageContent(private val height: Int) {
    /** Read-only continuity across new UiAutomation connections. Never an input grant. */
    data class Scope(val origin: BackgroundCoordinateObservation.Scope, val task: Int,
                     val activity: String, val bounds: ElementBounds?, val viewport: ElementBounds) {
        val isFillingDisplay get() = bounds != null && isLaunchInset(bounds, viewport)

        // Only the read loop may follow an incoming window through its last animation frames.
        fun continues(next: Scope?): Boolean = next != null && origin == next.origin && task == next.task &&
            activity == next.activity && viewport == next.viewport &&
            (bounds == null || bounds == next.bounds ||
                isFillingDisplay && (next.bounds == viewport || next.isFillingDisplay))
    }

    companion object {
        // One UI can round a fullscreen window inward on any edge during the final scale step.
        fun isLaunchInset(box: ElementBounds, viewport: ElementBounds): Boolean =
            box != viewport && box.left - viewport.left in 0..2 && box.top - viewport.top in 0..2 &&
                viewport.right - box.right in 0..2 && viewport.bottom - box.bottom in 0..2
    }

    private var labels = 0
    var bodyLabel = false
        private set
    val needsPixels get() = labels < 5 || height > 0 && !bodyLabel

    fun add(text: String, top: Int, bottom: Int) {
        if (text.isBlank() || bottom <= top) return
        labels++
        val center = (top.toLong() + bottom) / 2
        if (center in height / 4L..height * 3L / 4) bodyLabel = true
    }
}

/** A black frame is uncertain, never evidence of FLAG_SECURE. Used by the actual capture loop. */
internal object BackgroundFrameReadiness {
    const val CAPTURE_TIMEOUT_MS = 2_500L
    const val RETRY_WAIT_MS = 200L
    private const val WINDOW_WAIT_MS = 500L

    enum class Next { READY, RETRY, NOT_READY }

    /** attempt is 0 for the first acquired frame, 1 for the only additional frame. */
    fun next(black: Boolean, attempt: Int, remainingMs: Long): Next = when {
        !black -> Next.READY
        attempt == 0 && remainingMs > 0 -> Next.RETRY
        else -> Next.NOT_READY
    }

    fun retryWaitMs(remainingMs: Long): Long = minOf(RETRY_WAIT_MS, remainingMs.coerceAtLeast(0))

    /** Android can publish a display, window and root separately. Keep the same live
     * connection while the original display is valid. Reconnecting restarts that delay. */
    fun <T> awaitWindowList(
        clock: () -> Long,
        sleep: (Long) -> Unit,
        read: () -> T,
        pending: (T) -> Boolean,
        invalidate: () -> Boolean,
    ): T {
        // A single root query may already have blocked for seconds. The deadline limits
        // starting another query, not a platform call already in progress.
        val until = clock() + WINDOW_WAIT_MS
        var windows = read()
        var delay = 16L
        while (delay <= 128L && pending(windows) && until - clock() > delay) {
            sleep(delay)
            if (clock() >= until || !invalidate() || clock() >= until) break
            windows = read()
            delay *= 2
        }
        return windows
    }

    /** A registered root can still be missing all of its children. Only re-read an
     * incomplete, empty tree before target selection. Never repeat matching or input. */
    fun <T> readSettledTree(
        sleep: (Long) -> Unit,
        read: () -> T,
        window: (T) -> BackgroundVisualObservation.Window?,
        partial: (T) -> Boolean,
    ): T {
        val first = read()
        if (!partial(first)) return first
        val original = window(first) ?: return first
        sleep(32L)
        val second = read()
        if (window(second) != original) throw Fault("displayTargetChanged")
        return second
    }

    /** Never join a pre-launch frame to a tree that only became readable after waiting. */
    fun <Frame, Tree> observe(
        checkLaunch: (() -> Unit)?,
        clock: () -> Long,
        sleep: (Long) -> Unit,
        capture: (Long) -> Frame?,
        read: (Frame?) -> Tree,
        populated: (Tree) -> Boolean,
        freshTask: Boolean = false,
        page: (Tree) -> BackgroundPageContent.Scope? = { null },
        waitingForBody: (Frame, Tree, first: Boolean) -> Boolean = { _, _, _ -> false },
    ): Pair<Result<Frame?>, Result<Tree>> {
        fun pixels(timeout: Long) = runCatching { capture(timeout) }.also {
            val failure = it.exceptionOrNull()
            if (failure is InterruptedException || failure is Fault && failure.code == "cancelled") throw failure
        }
        fun Result<Tree>.terminal(start: Long): Boolean = when (val failure = exceptionOrNull()) {
            is InterruptedException -> true
            // A launch can briefly lack a window. Do not repeat an already slow lookup
            // in this outer loop after the registration wait has given up.
            is Fault -> failure.code != "treeUnavailable" || clock() - start >= WINDOW_WAIT_MS
            else -> false
        }
        // The starting window can still cover a newly drawn Activity when the tree first appears.
        // Defer the one capture to after that transition and authorize it with another fresh tree.
        val deferPixels = freshTask && checkLaunch != null
        var image = if (deferPixels) Result.success(null) else pixels(CAPTURE_TIMEOUT_MS)
        checkLaunch?.invoke()
        var started = clock()
        val until = started + 3_500L
        var tree = runCatching { read(image.getOrNull()) }
        if (tree.terminal(started)) return Result.success<Frame?>(null) to tree
        if (checkLaunch == null) return image to tree

        fun recapture() {
            checkLaunch()
            val remaining = until - clock()
            // Discard the previous pixels. Only the next full tree may authorize their replacement.
            image = Result.success(null)
            if (remaining <= 0L) return
            image = pixels(minOf(remaining, CAPTURE_TIMEOUT_MS))
            checkLaunch()
            tree = runCatching { read(image.getOrNull()) }
            if (tree.isFailure) image = Result.success(null)
        }
        if (deferPixels || tree.getOrNull()?.let(populated) != true) {
            image = Result.success(null)
            while (tree.getOrNull()?.let(populated) != true && until - clock() > 500L) {
                if (Thread.currentThread().isInterrupted) throw InterruptedException()
                sleep(250L)
                checkLaunch()
                if (clock() >= until) return image to tree
                started = clock()
                tree = runCatching { read(null) }
                if (tree.terminal(started)) return image to tree
            }
            if (deferPixels && tree.getOrNull()?.let(populated) == true && until - clock() > 500L)
                sleep(250L)
            recapture()
        }
        // A new connection can assign a new window ID. Only the last independent observation
        // may be published. Never transfer a node, input grant or previous frame to it.
        var original: BackgroundPageContent.Scope? = null
        for (delay in longArrayOf(120, 280, 500, 600)) {
            val frame = image.getOrNull() ?: break
            val current = tree.getOrNull() ?: break
            if (!waitingForBody(frame, current, original == null) || until - clock() <= delay + 100) break
            if (original == null) original = page(current) ?: break
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            sleep(delay)
            recapture()
            val next = tree.getOrNull() ?: return Result.success<Frame?>(null) to tree
            val observed = page(next)
            if (!original.continues(observed))
                return Result.success<Frame?>(null) to Result.failure(Fault("displayTargetChanged"))
            // Once fullscreen, a later shrink is a new target, even if we started outside.
            if (observed?.bounds == original.viewport) original = observed
        }
        return image to tree
    }
}
