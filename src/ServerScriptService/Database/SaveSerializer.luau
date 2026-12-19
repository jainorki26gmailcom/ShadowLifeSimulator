--!strict

--[[
    SaveSerializer
    --------------
    SERVER-ONLY pre-persistence safety scanning, mutation-isolated snapshot
    cloning, StorageKeyUtility delegation, runtime uncompressed JSON byte
    measurement, and non-destructive payload threshold classification.
    Never mutates caller data and never persists byte metrics inside records.
]]

local HttpService = game:GetService("HttpService")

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

-- Provisional module-local safety limits (not yet promoted to PersistenceConfig).
local MAX_NESTING_DEPTH = 64
local MAX_VISITED_NODES = 100000
local MAX_ARRAY_LENGTH = 10000000

export type PayloadErrorCode =
    | "InvalidKey"
    | "UnsupportedType"
    | "NonFiniteNumber"
    | "InvalidUtf8"
    | "CyclicTable"
    | "HasMetatable"
    | "MixedTableKeys"
    | "SparseArray"
    | "UnsupportedKeyType"
    | "MaxDepthExceeded"
    | "MaxNodesExceeded"
    | "JsonEncodeFailed"
    | "PayloadTooLarge"

export type SafetyCheckResult = {
    isSafe: boolean,
    errorCode: PayloadErrorCode?,
    errorPath: string?,
    errorMessage: string?,
    nodeCount: number,
    maxDepthObserved: number,
}

export type MeasureOptions = {
    clockMonotonic: (() -> number)?,
    jsonEncoder: ((value: unknown) -> string)?,
}

export type PreparedPayload<T> = {
    success: boolean,
    errorCode: PayloadErrorCode?,
    errorMessage: string?,
    clonedValue: T?,
    runtimeMetrics: PersistenceTypes.RuntimePayloadMetrics?,
}

type StackFrame = {
    kind: "Enter" | "Exit",
    value: unknown,
    path: string,
    depth: number,
}

local SaveSerializer = {}
SaveSerializer.MAX_NESTING_DEPTH = MAX_NESTING_DEPTH
SaveSerializer.MAX_VISITED_NODES = MAX_VISITED_NODES

local function failSafety(
    errorCode: PayloadErrorCode,
    errorPath: string,
    errorMessage: string,
    nodeCount: number,
    maxDepthObserved: number
): SafetyCheckResult
    return {
        isSafe = false,
        errorCode = errorCode,
        errorPath = errorPath,
        errorMessage = errorMessage,
        nodeCount = nodeCount,
        maxDepthObserved = maxDepthObserved,
    }
end

local function defaultJsonEncode(value: unknown): string
    return HttpService:JSONEncode(value)
end

local function formatErrorMessage(err: unknown): string
    if typeof(err) == "string" and #err > 0 then
        return err
    end
    return tostring(err)
end

--- Validates `userId` and returns the canonical player DataStore key via StorageKeyUtility.
function SaveSerializer.ValidatePlayerKey(
    userId: number
): (boolean, PersistenceTypes.StorageKey?, string?)
    local isValid, errMessage = StorageKeyUtility.ValidateUserId(userId)
    if not isValid then
        return false, nil, errMessage
    end
    local key = StorageKeyUtility.BuildPlayerKey(userId)
    return true, key, nil
end

