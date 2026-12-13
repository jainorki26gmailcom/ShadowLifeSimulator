--!strict

--[[
    StorageKeyUtility
    -----------------
    SERVER-ONLY DataStore key construction and validation helpers. Enforces the
    configured player key prefix, finite positive integer UserIds, and
    Roblox's 50-character DataStore key limit.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")

local ValidationUtility = require(Utilities:WaitForChild("ValidationUtility"))

local Database = script.Parent
local ServerScriptService = Database.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))

local POSITIVE_CANONICAL_DIGITS_PATTERN = "^[1-9][0-9]*$"
local MAX_SAFE_INTEGER = 9007199254740991
local MAX_SAFE_INTEGER_DIGITS = "9007199254740991"
local MAX_SAFE_INTEGER_DIGIT_LENGTH = #MAX_SAFE_INTEGER_DIGITS
local SAFE_INTEGER_RANGE_ERROR =
    "UserId exceeds maximum exact safe integer range (<= 9007199254740991)."

local StorageKeyUtility = {}
StorageKeyUtility.MAX_SAFE_INTEGER = MAX_SAFE_INTEGER

local function isCanonicalDigitsWithinSafeInteger(digits: string): boolean
    if #digits < MAX_SAFE_INTEGER_DIGIT_LENGTH then
        return true
    end
    if #digits > MAX_SAFE_INTEGER_DIGIT_LENGTH then
        return false
    end
    return digits <= MAX_SAFE_INTEGER_DIGITS
end

--- Returns the configured player DataStore key prefix.
function StorageKeyUtility.GetPrefix(): string
    return PersistenceConfig.KEY_PREFIX
end

--- Returns the configured maximum DataStore key length in characters.
function StorageKeyUtility.GetMaxKeyLength(): number
    return PersistenceConfig.MAX_DATASTORE_KEY_LENGTH
end

--- Validates a raw DataStore key string against Roblox's non-empty <= 50-char limit.
function StorageKeyUtility.ValidateRawKey(key: unknown): (boolean, string?)
    if typeof(key) ~= "string" then
        return false, "DataStore key must be a string."
    end
    if #key == 0 then
        return false, "DataStore key cannot be empty."
    end
    if #key > PersistenceConfig.MAX_DATASTORE_KEY_LENGTH then
        local msg = string.format(
            "DataStore key length (%d) exceeds %d-character limit.",
            #key,
            PersistenceConfig.MAX_DATASTORE_KEY_LENGTH
        )
        return false, msg
    end
    return true, nil
end

--- Validates that `userId` is a finite positive integer whose key fits within 50 chars.
function StorageKeyUtility.ValidateUserId(userId: unknown): (boolean, string?)
    if not ValidationUtility.IsFiniteNumber(userId) then
        return false, "UserId must be a finite number."
    end

    local numericUserId = userId :: number
    if math.floor(numericUserId) ~= numericUserId then
        return false, "UserId must be an integer."
    end
    if numericUserId < 1 then
        return false, "UserId must be a positive integer (>= 1)."
    end
    if numericUserId > MAX_SAFE_INTEGER then
        return false, SAFE_INTEGER_RANGE_ERROR
    end

    local digits = string.format("%.0f", numericUserId)
    if string.match(digits, POSITIVE_CANONICAL_DIGITS_PATTERN) == nil then
        return false, "UserId cannot be formatted as canonical positive digits."
    end
    if not isCanonicalDigitsWithinSafeInteger(digits) then
        return false, SAFE_INTEGER_RANGE_ERROR
    end

    local totalLength = #PersistenceConfig.KEY_PREFIX + #digits
    if totalLength > PersistenceConfig.MAX_DATASTORE_KEY_LENGTH then
        local msg = string.format(
            "Formatted player key length (%d) exceeds %d-character limit.",
            totalLength,
            PersistenceConfig.MAX_DATASTORE_KEY_LENGTH
        )
        return false, msg
    end

    return true, nil
end

--- Returns true iff `userId` passes ValidateUserId.
function StorageKeyUtility.IsValidUserId(userId: unknown): boolean
    local isValid = StorageKeyUtility.ValidateUserId(userId)
    return isValid
end

--- Builds the canonical player DataStore key, throwing a clear error on invalid input.
function StorageKeyUtility.BuildPlayerKey(userId: number): PersistenceTypes.StorageKey
    local isValid, errMessage = StorageKeyUtility.ValidateUserId(userId)
    if not isValid then
        error(errMessage or "Invalid UserId.", 2)
    end

    local digits = string.format("%.0f", userId)
    local key = PersistenceConfig.KEY_PREFIX .. digits
    local isKeyValid, keyErr = StorageKeyUtility.ValidateRawKey(key)
    if not isKeyValid then
        error(keyErr or "Generated DataStore key is invalid.", 2)
    end

    return key
end

--- Validates that `key` is a canonical player save key with prefix, positive integer
--- UserId suffix (no leading zeros), and total length <= 50 characters.
function StorageKeyUtility.ValidatePlayerKey(key: unknown): (boolean, string?)
    local isRawValid, rawErr = StorageKeyUtility.ValidateRawKey(key)
    if not isRawValid then
        return false, rawErr
    end

    local keyStr = key :: string
    local prefix = PersistenceConfig.KEY_PREFIX
    if #keyStr <= #prefix or string.sub(keyStr, 1, #prefix) ~= prefix then
        return false, "Player DataStore key must start with configured prefix: " .. prefix
    end

    local suffix = string.sub(keyStr, #prefix + 1)
    if string.match(suffix, POSITIVE_CANONICAL_DIGITS_PATTERN) == nil then
        return false, "Player DataStore key suffix must be canonical positive integer digits."
    end
    if not isCanonicalDigitsWithinSafeInteger(suffix) then
        return false, SAFE_INTEGER_RANGE_ERROR
    end

    local parsedUserId = tonumber(suffix)
    local isUserIdValid, userIdErr = StorageKeyUtility.ValidateUserId(parsedUserId)
    if not isUserIdValid then
        return false, userIdErr
    end

    return true, nil
end

--- Returns true iff `key` is a valid canonical player DataStore key.
function StorageKeyUtility.IsValidPlayerKey(key: unknown): boolean
    local isValid = StorageKeyUtility.ValidatePlayerKey(key)
    return isValid
end

--- Parses and returns the positive integer UserId from a valid player DataStore key,
--- returning nil for malformed input.
function StorageKeyUtility.ParseUserIdFromKey(key: unknown): number?
    local isValid = StorageKeyUtility.ValidatePlayerKey(key)
    if not isValid then
        return nil
    end

    local keyStr = key :: string
    local suffix = string.sub(keyStr, #PersistenceConfig.KEY_PREFIX + 1)
    local parsedUserId = tonumber(suffix)
    if parsedUserId == nil then
        return nil
    end
    return parsedUserId
end

return table.freeze(StorageKeyUtility)
