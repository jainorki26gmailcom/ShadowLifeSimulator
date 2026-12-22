--!strict

--[[
    SessionLockProtocol
    -------------------
    SERVER-ONLY pure, deterministic, non-yielding, repeat-safe UpdateAsync
    transform builders (AcquireOrInit, InitialCommit, Save, Renew, Release),
    post-call persisted-state reconciliation (ClassifyPersistedStateForOp), and
    direct commit verification (VerifyCommittedRecordForOp).

    Ownership & Clock-Skew Notes:
    - Ownership is defined strictly by sessionLock.sessionId inside DataStore.
    - Takeover eligibility uses overflow-safe subtraction:
      `nowUnix - clockSkewAllowanceSeconds >= lock.expiresAtUnix`.
    - Local safety deadline (enforced in Stage 4+) is anchored to
      `requestStartMonotonic + PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS`.
    - A late Renew response arriving after a session enters FencedReadOnly must
      NEVER restore the session to writable (enforced in Stage 4+).
    - meta.lastWriteOpId tracks only the latest committed operation ID; stale
      AcquireOrInit retries after a later same-session commit classify as
      SessionAlreadyOwned rather than AlreadyCommitted_Reconciled.
    - Unchanged existing envelopes in AcquireOrInit, Renew, and lock-only
      Release are preserved verbatim by reference without deep-copying.
    - Prepared envelopes on InitialCommit, Save, and save-and-release Release
      are validated via ServerSaveValidator.ValidateEnvelope + exact
      ComputeIntegrityCounters match at builder time (outside UpdateAsync),
      cloned into builder-private state, and deep-copied on every callback
      invocation.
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
local ServerSaveValidator = require(Database:WaitForChild("ServerSaveValidator"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

local MIN_LEASE_SECONDS = 1
local MAX_LEASE_SECONDS = 86400
local MAX_ALLOWED_CLOCK_SKEW_SECONDS = 300
local MAX_IDENTIFIER_BYTES = 128
local MAX_SAFE_REVISION = StorageKeyUtility.MAX_SAFE_INTEGER - 1
local MAX_SAFE_TIMESTAMP_UNIX = StorageKeyUtility.MAX_SAFE_INTEGER
    - MAX_LEASE_SECONDS
    - MAX_ALLOWED_CLOCK_SKEW_SECONDS

local CANONICAL_OPERATION_KINDS: { PersistenceTypes.OperationKind } = {
    "AcquireOrInit",
    "InitialCommit",
    "Save",
    "Renew",
    "Release",
}
table.freeze(CANONICAL_OPERATION_KINDS)

local OPERATION_KIND_INDEX_LOOKUP: { [string]: number } = {}
for index, kind in CANONICAL_OPERATION_KINDS do
    OPERATION_KIND_INDEX_LOOKUP[kind] = index
end
table.freeze(OPERATION_KIND_INDEX_LOOKUP)

local COUNTER_KEYS: { [string]: boolean } = table.freeze({
    activeCharacterCount = true,
    householdCount = true,
    legacyCount = true,
    archivedAncestorCount = true,
})
local COUNTER_KEY_COUNT = 4

export type PersistedOpState =
    | "AlreadyCommitted_Reconciled"
    | "NotCommitted_StateUnchanged"
    | "LockedByOtherServer"
    | "SessionAlreadyOwned"
    | "OwnershipMismatch"
    | "FenceViolation_LockLost"
    | "RevisionConflict"
    | "SchemaUnsupportedOrCorrupt"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"

export type BaseOpParams = {
    ownerUserId: number,
    sessionId: PersistenceTypes.SessionId,
    serverJobId: string,
    opId: PersistenceTypes.WriteOperationId,
    nowUnix: number,
    placeVersion: number,
    leaseSeconds: number?,
    clockSkewAllowanceSeconds: number?,
}

export type AcquireOrInitParams = BaseOpParams

export type CommitInitialParams = BaseOpParams & {
    expectedBaseRevision: number,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope,
    preparedIntegrityCounters: PersistenceTypes.IntegrityCounters,
}

export type SaveParams = BaseOpParams & {
    expectedBaseRevision: number,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope,
    preparedIntegrityCounters: PersistenceTypes.IntegrityCounters,
}

export type RenewParams = BaseOpParams & {
    expectedBaseRevision: number,
}

export type ReleaseParams = BaseOpParams & {
    expectedBaseRevision: number,
    preparedEnvelope: ServerCharacterTypes.ServerSaveEnvelope?,
    preparedIntegrityCounters: PersistenceTypes.IntegrityCounters?,
}

export type ClassifyOpSpec = {
    opKind: PersistenceTypes.OperationKind,
    ownerUserId: number,
    sessionId: PersistenceTypes.SessionId,
    opId: PersistenceTypes.WriteOperationId,
    nowUnix: number,
    expectedBaseRevision: number?,
    clockSkewAllowanceSeconds: number?,
}

export type VerifyOpSpec = ClassifyOpSpec & {
    expectActiveEnvelope: boolean?,
}

export type StateClassificationResult = {
    state: PersistedOpState,
    recordState: PersistenceTypes.RecordState?,
    saveRevision: number?,
    sessionId: PersistenceTypes.SessionId?,
    reason: string,
}

export type CommitVerificationResult = {
    isVerified: boolean,
    recordState: PersistenceTypes.RecordState?,
    saveRevision: number?,
    sessionId: PersistenceTypes.SessionId?,
    failureState: PersistedOpState?,
    reason: string,
}

type ValidatedBaseParams = {
    ownerUserId: number,
    sessionId: PersistenceTypes.SessionId,
    serverJobId: string,
    opId: PersistenceTypes.WriteOperationId,
    nowUnix: number,
    placeVersion: number,
    leaseSeconds: number,
    clockSkewAllowanceSeconds: number,
}

type ValidatedOpSpec = {
    opKind: PersistenceTypes.OperationKind,
    ownerUserId: number,
    sessionId: PersistenceTypes.SessionId,
    opId: PersistenceTypes.WriteOperationId,
    nowUnix: number,
    expectedBaseRevision: number?,
    clockSkewAllowanceSeconds: number,
}

local SessionLockProtocol = {}
SessionLockProtocol.MIN_LEASE_SECONDS = MIN_LEASE_SECONDS
SessionLockProtocol.MAX_LEASE_SECONDS = MAX_LEASE_SECONDS
SessionLockProtocol.MAX_ALLOWED_CLOCK_SKEW_SECONDS = MAX_ALLOWED_CLOCK_SKEW_SECONDS
SessionLockProtocol.MAX_IDENTIFIER_BYTES = MAX_IDENTIFIER_BYTES
SessionLockProtocol.MAX_SAFE_REVISION = MAX_SAFE_REVISION
SessionLockProtocol.MAX_SAFE_TIMESTAMP_UNIX = MAX_SAFE_TIMESTAMP_UNIX

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function assertPlainTable(value: unknown, label: string, level: number)
    if typeof(value) ~= "table" or hasMetatable(value) then
        error(label .. " must be a plain table without a metatable.", level)
    end
end

local function validateIdentifier(value: unknown, label: string, level: number): string
    if typeof(value) ~= "string" then
        error(label .. " must be a string.", level)
    end
    local str = value :: string
    if #str == 0 or #str > MAX_IDENTIFIER_BYTES then
        error(string.format("%s length must be 1-%d bytes.", label, MAX_IDENTIFIER_BYTES), level)
    end
    if utf8.len(str) == nil then
        error(label .. " must be valid UTF-8.", level)
    end
    return str
end

local function validateTimestamp(value: unknown, label: string, level: number): number
    if not ValidationUtility.IsFiniteNumber(value) then
        error(label .. " must be a finite number.", level)
    end
    local num = value :: number
    if num < 0 or num > MAX_SAFE_TIMESTAMP_UNIX then
        error(string.format("%s must be in [0, %d].", label, MAX_SAFE_TIMESTAMP_UNIX), level)
    end
    return num
end

local function validateLeaseSeconds(value: unknown, nowUnix: number, level: number): number
    local raw = if value == nil then PersistenceConfig.SESSION_LEASE_SECONDS else value
    if not ValidationUtility.IsFiniteNumber(raw) then
        error("leaseSeconds must be a finite number.", level)
    end
    local lease = raw :: number
    if lease < MIN_LEASE_SECONDS or lease > MAX_LEASE_SECONDS then
        error(
            string.format("leaseSeconds must be in [%d, %d].", MIN_LEASE_SECONDS, MAX_LEASE_SECONDS),
            level
        )
    end
    local expires = nowUnix + lease
    if not ValidationUtility.IsFiniteNumber(expires) or expires <= nowUnix then
        error("nowUnix + leaseSeconds must be finite and strictly greater than nowUnix.", level)
    end
    return lease
end

local function validateClockSkewAllowance(value: unknown, level: number): number
    local raw = if value == nil then PersistenceConfig.MAX_CLOCK_SKEW_SECONDS else value
    if not ValidationUtility.IsFiniteNumber(raw) then
        error("clockSkewAllowanceSeconds must be a finite number.", level)
    end
    local skew = raw :: number
    if skew < 0 or skew > MAX_ALLOWED_CLOCK_SKEW_SECONDS then
        error(
            string.format(
                "clockSkewAllowanceSeconds must be in [0, %d].",
                MAX_ALLOWED_CLOCK_SKEW_SECONDS
            ),
            level
        )
    end
    return skew
end

local function validateExpectedBaseRevision(
    value: unknown,
    isRequired: boolean,
    level: number
): number?
    if not isRequired then
        if value ~= nil then
            error("expectedBaseRevision must be nil for AcquireOrInit.", level)
        end
        return nil
    end
    if not ValidationUtility.IsIntegerInRange(value, 1, MAX_SAFE_REVISION) then
        error(
            string.format("expectedBaseRevision must be an integer in [1, %d].", MAX_SAFE_REVISION),
            level
        )
    end
    return value :: number
end

local function validateBaseParams(rawParams: unknown, level: number): ValidatedBaseParams
    assertPlainTable(rawParams, "params", level + 1)
    local params = rawParams :: { [unknown]: unknown }

    local isOwnerValid, ownerErr = StorageKeyUtility.ValidateUserId(params.ownerUserId)
    if not isOwnerValid then
        error(ownerErr or "ownerUserId is invalid.", level + 1)
    end

    local sessionId = validateIdentifier(params.sessionId, "sessionId", level + 1)
    local serverJobId = validateIdentifier(params.serverJobId, "serverJobId", level + 1)
    local opId = validateIdentifier(params.opId, "opId", level + 1)
    local nowUnix = validateTimestamp(params.nowUnix, "nowUnix", level + 1)

    if
        not ValidationUtility.IsIntegerInRange(
            params.placeVersion,
            0,
            StorageKeyUtility.MAX_SAFE_INTEGER
        )
    then
        error("placeVersion must be a finite non-negative safe integer.", level + 1)
    end

    local leaseSeconds = validateLeaseSeconds(params.leaseSeconds, nowUnix, level + 1)
    local clockSkew = validateClockSkewAllowance(params.clockSkewAllowanceSeconds, level + 1)

    return {
        ownerUserId = params.ownerUserId :: number,
        sessionId = sessionId,
        serverJobId = serverJobId,
        opId = opId,
        nowUnix = nowUnix,
        placeVersion = params.placeVersion :: number,
        leaseSeconds = leaseSeconds,
        clockSkewAllowanceSeconds = clockSkew,
    }
end

local function validateOpSpec(rawSpec: unknown, level: number): ValidatedOpSpec
    assertPlainTable(rawSpec, "spec", level + 1)
    local spec = rawSpec :: { [unknown]: unknown }

    local opKindIndex = if typeof(spec.opKind) == "string"
        then OPERATION_KIND_INDEX_LOOKUP[spec.opKind :: string]
        else nil
    if opKindIndex == nil then
        error("spec.opKind must be a valid OperationKind.", level + 1)
    end
    local opKind: PersistenceTypes.OperationKind = CANONICAL_OPERATION_KINDS[opKindIndex]

    local isOwnerValid, ownerErr = StorageKeyUtility.ValidateUserId(spec.ownerUserId)
    if not isOwnerValid then
        error(ownerErr or "spec.ownerUserId is invalid.", level + 1)
    end

    local sessionId = validateIdentifier(spec.sessionId, "spec.sessionId", level + 1)
    local opId = validateIdentifier(spec.opId, "spec.opId", level + 1)
    local nowUnix = validateTimestamp(spec.nowUnix, "spec.nowUnix", level + 1)
    local expectedBaseRevision = validateExpectedBaseRevision(
        spec.expectedBaseRevision,
        opKind ~= "AcquireOrInit",
        level + 1
    )
    local clockSkew = validateClockSkewAllowance(spec.clockSkewAllowanceSeconds, level + 1)

    return {
        opKind = opKind,
        ownerUserId = spec.ownerUserId :: number,
        sessionId = sessionId,
        opId = opId,
        nowUnix = nowUnix,
        expectedBaseRevision = expectedBaseRevision,
        clockSkewAllowanceSeconds = clockSkew,
    }
end

local function shallowCopyCounters(
    counters: PersistenceTypes.IntegrityCounters
): PersistenceTypes.IntegrityCounters
    return {
        activeCharacterCount = counters.activeCharacterCount,
        householdCount = counters.householdCount,
        legacyCount = counters.legacyCount,
        archivedAncestorCount = counters.archivedAncestorCount,
    }
end

local function validateIntegrityCountersStrict(
    rawCounters: unknown,
    level: number
): PersistenceTypes.IntegrityCounters
    assertPlainTable(rawCounters, "preparedIntegrityCounters", level + 1)
    local counters = rawCounters :: { [unknown]: unknown }

    local examined = 0
    for key, _ in counters do
        examined += 1
        if examined > COUNTER_KEY_COUNT or typeof(key) ~= "string" or not COUNTER_KEYS[key] then
            error(
                "preparedIntegrityCounters contains unexpected field: " .. tostring(key),
                level + 1
            )
        end
    end

    local fields = {
        "activeCharacterCount",
        "householdCount",
        "legacyCount",
        "archivedAncestorCount",
    }
    for _, fieldName in fields do
        if
            not ValidationUtility.IsIntegerInRange(
                counters[fieldName],
                0,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            error(
                "preparedIntegrityCounters."
                    .. fieldName
                    .. " must be a finite non-negative safe integer.",
                level + 1
            )
        end
    end

    return shallowCopyCounters(counters :: PersistenceTypes.IntegrityCounters)
end

local function validateAndClonePreparedPayload(
    rawEnvelope: unknown,
    rawCounters: unknown,
    level: number
): (
    ServerCharacterTypes.ServerSaveEnvelope,
    PersistenceTypes.IntegrityCounters,
    number
)
    local envReport = ServerSaveValidator.ValidateEnvelope(rawEnvelope)
    if not envReport.isValid then
        local detail = "preparedEnvelope failed validation."
        if #envReport.issues > 0 then
            local first = envReport.issues[1]
            detail = string.format(
                "preparedEnvelope failed validation at %s (%s): %s",
                first.path,
                first.code,
                first.message
            )
        end
        error(detail, level + 1)
    end

    local cls = ServerSaveValidator.ClassifyEnvelopeSchemaVersion(rawEnvelope)
    if cls.status ~= "SupportedCurrent" or cls.schemaVersion == nil then
        error("preparedEnvelope must have SupportedCurrent schemaVersion.", level + 1)
    end

    local countersCopy = validateIntegrityCountersStrict(rawCounters, level + 1)
    local computed = ServerSaveValidator.ComputeIntegrityCounters(
        rawEnvelope :: ServerCharacterTypes.ServerSaveEnvelope
    )
    if
        countersCopy.activeCharacterCount ~= computed.activeCharacterCount
        or countersCopy.householdCount ~= computed.householdCount
        or countersCopy.legacyCount ~= computed.legacyCount
        or countersCopy.archivedAncestorCount ~= computed.archivedAncestorCount
    then
        error(
            "preparedIntegrityCounters does not match ComputeIntegrityCounters(preparedEnvelope).",
            level + 1
        )
    end

    local envelopeClone =
        DeepCopyUtility.DeepCopy(rawEnvelope :: ServerCharacterTypes.ServerSaveEnvelope)
    return envelopeClone, countersCopy, cls.schemaVersion :: number
end

local function isSupportedExistingActiveSchema(
    schemaClassification: ServerSaveValidator.SchemaVersionClassification?
): boolean
    if schemaClassification == nil then
        return false
    end
    return schemaClassification.status == "SupportedCurrent"
        or schemaClassification.status == "NeedsMigration"
end

local function isTakeoverBlockedByLease(
    lock: PersistenceTypes.SessionLockRecord,
    nowUnix: number,
    clockSkewAllowanceSeconds: number
): boolean
    -- Overflow-proof subtraction avoids `expiresAtUnix + skew` overflowing near 1e308.
    return (nowUnix - clockSkewAllowanceSeconds) < lock.expiresAtUnix
end

local function buildNextMeta(
    oldMeta: PersistenceTypes.SaveMetadata,
    opId: PersistenceTypes.WriteOperationId,
    nowUnix: number,
    placeVersion: number
): PersistenceTypes.SaveMetadata
    return {
        ownerUserId = oldMeta.ownerUserId,
        createdAtUnix = oldMeta.createdAtUnix,
        updatedAtUnix = math.max(oldMeta.updatedAtUnix, nowUnix),
        saveRevision = oldMeta.saveRevision + 1,
        lastWriteOpId = opId,
        lastSavedPlaceVersion = placeVersion,
    }
end

local function refreshLock(
    oldLock: PersistenceTypes.SessionLockRecord,
    serverJobId: string,
    nowUnix: number,
    leaseSeconds: number
): PersistenceTypes.SessionLockRecord
    return {
        sessionId = oldLock.sessionId,
        serverJobId = serverJobId,
        acquiredAtUnix = oldLock.acquiredAtUnix,
        heartbeatAtUnix = math.max(oldLock.heartbeatAtUnix, nowUnix),
        expiresAtUnix = math.max(oldLock.expiresAtUnix, nowUnix + leaseSeconds),
    }
end

local function cloneHeaderKeepingEnvelope(
    existing: PersistenceTypes.StoredPlayerRecord,
    nextMeta: PersistenceTypes.SaveMetadata,
    nextLock: PersistenceTypes.SessionLockRecord?
): PersistenceTypes.StoredPlayerRecord
    local nextCounters: PersistenceTypes.IntegrityCounters? = nil
    if existing.integrityCounters ~= nil then
        nextCounters = shallowCopyCounters(existing.integrityCounters)
    end
    return {
        recordState = existing.recordState,
        meta = nextMeta,
        sessionLock = nextLock,
        integrityCounters = nextCounters,
        -- Preserved verbatim by reference so UpdateAsync never deep-copies unchanged envelopes.
        envelope = existing.envelope,
    }
end

local function makeClassification(
    state: PersistedOpState,
    header: ServerSaveValidator.RecordHeaderReport?,
    sessionId: PersistenceTypes.SessionId?,
    reason: string
): StateClassificationResult
    return {
        state = state,
        recordState = if header ~= nil then header.recordState else nil,
        saveRevision = if header ~= nil then header.saveRevision else nil,
        sessionId = sessionId,
        reason = reason,
    }
end

local function makeVerificationFailure(
    failureState: PersistedOpState,
    header: ServerSaveValidator.RecordHeaderReport?,
    sessionId: PersistenceTypes.SessionId?,
    reason: string
): CommitVerificationResult
    return {
        isVerified = false,
        recordState = if header ~= nil then header.recordState else nil,
        saveRevision = if header ~= nil then header.saveRevision else nil,
        sessionId = sessionId,
        failureState = failureState,
        reason = reason,
    }
end

local function readValidatedSessionLock(rawRecord: unknown): PersistenceTypes.SessionLockRecord?
    local rec = rawRecord :: { [unknown]: unknown }
    if rec.sessionLock == nil then
        return nil
    end
    return rec.sessionLock :: PersistenceTypes.SessionLockRecord
end

--- Builds a pure UpdateAsync transform that atomically creates an Uninitialized
--- locked record (when existing == nil) or acquires an unlocked / expired-beyond-skew
--- existing record (Uninitialized or Active with SupportedCurrent / NeedsMigration).
function SessionLockProtocol.BuildAcquireOrInitTransform(
    params: AcquireOrInitParams
): PersistenceTypes.UpdateTransformCallback
    local base = validateBaseParams(params, 2)
    local ownerUserId = base.ownerUserId
    local sessionId = base.sessionId
    local serverJobId = base.serverJobId
    local opId = base.opId
    local nowUnix = base.nowUnix
    local placeVersion = base.placeVersion
    local leaseSeconds = base.leaseSeconds
    local skew = base.clockSkewAllowanceSeconds

    return function(
        existingValue: unknown,
        _keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
    ): unknown
        if existingValue == nil then
            local initRecord: PersistenceTypes.StoredPlayerRecord = {
                recordState = "Uninitialized",
                meta = {
                    ownerUserId = ownerUserId,
                    createdAtUnix = nowUnix,
                    updatedAtUnix = nowUnix,
                    saveRevision = 1,
                    lastWriteOpId = opId,
                    lastSavedPlaceVersion = placeVersion,
                },
                sessionLock = {
                    sessionId = sessionId,
                    serverJobId = serverJobId,
                    acquiredAtUnix = nowUnix,
                    heartbeatAtUnix = nowUnix,
                    expiresAtUnix = nowUnix + leaseSeconds,
                },
                integrityCounters = nil,
                envelope = nil,
            }
            return initRecord
        end

        local header = ServerSaveValidator.ValidateRecordHeader(existingValue, ownerUserId)
        if not header.isValid then
            return nil
        end

        -- State/schema gate: valid Uninitialized records have no active envelope
        -- (already verified envelope == nil and integrityCounters == nil by header check).
        if header.recordState == "Active" then
            if not isSupportedExistingActiveSchema(header.schemaClassification) then
                return nil
            end
        elseif header.recordState ~= "Uninitialized" then
            return nil
        end

        -- Rule A: idempotency check before lock ownership checks.
        if header.lastWriteOpId == opId then
            return nil
        end

        if
            header.saveRevision == nil
            or header.saveRevision >= StorageKeyUtility.MAX_SAFE_INTEGER
        then
            return nil
        end

        local existing = existingValue :: PersistenceTypes.StoredPlayerRecord
        local lock = existing.sessionLock

        -- Nil-safe 4-branch AcquireOrInit lock decision tree.
        if lock ~= nil then
            if lock.sessionId == sessionId then
                -- Branch 2: same session already owns lock under a different opId.
                return nil
            elseif isTakeoverBlockedByLease(lock, nowUnix, skew) then
                -- Branch 3: foreign session holds unexpired lock (including skew guard).
                return nil
            end
            -- Branch 4: foreign session lock expired beyond skew guard — permit takeover.
        end
        -- Branch 1 (lock == nil) or Branch 4 (expired foreign lock): acquisition permitted.

        local nextLock: PersistenceTypes.SessionLockRecord = {
            sessionId = sessionId,
            serverJobId = serverJobId,
            acquiredAtUnix = nowUnix,
            heartbeatAtUnix = nowUnix,
            expiresAtUnix = nowUnix + leaseSeconds,
        }
        local nextMeta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion)
        return cloneHeaderKeepingEnvelope(existing, nextMeta, nextLock)
    end
end

--- Builds a pure UpdateAsync transform transitioning an owned Uninitialized record
--- into an Active record with a validated prepared envelope and integrity counters.
function SessionLockProtocol.BuildInitialCommitTransform(
    params: CommitInitialParams
): PersistenceTypes.UpdateTransformCallback
    local base = validateBaseParams(params, 2)
    local rawParams = params :: { [unknown]: unknown }
    local expectedBaseRevision =
        validateExpectedBaseRevision(rawParams.expectedBaseRevision, true, 2) :: number
    local privateEnvelope, privateCounters = validateAndClonePreparedPayload(
        rawParams.preparedEnvelope,
        rawParams.preparedIntegrityCounters,
        2
    )

    local ownerUserId = base.ownerUserId
    local sessionId = base.sessionId
    local serverJobId = base.serverJobId
    local opId = base.opId
    local nowUnix = base.nowUnix
    local placeVersion = base.placeVersion
    local leaseSeconds = base.leaseSeconds

    return function(
        existingValue: unknown,
        _keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
    ): unknown
        if existingValue == nil then
            return nil
        end

        local header = ServerSaveValidator.ValidateRecordHeader(existingValue, ownerUserId)
        if not header.isValid then
            return nil
        end

        -- Rule A: idempotency check before lock ownership checks.
        if header.lastWriteOpId == opId then
            return nil
        end

        local existing = existingValue :: PersistenceTypes.StoredPlayerRecord
        local lock = existing.sessionLock
        if lock == nil or lock.sessionId ~= sessionId then
            return nil
        end
        if header.recordState ~= "Uninitialized" then
            return nil
        end
        if header.saveRevision ~= expectedBaseRevision then
            return nil
        end
        if
            header.saveRevision == nil
            or header.saveRevision >= StorageKeyUtility.MAX_SAFE_INTEGER
        then
            return nil
        end

        local nextRecord: PersistenceTypes.StoredPlayerRecord = {
            recordState = "Active",
            meta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion),
            sessionLock = refreshLock(lock, serverJobId, nowUnix, leaseSeconds),
            integrityCounters = shallowCopyCounters(privateCounters),
            envelope = DeepCopyUtility.DeepCopy(privateEnvelope),
        }
        return nextRecord
    end
end

--- Builds a pure UpdateAsync transform replacing an owned Active record's envelope
--- (allowing existing SupportedCurrent or NeedsMigration without schema downgrade).
function SessionLockProtocol.BuildSaveTransform(
    params: SaveParams
): PersistenceTypes.UpdateTransformCallback
    local base = validateBaseParams(params, 2)
    local rawParams = params :: { [unknown]: unknown }
    local expectedBaseRevision =
        validateExpectedBaseRevision(rawParams.expectedBaseRevision, true, 2) :: number
    local privateEnvelope, privateCounters, privateEnvelopeVersion =
        validateAndClonePreparedPayload(
            rawParams.preparedEnvelope,
            rawParams.preparedIntegrityCounters,
            2
        )

    local ownerUserId = base.ownerUserId
    local sessionId = base.sessionId
    local serverJobId = base.serverJobId
    local opId = base.opId
    local nowUnix = base.nowUnix
    local placeVersion = base.placeVersion
    local leaseSeconds = base.leaseSeconds

    return function(
        existingValue: unknown,
        _keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
    ): unknown
        if existingValue == nil then
            return nil
        end

        local header = ServerSaveValidator.ValidateRecordHeader(existingValue, ownerUserId)
        if not header.isValid then
            return nil
        end
        if header.recordState ~= "Active" then
            return nil
        end

        local cls = header.schemaClassification
        if not isSupportedExistingActiveSchema(cls) then
            return nil
        end
        if cls == nil or cls.schemaVersion == nil or cls.schemaVersion > privateEnvelopeVersion then
            return nil
        end

        -- Rule A: idempotency check before lock ownership checks.
        if header.lastWriteOpId == opId then
            return nil
        end

        local existing = existingValue :: PersistenceTypes.StoredPlayerRecord
        local lock = existing.sessionLock
        if lock == nil or lock.sessionId ~= sessionId then
            return nil
        end
        if header.saveRevision ~= expectedBaseRevision then
            return nil
        end
        if
            header.saveRevision == nil
            or header.saveRevision >= StorageKeyUtility.MAX_SAFE_INTEGER
        then
            return nil
        end

        local nextRecord: PersistenceTypes.StoredPlayerRecord = {
            recordState = "Active",
            meta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion),
            sessionLock = refreshLock(lock, serverJobId, nowUnix, leaseSeconds),
            integrityCounters = shallowCopyCounters(privateCounters),
            envelope = DeepCopyUtility.DeepCopy(privateEnvelope),
        }
        return nextRecord
    end
end

--- Builds a pure UpdateAsync transform refreshing an owned lock (Uninitialized or
--- Active with SupportedCurrent / NeedsMigration) while preserving envelope by ref.
function SessionLockProtocol.BuildRenewTransform(
    params: RenewParams
): PersistenceTypes.UpdateTransformCallback
    local base = validateBaseParams(params, 2)
    local rawParams = params :: { [unknown]: unknown }
    local expectedBaseRevision =
        validateExpectedBaseRevision(rawParams.expectedBaseRevision, true, 2) :: number

    local ownerUserId = base.ownerUserId
    local sessionId = base.sessionId
    local serverJobId = base.serverJobId
    local opId = base.opId
    local nowUnix = base.nowUnix
    local placeVersion = base.placeVersion
    local leaseSeconds = base.leaseSeconds

    return function(
        existingValue: unknown,
        _keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
    ): unknown
        if existingValue == nil then
            return nil
        end

        local header = ServerSaveValidator.ValidateRecordHeader(existingValue, ownerUserId)
        if not header.isValid then
            return nil
        end

        if header.recordState == "Active" then
            if not isSupportedExistingActiveSchema(header.schemaClassification) then
                return nil
            end
        elseif header.recordState ~= "Uninitialized" then
            return nil
        end

        -- Rule A: idempotency check before lock ownership checks.
        if header.lastWriteOpId == opId then
            return nil
        end

        local existing = existingValue :: PersistenceTypes.StoredPlayerRecord
        local lock = existing.sessionLock
        if lock == nil or lock.sessionId ~= sessionId then
            return nil
        end
        if header.saveRevision ~= expectedBaseRevision then
            return nil
        end
        if
            header.saveRevision == nil
            or header.saveRevision >= StorageKeyUtility.MAX_SAFE_INTEGER
        then
            return nil
        end

        local nextMeta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion)
        local nextLock = refreshLock(lock, serverJobId, nowUnix, leaseSeconds)
        return cloneHeaderKeepingEnvelope(existing, nextMeta, nextLock)
    end
end

--- Builds a pure UpdateAsync transform releasing an owned session lock. Supports
--- lock-only release (Uninitialized or Active, preserving envelope by reference)
--- and save-and-release (Active only, replacing envelope with validated copy).
function SessionLockProtocol.BuildReleaseTransform(
    params: ReleaseParams
): PersistenceTypes.UpdateTransformCallback
    local base = validateBaseParams(params, 2)
    local rawParams = params :: { [unknown]: unknown }
    local expectedBaseRevision =
        validateExpectedBaseRevision(rawParams.expectedBaseRevision, true, 2) :: number

    local hasEnvelope = rawParams.preparedEnvelope ~= nil
    local hasCounters = rawParams.preparedIntegrityCounters ~= nil
    if hasEnvelope ~= hasCounters then
        error(
            "ReleaseParams must supply both preparedEnvelope and preparedIntegrityCounters, or neither.",
            2
        )
    end

    local privateEnvelope: ServerCharacterTypes.ServerSaveEnvelope? = nil
    local privateCounters: PersistenceTypes.IntegrityCounters? = nil
    local privateEnvelopeVersion: number? = nil
    if hasEnvelope then
        local clonedEnv, clonedCounters, envVersion = validateAndClonePreparedPayload(
            rawParams.preparedEnvelope,
            rawParams.preparedIntegrityCounters,
            2
        )
        privateEnvelope = clonedEnv
        privateCounters = clonedCounters
        privateEnvelopeVersion = envVersion
    end

    local ownerUserId = base.ownerUserId
    local sessionId = base.sessionId
    local opId = base.opId
    local nowUnix = base.nowUnix
    local placeVersion = base.placeVersion

    return function(
        existingValue: unknown,
        _keyMetadata: PersistenceTypes.DataStoreKeyMetadata?
    ): unknown
        if existingValue == nil then
            return nil
        end

        local header = ServerSaveValidator.ValidateRecordHeader(existingValue, ownerUserId)
        if not header.isValid then
            return nil
        end

        -- Rule A MUST run before `sessionLock == nil` so retrying a committed Release
        -- never misclassifies its own cleared lock as a fence loss.
        if header.lastWriteOpId == opId then
            return nil
        end

        local existing = existingValue :: PersistenceTypes.StoredPlayerRecord
        local lock = existing.sessionLock
        if lock == nil or lock.sessionId ~= sessionId then
            return nil
        end
        if header.saveRevision ~= expectedBaseRevision then
            return nil
        end
        if
            header.saveRevision == nil
            or header.saveRevision >= StorageKeyUtility.MAX_SAFE_INTEGER
        then
            return nil
        end

        if privateEnvelope ~= nil and privateCounters ~= nil and privateEnvelopeVersion ~= nil then
            if header.recordState ~= "Active" then
                return nil
            end
            local cls = header.schemaClassification
            if not isSupportedExistingActiveSchema(cls) then
                return nil
            end
            if
                cls == nil
                or cls.schemaVersion == nil
                or cls.schemaVersion > privateEnvelopeVersion
            then
                return nil
            end
            local nextRecord: PersistenceTypes.StoredPlayerRecord = {
                recordState = "Active",
                meta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion),
                sessionLock = nil,
                integrityCounters = shallowCopyCounters(privateCounters),
                envelope = DeepCopyUtility.DeepCopy(privateEnvelope),
            }
            return nextRecord
        end

        -- Lock-only release (Uninitialized or Active, including NeedsMigration or
        -- post-acquire corrupt-body recovery): preserves existing.envelope untouched.
        if header.recordState == "Active" then
            if not isSupportedExistingActiveSchema(header.schemaClassification) then
                return nil
            end
        elseif header.recordState ~= "Uninitialized" then
            return nil
        end

        local nextMeta = buildNextMeta(existing.meta, opId, nowUnix, placeVersion)
        return cloneHeaderKeepingEnvelope(existing, nextMeta, nil)
    end
