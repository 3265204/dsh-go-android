package dsh.app.phone

import dsh.app.phone.PhoneScreen.BACKGROUND
import dsh.app.phone.PhoneScreen.MAIN
import dsh.app.phone.a11y.FormattedScreen
import dsh.app.phone.runtime.RuntimeFrame
import java.time.ZoneOffset
import java.util.concurrent.CompletableFuture
import java.util.concurrent.TimeUnit.SECONDS
import org.junit.After
import org.junit.Assert.*
import org.junit.Test

/** Exercise the real admission, operator and handoff paths with in-memory screens only. */
class PhoneTaskRouteTest : PhoneEnv, UserGate {
    private var ready = true
    private var readinessChecks = 0
    private var policy = PhonePolicies()
    @Volatile private var locked = false
    private var onRead: () -> Unit = {}
    private var beforeMain: (String?) -> Boolean = { true }
    private var onMainLaunch: () -> Unit = { error("unexpected MAIN launch") }
    private val modes = mutableMapOf<String, ConfirmMode>()
    private var shellExecutor: PhoneShellExecutor? = null
    private var answer = Decision.DENY
    private var onConfirm: () -> Unit = {}
    private var questions = 0
    private var nextId = 10L
    private var secure = false
    private var available = true
    private var resource: PhoneTasks.Owner? = null
    private var onPrompt: () -> Unit = {}
    private var onRelease: (Long) -> Unit = {}
    private val reads = mutableListOf<PhoneScreen>()
    private val writes = mutableListOf<PhoneAction>()
    private var appTarget: TargetInfo? = null
    private var imageTarget: VisualTarget? = null
    private val revoked = mutableSetOf<PhoneScreen>()
    private val workers = mutableListOf<SerialWorker>()
    private val main = worker()
    private fun worker() = SerialWorker("test-screen").also { workers += it }
    private fun core(tasks: PhoneTasks) = PhoneCore(this, tasks, ActionLog(), main)
    private val legacy = core(PhoneTasks())
    private val sessions = PhoneTaskSessions(SerialWorker::now, { nextId++ }, { tasks, session ->
        PhoneCore(object : PhoneEnv by this@PhoneTaskRouteTest {
            override fun policies() = policy.copy(confirmMode = tasks.confirmMode)
            override fun beforeMainScreen() = beforeMain(session)
        }, tasks, ActionLog(), main)
    }, legacy.tasks, legacy, conversationMode = { modes[it] ?: ConfirmMode.ASK }, settleResources = { onRelease(it) }, createBackgroundWorker = ::worker, parkScreen = { true })
    private val handoffArgs = mapOf("reason" to "Review the page")
    private fun call(name: String, args: Map<String, Any?> = emptyMap()) =
        sessions.run(sessions.admit(null), name, args)

