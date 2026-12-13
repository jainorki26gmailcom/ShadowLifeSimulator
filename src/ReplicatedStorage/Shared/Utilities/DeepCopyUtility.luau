--!strict

--[[
    DeepCopyUtility
    ---------------
    Provides cycle-rejecting deep-copy and recursive deep-freeze utilities safe
    for DataStore-serializable structures.
]]

local DeepCopyUtility = {}

local function deepCopyInternal(value: unknown, activeTables: { [unknown]: boolean }): unknown
    if typeof(value) ~= "table" then
        return value
    end

    if activeTables[value] then
        error("DeepCopyUtility.DeepCopy cannot copy cyclic table structures.", 2)
    end

    activeTables[value] = true
    local clone: { [unknown]: unknown } = {}

    for key, entry in value :: { [unknown]: unknown } do
        local copiedKey = deepCopyInternal(key, activeTables)
        local copiedValue = deepCopyInternal(entry, activeTables)
        clone[copiedKey] = copiedValue
    end

    activeTables[value] = nil
    return clone
end

local function deepFreezeInternal(value: unknown, activeTables: { [unknown]: boolean }): unknown
    if typeof(value) ~= "table" then
        return value
    end

    if activeTables[value] then
        error("DeepCopyUtility.DeepFreeze cannot freeze cyclic table structures.", 2)
    end

    activeTables[value] = true

    for key, entry in value :: { [unknown]: unknown } do
        if typeof(key) == "table" then
            deepFreezeInternal(key, activeTables)
        end
        if typeof(entry) == "table" then
            deepFreezeInternal(entry, activeTables)
        end
    end

    activeTables[value] = nil

    if not table.isfrozen(value :: { [unknown]: unknown }) then
        table.freeze(value :: { [unknown]: unknown })
    end

    return value
end

--- Returns a deep plain copy of `value`, throwing if a table cycle is encountered.
function DeepCopyUtility.DeepCopy<T>(value: T): T
    -- Generic boundary cast required because Luau cannot refine `unknown` back to `T`.
    return deepCopyInternal(value, {}) :: any
end

--- Recursively freezes `value` and all nested tables, throwing on cycles.
function DeepCopyUtility.DeepFreeze<T>(value: T): T
    -- Generic boundary cast required because Luau cannot refine `unknown` back to `T`.
    return deepFreezeInternal(value, {}) :: any
end

return table.freeze(DeepCopyUtility)
