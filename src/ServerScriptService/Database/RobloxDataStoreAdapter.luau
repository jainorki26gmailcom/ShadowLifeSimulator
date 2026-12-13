--!strict

--[[
    RobloxDataStoreAdapter
    ----------------------
    SERVER-ONLY production adapter implementing PersistenceTypes.DataStoreAdapter
    over Roblox DataStoreService. Enforces Studio scope isolation, uncached
    reconciliation reads (UseCache = false), Roblox UpdateAsync semantics, key
    metadata translation, and zero internal silent retries.
]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Database = script.Parent
local ServerScriptService = Database.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))

export type RobloxAdapterOptions = {
    storeName: string?,
    scopeName: string?,
}

local RobloxDataStoreAdapter = {}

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

local function translateKeyMetadata(
    keyInfo: DataStoreKeyInfo?
): PersistenceTypes.DataStoreKeyMetadata?
    if keyInfo == nil then
        return nil
    end

    return {
        version = keyInfo.Version,
        createdTime = keyInfo.CreatedTime,
        updatedTime = keyInfo.UpdatedTime,
    }
end

--- Constructs a frozen PersistenceTypes.DataStoreAdapter backed by DataStoreService.
function RobloxDataStoreAdapter.new(
    options: RobloxAdapterOptions?
): PersistenceTypes.DataStoreAdapter
    assert(RunService:IsServer(), "RobloxDataStoreAdapter can only be constructed on the server.")
    assert(
        PersistenceConfig.ALLOW_STUDIO_MOCK_FALLBACK == false,
        "ALLOW_STUDIO_MOCK_FALLBACK must remain false for RobloxDataStoreAdapter."
    )

    local isStudio = RunService:IsStudio()

    local rawStoreName = PersistenceConfig.STORE_NAME
    if options ~= nil and options.storeName ~= nil then
        rawStoreName = options.storeName
    end

    local rawScopeName = PersistenceConfig.PRODUCTION_SCOPE
    if isStudio then
        rawScopeName = PersistenceConfig.STUDIO_ISOLATED_SCOPE
    end
    if options ~= nil and options.scopeName ~= nil then
        rawScopeName = options.scopeName
    end

    local storeName = validateStoreIdentifier(rawStoreName, "storeName")
    local scopeName = validateStoreIdentifier(rawScopeName, "scopeName")

    if isStudio and scopeName == PersistenceConfig.PRODUCTION_SCOPE then
        error(
            "RobloxDataStoreAdapter refuses production DataStore scope while running in Studio.",
            2
        )
    end

    local store = DataStoreService:GetDataStore(storeName, scopeName)
    assert(store ~= nil, "DataStoreService:GetDataStore returned nil.")

    local uncachedGetOptions = Instance.new("DataStoreGetOptions")
    uncachedGetOptions.UseCache = false

    local function getStoreName(): string
        return storeName
    end

    local function getScopeName(): string
        return scopeName
    end

    local function isMockMode(): boolean
        return false
    end

    local function getRequestBudgetForRequestType(requestType: Enum.DataStoreRequestType): number
        local ok, budgetOrErr = pcall(function(): number
            return DataStoreService:GetRequestBudgetForRequestType(requestType)
        end)
        if not ok or typeof(budgetOrErr) ~= "number" then
            return 0
        end
        return budgetOrErr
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

        local ok, valueOrErr, rawKeyInfo = pcall(function(): (unknown, DataStoreKeyInfo?)
            return store:GetAsync(key, uncachedGetOptions)
        end)
        if not ok then
            return false, nil, nil, formatErrorMessage(valueOrErr)
        end

        return true, valueOrErr, translateKeyMetadata(rawKeyInfo), nil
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

        local function wrappedTransform(
            existingValue: unknown,
            callbackKeyInfo: DataStoreKeyInfo?
        ): unknown
            local translatedMeta = translateKeyMetadata(callbackKeyInfo)
            local nextValue = transform(existingValue, translatedMeta)
            return nextValue
        end

        local ok, valueOrErr, rawKeyInfo = pcall(function(): (unknown, DataStoreKeyInfo?)
            return store:UpdateAsync(key, wrappedTransform)
        end)
        if not ok then
            return false, nil, nil, formatErrorMessage(valueOrErr)
        end

        -- Preserve `success == true, value == nil` when `transform` returns nil to cancel.
        return true, valueOrErr, translateKeyMetadata(rawKeyInfo), nil
    end

    local adapter: PersistenceTypes.DataStoreAdapter = {
        GetStoreName = getStoreName,
        GetScopeName = getScopeName,
        IsMockMode = isMockMode,
        GetRequestBudgetForRequestType = getRequestBudgetForRequestType,
        GetAsyncUncached = getAsyncUncached,
        UpdateAsync = updateAsync,
    }

    return table.freeze(adapter)
end

return table.freeze(RobloxDataStoreAdapter)