    override fun enabled() = true
    override fun policies() = policy
    override fun isLocked() = locked
    override fun canContinueBackground(owner: PhoneTasks.Owner) =
        ownsBackground(owner) && available && sessions.canContinueBackground(owner)
    override fun backgroundReady() = ready.also { readinessChecks++ }
    override fun ownsBackground(owner: PhoneTasks.Owner) =
        resource?.let { owner.taskId == it.taskId && owner.lifecycle == it.lifecycle } == true
    override fun backgroundUnavailable() = "offline"
    override fun a11yState() = A11yState.CONNECTED
    override fun zone() = ZoneOffset.UTC
    private var allowOpen = false
    private val notes = AppEntry("Notes", PhoneAppIdentity("example.notes", 10123))
    private val other = AppEntry("Editor", PhoneAppIdentity("example.editor", 10124))
    private val launches = mutableListOf<PhoneAppIdentity>()
    private var mainRequests = 0
    override fun system(): SystemApi {
        check(allowOpen)
        return object : SystemApi {
            override fun apps() = listOf(notes, other)
            override fun isInstalled(pkg: String) = apps().any { it.packageName == pkg }
            override fun prepareLaunch(app: AppEntry) = Either.Right(object : SystemLaunch {
                override val target = SystemTarget.Known(app)
            })
            override fun prepareUrl(url: String): Nothing = error("unexpected URL")
            override fun prepareIntent(spec: IntentSpec, selectedApp: AppEntry?): Nothing = error("unexpected intent")
            override fun launch(plan: SystemLaunch, dispatch: PhoneTasks.SystemDispatch): SysResult {
                check(dispatch.commitStart())
                onMainLaunch()
                return SysResult(true, "launched", plan.target)
            }
            override fun notify(title: String, text: String): Nothing = error("unexpected notification")
            override fun clipboardSet(text: String): Nothing = error("unexpected clipboard write")
            override fun clipboardGet(): Nothing = error("unexpected clipboard read")
        }
    }
    override fun notifyFix(kind: String) {}
    override fun gate() = this
    override fun androidShell() = shellExecutor
    override fun confirm(request: ConfirmRequest): Decision {
        questions++
        assertTrue(request.allowUpgrade)
        onConfirm()
        return answer
    }
    override fun status(text: String?) {}
    override fun handoff(reason: String, timeoutMs: Long): HandoffResult {
        onPrompt()
        return HandoffResult.CONTINUE
    }
    override fun driver(screen: PhoneScreen, owner: PhoneTasks.Owner): PhoneDriver {
        if (screen == BACKGROUND) resource = owner else mainRequests++
        return driver(screen)
    }
    override fun driver(screen: PhoneScreen) = object : PhoneDriver {
        override val screen = screen
        override fun availability() = Availability(available)
        private var frame: RuntimeFrame? = null
        override fun runtimeFrame(screenId: String) = frame?.takeIf { it.snapshot.id == screenId }
        override fun observe(detail: Boolean, image: Boolean): ScreenSnapshot {
            onRead()
            reads += screen
            val id = screen.prefix.toString() + reads.size
            val app = if (launches.lastOrNull() == other.identity) other else notes
            val snapshot = ScreenSnapshot(id, "屏幕 $id · ${app.label}", app.label, app.packageName, secure = secure)
            frame = RuntimeFrame(snapshot, FormattedScreen("Notes", emptyList(), 1, false, emptySet(), 0),
                listOf("Notes"), complete = true)
            return snapshot
        }
        override fun forgetObservations() { revoked += screen }
        override fun foregroundPackage() = if (allowOpen && screen == MAIN) "example.home" else notes.packageName
        override fun target(screenId: String, elementId: Int) = null
        override fun coordinateTarget(action: PhoneAction.TapXY) = imageTarget
        override fun resolveAppTarget(screenId: String, elementId: Int, kind: WriteKind): Either<ActionResult, TargetInfo> =
            appTarget?.takeIf { it.screenId == screenId && it.elementId == elementId }?.let { Either.Right(it) }
                ?: super.resolveAppTarget(screenId, elementId, kind)
        override fun open(target: PhoneAppIdentity, existingDisplayOnly: Boolean, allowed: () -> Boolean): ActionResult {
            check(existingDisplayOnly == locked && allowed())
            return open(target)
        }
        override fun open(target: PhoneAppIdentity): ActionResult {
            check(allowOpen && screen == BACKGROUND)
            launches += target
            return ActionResult(true, "opened", observe(false, false), backgroundOpenConfirmed = true)
        }
        override fun perform(action: PhoneAction): ActionResult {
            check(appTarget != null)
            writes += action
            return ActionResult(true, "ok", observe(false, false))
        }
        override fun collect(screenId: String, listElementId: Int, maxPages: Int, until: String?): CollectResult =
            error("unexpected collect")
    }

    @After fun close() = workers.forEach { it.shutdown() }

    @Test fun assistantWindowMustCloseBeforeTheFirstMainObservation() {
        ready = false
        val caller = PhoneCaller("assistant", "run", "call", 1)
        val events = mutableListOf<String>()
        beforeMain = { events += "hide:$it"; false }
        onRead = { events += "read" }
        assertTrue(sessions.run(sessions.admit(caller), "screen", emptyMap()).isError)
        assertEquals(listOf("hide:assistant"), events)
        beforeMain = { events += "hide:$it"; true }
        val result = sessions.run(sessions.admit(caller), "run", mapOf("steps" to listOf(mapOf("do" to "read"))))
        assertFalse(result.text, result.isError)
        assertEquals(listOf("hide:assistant", "hide:assistant", "read"), events)
    }

    @Test fun assistantWaitCannotOutlivePauseLockOrTaskOwner() {
        ready = false
        val caller = PhoneCaller("assistant", "run", "call", 1)
        fun read() = sessions.run(sessions.admit(caller), "screen", emptyMap())
        beforeMain = { locked = true; true }
        assertTrue(read().isError)
        locked = false
        val task = sessions.all().single { it.sessionId == caller.sessionId }.tasks
        beforeMain = { task.setPaused(true); true }
        assertTrue(read().isError)
        assertTrue(task.isPaused)
        task.setPaused(false)
        beforeMain = { task.stop("stop"); true }
        assertTrue(read().isError)
        assertTrue(reads.isEmpty())
    }

    @Test fun borrowedMainLeaseDoesNotHideAssistantUntilExplicitTakeover() {
        allowOpen = true
        val caller = PhoneCaller("assistant", "run", "call", 1)
        val events = mutableListOf<String>()
        beforeMain = { events += "hide:$it"; false }
        fun tool(name: String, args: Map<String, Any?>) = sessions.run(sessions.admit(caller), name, args)
        assertFalse(tool("apps", emptyMap()).isError)
        assertFalse(tool("open", mapOf("app" to "Notes", "background" to true)).isError)
        assertFalse(tool("handoff", handoffArgs).isError)
        assertTrue(events.isEmpty())
        val record = sessions.all().single { it.sessionId == caller.sessionId }
        onPrompt = { events += "continue" }
        assertTrue(move(record).isError)
        assertEquals(listOf("continue", "hide:assistant"), events)
        assertTrue(record.tasks.isPaused)
        assertTrue(reads.all { it == BACKGROUND })
    }

