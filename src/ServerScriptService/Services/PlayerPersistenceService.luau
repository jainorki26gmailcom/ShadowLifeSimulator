--!strict

--[[
    PlayerPersistenceService
    ------------------------
    SERVER-ONLY high-level persistence orchestrator bridging gameplay services
    and Roblox Player/BindToClose lifecycle events with PlayerSaveQueue,
    SessionLockProtocol, SaveMigrationRunner, ServerSaveValidator, and
    SaveSerializer.

    Guarantees:
    - Single session state machine per user: Loading -> UninitializedActive /
      ActiveLoaded -> Releasing -> Released, with FencedReadOnly and FailedClosed
      terminal states.
    - Monotonic `localLeaseSafeUntilMonotonic` anchored strictly to each
      confirmed write's `requestStartMonotonic + LOCAL_SAFETY_WINDOW_SECONDS`.
    - Pre-dispatch fencing gate (`CanDispatchForSession`) wired into
      PlayerSaveQueue so expired, fenced, or departing sessions never dispatch
      non-Release mutations.
    - Monotonic per-session `snapshotGeneration` counter for causal Save
      coalescing and stale-write rejection.
    - Full preflight pipeline on InitialCommit/Save/Release payloads:
      ServerSaveValidator.ValidateEnvelope -> SaveSerializer.PreparePayloadForSave
      -> ServerSaveValidator.ComputeIntegrityCounters.
    - Fail-closed load semantics: never auto-overwrites corrupt, future, or
      unsupported saves; skips migration strictly when
      recordState == "Uninitialized" and envelope == nil.
    - Disconnect-during-load cancellation releases acquired leases cleanly
      (`CancelledLoadRelease`) with `discardPendingSaves = true`.
    - Periodic `Step(nowMonotonic)` driver for autosave & heartbeat renewal
      plus bounded `ShutdownAll(timeoutSeconds?)` watchdog orchestration.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local DeepCopyUtility = require(Utilities:WaitForChild("DeepCopyUtility"))
local ValidationUtility = require(Utilities:WaitForChild("ValidationUtility"))

local Services = script.Parent
local ServerScriptService = Services.Parent
local Database = ServerScriptService:WaitForChild("Database")
local ServerTypes = ServerScriptService:WaitForChild("Types")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local PlayerSaveQueue = require(Database:WaitForChild("PlayerSaveQueue"))
local SaveMigrationRunner = require(Database:WaitForChild("SaveMigrationRunner"))
local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local ServerSaveValidator = require(Database:WaitForChild("ServerSaveValidator"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

export type ServiceDependencies = {
    adapter: PersistenceTypes.DataStoreAdapter,
    scheduler: PlayerSaveQueue.SchedulerAdapter?,
    clockUnix: (() -> number)?,
    clockMonotonic: (() -> number)?,
    generateId: (() -> string)?,
    jsonEncoder: ((value: unknown) -> string)?,
    waitFn: ((seconds: number) -> ())?,
    randomFn: (() -> number)?,
    getPlaceVersion: (() -> number)?,
    getServerJobId: (() -> string)?,
    isPlayerPresent: ((userId: number) -> boolean)?,
    migrateEnvelope: ((rawEnvelope: unknown) -> SaveMigrationRunner.MigrationResult)?,
    getAutosaveEnvelope: ((userId: number) -> ServerCharacterTypes.ServerSaveEnvelope?)?,
    onSessionFenced: ((event: PersistenceTypes.FenceEvent) -> ())?,
    onPayloadThreshold: ((
        userId: number,
        metrics: PersistenceTypes.RuntimePayloadMetrics
    ) -> ())?,
    onLog: ((level: "Info" | "Warn" | "Error", message: string) -> ())?,
    maxConcurrentBackgroundDispatches: number?,
    maxConcurrentUrgentDispatches: number?,
    globalThrottleCooldownSeconds: number?,
}

export type PlayerPersistenceServiceInstance = {
    LoadPlayer: (
        userId: number,
        sessionId: PersistenceTypes.SessionId?
    ) -> PersistenceTypes.LoadResult,
    CommitInitialCharacter: (
        userId: number,
        envelope: ServerCharacterTypes.ServerSaveEnvelope,
        reason: PersistenceTypes.SaveReason?
    ) -> PersistenceTypes.SaveResult,
    SavePlayer: (
        userId: number,
        envelope: ServerCharacterTypes.ServerSaveEnvelope,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?
    ) -> PersistenceTypes.SaveResult,
    RenewSession: (
        userId: number,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?
    ) -> PersistenceTypes.SaveResult,
    ReleasePlayer: (
        userId: number,
        finalEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?,
        discardPendingSaves: boolean?
    ) -> PersistenceTypes.SaveResult,
    CancelLoad: (userId: number) -> boolean,
    MarkDirty: (userId: number) -> boolean,
    IsSessionWritable: (userId: number) -> boolean,
    CanDispatchForSession: (
        userId: number,
        sessionId: PersistenceTypes.SessionId,
        opKind: PersistenceTypes.OperationKind
    ) -> (boolean, string?),
    GetSessionDiagnostics: (userId: number) -> PersistenceTypes.SessionDiagnostics?,
    GetCoordinatorDiagnostics: () -> PlayerSaveQueue.CoordinatorDiagnostics,
    Step: (nowMonotonic: number?) -> number,
    ShutdownAll: (timeoutSeconds: number?) -> (boolean, number),
    GetQueue: () -> PlayerSaveQueue.PlayerSaveQueueInstance,
}

type SessionEntry = {
    userId: number,
    sessionId: PersistenceTypes.SessionId,
    lifecycleState: PersistenceTypes.SessionLifecycleState,
    lastConfirmedRevision: number,
    lastConfirmedRequestStartMonotonic: number,
    localLeaseSafeUntilMonotonic: number,
    lastRenewalDispatchMonotonic: number,
    lastAutosaveDispatchMonotonic: number,
    nextSnapshotGeneration: number,
    lastConfirmedSnapshotGeneration: number,
    isDirty: boolean,
    cancelRequested: boolean,
    lastRuntimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
    lastErrorMessage: string?,
}

local PlayerPersistenceService = {}

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function defaultClockMonotonic(): number
    return os.clock()
end

local function defaultGenerateId(): string
    return game:GetService("HttpService"):GenerateGUID(false)
end

local function makeLoadFailure(
    status: PersistenceTypes.LoadStatus,
    errorMessage: string,
    issues: { CommonTypes.ValidationIssue }?,
    sessionId: PersistenceTypes.SessionId?,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?
): PersistenceTypes.LoadResult
    return {
        success = false,
        status = status,
        sessionId = sessionId,
        recordState = nil,
        envelope = nil,
        saveRevision = nil,
        wasMigrated = false,
        wasCrashRecovery = false,
        runtimeMetrics = runtimeMetrics,
        issues = if issues ~= nil then issues else {},
        errorMessage = errorMessage,
    }
end

local function makeSaveFailure(
    opKind: PersistenceTypes.OperationKind,
    outcome: PersistenceTypes.WriteOutcome,
    errorMessage: string,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?
): PersistenceTypes.SaveResult
    return {
        success = false,
        outcome = outcome,
        operationKind = opKind,
        operationId = "",
        committedRevision = nil,
        runtimeMetrics = runtimeMetrics,
        attempts = 0,
        errorMessage = errorMessage,
    }
end

local function toPublicSaveResult(
    queueResult: PlayerSaveQueue.QueueOperationResult
): PersistenceTypes.SaveResult
    return {
        success = queueResult.success,
        outcome = queueResult.outcome,
        operationKind = queueResult.operationKind,
        operationId = queueResult.operationId,
        committedRevision = queueResult.committedRevision,
        runtimeMetrics = queueResult.runtimeMetrics,
        attempts = queueResult.attempts,
        errorMessage = queueResult.errorMessage,
    }
end

local function isCrashRecoveryRecord(_record: PersistenceTypes.StoredPlayerRecord): boolean
    -- AcquireOrInit returns the post-write record (which always holds this server's
    -- newly acquired sessionLock). Detecting whether a prior expired lock existed
    -- requires SessionLockProtocol/PlayerSaveQueue to surface that bit directly.
    return false
end

--- Constructs one server-wide PlayerPersistenceService instance wrapping
--- PlayerSaveQueue and owning all active per-user session state machines.
function PlayerPersistenceService.new(deps: ServiceDependencies): PlayerPersistenceServiceInstance
    assert(typeof(deps) == "table" and not hasMetatable(deps), "deps must be a plain table.")
    assert(typeof(deps.adapter) == "table", "deps.adapter must be a DataStoreAdapter table.")

    local clockMonotonic = if deps.clockMonotonic ~= nil
        then deps.clockMonotonic
        else defaultClockMonotonic
    local generateId = if deps.generateId ~= nil then deps.generateId else defaultGenerateId
    local jsonEncoder = deps.jsonEncoder
    local migrateEnvelope = if deps.migrateEnvelope ~= nil
        then deps.migrateEnvelope
        else SaveMigrationRunner.MigrateEnvelopeIfNeeded
    local getAutosaveEnvelope = deps.getAutosaveEnvelope
    local externalOnSessionFenced = deps.onSessionFenced
    local onPayloadThreshold = deps.onPayloadThreshold
    local onLog = deps.onLog

    local sessions: { [number]: SessionEntry } = {}
    local shuttingDown = false

    local function log(level: "Info" | "Warn" | "Error", message: string)
        if onLog ~= nil then
            pcall(onLog, level, message)
        end
    end

    local function notifyThresholdIfNeeded(
        userId: number,
        metrics: PersistenceTypes.RuntimePayloadMetrics?
    )
        if metrics == nil or onPayloadThreshold == nil then
            return
        end
        if metrics.thresholdStatus ~= "Ok" then
            pcall(onPayloadThreshold, userId, metrics)
        end
    end

    local function prepareEnvelopeForWrite(
        userId: number,
        envelope: ServerCharacterTypes.ServerSaveEnvelope
    ): (
        boolean,
        ServerCharacterTypes.ServerSaveEnvelope?,
        PersistenceTypes.IntegrityCounters?,
        PersistenceTypes.RuntimePayloadMetrics?,
        PersistenceTypes.WriteOutcome?,
        string?
    )
        local validation = ServerSaveValidator.ValidateEnvelope(envelope)
        if not validation.isValid then
            local firstMsg = if #validation.issues > 0
                then validation.issues[1].path .. ": " .. validation.issues[1].message
                else "Envelope validation failed."
            return false, nil, nil, nil, "SchemaUnsupportedOrCorrupt", firstMsg
        end

        local measureOptions: SaveSerializer.MeasureOptions = {
            clockMonotonic = clockMonotonic,
            jsonEncoder = jsonEncoder,
        }
        local prepared = SaveSerializer.PreparePayloadForSave(envelope, measureOptions)
        if not prepared.success or prepared.clonedValue == nil then
            notifyThresholdIfNeeded(userId, prepared.runtimeMetrics)
            local outcome: PersistenceTypes.WriteOutcome = if prepared.errorCode
                    == "PayloadTooLarge"
                then "PayloadTooLarge"
                else "SchemaUnsupportedOrCorrupt"
            return false,
                nil,
                nil,
                prepared.runtimeMetrics,
                outcome,
                prepared.errorMessage or "Payload serialization preflight failed."
        end

        notifyThresholdIfNeeded(userId, prepared.runtimeMetrics)
        local cloned = prepared.clonedValue :: ServerCharacterTypes.ServerSaveEnvelope
        local counters = ServerSaveValidator.ComputeIntegrityCounters(cloned)
        return true, cloned, counters, prepared.runtimeMetrics, nil, nil
    end

    local function isSessionWritableInternal(session: SessionEntry, nowMonotonic: number): boolean
        if
            session.lifecycleState ~= "UninitializedActive"
            and session.lifecycleState ~= "ActiveLoaded"
        then
            return false
        end
        if session.cancelRequested then
            return false
        end
        if nowMonotonic >= session.localLeaseSafeUntilMonotonic then
            return false
        end
        return true
    end

    local function markSessionFenced(
        session: SessionEntry,
        reason: string,
        nowMonotonic: number,
        emitExternal: boolean
    )
        if session.lifecycleState == "Released" or session.lifecycleState == "FencedReadOnly" then
            return
        end
        session.lifecycleState = "FencedReadOnly"
        session.lastErrorMessage = reason
        log(
            "Warn",
            string.format(
                "Session fenced for userId=%d sessionId=%s reason=%s",
                session.userId,
                session.sessionId,
                reason
            )
        )
        if emitExternal and externalOnSessionFenced ~= nil then
            local event: PersistenceTypes.FenceEvent = table.freeze({
                userId = session.userId,
                sessionId = session.sessionId,
                reason = reason,
                detectedAtMonotonic = nowMonotonic,
            })
            pcall(externalOnSessionFenced, event)
        end
    end

    local function canDispatchForSession(
        userId: number,
        sessionId: PersistenceTypes.SessionId,
        opKind: PersistenceTypes.OperationKind
    ): (boolean, string?)
        local session = sessions[userId]
        if session == nil then
            return false, "NoActiveSession"
        end
        if session.sessionId ~= sessionId then
            return false, "SessionIdMismatch"
        end
        if opKind == "AcquireOrInit" or opKind == "Release" then
            return true, nil
        end
        if
            session.lifecycleState == "FencedReadOnly"
            or session.lifecycleState == "FailedClosed"
        then
            return false, session.lastErrorMessage or session.lifecycleState
        end
        if session.lifecycleState == "Releasing" or session.lifecycleState == "Released" then
            return false, "SessionReleasingOrReleased"
        end
        local now = clockMonotonic()
        if now >= session.localLeaseSafeUntilMonotonic then
            markSessionFenced(session, "LocalSafetyDeadlineExpired", now, true)
            return false, "LocalSafetyDeadlineExpired"
        end
        return true, nil
    end

    local function handleQueueFence(event: PersistenceTypes.FenceEvent)
        local session = sessions[event.userId]
        if session ~= nil and session.sessionId == event.sessionId then
            markSessionFenced(session, event.reason, event.detectedAtMonotonic, true)
        elseif externalOnSessionFenced ~= nil then
            pcall(externalOnSessionFenced, event)
        end
    end

    local scheduler: PlayerSaveQueue.SchedulerAdapter = if deps.scheduler ~= nil
        then deps.scheduler
        else {
            spawn = function(fn: () -> ())
                task.spawn(fn)
            end,
            resumeThread = function(th: thread, ...: any): (boolean, string?)
                if coroutine.status(th) ~= "suspended" then
                    return false, "thread_not_suspended"
                end
                task.spawn(th, ...)
                return true, nil
            end,
            defer = task.defer,
        }

    local queue = PlayerSaveQueue.new({
        adapter = deps.adapter,
        scheduler = scheduler,
        clockUnix = deps.clockUnix,
        clockMonotonic = clockMonotonic,
        generateId = generateId,
        waitFn = deps.waitFn,
        randomFn = deps.randomFn,
        getPlaceVersion = deps.getPlaceVersion,
        getServerJobId = deps.getServerJobId,
        isPlayerPresent = deps.isPlayerPresent,
        isShuttingDown = function()
            return shuttingDown
        end,
        canDispatchForSession = canDispatchForSession,
        maxConcurrentBackgroundDispatches = deps.maxConcurrentBackgroundDispatches,
        maxConcurrentUrgentDispatches = deps.maxConcurrentUrgentDispatches,
        globalThrottleCooldownSeconds = deps.globalThrottleCooldownSeconds,
        onSessionFenced = handleQueueFence,
        onLog = onLog,
    })

    local function applyConfirmedWrite(
        session: SessionEntry,
        queueResult: PlayerSaveQueue.QueueOperationResult,
        snapshotGeneration: number?
    )
        if queueResult.committedRevision ~= nil then
            session.lastConfirmedRevision = queueResult.committedRevision
        end
        if queueResult.requestStartMonotonic >= session.lastConfirmedRequestStartMonotonic then
            session.lastConfirmedRequestStartMonotonic = queueResult.requestStartMonotonic
            session.localLeaseSafeUntilMonotonic = queueResult.requestStartMonotonic
                + PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS
        end
        if queueResult.runtimeMetrics ~= nil then
            session.lastRuntimeMetrics = queueResult.runtimeMetrics
        end
        if
            snapshotGeneration ~= nil
            and snapshotGeneration > session.lastConfirmedSnapshotGeneration
        then
            session.lastConfirmedSnapshotGeneration = snapshotGeneration
        end
    end

    local function loadPlayer(
        userId: number,
        requestedSessionId: PersistenceTypes.SessionId?
    ): PersistenceTypes.LoadResult
        local isValidUser, userErr = StorageKeyUtility.ValidateUserId(userId)
        if not isValidUser then
            return makeLoadFailure(
                "CorruptData",
                userErr or "Invalid userId.",
                nil,
                requestedSessionId,
                nil
            )
        end

        if shuttingDown then
            return makeLoadFailure(
                "TransientFailure",
                "Server is shutting down; load rejected.",
                nil,
                requestedSessionId,
                nil
            )
        end

        local existing = sessions[userId]
        if
            existing ~= nil
            and existing.lifecycleState ~= "Released"
            and existing.lifecycleState ~= "FailedClosed"
        then
            return makeLoadFailure(
                "SessionLocked",
                "Session already exists locally for userId.",
                nil,
                existing.sessionId,
                existing.lastRuntimeMetrics
            )
        end

        local sessionId = if requestedSessionId ~= nil and #requestedSessionId > 0
            then requestedSessionId
            else generateId()
        local startMono = clockMonotonic()

        local session: SessionEntry = {
            userId = userId,
            sessionId = sessionId,
            lifecycleState = "Loading",
            lastConfirmedRevision = 0,
            lastConfirmedRequestStartMonotonic = startMono,
            localLeaseSafeUntilMonotonic = startMono
                + PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS,
            lastRenewalDispatchMonotonic = startMono,
            lastAutosaveDispatchMonotonic = startMono,
            nextSnapshotGeneration = 0,
            lastConfirmedSnapshotGeneration = 0,
            isDirty = false,
            cancelRequested = false,
            lastRuntimeMetrics = nil,
            lastErrorMessage = nil,
        }
        sessions[userId] = session

        local acqResult = queue.AcquireOrInit({
            userId = userId,
            sessionId = sessionId,
            allowContentionRetries = true,
        })

        if not acqResult.success then
            session.lifecycleState = "FailedClosed"
            session.lastErrorMessage = acqResult.errorMessage
            local status: PersistenceTypes.LoadStatus = "TransientFailure"
            if acqResult.outcome == "LockedByOtherServer" then
                status = "SessionLocked"
            elseif acqResult.outcome == "SchemaUnsupportedOrCorrupt" then
                status = "CorruptData"
            elseif
                acqResult.errorMessage ~= nil
                and string.find(string.lower(acqResult.errorMessage), "permission", 1, true)
                    ~= nil
            then
                status = "PermissionDenied"
            end
            return makeLoadFailure(
                status,
                acqResult.errorMessage or tostring(acqResult.outcome),
                nil,
                sessionId,
                nil
            )
        end

        applyConfirmedWrite(session, acqResult, nil)
        session.lastRenewalDispatchMonotonic = acqResult.requestStartMonotonic
        session.lastAutosaveDispatchMonotonic = acqResult.requestStartMonotonic

        -- If player disconnected while AcquireOrInit was in flight, release the lease cleanly.
        if session.cancelRequested then
            session.lifecycleState = "Releasing"
            queue.EnqueueRelease({
                userId = userId,
                sessionId = sessionId,
                expectedBaseRevision = session.lastConfirmedRevision,
                discardPendingSaves = true,
                urgency = "Urgent",
                reason = "CancelledLoadRelease",
            })
            session.lifecycleState = "Released"
            sessions[userId] = nil
            return makeLoadFailure(
                "CancelledDisconnect",
                "Player disconnected during load; lease released.",
                nil,
                sessionId,
                nil
            )
        end

        local persisted = acqResult.persistedRecord
        if persisted == nil then
            session.lifecycleState = "FailedClosed"
            return makeLoadFailure(
                "CorruptData",
                "AcquireOrInit succeeded without persistedRecord.",
                nil,
                sessionId,
                nil
            )
        end

        local wasCrashRecovery = isCrashRecoveryRecord(persisted)

        -- API boundary: skip migration strictly when recordState == "Uninitialized" and envelope == nil.
        if persisted.recordState == "Uninitialized" then
            if persisted.envelope ~= nil then
                session.lifecycleState = "FailedClosed"
                queue.EnqueueRelease({
                    userId = userId,
                    sessionId = sessionId,
                    expectedBaseRevision = session.lastConfirmedRevision,
                    discardPendingSaves = true,
                    urgency = "Urgent",
                    reason = "CancelledLoadRelease",
                })
                return makeLoadFailure(
                    "CorruptData",
                    "Uninitialized record unexpectedly contained an envelope.",
                    nil,
                    sessionId,
                    nil
                )
            end
            session.lifecycleState = "UninitializedActive"
            return {
                success = true,
                status = "NewPlayerReady",
                sessionId = sessionId,
                recordState = "Uninitialized",
                envelope = nil,
                saveRevision = session.lastConfirmedRevision,
                wasMigrated = false,
                wasCrashRecovery = wasCrashRecovery,
                runtimeMetrics = nil,
                issues = {},
                errorMessage = nil,
            }
        end

        -- Active record: validate and migrate envelope (fail closed without overwriting DataStore).
        local migResult = migrateEnvelope(persisted.envelope)
        if not migResult.success or migResult.envelope == nil then
            session.lifecycleState = "FailedClosed"
            session.lastErrorMessage = migResult.errorMessage
            local loadStatus: PersistenceTypes.LoadStatus = "CorruptData"
            if migResult.status == "FutureSchemaVersion" then
                loadStatus = "FutureSchemaVersion"
            elseif migResult.status == "UnsupportedSchemaVersion" then
                loadStatus = "UnsupportedSchemaVersion"
            end
            -- Release the acquired lock cleanly without mutating the corrupt/future payload.
            queue.EnqueueRelease({
                userId = userId,
                sessionId = sessionId,
                expectedBaseRevision = session.lastConfirmedRevision,
                discardPendingSaves = true,
                urgency = "Urgent",
                reason = "CancelledLoadRelease",
            })
            return makeLoadFailure(
                loadStatus,
                migResult.errorMessage or tostring(migResult.status),
                migResult.issues,
                sessionId,
                nil
            )
        end

        local loadedEnvelope = migResult.envelope :: ServerCharacterTypes.ServerSaveEnvelope
        local _, measuredMetrics = SaveSerializer.MeasureRuntimePayloadMetrics(loadedEnvelope, {
            clockMonotonic = clockMonotonic,
            jsonEncoder = jsonEncoder,
        })
        session.lastRuntimeMetrics = measuredMetrics
        notifyThresholdIfNeeded(userId, measuredMetrics)

        session.lifecycleState = "ActiveLoaded"
        session.isDirty = migResult.wasMigrated

        return {
            success = true,
            status = "LoadedActive",
            sessionId = sessionId,
            recordState = "Active",
            envelope = DeepCopyUtility.DeepCopy(loadedEnvelope),
            saveRevision = session.lastConfirmedRevision,
            wasMigrated = migResult.wasMigrated,
            wasCrashRecovery = wasCrashRecovery,
            runtimeMetrics = measuredMetrics,
            issues = {},
            errorMessage = nil,
        }
    end

    local function commitInitialCharacter(
        userId: number,
        envelope: ServerCharacterTypes.ServerSaveEnvelope,
        reason: PersistenceTypes.SaveReason?
    ): PersistenceTypes.SaveResult
        local session = sessions[userId]
        if session == nil then
            return makeSaveFailure(
                "InitialCommit",
                "FenceViolation_LockLost",
                "No active session for userId.",
                nil
            )
        end
        if session.lifecycleState ~= "UninitializedActive" then
            return makeSaveFailure(
                "InitialCommit",
                "FenceViolation_LockLost",
                "InitialCommit requires UninitializedActive state (got "
                    .. session.lifecycleState
                    .. ").",
                session.lastRuntimeMetrics
            )
        end
        local now = clockMonotonic()
        if not isSessionWritableInternal(session, now) then
            if now >= session.localLeaseSafeUntilMonotonic then
                markSessionFenced(session, "LocalSafetyDeadlineExpired", now, true)
            end
            return makeSaveFailure(
                "InitialCommit",
                "FenceViolation_LockLost",
                session.lastErrorMessage or "Session is not writable.",
                session.lastRuntimeMetrics
            )
        end

        local okPrep, preparedEnv, counters, metrics, prepOutcome, prepErr =
            prepareEnvelopeForWrite(userId, envelope)
        if not okPrep or preparedEnv == nil or counters == nil then
            return makeSaveFailure(
                "InitialCommit",
                prepOutcome or "SchemaUnsupportedOrCorrupt",
                prepErr or "InitialCommit preflight failed.",
                metrics
            )
        end

        session.nextSnapshotGeneration += 1
        local snapGen = session.nextSnapshotGeneration
        local qRes = queue.EnqueueInitialCommit({
            userId = userId,
            sessionId = session.sessionId,
            expectedBaseRevision = session.lastConfirmedRevision,
            snapshotGeneration = snapGen,
            preparedEnvelope = preparedEnv,
            preparedCounters = counters,
            runtimeMetrics = metrics,
            urgency = "Urgent",
            reason = reason or "InitialCharacterCommit",
        })

        if qRes.success then
            applyConfirmedWrite(session, qRes, snapGen)
            session.lifecycleState = "ActiveLoaded"
            session.isDirty = false
            session.lastRenewalDispatchMonotonic = qRes.requestStartMonotonic
            session.lastAutosaveDispatchMonotonic = qRes.requestStartMonotonic
        elseif
            qRes.outcome == "FenceViolation_LockLost"
            or qRes.outcome == "RevisionConflict"
            or qRes.outcome == "AmbiguousUnconfirmed"
        then
            markSessionFenced(
                session,
                qRes.errorMessage or tostring(qRes.outcome),
                clockMonotonic(),
                true
            )
        end

        return toPublicSaveResult(qRes)
    end

    local function savePlayer(
        userId: number,
        envelope: ServerCharacterTypes.ServerSaveEnvelope,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?
    ): PersistenceTypes.SaveResult
        local session = sessions[userId]
        if session == nil then
            return makeSaveFailure("Save", "FenceViolation_LockLost", "No active session.", nil)
        end
        if session.lifecycleState ~= "ActiveLoaded" then
            return makeSaveFailure(
                "Save",
                "FenceViolation_LockLost",
                "Save requires ActiveLoaded state (got " .. session.lifecycleState .. ").",
                session.lastRuntimeMetrics
            )
        end
        local now = clockMonotonic()
        if not isSessionWritableInternal(session, now) then
            if now >= session.localLeaseSafeUntilMonotonic then
                markSessionFenced(session, "LocalSafetyDeadlineExpired", now, true)
            end
            return makeSaveFailure(
                "Save",
                "FenceViolation_LockLost",
                session.lastErrorMessage or "Session is not writable.",
                session.lastRuntimeMetrics
            )
        end

        local okPrep, preparedEnv, counters, metrics, prepOutcome, prepErr =
            prepareEnvelopeForWrite(userId, envelope)
        if not okPrep or preparedEnv == nil or counters == nil then
            return makeSaveFailure(
                "Save",
                prepOutcome or "SchemaUnsupportedOrCorrupt",
                prepErr or "Save preflight failed.",
                metrics
            )
        end

        session.nextSnapshotGeneration += 1
        local snapGen = session.nextSnapshotGeneration
        local resolvedUrgency: PersistenceTypes.SaveUrgency = urgency or "Normal"
        session.lastAutosaveDispatchMonotonic = now
        session.lastRenewalDispatchMonotonic = now

        local qRes = queue.EnqueueSave({
            userId = userId,
            sessionId = session.sessionId,
            expectedBaseRevision = session.lastConfirmedRevision,
            snapshotGeneration = snapGen,
            preparedEnvelope = preparedEnv,
            preparedCounters = counters,
            runtimeMetrics = metrics,
            urgency = resolvedUrgency,
            reason = reason or "Milestone",
        })

        if qRes.success then
            applyConfirmedWrite(session, qRes, qRes.committedSnapshotGeneration or snapGen)
            if (qRes.committedSnapshotGeneration or snapGen) >= session.nextSnapshotGeneration then
                session.isDirty = false
            end
        elseif
            qRes.outcome == "FenceViolation_LockLost"
            or qRes.outcome == "RevisionConflict"
            or qRes.outcome == "AmbiguousUnconfirmed"
        then
            markSessionFenced(
                session,
                qRes.errorMessage or tostring(qRes.outcome),
                clockMonotonic(),
                true
            )
        end

        return toPublicSaveResult(qRes)
    end

    local function renewSession(
        userId: number,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?
    ): PersistenceTypes.SaveResult
        local session = sessions[userId]
        if session == nil then
            return makeSaveFailure("Renew", "FenceViolation_LockLost", "No active session.", nil)
        end
        local now = clockMonotonic()
        if not isSessionWritableInternal(session, now) then
            if now >= session.localLeaseSafeUntilMonotonic then
                markSessionFenced(session, "LocalSafetyDeadlineExpired", now, true)
            end
            return makeSaveFailure(
                "Renew",
                "FenceViolation_LockLost",
                session.lastErrorMessage or "Session is not writable.",
                session.lastRuntimeMetrics
            )
        end

        session.lastRenewalDispatchMonotonic = now
        local qRes = queue.EnqueueRenew({
            userId = userId,
            sessionId = session.sessionId,
            expectedBaseRevision = session.lastConfirmedRevision,
            urgency = urgency or "Background",
            reason = reason or "IdleHeartbeatRenewal",
        })

        if qRes.success then
            applyConfirmedWrite(session, qRes, nil)
        elseif
            qRes.outcome == "FenceViolation_LockLost"
            or qRes.outcome == "RevisionConflict"
            or qRes.outcome == "AmbiguousUnconfirmed"
        then
            markSessionFenced(
                session,
                qRes.errorMessage or tostring(qRes.outcome),
                clockMonotonic(),
                true
            )
        end

        return toPublicSaveResult(qRes)
    end

    local function releasePlayer(
        userId: number,
        finalEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
        urgency: PersistenceTypes.SaveUrgency?,
        reason: PersistenceTypes.SaveReason?,
        discardPendingSaves: boolean?
    ): PersistenceTypes.SaveResult
        local session = sessions[userId]
        if session == nil then
            return makeSaveFailure("Release", "FenceViolation_LockLost", "No active session.", nil)
        end
        if session.lifecycleState == "Released" then
            return makeSaveFailure(
                "Release",
                "NotCommitted_StateUnchanged",
                "Session already released.",
                session.lastRuntimeMetrics
            )
        end
        if session.lifecycleState == "FencedReadOnly" then
            return makeSaveFailure(
                "Release",
                "FenceViolation_LockLost",
                session.lastErrorMessage or "Session is fenced read-only.",
                session.lastRuntimeMetrics
            )
        end

        local preparedEnv: ServerCharacterTypes.ServerSaveEnvelope? = nil
        local counters: PersistenceTypes.IntegrityCounters? = nil
        local metrics: PersistenceTypes.RuntimePayloadMetrics? = nil
        local snapGen: number? = nil

        if finalEnvelope ~= nil and session.lifecycleState == "ActiveLoaded" then
            local okPrep, envOut, countersOut, metricsOut, prepOutcome, prepErr =
                prepareEnvelopeForWrite(userId, finalEnvelope)
            if not okPrep or envOut == nil or countersOut == nil then
                return makeSaveFailure(
                    "Release",
                    prepOutcome or "SchemaUnsupportedOrCorrupt",
                    prepErr or "Release payload preflight failed.",
                    metricsOut
                )
            end
            session.nextSnapshotGeneration += 1
            snapGen = session.nextSnapshotGeneration
            preparedEnv = envOut
            counters = countersOut
            metrics = metricsOut
        end

        session.lifecycleState = "Releasing"
        local qRes = queue.EnqueueRelease({
            userId = userId,
            sessionId = session.sessionId,
            expectedBaseRevision = session.lastConfirmedRevision,
            snapshotGeneration = snapGen,
            preparedEnvelope = preparedEnv,
            preparedCounters = counters,
            runtimeMetrics = metrics,
            discardPendingSaves = discardPendingSaves == true,
            urgency = urgency or "Urgent",
            reason = reason or "PlayerDeparture",
        })

        if qRes.success then
            applyConfirmedWrite(session, qRes, snapGen)
            session.lifecycleState = "Released"
            session.isDirty = false
            sessions[userId] = nil
        elseif qRes.outcome == "AmbiguousUnconfirmed" then
            markSessionFenced(
                session,
                qRes.errorMessage or "AmbiguousUnconfirmed",
                clockMonotonic(),
                true
            )
        else
            markSessionFenced(
                session,
                qRes.errorMessage or tostring(qRes.outcome),
                clockMonotonic(),
                true
            )
        end

        return toPublicSaveResult(qRes)
    end

    local function cancelLoad(userId: number): boolean
        local session = sessions[userId]
        if session == nil or session.lifecycleState ~= "Loading" then
            return false
        end
        session.cancelRequested = true
        return true
    end

    local function markDirty(userId: number): boolean
        local session = sessions[userId]
        if session == nil then
            return false
        end
        if
            session.lifecycleState ~= "ActiveLoaded"
            and session.lifecycleState ~= "UninitializedActive"
        then
            return false
        end
        session.isDirty = true
        return true
    end

    local function isSessionWritable(userId: number): boolean
        local session = sessions[userId]
        if session == nil then
            return false
        end
        return isSessionWritableInternal(session, clockMonotonic())
    end

    local function getSessionDiagnostics(userId: number): PersistenceTypes.SessionDiagnostics?
        local session = sessions[userId]
        if session == nil then
            return nil
        end
        return {
            userId = session.userId,
            sessionId = session.sessionId,
            lifecycleState = session.lifecycleState,
            lastConfirmedRevision = session.lastConfirmedRevision,
            lastConfirmedRequestStartMonotonic = session.lastConfirmedRequestStartMonotonic,
            localLeaseSafeUntilMonotonic = session.localLeaseSafeUntilMonotonic,
            isDirty = session.isDirty,
            lastRuntimeMetrics = session.lastRuntimeMetrics,
        }
    end

    local function step(overrideNowMonotonic: number?): number
        local now = if overrideNowMonotonic ~= nil then overrideNowMonotonic else clockMonotonic()
        assert(ValidationUtility.IsFiniteNumber(now), "nowMonotonic must be a finite number.")
        if shuttingDown then
            return queue.PumpOnce()
        end

        local scheduled = 0
        for userId, session in sessions do
            if
                session.lifecycleState ~= "UninitializedActive"
                and session.lifecycleState ~= "ActiveLoaded"
            then
                continue
            end

            if now >= session.localLeaseSafeUntilMonotonic then
                markSessionFenced(session, "LocalSafetyDeadlineExpired", now, true)
                continue
            end

            local autosaveDue = session.lifecycleState == "ActiveLoaded"
                and session.isDirty
                and getAutosaveEnvelope ~= nil
                and (now - session.lastAutosaveDispatchMonotonic)
                    >= PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS

            if autosaveDue and getAutosaveEnvelope ~= nil then
                local env = getAutosaveEnvelope(userId)
                if env ~= nil then
                    session.lastAutosaveDispatchMonotonic = now
                    session.lastRenewalDispatchMonotonic = now
                    scheduled += 1
                    scheduler.spawn(function()
                        savePlayer(userId, env, "Background", "PeriodicAutosave")
                    end)
                    continue
                end
            end

            local renewalDue = (now - session.lastRenewalDispatchMonotonic)
                >= PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS
            if renewalDue then
                session.lastRenewalDispatchMonotonic = now
                scheduled += 1
                scheduler.spawn(function()
                    renewSession(userId, "Background", "IdleHeartbeatRenewal")
                end)
            end
        end

        scheduled += queue.PumpOnce()
        return scheduled
    end

    local function shutdownAll(timeoutSeconds: number?): (boolean, number)
        shuttingDown = true
        local deadline = queue.BeginShutdown(timeoutSeconds)
        local remainingUsers = #queue.GetActiveUserIds()
        if remainingUsers == 0 then
            return not queue.HasUnresolvedOperations(), 0
        end

        local deadlinePassed = clockMonotonic() >= deadline
        local expired = if deadlinePassed then queue.ExpireShutdownWatchdog() else 0
        return not queue.HasUnresolvedOperations() and #queue.GetActiveUserIds() == 0, expired
    end

    local service: PlayerPersistenceServiceInstance = {
        LoadPlayer = loadPlayer,
        CommitInitialCharacter = commitInitialCharacter,
        SavePlayer = savePlayer,
        RenewSession = renewSession,
        ReleasePlayer = releasePlayer,
        CancelLoad = cancelLoad,
        MarkDirty = markDirty,
        IsSessionWritable = isSessionWritable,
        CanDispatchForSession = canDispatchForSession,
        GetSessionDiagnostics = getSessionDiagnostics,
        GetCoordinatorDiagnostics = queue.GetCoordinatorDiagnostics,
        Step = step,
        ShutdownAll = shutdownAll,
        GetQueue = function()
            return queue
        end,
    }

    return table.freeze(service)
end

return table.freeze(PlayerPersistenceService)
