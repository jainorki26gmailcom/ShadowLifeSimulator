--!strict

--[[
    MockDataStoreAdapter
    --------------------
    SERVER-ONLY deterministic in-memory test double implementing
    PersistenceTypes.DataStoreAdapter without touching Roblox DataStoreService.
    Enforces table isolation via cycle-rejecting deep copies, DataStore
    serializability checks, UpdateAsync nil-cancellation, CAS contention
    simulation, and separate test-only failure/budget/clock controls.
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
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))

local DEFAULT_INITIAL_TIME_SECONDS = 1700000000
local DEFAULT_MOCK_SCOPE = "mock"
local DEFAULT_REQUEST_BUDGET = 1000

export type MockAdapterOptions = {
    storeName: string?,
    scopeName: string?,
    initialTimeSeconds: number?,
    initialReadBudget: number?,
    initialWriteBudget: number?,
    enforceRequestBudgets: boolean?,
}

export type MockOperationName = "GetAsyncUncached" | "UpdateAsync"
export type InjectedFailureTarget = "Any" | MockOperationName
export type FailureTiming = "BeforeCommit" | "AfterCommit"

export type InjectedFailureSpec = {
    operation: InjectedFailureTarget?,
    key: PersistenceTypes.StorageKey?,
    timing: FailureTiming?,
    errorMessage: string?,
}

export type MockRawEntry = {
    value: unknown,
    metadata: PersistenceTypes.DataStoreKeyMetadata,
}

export type MockOperationRecord = {
    operation: MockOperationName,
    key: PersistenceTypes.StorageKey,
    success: boolean,
    committed: boolean,
    errorMessage: string?,
    timestampSeconds: number,
}

export type MockDataStoreControls = {
    SetTimeSeconds: (unixSeconds: number) -> (),
    AdvanceTimeSeconds: (deltaSeconds: number) -> (),
    GetTimeSeconds: () -> number,
    SetRequestBudget: (requestType: Enum.DataStoreRequestType, budget: number) -> (),
    SetEnforceRequestBudgets: (enabled: boolean) -> (),
    QueueFailure: (spec: InjectedFailureSpec) -> (),
    SetPersistentFailure: (spec: InjectedFailureSpec?) -> (),
    ClearFailures: () -> (),
    QueueUpdateCasRetries: (
        key: PersistenceTypes.StorageKey,
        extraAttempts: number,
        betweenAttemptsCallback: ((attemptIndex: number) -> ())?
    ) -> (),
    SeedEntry: (
        key: PersistenceTypes.StorageKey,
        value: unknown,
        metadata: PersistenceTypes.DataStoreKeyMetadata?
    ) -> (),
    PeekEntry: (key: PersistenceTypes.StorageKey) -> MockRawEntry?,
    DeleteEntry: (key: PersistenceTypes.StorageKey) -> (),
    GetOperationHistory: () -> { MockOperationRecord },
    ClearOperationHistory: () -> (),
    Reset: () -> (),
}

type StoredMockEntry = {
    value: unknown,
    metadata: PersistenceTypes.DataStoreKeyMetadata,
}

type CasRetryEntry = {
    extraAttempts: number,
    betweenAttemptsCallback: ((attemptIndex: number) -> ())?,
}

local MockDataStoreAdapter = {}

local function formatErrorMessage(err: unknown): string
    if typeof(err) == "string" and #err > 0 then
        return err
    end
    return tostring(err)
end

local function validateStoreIdentifier(value: unknown, label: string): string
    if typeof(value) ~= "string" then
        error(label .. " must be a string.", 3)
    end
    if #value == 0 or #value > PersistenceConfig.MAX_DATASTORE_KEY_LENGTH then
        local msg = string.format(
            "%s length must be 1-%d characters.",
            label,
            PersistenceConfig.MAX_DATASTORE_KEY_LENGTH
        )
        error(msg, 3)
    end
    return value
end

local function validateNonNegativeInteger(value: unknown, label: string): number
    assert(ValidationUtility.IsFiniteNumber(value), label .. " must be a finite number.")
    local num = value :: number
    assert(math.floor(num) == num and num >= 0, label .. " must be a non-negative integer.")
    return num
end

local function copyMetadata(
    meta: PersistenceTypes.DataStoreKeyMetadata
): PersistenceTypes.DataStoreKeyMetadata
    return {
        version = meta.version,
        createdTime = meta.createdTime,
        updatedTime = meta.updatedTime,
    }
