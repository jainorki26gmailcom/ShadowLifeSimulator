--!strict

--[[
    IdUtility
    ---------
    Deterministic formatting, parsing, and token validation for typed domain IDs.
    Does not generate random IDs or GUIDs (server-only responsibility).
]]

local Shared = script.Parent.Parent
local SchemaConstants = require(Shared.Constants.SchemaConstants)
local CommonTypes = require(Shared.Types.CommonTypes)

local IdUtility = {}

local TOKEN_PATTERN = "^[A-Za-z0-9_%-]+$"

local CANONICAL_PREFIXES: { CommonTypes.IdPrefix } = {
    "char",
    "blin",
    "hhld",
    "leg",
    "rel",
    "trt",
    "skl",
    "abl",
    "asp",
    "bld",
    "flw",
    "chr",
}
table.freeze(CANONICAL_PREFIXES)

local PREFIX_INDEX_LOOKUP: { [string]: number } = {}
for index, prefix in CANONICAL_PREFIXES do
    PREFIX_INDEX_LOOKUP[prefix] = index
end
table.freeze(PREFIX_INDEX_LOOKUP)

assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Character] == 1, "Invalid Character prefix.")
assert(
    PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.BiologicalLineage] == 2,
    "Invalid BiologicalLineage prefix."
)
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Household] == 3, "Invalid Household prefix.")
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Legacy] == 4, "Invalid Legacy prefix.")
assert(
    PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Relationship] == 5,
    "Invalid Relationship prefix."
)
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Trait] == 6, "Invalid Trait prefix.")
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Skill] == 7, "Invalid Skill prefix.")
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Ability] == 8, "Invalid Ability prefix.")
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Aspect] == 9, "Invalid Aspect prefix.")
assert(
    PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Bloodline] == 10,
    "Invalid Bloodline prefix."
)
assert(PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.Flaw] == 11, "Invalid Flaw prefix.")
assert(
    PREFIX_INDEX_LOOKUP[SchemaConstants.ID_PREFIXES.ChronicleEntry] == 12,
    "Invalid ChronicleEntry prefix."
)

--- Returns true if `prefix` is a canonical domain ID prefix.
function IdUtility.IsValidPrefix(prefix: unknown): boolean
    if typeof(prefix) ~= "string" then
        return false
    end
    return PREFIX_INDEX_LOOKUP[prefix] ~= nil
end

--- Returns true if `token` is a non-empty `[A-Za-z0-9_-]+` string.
function IdUtility.IsValidToken(token: unknown): boolean
    if typeof(token) ~= "string" or #token == 0 then
        return false
    end
    return string.match(token, TOKEN_PATTERN) ~= nil
end

--- Formats a canonical `<prefix>_<token>` identifier after validating both parts.
function IdUtility.FormatId(prefix: CommonTypes.IdPrefix, token: string): string
    assert(IdUtility.IsValidPrefix(prefix), "Invalid ID prefix: " .. tostring(prefix))
    assert(IdUtility.IsValidToken(token), "Invalid ID token: " .. tostring(token))
    return prefix .. SchemaConstants.ID_SEPARATOR .. token
end

--- Splits `id` on the first separator and validates both prefix and token.
function IdUtility.ParseId(id: unknown): (CommonTypes.IdPrefix?, string?)
    if typeof(id) ~= "string" then
        return nil, nil
    end

    local sepIndex = string.find(id, SchemaConstants.ID_SEPARATOR, 1, true)
    if sepIndex == nil or sepIndex <= 1 or sepIndex >= #id then
        return nil, nil
    end

    local rawPrefix = string.sub(id, 1, sepIndex - 1)
    local token = string.sub(id, sepIndex + 1)
    local prefixIndex = PREFIX_INDEX_LOOKUP[rawPrefix]

    if prefixIndex == nil or not IdUtility.IsValidToken(token) then
        return nil, nil
    end

    return CANONICAL_PREFIXES[prefixIndex], token
end

--- Returns true iff `id` parses cleanly (and matches `expectedPrefix` when given).
function IdUtility.IsValidId(id: unknown, expectedPrefix: CommonTypes.IdPrefix?): boolean
    local parsedPrefix = IdUtility.ParseId(id)
    if parsedPrefix == nil then
        return false
    end
    if expectedPrefix ~= nil then
        return parsedPrefix == expectedPrefix
    end
    return true
end

return table.freeze(IdUtility)