    @Test fun mainLaunchKeepsForegroundUntilDispatchThenHidesAssistantBeforeReading() {
        allowOpen = true
        val caller = PhoneCaller("assistant", "run", "call", 1)
        val events = mutableListOf<String>()
        onMainLaunch = { events += "launch" }
        beforeMain = { events += "hide:$it"; true }
        onRead = { events += "read" }
        val result = sessions.run(sessions.admit(caller), "open", mapOf("app" to "Notes", "background" to false))
        assertFalse(result.text, result.isError)
        assertEquals(listOf("launch", "hide:assistant", "read"), events)
    }

    @Test fun byAppUsesTheCurrentScreenPackageRatherThanTheToolArguments() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP, denyPackages = listOf("example.bank"),
            confirmEveryWritePackages = listOf("example.chat"))
        assertFalse(call("screen").isError)
        val send = TargetInfo("b1", 1, "button", "发送", "example.notes", null, false, false, false)
        appTarget = send
        assertFalse(call("tap", mapOf("screen" to "b1", "id" to 1)).isError)
        assertTrue((writes.single() as PhoneAction.Tap).byApp)
        for (pkg in listOf("example.chat", "example.bank")) {
            appTarget = send.copy(screenId = "b2", packageName = pkg)
            assertTrue(call("tap", mapOf("screen" to "b2", "id" to 1)).isError)
        }
        assertEquals(1, writes.size)
    }

    @Test fun explicitScreenSkipsUnrelatedConnectionChecks() {
        assertFalse(call("screen", mapOf("background" to false)).isError)
        assertEquals(listOf(MAIN), reads)
        assertEquals(0, readinessChecks)
    }

    @Test fun delayedScreenOffBroadcastCannotStopTheSameOwnersTwice() {
        val screen = PrimaryScreenPower(true)
        assertFalse(screen.update(true))
        assertTrue(screen.update(false))
        assertFalse(screen.update(false))
        assertTrue(screen.update(true))
        assertTrue(screen.update(false))
    }

    @Test fun lockedBackgroundCanReadAndWriteOnlyOnItsExistingDisplay() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP)
        assertFalse(call("screen").isError)
        val original = checkNotNull(resource)
        locked = true
        val read = call("screen", mapOf("image" to true))
        assertFalse(read.text, read.isError)
        appTarget = TargetInfo("b2", 1, "button", "展开", "example.notes", null, false, false, false)
        val tap = call("tap", mapOf("screen" to "b2", "id" to 1))
        assertFalse(tap.text, tap.isError)
        assertEquals(1, writes.size)
        assertTrue(call("screen", mapOf("background" to false)).isError)
        assertTrue(call("open", mapOf("app" to "Notes", "background" to false)).isError)
        assertTrue(call("handoff", handoffArgs).isError)
        assertTrue(reads.all { it == BACKGROUND })
        assertTrue(legacy.tasks.isCurrent(original))
        resource = null
        assertTrue(call("screen").isError)
        assertNull(resource)
    }

    @Test fun screenshotOnALockedVirtualDisplayUsesExistingAppPermissionAndOneAction() {
        assertFalse(call("screen").isError)
        legacy.tasks.approve(notes.packageName)
        locked = true
        val shot = call("screen", mapOf("image" to true))
        assertFalse(shot.text, shot.isError)
        val point = TargetInfo("b2", 0, "point", "", notes.packageName, null, false, false, false)
        appTarget = point
        imageTarget = VisualTarget(null, point, unreadable = true)
        val args = mapOf("observation" to "b2", "x" to 20, "y" to 30, "action" to "swipe",
            "x2" to 20, "y2" to 80)
        val gesture = call("tap_xy", args)
        assertFalse(gesture.text, gesture.isError)
        assertEquals(PhoneAction.CoordinateGesture.SWIPE, (writes.single() as PhoneAction.TapXY).gesture)
        imageTarget = null
        assertTrue(call("tap_xy", args).isError)
        assertEquals(1, writes.size)
        assertEquals(0, questions)
        assertEquals(0, mainRequests)
    }

    @Test fun unrestrictedScreenshotCannotTriggerASecondPromptOrReuseAMissingImage() {
        policy = PhonePolicies(confirmMode = ConfirmMode.UNRESTRICTED)
        assertFalse(call("screen", mapOf("image" to true, "background" to false)).isError)
        val point = TargetInfo("s1", 0, "point", "", notes.packageName, null, false, false, false)
        appTarget = point
        imageTarget = VisualTarget(null, point, unreadable = true)
        val args = mapOf("observation" to "s1", "x" to 20, "y" to 30)
        val result = call("tap_xy", args)
        assertFalse(result.text, result.isError)
        imageTarget = null
        assertTrue(call("tap_xy", args + ("observation" to "s2")).isError)
        assertEquals(1, writes.size)
        assertEquals(0, questions)
    }

    @Test fun newEveryWritePolicyIsStillAskedExactlyOnce() {
        assertFalse(call("screen", mapOf("image" to true)).isError)
        legacy.tasks.approve(notes.packageName)
        val point = TargetInfo("b1", 0, "point", "", notes.packageName, null, false, false, false)
        appTarget = point
        imageTarget = VisualTarget(null, point, unreadable = true)
        policy = PhonePolicies(confirmEveryWritePackages = listOf(notes.packageName))
        answer = Decision.ALLOW_ONCE
        val result = call("tap_xy", mapOf("observation" to "b1", "x" to 20, "y" to 30))
        assertFalse(result.text, result.isError)
        assertEquals(1, writes.size)
        assertEquals(1, questions)
    }

    @Test fun changingPermissionDuringScreenshotConfirmationCancelsBeforeDispatch() {
        assertFalse(call("screen", mapOf("image" to true)).isError)
        val point = TargetInfo("b1", 0, "point", "", notes.packageName, null, false, false, false)
        appTarget = point
        imageTarget = VisualTarget(null, point)
        answer = Decision.ALLOW_ONCE
        onConfirm = { policy = PhonePolicies(denyPackages = listOf(notes.packageName)) }
        val result = call("tap_xy", mapOf("observation" to "b1", "x" to 20, "y" to 30))
        assertTrue(result.text, result.isError)
        assertEquals(1, questions)
        assertTrue(writes.isEmpty())
    }

    @Test fun visualGrantPermitsOnlyTheApprovedWindowWithoutAnotherAppQuestion() {
        assertFalse(call("screen", mapOf("image" to true)).isError)
        val owner = checkNotNull(legacy.tasks.activeOwner())
        val window = VisualScope.Background("resource", notes.identity, Any())
        assertTrue(legacy.tasks.syncVisualScope(owner, BACKGROUND, window))
        assertTrue(legacy.tasks.confirmVisualIfCurrent(owner, window))
        val point = TargetInfo("b1", 0, "point", "列表", notes.packageName, null, false, false, false)
        appTarget = point
        imageTarget = VisualTarget(window, point)
        val args = mapOf("observation" to "b1", "x" to 20, "y" to 30)
        val result = call("tap_xy", args)
        assertFalse(result.text, result.isError)
        assertEquals(0, questions)
        assertFalse(legacy.tasks.isApproved(notes.packageName))
        val changed = VisualScope.Background("resource", notes.identity, Any())
        assertTrue(legacy.tasks.syncVisualScope(owner, BACKGROUND, changed))
        assertFalse(legacy.tasks.hasVisualGrant(owner, window))
        imageTarget = VisualTarget(changed, point.copy(screenId = "b2"))
        assertTrue(call("tap_xy", args + ("observation" to "b2")).isError)
        assertEquals(1, questions)
        assertEquals(1, writes.size)
    }

    @Test fun lockedNewTaskCannotAcquireEitherDisplay() {
        locked = true
        for (background in listOf(true, false)) {
            assertTrue(call("screen", mapOf("background" to background)).isError)
        }
        assertNull(resource)
        assertTrue(reads.isEmpty())
        assertEquals(0, sessions.backgroundHeldSlots())
    }

    @Test fun screenOffPreservesInFlightAndQueuedCallsWithoutReplayOrResume() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        val entered = CompletableFuture<Unit>()
        val release = CompletableFuture<Unit>()
        onRead = { entered.complete(Unit); release.get(5, SECONDS) }
        val reading = CompletableFuture.supplyAsync { call("screen") }
        try {
            entered.get(5, SECONDS)
            val pending = sessions.admit(null)
            locked = true
            repeat(2) { assertTrue(sessions.retainBackgroundOnScreenOff(listOf(owner))) }
            assertFalse(legacy.tasks.isPaused)
            assertTrue(legacy.tasks.isCurrent(owner))
            release.complete(Unit)
            assertFalse(reading.get(5, SECONDS).isError)
            assertFalse(sessions.run(pending, "screen", emptyMap()).isError)
            assertEquals(List(3) { BACKGROUND }, reads)
            val run = call("run", mapOf("steps" to listOf(mapOf("do" to "read"))))
            assertFalse(run.text, run.isError)
            locked = false
            repeat(20) { assertFalse(call("screen").isError) }
            assertTrue(reads.all { it == BACKGROUND })
            assertEquals(1, readinessChecks)
        } finally {
            release.complete(Unit)
        }
    }

    @Test fun confirmedOpenInTheSamePlanCanReadAndSwitchAppsAfterLock() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP)
        allowOpen = true
        var retained = false
        onRead = {
            if (reads.size == 1) {
                locked = true
                retained = sessions.retainBackgroundOnScreenOff(listOf(checkNotNull(resource)))
            }
        }
        val run = call("run", mapOf("screen" to "background", "steps" to listOf(
            mapOf("do" to "open", "app" to notes.packageName), mapOf("do" to "read"),
            mapOf("do" to "open", "app" to other.packageName), mapOf("do" to "read"))))
        assertFalse(run.text, run.isError)
        assertTrue(retained)
        assertEquals(List(4) { BACKGROUND }, reads)
        assertFalse(call("screen").isError)
        assertEquals(listOf(notes.identity, other.identity), launches)
        assertEquals(1, mainRequests)
    }

    @Test fun lockedTaskSwitchesAppsOnTheOriginalDisplayWithoutBorrowingMain() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP)
        allowOpen = true
        fun open(app: AppEntry) = call("open", mapOf("app" to app.packageName))
        assertFalse(open(notes).isError)
        val owner = checkNotNull(resource)
        val mainBefore = mainRequests
        locked = true
        assertTrue(sessions.retainBackgroundOnScreenOff(listOf(owner)))
        val switched = open(other)
        assertFalse(switched.text, switched.isError)
        val run = call("run", mapOf("steps" to listOf(
            mapOf("do" to "open", "app" to notes.packageName), mapOf("do" to "read"))))
        assertFalse(run.text, run.isError)
        policy = policy.copy(denyPackages = listOf(other.packageName))
        assertTrue(open(other).isError)
        assertTrue(call("open", mapOf("app" to other.packageName, "background" to false)).isError)
        assertTrue(call("handoff", handoffArgs).isError)
        assertEquals(listOf(notes.identity, other.identity, notes.identity), launches)
        assertTrue(reads.all { it == BACKGROUND })
        assertTrue(legacy.tasks.isCurrent(owner))
        assertEquals(mainBefore, mainRequests)
        assertTrue(sessions.canContinueBackground(owner))
        assertEquals(1, sessions.backgroundHeldSlots())
    }

    @Test fun screenOffStopsOnlyTheMainOwnerAndFencesItsQueuedCall() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        val mainCaller = PhoneCaller("main", "run", "call", 1)
        val main = sessions.admit(mainCaller)
        val task = checkNotNull(main.task)
        val args = mapOf("background" to false)
        assertFalse(sessions.run(main, "screen", args).isError)
        val queued = sessions.admit(mainCaller)
        locked = true
        assertTrue(sessions.retainBackgroundOnScreenOff(listOf(owner)))
        assertEquals(PhoneTasks.StopSource.SCREEN_OFF, task.tasks.snapshot().stopSource)
        assertTrue(sessions.run(queued, "screen", args).isError)
        assertFalse(call("screen").isError)
        assertEquals(listOf(BACKGROUND, MAIN, BACKGROUND), reads)
        assertTrue(sessions.stop(checkNotNull(sessions.task(owner.taskId)), owner, "stop"))
        assertFalse(sessions.canContinueBackground(owner))
        assertTrue(call("screen").isError)
    }

    @Test fun screenOffNeverRetainsMissingRecycledOrSealedDisplays() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        assertFalse(sessions.retainBackgroundOnScreenOff(emptyList()))
        assertFalse(sessions.retainBackgroundOnScreenOff(listOf(PhoneTasks.Owner(owner.taskId, owner.lifecycle - 1, true))))
        assertFalse(sessions.retainBackgroundOnScreenOff(listOf(PhoneTasks.Owner(owner.taskId + 1, owner.lifecycle, true))))
        assertFalse(sessions.retainBackgroundOnScreenOff(listOf(PhoneTasks.Owner(owner.taskId, owner.lifecycle, false))))
        assertFalse(legacy.tasks.isPaused)
        sessions.stopAll("screen off", PhoneTasks.StopSource.SCREEN_OFF)
        assertFalse(sessions.canContinueBackground(owner))
        assertTrue(call("screen").isError)
    }

    @Test fun screenOffDoesNotUndoAnExplicitUserPause() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        assertTrue(legacy.tasks.setPausedIfCurrent(owner, true))
        locked = true
        assertTrue(sessions.retainBackgroundOnScreenOff(listOf(owner)))
        assertTrue(legacy.tasks.isPaused)
        assertEquals(1, reads.size)
    }

    @Test fun boundWithoutHistorySurvivesReadinessLossAndNeverFallsThroughToMain() {
        available = false
        assertTrue(call("screen").isError)
        assertTrue(reads.isEmpty())
        ready = false
        assertEquals(BACKGROUND, legacy.preferredScreen())
        assertTrue(call("screen").isError)
        assertTrue(call("screen", mapOf("background" to false)).isError)
        assertTrue(call("key", mapOf("key" to "back")).isError)
        assertTrue(call("tap", mapOf("screen" to "s1", "id" to 1)).isError)
        assertTrue(call("run", mapOf("screen" to "main", "steps" to listOf(mapOf("do" to "read")))).isError)
        assertTrue(call("open", mapOf("app" to "Notes", "background" to false)).isError)
        assertTrue(reads.isEmpty())
        available = true
        assertFalse(call("screen").isError)
        assertEquals(listOf(BACKGROUND), reads)
    }

    @Test fun aStepByStepCardCanUpgradeOnlyThisPhoneTask() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP, denyPackages = listOf("example.bank"),
            confirmEveryWritePackages = listOf("example.notes"))
        assertFalse(call("screen").isError)
        appTarget = TargetInfo("b1", 1, "button", "发送", "example.notes", null, false, false, false)
        answer = Decision.UNRESTRICTED_FOR_TASK
        val result = call("tap", mapOf("screen" to "b1", "id" to 1))
        assertFalse(result.text, result.isError)
        assertEquals(1, writes.size)
        assertEquals(1, questions)
        assertNull(legacy.safety.checkOpen("example.bank", null))
        legacy.tasks.endTask()
        assertNotNull(legacy.safety.checkOpen("example.bank", null))
    }

    @Test fun parallelSessionsNeverShareAnUpgradeOrStoredLists() {
        val first = PhoneCaller("first", "one", "call", 1)
        val second = PhoneCaller("second", "two", "call", 1)
        policy = PhonePolicies(denyPackages = listOf("example.bank"), confirmEveryWritePackages = listOf("example.chat"))
        modes[first.sessionId] = ConfirmMode.BY_APP
        assertFalse(sessions.run(sessions.admit(first), "screen", emptyMap()).isError)
        val a = sessions.all().single { it.sessionId == first.sessionId }
        val b = checkNotNull(sessions.admit(second).task)
        assertNotNull(a.core.safety.checkRead("example.bank", null))
        assertTrue(sessions.upgrade(a, checkNotNull(a.tasks.activeOwner())))
        assertNull(a.core.safety.checkRead("example.bank", null))
        assertNotNull(b.core.safety.checkRead("example.bank", null))
        assertFalse(b.tasks.isWaived)
        assertEquals(listOf("example.bank"), policy.denyPackages)
        assertEquals(listOf("example.chat"), policy.confirmEveryWritePackages)
    }

    @Test fun conversationModeRefreshesAndUpgradeEndsWithTheExactRun() {
        val caller = PhoneCaller("first", "run-a", "call", 1)
        val second = PhoneCaller("second", "run-b", "call", 1)
        fun run(who: PhoneCaller) = sessions.run(sessions.admit(who), "android_shell", mapOf("command" to "printf test"))
        shellExecutor = PhoneShellExecutor { _, _, _, live, confirm ->
            assertTrue(live())
            val denied = PhoneAndroidShell.confirmationError(confirm("adb", 2000))
            if (denied != null) PhoneAndroidShell.failure(denied) else mapOf("started" to true, "exitCode" to 0)
        }
        modes[caller.sessionId] = ConfirmMode.UNRESTRICTED
        assertFalse(run(caller).isError)
        assertEquals(0, questions)
        modes[caller.sessionId] = ConfirmMode.BY_APP
        assertTrue(run(caller).isError)
        assertEquals(1, questions)
        answer = Decision.UNRESTRICTED_FOR_TASK
        assertFalse(run(caller).isError)
        answer = Decision.DENY
        assertFalse(run(caller).isError)
        assertEquals(2, questions)
        val task = sessions.all().single { it.sessionId == caller.sessionId }
        val owner = checkNotNull(task.tasks.activeOwner())
        assertNull(task.core.safety.checkRead("com.eg.android.AlipayGphone", null))
        sessions.settleEnd(checkNotNull(sessions.admitEnd(caller.sessionId, caller.runId, "completed")))
        assertFalse(task.tasks.isWaived)
        assertFalse(sessions.upgrade(task, owner))
        assertTrue(run(second).isError)
        sessions.settleEnd(checkNotNull(sessions.admitEnd(second.sessionId, second.runId, "completed")))
        assertTrue(run(caller.copy(runId = "run-next")).isError)
        assertEquals(4, questions)
    }

    @Test fun unrestrictedSuppressesHandoffButDoesNotEnableShell() {
        policy = PhonePolicies(confirmMode = ConfirmMode.UNRESTRICTED)
        onPrompt = { error("unexpected confirmation or handoff") }
        assertTrue(call("handoff", handoffArgs).isError)
        val shell = call("android_shell", mapOf("command" to "printf test"))
        assertTrue(shell.isError)
        assertTrue(shell.text, shell.text.contains("unsupported"))
        assertTrue(reads.isEmpty())
    }

    @Test fun continueWithoutMoveRereadsOnlyBackground() {
        assertFalse(call("screen").isError)
        assertFalse(call("handoff", handoffArgs).isError)
        assertEquals(listOf(BACKGROUND, BACKGROUND), reads)
        assertEquals(1, sessions.backgroundHeldSlots())
        val id = checkNotNull(resource).taskId
        assertFalse(checkNotNull(sessions.task(id)).holdsUnknownApp)
        assertTrue(sessions.retainBackgroundOnScreenOff(listOf(checkNotNull(resource))))
    }

    @Test fun failedJoinDoesNotTreatContinueAsTransfer() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        onPrompt = {
            check(legacy.duringHandoff(owner) {
                legacy.tasks.setPausedIfCurrent(owner, true)
                false
            })
        }
        assertTrue(call("handoff", handoffArgs).isError)
        assertTrue(legacy.tasks.isPaused)
        assertEquals(listOf(BACKGROUND), reads)
        assertEquals(1, sessions.backgroundHeldSlots())
    }

    private fun move(record: PhoneTaskSessions.Task): ToolOutput {
        val owner = checkNotNull(resource)
        val admission = checkNotNull(sessions.admitTakeover(record, owner) {
            resource = null
            check(sessions.confirmTakeover(record, owner))
            "Verified move"
        })
        return sessions.run(admission, "handoff", handoffArgs)
    }

    @Test fun confirmedTakeoverRequiresFreshMainAndRetiresOldAdmissions() {
        assertFalse(call("screen").isError)
        val queued = sessions.admit(null)
        assertFalse(move(checkNotNull(queued.task)).isError)
        assertEquals(0, sessions.backgroundHeldSlots())
        assertTrue(BACKGROUND in revoked)
        assertTrue(sessions.run(queued, "screen", emptyMap()).isError)
        assertTrue(call("screen", mapOf("background" to true)).isError)
        assertFalse(call("screen").isError)
        assertEquals(listOf(BACKGROUND, MAIN, MAIN), reads)
    }

    @Test fun protectedMainCannotResumeEvenIfPauseIsCleared() {
        assertFalse(call("screen").isError)
        secure = true
        assertTrue(move(checkNotNull(sessions.task(checkNotNull(resource).taskId))).isError)
        assertTrue(legacy.tasks.isPaused)
        legacy.tasks.setPaused(false)
        assertTrue(call("key", mapOf("key" to "back")).isError)
        assertTrue(call("screen").isError)
        assertEquals(listOf(BACKGROUND, MAIN), reads)
    }

    @Test fun lockBetweenMoveAndContinuePreventsAnyMainRead() {
        assertFalse(call("screen").isError)
        onPrompt = { locked = true }
        assertTrue(move(checkNotNull(sessions.task(checkNotNull(resource).taskId))).isError)
        assertTrue(legacy.tasks.isPaused)
        assertEquals(listOf(BACKGROUND), reads)
    }

    @Test fun foregroundPauseKeepsTheOwnerAndFencesAllOldOrPausedCalls() {
        ready = false
        assertFalse(call("screen").isError)
        val owner = checkNotNull(legacy.tasks.activeOwner())
        val record = checkNotNull(sessions.task(owner.taskId))
        val queued = sessions.admit(null)
        assertTrue(sessions.canPauseForeground(record, owner))
        val stale = PhoneTasks.Owner(owner.taskId, owner.lifecycle - 1L, true)
        assertFalse(sessions.pauseForeground(record, stale))
        assertTrue(sessions.pauseForeground(record, owner))
        assertTrue(legacy.tasks.isCurrent(owner))
        assertTrue(legacy.tasks.snapshot().paused)
        assertFalse(legacy.tasks.snapshot().stopped)
        assertFalse(legacy.tasks.setPausedIfCurrent(owner, false))
        assertTrue(sessions.run(queued, "screen", emptyMap()).isError)
        val whilePaused = sessions.admit(null)
        assertTrue(call("screen").isError)
        assertEquals(listOf(MAIN), reads)
        assertTrue(sessions.resumeForeground(record, owner))
        assertTrue(sessions.run(whilePaused, "screen", emptyMap()).isError)
        assertFalse(legacy.tasks.snapshot().paused)
        assertTrue(call("key", mapOf("key" to "back")).text.contains("先读取主屏"))
        assertTrue(call("screen", mapOf("background" to true)).isError)
        available = false
        assertTrue(call("screen").isError)
        assertTrue(call("key", mapOf("key" to "back")).text.contains("先读取主屏"))
        available = true
        // A changed default must not start a new background screen on resume.
        ready = true
        val beforeFreshRead = sessions.admit(null)
        assertFalse(call("screen").isError)
        assertTrue(sessions.run(beforeFreshRead, "screen", emptyMap()).isError)
        assertEquals(listOf(MAIN, MAIN), reads)
        assertFalse(call("handoff", handoffArgs).isError)
        assertEquals(listOf(MAIN, MAIN, MAIN), reads)
    }

    @Test fun aBackgroundPromptBorrowingMainDoesNotProvideForegroundPause() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        val record = checkNotNull(sessions.task(owner.taskId))
        onPrompt = {
            assertFalse(sessions.canPauseForeground(record, owner))
            assertFalse(sessions.pauseForeground(record, owner))
        }
        assertFalse(call("handoff", handoffArgs).isError)
        assertTrue(legacy.tasks.isCurrent(owner))
        assertEquals(listOf(BACKGROUND, BACKGROUND), reads)
    }

    @Test fun ordinaryForegroundStillWorks() {
        ready = false
        assertFalse(call("screen").isError)
        assertFalse(call("handoff", handoffArgs).isError)
        assertEquals(listOf(MAIN, MAIN), reads)
    }

    @Test fun channelLossDoesNotStopTheSamePublicIdWithAnOldGeneration() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        onRelease = { fail("a stale notification requested physical cleanup") }
        sessions.backgroundPeerLost(PhoneTasks.Owner(owner.taskId, owner.lifecycle - 1L, true))
        assertTrue(legacy.tasks.isCurrent(owner))
        assertEquals(1, sessions.backgroundHeldSlots())
        assertFalse(call("screen").isError)
    }

    @Test fun retiredPeerStopsOriginalTaskButKeepsLeaseUntilReleaseIsConfirmed() {
        assertFalse(call("screen").isError)
        val owner = checkNotNull(resource)
        var releaseConfirmed = false
        val attempts = mutableListOf<Long>()
        onRelease = { id ->
            attempts += id
            check(releaseConfirmed) { "no death or matching release ACK" }
        }
        sessions.backgroundPeerLost(owner)
        assertFalse(legacy.tasks.isCurrent(owner))
        assertEquals(PhoneTasks.StopSource.ENVIRONMENT, legacy.tasks.snapshot().stopSource)
        assertEquals(listOf(owner.taskId), attempts)
        assertEquals(1, sessions.backgroundHeldSlots())
        assertEquals(listOf(BACKGROUND), reads)
        sessions.backgroundPeerLost(PhoneTasks.Owner(owner.taskId, owner.lifecycle - 1L, true))
        assertEquals(listOf(owner.taskId), attempts) // A stale event must not retry another generation's failed cleanup.
        releaseConfirmed = true
        assertTrue(sessions.retryCleanup(owner.taskId))
        assertEquals(0, sessions.backgroundHeldSlots())
        sessions.backgroundPeerLost(owner)
        assertEquals(listOf(owner.taskId, owner.taskId), attempts)
    }

    @Test fun parkedDisplayCanOnlyBeCleanedByItsExactLossNotice() {
        val caller = PhoneCaller("park", "run", "call", 1)
        assertFalse(sessions.run(sessions.admit(caller), "screen", emptyMap()).isError)
        val owner = checkNotNull(resource)
        val released = mutableListOf<Long>()
        onRelease = { released += it }
        sessions.settleEnd(checkNotNull(sessions.admitEnd(caller.sessionId, caller.runId, "completed")))
        assertNotNull(sessions.parkedDisplay(owner.taskId))
        assertTrue(released.isEmpty())

        sessions.backgroundPeerLost(PhoneTasks.Owner(owner.taskId, owner.lifecycle - 1L, true))
        assertNotNull(sessions.parkedDisplay(owner.taskId))
        assertTrue(released.isEmpty())

        sessions.backgroundPeerLost(owner)
        assertNull(sessions.parkedDisplay(owner.taskId))
        assertEquals(listOf(owner.taskId), released)
        assertEquals(0, sessions.backgroundHeldSlots())
    }

    @Test fun quickOperatorStartsOnBackgroundAndLateStepCannotJoinTransferredTask() {
        val bridge = PhoneOperatorBridge({ SerialWorker.now() })
        val started = CompletableFuture<Map<String, Any?>>()
        val client = object : PhoneOperatorBridge.Client {
            override fun start(arguments: Map<String, Any?>, complete: (Any?) -> Unit) {
                started.complete(arguments)
            }
            override fun cancel(invocation: String) {}
        }
        bridge.attach(client)
        val server = McpServer(PhoneToolCatalog.listJson(), { _, _, _ -> error("unexpected dispatch") })
        val call = McpServer.Dispatch.Call(1, "task", mapOf("goal" to "check"),
            PhoneCaller("test", "run", "call", 1), server)
        val work = bridge.admit(call, sessions)
        val result = CompletableFuture.supplyAsync { work.run() }
        try {
            val args = started.get(5, SECONDS)
            assertEquals(true, args["background"])
            val record = checkNotNull(sessions.task(args["taskId"] as Long))
            assertFalse(move(record).isError)
            val late = CompletableFuture<ToolOutput>()
            bridge.step(client, args["invocation"] as String, "screen", mapOf("background" to false)) { late.complete(it) }
            assertTrue(late.get(5, SECONDS).isError)
            assertEquals(listOf(BACKGROUND, MAIN), reads)
        } finally {
            bridge.detach(client)
            result.get(5, SECONDS)
        }
    }
}