end

--- Classifies a persisted DataStore value relative to a pending or retried operation
--- using the exact same record-state, Rule A, and nil-safe acquisition rules as the
--- UpdateAsync transform builders.
function SessionLockProtocol.ClassifyPersistedStateForOp(
    spec: ClassifyOpSpec,
    persistedValue: unknown
): StateClassificationResult
    local validated = validateOpSpec(spec, 2)

    if persistedValue == nil then
        if validated.opKind == "AcquireOrInit" then
            return makeClassification(
                "NotCommitted_StateUnchanged",
                nil,
                nil,
                "No record exists yet; AcquireOrInit may initialize it."
            )
        end
        return makeClassification(
            "FenceViolation_LockLost",
            nil,
            nil,
            "Persisted record disappeared while session expected ownership."
        )
    end

    -- Pass expectedOwnerUserId = nil so OwnerMismatch is reported distinctly.
    local header = ServerSaveValidator.ValidateRecordHeader(persistedValue, nil)
    local lock = if header.hasSessionLock
            and typeof((persistedValue :: { [unknown]: unknown }).sessionLock) == "table"
        then readValidatedSessionLock(persistedValue)
        else nil
    local lockSessionId = if lock ~= nil and typeof(lock.sessionId) == "string"
        then lock.sessionId
        else nil

    if header.ownerUserId ~= nil and header.ownerUserId ~= validated.ownerUserId then
        return makeClassification(
            "OwnershipMismatch",
            header,
            lockSessionId,
            "Persisted ownerUserId does not match target player UserId."
        )
    end

    if not header.isValid then
        return makeClassification(
            "SchemaUnsupportedOrCorrupt",
            header,
            lockSessionId,
            "Persisted record header failed validation."
        )
    end

    -- Valid Uninitialized records have no active envelope; skip Active schema checks.
    if header.recordState == "Active" then
        local cls = header.schemaClassification
        if cls == nil then
            return makeClassification(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Active record omitted schema classification."
            )
        end
        if cls.status == "FutureSchemaVersion" then
            return makeClassification(
                "FutureSchemaVersion",
                header,
                lockSessionId,
                "Active envelope schemaVersion exceeds supported current version."
            )
        end
        if cls.status == "UnsupportedSchemaVersion" then
            return makeClassification(
                "UnsupportedSchemaVersion",
                header,
                lockSessionId,
                "Active envelope schemaVersion is below minimum supported version."
            )
        end
        if cls.status == "CorruptSchemaVersion" then
            return makeClassification(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Active envelope schemaVersion is corrupt."
            )
        end
    elseif header.recordState ~= "Uninitialized" then
        return makeClassification(
            "SchemaUnsupportedOrCorrupt",
            header,
            lockSessionId,
            "Persisted recordState is invalid."
        )
    end

    -- Rule A: latest committed opId match.
    -- For non-Acquire operations (InitialCommit, Save, Renew, Release), also verify
    -- saveRevision == expectedBaseRevision + 1 (matching VerifyCommittedRecordForOp) so a
    -- matching opId with a mismatched base revision cannot falsely reconcile as committed.
    -- AcquireOrInit semantics remain unchanged (expectedBaseRevision is nil).
    if header.lastWriteOpId == validated.opId then
        if validated.opKind == "Release" then
            if header.hasSessionLock then
                return makeClassification(
                    "SchemaUnsupportedOrCorrupt",
                    header,
                    lockSessionId,
                    "Release opId matches lastWriteOpId, but sessionLock is still present."
                )
            end
            local expectedNextRevision = (validated.expectedBaseRevision :: number) + 1
            if header.saveRevision ~= expectedNextRevision then
                return makeClassification(
                    "RevisionConflict",
                    header,
                    nil,
                    "Release opId matches, but saveRevision ~= expectedBaseRevision + 1."
                )
            end
            return makeClassification(
                "AlreadyCommitted_Reconciled",
                header,
                nil,
                "Release operation already committed with sessionLock cleared."
            )
        end

        if validated.opKind == "InitialCommit" then
            if
                header.recordState ~= "Active"
                or lock == nil
                or lock.sessionId ~= validated.sessionId
            then
                return makeClassification(
                    "SchemaUnsupportedOrCorrupt",
                    header,
                    lockSessionId,
                    "InitialCommit opId matches, but record is not Active and owned by session."
                )
            end
            local expectedNextRevision = (validated.expectedBaseRevision :: number) + 1
            if header.saveRevision ~= expectedNextRevision then
                return makeClassification(
                    "RevisionConflict",
                    header,
                    lock.sessionId,
                    "InitialCommit opId matches, but saveRevision ~= expectedBaseRevision + 1."
                )
            end
            return makeClassification(
                "AlreadyCommitted_Reconciled",
                header,
                lock.sessionId,
                "InitialCommit operation already committed for this session."
            )
        end

        if lock == nil or lock.sessionId ~= validated.sessionId then
            return makeClassification(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Operation opId matches lastWriteOpId, but lock is missing or owned elsewhere."
            )
        end
        if validated.opKind ~= "AcquireOrInit" then
            local expectedNextRevision = (validated.expectedBaseRevision :: number) + 1
            if header.saveRevision ~= expectedNextRevision then
                return makeClassification(
                    "RevisionConflict",
                    header,
                    lock.sessionId,
                    "Operation opId matches, but saveRevision ~= expectedBaseRevision + 1."
                )
            end
        end
        return makeClassification(
            "AlreadyCommitted_Reconciled",
            header,
            lock.sessionId,
            "Operation already committed for this session."
        )
    end

    -- AcquireOrInit: identical nil-safe 4-branch lock decision tree.
    if validated.opKind == "AcquireOrInit" then
        if lock == nil then
            return makeClassification(
                "NotCommitted_StateUnchanged",
                header,
                nil,
                "Existing record is unlocked and eligible for acquisition."
            )
        end
        if lock.sessionId == validated.sessionId then
            local expiryNote = if isTakeoverBlockedByLease(
                    lock,
                    validated.nowUnix,
                    validated.clockSkewAllowanceSeconds
                )
                then "Lease is still active."
                else "Lease has expired; renew/release or mint a new sessionId."
            return makeClassification(
                "SessionAlreadyOwned",
                header,
                lock.sessionId,
                "Same sessionId already owns lock under a different opId. " .. expiryNote
            )
        end
        if
            isTakeoverBlockedByLease(lock, validated.nowUnix, validated.clockSkewAllowanceSeconds)
        then
            return makeClassification(
                "LockedByOtherServer",
                header,
                lock.sessionId,
                "Another session holds an active lease (within skew guard)."
            )
        end
        return makeClassification(
            "NotCommitted_StateUnchanged",
            header,
            lock.sessionId,
            "Foreign lease expired beyond clock-skew guard; eligible for takeover."
        )
    end

    -- Active-session operations (InitialCommit, Save, Renew, Release).
    if lock == nil or lock.sessionId ~= validated.sessionId then
        return makeClassification(
            "FenceViolation_LockLost",
            header,
            lockSessionId,
            "Session no longer owns the persisted lock."
        )
    end
    if header.saveRevision ~= validated.expectedBaseRevision then
        return makeClassification(
            "RevisionConflict",
            header,
            lock.sessionId,
            "Persisted saveRevision does not match expectedBaseRevision."
        )
    end
    return makeClassification(
        "NotCommitted_StateUnchanged",
        header,
        lock.sessionId,
        "Lock and revision still match baseline; operation has not committed."
    )
