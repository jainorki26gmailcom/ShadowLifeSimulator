--!strict

--[[
    PlayerSaveQueue
    ---------------
    SERVER-ONLY unified per-user single-flight persistence queue and internal
    server-wide DataStore dispatch coordinator.

    Guarantees:
    - All DataStore operations for a user (AcquireOrInit, InitialCommit, Save,
      Renew, Release) serialize strictly through one queue; no later operation
      overtakes an active or unresolved operation.
    - Save coalescing uses session-local causal `snapshotGeneration` ordering;
      same-version duplicates require exact iterative structural equality via
      private `areValuesExactlyEqual`. Stale versions `<= lastConfirmedVersion`
      are explicitly rejected (`rejectedAsStaleSnapshot = true`).
    - Server-wide budget coordination tracks synchronous in-flight reservations
      over StandardRead and StandardWrite, caps Background (2) and Urgent (8)
      concurrency, applies a global throttle cooldown, and releases reservations
      exactly once via an RAII guard (never prematurely while an RPC yields).
    - Explicit SchedulerAdapter + 5-state waiter machine guarantees exactly-once
      resumption across Roblox Task Scheduler and standalone Luau CLI tests.
    - AcquireOrInit contention retries preserve the original `opId` and
      `requestStartMonotonic`, capturing a fresh `nowUnix` and pure transform
      closure only after a definitively uncommitted attempt.
    - AmbiguousUnconfirmed halts the user queue so no new `opId` overwrites an
      unresolved operation's `lastWriteOpId` trail.
    - Shutdown promotes valid pending Save snapshots into departure Release ops,
      cancels standalone Renew ops, enforces the 20-second watchdog, and never
      releases budget reservations for still-yielded RPCs.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")

local DeepCopyUtility = require(Utilities:WaitForChild("DeepCopyUtility"))
local ValidationUtility = require(Utilities:WaitForChild("ValidationUtility"))

local Database = script.Parent
local ServerScriptService = Database.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local SessionLockProtocol = require(Database:WaitForChild("SessionLockProtocol"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

local DEFAULT_MAX_CONCURRENT_BACKGROUND = 2
local DEFAULT_MAX_CONCURRENT_URGENT = 8
local DEFAULT_GLOBAL_THROTTLE_COOLDOWN_SECONDS = 1.5
local SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS = 0.25
local MAX_VISITED_NODES = SaveSerializer.MAX_VISITED_NODES

local URGENCY_RANK: { [string]: number } = table.freeze({
    Background = 1,
    Normal = 2,
    Urgent = 3,
})

local COUNTER_FIELDS = {
    "activeCharacterCount",
    "householdCount",
    "legacyCount",
    "archivedAncestorCount",
}

local CANONICAL_PERSISTED_STATES: { SessionLockProtocol.PersistedOpState } = {
    "AlreadyCommitted_Reconciled",
    "NotCommitted_StateUnchanged",
    "LockedByOtherServer",
    "SessionAlreadyOwned",
    "OwnershipMismatch",
    "FenceViolation_LockLost",
    "RevisionConflict",
    "SchemaUnsupportedOrCorrupt",
    "UnsupportedSchemaVersion",
    "FutureSchemaVersion",
}
table.freeze(CANONICAL_PERSISTED_STATES)

local PERSISTED_STATE_INDEX_LOOKUP: { [string]: number } = {}
for index, state in CANONICAL_PERSISTED_STATES do
    PERSISTED_STATE_INDEX_LOOKUP[state] = index
end
table.freeze(PERSISTED_STATE_INDEX_LOOKUP)

local function asPersistedOpState(state: string?): SessionLockProtocol.PersistedOpState
    if state ~= nil then
        local index = PERSISTED_STATE_INDEX_LOOKUP[state]
        if index ~= nil then
            return CANONICAL_PERSISTED_STATES[index]
        end
    end
    return CANONICAL_PERSISTED_STATES[8]
end

export type SchedulerAdapter = {
    spawn: (fn: () -> ()) -> (),
    resumeThread: (th: thread, ...any) -> (boolean, string?),
    defer: ((fn: () -> ()) -> ())?,
}

export type QueueDependencies = {
    adapter: PersistenceTypes.DataStoreAdapter,
    scheduler: SchedulerAdapter?,
    clockUnix: (() -> number)?,
    clockMonotonic: (() -> number)?,
    generateId: (() -> string)?,
    waitFn: ((seconds: number) -> ())?,
    randomFn: (() -> number)?,
    getPlaceVersion: (() -> number)?,
    getServerJobId: (() -> string)?,
    isPlayerPresent: ((userId: number) -> boolean)?,
    isShuttingDown: (() -> boolean)?,
    getShutdownDeadlineMonotonic: (() -> number?)?,
    canDispatchForSession: ((
        userId: number,
        sessionId: PersistenceTypes.SessionId,
        opKind: PersistenceTypes.OperationKind
    ) -> (boolean, string?))?,
    maxConcurrentBackgroundDispatches: number?,
    maxConcurrentUrgentDispatches: number?,
    globalThrottleCooldownSeconds: number?,
    onSessionFenced: ((event: PersistenceTypes.FenceEvent) -> ())?,
    onOperationSettled: ((userId: number, result: QueueOperationResult) -> ())?,
    onLog: ((level: "Info" | "Warn" | "Error", message: string) -> ())?,
}

export type AcquireRequest = {
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    allowContentionRetries: boolean?,
}

export type CommitInitialRequest = {
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    expectedBaseRevision: number,
    snapshotGeneration: number,
    requestId: string?,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope,
    preparedCounters: PersistenceTypes.IntegrityCounters,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
    urgency: PersistenceTypes.SaveUrgency,
    reason: PersistenceTypes.SaveReason,
}

export type SaveRequest = CommitInitialRequest

export type RenewRequest = {
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    expectedBaseRevision: number,
    urgency: PersistenceTypes.SaveUrgency,
    reason: PersistenceTypes.SaveReason,
}

export type ReleaseRequest = {
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    expectedBaseRevision: number,
    snapshotGeneration: number?,
    requestId: string?,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
    preparedCounters: PersistenceTypes.IntegrityCounters?,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
    discardPendingSaves: boolean?,
    urgency: PersistenceTypes.SaveUrgency,
    reason: PersistenceTypes.SaveReason,
}

export type QueueOperationResult = PersistenceTypes.SaveResult & {
    recordState: PersistenceTypes.RecordState?,
    persistedRecord: PersistenceTypes.StoredPlayerRecord?,
    requestStartMonotonic: number,
    committedSnapshotGeneration: number?,
    wasCrashRecovery: boolean?,
    wasDeferredForBudget: boolean,
    wasCoalesced: boolean,
    rejectedAsStaleSnapshot: boolean,
    persistedState: SessionLockProtocol.PersistedOpState?,
}

export type CoordinatorDiagnostics = {
    reservedInFlightReads: number,
    reservedInFlightWrites: number,
    inFlightBackgroundCount: number,
    inFlightUrgentCount: number,
    globalThrottleUntilMonotonic: number,
    activeUserCount: number,
    unresolvedUserCount: number,
    isShuttingDown: boolean,
    shutdownDeadlineMonotonic: number?,
}

export type PlayerQueueDiagnostics = {
    userId: number,
    hasInFlightOp: boolean,
    inFlightOpKind: PersistenceTypes.OperationKind?,
    inFlightOpId: PersistenceTypes.WriteOperationId?,
    inFlightSnapshotGeneration: number?,
    hasPendingInitialCommit: boolean,
    hasPendingSave: boolean,
    pendingSaveGeneration: number?,
    hasPendingRenew: boolean,
    hasPendingRelease: boolean,
    hasUnresolvedOp: boolean,
    lastConfirmedSnapshotGeneration: number,
    lastDeferralReason: string?,
}

export type PlayerSaveQueueInstance = {
    AcquireOrInit: (request: AcquireRequest) -> QueueOperationResult,
    EnqueueInitialCommit: (request: CommitInitialRequest) -> QueueOperationResult,
    EnqueueSave: (request: SaveRequest) -> QueueOperationResult,
    EnqueueRenew: (request: RenewRequest) -> QueueOperationResult,
    EnqueueRelease: (request: ReleaseRequest) -> QueueOperationResult,
    CancelPendingForUser: (userId: number, reason: string) -> (),
    AwaitUserDrain: (userId: number, timeoutSeconds: number?) -> boolean,
    BeginShutdown: (timeoutSeconds: number?) -> number,
    ExpireShutdownWatchdog: () -> number,
    GetUserDiagnostics: (userId: number) -> PlayerQueueDiagnostics?,
    GetCoordinatorDiagnostics: () -> CoordinatorDiagnostics,
    GetActiveUserIds: () -> { number },
    HasUnresolvedOperations: () -> boolean,
    PumpOnce: () -> number,
}

type WaiterState = "Created" | "CompletedBeforeYield" | "Parked" | "Resumed" | "DeadOrCancelled"

type Waiter = {
    state: WaiterState,
    thread: thread?,
    result: QueueOperationResult?,
    wasCoalesced: boolean,
    requestedGeneration: number?,
}

type DrainWaiter = {
    state: WaiterState,
    thread: thread?,
    drained: boolean?,
}

type PendingOp = {
    opKind: PersistenceTypes.OperationKind,
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    expectedBaseRevision: number?,
    snapshotGeneration: number?,
    requestId: string?,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
    preparedCounters: PersistenceTypes.IntegrityCounters?,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
    discardPendingSaves: boolean,
    allowContentionRetries: boolean,
    urgency: PersistenceTypes.SaveUrgency,
    reason: PersistenceTypes.SaveReason,
    enqueueOrder: number,
    waiters: { Waiter },
}

type ActivePhase = "ReadyForUpdate" | "RpcInFlight" | "ReadyForVerifyRead" | "VerifyReadInFlight"

type ActiveOp = {
    opKind: PersistenceTypes.OperationKind,
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    opId: PersistenceTypes.WriteOperationId,
    expectedBaseRevision: number?,
    snapshotGeneration: number?,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
    preparedCounters: PersistenceTypes.IntegrityCounters?,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
    allowContentionRetries: boolean,
    urgency: PersistenceTypes.SaveUrgency,
    reason: PersistenceTypes.SaveReason,
    enqueueOrder: number,
    requestStartMonotonic: number,
    attemptNowUnix: number?,
    cachedTransform: PersistenceTypes.UpdateTransformCallback?,
    contentionAttempt: number,
    transportAttempt: number,
    totalAttempts: number,
    verifyAttempts: number,
    phase: ActivePhase,
    nextEligibleDispatchMonotonic: number,
    wasDeferredForBudget: boolean,
    wasCrashRecovery: boolean,
    lastErrorMessage: string?,
    lastPersistedState: SessionLockProtocol.PersistedOpState?,
    waiters: { Waiter },
}

type UserQueue = {
    userId: number,
    key: PersistenceTypes.StorageKey,
    sessionId: PersistenceTypes.SessionId?,
    lastConfirmedRevision: number,
    lastConfirmedSnapshotGeneration: number,
    hasUnresolvedOp: boolean,
    unresolvedReason: string?,
    isAcquiring: boolean,
    isAwaitingAcquire: boolean,
    lastDeferralReason: string?,
    inFlightOp: ActiveOp?,
    pendingAcquire: PendingOp?,
    pendingInitialCommit: PendingOp?,
    pendingSaveSlot: PendingOp?,
    pendingRenew: PendingOp?,
    pendingRelease: PendingOp?,
    drainWaiters: { DrainWaiter },
}

type EqFrame = {
    kind: "Enter" | "Exit",
    a: unknown,
    b: unknown,
}

local PlayerSaveQueue = {}

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function formatErrorMessage(err: unknown): string
    if typeof(err) == "string" then
        return if #err > 0 then err else "Empty error message."
    end
    local ok, formatted = pcall(tostring, err)
    if ok and typeof(formatted) == "string" and #formatted > 0 then
        return formatted
    end
    return string.format("Unformattable error value (%s).", typeof(err))
end

local function maxUrgency(
    a: PersistenceTypes.SaveUrgency,
    b: PersistenceTypes.SaveUrgency
): PersistenceTypes.SaveUrgency
    if URGENCY_RANK[b] > URGENCY_RANK[a] then
        return b
    end
    return a
end

local function isThrottleError(errMessage: string?): boolean
    if typeof(errMessage) ~= "string" then
        return false
    end
    local lower = string.lower(errMessage)
    if string.find(lower, "throttl", 1, true) ~= nil then
        return true
    end
    if string.find(lower, "queue full", 1, true) ~= nil then
        return true
    end
    if
        string.find(errMessage, "301", 1, true) ~= nil
        or string.find(errMessage, "302", 1, true) ~= nil
        or string.find(errMessage, "303", 1, true) ~= nil
        or string.find(errMessage, "304", 1, true) ~= nil
        or string.find(errMessage, "305", 1, true) ~= nil
        or string.find(errMessage, "306", 1, true) ~= nil
    then
        return true
    end
    return false
end

local function isValidUrgency(value: unknown): boolean
    return typeof(value) == "string" and URGENCY_RANK[value :: string] ~= nil
end

local function validateSnapshotGeneration(value: unknown, label: string): number
    if not ValidationUtility.IsIntegerInRange(value, 1, StorageKeyUtility.MAX_SAFE_INTEGER) then
        error(label .. " must be a positive safe integer (>= 1).", 3)
    end
    return value :: number
end

local function validateNonEmptyString(value: unknown, label: string): string
    if typeof(value) ~= "string" or #(value :: string) == 0 then
        error(label .. " must be a non-empty string.", 3)
    end
    return value :: string
end

local function shallowCopyCounters(
    counters: PersistenceTypes.IntegrityCounters
): PersistenceTypes.IntegrityCounters
    assert(
        typeof(counters) == "table" and not hasMetatable(counters),
        "Invalid integrity counters."
    )
    local raw = counters :: { [unknown]: unknown }
    for _, field in COUNTER_FIELDS do
        if
            not ValidationUtility.IsIntegerInRange(
                raw[field],
                0,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            error("preparedCounters." .. field .. " must be a non-negative safe integer.", 3)
        end
    end
    return {
        activeCharacterCount = counters.activeCharacterCount,
        householdCount = counters.householdCount,
        legacyCount = counters.legacyCount,
        archivedAncestorCount = counters.archivedAncestorCount,
    }
end

local function copyRuntimeMetrics(
    metrics: PersistenceTypes.RuntimePayloadMetrics?
): PersistenceTypes.RuntimePayloadMetrics?
    if metrics == nil then
        return nil
    end
    return {
        encodedJsonBytes = metrics.encodedJsonBytes,
        thresholdStatus = metrics.thresholdStatus,
        measuredAtMonotonic = metrics.measuredAtMonotonic,
    }
end

--- Private iterative exact structural equality comparator used exclusively for
--- rare same-generation duplicate verification (zero extra per-slot memory).
local function areValuesExactlyEqual(rootA: unknown, rootB: unknown): (boolean, string?)
    local stack: { EqFrame } = {
        { kind = "Enter", a = rootA, b = rootB },
    }
    local activeA: { [unknown]: boolean } = {}
    local activeB: { [unknown]: boolean } = {}
    local visited = 0

    while #stack > 0 do
        local top = #stack
        local frame = stack[top]
        stack[top] = nil

        if frame.kind == "Exit" then
            activeA[frame.a] = nil
            activeB[frame.b] = nil
            continue
        end

        visited += 1
        if visited > MAX_VISITED_NODES then
            return false, "MaxNodesExceeded"
        end

        local a = frame.a
        local b = frame.b
        local typeA = typeof(a)
        if typeA ~= typeof(b) then
            return false, nil
        end

        if typeA ~= "table" then
            if a ~= b then
                return false, nil
            end
            continue
        end

        if hasMetatable(a) or hasMetatable(b) then
            return false, "HasMetatable"
        end
        if activeA[a] or activeB[b] then
            return false, "CyclicTable"
        end
        if a == b then
            continue
        end

        activeA[a] = true
        activeB[b] = true
        table.insert(stack, { kind = "Exit", a = a, b = b })

        local tblA = a :: { [unknown]: unknown }
        local tblB = b :: { [unknown]: unknown }
        local countA = 0
        for key, valA in tblA do
            countA += 1
            local valB = tblB[key]
            if valB == nil then
                return false, nil
            end
            table.insert(stack, { kind = "Enter", a = valA, b = valB })
        end

        local countB = 0
        for _key, _valB in tblB do
            countB += 1
            if countB > countA then
                return false, nil
            end
        end
        if countB ~= countA then
            return false, nil
        end
    end

    return true, nil
end

local function makeDefaultScheduler(): SchedulerAdapter
    local function defaultSpawn(fn: () -> ())
        task.spawn(fn)
    end
    local function defaultDefer(fn: () -> ())
        task.defer(fn)
    end
    local function defaultResumeThread(th: thread, ...: any): (boolean, string?)
        if coroutine.status(th) ~= "suspended" then
            return false, "thread_not_suspended"
        end
        task.spawn(th, ...)
        return true, nil
    end
    return {
        spawn = defaultSpawn,
        resumeThread = defaultResumeThread,
        defer = defaultDefer,
    }
end

local function defaultClockUnix(): number
    return DateTime.now().UnixTimestamp
end

local function defaultClockMonotonic(): number
    return os.clock()
end

local function defaultGenerateId(): string
    return game:GetService("HttpService"):GenerateGUID(false)
end

local function defaultWaitFn(seconds: number)
    task.wait(seconds)
end

local function defaultRandomFn(): number
    return math.random()
end

local function defaultGetPlaceVersion(): number
    return game.PlaceVersion
end

local function defaultGetServerJobId(): string
    local jobId = game.JobId
    if jobId ~= "" then
        return jobId
    end
    return "StudioLocal"
end

local function defaultIsPlayerPresent(_userId: number): boolean
    return true
end

local function defaultIsShuttingDown(): boolean
    return false
end

local function defaultGetShutdownDeadline(): number?
    return nil
end

local function makeWaiter(requestedGeneration: number?): Waiter
    return {
        state = "Created",
        thread = nil,
        result = nil,
        wasCoalesced = false,
        requestedGeneration = requestedGeneration,
    }
end

local function makeDrainWaiter(): DrainWaiter
    return {
        state = "Created",
        thread = nil,
        drained = nil,
    }
end

local function makeResult(
    success: boolean,
    outcome: PersistenceTypes.WriteOutcome,
    opKind: PersistenceTypes.OperationKind,
    opId: PersistenceTypes.WriteOperationId,
    requestStartMonotonic: number,
    attempts: number,
    options: {
        committedRevision: number?,
        runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
        errorMessage: string?,
        recordState: PersistenceTypes.RecordState?,
        persistedRecord: PersistenceTypes.StoredPlayerRecord?,
        committedSnapshotGeneration: number?,
        wasCrashRecovery: boolean?,
        wasDeferredForBudget: boolean?,
        wasCoalesced: boolean?,
        rejectedAsStaleSnapshot: boolean?,
        persistedState: SessionLockProtocol.PersistedOpState?,
    }?
): QueueOperationResult
    return {
        success = success,
        outcome = outcome,
        operationKind = opKind,
        operationId = opId,
        committedRevision = if options ~= nil then options.committedRevision else nil,
        runtimeMetrics = if options ~= nil then copyRuntimeMetrics(options.runtimeMetrics) else nil,
        attempts = attempts,
        errorMessage = if options ~= nil then options.errorMessage else nil,
        recordState = if options ~= nil then options.recordState else nil,
        persistedRecord = if options ~= nil then options.persistedRecord else nil,
        requestStartMonotonic = requestStartMonotonic,
        committedSnapshotGeneration = if options ~= nil
            then options.committedSnapshotGeneration
            else nil,
        wasCrashRecovery = if options ~= nil then options.wasCrashRecovery else nil,
        wasDeferredForBudget = if options ~= nil and options.wasDeferredForBudget ~= nil
            then options.wasDeferredForBudget
            else false,
        wasCoalesced = if options ~= nil and options.wasCoalesced ~= nil
            then options.wasCoalesced
            else false,
        rejectedAsStaleSnapshot = if options ~= nil
                and options.rejectedAsStaleSnapshot ~= nil
            then options.rejectedAsStaleSnapshot
            else false,
        persistedState = if options ~= nil then options.persistedState else nil,
    }
end

local function mapPersistedStateToOutcome(
    persistedState: SessionLockProtocol.PersistedOpState
): PersistenceTypes.WriteOutcome
    if persistedState == "AlreadyCommitted_Reconciled" then
        return "AlreadyCommitted_Reconciled"
    elseif persistedState == "NotCommitted_StateUnchanged" then
        return "NotCommitted_StateUnchanged"
    elseif persistedState == "LockedByOtherServer" then
        return "LockedByOtherServer"
    elseif persistedState == "RevisionConflict" then
        return "RevisionConflict"
    elseif
        persistedState == "FenceViolation_LockLost"
        or persistedState == "OwnershipMismatch"
        or persistedState == "SessionAlreadyOwned"
    then
        return "FenceViolation_LockLost"
    else
        return "SchemaUnsupportedOrCorrupt"
    end
end

local function assertYieldable()
    assert(coroutine.isyieldable(), "PlayerSaveQueue operation must run on a yieldable thread.")
end

local function isUserIdle(user: UserQueue): boolean
    return user.inFlightOp == nil
        and user.pendingAcquire == nil
        and user.pendingInitialCommit == nil
        and user.pendingSaveSlot == nil
        and user.pendingRenew == nil
        and user.pendingRelease == nil
        and not user.isAcquiring
end

--- Constructs one server-wide PlayerSaveQueue instance owning all per-user
--- single-flight queues and the internal DataStore budget/dispatch coordinator.
function PlayerSaveQueue.new(deps: QueueDependencies): PlayerSaveQueueInstance
    assert(typeof(deps) == "table" and not hasMetatable(deps), "deps must be a plain table.")
    assert(typeof(deps.adapter) == "table", "deps.adapter must be a DataStoreAdapter table.")

    local adapter = deps.adapter
    local scheduler: SchedulerAdapter = if deps.scheduler ~= nil
        then deps.scheduler
        else makeDefaultScheduler()
    assert(typeof(scheduler.spawn) == "function", "scheduler.spawn must be a function.")
    assert(
        typeof(scheduler.resumeThread) == "function",
        "scheduler.resumeThread must be a function."
    )

    local clockUnix: () -> number = if deps.clockUnix ~= nil
        then deps.clockUnix
        else defaultClockUnix
    local clockMonotonic: () -> number = if deps.clockMonotonic ~= nil
        then deps.clockMonotonic
        else defaultClockMonotonic
    local generateId: () -> string = if deps.generateId ~= nil
        then deps.generateId
        else defaultGenerateId
    local waitFn: (seconds: number) -> () = if deps.waitFn ~= nil
        then deps.waitFn
        else defaultWaitFn
    local randomFn: () -> number = if deps.randomFn ~= nil then deps.randomFn else defaultRandomFn
    local getPlaceVersion: () -> number = if deps.getPlaceVersion ~= nil
        then deps.getPlaceVersion
        else defaultGetPlaceVersion
    local getServerJobId: () -> string = if deps.getServerJobId ~= nil
        then deps.getServerJobId
        else defaultGetServerJobId
    local isPlayerPresent: (userId: number) -> boolean = if deps.isPlayerPresent ~= nil
        then deps.isPlayerPresent
        else defaultIsPlayerPresent
    local externalIsShuttingDown: () -> boolean = if deps.isShuttingDown ~= nil
        then deps.isShuttingDown
        else defaultIsShuttingDown
    local externalGetShutdownDeadline: () -> number? = if deps.getShutdownDeadlineMonotonic ~= nil
        then deps.getShutdownDeadlineMonotonic
        else defaultGetShutdownDeadline
    local canDispatchForSession = deps.canDispatchForSession
    local onSessionFenced = deps.onSessionFenced
    local onOperationSettled = deps.onOperationSettled
    local onLog = deps.onLog

    local maxConcurrentBackground: number = if deps.maxConcurrentBackgroundDispatches ~= nil
        then deps.maxConcurrentBackgroundDispatches
        else DEFAULT_MAX_CONCURRENT_BACKGROUND
    assert(
        ValidationUtility.IsIntegerInRange(maxConcurrentBackground, 1, 64),
        "maxConcurrentBackgroundDispatches must be an integer in [1, 64]."
    )

    local maxConcurrentUrgent: number = if deps.maxConcurrentUrgentDispatches ~= nil
        then deps.maxConcurrentUrgentDispatches
        else DEFAULT_MAX_CONCURRENT_URGENT
    assert(
        ValidationUtility.IsIntegerInRange(maxConcurrentUrgent, 1, 64),
        "maxConcurrentUrgentDispatches must be an integer in [1, 64]."
    )

    local globalThrottleCooldown: number = if deps.globalThrottleCooldownSeconds ~= nil
        then deps.globalThrottleCooldownSeconds
        else DEFAULT_GLOBAL_THROTTLE_COOLDOWN_SECONDS
    assert(
        ValidationUtility.IsFiniteNumber(globalThrottleCooldown) and globalThrottleCooldown >= 0,
        "globalThrottleCooldownSeconds must be a finite non-negative number."
    )

    local users: { [number]: UserQueue } = {}
    local reservedInFlightReads = 0
    local reservedInFlightWrites = 0
    local inFlightBackgroundCount = 0
    local inFlightUrgentCount = 0
    local globalThrottleUntilMonotonic = 0
    local nextEnqueueOrder = 0
    local internalShuttingDown = false
    local internalShutdownDeadline: number? = nil
    local timerScheduled = false

    local function log(level: "Info" | "Warn" | "Error", message: string)
        if onLog ~= nil then
            pcall(onLog, level, message)
        end
    end

    local function isShuttingDown(): boolean
        return internalShuttingDown or externalIsShuttingDown()
    end

    local function getShutdownDeadline(): number?
        local ext = externalGetShutdownDeadline()
        if internalShutdownDeadline == nil then
            return ext
        end
        if ext == nil then
            return internalShutdownDeadline
        end
        return math.min(internalShutdownDeadline, ext)
    end

    local function computeRemainingShutdown(nowMonotonic: number): number?
        local deadline = getShutdownDeadline()
        if deadline == nil then
            return nil
        end
        return math.max(0, deadline - nowMonotonic)
    end

    local function allocateOrder(): number
        nextEnqueueOrder += 1
        return nextEnqueueOrder
    end

    local function emitFence(userId: number, sessionId: PersistenceTypes.SessionId, reason: string)
        local fencedListener = onSessionFenced
        if fencedListener == nil then
            return
        end
        local event: PersistenceTypes.FenceEvent = table.freeze({
            userId = userId,
            sessionId = sessionId,
            reason = reason,
            detectedAtMonotonic = clockMonotonic(),
        })
        scheduler.spawn(function()
            local ok, err = pcall(function(): unknown
                fencedListener(event)
                return nil
            end)
            if not ok then
                log("Error", "onSessionFenced listener threw: " .. formatErrorMessage(err))
            end
        end)
    end

    local function settleWaiter(waiter: Waiter, result: QueueOperationResult)
        if
            waiter.state == "Resumed"
            or waiter.state == "CompletedBeforeYield"
            or waiter.state == "DeadOrCancelled"
        then
            return
        end
        waiter.result = result
        if waiter.state == "Created" then
            waiter.state = "CompletedBeforeYield"
            return
        end
        local th = waiter.thread
        waiter.thread = nil
        if th == nil or coroutine.status(th) ~= "suspended" then
            waiter.state = "DeadOrCancelled"
            log("Warn", "Waiter coroutine was not suspended during settlement.")
            return
        end
        waiter.state = "Resumed"
        local ok, err = scheduler.resumeThread(th, result)
        if not ok then
            log("Error", "scheduler.resumeThread failed: " .. tostring(err))
        end
    end

    local function settleDrainWaiter(waiter: DrainWaiter, drained: boolean)
        if
            waiter.state == "Resumed"
            or waiter.state == "CompletedBeforeYield"
            or waiter.state == "DeadOrCancelled"
        then
            return
        end
        waiter.drained = drained
        if waiter.state == "Created" then
            waiter.state = "CompletedBeforeYield"
            return
        end
        local th = waiter.thread
        waiter.thread = nil
        if th == nil or coroutine.status(th) ~= "suspended" then
            waiter.state = "DeadOrCancelled"
            return
        end
        waiter.state = "Resumed"
        scheduler.resumeThread(th, drained)
    end

    local function awaitWaiter(waiter: Waiter): QueueOperationResult
        if waiter.state == "CompletedBeforeYield" then
            return waiter.result :: QueueOperationResult
        end
        waiter.thread = coroutine.running()
        waiter.state = "Parked"
        return coroutine.yield()
    end

    local function awaitDrainWaiter(waiter: DrainWaiter): boolean
        if waiter.state == "CompletedBeforeYield" then
            return waiter.drained == true
        end
        waiter.thread = coroutine.running()
        waiter.state = "Parked"
        return coroutine.yield()
    end

    local function settleWaiterList(
        waiters: { Waiter },
        baseResult: QueueOperationResult,
        forceCoalescedForOthers: boolean?
    )
        local primaryIndex = #waiters
        for idx, waiter in waiters do
            local isCoalesced = waiter.wasCoalesced
                or (forceCoalescedForOthers == true and idx ~= primaryIndex)
            local perWaiter: QueueOperationResult = {
                success = baseResult.success,
                outcome = baseResult.outcome,
                operationKind = baseResult.operationKind,
                operationId = baseResult.operationId,
                committedRevision = baseResult.committedRevision,
                runtimeMetrics = copyRuntimeMetrics(baseResult.runtimeMetrics),
                attempts = baseResult.attempts,
                errorMessage = baseResult.errorMessage,
                recordState = baseResult.recordState,
                persistedRecord = baseResult.persistedRecord,
                requestStartMonotonic = baseResult.requestStartMonotonic,
                committedSnapshotGeneration = baseResult.committedSnapshotGeneration,
                wasCrashRecovery = baseResult.wasCrashRecovery,
                wasDeferredForBudget = baseResult.wasDeferredForBudget,
                wasCoalesced = isCoalesced,
                rejectedAsStaleSnapshot = baseResult.rejectedAsStaleSnapshot,
                persistedState = baseResult.persistedState,
            }
            settleWaiter(waiter, perWaiter)
        end
    end

    local function notifyDrainIfIdle(user: UserQueue)
        if not isUserIdle(user) then
            return
        end
        if #user.drainWaiters > 0 then
            local toSettle = user.drainWaiters
            user.drainWaiters = {}
            for _, dw in toSettle do
                settleDrainWaiter(dw, not user.hasUnresolvedOp)
            end
        end
        if not user.hasUnresolvedOp and user.sessionId == nil then
            users[user.userId] = nil
        end
    end

    local function getOrCreateUser(userId: number): UserQueue
        local existing = users[userId]
        if existing ~= nil then
            return existing
        end
        local key = StorageKeyUtility.BuildPlayerKey(userId)
        local created: UserQueue = {
            userId = userId,
            key = key,
            sessionId = nil,
            lastConfirmedRevision = 0,
            lastConfirmedSnapshotGeneration = 0,
            hasUnresolvedOp = false,
            unresolvedReason = nil,
            isAcquiring = false,
            isAwaitingAcquire = false,
            lastDeferralReason = nil,
            inFlightOp = nil,
            pendingAcquire = nil,
            pendingInitialCommit = nil,
            pendingSaveSlot = nil,
            pendingRenew = nil,
            pendingRelease = nil,
            drainWaiters = {},
        }
        users[userId] = created
        return created
    end

    local function cancelPendingSlot(
        slot: PendingOp?,
        reason: string,
        nowMonotonic: number,
        outcome: PersistenceTypes.WriteOutcome?
    )
        if slot == nil then
            return
        end
        local res = makeResult(
            false,
            outcome or "NotCommitted_StateUnchanged",
            slot.opKind,
            "",
            nowMonotonic,
            0,
            { errorMessage = reason }
        )
        settleWaiterList(slot.waiters, res, false)
    end

    local function failAllPendingForUser(
        user: UserQueue,
        outcome: PersistenceTypes.WriteOutcome,
        reason: string,
        nowMonotonic: number
    )
        local pAcq = user.pendingAcquire
        local pInit = user.pendingInitialCommit
        local pSave = user.pendingSaveSlot
        local pRenew = user.pendingRenew
        local pRel = user.pendingRelease
        user.pendingAcquire = nil
        user.pendingInitialCommit = nil
        user.pendingSaveSlot = nil
        user.pendingRenew = nil
        user.pendingRelease = nil
        user.isAcquiring = false
        cancelPendingSlot(pAcq, reason, nowMonotonic, outcome)
        cancelPendingSlot(pInit, reason, nowMonotonic, outcome)
        cancelPendingSlot(pSave, reason, nowMonotonic, outcome)
        cancelPendingSlot(pRenew, reason, nowMonotonic, outcome)
        cancelPendingSlot(pRel, reason, nowMonotonic, outcome)
    end

    local function appendMovedWaiters(dst: { Waiter }, src: { Waiter })
        for _, w in src do
            w.wasCoalesced = true
            table.insert(dst, w)
        end
    end

    local function promotePendingOpToActive(user: UserQueue, pending: PendingOp): ActiveOp
        local opId = generateId()
        local requestStart = clockMonotonic()
        local expectedRev = pending.expectedBaseRevision
        if pending.opKind ~= "AcquireOrInit" and user.lastConfirmedRevision > 0 then
            expectedRev = user.lastConfirmedRevision
        end
        return {
            opKind = pending.opKind,
            userId = pending.userId,
            sessionId = pending.sessionId,
            opId = opId,
            expectedBaseRevision = expectedRev,
            snapshotGeneration = pending.snapshotGeneration,
            preparedEnvelope = pending.preparedEnvelope,
            preparedCounters = pending.preparedCounters,
            runtimeMetrics = pending.runtimeMetrics,
            allowContentionRetries = pending.allowContentionRetries,
            urgency = pending.urgency,
            reason = pending.reason,
            enqueueOrder = pending.enqueueOrder,
            requestStartMonotonic = requestStart,
            attemptNowUnix = nil,
            cachedTransform = nil,
            contentionAttempt = 0,
            transportAttempt = 0,
            totalAttempts = 0,
            verifyAttempts = 0,
            phase = "ReadyForUpdate",
            nextEligibleDispatchMonotonic = 0,
            wasDeferredForBudget = false,
            wasCrashRecovery = false,
            lastErrorMessage = nil,
            lastPersistedState = nil,
            waiters = pending.waiters,
        }
    end

    local function selectNextPendingForUser(user: UserQueue): PendingOp?
        if user.inFlightOp ~= nil or user.hasUnresolvedOp then
            return nil
        end
        if user.pendingAcquire ~= nil then
            local op = user.pendingAcquire
            user.pendingAcquire = nil
            return op
        end
        if user.pendingInitialCommit ~= nil then
            local op = user.pendingInitialCommit
            user.pendingInitialCommit = nil
            return op
        end
        if user.pendingRelease ~= nil then
            local op = user.pendingRelease
            user.pendingRelease = nil
            return op
        end
        if user.pendingSaveSlot ~= nil then
            local op = user.pendingSaveSlot
            user.pendingSaveSlot = nil
            return op
        end
        if user.pendingRenew ~= nil then
            local op = user.pendingRenew
            user.pendingRenew = nil
            return op
        end
        return nil
    end

    local function computeJitter(maxJitter: number): number
        if maxJitter <= 0 then
            return 0
        end
        local r = randomFn()
        if not ValidationUtility.IsFiniteNumber(r) then
            return 0
        end
        local clamped = math.clamp(r, 0, 1)
        return clamped * maxJitter
    end

    local function clampDelayToShutdown(delay: number, nowMonotonic: number): number
        local remaining = computeRemainingShutdown(nowMonotonic)
        if remaining == nil then
            return delay
        end
        return math.min(delay, remaining)
    end

    local function computeBackoffDelay(transportAttempt: number, nowMonotonic: number): number
        local exponent = math.max(0, transportAttempt - 1)
        local base = math.min(
            PersistenceConfig.RETRY_BASE_DELAY_SECONDS * (2 ^ exponent),
            PersistenceConfig.RETRY_MAX_DELAY_SECONDS
        )
        local delay = base + computeJitter(PersistenceConfig.RETRY_JITTER_SECONDS)
        return clampDelayToShutdown(delay, nowMonotonic)
    end

    local function buildTransformForOp(op: ActiveOp): PersistenceTypes.UpdateTransformCallback
        if op.attemptNowUnix == nil then
            op.attemptNowUnix = clockUnix()
        end
        local nowUnix = op.attemptNowUnix :: number
        local placeVersion = getPlaceVersion()
        local serverJobId = getServerJobId()

        if op.opKind == "AcquireOrInit" then
            local innerTransform = SessionLockProtocol.BuildAcquireOrInitTransform({
                ownerUserId = op.userId,
                sessionId = op.sessionId,
                serverJobId = serverJobId,
                opId = op.opId,
                nowUnix = nowUnix,
                placeVersion = placeVersion,
            })
            return function(
                existingValue: unknown,
                keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
            ): unknown
                if typeof(existingValue) == "table" then
                    local existingLock = (existingValue :: { [unknown]: unknown }).sessionLock
                    if
                        typeof(existingLock) == "table"
                        and (existingLock :: { [unknown]: unknown }).sessionId ~= op.sessionId
                    then
                        op.wasCrashRecovery = true
                    else
                        op.wasCrashRecovery = false
                    end
                else
                    op.wasCrashRecovery = false
                end
                return innerTransform(existingValue, keyMetadata)
            end
        elseif op.opKind == "InitialCommit" then
            return SessionLockProtocol.BuildInitialCommitTransform({
                ownerUserId = op.userId,
                sessionId = op.sessionId,
                serverJobId = serverJobId,
                opId = op.opId,
                nowUnix = nowUnix,
                placeVersion = placeVersion,
                expectedBaseRevision = op.expectedBaseRevision :: number,
                preparedEnvelope = op.preparedEnvelope :: ServerCharacterTypes.ServerSaveEnvelope,
                preparedIntegrityCounters = op.preparedCounters :: PersistenceTypes.IntegrityCounters,
            })
        elseif op.opKind == "Save" then
            return SessionLockProtocol.BuildSaveTransform({
                ownerUserId = op.userId,
                sessionId = op.sessionId,
                serverJobId = serverJobId,
                opId = op.opId,
                nowUnix = nowUnix,
                placeVersion = placeVersion,
                expectedBaseRevision = op.expectedBaseRevision :: number,
                preparedEnvelope = op.preparedEnvelope :: ServerCharacterTypes.ServerSaveEnvelope,
                preparedIntegrityCounters = op.preparedCounters :: PersistenceTypes.IntegrityCounters,
            })
        elseif op.opKind == "Renew" then
            return SessionLockProtocol.BuildRenewTransform({
                ownerUserId = op.userId,
                sessionId = op.sessionId,
                serverJobId = serverJobId,
                opId = op.opId,
                nowUnix = nowUnix,
                placeVersion = placeVersion,
                expectedBaseRevision = op.expectedBaseRevision :: number,
            })
        else
            return SessionLockProtocol.BuildReleaseTransform({
                ownerUserId = op.userId,
                sessionId = op.sessionId,
                serverJobId = serverJobId,
                opId = op.opId,
                nowUnix = nowUnix,
                placeVersion = placeVersion,
                expectedBaseRevision = op.expectedBaseRevision :: number,
                preparedEnvelope = op.preparedEnvelope,
                preparedIntegrityCounters = op.preparedCounters,
            })
        end
    end

    local function buildOpSpec(op: ActiveOp): SessionLockProtocol.VerifyOpSpec
        return {
            opKind = op.opKind,
            ownerUserId = op.userId,
            sessionId = op.sessionId,
            opId = op.opId,
            nowUnix = op.attemptNowUnix or clockUnix(),
            expectedBaseRevision = op.expectedBaseRevision,
            expectActiveEnvelope = op.opKind == "Release" and op.preparedEnvelope ~= nil,
        }
    end

    local function makeReservationGuard(
        readUnits: number,
        writeUnits: number,
        isBackground: boolean,
        isUrgent: boolean
    ): () -> ()
        reservedInFlightReads += readUnits
        reservedInFlightWrites += writeUnits
        if isBackground then
            inFlightBackgroundCount += 1
        elseif isUrgent then
            inFlightUrgentCount += 1
        end
        local released = false
        return function()
            if released then
                return
            end
            released = true
            reservedInFlightReads = math.max(0, reservedInFlightReads - readUnits)
            reservedInFlightWrites = math.max(0, reservedInFlightWrites - writeUnits)
            if isBackground then
                inFlightBackgroundCount = math.max(0, inFlightBackgroundCount - 1)
            elseif isUrgent then
                inFlightUrgentCount = math.max(0, inFlightUrgentCount - 1)
            end
        end
    end

    local pumpOnceInternal: () -> number
    local scheduleWakeTimer: () -> ()

    local function finishActiveOp(
        user: UserQueue,
        op: ActiveOp,
        result: QueueOperationResult,
        markUnresolved: boolean,
        fenceReason: string?
    )
        if user.inFlightOp == op then
            user.inFlightOp = nil
        end
        if op.opKind == "AcquireOrInit" then
            user.isAcquiring = false
        end

        if result.success then
            if result.committedRevision ~= nil then
                user.lastConfirmedRevision = result.committedRevision
            end
            if op.snapshotGeneration ~= nil then
                if op.snapshotGeneration > user.lastConfirmedSnapshotGeneration then
                    user.lastConfirmedSnapshotGeneration = op.snapshotGeneration
                end
            end
            if op.opKind == "AcquireOrInit" then
                user.sessionId = op.sessionId
            elseif op.opKind == "Release" then
                user.sessionId = nil
                user.lastConfirmedRevision = 0
                user.lastConfirmedSnapshotGeneration = 0
            end
        end

        if markUnresolved then
            user.hasUnresolvedOp = true
            user.unresolvedReason = result.errorMessage or fenceReason or tostring(result.outcome)
        end

        settleWaiterList(op.waiters, result, false)

        if not result.success then
            if markUnresolved or fenceReason ~= nil then
                failAllPendingForUser(
                    user,
                    result.outcome,
                    result.errorMessage or fenceReason or tostring(result.outcome),
                    clockMonotonic()
                )
            elseif op.opKind == "InitialCommit" then
                failAllPendingForUser(
                    user,
                    result.outcome,
                    result.errorMessage or "InitialCommit failed.",
                    clockMonotonic()
                )
            end
        end

        if fenceReason ~= nil then
            emitFence(user.userId, op.sessionId, fenceReason)
        end

        local settledListener = onOperationSettled
        if settledListener ~= nil then
            scheduler.spawn(function()
                pcall(settledListener, user.userId, result)
            end)
        end

        notifyDrainIfIdle(user)
    end

    local function handleContentionRetryOrFail(
        user: UserQueue,
        op: ActiveOp,
        persistedState: SessionLockProtocol.PersistedOpState,
        reason: string
    )
        local now = clockMonotonic()
        local canRetryContention = op.opKind == "AcquireOrInit"
            and persistedState == "LockedByOtherServer"
            and op.allowContentionRetries
            and op.contentionAttempt < PersistenceConfig.JOIN_CONTENTION_MAX_ATTEMPTS
            and isPlayerPresent(user.userId)
            and not isShuttingDown()

        if canRetryContention then
            -- Previous attempt was definitively uncommitted: reset attempt timestamp and
            -- closure so the next attempt captures a fresh nowUnix with the SAME opId.
            op.attemptNowUnix = nil
            op.cachedTransform = nil
            op.transportAttempt = 0
            op.verifyAttempts = 0
            op.phase = "ReadyForUpdate"
            local delay = PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS
                + computeJitter(PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS)
            op.nextEligibleDispatchMonotonic = now + delay
            return
        end

        local stateForResult = asPersistedOpState(persistedState)
        local outcome = mapPersistedStateToOutcome(stateForResult)
        local isFatalSessionFence = op.opKind ~= "AcquireOrInit"
            and (
                stateForResult == "FenceViolation_LockLost"
                or stateForResult == "OwnershipMismatch"
                or stateForResult == "RevisionConflict"
                or stateForResult == "SchemaUnsupportedOrCorrupt"
            )
        local markUnresolved = false
        local fenceReason: string? = nil
        if isFatalSessionFence then
            fenceReason = stateForResult
            if
                stateForResult == "RevisionConflict"
                or stateForResult == "FenceViolation_LockLost"
            then
                markUnresolved = true
            end
        end

        local res = makeResult(
            false,
            outcome,
            op.opKind,
            op.opId,
            op.requestStartMonotonic,
            op.totalAttempts,
            {
                runtimeMetrics = op.runtimeMetrics,
                errorMessage = reason,
                committedSnapshotGeneration = op.snapshotGeneration,
                wasDeferredForBudget = op.wasDeferredForBudget,
                persistedState = stateForResult,
            }
        )
        finishActiveOp(user, op, res, markUnresolved, fenceReason)
    end

    local function dispatchUpdateRpc(user: UserQueue, op: ActiveOp)
        op.phase = "RpcInFlight"
        if op.attemptNowUnix == nil then
            op.contentionAttempt += 1
        end
        if op.cachedTransform == nil then
            local builtTransform: PersistenceTypes.UpdateTransformCallback? = nil
            local buildOk, buildErr = pcall(function(): unknown
                builtTransform = buildTransformForOp(op)
                return nil
            end)
            if not buildOk or builtTransform == nil then
                local res = makeResult(
                    false,
                    "SchemaUnsupportedOrCorrupt",
                    op.opKind,
                    op.opId,
                    op.requestStartMonotonic,
                    op.totalAttempts,
                    {
                        runtimeMetrics = op.runtimeMetrics,
                        errorMessage = if not buildOk
                            then formatErrorMessage(buildErr)
                            else "Transform builder returned nil.",
                        wasDeferredForBudget = op.wasDeferredForBudget,
                    }
                )
                finishActiveOp(user, op, res, false, nil)
                return
            end
            op.cachedTransform = builtTransform
        end
        op.transportAttempt += 1
        op.totalAttempts += 1

        local transform = op.cachedTransform :: PersistenceTypes.UpdateTransformCallback
        local isBackground = op.urgency == "Background"
        local isUrgent = op.urgency == "Urgent"
        local releaseReservation = makeReservationGuard(1, 1, isBackground, isUrgent)

        scheduler.spawn(function()
            local ok = false
            local val: unknown = nil
            local callErr: string? = nil

            local pcallOk, pcallErr = pcall(function(): unknown
                local adapterOk, adapterVal, _adapterMeta, adapterErr =
                    adapter.UpdateAsync(user.key, transform)
                ok = adapterOk
                val = adapterVal
                callErr = adapterErr
                return nil
            end)
            if not pcallOk then
                ok = false
                val = nil
                callErr = formatErrorMessage(pcallErr)
            end

            -- Always release reservations exactly once upon RPC return/throw.
            releaseReservation()

            -- If watchdog already settled all waiters during shutdown, do not mutate
            -- finished waiter state; simply clear inFlightOp and finish cleanup.
            if user.inFlightOp ~= op then
                pumpOnceInternal()
                scheduleWakeTimer()
                return
            end

            if ok and val ~= nil then
                local spec = buildOpSpec(op)
                local ver = SessionLockProtocol.VerifyCommittedRecordForOp(spec, val)
                if ver.isVerified then
                    local res = makeResult(
                        true,
                        "ConfirmedCommit",
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            committedRevision = ver.saveRevision,
                            runtimeMetrics = op.runtimeMetrics,
                            recordState = ver.recordState,
                            persistedRecord = if op.opKind == "AcquireOrInit"
                                then val :: PersistenceTypes.StoredPlayerRecord
                                else nil,
                            committedSnapshotGeneration = op.snapshotGeneration,
                            wasCrashRecovery = if op.opKind == "AcquireOrInit"
                                then op.wasCrashRecovery
                                else nil,
                            wasDeferredForBudget = op.wasDeferredForBudget,
                        }
                    )
                    finishActiveOp(user, op, res, false, nil)
                else
                    local failState = asPersistedOpState(ver.failureState)
                    local outcome = mapPersistedStateToOutcome(failState)
                    local res = makeResult(
                        false,
                        outcome,
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            runtimeMetrics = op.runtimeMetrics,
                            errorMessage = ver.reason,
                            wasDeferredForBudget = op.wasDeferredForBudget,
                            persistedState = failState,
                        }
                    )
                    local isFence = op.opKind ~= "AcquireOrInit"
                    local fenceReason: string? = nil
                    if isFence then
                        fenceReason = failState
                    end
                    finishActiveOp(user, op, res, isFence, fenceReason)
                end
            elseif ok and val == nil then
                -- Transform returned nil: reconcile immediately via uncached GetAsyncUncached.
                op.phase = "ReadyForVerifyRead"
                op.nextEligibleDispatchMonotonic = 0
            else
                -- Case 5: ambiguous transport/throttle/adapter error.
                op.lastErrorMessage = callErr or "UpdateAsync failed."
                if isThrottleError(op.lastErrorMessage) then
                    local now = clockMonotonic()
                    globalThrottleUntilMonotonic = math.max(
                        globalThrottleUntilMonotonic,
                        now + clampDelayToShutdown(globalThrottleCooldown, now)
                    )
                end
                local remaining = computeRemainingShutdown(clockMonotonic())
                local hasTime = remaining == nil
                    or remaining > SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS
                if op.transportAttempt < PersistenceConfig.MAX_WRITE_ATTEMPTS and hasTime then
                    -- Keep exact same (opId, attemptNowUnix, cachedTransform) across transport retries.
                    op.phase = "ReadyForUpdate"
                    op.nextEligibleDispatchMonotonic = clockMonotonic()
                        + computeBackoffDelay(op.transportAttempt, clockMonotonic())
                elseif hasTime then
                    op.phase = "ReadyForVerifyRead"
                    op.nextEligibleDispatchMonotonic = 0
                else
                    local res = makeResult(
                        false,
                        "AmbiguousUnconfirmed",
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            runtimeMetrics = op.runtimeMetrics,
                            errorMessage = op.lastErrorMessage,
                            wasDeferredForBudget = op.wasDeferredForBudget,
                        }
                    )
                    local fenceReason: string? = if op.opKind ~= "AcquireOrInit"
                        then "AmbiguousUnconfirmed"
                        else nil
                    finishActiveOp(user, op, res, true, fenceReason)
                end
            end

            pumpOnceInternal()
            scheduleWakeTimer()
        end)
    end

    -- Wrapper fixing GetAsyncUncached tuple extraction cleanly without shifting args.
    local function dispatchVerificationReadSafe(user: UserQueue, op: ActiveOp)
        op.phase = "VerifyReadInFlight"
        op.verifyAttempts += 1
        local releaseReservation = makeReservationGuard(1, 0, false, op.urgency == "Urgent")

        scheduler.spawn(function()
            local callSucceeded = false
            local persistedValue: unknown = nil
            local callErr: string? = nil

            local pcallOk, pcallErr = pcall(function(): unknown
                local ok, val, _meta, err = adapter.GetAsyncUncached(user.key)
                callSucceeded = ok
                persistedValue = val
                callErr = err
                return nil
            end)
            if not pcallOk then
                callSucceeded = false
                persistedValue = nil
                callErr = formatErrorMessage(pcallErr)
            end

            releaseReservation()

            if user.inFlightOp ~= op then
                pumpOnceInternal()
                scheduleWakeTimer()
                return
            end

            if not callSucceeded then
                op.lastErrorMessage = callErr or "GetAsyncUncached failed."
                if isThrottleError(op.lastErrorMessage) then
                    local now = clockMonotonic()
                    globalThrottleUntilMonotonic = math.max(
                        globalThrottleUntilMonotonic,
                        now + clampDelayToShutdown(globalThrottleCooldown, now)
                    )
                end
                local remaining = computeRemainingShutdown(clockMonotonic())
                local hasTime = remaining == nil
                    or remaining > SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS
                if
                    op.verifyAttempts < PersistenceConfig.VERIFICATION_READ_MAX_ATTEMPTS
                    and hasTime
                then
                    op.phase = "ReadyForVerifyRead"
                    op.nextEligibleDispatchMonotonic = clockMonotonic()
                        + clampDelayToShutdown(
                            PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS,
                            clockMonotonic()
                        )
                else
                    local res = makeResult(
                        false,
                        "AmbiguousUnconfirmed",
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            runtimeMetrics = op.runtimeMetrics,
                            errorMessage = op.lastErrorMessage,
                            wasDeferredForBudget = op.wasDeferredForBudget,
                        }
                    )
                    local fenceReason: string? = if op.opKind ~= "AcquireOrInit"
                        then "AmbiguousUnconfirmed"
                        else nil
                    finishActiveOp(user, op, res, true, fenceReason)
                end
                pumpOnceInternal()
                scheduleWakeTimer()
                return
            end

            local spec = buildOpSpec(op)
            local cls = SessionLockProtocol.ClassifyPersistedStateForOp(spec, persistedValue)
            local clsState = asPersistedOpState(cls.state)
            op.lastPersistedState = clsState

            if clsState == "AlreadyCommitted_Reconciled" then
                local res = makeResult(
                    true,
                    "AlreadyCommitted_Reconciled",
                    op.opKind,
                    op.opId,
                    op.requestStartMonotonic,
                    op.totalAttempts,
                    {
                        committedRevision = cls.saveRevision,
                        runtimeMetrics = op.runtimeMetrics,
                        recordState = cls.recordState,
                        persistedRecord = if op.opKind == "AcquireOrInit"
                            then persistedValue :: PersistenceTypes.StoredPlayerRecord
                            else nil,
                        committedSnapshotGeneration = op.snapshotGeneration,
                        wasCrashRecovery = if op.opKind == "AcquireOrInit"
                            then op.wasCrashRecovery
                            else nil,
                        wasDeferredForBudget = op.wasDeferredForBudget,
                        persistedState = clsState,
                    }
                )
                finishActiveOp(user, op, res, false, nil)
            elseif clsState == "NotCommitted_StateUnchanged" then
                local remaining = computeRemainingShutdown(clockMonotonic())
                local hasTime = remaining == nil
                    or remaining > SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS
                if op.transportAttempt < PersistenceConfig.MAX_WRITE_ATTEMPTS and hasTime then
                    op.phase = "ReadyForUpdate"
                    op.nextEligibleDispatchMonotonic = clockMonotonic()
                        + computeBackoffDelay(op.transportAttempt, clockMonotonic())
                else
                    local res = makeResult(
                        false,
                        "AmbiguousUnconfirmed",
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            runtimeMetrics = op.runtimeMetrics,
                            errorMessage = cls.reason,
                            wasDeferredForBudget = op.wasDeferredForBudget,
                            persistedState = clsState,
                        }
                    )
                    local fenceReason: string? = if op.opKind ~= "AcquireOrInit"
                        then "AmbiguousUnconfirmed"
                        else nil
                    finishActiveOp(user, op, res, true, fenceReason)
                end
            else
                handleContentionRetryOrFail(user, op, clsState, cls.reason)
            end

            pumpOnceInternal()
            scheduleWakeTimer()
        end)
    end

    local function expireShutdownWatchdogInternal(): number
        local deadline = getShutdownDeadline()
        if deadline == nil then
            return 0
        end
        local now = clockMonotonic()
        if now < deadline then
            return 0
        end
        local expiredCount = 0
        for _, user in users do
            local op = user.inFlightOp
            if op ~= nil then
                user.inFlightOp = nil
                user.hasUnresolvedOp = true
                user.unresolvedReason = "Shutdown watchdog expired before RPC settled."
                local res = makeResult(
                    false,
                    "AmbiguousUnconfirmed",
                    op.opKind,
                    op.opId,
                    op.requestStartMonotonic,
                    op.totalAttempts,
                    {
                        runtimeMetrics = op.runtimeMetrics,
                        errorMessage = "Shutdown watchdog expired before operation settled.",
                        wasDeferredForBudget = op.wasDeferredForBudget,
                    }
                )
                -- NOTE: Do NOT call releaseReservation() here; the yielded RPC still
                -- holds its in-flight slot on Roblox until its coroutine returns.
                settleWaiterList(op.waiters, res, false)
                expiredCount += 1
                if op.opKind ~= "AcquireOrInit" then
                    emitFence(user.userId, op.sessionId, "AmbiguousUnconfirmed")
                end
            end
            failAllPendingForUser(
                user,
                "AmbiguousUnconfirmed",
                "Shutdown watchdog expired before operation dispatched.",
                now
            )
            notifyDrainIfIdle(user)
        end
        return expiredCount
    end

    pumpOnceInternal = function(): number
        local now = clockMonotonic()
        local shutdownDeadline = getShutdownDeadline()
        if shutdownDeadline ~= nil and now >= shutdownDeadline then
            expireShutdownWatchdogInternal()
            return 0
        end

        -- Promote next pending op into inFlightOp for idle users.
        for _, user in users do
            if user.inFlightOp == nil and not user.hasUnresolvedOp then
                local nextPending = selectNextPendingForUser(user)
                if nextPending ~= nil then
                    user.inFlightOp = promotePendingOpToActive(user, nextPending)
                end
            end
        end

        -- Collect ready candidates sorted by priority tier then enqueueOrder.
        type Candidate = { user: UserQueue, op: ActiveOp, tier: number }
        local candidates: { Candidate } = {}
        for _, user in users do
            local op = user.inFlightOp
            if op ~= nil then
                if op.phase == "ReadyForVerifyRead" and now >= op.nextEligibleDispatchMonotonic then
                    table.insert(candidates, { user = user, op = op, tier = 0 })
                elseif op.phase == "ReadyForUpdate" and now >= op.nextEligibleDispatchMonotonic then
                    local tier = if op.urgency == "Urgent"
                        then 1
                        elseif op.urgency == "Normal" then 2
                        else 3
                    table.insert(candidates, { user = user, op = op, tier = tier })
                end
            end
        end

        table.sort(candidates, function(a, b)
            if a.tier ~= b.tier then
                return a.tier < b.tier
            end
            return a.op.enqueueOrder < b.op.enqueueOrder
        end)

        local dispatched = 0
        for _, cand in candidates do
            local user = cand.user
            local op = cand.op
            if user.inFlightOp ~= op then
                continue
            end

            if op.phase == "ReadyForVerifyRead" then
                local remaining = computeRemainingShutdown(now)
                if remaining ~= nil and remaining <= SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS then
                    continue
                end
                dispatchVerificationReadSafe(user, op)
                dispatched += 1
                continue
            end

            -- Pre-dispatch fencing gate for non-Acquire, non-Release operations.
            if
                canDispatchForSession ~= nil
                and op.opKind ~= "AcquireOrInit"
                and op.opKind ~= "Release"
            then
                local allowed, denyReason =
                    canDispatchForSession(user.userId, op.sessionId, op.opKind)
                if not allowed then
                    local res = makeResult(
                        false,
                        "FenceViolation_LockLost",
                        op.opKind,
                        op.opId,
                        op.requestStartMonotonic,
                        op.totalAttempts,
                        {
                            runtimeMetrics = op.runtimeMetrics,
                            errorMessage = denyReason
                                or "Pre-dispatch session fencing gate denied.",
                            wasDeferredForBudget = op.wasDeferredForBudget,
                            persistedState = "FenceViolation_LockLost",
                        }
                    )
                    finishActiveOp(user, op, res, true, denyReason or "FenceViolation_LockLost")
                    continue
                end
            end

            local remaining = computeRemainingShutdown(now)
            if remaining ~= nil and remaining <= SHUTDOWN_DISPATCH_SAFETY_FLOOR_SECONDS then
                continue
            end

            -- Global throttle cooldown applies to Background/Normal (and Urgent when time remains).
            if now < globalThrottleUntilMonotonic then
                user.lastDeferralReason = "GlobalThrottleCooldown"
                op.wasDeferredForBudget = true
                continue
            end

            local liveRead =
                adapter.GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead)
            local liveWrite =
                adapter.GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardWrite)
            local effectiveRead = liveRead - reservedInFlightReads
            local effectiveWrite = liveWrite - reservedInFlightWrites

            if op.urgency == "Background" then
                if inFlightBackgroundCount >= maxConcurrentBackground then
                    user.lastDeferralReason = "MaxConcurrentBackground"
                    op.wasDeferredForBudget = true
                    continue
                end
                if
                    effectiveRead < (PersistenceConfig.BACKGROUND_STANDARD_READ_RESERVE + 1)
                    or effectiveWrite
                        < (PersistenceConfig.BACKGROUND_STANDARD_WRITE_RESERVE + 1)
                then
                    user.lastDeferralReason = "BackgroundBudgetReserve"
                    op.wasDeferredForBudget = true
                    continue
                end
            elseif op.urgency == "Normal" then
                if effectiveRead < 1 or effectiveWrite < 1 then
                    user.lastDeferralReason = "StandardBudgetExhausted"
                    op.wasDeferredForBudget = true
                    continue
                end
            else
                if inFlightUrgentCount >= maxConcurrentUrgent then
                    user.lastDeferralReason = "MaxConcurrentUrgent"
                    op.wasDeferredForBudget = true
                    continue
                end
            end

            user.lastDeferralReason = nil
            dispatchUpdateRpc(user, op)
            dispatched += 1
        end

        return dispatched
    end

    scheduleWakeTimer = function()
        if timerScheduled then
            return
        end
        local now = clockMonotonic()
        local earliest: number? = nil
        if globalThrottleUntilMonotonic > now then
            earliest = globalThrottleUntilMonotonic
        end
        local deadline = getShutdownDeadline()
        if deadline ~= nil and deadline > now then
            if earliest == nil or deadline < earliest then
                earliest = deadline
            end
        end
        for _, user in users do
            local op = user.inFlightOp
            if
                op ~= nil
                and (op.phase == "ReadyForUpdate" or op.phase == "ReadyForVerifyRead")
                and op.nextEligibleDispatchMonotonic > now
            then
                if earliest == nil or op.nextEligibleDispatchMonotonic < earliest then
                    earliest = op.nextEligibleDispatchMonotonic
                end
            end
        end
        if earliest == nil then
            return
        end
        local wakeTarget: number = earliest
        timerScheduled = true
        local delay = math.max(0, wakeTarget - now)
        scheduler.spawn(function()
            waitFn(delay)
            timerScheduled = false
            if clockMonotonic() < wakeTarget then
                return
            end
            pumpOnceInternal()
            scheduleWakeTimer()
        end)
    end

    local function promotePendingSaveIntoRelease(
        user: UserQueue,
        incoming: PendingOp,
        nowMonotonic: number
    ): (boolean, QueueOperationResult?)
        local existingSave = user.pendingSaveSlot
        if existingSave == nil then
            return true, nil
        end

        if incoming.discardPendingSaves then
            user.pendingSaveSlot = nil
            cancelPendingSlot(existingSave, "Discarded for cleanup release.", nowMonotonic, nil)
            return true, nil
        end

        if incoming.preparedEnvelope == nil then
            -- Promote valid pending save into save-and-release so zero state is discarded.
            incoming.preparedEnvelope = existingSave.preparedEnvelope
            incoming.preparedCounters = existingSave.preparedCounters
            incoming.snapshotGeneration = existingSave.snapshotGeneration
            incoming.runtimeMetrics = existingSave.runtimeMetrics
            incoming.requestId = existingSave.requestId
            appendMovedWaiters(incoming.waiters, existingSave.waiters)
            user.pendingSaveSlot = nil
            return true, nil
        end

        local inGen = incoming.snapshotGeneration :: number
        local saveGen = existingSave.snapshotGeneration :: number
        if inGen > saveGen then
            appendMovedWaiters(incoming.waiters, existingSave.waiters)
            user.pendingSaveSlot = nil
            return true, nil
        elseif inGen == saveGen then
            local equal =
                areValuesExactlyEqual(existingSave.preparedEnvelope, incoming.preparedEnvelope)
            if equal then
                appendMovedWaiters(incoming.waiters, existingSave.waiters)
                user.pendingSaveSlot = nil
                return true, nil
            end
            return false,
                makeResult(false, "NotCommitted_StateUnchanged", "Release", "", nowMonotonic, 0, {
                    errorMessage = "Conflicting payload for same snapshotGeneration during Release.",
                    rejectedAsStaleSnapshot = true,
                })
        else
            -- Final snapshot is older than queued pendingSaveSlot: keep newer pendingSaveSlot!
            incoming.preparedEnvelope = existingSave.preparedEnvelope
            incoming.preparedCounters = existingSave.preparedCounters
            incoming.snapshotGeneration = existingSave.snapshotGeneration
            incoming.runtimeMetrics = existingSave.runtimeMetrics
            incoming.requestId = existingSave.requestId
            appendMovedWaiters(incoming.waiters, existingSave.waiters)
            user.pendingSaveSlot = nil
            return true, nil
        end
    end

    local function acquireOrInit(request: AcquireRequest): QueueOperationResult
        assertYieldable()
        assert(
            typeof(request) == "table" and not hasMetatable(request),
            "request must be plain table."
        )
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(request.userId)
        if not isValidUser then
            error(userErr or "request.userId is invalid.", 2)
        end
        local sessionId = validateNonEmptyString(request.sessionId, "request.sessionId")
        local now = clockMonotonic()

        if isShuttingDown() then
            return makeResult(false, "NotCommitted_StateUnchanged", "AcquireOrInit", "", now, 0, {
                errorMessage = "Queue is shutting down; AcquireOrInit rejected.",
            })
        end

        -- Wait for any prior departing session on this same server to drain first.
        local existing = users[request.userId]
        if existing ~= nil then
            if existing.hasUnresolvedOp then
                return makeResult(false, "AmbiguousUnconfirmed", "AcquireOrInit", "", now, 0, {
                    errorMessage = existing.unresolvedReason
                        or "Unresolved operation blocks new AcquireOrInit.",
                })
            end
            if existing.isAcquiring or existing.isAwaitingAcquire then
                return makeResult(
                    false,
                    "NotCommitted_StateUnchanged",
                    "AcquireOrInit",
                    "",
                    now,
                    0,
                    {
                        errorMessage = "AcquireOrInit already in progress for userId.",
                    }
                )
            end
            if not isUserIdle(existing) then
                existing.isAwaitingAcquire = true
                local dw = makeDrainWaiter()
                table.insert(existing.drainWaiters, dw)
                local drained = awaitDrainWaiter(dw)
                existing.isAwaitingAcquire = false
                if not drained then
                    return makeResult(
                        false,
                        "AmbiguousUnconfirmed",
                        "AcquireOrInit",
                        "",
                        clockMonotonic(),
                        0,
                        {
                            errorMessage = "Prior operation ended unresolved during drain.",
                        }
                    )
                end
            end
        end

        if isShuttingDown() then
            return makeResult(
                false,
                "NotCommitted_StateUnchanged",
                "AcquireOrInit",
                "",
                clockMonotonic(),
                0,
                { errorMessage = "Queue began shutting down while waiting to acquire." }
            )
        end

        local user = getOrCreateUser(request.userId)
        if user.hasUnresolvedOp then
            return makeResult(
                false,
                "AmbiguousUnconfirmed",
                "AcquireOrInit",
                "",
                clockMonotonic(),
                0,
                { errorMessage = user.unresolvedReason or "Unresolved operation blocks acquire." }
            )
        end

        user.isAcquiring = true
        local waiter = makeWaiter(nil)
        user.pendingAcquire = {
            opKind = "AcquireOrInit",
            userId = request.userId,
            sessionId = sessionId,
            expectedBaseRevision = nil,
            snapshotGeneration = nil,
            requestId = nil,
            preparedEnvelope = nil,
            preparedCounters = nil,
            runtimeMetrics = nil,
            discardPendingSaves = false,
            allowContentionRetries = request.allowContentionRetries ~= false,
            urgency = "Normal",
            reason = "JoinAcquire",
            enqueueOrder = allocateOrder(),
            waiters = { waiter },
        }

        pumpOnceInternal()
        scheduleWakeTimer()
        return awaitWaiter(waiter)
    end

    local function enqueueInitialCommit(request: CommitInitialRequest): QueueOperationResult
        assertYieldable()
        assert(
            typeof(request) == "table" and not hasMetatable(request),
            "request must be plain table."
        )
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(request.userId)
        if not isValidUser then
            error(userErr or "request.userId is invalid.", 2)
        end
        local sessionId = validateNonEmptyString(request.sessionId, "request.sessionId")
        if
            not ValidationUtility.IsIntegerInRange(
                request.expectedBaseRevision,
                1,
                SessionLockProtocol.MAX_SAFE_REVISION
            )
        then
            error("request.expectedBaseRevision must be a safe positive integer.", 2)
        end
        local snapGen =
            validateSnapshotGeneration(request.snapshotGeneration, "request.snapshotGeneration")
        assert(isValidUrgency(request.urgency), "request.urgency is invalid.")

        local envCopy = DeepCopyUtility.DeepCopy(request.preparedEnvelope)
        local countersCopy = shallowCopyCounters(request.preparedCounters)
        local now = clockMonotonic()
        local user = getOrCreateUser(request.userId)

        if user.hasUnresolvedOp then
            return makeResult(false, "AmbiguousUnconfirmed", "InitialCommit", "", now, 0, {
                errorMessage = user.unresolvedReason
                    or "Unresolved operation blocks InitialCommit.",
            })
        end
        if
            user.pendingInitialCommit ~= nil
            or (user.inFlightOp ~= nil and user.inFlightOp.opKind == "InitialCommit")
        then
            return makeResult(false, "NotCommitted_StateUnchanged", "InitialCommit", "", now, 0, {
                errorMessage = "InitialCommit already queued or in flight.",
            })
        end
        if
            user.pendingRelease ~= nil
            or (user.inFlightOp ~= nil and user.inFlightOp.opKind == "Release")
        then
            return makeResult(false, "FenceViolation_LockLost", "InitialCommit", "", now, 0, {
                errorMessage = "Session is already releasing.",
            })
        end

        local waiter = makeWaiter(snapGen)
        local initialOp: PendingOp = {
            opKind = "InitialCommit",
            userId = request.userId,
            sessionId = sessionId,
            expectedBaseRevision = request.expectedBaseRevision,
            snapshotGeneration = snapGen,
            requestId = request.requestId,
            preparedEnvelope = envCopy,
            preparedCounters = countersCopy,
            runtimeMetrics = copyRuntimeMetrics(request.runtimeMetrics),
            discardPendingSaves = false,
            allowContentionRetries = false,
            urgency = request.urgency,
            reason = request.reason,
            enqueueOrder = allocateOrder(),
            waiters = { waiter },
        }
        user.pendingInitialCommit = initialOp

        local pendingRenew = user.pendingRenew
        if pendingRenew ~= nil then
            appendMovedWaiters(initialOp.waiters, pendingRenew.waiters)
            user.pendingRenew = nil
        end

        pumpOnceInternal()
        scheduleWakeTimer()
        return awaitWaiter(waiter)
    end

    local function enqueueSave(request: SaveRequest): QueueOperationResult
        assertYieldable()
        assert(
            typeof(request) == "table" and not hasMetatable(request),
            "request must be plain table."
        )
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(request.userId)
        if not isValidUser then
            error(userErr or "request.userId is invalid.", 2)
        end
        local sessionId = validateNonEmptyString(request.sessionId, "request.sessionId")
        if
            not ValidationUtility.IsIntegerInRange(
                request.expectedBaseRevision,
                1,
                SessionLockProtocol.MAX_SAFE_REVISION
            )
        then
            error("request.expectedBaseRevision must be a safe positive integer.", 2)
        end
        local snapGen =
            validateSnapshotGeneration(request.snapshotGeneration, "request.snapshotGeneration")
        assert(isValidUrgency(request.urgency), "request.urgency is invalid.")

        local envCopy = DeepCopyUtility.DeepCopy(request.preparedEnvelope)
        local countersCopy = shallowCopyCounters(request.preparedCounters)
        local now = clockMonotonic()
        local user = getOrCreateUser(request.userId)

        if user.hasUnresolvedOp then
            return makeResult(false, "AmbiguousUnconfirmed", "Save", "", now, 0, {
                errorMessage = user.unresolvedReason or "Unresolved operation blocks Save.",
            })
        end

        if user.inFlightOp ~= nil and user.inFlightOp.opKind == "Release" then
            return makeResult(false, "FenceViolation_LockLost", "Save", "", now, 0, {
                errorMessage = "Release already in flight; Save rejected.",
            })
        end

        if user.pendingRelease ~= nil then
            local rel = user.pendingRelease
            if rel.preparedEnvelope ~= nil and rel.snapshotGeneration ~= nil then
                local relGen = rel.snapshotGeneration
                if snapGen == relGen then
                    if areValuesExactlyEqual(rel.preparedEnvelope, envCopy) then
                        local waiter = makeWaiter(snapGen)
                        waiter.wasCoalesced = true
                        table.insert(rel.waiters, waiter)
                        return awaitWaiter(waiter)
                    end
                    return makeResult(false, "NotCommitted_StateUnchanged", "Save", "", now, 0, {
                        errorMessage = "Conflicting payload for pending Release snapshotGeneration.",
                        rejectedAsStaleSnapshot = true,
                    })
                elseif snapGen < relGen and snapGen > user.lastConfirmedSnapshotGeneration then
                    local waiter = makeWaiter(snapGen)
                    waiter.wasCoalesced = true
                    table.insert(rel.waiters, waiter)
                    return awaitWaiter(waiter)
                end
            end
            return makeResult(false, "FenceViolation_LockLost", "Save", "", now, 0, {
                errorMessage = "Session departure already pending; Save rejected.",
            })
        end

        -- Check in-flight payload op for duplicate / subsumed snapshotGeneration.
        local inFlight = user.inFlightOp
        if
            inFlight ~= nil
            and (inFlight.opKind == "Save" or inFlight.opKind == "InitialCommit")
            and inFlight.snapshotGeneration ~= nil
            and inFlight.sessionId == sessionId
        then
            local flightGen = inFlight.snapshotGeneration
            if snapGen == flightGen then
                if areValuesExactlyEqual(inFlight.preparedEnvelope, envCopy) then
                    local waiter = makeWaiter(snapGen)
                    waiter.wasCoalesced = true
                    table.insert(inFlight.waiters, waiter)
                    return awaitWaiter(waiter)
                end
                return makeResult(false, "NotCommitted_StateUnchanged", "Save", "", now, 0, {
                    errorMessage = "Conflicting payload for in-flight stateVersion.",
                    rejectedAsStaleSnapshot = true,
                })
            elseif snapGen < flightGen and snapGen > user.lastConfirmedSnapshotGeneration then
                local waiter = makeWaiter(snapGen)
                waiter.wasCoalesced = true
                table.insert(inFlight.waiters, waiter)
                return awaitWaiter(waiter)
            end
        end

        -- Reject already-confirmed stale snapshotGeneration (never re-send or assume success).
        if snapGen <= user.lastConfirmedSnapshotGeneration then
            return makeResult(false, "NotCommitted_StateUnchanged", "Save", "", now, 0, {
                errorMessage = "Stale stateVersion <= lastConfirmedVersion; rejected without write.",
                rejectedAsStaleSnapshot = true,
            })
        end

        local waiter = makeWaiter(snapGen)
        local pending = user.pendingSaveSlot
        if pending == nil then
            user.pendingSaveSlot = {
                opKind = "Save",
                userId = request.userId,
                sessionId = sessionId,
                expectedBaseRevision = request.expectedBaseRevision,
                snapshotGeneration = snapGen,
                requestId = request.requestId,
                preparedEnvelope = envCopy,
                preparedCounters = countersCopy,
                runtimeMetrics = copyRuntimeMetrics(request.runtimeMetrics),
                discardPendingSaves = false,
                allowContentionRetries = false,
                urgency = request.urgency,
                reason = request.reason,
                enqueueOrder = allocateOrder(),
                waiters = { waiter },
            }
        else
            local pendingGen = pending.snapshotGeneration :: number
            if snapGen == pendingGen then
                if not areValuesExactlyEqual(pending.preparedEnvelope, envCopy) then
                    return makeResult(false, "NotCommitted_StateUnchanged", "Save", "", now, 0, {
                        errorMessage = "Conflicting payload for pending stateVersion.",
                        rejectedAsStaleSnapshot = true,
                    })
                end
                pending.urgency = maxUrgency(pending.urgency, request.urgency)
                waiter.wasCoalesced = true
                table.insert(pending.waiters, waiter)
            elseif snapGen > pendingGen then
                -- Proven causal subsumption: newer snapshot replaces pending payload and inherits waiters.
                local mergedWaiters: { Waiter } = {}
                for _, oldW in pending.waiters do
                    oldW.wasCoalesced = true
                    table.insert(mergedWaiters, oldW)
                end
                table.insert(mergedWaiters, waiter)
                pending.sessionId = sessionId
                pending.expectedBaseRevision = request.expectedBaseRevision
                pending.snapshotGeneration = snapGen
                pending.requestId = request.requestId
                pending.preparedEnvelope = envCopy
                pending.preparedCounters = countersCopy
                pending.runtimeMetrics = copyRuntimeMetrics(request.runtimeMetrics)
                pending.urgency = maxUrgency(pending.urgency, request.urgency)
                pending.reason = request.reason
                pending.waiters = mergedWaiters
            else
                -- snapGen < pendingGen and snapGen > lastConfirmedSnapshotGeneration: keep newer pending.
                waiter.wasCoalesced = true
                table.insert(pending.waiters, waiter)
            end
        end

        local pendingSlot = user.pendingSaveSlot
        local pendingRenew = user.pendingRenew
        if pendingRenew ~= nil and pendingSlot ~= nil then
            appendMovedWaiters(pendingSlot.waiters, pendingRenew.waiters)
            user.pendingRenew = nil
        end

        pumpOnceInternal()
        scheduleWakeTimer()
        return awaitWaiter(waiter)
    end

    local function enqueueRenew(request: RenewRequest): QueueOperationResult
        assertYieldable()
        assert(
            typeof(request) == "table" and not hasMetatable(request),
            "request must be plain table."
        )
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(request.userId)
        if not isValidUser then
            error(userErr or "request.userId is invalid.", 2)
        end
        local sessionId = validateNonEmptyString(request.sessionId, "request.sessionId")
        if
            not ValidationUtility.IsIntegerInRange(
                request.expectedBaseRevision,
                1,
                SessionLockProtocol.MAX_SAFE_REVISION
            )
        then
            error("request.expectedBaseRevision must be a safe positive integer.", 2)
        end
        assert(isValidUrgency(request.urgency), "request.urgency is invalid.")

        local now = clockMonotonic()
        local user = getOrCreateUser(request.userId)
        if user.hasUnresolvedOp then
            return makeResult(false, "AmbiguousUnconfirmed", "Renew", "", now, 0, {
                errorMessage = user.unresolvedReason or "Unresolved operation blocks Renew.",
            })
        end

        if
            (user.inFlightOp ~= nil and user.inFlightOp.opKind == "Release")
            or user.pendingRelease ~= nil
        then
            return makeResult(false, "NotCommitted_StateUnchanged", "Renew", "", now, 0, {
                errorMessage = "Cancelled for departure.",
            })
        end

        -- Coalesce Renew into any active or pending op that already refreshes the lock.
        local subsumingOpWaiters: { Waiter }? = nil
        local inFlight = user.inFlightOp
        local pInit = user.pendingInitialCommit
        local pSave = user.pendingSaveSlot
        local pRenew = user.pendingRenew
        if
            inFlight ~= nil
            and (
                inFlight.opKind == "Save"
                or inFlight.opKind == "InitialCommit"
                or inFlight.opKind == "Renew"
            )
            and inFlight.sessionId == sessionId
        then
            subsumingOpWaiters = inFlight.waiters
        elseif pInit ~= nil then
            subsumingOpWaiters = pInit.waiters
        elseif pSave ~= nil then
            subsumingOpWaiters = pSave.waiters
        elseif pRenew ~= nil then
            pRenew.urgency = maxUrgency(pRenew.urgency, request.urgency)
            subsumingOpWaiters = pRenew.waiters
        end

        local waiter = makeWaiter(nil)
        if subsumingOpWaiters ~= nil then
            waiter.wasCoalesced = true
            table.insert(subsumingOpWaiters, waiter)
            return awaitWaiter(waiter)
        end

        user.pendingRenew = {
            opKind = "Renew",
            userId = request.userId,
            sessionId = sessionId,
            expectedBaseRevision = request.expectedBaseRevision,
            snapshotGeneration = nil,
            requestId = nil,
            preparedEnvelope = nil,
            preparedCounters = nil,
            runtimeMetrics = nil,
            discardPendingSaves = false,
            allowContentionRetries = false,
            urgency = request.urgency,
            reason = request.reason,
            enqueueOrder = allocateOrder(),
            waiters = { waiter },
        }

        pumpOnceInternal()
        scheduleWakeTimer()
        return awaitWaiter(waiter)
    end

    local function enqueueRelease(request: ReleaseRequest): QueueOperationResult
        assertYieldable()
        assert(
            typeof(request) == "table" and not hasMetatable(request),
            "request must be plain table."
        )
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(request.userId)
        if not isValidUser then
            error(userErr or "request.userId is invalid.", 2)
        end
        local sessionId = validateNonEmptyString(request.sessionId, "request.sessionId")
        if
            not ValidationUtility.IsIntegerInRange(
                request.expectedBaseRevision,
                1,
                SessionLockProtocol.MAX_SAFE_REVISION
            )
        then
            error("request.expectedBaseRevision must be a safe positive integer.", 2)
        end
        assert(isValidUrgency(request.urgency), "request.urgency is invalid.")

        local hasEnv = request.preparedEnvelope ~= nil
        local hasCounters = request.preparedCounters ~= nil
        if hasEnv ~= hasCounters then
            error(
                "ReleaseRequest must supply both preparedEnvelope and preparedCounters, or neither.",
                2
            )
        end

        local envCopy: ServerCharacterTypes.ServerSaveEnvelope? = nil
        local countersCopy: PersistenceTypes.IntegrityCounters? = nil
        local snapGen: number? = nil
        if hasEnv then
            snapGen =
                validateSnapshotGeneration(request.snapshotGeneration, "request.snapshotGeneration")
            envCopy = DeepCopyUtility.DeepCopy(request.preparedEnvelope)
            countersCopy =
                shallowCopyCounters(request.preparedCounters :: PersistenceTypes.IntegrityCounters)
        end

        local now = clockMonotonic()
        local user = getOrCreateUser(request.userId)

        -- Never issue a new Release opId over an unresolved AmbiguousUnconfirmed operation.
        if user.hasUnresolvedOp then
            return makeResult(false, "AmbiguousUnconfirmed", "Release", "", now, 0, {
                errorMessage = user.unresolvedReason
                    or "Halted: unresolved operation blocks new Release opId.",
            })
        end

        -- Cancel any standalone queued Renew.
        if user.pendingRenew ~= nil then
            local pRenew = user.pendingRenew
            user.pendingRenew = nil
            cancelPendingSlot(pRenew, "Cancelled for departure.", now, nil)
        end

        -- Handle Release already in flight.
        if user.inFlightOp ~= nil and user.inFlightOp.opKind == "Release" then
            local inFlight = user.inFlightOp
            if snapGen ~= nil then
                local flightGen = inFlight.snapshotGeneration or 0
                if snapGen > flightGen then
                    return makeResult(false, "FenceViolation_LockLost", "Release", "", now, 0, {
                        errorMessage = "Release already in flight; cannot commit newer snapshot.",
                    })
                elseif snapGen == flightGen and inFlight.preparedEnvelope ~= nil then
                    if not areValuesExactlyEqual(inFlight.preparedEnvelope, envCopy) then
                        return makeResult(
                            false,
                            "NotCommitted_StateUnchanged",
                            "Release",
                            "",
                            now,
                            0,
                            {
                                errorMessage = "Conflicting payload for in-flight Release snapshotGeneration.",
                                rejectedAsStaleSnapshot = true,
                            }
                        )
                    end
                end
            end
            local waiter = makeWaiter(snapGen)
            waiter.wasCoalesced = true
            table.insert(inFlight.waiters, waiter)
            return awaitWaiter(waiter)
        end

        local waiter = makeWaiter(snapGen)
        local incoming: PendingOp = {
            opKind = "Release",
            userId = request.userId,
            sessionId = sessionId,
            expectedBaseRevision = request.expectedBaseRevision,
            snapshotGeneration = snapGen,
            requestId = request.requestId,
            preparedEnvelope = envCopy,
            preparedCounters = countersCopy,
            runtimeMetrics = copyRuntimeMetrics(request.runtimeMetrics),
            discardPendingSaves = request.discardPendingSaves == true,
            allowContentionRetries = false,
            urgency = request.urgency,
            reason = request.reason,
            enqueueOrder = allocateOrder(),
            waiters = { waiter },
        }

        -- Merge with any existing pendingRelease before considering pendingSaveSlot.
        if user.pendingRelease ~= nil then
            local existingRel = user.pendingRelease
            existingRel.urgency = maxUrgency(existingRel.urgency, incoming.urgency)
            if incoming.discardPendingSaves then
                local dupWaiter = makeWaiter(snapGen)
                dupWaiter.wasCoalesced = true
                table.insert(existingRel.waiters, dupWaiter)
                return awaitWaiter(dupWaiter)
            end
            if incoming.preparedEnvelope == nil then
                waiter.wasCoalesced = true
                table.insert(existingRel.waiters, waiter)
                return awaitWaiter(waiter)
            end
            if existingRel.preparedEnvelope == nil then
                if existingRel.discardPendingSaves then
                    return makeResult(false, "NotCommitted_StateUnchanged", "Release", "", now, 0, {
                        errorMessage = "Cleanup lock-only Release already pending.",
                    })
                end
                existingRel.preparedEnvelope = incoming.preparedEnvelope
                existingRel.preparedCounters = incoming.preparedCounters
                existingRel.snapshotGeneration = incoming.snapshotGeneration
                existingRel.runtimeMetrics = incoming.runtimeMetrics
                existingRel.requestId = incoming.requestId
                waiter.wasCoalesced = true
                table.insert(existingRel.waiters, waiter)
                return awaitWaiter(waiter)
            end
            local inGen = incoming.snapshotGeneration :: number
            local exGen = existingRel.snapshotGeneration :: number
            if inGen > exGen then
                for _, oldW in existingRel.waiters do
                    oldW.wasCoalesced = true
                end
                existingRel.preparedEnvelope = incoming.preparedEnvelope
                existingRel.preparedCounters = incoming.preparedCounters
                existingRel.snapshotGeneration = inGen
                existingRel.runtimeMetrics = incoming.runtimeMetrics
                existingRel.requestId = incoming.requestId
                table.insert(existingRel.waiters, waiter)
                return awaitWaiter(waiter)
            elseif inGen == exGen then
                if
                    not areValuesExactlyEqual(
                        existingRel.preparedEnvelope,
                        incoming.preparedEnvelope
                    )
                then
                    return makeResult(false, "NotCommitted_StateUnchanged", "Release", "", now, 0, {
                        errorMessage = "Conflicting payload for pending Release snapshotGeneration.",
                        rejectedAsStaleSnapshot = true,
                    })
                end
                waiter.wasCoalesced = true
                table.insert(existingRel.waiters, waiter)
                return awaitWaiter(waiter)
            else
                waiter.wasCoalesced = true
                table.insert(existingRel.waiters, waiter)
                return awaitWaiter(waiter)
            end
        end

        if incoming.discardPendingSaves and user.pendingInitialCommit ~= nil then
            local pInit = user.pendingInitialCommit
            user.pendingInitialCommit = nil
            cancelPendingSlot(pInit, "Discarded for cleanup release.", now, nil)
        end

        local okPromote, promoteErr = promotePendingSaveIntoRelease(user, incoming, now)
        if not okPromote and promoteErr ~= nil then
            return promoteErr
        end

        user.pendingRelease = incoming
        pumpOnceInternal()
        scheduleWakeTimer()
        return awaitWaiter(waiter)
    end

    local function cancelPendingForUser(userId: number, reason: string)
        local user = users[userId]
        if user == nil then
            return
        end
        local now = clockMonotonic()
        local pSave = user.pendingSaveSlot
        local pRenew = user.pendingRenew
        local pInit = user.pendingInitialCommit
        user.pendingSaveSlot = nil
        user.pendingRenew = nil
        user.pendingInitialCommit = nil
        cancelPendingSlot(pInit, reason, now, nil)
        cancelPendingSlot(pSave, reason, now, nil)
        cancelPendingSlot(pRenew, reason, now, nil)
        notifyDrainIfIdle(user)
    end

    local function awaitUserDrain(userId: number, timeoutSeconds: number?): boolean
        assertYieldable()
        local user = users[userId]
        if user == nil or isUserIdle(user) then
            return user == nil or not user.hasUnresolvedOp
        end
        local dw = makeDrainWaiter()
        table.insert(user.drainWaiters, dw)
        if timeoutSeconds ~= nil and timeoutSeconds >= 0 then
            scheduler.spawn(function()
                waitFn(timeoutSeconds)
                settleDrainWaiter(dw, false)
            end)
        end
        return awaitDrainWaiter(dw)
    end

    local function beginShutdown(timeoutSeconds: number?): number
        internalShuttingDown = true
        local now = clockMonotonic()
        local bounded = PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS
        if timeoutSeconds ~= nil then
            assert(
                ValidationUtility.IsFiniteNumber(timeoutSeconds) and timeoutSeconds >= 0,
                "timeoutSeconds must be a finite non-negative number."
            )
            bounded = math.min(timeoutSeconds, PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS)
        end
        local candidateDeadline = now + bounded
        local existingDeadline = internalShutdownDeadline
        local finalDeadline: number
        if existingDeadline == nil or candidateDeadline < existingDeadline then
            finalDeadline = candidateDeadline
            internalShutdownDeadline = finalDeadline
        else
            finalDeadline = existingDeadline
        end

        for _, user in users do
            -- Cancel standalone Renew operations only.
            local pRenew = user.pendingRenew
            if pRenew ~= nil then
                user.pendingRenew = nil
                cancelPendingSlot(pRenew, "Cancelled for shutdown.", now, nil)
            end
            -- Reject undispatched AcquireOrInit ops.
            local pAcq = user.pendingAcquire
            if pAcq ~= nil then
                user.pendingAcquire = nil
                user.isAcquiring = false
                cancelPendingSlot(pAcq, "Cancelled for shutdown.", now, nil)
            end
            -- Promote any valid pending Save into a save-and-release departure op
            -- (never discard pending state; halt without new opId if unresolved).
            local existingSave = user.pendingSaveSlot
            local existingRel = user.pendingRelease
            if not user.hasUnresolvedOp and existingSave ~= nil and existingRel == nil then
                local inFlight = user.inFlightOp
                local inFlightIsRelease = inFlight ~= nil and inFlight.opKind == "Release"
                if not inFlightIsRelease then
                    local promoted: PendingOp = {
                        opKind = "Release",
                        userId = existingSave.userId,
                        sessionId = existingSave.sessionId,
                        expectedBaseRevision = existingSave.expectedBaseRevision,
                        snapshotGeneration = existingSave.snapshotGeneration,
                        requestId = existingSave.requestId,
                        preparedEnvelope = existingSave.preparedEnvelope,
                        preparedCounters = existingSave.preparedCounters,
                        runtimeMetrics = existingSave.runtimeMetrics,
                        discardPendingSaves = false,
                        allowContentionRetries = false,
                        urgency = "Urgent",
                        reason = "ServerShutdown",
                        enqueueOrder = existingSave.enqueueOrder,
                        waiters = existingSave.waiters,
                    }
                    user.pendingSaveSlot = nil
                    user.pendingRelease = promoted
                end
            elseif existingRel ~= nil then
                existingRel.urgency = "Urgent"
                existingRel.reason = "ServerShutdown"
            end
        end

        pumpOnceInternal()
        scheduleWakeTimer()
        return finalDeadline
    end

    local function getUserDiagnostics(userId: number): PlayerQueueDiagnostics?
        local user = users[userId]
        if user == nil then
            return nil
        end
        local inFlight = user.inFlightOp
        local pendingSave = user.pendingSaveSlot
        return {
            userId = user.userId,
            hasInFlightOp = inFlight ~= nil,
            inFlightOpKind = if inFlight ~= nil then inFlight.opKind else nil,
            inFlightOpId = if inFlight ~= nil then inFlight.opId else nil,
            inFlightSnapshotGeneration = if inFlight ~= nil
                then inFlight.snapshotGeneration
                else nil,
            hasPendingInitialCommit = user.pendingInitialCommit ~= nil,
            hasPendingSave = pendingSave ~= nil,
            pendingSaveGeneration = if pendingSave ~= nil
                then pendingSave.snapshotGeneration
                else nil,
            hasPendingRenew = user.pendingRenew ~= nil,
            hasPendingRelease = user.pendingRelease ~= nil,
            hasUnresolvedOp = user.hasUnresolvedOp,
            lastConfirmedSnapshotGeneration = user.lastConfirmedSnapshotGeneration,
            lastDeferralReason = user.lastDeferralReason,
        }
    end

    local function getCoordinatorDiagnostics(): CoordinatorDiagnostics
        local activeCount = 0
        local unresolvedCount = 0
        for _, user in users do
            activeCount += 1
            if user.hasUnresolvedOp then
                unresolvedCount += 1
            end
        end
        return {
            reservedInFlightReads = reservedInFlightReads,
            reservedInFlightWrites = reservedInFlightWrites,
            inFlightBackgroundCount = inFlightBackgroundCount,
            inFlightUrgentCount = inFlightUrgentCount,
            globalThrottleUntilMonotonic = globalThrottleUntilMonotonic,
            activeUserCount = activeCount,
            unresolvedUserCount = unresolvedCount,
            isShuttingDown = isShuttingDown(),
            shutdownDeadlineMonotonic = getShutdownDeadline(),
        }
    end

    local function getActiveUserIds(): { number }
        local ids: { number } = {}
        for userId, _ in users do
            table.insert(ids, userId)
        end
        table.sort(ids)
        return ids
    end

    local function hasUnresolvedOperations(): boolean
        for _, user in users do
            if user.hasUnresolvedOp then
                return true
            end
        end
        return false
    end

    local instance: PlayerSaveQueueInstance = {
        AcquireOrInit = acquireOrInit,
        EnqueueInitialCommit = enqueueInitialCommit,
        EnqueueSave = enqueueSave,
        EnqueueRenew = enqueueRenew,
        EnqueueRelease = enqueueRelease,
        CancelPendingForUser = cancelPendingForUser,
        AwaitUserDrain = awaitUserDrain,
        BeginShutdown = beginShutdown,
        ExpireShutdownWatchdog = expireShutdownWatchdogInternal,
        GetUserDiagnostics = getUserDiagnostics,
        GetCoordinatorDiagnostics = getCoordinatorDiagnostics,
        GetActiveUserIds = getActiveUserIds,
        HasUnresolvedOperations = hasUnresolvedOperations,
        PumpOnce = pumpOnceInternal,
    }

    return table.freeze(instance)
end

return table.freeze(PlayerSaveQueue)