--- Iteratively validates that `value` is DataStore-safe without risking stack overflow.
--- Allows non-cyclic shared table references while rejecting cycles and enforcing
--- MAX_NESTING_DEPTH, MAX_VISITED_NODES, UTF-8 validity, metatable, and array rules.
function SaveSerializer.CheckDataStoreSafe(value: unknown): SafetyCheckResult
    local initialDepth = if typeof(value) == "table" then 1 else 0
    local stack: { StackFrame } = {
        {
            kind = "Enter",
            value = value,
            path = "root",
            depth = initialDepth,
        },
    }
    local activeTables: { [unknown]: boolean } = {}
    local nodeCount = 0
    local enqueuedNodes = 1
    local maxDepthObserved = 0

    while #stack > 0 do
        local topIndex = #stack
        local frame = stack[topIndex]
        stack[topIndex] = nil

        if frame.kind == "Exit" then
            activeTables[frame.value] = nil
            continue
        end

        nodeCount += 1
        if nodeCount > MAX_VISITED_NODES then
            local msg =
                string.format("%s exceeded MAX_VISITED_NODES (%d).", frame.path, MAX_VISITED_NODES)
            return failSafety("MaxNodesExceeded", frame.path, msg, nodeCount, maxDepthObserved)
        end

        local val = frame.value
        local valType = typeof(val)

        if valType == "nil" or valType == "boolean" then
            continue
        end

        if valType == "number" then
            if not ValidationUtility.IsFiniteNumber(val) then
                return failSafety(
                    "NonFiniteNumber",
                    frame.path,
                    frame.path .. " contains non-finite number (NaN or Inf).",
                    nodeCount,
                    maxDepthObserved
                )
            end
            continue
        end

        if valType == "string" then
            if utf8.len(val :: string) == nil then
                return failSafety(
                    "InvalidUtf8",
                    frame.path,
                    frame.path .. " contains invalid UTF-8 bytes.",
                    nodeCount,
                    maxDepthObserved
                )
            end
            continue
        end

        if valType ~= "table" then
            return failSafety(
                "UnsupportedType",
                frame.path,
                frame.path .. " has unsupported DataStore type: " .. valType,
                nodeCount,
                maxDepthObserved
            )
        end

        if activeTables[val] then
            return failSafety(
                "CyclicTable",
                frame.path,
                frame.path .. " contains a cyclic table reference.",
                nodeCount,
                maxDepthObserved
            )
        end

        if frame.depth > maxDepthObserved then
            maxDepthObserved = frame.depth
        end
        if frame.depth > MAX_NESTING_DEPTH then
            local msg =
                string.format("%s exceeded MAX_NESTING_DEPTH (%d).", frame.path, MAX_NESTING_DEPTH)
            return failSafety("MaxDepthExceeded", frame.path, msg, nodeCount, maxDepthObserved)
        end

        -- Boundary cast required because Luau's getmetatable typing rejects `{ [unknown]: unknown }`.
        if getmetatable(val :: any) ~= nil then
            return failSafety(
                "HasMetatable",
                frame.path,
                frame.path .. " cannot have a metatable.",
                nodeCount,
                maxDepthObserved
            )
        end

        activeTables[val] = true
        table.insert(stack, {
            kind = "Exit",
            value = val,
            path = frame.path,
            depth = frame.depth,
        })

        local stringCount = 0
        local numberCount = 0
        local maxIndex = 0

        for key, entry in val :: { [unknown]: unknown } do
            local keyType = typeof(key)
            local childPath: string

            if keyType == "number" then
                if not ValidationUtility.IsFiniteNumber(key) then
                    return failSafety(
                        "NonFiniteNumber",
                        frame.path,
                        frame.path .. " has non-finite numeric key.",
                        nodeCount,
                        maxDepthObserved
                    )
                end
                local numKey = key :: number
                if math.floor(numKey) ~= numKey or numKey < 1 or numKey > MAX_ARRAY_LENGTH then
                    return failSafety(
                        "UnsupportedKeyType",
                        frame.path,
                        frame.path .. " has non-positive, non-integer, or oversized array key.",
                        nodeCount,
                        maxDepthObserved
                    )
                end
                numberCount += 1
                if numKey > maxIndex then
                    maxIndex = numKey
                end
                childPath = frame.path .. "[" .. tostring(numKey) .. "]"
            elseif keyType == "string" then
                local strKey = key :: string
                if utf8.len(strKey) == nil then
                    return failSafety(
                        "InvalidUtf8",
                        frame.path,
                        frame.path .. " contains a key with invalid UTF-8 bytes.",
                        nodeCount,
                        maxDepthObserved
                    )
                end
                stringCount += 1
                childPath = frame.path .. "." .. strKey
            else
                return failSafety(
                    "UnsupportedKeyType",
                    frame.path,
                    frame.path .. " has unsupported key type: " .. keyType,
                    nodeCount,
                    maxDepthObserved
                )
            end

            if numberCount > 0 and stringCount > 0 then
                return failSafety(
                    "MixedTableKeys",
                    frame.path,
                    frame.path .. " mixes string and numeric keys.",
                    nodeCount,
                    maxDepthObserved
                )
            end

            enqueuedNodes += 1
            if enqueuedNodes > MAX_VISITED_NODES then
                local msg = string.format(
                    "%s exceeded MAX_VISITED_NODES (%d).",
                    childPath,
                    MAX_VISITED_NODES
                )
                return failSafety("MaxNodesExceeded", childPath, msg, nodeCount, maxDepthObserved)
            end

            local childDepth = if typeof(entry) == "table" then frame.depth + 1 else frame.depth
            table.insert(stack, {
                kind = "Enter",
                value = entry,
                path = childPath,
                depth = childDepth,
            })
        end

        if numberCount > 0 and numberCount ~= maxIndex then
            return failSafety(
                "SparseArray",
                frame.path,
                frame.path .. " is a sparse array (holes are unsupported in DataStores).",
                nodeCount,
                maxDepthObserved
            )
        end
    end

    return {
        isSafe = true,
        errorCode = nil,
        errorPath = nil,
        errorMessage = nil,
        nodeCount = nodeCount,
        maxDepthObserved = maxDepthObserved,
    }
end