end

local function copyFailureSpec(spec: InjectedFailureSpec): InjectedFailureSpec
    return {
        operation = spec.operation,
        key = spec.key,
        timing = spec.timing,
        errorMessage = spec.errorMessage,
    }
end

local function doesFailureMatch(
    spec: InjectedFailureSpec,
    operation: MockOperationName,
    key: PersistenceTypes.StorageKey
): boolean
    if spec.operation ~= nil and spec.operation ~= "Any" and spec.operation ~= operation then
        return false
    end
    if spec.key ~= nil and spec.key ~= key then
        return false
    end
    return true
end

--- Constructs an isolated mock DataStoreAdapter and a separate MockDataStoreControls handle.
function MockDataStoreAdapter.new(
    options: MockAdapterOptions?
): (PersistenceTypes.DataStoreAdapter, MockDataStoreControls)
    local rawStoreName = PersistenceConfig.STORE_NAME
    if options ~= nil and options.storeName ~= nil then
        rawStoreName = options.storeName
    end

    local rawScopeName = DEFAULT_MOCK_SCOPE
    if options ~= nil and options.scopeName ~= nil then
        rawScopeName = options.scopeName
    end

    local storeName = validateStoreIdentifier(rawStoreName, "storeName")
    local scopeName = validateStoreIdentifier(rawScopeName, "scopeName")

    local initialTimeSeconds = DEFAULT_INITIAL_TIME_SECONDS
    if options ~= nil and options.initialTimeSeconds ~= nil then
        assert(
            ValidationUtility.IsFiniteNumber(options.initialTimeSeconds)
                and (options.initialTimeSeconds :: number) >= 0,
            "initialTimeSeconds must be a finite non-negative number."
        )
        initialTimeSeconds = options.initialTimeSeconds :: number
    end

    local initialReadBudget = DEFAULT_REQUEST_BUDGET
    if options ~= nil and options.initialReadBudget ~= nil then
        initialReadBudget =
            validateNonNegativeInteger(options.initialReadBudget, "initialReadBudget")
    end

    local initialWriteBudget = DEFAULT_REQUEST_BUDGET
    if options ~= nil and options.initialWriteBudget ~= nil then
        initialWriteBudget =
            validateNonNegativeInteger(options.initialWriteBudget, "initialWriteBudget")
    end

    local initialEnforceBudgets = false
    if options ~= nil and options.enforceRequestBudgets ~= nil then
        assert(
            typeof(options.enforceRequestBudgets) == "boolean",
            "enforceRequestBudgets must be a boolean."
        )
        initialEnforceBudgets = options.enforceRequestBudgets
    end

    local entries: { [PersistenceTypes.StorageKey]: StoredMockEntry } = {}
    local budgets: { [Enum.DataStoreRequestType]: number } = {}
    local queuedFailures: { InjectedFailureSpec } = {}
    local persistentFailure: InjectedFailureSpec? = nil
    local queuedCasRetriesByKey: { [PersistenceTypes.StorageKey]: { CasRetryEntry } } = {}
    local operationHistory: { MockOperationRecord } = {}

    local currentTimeSeconds = initialTimeSeconds
    local enforceRequestBudgets = initialEnforceBudgets
    local versionCounter = 0

    local function initializeBudgets()
        table.clear(budgets)
        budgets[Enum.DataStoreRequestType.StandardRead] = initialReadBudget
        budgets[Enum.DataStoreRequestType.StandardWrite] = initialWriteBudget
    end

    initializeBudgets()

    local function recordOperation(
        operation: MockOperationName,
        key: PersistenceTypes.StorageKey,
        success: boolean,
        committed: boolean,
        errorMessage: string?
    )
        table.insert(operationHistory, {
            operation = operation,
            key = key,
            success = success,
            committed = committed,
            errorMessage = errorMessage,
            timestampSeconds = currentTimeSeconds,
        })
    end

    local function popMatchingFailure(
        operation: MockOperationName,
        key: PersistenceTypes.StorageKey
    ): InjectedFailureSpec?
        for index, spec in queuedFailures do
            if doesFailureMatch(spec, operation, key) then
                table.remove(queuedFailures, index)
                return spec
            end
        end
        if persistentFailure ~= nil and doesFailureMatch(persistentFailure, operation, key) then
            return persistentFailure
        end
        return nil
    end

    local function popCasRetryEntry(key: PersistenceTypes.StorageKey): CasRetryEntry?
        local queue = queuedCasRetriesByKey[key]
        if queue == nil or #queue == 0 then
            return nil
        end
        local nextSpec = table.remove(queue, 1)
        if #queue == 0 then
            queuedCasRetriesByKey[key] = nil
        end
        return nextSpec
    end

    local function buildNextMetadata(
        existingEntry: StoredMockEntry?
    ): PersistenceTypes.DataStoreKeyMetadata
        versionCounter += 1
        local nowMillis = math.floor(currentTimeSeconds * 1000)
        local createdMillis = nowMillis
        if existingEntry ~= nil and existingEntry.metadata.createdTime ~= nil then
            createdMillis = existingEntry.metadata.createdTime
        end
        return {
            version = string.format("%08d", versionCounter),
            createdTime = createdMillis,
            updatedTime = nowMillis,
        }
    end

    local function getStoreName(): string
        return storeName
    end

    local function getScopeName(): string
        return scopeName
    end

    local function isMockMode(): boolean
        return true
    end

    local function getRequestBudgetForRequestType(requestType: Enum.DataStoreRequestType): number
        local amount = budgets[requestType]
        if amount == nil then
            return 0
        end
        return amount
    end

    local function getAsyncUncached(key: PersistenceTypes.StorageKey): (
        boolean,
        unknown,
        PersistenceTypes.DataStoreKeyMetadata?,
        string?
    )
        local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
        if not isKeyValid then
            return false, nil, nil, keyErr
        end

        local readBudget = budgets[Enum.DataStoreRequestType.StandardRead] or 0
        if enforceRequestBudgets and readBudget < 1 then
            local budgetErr = "304: Mock StandardRead request budget exhausted."
            recordOperation("GetAsyncUncached", key, false, false, budgetErr)
            return false, nil, nil, budgetErr
        end
        budgets[Enum.DataStoreRequestType.StandardRead] = math.max(0, readBudget - 1)

        local injectedFailure = popMatchingFailure("GetAsyncUncached", key)
        if injectedFailure ~= nil then
            local injectedErr = injectedFailure.errorMessage or "MockDataStore injected failure."
            recordOperation("GetAsyncUncached", key, false, false, injectedErr)
            return false, nil, nil, injectedErr
        end

        local entry = entries[key]
        if entry == nil then
            recordOperation("GetAsyncUncached", key, true, false, nil)
            return true, nil, nil, nil
        end

        local valueClone = DeepCopyUtility.DeepCopy(entry.value)
        local metaClone = copyMetadata(entry.metadata)
        recordOperation("GetAsyncUncached", key, true, false, nil)
        return true, valueClone, metaClone, nil
    end

    local function updateAsync(
        key: PersistenceTypes.StorageKey,
        transform: PersistenceTypes.UpdateTransformCallback
    ): (boolean, unknown, PersistenceTypes.DataStoreKeyMetadata?, string?)
        local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
        if not isKeyValid then
            return false, nil, nil, keyErr
        end
        if typeof(transform) ~= "function" then
            return false, nil, nil, "UpdateAsync transform callback must be a function."
        end

        local readBudget = budgets[Enum.DataStoreRequestType.StandardRead] or 0
        local writeBudget = budgets[Enum.DataStoreRequestType.StandardWrite] or 0
        if enforceRequestBudgets and (readBudget < 1 or writeBudget < 1) then
            local budgetErr = "304: Mock StandardRead/StandardWrite request budget exhausted."
            recordOperation("UpdateAsync", key, false, false, budgetErr)
            return false, nil, nil, budgetErr
        end
        budgets[Enum.DataStoreRequestType.StandardRead] = math.max(0, readBudget - 1)
        budgets[Enum.DataStoreRequestType.StandardWrite] = math.max(0, writeBudget - 1)

        local injectedFailure = popMatchingFailure("UpdateAsync", key)
        if injectedFailure ~= nil and injectedFailure.timing ~= "AfterCommit" then
            local injectedErr = injectedFailure.errorMessage or "MockDataStore injected failure."
            recordOperation("UpdateAsync", key, false, false, injectedErr)
            return false, nil, nil, injectedErr
        end

        local casSpec = popCasRetryEntry(key)
        local extraAttempts = if casSpec ~= nil then casSpec.extraAttempts else 0
        local totalAttempts = 1 + extraAttempts

        for attemptIndex = 1, totalAttempts do
            local existingEntry = entries[key]
            local existingCopy: unknown = nil
            local metadataCopy: PersistenceTypes.DataStoreKeyMetadata? = nil
            if existingEntry ~= nil then
                existingCopy = DeepCopyUtility.DeepCopy(existingEntry.value)
                metadataCopy = copyMetadata(existingEntry.metadata)
            end

            local callOk, transformResult = pcall(function(): unknown
                return transform(existingCopy, metadataCopy)
            end)
            if not callOk then
                local callErr = formatErrorMessage(transformResult)
                recordOperation("UpdateAsync", key, false, false, callErr)
                return false, nil, nil, callErr
            end

            if transformResult == nil then
                if injectedFailure ~= nil then
                    local injectedErr = injectedFailure.errorMessage
                        or "MockDataStore injected failure."
                    recordOperation("UpdateAsync", key, false, false, injectedErr)
                    return false, nil, nil, injectedErr
                end
                recordOperation("UpdateAsync", key, true, false, nil)
                return true, nil, nil, nil
            end

            local isSerializable, serializeErr =
                ValidationUtility.AssertDataStoreSerializable(transformResult)
            if not isSerializable then
                local badDataErr = serializeErr or "UpdateAsync returned unserializable data."
                recordOperation("UpdateAsync", key, false, false, badDataErr)
                return false, nil, nil, badDataErr
            end

            if attemptIndex < totalAttempts then
                if casSpec ~= nil and casSpec.betweenAttemptsCallback ~= nil then
                    casSpec.betweenAttemptsCallback(attemptIndex)
                end
            else
                local storedClone = DeepCopyUtility.DeepCopy(transformResult)
                local nextMeta = buildNextMetadata(existingEntry)
                entries[key] = {
                    value = storedClone,
                    metadata = nextMeta,
                }

                if injectedFailure ~= nil then
                    local injectedErr = injectedFailure.errorMessage
                        or "MockDataStore injected failure."
                    recordOperation("UpdateAsync", key, false, true, injectedErr)
                    return false, nil, nil, injectedErr
                end

                recordOperation("UpdateAsync", key, true, true, nil)
                return true, DeepCopyUtility.DeepCopy(storedClone), copyMetadata(nextMeta), nil
            end
        end

        recordOperation("UpdateAsync", key, false, false, "Unexpected UpdateAsync state.")
        return false, nil, nil, "Unexpected UpdateAsync state."
    end

    local adapter: PersistenceTypes.DataStoreAdapter = {
        GetStoreName = getStoreName,
        GetScopeName = getScopeName,
        IsMockMode = isMockMode,
        GetRequestBudgetForRequestType = getRequestBudgetForRequestType,
        GetAsyncUncached = getAsyncUncached,
        UpdateAsync = updateAsync,
    }

    local controls: MockDataStoreControls = {
        SetTimeSeconds = function(unixSeconds: number)
            assert(
                ValidationUtility.IsFiniteNumber(unixSeconds) and unixSeconds >= 0,
                "unixSeconds must be a finite non-negative number."
            )
            currentTimeSeconds = unixSeconds
        end,

        AdvanceTimeSeconds = function(deltaSeconds: number)
            assert(
                ValidationUtility.IsFiniteNumber(deltaSeconds) and deltaSeconds >= 0,
                "deltaSeconds must be a finite non-negative number."
            )
            currentTimeSeconds += deltaSeconds
        end,

        GetTimeSeconds = function(): number
            return currentTimeSeconds
        end,

        SetRequestBudget = function(requestType: Enum.DataStoreRequestType, budget: number)
            assert(
                typeof(requestType) == "EnumItem",
                "requestType must be an Enum.DataStoreRequestType item."
            )
            budgets[requestType] = validateNonNegativeInteger(budget, "budget")
        end,

        SetEnforceRequestBudgets = function(enabled: boolean)
            assert(typeof(enabled) == "boolean", "enabled must be a boolean.")
            enforceRequestBudgets = enabled
        end,

        QueueFailure = function(spec: InjectedFailureSpec)
            assert(typeof(spec) == "table", "Failure spec must be a table.")
            if spec.key ~= nil then
                local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(spec.key)
                assert(isKeyValid, keyErr or "Invalid failure spec key.")
            end
            table.insert(queuedFailures, copyFailureSpec(spec))
        end,

        SetPersistentFailure = function(spec: InjectedFailureSpec?)
            if spec == nil then
                persistentFailure = nil
                return
            end
            assert(typeof(spec) == "table", "Persistent failure spec must be a table.")
            if spec.key ~= nil then
                local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(spec.key)
                assert(isKeyValid, keyErr or "Invalid persistent failure spec key.")
            end
            persistentFailure = copyFailureSpec(spec)
        end,

        ClearFailures = function()
            table.clear(queuedFailures)
            persistentFailure = nil
        end,

        QueueUpdateCasRetries = function(
            key: PersistenceTypes.StorageKey,
            extraAttempts: number,
            betweenAttemptsCallback: ((attemptIndex: number) -> ())?
        )
            local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
            assert(isKeyValid, keyErr or "Invalid key for CAS retry simulation.")
            local retryCount = validateNonNegativeInteger(extraAttempts, "extraAttempts")
            if betweenAttemptsCallback ~= nil then
                assert(
                    typeof(betweenAttemptsCallback) == "function",
                    "betweenAttemptsCallback must be a function."
                )
            end

            local queue = queuedCasRetriesByKey[key]
            if queue == nil then
                queue = {}
                queuedCasRetriesByKey[key] = queue
            end
            table.insert(queue, {
                extraAttempts = retryCount,
                betweenAttemptsCallback = betweenAttemptsCallback,
            })
        end,

        SeedEntry = function(
            key: PersistenceTypes.StorageKey,
            value: unknown,
            metadata: PersistenceTypes.DataStoreKeyMetadata?
        )
            local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
            assert(isKeyValid, keyErr or "Invalid key for SeedEntry.")
            assert(value ~= nil, "SeedEntry value cannot be nil; use DeleteEntry to remove a key.")

            local isSerializable, serializeErr =
                ValidationUtility.AssertDataStoreSerializable(value)
            assert(
                isSerializable,
                serializeErr or "SeedEntry value must be DataStore-serializable."
            )

            local storedMeta: PersistenceTypes.DataStoreKeyMetadata
            if metadata ~= nil then
                assert(typeof(metadata) == "table", "SeedEntry metadata must be a table.")
                assert(
                    metadata.version == nil or typeof(metadata.version) == "string",
                    "SeedEntry metadata.version must be a string."
                )
                assert(
                    metadata.createdTime == nil
                        or ValidationUtility.IsFiniteNumber(metadata.createdTime),
                    "SeedEntry metadata.createdTime must be a finite number."
                )
                assert(
                    metadata.updatedTime == nil
                        or ValidationUtility.IsFiniteNumber(metadata.updatedTime),
                    "SeedEntry metadata.updatedTime must be a finite number."
                )
                storedMeta = copyMetadata(metadata)
                if storedMeta.version == nil then
                    versionCounter += 1
                    storedMeta.version = string.format("%08d", versionCounter)
                end
                local nowMillis = math.floor(currentTimeSeconds * 1000)
                if storedMeta.createdTime == nil then
                    storedMeta.createdTime = nowMillis
                end
                if storedMeta.updatedTime == nil then
                    storedMeta.updatedTime = storedMeta.createdTime
                end
            else
                storedMeta = buildNextMetadata(entries[key])
            end

            entries[key] = {
                value = DeepCopyUtility.DeepCopy(value),
                metadata = storedMeta,
            }
        end,

        PeekEntry = function(key: PersistenceTypes.StorageKey): MockRawEntry?
            local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
            assert(isKeyValid, keyErr or "Invalid key for PeekEntry.")
            local entry = entries[key]
            if entry == nil then
                return nil
            end
            return {
                value = DeepCopyUtility.DeepCopy(entry.value),
                metadata = copyMetadata(entry.metadata),
            }
        end,

        DeleteEntry = function(key: PersistenceTypes.StorageKey)
            local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
            assert(isKeyValid, keyErr or "Invalid key for DeleteEntry.")
            entries[key] = nil
        end,

        GetOperationHistory = function(): { MockOperationRecord }
            return DeepCopyUtility.DeepCopy(operationHistory)
        end,

        ClearOperationHistory = function()
            table.clear(operationHistory)
        end,

        Reset = function()
            table.clear(entries)
            table.clear(queuedFailures)
            persistentFailure = nil
            table.clear(queuedCasRetriesByKey)
            table.clear(operationHistory)
            currentTimeSeconds = initialTimeSeconds
            enforceRequestBudgets = initialEnforceBudgets
            versionCounter = 0
            initializeBudgets()
        end,
    }

    return table.freeze(adapter), table.freeze(controls)
end

return table.freeze(MockDataStoreAdapter)
