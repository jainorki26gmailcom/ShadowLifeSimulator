--!strict

--[[
    PersistenceTypes
    ----------------
    SERVER-ONLY contracts for DataStore storage wrappers, atomic new-player
    initialization records, session leases, per-user ordered operation queues,
    5-case UpdateAsync outcome reconciliation, runtime payload diagnostics, and
    injected DataStore adapters. Never replicate to clients.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")

local CommonTypes = require(Types:WaitForChild("CommonTypes"))

local ServerScriptService = script.Parent.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

export type SessionId = string
export type WriteOperationId = string
export type StorageKey = string

export type RecordState = "Uninitialized" | "Active"

export type SaveMetadata = {
    ownerUserId: number,
    createdAtUnix: number,
    updatedAtUnix: number,
    saveRevision: number,
    lastWriteOpId: WriteOperationId,
    lastSavedPlaceVersion: number,
}

export type SessionLockRecord = {
    sessionId: SessionId,
    serverJobId: string,
    acquiredAtUnix: number,
    heartbeatAtUnix: number,
    expiresAtUnix: number,
}

-- Domain counts only; payload byte measurements live strictly in RuntimePayloadMetrics.
export type IntegrityCounters = {
    activeCharacterCount: number,
    householdCount: number,
    legacyCount: number,
    archivedAncestorCount: number,
}

export type StoredPlayerRecord = {
    recordState: RecordState,
    meta: SaveMetadata,
    sessionLock: SessionLockRecord?,
    integrityCounters: IntegrityCounters?,
    envelope: ServerCharacterTypes.ServerSaveEnvelope?,
}

export type OperationKind = "AcquireOrInit" | "InitialCommit" | "Save" | "Renew" | "Release"

export type SaveReason =
    | "JoinAcquire"
    | "InitialCharacterCommit"
    | "Milestone"
    | "PeriodicAutosave"
    | "IdleHeartbeatRenewal"
    | "PlayerDeparture"
    | "ServerShutdown"
    | "CancelledLoadRelease"

export type SaveUrgency = "Background" | "Normal" | "Urgent"

export type WriteOutcome =
    | "ConfirmedCommit"
    | "AlreadyCommitted_Reconciled"
    | "NotCommitted_StateUnchanged"
    | "LockedByOtherServer"
    | "FenceViolation_LockLost"
    | "RevisionConflict"
    | "SchemaUnsupportedOrCorrupt"
    | "PayloadTooLarge"
    | "AmbiguousUnconfirmed"

export type PayloadThresholdStatus = "Ok" | "Warning" | "Critical" | "OverHardLimit"

-- Conservative uncompressed JSON diagnostic metrics; never persisted in StoredPlayerRecord.
export type RuntimePayloadMetrics = {
    encodedJsonBytes: number,
    thresholdStatus: PayloadThresholdStatus,
    measuredAtMonotonic: number,
}

export type SessionLifecycleState =
    | "Loading"
    | "UninitializedActive"
    | "ActiveLoaded"
    | "Releasing"
    | "Released"
    | "FencedReadOnly"
    | "FailedClosed"

export type LoadStatus =
    | "NewPlayerReady"
    | "LoadedActive"
    | "SessionLocked"
    | "CorruptData"
    | "FutureSchemaVersion"
    | "UnsupportedSchemaVersion"
    | "CancelledDisconnect"
    | "TransientFailure"
    | "PermissionDenied"

export type DataStoreKeyMetadata = {
    version: string?,
    createdTime: number?,
    updatedTime: number?,
}

export type UpdateTransformCallback = (
    existingValue: unknown,
    keyMetadata: DataStoreKeyMetadata?
) -> unknown

export type DataStoreAdapter = {
    GetStoreName: () -> string,
    GetScopeName: () -> string,
    IsMockMode: () -> boolean,
    GetRequestBudgetForRequestType: (requestType: Enum.DataStoreRequestType) -> number,
    GetAsyncUncached: (key: StorageKey) -> (boolean, unknown, DataStoreKeyMetadata?, string?),
    UpdateAsync: (
        key: StorageKey,
        transform: UpdateTransformCallback
    ) -> (boolean, unknown, DataStoreKeyMetadata?, string?),
}

export type LoadResult = {
    success: boolean,
    status: LoadStatus,
    sessionId: SessionId?,
    recordState: RecordState?,
    envelope: ServerCharacterTypes.ServerSaveEnvelope?,
    saveRevision: number?,
    wasMigrated: boolean,
    wasCrashRecovery: boolean,
    runtimeMetrics: RuntimePayloadMetrics?,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string?,
}

export type SaveResult = {
    success: boolean,
    outcome: WriteOutcome,
    operationKind: OperationKind,
    operationId: WriteOperationId,
    committedRevision: number?,
    runtimeMetrics: RuntimePayloadMetrics?,
    attempts: number,
    errorMessage: string?,
}

export type FenceEvent = {
    userId: number,
    sessionId: SessionId,
    reason: string,
    detectedAtMonotonic: number,
}

export type SessionDiagnostics = {
    userId: number,
    sessionId: SessionId,
    lifecycleState: SessionLifecycleState,
    lastConfirmedRevision: number,
    lastConfirmedRequestStartMonotonic: number,
    localLeaseSafeUntilMonotonic: number,
    isDirty: boolean,
    lastRuntimeMetrics: RuntimePayloadMetrics?,
}

return table.freeze({})