--- Classifies an uncompressed UTF-8 JSON byte count against PersistenceConfig thresholds.
function SaveSerializer.ClassifyPayloadSize(
    encodedJsonBytes: number
): PersistenceTypes.PayloadThresholdStatus
    assert(
        ValidationUtility.IsFiniteNumber(encodedJsonBytes)
            and math.floor(encodedJsonBytes) == encodedJsonBytes
            and encodedJsonBytes >= 0,
        "encodedJsonBytes must be a finite non-negative integer."
    )

    if encodedJsonBytes >= PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES then
        return "OverHardLimit"
    end
    if encodedJsonBytes >= PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES then
        return "Critical"
    end
    if encodedJsonBytes >= PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES then
        return "Warning"
    end
    return "Ok"
end

local function encodeAndMeasure(
    clonedValue: unknown,
    options: MeasureOptions?
): (boolean, PersistenceTypes.RuntimePayloadMetrics?, string?)
    local encodeFn = defaultJsonEncode
    local clockFn = os.clock
    if options ~= nil then
        if options.jsonEncoder ~= nil then
            assert(typeof(options.jsonEncoder) == "function", "jsonEncoder must be a function.")
            encodeFn = options.jsonEncoder
        end
        if options.clockMonotonic ~= nil then
            assert(
                typeof(options.clockMonotonic) == "function",
                "clockMonotonic must be a function."
            )
            clockFn = options.clockMonotonic
        end
    end

    local ok, encodedOrErr = pcall(encodeFn, clonedValue)
    if not ok then
        return false, nil, formatErrorMessage(encodedOrErr)
    end
    if typeof(encodedOrErr) ~= "string" then
        return false, nil, "JSON encoder must return a string."
    end

    local encodedJsonBytes = #(encodedOrErr :: string)
    local measuredAt = clockFn()
    assert(
        ValidationUtility.IsFiniteNumber(measuredAt),
        "clockMonotonic must return a finite number."
    )

    local metrics: PersistenceTypes.RuntimePayloadMetrics = {
        encodedJsonBytes = encodedJsonBytes,
        thresholdStatus = SaveSerializer.ClassifyPayloadSize(encodedJsonBytes),
        measuredAtMonotonic = measuredAt,
    }
    return true, metrics, nil
end

--- Measures runtime uncompressed JSON metrics on an isolated clone without mutating `value`.
--- Returns metrics even when `thresholdStatus == "OverHardLimit"` so callers can log/alert.
function SaveSerializer.MeasureRuntimePayloadMetrics(
    value: unknown,
    options: MeasureOptions?
): (
    boolean,
    PersistenceTypes.RuntimePayloadMetrics?,
    PayloadErrorCode?,
    string?
)
    local safety = SaveSerializer.CheckDataStoreSafe(value)
    if not safety.isSafe then
        return false, nil, safety.errorCode, safety.errorMessage
    end

    local clonedValue = DeepCopyUtility.DeepCopy(value)
    local encodedOk, metrics, encodeErr = encodeAndMeasure(clonedValue, options)
    if not encodedOk then
        return false, nil, "JsonEncodeFailed", encodeErr
    end

    return true, metrics, nil, nil
end

--- Validates safety iteratively, clones into an isolated snapshot, measures runtime JSON
--- bytes on the clone, and enforces the conservative 3.75 MiB preflight ceiling without
--- modifying or trimming caller data or persisted records.
function SaveSerializer.PreparePayloadForSave<T>(
    value: T,
    options: MeasureOptions?
): PreparedPayload<T>
    local safety = SaveSerializer.CheckDataStoreSafe(value)
    if not safety.isSafe then
        return {
            success = false,
            errorCode = safety.errorCode,
            errorMessage = safety.errorMessage,
            clonedValue = nil,
            runtimeMetrics = nil,
        }
    end

    local clonedValue = DeepCopyUtility.DeepCopy(value)
    local encodedOk, metrics, encodeErr = encodeAndMeasure(clonedValue, options)
    if not encodedOk or metrics == nil then
        return {
            success = false,
            errorCode = "JsonEncodeFailed",
            errorMessage = encodeErr or "JSON encoding failed.",
            clonedValue = nil,
            runtimeMetrics = nil,
        }
    end

    if metrics.thresholdStatus == "OverHardLimit" then
        local msg = string.format(
            "Serialized JSON payload (%d bytes) reached provisional hard preflight limit (%d bytes).",
            metrics.encodedJsonBytes,
            PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES
        )
        return {
            success = false,
            errorCode = "PayloadTooLarge",
            errorMessage = msg,
            clonedValue = nil,
            runtimeMetrics = metrics,
        }
    end

    return {
        success = true,
        errorCode = nil,
        errorMessage = nil,
        clonedValue = clonedValue,
        runtimeMetrics = metrics,
    }
end

return table.freeze(SaveSerializer)