end

--- Verifies a non-nil UpdateAsync Case 1 return value matches all post-commit
--- invariants for the given operation specification.
function SessionLockProtocol.VerifyCommittedRecordForOp(
    spec: VerifyOpSpec,
    returnedValue: unknown
): CommitVerificationResult
    local validated = validateOpSpec(spec, 2)
    local rawSpec = spec :: { [unknown]: unknown }
    if
        rawSpec.expectActiveEnvelope ~= nil
        and typeof(rawSpec.expectActiveEnvelope) ~= "boolean"
    then
        error("spec.expectActiveEnvelope must be a boolean or nil.", 2)
    end
    local expectActiveEnvelope = rawSpec.expectActiveEnvelope == true

    if returnedValue == nil then
        return makeVerificationFailure(
            "SchemaUnsupportedOrCorrupt",
            nil,
            nil,
            "UpdateAsync returned nil; no committed record to verify."
        )
    end

    local header = ServerSaveValidator.ValidateRecordHeader(returnedValue, nil)
    local lock = if header.hasSessionLock
            and typeof((returnedValue :: { [unknown]: unknown }).sessionLock) == "table"
        then readValidatedSessionLock(returnedValue)
        else nil
    local lockSessionId = if lock ~= nil and typeof(lock.sessionId) == "string"
        then lock.sessionId
        else nil

    if header.ownerUserId ~= nil and header.ownerUserId ~= validated.ownerUserId then
        return makeVerificationFailure(
            "OwnershipMismatch",
            header,
            lockSessionId,
            "Committed record ownerUserId does not match target player UserId."
        )
    end

    if not header.isValid then
        return makeVerificationFailure(
            "SchemaUnsupportedOrCorrupt",
            header,
            lockSessionId,
            "Committed record header failed validation."
        )
    end

    local requireSupportedCurrent = validated.opKind == "InitialCommit"
        or validated.opKind == "Save"
        or (validated.opKind == "Release" and expectActiveEnvelope)

    if requireSupportedCurrent then
        if header.recordState ~= "Active" then
            return makeVerificationFailure(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Expected committed recordState to be Active."
            )
        end
        if
            header.schemaClassification == nil
            or header.schemaClassification.status ~= "SupportedCurrent"
        then
            return makeVerificationFailure(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Expected committed Active envelope to have SupportedCurrent schema."
            )
        end
    else
        if header.recordState == "Active" then
            if not isSupportedExistingActiveSchema(header.schemaClassification) then
                return makeVerificationFailure(
                    "SchemaUnsupportedOrCorrupt",
                    header,
                    lockSessionId,
                    "Committed Active envelope has unsupported/future/corrupt schema."
                )
            end
        elseif header.recordState ~= "Uninitialized" then
            return makeVerificationFailure(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Committed recordState is invalid."
            )
        end
    end

    if header.lastWriteOpId ~= validated.opId then
        return makeVerificationFailure(
            "SchemaUnsupportedOrCorrupt",
            header,
            lockSessionId,
            "Committed record lastWriteOpId does not match operation opId."
        )
    end

    if validated.opKind == "AcquireOrInit" then
        if header.saveRevision == nil or header.saveRevision < 1 then
            return makeVerificationFailure(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Committed AcquireOrInit saveRevision must be >= 1."
            )
        end
    else
        local expectedNextRevision = (validated.expectedBaseRevision :: number) + 1
        if header.saveRevision ~= expectedNextRevision then
            return makeVerificationFailure(
                "RevisionConflict",
                header,
                lockSessionId,
                "Committed saveRevision did not equal expectedBaseRevision + 1."
            )
        end
    end

    if validated.opKind == "Release" then
        if header.hasSessionLock then
            return makeVerificationFailure(
                "SchemaUnsupportedOrCorrupt",
                header,
                lockSessionId,
                "Committed Release must clear sessionLock."
            )
        end
        return {
            isVerified = true,
            recordState = header.recordState,
            saveRevision = header.saveRevision,
            sessionId = nil,
            failureState = nil,
            reason = "Committed Release verified.",
        }
    end

    if lock == nil or lock.sessionId ~= validated.sessionId then
        return makeVerificationFailure(
            "FenceViolation_LockLost",
            header,
            lockSessionId,
            "Committed record sessionLock does not match operation sessionId."
        )
    end

    return {
        isVerified = true,
        recordState = header.recordState,
        saveRevision = header.saveRevision,
        sessionId = lock.sessionId,
        failureState = nil,
        reason = "Committed operation verified.",
    }
end

return table.freeze(SessionLockProtocol)
