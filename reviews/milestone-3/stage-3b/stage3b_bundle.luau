-- Generated scratch test bundle executing verbatim source files from src/.
local __modules = {}
local __cache = {}

local function makeNode(fullName, parent, children)
    local node = {
        _fullName = fullName,
        Parent = parent,
    }
    setmetatable(node, {
        __index = function(self, key)
            local child = children[key]
            if child ~= nil then
                return child
            end
            error("Unknown child '" .. tostring(key) .. "' on " .. self._fullName)
        end,
    })
    function node:WaitForChild(name)
        local child = children[name]
        if child == nil then
            error("Missing WaitForChild '" .. tostring(name) .. "' on " .. self._fullName)
        end
        return child
    end
    return node
end

local function addChild(parentNode, childrenTable, name, childNode)
    childNode.Parent = parentNode
    childrenTable[name] = childNode
    return childNode
end

local repChildren = {}
local sharedChildren = {}
local constantsChildren = {}
local typesChildren = {}
local utilitiesChildren = {}
local sssChildren = {}
local sssTypesChildren = {}
local sssDbChildren = {}

local rep = makeNode("ReplicatedStorage", nil, repChildren)
local shared = addChild(rep, repChildren, "Shared", makeNode("ReplicatedStorage.Shared", rep, sharedChildren))
local constants = addChild(shared, sharedChildren, "Constants", makeNode("ReplicatedStorage.Shared.Constants", shared, constantsChildren))
local types = addChild(shared, sharedChildren, "Types", makeNode("ReplicatedStorage.Shared.Types", shared, typesChildren))
local utilities = addChild(shared, sharedChildren, "Utilities", makeNode("ReplicatedStorage.Shared.Utilities", shared, utilitiesChildren))

local sss = makeNode("ServerScriptService", nil, sssChildren)
local sssTypes = addChild(sss, sssChildren, "Types", makeNode("ServerScriptService.Types", sss, sssTypesChildren))
local sssDb = addChild(sss, sssChildren, "Database", makeNode("ServerScriptService.Database", sss, sssDbChildren))

local __nodesById = {}
__nodesById["ReplicatedStorage.Shared.Constants.SchemaConstants"] = addChild(constants, constantsChildren, "SchemaConstants", makeNode("ReplicatedStorage.Shared.Constants.SchemaConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Constants.CharacterConstants"] = addChild(constants, constantsChildren, "CharacterConstants", makeNode("ReplicatedStorage.Shared.Constants.CharacterConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Constants.SupernaturalConstants"] = addChild(constants, constantsChildren, "SupernaturalConstants", makeNode("ReplicatedStorage.Shared.Constants.SupernaturalConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Types.CommonTypes"] = addChild(types, typesChildren, "CommonTypes", makeNode("ReplicatedStorage.Shared.Types.CommonTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Types.CharacterTypes"] = addChild(types, typesChildren, "CharacterTypes", makeNode("ReplicatedStorage.Shared.Types.CharacterTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes"] = addChild(types, typesChildren, "FamilyAndChronicleTypes", makeNode("ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"] = addChild(utilities, utilitiesChildren, "DeepCopyUtility", makeNode("ReplicatedStorage.Shared.Utilities.DeepCopyUtility", utilities, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.IdUtility"] = addChild(utilities, utilitiesChildren, "IdUtility", makeNode("ReplicatedStorage.Shared.Utilities.IdUtility", utilities, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.ValidationUtility"] = addChild(utilities, utilitiesChildren, "ValidationUtility", makeNode("ReplicatedStorage.Shared.Utilities.ValidationUtility", utilities, {}))
__nodesById["ServerScriptService.Types.ServerCharacterTypes"] = addChild(sssTypes, sssTypesChildren, "ServerCharacterTypes", makeNode("ServerScriptService.Types.ServerCharacterTypes", sssTypes, {}))
__nodesById["ServerScriptService.Types.PersistenceTypes"] = addChild(sssTypes, sssTypesChildren, "PersistenceTypes", makeNode("ServerScriptService.Types.PersistenceTypes", sssTypes, {}))
__nodesById["ServerScriptService.Database.PersistenceConfig"] = addChild(sssDb, sssDbChildren, "PersistenceConfig", makeNode("ServerScriptService.Database.PersistenceConfig", sssDb, {}))
__nodesById["ServerScriptService.Database.StorageKeyUtility"] = addChild(sssDb, sssDbChildren, "StorageKeyUtility", makeNode("ServerScriptService.Database.StorageKeyUtility", sssDb, {}))
__nodesById["ServerScriptService.Database.SaveSerializer"] = addChild(sssDb, sssDbChildren, "SaveSerializer", makeNode("ServerScriptService.Database.SaveSerializer", sssDb, {}))
__nodesById["ServerScriptService.Database.ServerSaveValidator"] = addChild(sssDb, sssDbChildren, "ServerSaveValidator", makeNode("ServerScriptService.Database.ServerSaveValidator", sssDb, {}))
__nodesById["ServerScriptService.Database.SaveMigrationRunner"] = addChild(sssDb, sssDbChildren, "SaveMigrationRunner", makeNode("ServerScriptService.Database.SaveMigrationRunner", sssDb, {}))

local httpServiceStub = {
    JSONEncode = function(_self, _value)
        error("Live HttpService:JSONEncode unavailable in standalone Luau CLI")
    end,
}

local game = {
    GetService = function(_self, serviceName)
        if serviceName == "ReplicatedStorage" then
            return rep
        elseif serviceName == "HttpService" then
            return httpServiceStub
        end
        error("Unexpected service: " .. tostring(serviceName))
    end,
}

local function __require(node)
    local id = node._fullName
    if __cache[id] ~= nil then
        return __cache[id]
    end
    local loader = __modules[id]
    assert(loader ~= nil, "No loader for " .. tostring(id))
    local result = loader(node, __require, game)
    __cache[id] = result
    return result
end

__modules["ReplicatedStorage.Shared.Constants.SchemaConstants"] = function(script, require, game)
--!strict

--[[
    SchemaConstants
    ---------------
    Authoritative schema versioning and canonical ID prefix definitions for
    Shadow Life Simulator.
]]

local SchemaConstants = {}

SchemaConstants.CURRENT_SCHEMA_VERSION = 1
SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION = 1
SchemaConstants.ID_SEPARATOR = "_"

SchemaConstants.ID_PREFIXES = table.freeze({
    Character = "char",
    BiologicalLineage = "blin",
    Household = "hhld",
    Legacy = "leg",
    Relationship = "rel",
    Trait = "trt",
    Skill = "skl",
    Ability = "abl",
    Aspect = "asp",
    Bloodline = "bld",
    Flaw = "flw",
    ChronicleEntry = "chr",
})

return table.freeze(SchemaConstants)

end

__modules["ReplicatedStorage.Shared.Constants.CharacterConstants"] = function(script, require, game)
--!strict

--[[
    CharacterConstants
    ------------------
    Canonical character attribute keys, ordinary attribute bounds, skill level
    bounds, trait state enums, relationship kinds, and chronicle scopes.
]]

local Shared = script.Parent.Parent
local CharacterTypes = require(Shared.Types.CharacterTypes)

local CharacterConstants = {}

type AttributeCategoryMap = {
    Physical: CharacterTypes.AttributeCategory,
    Mental: CharacterTypes.AttributeCategory,
    Social: CharacterTypes.AttributeCategory,
}

local ATTRIBUTE_CATEGORIES: AttributeCategoryMap = {
    Physical = "Physical",
    Mental = "Mental",
    Social = "Social",
}
table.freeze(ATTRIBUTE_CATEGORIES)
CharacterConstants.ATTRIBUTE_CATEGORIES = ATTRIBUTE_CATEGORIES

-- Canonical ordered list of the 11 base/effective character attributes.
-- Combat effectiveness is derived dynamically and is intentionally absent here.
local ATTRIBUTE_IDS: { CharacterTypes.AttributeId } = {
    "Strength",
    "Endurance",
    "Agility",
    "Vitality",
    "Intelligence",
    "Perception",
    "Willpower",
    "Memory",
    "Charisma",
    "Persuasion",
    "Reputation",
}
table.freeze(ATTRIBUTE_IDS)
CharacterConstants.ATTRIBUTE_IDS = ATTRIBUTE_IDS

CharacterConstants.ATTRIBUTE_SET = table.freeze({
    Strength = true,
    Endurance = true,
    Agility = true,
    Vitality = true,
    Intelligence = true,
    Perception = true,
    Willpower = true,
    Memory = true,
    Charisma = true,
    Persuasion = true,
    Reputation = true,
})

-- Provisional ordinary base range; effective values may exceed 100
-- (and effective Reputation may also fall below 1).
CharacterConstants.ORDINARY_ATTRIBUTE_MIN = 1
CharacterConstants.ORDINARY_ATTRIBUTE_MAX = 100

-- Attributes that cannot be raised by direct player training actions.
CharacterConstants.NON_DIRECTLY_TRAINABLE_ATTRIBUTES = table.freeze({
    Reputation = true,
})

CharacterConstants.MIN_SKILL_LEVEL = 0
CharacterConstants.MAX_SKILL_LEVEL = 7

CharacterConstants.SKILL_TIERS = table.freeze({
    table.freeze({ level = 0, name = "Untrained" }),
    table.freeze({ level = 1, name = "Beginner" }),
    table.freeze({ level = 2, name = "Novice" }),
    table.freeze({ level = 3, name = "Intermediate" }),
    table.freeze({ level = 4, name = "Advanced" }),
    table.freeze({ level = 5, name = "Expert" }),
    table.freeze({ level = 6, name = "Master" }),
    table.freeze({ level = 7, name = "Grandmaster" }),
})

type TraitOriginMap = {
    Inborn: CharacterTypes.TraitOrigin,
    Inherited: CharacterTypes.TraitOrigin,
    Acquired: CharacterTypes.TraitOrigin,
}

local TRAIT_ORIGINS: TraitOriginMap = {
    Inborn = "Inborn",
    Inherited = "Inherited",
    Acquired = "Acquired",
}
table.freeze(TRAIT_ORIGINS)
CharacterConstants.TRAIT_ORIGINS = TRAIT_ORIGINS

-- Trait manifestation (Dormant vs Manifested) is distinct from character discovery.
type ManifestationStateMap = {
    Dormant: CharacterTypes.TraitManifestationState,
    Manifested: CharacterTypes.TraitManifestationState,
}

local MANIFESTATION_STATES: ManifestationStateMap = {
    Dormant = "Dormant",
    Manifested = "Manifested",
}
table.freeze(MANIFESTATION_STATES)
CharacterConstants.MANIFESTATION_STATES = MANIFESTATION_STATES

type DiscoveryStateMap = {
    Undiscovered: CharacterTypes.TraitDiscoveryState,
    Discovered: CharacterTypes.TraitDiscoveryState,
}

local DISCOVERY_STATES: DiscoveryStateMap = {
    Undiscovered = "Undiscovered",
    Discovered = "Discovered",
}
table.freeze(DISCOVERY_STATES)
CharacterConstants.DISCOVERY_STATES = DISCOVERY_STATES

CharacterConstants.SOCIAL_RELATION_KINDS = table.freeze({
    BiologicalParent = "BiologicalParent",
    AdoptiveParent = "AdoptiveParent",
    Guardian = "Guardian",
    Sibling = "Sibling",
    Child = "Child",
    ExtendedRelative = "ExtendedRelative",
    Spouse = "Spouse",
})

CharacterConstants.CHRONICLE_SCOPES = table.freeze({
    Personal = "Personal",
    Family = "Family",
})

return table.freeze(CharacterConstants)

end

__modules["ReplicatedStorage.Shared.Constants.SupernaturalConstants"] = function(script, require, game)
--!strict

--[[
    SupernaturalConstants
    ---------------------
    Separate ordered constants for Supernatural Ranks and Soul Core Classes.
    Rank and core class remain independent concepts.
]]

local Shared = script.Parent.Parent
local CharacterTypes = require(Shared.Types.CharacterTypes)

local SupernaturalConstants = {}

local DEFAULT_STARTING_RANK: CharacterTypes.SupernaturalRank = "Dormant"
SupernaturalConstants.DEFAULT_STARTING_RANK = DEFAULT_STARTING_RANK

local RANKS: { CharacterTypes.SupernaturalRank } = {
    "Dormant",
    "Awakened",
    "Ascended",
    "Transcendent",
    "Supreme",
    "Sacred",
    "Divine",
}
table.freeze(RANKS)
SupernaturalConstants.RANKS = RANKS

SupernaturalConstants.RANK_ORDER = table.freeze({
    Dormant = 1,
    Awakened = 2,
    Ascended = 3,
    Transcendent = 4,
    Supreme = 5,
    Sacred = 6,
    Divine = 7,
})

local SOUL_CORE_CLASSES: { CharacterTypes.SoulCoreClass } = {
    "Beast",
    "Monster",
    "Demon",
    "Devil",
    "Tyrant",
    "Terror",
    "Titan",
}
table.freeze(SOUL_CORE_CLASSES)
SupernaturalConstants.SOUL_CORE_CLASSES = SOUL_CORE_CLASSES

SupernaturalConstants.SOUL_CORE_CLASS_ORDER = table.freeze({
    Beast = 1,
    Monster = 2,
    Demon = 3,
    Devil = 4,
    Tyrant = 5,
    Terror = 6,
    Titan = 7,
})

return table.freeze(SupernaturalConstants)

end

__modules["ReplicatedStorage.Shared.Types.CommonTypes"] = function(script, require, game)
--!strict

--[[
    CommonTypes
    -----------
    Shared primitive type aliases, canonical identifier types, and validation
    result contracts.
]]

export type SchemaVersion = number
export type LifeYear = number
export type LifeAge = number

export type IdPrefix =
    | "char"
    | "blin"
    | "hhld"
    | "leg"
    | "rel"
    | "trt"
    | "skl"
    | "abl"
    | "asp"
    | "bld"
    | "flw"
    | "chr"

export type CharacterId = string
export type BiologicalLineageId = string
export type HouseholdId = string
export type LegacyId = string
export type RelationshipId = string
export type TraitId = string
export type SkillId = string
export type AbilityId = string
export type AspectId = string
export type BloodlineId = string
export type FlawId = string
export type ChronicleEntryId = string

export type ValidationIssue = {
    path: string,
    code: string,
    message: string,
}

export type ValidationReport = {
    isValid: boolean,
    issues: { ValidationIssue },
}

return table.freeze({})

end

__modules["ReplicatedStorage.Shared.Types.CharacterTypes"] = function(script, require, game)
--!strict

--[[
    CharacterTypes
    --------------
    Core domain schemas for attributes, ordinary skills, traits (separating
    manifestation from character discovery), and supernatural progression.
]]

local CommonTypes = require(script.Parent.CommonTypes)

export type AttributeCategory = "Physical" | "Mental" | "Social"

export type AttributeId =
    | "Strength"
    | "Endurance"
    | "Agility"
    | "Vitality"
    | "Intelligence"
    | "Perception"
    | "Willpower"
    | "Memory"
    | "Charisma"
    | "Persuasion"
    | "Reputation"

export type AttributeMap = {
    Strength: number,
    Endurance: number,
    Agility: number,
    Vitality: number,
    Intelligence: number,
    Perception: number,
    Willpower: number,
    Memory: number,
    Charisma: number,
    Persuasion: number,
    Reputation: number,
}

-- Integer from 0 through 7 (Luau does not support numeric literal union types).
-- Enforced at runtime by ValidationUtility.ValidateSkillRecord.
export type SkillLevel = number

export type SkillRecord = {
    id: CommonTypes.SkillId,
    templateId: string,
    level: SkillLevel,
    -- Levels 0..6: strictly 0 <= progressToNextLevel < 1 (never 1).
    -- Level 7: strictly progressToNextLevel == 0 (no progression beyond level 7).
    progressToNextLevel: number,
}

export type TraitOrigin = "Inborn" | "Inherited" | "Acquired"
export type TraitManifestationState = "Dormant" | "Manifested"
export type TraitDiscoveryState = "Undiscovered" | "Discovered"

export type TraitRecord = {
    id: CommonTypes.TraitId,
    templateId: string,
    origin: TraitOrigin,
    manifestationState: TraitManifestationState,
    discoveryState: TraitDiscoveryState,
    acquiredYear: CommonTypes.LifeYear,
}

export type SupernaturalRank =
    | "Dormant"
    | "Awakened"
    | "Ascended"
    | "Transcendent"
    | "Supreme"
    | "Sacred"
    | "Divine"

export type SoulCoreClass =
    | "Beast"
    | "Monster"
    | "Demon"
    | "Devil"
    | "Tyrant"
    | "Terror"
    | "Titan"

export type AbilityRecord = {
    id: CommonTypes.AbilityId,
    templateId: string,
}

export type AspectRecord = {
    id: CommonTypes.AspectId,
    templateId: string,
}

export type BloodlineRecord = {
    id: CommonTypes.BloodlineId,
    templateId: string,
}

export type FlawRecord = {
    id: CommonTypes.FlawId,
    templateId: string,
}

export type SupernaturalProgression = {
    rank: SupernaturalRank,
    -- Optional for Dormant characters who have not yet formed a Soul Core.
    coreClass: SoulCoreClass?,
    aspect: AspectRecord?,
    bloodline: BloodlineRecord?,
    flaw: FlawRecord?,
    abilities: { [CommonTypes.AbilityId]: AbilityRecord },
}

return table.freeze({})

end

__modules["ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes"] = function(script, require, game)
--!strict

--[[
    FamilyAndChronicleTypes
    -----------------------
    Shared domain schemas for biological parentage, social household links,
    personal/family chronicles, and compact archived ancestor records.
]]

local CommonTypes = require(script.Parent.CommonTypes)
local CharacterTypes = require(script.Parent.CharacterTypes)

export type BiologicalParentage = {
    motherId: CommonTypes.CharacterId?,
    fatherId: CommonTypes.CharacterId?,
    -- Ground-truth meaning: "The simulation does not have reliable ground-truth
    -- information about this character's biological parentage." (Does NOT mean
    -- the character literally has no biological parents.) When true, both parent IDs
    -- must remain nil. When false, individual parent IDs may still be nil if those
    -- parent records are unavailable. Character knowledge is tracked separately.
    isParentageActuallyUnknown: boolean,
}

export type SocialRelationKind =
    | "BiologicalParent"
    | "AdoptiveParent"
    | "Guardian"
    | "Sibling"
    | "Child"
    | "ExtendedRelative"
    | "Spouse"

-- Authoritative storage lives strictly on ServerHouseholdRecord.socialLinks.
-- Directionality: `subjectCharacterId` holds `relationKind` relative to
-- `targetCharacterId` within originating `householdId`.
export type SocialFamilyLink = {
    relationshipId: CommonTypes.RelationshipId,
    householdId: CommonTypes.HouseholdId,
    subjectCharacterId: CommonTypes.CharacterId,
    targetCharacterId: CommonTypes.CharacterId,
    relationKind: SocialRelationKind,
    isAdoptive: boolean,
    isLegalGuardian: boolean,
    startYear: CommonTypes.LifeYear,
    endYear: CommonTypes.LifeYear?,
}

export type ChronicleScope = "Personal" | "Family"

export type ChronicleEntry = {
    id: CommonTypes.ChronicleEntryId,
    year: CommonTypes.LifeYear,
    scope: ChronicleScope,
    eventKey: string,
    summary: string,
    actorIds: { CommonTypes.CharacterId },
}

export type PersonalChronicle = {
    characterId: CommonTypes.CharacterId,
    entries: { ChronicleEntry },
}

-- Always owned by LegacyId across generations, never HouseholdId.
export type FamilyChronicle = {
    legacyId: CommonTypes.LegacyId,
    entries: { ChronicleEntry },
}

-- Compact archival summary replacing full ServerCharacterRecord after death
-- and archival; omits epistemic knowledge flags and hidden potential.
export type AncestorArchiveEntry = {
    characterId: CommonTypes.CharacterId,
    fullName: string,
    birthYear: CommonTypes.LifeYear,
    deathYear: CommonTypes.LifeYear,
    biologicalLineageId: CommonTypes.BiologicalLineageId,
    lastHouseholdId: CommonTypes.HouseholdId,
    legacyId: CommonTypes.LegacyId,
    biologicalParentage: BiologicalParentage,
    highestRank: CharacterTypes.SupernaturalRank,
    inheritedBloodlineId: CommonTypes.BloodlineId?,
    notableSummary: string?,
}

return table.freeze({})

end

__modules["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"] = function(script, require, game)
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

end

__modules["ReplicatedStorage.Shared.Utilities.IdUtility"] = function(script, require, game)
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

end

__modules["ReplicatedStorage.Shared.Utilities.ValidationUtility"] = function(script, require, game)
--!strict

--[[
    ValidationUtility
    -----------------
    Pure, non-mutating validation functions for numbers, schema serializability,
    attributes, skills, traits, supernatural progression, biological parentage,
    epistemic knowledge maps, household social links, chronicles, and ancestor
    archive entries.
]]

local Shared = script.Parent.Parent
local SchemaConstants = require(Shared.Constants.SchemaConstants)
local CharacterConstants = require(Shared.Constants.CharacterConstants)
local SupernaturalConstants = require(Shared.Constants.SupernaturalConstants)
local CommonTypes = require(Shared.Types.CommonTypes)
local IdUtility = require(Shared.Utilities.IdUtility)

local ValidationUtility = {}

local function buildLookupSet<T>(items: { T }): { [unknown]: boolean }
    local set: { [unknown]: boolean } = {}
    for _, item in items do
        set[item] = true
    end
    return table.freeze(set)
end

local ATTRIBUTE_SET = buildLookupSet(CharacterConstants.ATTRIBUTE_IDS)
local SUPERNATURAL_RANK_SET = buildLookupSet(SupernaturalConstants.RANKS)
local SOUL_CORE_CLASS_SET = buildLookupSet(SupernaturalConstants.SOUL_CORE_CLASSES)

local TRAIT_ORIGIN_SET = buildLookupSet({
    CharacterConstants.TRAIT_ORIGINS.Inborn,
    CharacterConstants.TRAIT_ORIGINS.Inherited,
    CharacterConstants.TRAIT_ORIGINS.Acquired,
})

local MANIFESTATION_SET = buildLookupSet({
    CharacterConstants.MANIFESTATION_STATES.Dormant,
    CharacterConstants.MANIFESTATION_STATES.Manifested,
})

local DISCOVERY_SET = buildLookupSet({
    CharacterConstants.DISCOVERY_STATES.Undiscovered,
    CharacterConstants.DISCOVERY_STATES.Discovered,
})

local RELATION_KIND_SET = buildLookupSet({
    CharacterConstants.SOCIAL_RELATION_KINDS.BiologicalParent,
    CharacterConstants.SOCIAL_RELATION_KINDS.AdoptiveParent,
    CharacterConstants.SOCIAL_RELATION_KINDS.Guardian,
    CharacterConstants.SOCIAL_RELATION_KINDS.Sibling,
    CharacterConstants.SOCIAL_RELATION_KINDS.Child,
    CharacterConstants.SOCIAL_RELATION_KINDS.ExtendedRelative,
    CharacterConstants.SOCIAL_RELATION_KINDS.Spouse,
})

local CHRONICLE_SCOPE_SET = buildLookupSet({
    CharacterConstants.CHRONICLE_SCOPES.Personal,
    CharacterConstants.CHRONICLE_SCOPES.Family,
})

local function addIssue(
    issues: { CommonTypes.ValidationIssue },
    path: string,
    code: string,
    message: string
)
    table.insert(issues, {
        path = path,
        code = code,
        message = message,
    })
end

local function buildReport(issues: { CommonTypes.ValidationIssue }): CommonTypes.ValidationReport
    return {
        isValid = #issues == 0,
        issues = issues,
    }
end

local function isNonEmptyString(value: unknown): boolean
    return typeof(value) == "string" and #value > 0
end

local function validateNamedRecord(
    value: unknown,
    expectedPrefix: CommonTypes.IdPrefix,
    path: string,
    issues: { CommonTypes.ValidationIssue }
)
    if typeof(value) ~= "table" then
        addIssue(issues, path, "InvalidType", path .. " must be a table.")
        return
    end
    local rec = value :: { [unknown]: unknown }
    if not IdUtility.IsValidId(rec.id, expectedPrefix) then
        addIssue(issues, path .. ".id", "InvalidId", "Invalid " .. expectedPrefix .. " id.")
    end
    if not isNonEmptyString(rec.templateId) then
        addIssue(issues, path .. ".templateId", "InvalidTemplateId", "templateId is required.")
    end
end

--- Returns true iff `value` is a number and neither NaN nor +/-infinity.
function ValidationUtility.IsFiniteNumber(value: unknown): boolean
    if typeof(value) ~= "number" then
        return false
    end
    return value == value and value ~= math.huge and value ~= -math.huge
end

--- Returns true iff `value` is a finite integer inside `[minValue, maxValue]`.
function ValidationUtility.IsIntegerInRange(
    value: unknown,
    minValue: number,
    maxValue: number
): boolean
    if not ValidationUtility.IsFiniteNumber(value) then
        return false
    end
    local num = value :: number
    return math.floor(num) == num and num >= minValue and num <= maxValue
end

--- Returns true iff `value` is a finite number inside `[minValue, maxValue]`.
function ValidationUtility.IsFiniteNumberInRange(
    value: unknown,
    minValue: number,
    maxValue: number
): boolean
    if not ValidationUtility.IsFiniteNumber(value) then
        return false
    end
    local num = value :: number
    return num >= minValue and num <= maxValue
end

--- Returns true iff `value` is one of the 11 canonical attribute IDs.
function ValidationUtility.IsValidAttributeId(value: unknown): boolean
    return typeof(value) == "string" and ATTRIBUTE_SET[value] == true
end

local function checkSerializable(
    value: unknown,
    path: string,
    activeTables: { [unknown]: boolean }
): (boolean, string?)
    local valType = typeof(value)
    if valType == "nil" or valType == "boolean" or valType == "string" then
        return true, nil
    end

    if valType == "number" then
        if not ValidationUtility.IsFiniteNumber(value) then
            return false, path .. " contains non-finite number (NaN or Inf)."
        end
        return true, nil
    end

    if valType ~= "table" then
        return false, path .. " has unsupported DataStore type: " .. valType
    end

    if activeTables[value] then
        return false, path .. " contains a cyclic table reference."
    end

    -- Boundary cast required because Luau's getmetatable typing rejects `{ [unknown]: unknown }`.
    if getmetatable(value :: any) ~= nil then
        return false, path .. " cannot have a metatable."
    end

    local tbl = value :: { [unknown]: unknown }

    activeTables[value] = true

    local stringCount = 0
    local numberCount = 0
    local maxIndex = 0

    for key, entry in tbl do
        local keyType = typeof(key)
        local childPath: string

        if keyType == "number" then
            if not ValidationUtility.IsFiniteNumber(key) then
                activeTables[value] = nil
                return false, path .. " has non-finite numeric key."
            end
            local numKey = key :: number
            if math.floor(numKey) ~= numKey or numKey < 1 then
                activeTables[value] = nil
                return false, path .. " has non-positive or non-integer array key."
            end
            numberCount += 1
            if numKey > maxIndex then
                maxIndex = numKey
            end
            childPath = path .. "[" .. tostring(numKey) .. "]"
        elseif keyType == "string" then
            stringCount += 1
            childPath = path .. "." .. (key :: string)
        else
            activeTables[value] = nil
            return false, path .. " has unsupported key type: " .. keyType
        end

        if numberCount > 0 and stringCount > 0 then
            activeTables[value] = nil
            return false, path .. " mixes string and numeric keys."
        end

        local ok, err = checkSerializable(entry, childPath, activeTables)
        if not ok then
            activeTables[value] = nil
            return false, err
        end
    end

    activeTables[value] = nil

    if numberCount > 0 and numberCount ~= maxIndex then
        return false, path .. " is a sparse array (holes are unsupported in DataStores)."
    end

    return true, nil
end

--- Validates that `value` contains no cycles, NaN/Inf, userdata, metatables,
--- mixed tables, or sparse arrays before DataStore persistence.
function ValidationUtility.AssertDataStoreSerializable(value: unknown): (boolean, string?)
    return checkSerializable(value, "root", {})
end

--- Validates a supported schemaVersion within `[MIN_SUPPORTED, CURRENT]`.
function ValidationUtility.ValidateSchemaVersion(
    schemaVersion: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if
        not ValidationUtility.IsIntegerInRange(
            schemaVersion,
            SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION,
            SchemaConstants.CURRENT_SCHEMA_VERSION
        )
    then
        addIssue(
            issues,
            "schemaVersion",
            "InvalidSchemaVersion",
            string.format(
                "schemaVersion must be an integer in [%d, %d].",
                SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION,
                SchemaConstants.CURRENT_SCHEMA_VERSION
            )
        )
    end
    return buildReport(issues)
end

local function validateAttributeMapInternal(
    attributes: unknown,
    mode: "Base" | "Effective"
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(attributes) ~= "table" then
        addIssue(issues, "attributes", "InvalidType", "attributes must be a table.")
        return buildReport(issues)
    end

    local record = attributes :: { [unknown]: unknown }
    for key, _ in record do
        if typeof(key) ~= "string" or not ATTRIBUTE_SET[key :: string] then
            addIssue(
                issues,
                "attributes." .. tostring(key),
                "UnknownKey",
                "Unexpected attribute key: " .. tostring(key)
            )
        end
    end

    for _, rawAttrId in CharacterConstants.ATTRIBUTE_IDS do
        local value = record[rawAttrId]
        local path = "attributes." .. rawAttrId
        if not ValidationUtility.IsFiniteNumber(value) then
            addIssue(issues, path, "InvalidNumber", rawAttrId .. " must be a finite number.")
        elseif mode == "Base" then
            if
                not ValidationUtility.IsFiniteNumberInRange(
                    value,
                    CharacterConstants.ORDINARY_ATTRIBUTE_MIN,
                    CharacterConstants.ORDINARY_ATTRIBUTE_MAX
                )
            then
                addIssue(
                    issues,
                    path,
                    "OutOfRange",
                    string.format(
                        "%s base value must be in [%d, %d].",
                        rawAttrId,
                        CharacterConstants.ORDINARY_ATTRIBUTE_MIN,
                        CharacterConstants.ORDINARY_ATTRIBUTE_MAX
                    )
                )
            end
        end
    end

    return buildReport(issues)
end

--- Validates persisted base attributes (all 11 keys strictly within [1, 100]).
function ValidationUtility.ValidateBaseAttributeMap(
    attributes: unknown
): CommonTypes.ValidationReport
    return validateAttributeMapInternal(attributes, "Base")
end

--- Validates runtime-derived effective attributes (all 11 keys finite numbers).
function ValidationUtility.ValidateEffectiveAttributeMap(
    attributes: unknown
): CommonTypes.ValidationReport
    return validateAttributeMapInternal(attributes, "Effective")
end

--- Validates an ordinary SkillRecord: levels 0-6 use [0, 1); level 7 uses 0.
function ValidationUtility.ValidateSkillRecord(skill: unknown): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(skill) ~= "table" then
        addIssue(issues, "skill", "InvalidType", "skill must be a table.")
        return buildReport(issues)
    end

    local rec = skill :: { [unknown]: unknown }
    if not IdUtility.IsValidId(rec.id, "skl") then
        addIssue(issues, "skill.id", "InvalidId", "skill.id must be a valid skl_* id.")
    end
    if not isNonEmptyString(rec.templateId) then
        addIssue(issues, "skill.templateId", "InvalidTemplateId", "templateId is required.")
    end

    if
        not ValidationUtility.IsIntegerInRange(
            rec.level,
            CharacterConstants.MIN_SKILL_LEVEL,
            CharacterConstants.MAX_SKILL_LEVEL
        )
    then
        addIssue(issues, "skill.level", "InvalidLevel", "skill.level must be an integer 0-7.")
        return buildReport(issues)
    end

    local level = rec.level :: number
    if not ValidationUtility.IsFiniteNumber(rec.progressToNextLevel) then
        addIssue(
            issues,
            "skill.progressToNextLevel",
            "InvalidNumber",
            "progressToNextLevel must be a finite number."
        )
        return buildReport(issues)
    end

    local progress = rec.progressToNextLevel :: number
    if level == CharacterConstants.MAX_SKILL_LEVEL then
        if progress ~= 0 then
            addIssue(
                issues,
                "skill.progressToNextLevel",
                "TerminalProgressNonZero",
                "Level 7 skills must have progressToNextLevel == 0."
            )
        end
    else
        if progress < 0 or progress >= 1 then
            addIssue(
                issues,
                "skill.progressToNextLevel",
                "ProgressOutOfRange",
                "Levels 0-6 require 0 <= progressToNextLevel < 1."
            )
        end
    end

    return buildReport(issues)
end

--- Validates a TraitRecord and checks origin, manifestation, and discovery enums.
function ValidationUtility.ValidateTraitRecord(trait: unknown): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(trait) ~= "table" then
        addIssue(issues, "trait", "InvalidType", "trait must be a table.")
        return buildReport(issues)
    end

    local rec = trait :: { [unknown]: unknown }
    if not IdUtility.IsValidId(rec.id, "trt") then
        addIssue(issues, "trait.id", "InvalidId", "trait.id must be a valid trt_* id.")
    end
    if not isNonEmptyString(rec.templateId) then
        addIssue(issues, "trait.templateId", "InvalidTemplateId", "templateId is required.")
    end
    if typeof(rec.origin) ~= "string" or not TRAIT_ORIGIN_SET[rec.origin :: string] then
        addIssue(issues, "trait.origin", "InvalidOrigin", "Invalid trait origin.")
    end
    if
        typeof(rec.manifestationState) ~= "string"
        or not MANIFESTATION_SET[rec.manifestationState :: string]
    then
        addIssue(
            issues,
            "trait.manifestationState",
            "InvalidManifestation",
            "Invalid trait manifestationState."
        )
    end
    if
        typeof(rec.discoveryState) ~= "string"
        or not DISCOVERY_SET[rec.discoveryState :: string]
    then
        addIssue(
            issues,
            "trait.discoveryState",
            "InvalidDiscoveryState",
            "Invalid trait discoveryState."
        )
    end
    if not ValidationUtility.IsIntegerInRange(rec.acquiredYear, -1000000, 1000000) then
        addIssue(
            issues,
            "trait.acquiredYear",
            "InvalidYear",
            "acquiredYear must be a finite integer."
        )
    end

    return buildReport(issues)
end

--- Validates SupernaturalProgression (keeping rank & optional coreClass separate).
function ValidationUtility.ValidateSupernaturalProgression(
    supernatural: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(supernatural) ~= "table" then
        addIssue(issues, "supernatural", "InvalidType", "supernatural must be a table.")
        return buildReport(issues)
    end

    local rec = supernatural :: { [unknown]: unknown }
    if typeof(rec.rank) ~= "string" or not SUPERNATURAL_RANK_SET[rec.rank :: string] then
        addIssue(issues, "supernatural.rank", "InvalidRank", "Invalid SupernaturalRank.")
    end

    if rec.coreClass ~= nil then
        if
            typeof(rec.coreClass) ~= "string"
            or not SOUL_CORE_CLASS_SET[rec.coreClass :: string]
        then
            addIssue(issues, "supernatural.coreClass", "InvalidCoreClass", "Invalid SoulCoreClass.")
        end
    end

    if rec.aspect ~= nil then
        validateNamedRecord(rec.aspect, "asp", "supernatural.aspect", issues)
    end
    if rec.bloodline ~= nil then
        validateNamedRecord(rec.bloodline, "bld", "supernatural.bloodline", issues)
    end
    if rec.flaw ~= nil then
        validateNamedRecord(rec.flaw, "flw", "supernatural.flaw", issues)
    end

    if typeof(rec.abilities) ~= "table" then
        addIssue(
            issues,
            "supernatural.abilities",
            "InvalidType",
            "abilities must be an AbilityId-keyed table."
        )
    else
        for abilKey, abilVal in rec.abilities :: { [unknown]: unknown } do
            local abilPath = "supernatural.abilities[" .. tostring(abilKey) .. "]"
            if not IdUtility.IsValidId(abilKey, "abl") then
                addIssue(issues, abilPath, "InvalidId", "Ability key must be a valid abl_* id.")
            end
            validateNamedRecord(abilVal, "abl", abilPath, issues)
            if typeof(abilVal) == "table" and (abilVal :: { [unknown]: unknown }).id ~= abilKey then
                addIssue(
                    issues,
                    abilPath .. ".id",
                    "KeyMismatch",
                    "Ability record id must match its map key."
                )
            end
        end
    end

    return buildReport(issues)
end

--- Validates BiologicalParentage ground truth without requiring a parent ID when
--- `isParentageActuallyUnknown == false`.
function ValidationUtility.ValidateBiologicalParentage(
    parentage: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(parentage) ~= "table" then
        addIssue(
            issues,
            "biologicalParentage",
            "InvalidType",
            "biologicalParentage must be a table."
        )
        return buildReport(issues)
    end

    local rec = parentage :: { [unknown]: unknown }
    if typeof(rec.isParentageActuallyUnknown) ~= "boolean" then
        addIssue(
            issues,
            "biologicalParentage.isParentageActuallyUnknown",
            "InvalidType",
            "isParentageActuallyUnknown must be a boolean."
        )
        return buildReport(issues)
    end

    local isUnknown = rec.isParentageActuallyUnknown :: boolean
    if isUnknown then
        if rec.motherId ~= nil then
            addIssue(
                issues,
                "biologicalParentage.motherId",
                "UnknownParentageHasId",
                "motherId must be nil when isParentageActuallyUnknown is true."
            )
        end
        if rec.fatherId ~= nil then
            addIssue(
                issues,
                "biologicalParentage.fatherId",
                "UnknownParentageHasId",
                "fatherId must be nil when isParentageActuallyUnknown is true."
            )
        end
        return buildReport(issues)
    end

    if rec.motherId ~= nil and not IdUtility.IsValidId(rec.motherId, "char") then
        addIssue(
            issues,
            "biologicalParentage.motherId",
            "InvalidId",
            "motherId must be a valid char_* id."
        )
    end
    if rec.fatherId ~= nil and not IdUtility.IsValidId(rec.fatherId, "char") then
        addIssue(
            issues,
            "biologicalParentage.fatherId",
            "InvalidId",
            "fatherId must be a valid char_* id."
        )
    end
    if rec.motherId ~= nil and rec.fatherId ~= nil and rec.motherId == rec.fatherId then
        addIssue(
            issues,
            "biologicalParentage",
            "DuplicateParentId",
            "motherId and fatherId cannot reference the same character."
        )
    end

    return buildReport(issues)
end

--- Validates an EpistemicKnowledgeState table (`knowsBiologicalParentage` / `Lineage`).
function ValidationUtility.ValidateEpistemicKnowledgeState(
    knowledge: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(knowledge) ~= "table" then
        addIssue(issues, "knowledgeState", "InvalidType", "Knowledge state must be a table.")
        return buildReport(issues)
    end

    local rec = knowledge :: { [unknown]: unknown }
    if typeof(rec.knowsBiologicalParentage) ~= "boolean" then
        addIssue(
            issues,
            "knowledgeState.knowsBiologicalParentage",
            "InvalidType",
            "knowsBiologicalParentage must be a boolean."
        )
    end
    if typeof(rec.knowsBiologicalLineage) ~= "boolean" then
        addIssue(
            issues,
            "knowledgeState.knowsBiologicalLineage",
            "InvalidType",
            "knowsBiologicalLineage must be a boolean."
        )
    end

    return buildReport(issues)
end

--- Validates a character's persisted `knownAncestors` map. When `validCharacterIdSet`
--- is supplied during cross-record save validation, every ancestor key must resolve
--- to either an active character or an archived ancestor.
function ValidationUtility.ValidateKnownAncestorsMap(
    knownAncestors: unknown,
    validCharacterIdSet: { [string]: boolean }?
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(knownAncestors) ~= "table" then
        addIssue(issues, "knownAncestors", "InvalidType", "knownAncestors must be a table.")
        return buildReport(issues)
    end

    for ancestorKey, entry in knownAncestors :: { [unknown]: unknown } do
        local entryPath = "knownAncestors[" .. tostring(ancestorKey) .. "]"
        if not IdUtility.IsValidId(ancestorKey, "char") then
            addIssue(
                issues,
                entryPath,
                "InvalidCharacterId",
                "knownAncestors keys must be valid char_* IDs."
            )
        elseif validCharacterIdSet ~= nil and not validCharacterIdSet[ancestorKey :: string] then
            addIssue(
                issues,
                entryPath,
                "UnresolvedAncestorReference",
                "knownAncestors key must resolve to an active character or archived ancestor."
            )
        end

        local stateReport = ValidationUtility.ValidateEpistemicKnowledgeState(entry)
        for _, issue in stateReport.issues do
            addIssue(issues, entryPath .. "." .. issue.path, issue.code, issue.message)
        end
    end

    return buildReport(issues)
end

--- Validates a household's authoritative `socialLinks` array.
function ValidationUtility.ValidateHouseholdSocialLinks(
    householdId: unknown,
    socialLinks: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if not IdUtility.IsValidId(householdId, "hhld") then
        addIssue(issues, "householdId", "InvalidId", "householdId must be a valid hhld_* id.")
    end
    if typeof(socialLinks) ~= "table" then
        addIssue(issues, "socialLinks", "InvalidType", "socialLinks must be an array.")
        return buildReport(issues)
    end

    local seenIds: { [string]: boolean } = {}
    for index, rawLink in socialLinks :: { [unknown]: unknown } do
        local path = "socialLinks[" .. tostring(index) .. "]"
        if typeof(rawLink) ~= "table" then
            addIssue(issues, path, "InvalidType", "Each social link must be a table.")
            continue
        end
        local link = rawLink :: { [unknown]: unknown }

        if not IdUtility.IsValidId(link.relationshipId, "rel") then
            addIssue(issues, path .. ".relationshipId", "InvalidId", "Invalid rel_* id.")
        else
            local relId = link.relationshipId :: string
            if seenIds[relId] then
                addIssue(
                    issues,
                    path .. ".relationshipId",
                    "DuplicateRelationshipId",
                    "Duplicate relationshipId: " .. relId
                )
            end
            seenIds[relId] = true
        end

        if link.householdId ~= householdId then
            addIssue(
                issues,
                path .. ".householdId",
                "HouseholdMismatch",
                "Link householdId must match owning householdId."
            )
        end
        if not IdUtility.IsValidId(link.subjectCharacterId, "char") then
            addIssue(issues, path .. ".subjectCharacterId", "InvalidId", "Invalid char_* id.")
        end
        if not IdUtility.IsValidId(link.targetCharacterId, "char") then
            addIssue(issues, path .. ".targetCharacterId", "InvalidId", "Invalid char_* id.")
        end
        if link.subjectCharacterId ~= nil and link.subjectCharacterId == link.targetCharacterId then
            addIssue(issues, path, "SelfRelationship", "Character cannot link to itself.")
        end
        if
            typeof(link.relationKind) ~= "string"
            or not RELATION_KIND_SET[link.relationKind :: string]
        then
            addIssue(issues, path .. ".relationKind", "InvalidRelationKind", "Invalid kind.")
        end
        if typeof(link.isAdoptive) ~= "boolean" then
            addIssue(issues, path .. ".isAdoptive", "InvalidType", "isAdoptive must be boolean.")
        end
        if typeof(link.isLegalGuardian) ~= "boolean" then
            addIssue(
                issues,
                path .. ".isLegalGuardian",
                "InvalidType",
                "isLegalGuardian must be boolean."
            )
        end
        if not ValidationUtility.IsIntegerInRange(link.startYear, -1000000, 1000000) then
            addIssue(issues, path .. ".startYear", "InvalidYear", "Invalid startYear.")
        elseif link.endYear ~= nil then
            if not ValidationUtility.IsIntegerInRange(link.endYear, -1000000, 1000000) then
                addIssue(issues, path .. ".endYear", "InvalidYear", "Invalid endYear.")
            elseif (link.endYear :: number) < (link.startYear :: number) then
                addIssue(issues, path .. ".endYear", "YearOrder", "endYear < startYear.")
            end
        end
    end

    return buildReport(issues)
end

--- Validates a ChronicleEntry record (`Personal` or `Family` scope).
function ValidationUtility.ValidateChronicleEntry(entry: unknown): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(entry) ~= "table" then
        addIssue(issues, "chronicleEntry", "InvalidType", "ChronicleEntry must be a table.")
        return buildReport(issues)
    end

    local rec = entry :: { [unknown]: unknown }
    if not IdUtility.IsValidId(rec.id, "chr") then
        addIssue(issues, "chronicleEntry.id", "InvalidId", "Invalid chr_* id.")
    end
    if not ValidationUtility.IsIntegerInRange(rec.year, -1000000, 1000000) then
        addIssue(issues, "chronicleEntry.year", "InvalidYear", "Invalid chronicle year.")
    end
    if typeof(rec.scope) ~= "string" or not CHRONICLE_SCOPE_SET[rec.scope :: string] then
        addIssue(issues, "chronicleEntry.scope", "InvalidScope", "Invalid chronicle scope.")
    end
    if not isNonEmptyString(rec.eventKey) then
        addIssue(issues, "chronicleEntry.eventKey", "InvalidEventKey", "eventKey is required.")
    end
    if typeof(rec.summary) ~= "string" then
        addIssue(issues, "chronicleEntry.summary", "InvalidType", "summary must be a string.")
    end
    if typeof(rec.actorIds) ~= "table" then
        addIssue(issues, "chronicleEntry.actorIds", "InvalidType", "actorIds must be an array.")
    else
        local actorsTable = rec.actorIds :: { [unknown]: unknown }
        local actorCount = 0
        local maxIndex = 0
        local hasNonArrayKey = false

        for key, _ in actorsTable do
            if
                typeof(key) == "number"
                and ValidationUtility.IsFiniteNumber(key)
                and math.floor(key) == key
                and key >= 1
            then
                actorCount += 1
                if key > maxIndex then
                    maxIndex = key
                end
            else
                hasNonArrayKey = true
                addIssue(
                    issues,
                    "chronicleEntry.actorIds",
                    "InvalidArrayKey",
                    "actorIds must use positive integer array keys."
                )
                break
            end
        end

        if not hasNonArrayKey and actorCount ~= maxIndex then
            addIssue(
                issues,
                "chronicleEntry.actorIds",
                "SparseArray",
                "actorIds array cannot contain sparse holes."
            )
        end

        local function validateActorIdAt(index: unknown, actorId: unknown)
            if not IdUtility.IsValidId(actorId, "char") then
                addIssue(
                    issues,
                    "chronicleEntry.actorIds[" .. tostring(index) .. "]",
                    "InvalidId",
                    "actorIds must contain valid char_* IDs."
                )
            end
        end

        if not hasNonArrayKey and actorCount == maxIndex then
            for index = 1, maxIndex do
                validateActorIdAt(index, actorsTable[index])
            end
        else
            for index, actorId in actorsTable do
                validateActorIdAt(index, actorId)
            end
        end
    end

    return buildReport(issues)
end

local function validateChronicleContainer(
    chronicle: unknown,
    rootName: string,
    ownerField: string,
    ownerPrefix: CommonTypes.IdPrefix,
    expectedOwnerId: string?,
    expectedScope: string
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(chronicle) ~= "table" then
        addIssue(issues, rootName, "InvalidType", rootName .. " must be a table.")
        return buildReport(issues)
    end

    local rec = chronicle :: { [unknown]: unknown }
    local rawOwnerId = rec[ownerField]
    if not IdUtility.IsValidId(rawOwnerId, ownerPrefix) then
        addIssue(
            issues,
            rootName .. "." .. ownerField,
            "InvalidId",
            string.format("%s must be a valid %s_* id.", ownerField, ownerPrefix)
        )
    elseif expectedOwnerId ~= nil and rawOwnerId ~= expectedOwnerId then
        addIssue(
            issues,
            rootName .. "." .. ownerField,
            "OwnerMismatch",
            ownerField .. " must match owning record id."
        )
    end

    if typeof(rec.entries) ~= "table" then
        addIssue(issues, rootName .. ".entries", "InvalidType", "entries must be an array.")
        return buildReport(issues)
    end

    local entriesTable = rec.entries :: { [unknown]: unknown }
    local entryCount = 0
    local maxIndex = 0
    local hasNonArrayKey = false

    for key, _ in entriesTable do
        if not ValidationUtility.IsIntegerInRange(key, 1, 10000000) then
            hasNonArrayKey = true
            addIssue(
                issues,
                rootName .. ".entries",
                "InvalidArrayKey",
                "entries must use positive integer array keys."
            )
            break
        end
        local numKey = key :: number
        entryCount += 1
        if numKey > maxIndex then
            maxIndex = numKey
        end
    end

    if not hasNonArrayKey and entryCount ~= maxIndex then
        addIssue(
            issues,
            rootName .. ".entries",
            "SparseArray",
            "entries array cannot contain sparse holes."
        )
    end

    local seenEntryIds: { [string]: boolean } = {}
    local function validateEntryAt(index: unknown, entryValue: unknown)
        local entryPath = rootName .. ".entries[" .. tostring(index) .. "]"
        local entryReport = ValidationUtility.ValidateChronicleEntry(entryValue)
        for _, issue in entryReport.issues do
            addIssue(issues, entryPath .. "." .. issue.path, issue.code, issue.message)
        end

        if typeof(entryValue) == "table" then
            local entryRec = entryValue :: { [unknown]: unknown }
            if entryRec.scope ~= expectedScope then
                addIssue(
                    issues,
                    entryPath .. ".scope",
                    "ScopeMismatch",
                    "Chronicle entry scope must be " .. expectedScope .. "."
                )
            end
            if IdUtility.IsValidId(entryRec.id, "chr") then
                local entryId = entryRec.id :: string
                if seenEntryIds[entryId] then
                    addIssue(
                        issues,
                        entryPath .. ".id",
                        "DuplicateChronicleEntryId",
                        "Duplicate chronicle entry id: " .. entryId
                    )
                end
                seenEntryIds[entryId] = true
            end
        end
    end

    if not hasNonArrayKey and entryCount == maxIndex then
        for index = 1, maxIndex do
            validateEntryAt(index, entriesTable[index])
        end
    else
        for key, entryValue in entriesTable do
            validateEntryAt(key, entryValue)
        end
    end

    return buildReport(issues)
end

--- Validates a PersonalChronicle (`characterId` + dense `"Personal"` entries array).
function ValidationUtility.ValidatePersonalChronicle(
    chronicle: unknown,
    expectedCharacterId: CommonTypes.CharacterId?
): CommonTypes.ValidationReport
    return validateChronicleContainer(
        chronicle,
        "personalChronicle",
        "characterId",
        "char",
        expectedCharacterId,
        CharacterConstants.CHRONICLE_SCOPES.Personal
    )
end

--- Validates a FamilyChronicle (`legacyId` + dense `"Family"` entries array).
function ValidationUtility.ValidateFamilyChronicle(
    chronicle: unknown,
    expectedLegacyId: CommonTypes.LegacyId?
): CommonTypes.ValidationReport
    return validateChronicleContainer(
        chronicle,
        "familyChronicle",
        "legacyId",
        "leg",
        expectedLegacyId,
        CharacterConstants.CHRONICLE_SCOPES.Family
    )
end

--- Validates a compact AncestorArchiveEntry (requiring authoritative biologicalLineageId).
function ValidationUtility.ValidateAncestorArchiveEntry(
    entry: unknown
): CommonTypes.ValidationReport
    local issues: { CommonTypes.ValidationIssue } = {}
    if typeof(entry) ~= "table" then
        addIssue(issues, "ancestorEntry", "InvalidType", "AncestorArchiveEntry must be a table.")
        return buildReport(issues)
    end

    local rec = entry :: { [unknown]: unknown }
    if not IdUtility.IsValidId(rec.characterId, "char") then
        addIssue(issues, "ancestorEntry.characterId", "InvalidId", "Invalid char_* id.")
    end
    if not isNonEmptyString(rec.fullName) then
        addIssue(issues, "ancestorEntry.fullName", "InvalidName", "fullName is required.")
    end
    if not ValidationUtility.IsIntegerInRange(rec.birthYear, -1000000, 1000000) then
        addIssue(issues, "ancestorEntry.birthYear", "InvalidYear", "Invalid birthYear.")
    end
    if not ValidationUtility.IsIntegerInRange(rec.deathYear, -1000000, 1000000) then
        addIssue(issues, "ancestorEntry.deathYear", "InvalidYear", "Invalid deathYear.")
    elseif
        ValidationUtility.IsIntegerInRange(rec.birthYear, -1000000, 1000000)
        and (rec.deathYear :: number) < (rec.birthYear :: number)
    then
        addIssue(issues, "ancestorEntry.deathYear", "YearOrder", "deathYear < birthYear.")
    end
    if not IdUtility.IsValidId(rec.biologicalLineageId, "blin") then
        addIssue(
            issues,
            "ancestorEntry.biologicalLineageId",
            "InvalidId",
            "biologicalLineageId must be a valid blin_* id."
        )
    end
    if not IdUtility.IsValidId(rec.lastHouseholdId, "hhld") then
        addIssue(
            issues,
            "ancestorEntry.lastHouseholdId",
            "InvalidId",
            "lastHouseholdId must be a valid hhld_* id."
        )
    end
    if not IdUtility.IsValidId(rec.legacyId, "leg") then
        addIssue(issues, "ancestorEntry.legacyId", "InvalidId", "Invalid leg_* id.")
    end
    if
        typeof(rec.highestRank) ~= "string"
        or not SUPERNATURAL_RANK_SET[rec.highestRank :: string]
    then
        addIssue(
            issues,
            "ancestorEntry.highestRank",
            "InvalidRank",
            "highestRank must be a valid SupernaturalRank."
        )
    end
    if
        rec.inheritedBloodlineId ~= nil
        and not IdUtility.IsValidId(rec.inheritedBloodlineId, "bld")
    then
        addIssue(
            issues,
            "ancestorEntry.inheritedBloodlineId",
            "InvalidId",
            "inheritedBloodlineId must be a valid bld_* id."
        )
    end
    if rec.notableSummary ~= nil and typeof(rec.notableSummary) ~= "string" then
        addIssue(
            issues,
            "ancestorEntry.notableSummary",
            "InvalidType",
            "notableSummary must be a string."
        )
    end

    local parentageReport = ValidationUtility.ValidateBiologicalParentage(rec.biologicalParentage)
    for _, issue in parentageReport.issues do
        addIssue(issues, "ancestorEntry." .. issue.path, issue.code, issue.message)
    end

    return buildReport(issues)
end

return table.freeze(ValidationUtility)

end

__modules["ServerScriptService.Types.ServerCharacterTypes"] = function(script, require, game)
--!strict

--[[
    ServerCharacterTypes
    --------------------
    SERVER-ONLY schemas for persistence, hidden potential, latent trait seeds,
    epistemic knowledge separation, household relationship ownership, legacy
    archives, and runtime client-projection inputs. Never replicate to clients.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")

local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local CharacterTypes = require(Types:WaitForChild("CharacterTypes"))
local FamilyAndChronicleTypes = require(Types:WaitForChild("FamilyAndChronicleTypes"))

export type TraitSeedId = string

-- Provisional finite-number placeholders for hidden potential variables.
-- Ranges, scales, and generation formulas remain undecided.
export type ProvisionalPotential = number
export type ProvisionalAffinity = number
export type ProvisionalAdaptability = number
export type ProvisionalResonance = number

-- Pre-manifestation hidden seed only. Removed when converted into a TraitRecord.
export type LatentTraitSeed = {
    seedId: TraitSeedId,
    traitTemplateId: string,
    origin: CharacterTypes.TraitOrigin,
    inheritedFromCharacterId: CommonTypes.CharacterId?,
}

export type HiddenPotentialProfile = {
    potential: ProvisionalPotential,
    affinity: ProvisionalAffinity,
    adaptability: ProvisionalAdaptability,
    resonance: ProvisionalResonance,
    latentTraitSeeds: { [TraitSeedId]: LatentTraitSeed },
}

export type EpistemicKnowledgeState = {
    knowsBiologicalParentage: boolean,
    knowsBiologicalLineage: boolean,
}

export type CharacterKnowledgeRecord = {
    -- Concept A: What this living character knows about their OWN parentage & lineage.
    selfKnowledge: EpistemicKnowledgeState,
    -- Concept B: What this living character personally knows about each ancestor,
    -- keyed by ancestor CharacterId. Persists across save/reload; never inherits an
    -- ancestor's archived self-knowledge or another family member's knowledge.
    knownAncestors: { [CommonTypes.CharacterId]: EpistemicKnowledgeState },
}

export type ServerCharacterRecord = {
    id: CommonTypes.CharacterId,
    fullName: string,
    birthYear: CommonTypes.LifeYear,
    biologicalLineageId: CommonTypes.BiologicalLineageId,
    householdId: CommonTypes.HouseholdId,
    legacyId: CommonTypes.LegacyId,
    -- Sole persisted attribute table (provisional 1-100); effective values are runtime-only.
    baseAttributes: CharacterTypes.AttributeMap,
    skills: { [CommonTypes.SkillId]: CharacterTypes.SkillRecord },
    -- Sole authoritative collection of actual TraitRecords on the character.
    traits: { [CommonTypes.TraitId]: CharacterTypes.TraitRecord },
    supernatural: CharacterTypes.SupernaturalProgression,
    biologicalParentage: FamilyAndChronicleTypes.BiologicalParentage,
    personalChronicle: FamilyAndChronicleTypes.PersonalChronicle,
    knowledge: CharacterKnowledgeRecord,
    hiddenPotential: HiddenPotentialProfile,
}

export type ServerHouseholdRecord = {
    householdId: CommonTypes.HouseholdId,
    name: string,
    -- Living/active household members only; archived characters are removed on archival.
    memberIds: { CommonTypes.CharacterId },
    -- Sole authoritative store for social/legal family relationships.
    socialLinks: { FamilyAndChronicleTypes.SocialFamilyLink },
}

export type ServerLegacyRecord = {
    legacyId: CommonTypes.LegacyId,
    lineageName: string,
    familyChronicle: FamilyAndChronicleTypes.FamilyChronicle,
    ancestorArchive: { [CommonTypes.CharacterId]: FamilyAndChronicleTypes.AncestorArchiveEntry },
    -- Optional historical preservation of each archived ancestor's OWN self-knowledge
    -- (Concept A). Never substituted for any living character's `knownAncestors`.
    archivedCharacterSelfKnowledge: { [CommonTypes.CharacterId]: EpistemicKnowledgeState },
}

export type ServerSaveEnvelope = {
    schemaVersion: CommonTypes.SchemaVersion,
    currentYear: CommonTypes.LifeYear,
    activeCharacterId: CommonTypes.CharacterId?,
    characters: { [CommonTypes.CharacterId]: ServerCharacterRecord },
    households: { [CommonTypes.HouseholdId]: ServerHouseholdRecord },
    legacies: { [CommonTypes.LegacyId]: ServerLegacyRecord },
}

-- Runtime projection inputs derived from persisted state + calculated attributes.
export type CharacterRuntimeContext = {
    character: ServerCharacterRecord,
    effectiveAttributes: CharacterTypes.AttributeMap,
    currentAge: CommonTypes.LifeAge,
}

export type DerivedKnowledgeInput = {
    knowsOwnBiologicalParentage: boolean,
    knowsOwnBiologicalLineage: boolean,
    knownAncestors: { [CommonTypes.CharacterId]: EpistemicKnowledgeState },
}

export type ClientProjectionInput = {
    currentYear: CommonTypes.LifeYear,
    characterContext: CharacterRuntimeContext,
    currentHousehold: ServerHouseholdRecord,
    -- Cross-household query slice of links involving character.id, preserving original
    -- householdId and subject/target directionality without duplicating server links.
    resolvedSocialLinks: { FamilyAndChronicleTypes.SocialFamilyLink },
    legacy: ServerLegacyRecord,
    resolvedKnowledge: DerivedKnowledgeInput,
}

return table.freeze({})

end

__modules["ServerScriptService.Types.PersistenceTypes"] = function(script, require, game)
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

end

__modules["ServerScriptService.Database.PersistenceConfig"] = function(script, require, game)
--!strict

--[[
    PersistenceConfig
    -----------------
    SERVER-ONLY DataStore persistence configuration constants, lease and monotonic
    safety timings, request budget reserves, provisional payload diagnostics bounds,
    retry schedules, and Studio isolation flags. Validated eagerly at load time.
]]

local KIB = 1024
local MIB = 1024 * KIB

local ROBLOX_MAX_KEY_LENGTH = 50
local ROBLOX_MAX_BIND_TO_CLOSE_SECONDS = 30
local MAX_UINT64_DIGIT_LENGTH = 20

local PersistenceConfig = {}

-- Stable DataStore identity without a schema-version suffix; upgrades use migrations.
PersistenceConfig.STORE_NAME = "ShadowLife_PlayerSaves"
PersistenceConfig.PRODUCTION_SCOPE = "global"
PersistenceConfig.STUDIO_ISOLATED_SCOPE = "studio_dev"
PersistenceConfig.KEY_PREFIX = "sls_p_"
PersistenceConfig.MAX_DATASTORE_KEY_LENGTH = ROBLOX_MAX_KEY_LENGTH

-- Session lease, renewal, and monotonic local safety deadline (seconds).
PersistenceConfig.SESSION_LEASE_SECONDS = 300
PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS = 90
PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS = 240
PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS = 150

-- Bounded fast-rejoin lock-contention retry schedule (~8-10 seconds total).
PersistenceConfig.JOIN_CONTENTION_MAX_ATTEMPTS = 4
PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS = 2.5
PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS = 0.4

-- Background deferral reserves checked against StandardRead & StandardWrite budgets.
PersistenceConfig.BACKGROUND_STANDARD_READ_RESERVE = 10
PersistenceConfig.BACKGROUND_STANDARD_WRITE_RESERVE = 10

-- Provisional runtime uncompressed JSON preflight thresholds (never auto-trim history).
PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES = 2 * MIB
PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES = 3 * MIB
PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES = math.floor(3.75 * MIB)

-- Bounded exponential backoff, jitter, and verification retry parameters.
PersistenceConfig.MAX_WRITE_ATTEMPTS = 4
PersistenceConfig.RETRY_BASE_DELAY_SECONDS = 1
PersistenceConfig.RETRY_MAX_DELAY_SECONDS = 8
PersistenceConfig.RETRY_JITTER_SECONDS = 0.5
PersistenceConfig.VERIFICATION_READ_MAX_ATTEMPTS = 2
PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS = 0.5

-- Shutdown flush watchdog inside Roblox's 30-second BindToClose ceiling.
PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS = 20

-- Automatic Studio mock fallback stays off; automated tests inject MockDataStore.
PersistenceConfig.ALLOW_STUDIO_MOCK_FALLBACK = false

local function assertPositiveNumber(value: number, name: string)
    assert(
        typeof(value) == "number" and value == value and value > 0 and value < math.huge,
        name .. " must be a finite positive number."
    )
end

local function assertNonNegativeNumber(value: number, name: string)
    assert(
        typeof(value) == "number" and value == value and value >= 0 and value < math.huge,
        name .. " must be a finite non-negative number."
    )
end

local function assertIntegerRange(value: number, minVal: number, maxVal: number, name: string)
    assertPositiveNumber(value, name)
    assert(math.floor(value) == value, name .. " must be an integer.")
    assert(value >= minVal and value <= maxVal, name .. " is out of allowed bounds.")
end

local function validateConfiguration()
    assert(
        typeof(PersistenceConfig.STORE_NAME) == "string"
            and #PersistenceConfig.STORE_NAME > 0
            and #PersistenceConfig.STORE_NAME <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "STORE_NAME must be 1-50 characters."
    )
    assert(
        typeof(PersistenceConfig.PRODUCTION_SCOPE) == "string"
            and #PersistenceConfig.PRODUCTION_SCOPE > 0
            and #PersistenceConfig.PRODUCTION_SCOPE
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "PRODUCTION_SCOPE must be 1-50 characters."
    )
    assert(
        typeof(PersistenceConfig.STUDIO_ISOLATED_SCOPE) == "string"
            and #PersistenceConfig.STUDIO_ISOLATED_SCOPE > 0
            and #PersistenceConfig.STUDIO_ISOLATED_SCOPE
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "STUDIO_ISOLATED_SCOPE must be 1-50 characters."
    )
    assert(
        PersistenceConfig.STUDIO_ISOLATED_SCOPE ~= PersistenceConfig.PRODUCTION_SCOPE,
        "STUDIO_ISOLATED_SCOPE must remain distinct from PRODUCTION_SCOPE."
    )
    assert(
        typeof(PersistenceConfig.KEY_PREFIX) == "string"
            and #PersistenceConfig.KEY_PREFIX > 0
            and (#PersistenceConfig.KEY_PREFIX + MAX_UINT64_DIGIT_LENGTH)
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "KEY_PREFIX must leave enough room within 50 chars for 64-bit UserIds."
    )

    assertPositiveNumber(PersistenceConfig.SESSION_LEASE_SECONDS, "SESSION_LEASE_SECONDS")
    assertPositiveNumber(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS"
    )
    assertPositiveNumber(
        PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS,
        "LOCAL_SAFETY_WINDOW_SECONDS"
    )
    assertPositiveNumber(PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS, "AUTOSAVE_INTERVAL_SECONDS")

    assert(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS < PersistenceConfig.SESSION_LEASE_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS must be strictly less than SESSION_LEASE_SECONDS."
    )
    assert(
        PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS < PersistenceConfig.SESSION_LEASE_SECONDS,
        "LOCAL_SAFETY_WINDOW_SECONDS must be strictly less than SESSION_LEASE_SECONDS."
    )
    assert(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS
            < PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS must run before LOCAL_SAFETY_WINDOW_SECONDS."
    )

    assertIntegerRange(
        PersistenceConfig.JOIN_CONTENTION_MAX_ATTEMPTS,
        1,
        10,
        "JOIN_CONTENTION_MAX_ATTEMPTS"
    )
    assertPositiveNumber(
        PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS,
        "JOIN_CONTENTION_RETRY_DELAY_SECONDS"
    )
    assert(
        PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS <= 15,
        "JOIN_CONTENTION_RETRY_DELAY_SECONDS must stay bounded."
    )
    assertNonNegativeNumber(
        PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS,
        "JOIN_CONTENTION_JITTER_SECONDS"
    )
    assert(
        PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS <= 5,
        "JOIN_CONTENTION_JITTER_SECONDS must stay bounded."
    )

    assertNonNegativeNumber(
        PersistenceConfig.BACKGROUND_STANDARD_READ_RESERVE,
        "BACKGROUND_STANDARD_READ_RESERVE"
    )
    assertNonNegativeNumber(
        PersistenceConfig.BACKGROUND_STANDARD_WRITE_RESERVE,
        "BACKGROUND_STANDARD_WRITE_RESERVE"
    )

    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES,
        "PROVISIONAL_WARN_PAYLOAD_BYTES"
    )
    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES,
        "PROVISIONAL_CRITICAL_PAYLOAD_BYTES"
    )
    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES,
        "PROVISIONAL_HARD_PREFLIGHT_BYTES"
    )
    assert(
        PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES
            < PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES,
        "PROVISIONAL_WARN_PAYLOAD_BYTES must be below PROVISIONAL_CRITICAL_PAYLOAD_BYTES."
    )
    assert(
        PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES
            < PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES,
        "PROVISIONAL_CRITICAL_PAYLOAD_BYTES must be below PROVISIONAL_HARD_PREFLIGHT_BYTES."
    )
    assert(
        PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES <= 4 * MIB,
        "PROVISIONAL_HARD_PREFLIGHT_BYTES must not exceed 4 MiB."
    )

    assertIntegerRange(PersistenceConfig.MAX_WRITE_ATTEMPTS, 1, 10, "MAX_WRITE_ATTEMPTS")
    assertPositiveNumber(PersistenceConfig.RETRY_BASE_DELAY_SECONDS, "RETRY_BASE_DELAY_SECONDS")
    assertPositiveNumber(PersistenceConfig.RETRY_MAX_DELAY_SECONDS, "RETRY_MAX_DELAY_SECONDS")
    assert(
        PersistenceConfig.RETRY_BASE_DELAY_SECONDS <= PersistenceConfig.RETRY_MAX_DELAY_SECONDS,
        "RETRY_BASE_DELAY_SECONDS must not exceed RETRY_MAX_DELAY_SECONDS."
    )
    assert(
        PersistenceConfig.RETRY_MAX_DELAY_SECONDS <= 30,
        "RETRY_MAX_DELAY_SECONDS must stay bounded at <= 30s."
    )
    assertNonNegativeNumber(PersistenceConfig.RETRY_JITTER_SECONDS, "RETRY_JITTER_SECONDS")
    assert(PersistenceConfig.RETRY_JITTER_SECONDS <= 5, "RETRY_JITTER_SECONDS must stay bounded.")

    assertIntegerRange(
        PersistenceConfig.VERIFICATION_READ_MAX_ATTEMPTS,
        1,
        5,
        "VERIFICATION_READ_MAX_ATTEMPTS"
    )
    assertPositiveNumber(
        PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS,
        "VERIFICATION_READ_DELAY_SECONDS"
    )
    assert(
        PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS <= 5,
        "VERIFICATION_READ_DELAY_SECONDS must stay bounded."
    )

    assertPositiveNumber(
        PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS,
        "BIND_TO_CLOSE_WATCHDOG_SECONDS"
    )
    assert(
        PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS < ROBLOX_MAX_BIND_TO_CLOSE_SECONDS,
        "BIND_TO_CLOSE_WATCHDOG_SECONDS must be strictly under Roblox's 30s BindToClose limit."
    )
    assert(
        typeof(PersistenceConfig.ALLOW_STUDIO_MOCK_FALLBACK) == "boolean",
        "ALLOW_STUDIO_MOCK_FALLBACK must be a boolean."
    )
end

validateConfiguration()

return table.freeze(PersistenceConfig)

end

__modules["ServerScriptService.Database.StorageKeyUtility"] = function(script, require, game)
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

end

__modules["ServerScriptService.Database.SaveSerializer"] = function(script, require, game)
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

end

__modules["ServerScriptService.Database.ServerSaveValidator"] = function(script, require, game)
--!strict

--[[
    ServerSaveValidator
    -------------------
    SERVER-ONLY pure structural, schema-version, header, integrity-counter, and
    cross-record invariant validator for StoredPlayerRecord and ServerSaveEnvelope.
    Reuses SaveSerializer.CheckDataStoreSafe before full validation. Never mutates
    records, never repairs corruption, and never deletes historical entries.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = Shared:WaitForChild("Constants")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local CharacterConstants = require(Constants:WaitForChild("CharacterConstants"))
local SchemaConstants = require(Constants:WaitForChild("SchemaConstants"))
local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local IdUtility = require(Utilities:WaitForChild("IdUtility"))
local ValidationUtility = require(Utilities:WaitForChild("ValidationUtility"))

local Database = script.Parent
local ServerScriptService = Database.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")

local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

-- Provisional limits aligned with ValidationUtility and SaveSerializer.
local MIN_LIFE_YEAR = -1000000
local MAX_LIFE_YEAR = 1000000
local MAX_ARRAY_LENGTH = 10000000

export type SchemaVersionStatus =
    | "SupportedCurrent"
    | "NeedsMigration"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"
    | "CorruptSchemaVersion"

export type SchemaVersionClassification = {
    status: SchemaVersionStatus,
    schemaVersion: number?,
    issue: CommonTypes.ValidationIssue?,
}

export type RecordHeaderReport = {
    isValid: boolean,
    recordState: PersistenceTypes.RecordState?,
    ownerUserId: number?,
    saveRevision: number?,
    lastWriteOpId: string?,
    hasSessionLock: boolean,
    schemaClassification: SchemaVersionClassification?,
    issues: { CommonTypes.ValidationIssue },
}

local STORED_RECORD_KEYS: { [string]: boolean } = table.freeze({
    recordState = true,
    meta = true,
    sessionLock = true,
    integrityCounters = true,
    envelope = true,
})
local STORED_RECORD_KEY_COUNT = 5

local META_KEYS: { [string]: boolean } = table.freeze({
    ownerUserId = true,
    createdAtUnix = true,
    updatedAtUnix = true,
    saveRevision = true,
    lastWriteOpId = true,
    lastSavedPlaceVersion = true,
})
local META_KEY_COUNT = 6

local LOCK_KEYS: { [string]: boolean } = table.freeze({
    sessionId = true,
    serverJobId = true,
    acquiredAtUnix = true,
    heartbeatAtUnix = true,
    expiresAtUnix = true,
})
local LOCK_KEY_COUNT = 5

local COUNTER_KEYS: { [string]: boolean } = table.freeze({
    activeCharacterCount = true,
    householdCount = true,
    legacyCount = true,
    archivedAncestorCount = true,
})
local COUNTER_KEY_COUNT = 4

local ENVELOPE_KEYS: { [string]: boolean } = table.freeze({
    schemaVersion = true,
    currentYear = true,
    activeCharacterId = true,
    characters = true,
    households = true,
    legacies = true,
})

local CHARACTER_KEYS: { [string]: boolean } = table.freeze({
    id = true,
    fullName = true,
    birthYear = true,
    biologicalLineageId = true,
    householdId = true,
    legacyId = true,
    baseAttributes = true,
    skills = true,
    traits = true,
    supernatural = true,
    biologicalParentage = true,
    personalChronicle = true,
    knowledge = true,
    hiddenPotential = true,
})

local HOUSEHOLD_KEYS: { [string]: boolean } = table.freeze({
    householdId = true,
    name = true,
    memberIds = true,
    socialLinks = true,
})

local LEGACY_KEYS: { [string]: boolean } = table.freeze({
    legacyId = true,
    lineageName = true,
    familyChronicle = true,
    ancestorArchive = true,
    archivedCharacterSelfKnowledge = true,
})

local KNOWLEDGE_KEYS: { [string]: boolean } = table.freeze({
    selfKnowledge = true,
    knownAncestors = true,
})

local HIDDEN_POTENTIAL_KEYS: { [string]: boolean } = table.freeze({
    potential = true,
    affinity = true,
    adaptability = true,
    resonance = true,
    latentTraitSeeds = true,
})

local LATENT_SEED_KEYS: { [string]: boolean } = table.freeze({
    seedId = true,
    traitTemplateId = true,
    origin = true,
    inheritedFromCharacterId = true,
})

local TRAIT_ORIGIN_SET: { [string]: boolean } = {}
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Inborn] = true
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Inherited] = true
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Acquired] = true
table.freeze(TRAIT_ORIGIN_SET)

local ServerSaveValidator = {}

local function addIssue(
    issues: { CommonTypes.ValidationIssue },
    path: string,
    code: string,
    message: string
)
    table.insert(issues, {
        path = path,
        code = code,
        message = message,
    })
end

local function appendPrefixedIssues(
    target: { CommonTypes.ValidationIssue },
    prefix: string,
    source: { CommonTypes.ValidationIssue }
)
    for _, issue in source do
        addIssue(target, prefix .. "." .. issue.path, issue.code, issue.message)
    end
end

local function buildReport(issues: { CommonTypes.ValidationIssue }): CommonTypes.ValidationReport
    return {
        isValid = #issues == 0,
        issues = issues,
    }
end

local function isNonEmptyString(value: unknown): boolean
    return typeof(value) == "string" and #value > 0
end

local function isNonNegativeFinite(value: unknown): boolean
    return ValidationUtility.IsFiniteNumber(value) and (value :: number) >= 0
end

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function checkAllowedKeys(
    tbl: { [unknown]: unknown },
    allowedKeys: { [string]: boolean },
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if hasMetatable(tbl) then
        addIssue(issues, basePath, "HasMetatable", basePath .. " cannot have a metatable.")
        return
    end

    for key, _ in tbl do
        if typeof(key) ~= "string" or not allowedKeys[key :: string] then
            addIssue(
                issues,
                basePath .. "." .. tostring(key),
                "UnexpectedKey",
                "Unexpected field in " .. basePath .. ": " .. tostring(key)
            )
        end
    end
end

local function checkAllowedKeysBounded(
    tbl: { [unknown]: unknown },
    allowedKeys: { [string]: boolean },
    allowedKeyCount: number,
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if hasMetatable(tbl) then
        addIssue(issues, basePath, "HasMetatable", basePath .. " cannot have a metatable.")
        return
    end

    local examined = 0
    local emittedUnexpected = false
    for key, _ in tbl do
        examined += 1
        if typeof(key) ~= "string" or not allowedKeys[key :: string] then
            emittedUnexpected = true
            addIssue(
                issues,
                basePath .. "." .. tostring(key),
                "UnexpectedKey",
                "Unexpected field in " .. basePath .. ": " .. tostring(key)
            )
        end
        if examined > allowedKeyCount then
            if not emittedUnexpected then
                addIssue(
                    issues,
                    basePath,
                    "UnexpectedKey",
                    basePath .. " contains more keys than allowed."
                )
            end
            return
        end
    end
end

local function validateDenseArray(
    value: unknown,
    path: string,
    issues: { CommonTypes.ValidationIssue }
): (boolean, number)
    if typeof(value) ~= "table" then
        addIssue(issues, path, "InvalidType", path .. " must be an array.")
        return false, 0
    end

    local tbl = value :: { [unknown]: unknown }
    local count = 0
    local maxIndex = 0
    for key, _ in tbl do
        if not ValidationUtility.IsIntegerInRange(key, 1, MAX_ARRAY_LENGTH) then
            addIssue(issues, path, "InvalidArrayKey", path .. " must use positive integer keys.")
            return false, 0
        end
        local idx = key :: number
        count += 1
        if idx > maxIndex then
            maxIndex = idx
        end
    end

    if count ~= maxIndex then
        addIssue(issues, path, "SparseArray", path .. " cannot contain sparse holes.")
        return false, 0
    end

    return true, maxIndex
end

local function countMapEntries(tbl: { [unknown]: unknown }): number
    local count = 0
    for _, _ in tbl do
        count += 1
    end
    return count
end

local function validateParentageReferences(
    parentage: unknown,
    selfCharacterId: string,
    validCharacterIdSet: { [string]: boolean },
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if typeof(parentage) ~= "table" then
        return
    end
    local rec = parentage :: { [unknown]: unknown }
    if rec.isParentageActuallyUnknown == true then
        return
    end

    if rec.motherId ~= nil and IdUtility.IsValidId(rec.motherId, "char") then
        local motherId = rec.motherId :: string
        if motherId == selfCharacterId then
            addIssue(
                issues,
                basePath .. ".motherId",
                "SelfParentReference",
                "Character cannot be its own biological mother."
            )
        elseif not validCharacterIdSet[motherId] then
            addIssue(
                issues,
                basePath .. ".motherId",
                "UnresolvedParentReference",
                "motherId must resolve to an active character or archived ancestor."
            )
        end
    end

    if rec.fatherId ~= nil and IdUtility.IsValidId(rec.fatherId, "char") then
        local fatherId = rec.fatherId :: string
        if fatherId == selfCharacterId then
            addIssue(
                issues,
                basePath .. ".fatherId",
                "SelfParentReference",
                "Character cannot be its own biological father."
            )
        elseif not validCharacterIdSet[fatherId] then
            addIssue(
                issues,
                basePath .. ".fatherId",
                "UnresolvedParentReference",
                "fatherId must resolve to an active character or archived ancestor."
            )
        end
    end
end

local function validateIntegrityCountersTable(
    rawCounters: unknown,
    issues: { CommonTypes.ValidationIssue }
): boolean
    if typeof(rawCounters) ~= "table" then
        addIssue(
            issues,
            "integrityCounters",
            "InvalidType",
            "integrityCounters must be a table for Active records."
        )
        return false
    end
    if hasMetatable(rawCounters) then
        addIssue(
            issues,
            "integrityCounters",
            "HasMetatable",
            "integrityCounters cannot have a metatable."
        )
        return false
    end

    local counters = rawCounters :: { [unknown]: unknown }
    checkAllowedKeysBounded(counters, COUNTER_KEYS, COUNTER_KEY_COUNT, "integrityCounters", issues)

    local allValid = true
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
            allValid = false
            addIssue(
                issues,
                "integrityCounters." .. fieldName,
                "InvalidCounter",
                fieldName .. " must be a finite non-negative safe integer."
            )
        end
    end
    return allValid
end

--- Classifies an envelope's schemaVersion cleanly into current, migratable,
--- unsupported (< minSupported), future (> current), or corrupt.
function ServerSaveValidator.ClassifyEnvelopeSchemaVersion(
    envelope: unknown,
    currentVersionOverride: number?,
    minSupportedOverride: number?
): SchemaVersionClassification
    local currentVersion = if currentVersionOverride ~= nil
        then currentVersionOverride
        else SchemaConstants.CURRENT_SCHEMA_VERSION
    local minSupported = if minSupportedOverride ~= nil
        then minSupportedOverride
        else SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION

    assert(
        ValidationUtility.IsIntegerInRange(minSupported, 1, StorageKeyUtility.MAX_SAFE_INTEGER),
        "minSupported must be a positive safe integer."
    )
    assert(
        ValidationUtility.IsIntegerInRange(
            currentVersion,
            minSupported,
            StorageKeyUtility.MAX_SAFE_INTEGER
        ),
        "currentVersion must be an integer >= minSupported."
    )

    if typeof(envelope) ~= "table" then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope",
                code = "InvalidType",
                message = "envelope must be a table.",
            },
        }
    end
    if hasMetatable(envelope) then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope",
                code = "HasMetatable",
                message = "envelope cannot have a metatable.",
            },
        }
    end

    local rawVersion = (envelope :: { [unknown]: unknown }).schemaVersion
    if
        not ValidationUtility.IsFiniteNumber(rawVersion)
        or math.floor(rawVersion :: number) ~= (rawVersion :: number)
    then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope.schemaVersion",
                code = "CorruptSchemaVersion",
                message = "schemaVersion must be a finite integer.",
            },
        }
    end

    local version = rawVersion :: number
    if version < minSupported then
        return {
            status = "UnsupportedSchemaVersion",
            schemaVersion = version,
            issue = {
                path = "envelope.schemaVersion",
                code = "UnsupportedSchemaVersion",
                message = string.format(
                    "schemaVersion %d is below minimum supported version %d.",
                    version,
                    minSupported
                ),
            },
        }
    end

    if version > currentVersion then
        return {
            status = "FutureSchemaVersion",
            schemaVersion = version,
            issue = {
                path = "envelope.schemaVersion",
                code = "FutureSchemaVersion",
                message = string.format(
                    "schemaVersion %d exceeds current version %d.",
                    version,
                    currentVersion
                ),
            },
        }
    end

    if version < currentVersion then
        return {
            status = "NeedsMigration",
            schemaVersion = version,
            issue = nil,
        }
    end

    return {
        status = "SupportedCurrent",
        schemaVersion = version,
        issue = nil,
    }
end

--- Fast, bounded header validator for StoredPlayerRecord wrappers. Does not
--- traverse character graphs or chronicles. Distinguishes schema status cleanly
--- in `schemaClassification` when `recordState == "Active"`.
function ServerSaveValidator.ValidateRecordHeader(
    rawRecord: unknown,
    expectedOwnerUserId: number?
): RecordHeaderReport
    local issues: { CommonTypes.ValidationIssue } = {}
    local report: RecordHeaderReport = {
        isValid = false,
        recordState = nil,
        ownerUserId = nil,
        saveRevision = nil,
        lastWriteOpId = nil,
        hasSessionLock = false,
        schemaClassification = nil,
        issues = issues,
    }

    if typeof(rawRecord) ~= "table" then
        addIssue(issues, "record", "InvalidType", "StoredPlayerRecord must be a table.")
        return report
    end

    if hasMetatable(rawRecord) then
        addIssue(issues, "record", "HasMetatable", "StoredPlayerRecord cannot have a metatable.")
        return report
    end

    local rec = rawRecord :: { [unknown]: unknown }
    checkAllowedKeysBounded(rec, STORED_RECORD_KEYS, STORED_RECORD_KEY_COUNT, "record", issues)

    local recordState = rec.recordState
    if recordState == "Uninitialized" or recordState == "Active" then
        report.recordState = recordState :: PersistenceTypes.RecordState
    else
        addIssue(
            issues,
            "record.recordState",
            "InvalidRecordState",
            "recordState must be 'Uninitialized' or 'Active'."
        )
    end

    if typeof(rec.meta) ~= "table" then
        addIssue(issues, "record.meta", "InvalidType", "meta must be a table.")
    elseif hasMetatable(rec.meta) then
        addIssue(issues, "record.meta", "HasMetatable", "meta cannot have a metatable.")
    else
        local meta = rec.meta :: { [unknown]: unknown }
        checkAllowedKeysBounded(meta, META_KEYS, META_KEY_COUNT, "record.meta", issues)

        local isOwnerValid, ownerErr = StorageKeyUtility.ValidateUserId(meta.ownerUserId)
        if not isOwnerValid then
            addIssue(
                issues,
                "record.meta.ownerUserId",
                "InvalidOwnerUserId",
                ownerErr or "ownerUserId is invalid."
            )
        else
            local ownerId = meta.ownerUserId :: number
            report.ownerUserId = ownerId
            if expectedOwnerUserId ~= nil and ownerId ~= expectedOwnerUserId then
                addIssue(
                    issues,
                    "record.meta.ownerUserId",
                    "OwnerMismatch",
                    "meta.ownerUserId does not match expected player UserId."
                )
            end
        end

        local createdOk = isNonNegativeFinite(meta.createdAtUnix)
        if not createdOk then
            addIssue(
                issues,
                "record.meta.createdAtUnix",
                "InvalidTimestamp",
                "createdAtUnix must be a finite non-negative number."
            )
        end
        local updatedOk = isNonNegativeFinite(meta.updatedAtUnix)
        if not updatedOk then
            addIssue(
                issues,
                "record.meta.updatedAtUnix",
                "InvalidTimestamp",
                "updatedAtUnix must be a finite non-negative number."
            )
        elseif createdOk and (meta.updatedAtUnix :: number) < (meta.createdAtUnix :: number) then
            addIssue(
                issues,
                "record.meta.updatedAtUnix",
                "TimestampOrder",
                "updatedAtUnix must be >= createdAtUnix."
            )
        end

        if
            not ValidationUtility.IsIntegerInRange(
                meta.saveRevision,
                1,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            addIssue(
                issues,
                "record.meta.saveRevision",
                "InvalidSaveRevision",
                "saveRevision must be a positive safe integer."
            )
        else
            report.saveRevision = meta.saveRevision :: number
        end

        if not isNonEmptyString(meta.lastWriteOpId) then
            addIssue(
                issues,
                "record.meta.lastWriteOpId",
                "InvalidOperationId",
                "lastWriteOpId must be a non-empty string."
            )
        else
            report.lastWriteOpId = meta.lastWriteOpId :: string
        end

        if
            not ValidationUtility.IsIntegerInRange(
                meta.lastSavedPlaceVersion,
                0,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            addIssue(
                issues,
                "record.meta.lastSavedPlaceVersion",
                "InvalidPlaceVersion",
                "lastSavedPlaceVersion must be a finite non-negative safe integer."
            )
        end
    end

    if rec.sessionLock ~= nil then
        report.hasSessionLock = true
        if typeof(rec.sessionLock) ~= "table" then
            addIssue(issues, "record.sessionLock", "InvalidType", "sessionLock must be a table.")
        elseif hasMetatable(rec.sessionLock) then
            addIssue(
                issues,
                "record.sessionLock",
                "HasMetatable",
                "sessionLock cannot have a metatable."
            )
        else
            local lock = rec.sessionLock :: { [unknown]: unknown }
            checkAllowedKeysBounded(lock, LOCK_KEYS, LOCK_KEY_COUNT, "record.sessionLock", issues)

            if not isNonEmptyString(lock.sessionId) then
                addIssue(
                    issues,
                    "record.sessionLock.sessionId",
                    "InvalidSessionId",
                    "sessionId must be a non-empty string."
                )
            end
            if not isNonEmptyString(lock.serverJobId) then
                addIssue(
                    issues,
                    "record.sessionLock.serverJobId",
                    "InvalidServerJobId",
                    "serverJobId must be a non-empty string."
                )
            end

            local acquiredOk = isNonNegativeFinite(lock.acquiredAtUnix)
            if not acquiredOk then
                addIssue(
                    issues,
                    "record.sessionLock.acquiredAtUnix",
                    "InvalidTimestamp",
                    "acquiredAtUnix must be a finite non-negative number."
                )
            end
            local heartbeatOk = isNonNegativeFinite(lock.heartbeatAtUnix)
            if not heartbeatOk then
                addIssue(
                    issues,
                    "record.sessionLock.heartbeatAtUnix",
                    "InvalidTimestamp",
                    "heartbeatAtUnix must be a finite non-negative number."
                )
            elseif
                acquiredOk
                and (lock.heartbeatAtUnix :: number) < (lock.acquiredAtUnix :: number)
            then
                addIssue(
                    issues,
                    "record.sessionLock.heartbeatAtUnix",
                    "TimestampOrder",
                    "heartbeatAtUnix must be >= acquiredAtUnix."
                )
            end
            local expiresOk = isNonNegativeFinite(lock.expiresAtUnix)
            if not expiresOk then
                addIssue(
                    issues,
                    "record.sessionLock.expiresAtUnix",
                    "InvalidTimestamp",
                    "expiresAtUnix must be a finite non-negative number."
                )
            elseif
                heartbeatOk
                and (lock.expiresAtUnix :: number) < (lock.heartbeatAtUnix :: number)
            then
                addIssue(
                    issues,
                    "record.sessionLock.expiresAtUnix",
                    "TimestampOrder",
                    "expiresAtUnix must be >= heartbeatAtUnix."
                )
            end
        end
    end

    if report.recordState == "Uninitialized" then
        if rec.envelope ~= nil then
            addIssue(
                issues,
                "record.envelope",
                "UninitializedHasEnvelope",
                "Uninitialized records must have envelope == nil."
            )
        end
        if rec.integrityCounters ~= nil then
            addIssue(
                issues,
                "record.integrityCounters",
                "UninitializedHasCounters",
                "Uninitialized records must have integrityCounters == nil."
            )
        end
    elseif report.recordState == "Active" then
        validateIntegrityCountersTable(rec.integrityCounters, issues)
        if typeof(rec.envelope) ~= "table" then
            addIssue(
                issues,
                "record.envelope",
                "MissingEnvelope",
                "Active records must contain an envelope table."
            )
        elseif hasMetatable(rec.envelope) then
            addIssue(issues, "record.envelope", "HasMetatable", "envelope cannot have a metatable.")
            report.schemaClassification = {
                status = "CorruptSchemaVersion",
                schemaVersion = nil,
                issue = {
                    path = "record.envelope",
                    code = "HasMetatable",
                    message = "envelope cannot have a metatable.",
                },
            }
        else
            report.schemaClassification =
                ServerSaveValidator.ClassifyEnvelopeSchemaVersion(rec.envelope)
        end
    end

    report.isValid = #issues == 0
    return report
end

--- Computes exact IntegrityCounters for a ServerSaveEnvelope.
function ServerSaveValidator.ComputeIntegrityCounters(
    envelope: ServerCharacterTypes.ServerSaveEnvelope
): PersistenceTypes.IntegrityCounters
    local archivedCount = 0
    for _, legacy in envelope.legacies do
        if typeof(legacy) == "table" and typeof(legacy.ancestorArchive) == "table" then
            for _, _ in legacy.ancestorArchive do
                archivedCount += 1
            end
        end
    end

    return {
        activeCharacterCount = countMapEntries(envelope.characters :: { [unknown]: unknown }),
        householdCount = countMapEntries(envelope.households :: { [unknown]: unknown }),
        legacyCount = countMapEntries(envelope.legacies :: { [unknown]: unknown }),
        archivedAncestorCount = archivedCount,
    }
end

local function validateCharacterRecord(
    charKey: string,
    rawChar: unknown,
    currentYear: number,
    hasValidCurrentYear: boolean,
    householdIds: { [string]: boolean },
    legacyIds: { [string]: boolean },
    validCharacterIdSet: { [string]: boolean },
    issues: { CommonTypes.ValidationIssue }
)
    local path = "envelope.characters[" .. charKey .. "]"
    if typeof(rawChar) ~= "table" then
        addIssue(issues, path, "InvalidType", "Character record must be a table.")
        return
    end

    local charRec = rawChar :: { [unknown]: unknown }
    checkAllowedKeys(charRec, CHARACTER_KEYS, path, issues)

    if not IdUtility.IsValidId(charRec.id, "char") then
        addIssue(issues, path .. ".id", "InvalidId", "Character id must be a valid char_* id.")
    elseif charRec.id ~= charKey then
        addIssue(issues, path .. ".id", "KeyMismatch", "Character id must match its map key.")
    end

    if not isNonEmptyString(charRec.fullName) then
        addIssue(issues, path .. ".fullName", "InvalidName", "fullName is required.")
    end

    if not ValidationUtility.IsIntegerInRange(charRec.birthYear, MIN_LIFE_YEAR, MAX_LIFE_YEAR) then
        addIssue(issues, path .. ".birthYear", "InvalidYear", "Invalid birthYear.")
    elseif hasValidCurrentYear and (charRec.birthYear :: number) > currentYear then
        addIssue(issues, path .. ".birthYear", "FutureYear", "birthYear exceeds currentYear.")
    end

    if not IdUtility.IsValidId(charRec.biologicalLineageId, "blin") then
        addIssue(
            issues,
            path .. ".biologicalLineageId",
            "InvalidId",
            "biologicalLineageId must be a valid blin_* id."
        )
    end

    if not IdUtility.IsValidId(charRec.householdId, "hhld") then
        addIssue(
            issues,
            path .. ".householdId",
            "InvalidId",
            "householdId must be a valid hhld_* id."
        )
    elseif not householdIds[charRec.householdId :: string] then
        addIssue(
            issues,
            path .. ".householdId",
            "UnresolvedHouseholdReference",
            "Character householdId must resolve to an existing household."
        )
    end

    if not IdUtility.IsValidId(charRec.legacyId, "leg") then
        addIssue(issues, path .. ".legacyId", "InvalidId", "legacyId must be a valid leg_* id.")
    elseif not legacyIds[charRec.legacyId :: string] then
        addIssue(
            issues,
            path .. ".legacyId",
            "UnresolvedLegacyReference",
            "Character legacyId must resolve to an existing legacy."
        )
    end

    local attrReport = ValidationUtility.ValidateBaseAttributeMap(charRec.baseAttributes)
    appendPrefixedIssues(issues, path .. ".baseAttributes", attrReport.issues)

    if typeof(charRec.skills) ~= "table" then
        addIssue(issues, path .. ".skills", "InvalidType", "skills must be a table.")
    else
        for skillKey, skillVal in charRec.skills :: { [unknown]: unknown } do
            local skillPath = path .. ".skills[" .. tostring(skillKey) .. "]"
            if not IdUtility.IsValidId(skillKey, "skl") then
                addIssue(issues, skillPath, "InvalidId", "Skill key must be a valid skl_* id.")
            end
            local skillReport = ValidationUtility.ValidateSkillRecord(skillVal)
            appendPrefixedIssues(issues, skillPath, skillReport.issues)
            if typeof(skillVal) == "table" then
                local skillRec = skillVal :: { [unknown]: unknown }
                if skillRec.id ~= skillKey then
                    addIssue(
                        issues,
                        skillPath .. ".id",
                        "KeyMismatch",
                        "Skill record id must match its map key."
                    )
                end
            end
        end
    end

    if typeof(charRec.traits) ~= "table" then
        addIssue(issues, path .. ".traits", "InvalidType", "traits must be a table.")
    else
        for traitKey, traitVal in charRec.traits :: { [unknown]: unknown } do
            local traitPath = path .. ".traits[" .. tostring(traitKey) .. "]"
            if not IdUtility.IsValidId(traitKey, "trt") then
                addIssue(issues, traitPath, "InvalidId", "Trait key must be a valid trt_* id.")
            end
            local traitReport = ValidationUtility.ValidateTraitRecord(traitVal)
            appendPrefixedIssues(issues, traitPath, traitReport.issues)
            if typeof(traitVal) == "table" then
                local traitRec = traitVal :: { [unknown]: unknown }
                if traitRec.id ~= traitKey then
                    addIssue(
                        issues,
                        traitPath .. ".id",
                        "KeyMismatch",
                        "Trait record id must match its map key."
                    )
                end
                if
                    hasValidCurrentYear
                    and ValidationUtility.IsIntegerInRange(
                        traitRec.acquiredYear,
                        MIN_LIFE_YEAR,
                        MAX_LIFE_YEAR
                    )
                    and (traitRec.acquiredYear :: number) > currentYear
                then
                    addIssue(
                        issues,
                        traitPath .. ".acquiredYear",
                        "FutureYear",
                        "trait.acquiredYear exceeds currentYear."
                    )
                end
            end
        end
    end

    local supernaturalReport =
        ValidationUtility.ValidateSupernaturalProgression(charRec.supernatural)
    appendPrefixedIssues(issues, path .. ".supernatural", supernaturalReport.issues)

    local parentageReport =
        ValidationUtility.ValidateBiologicalParentage(charRec.biologicalParentage)
    appendPrefixedIssues(issues, path .. ".biologicalParentage", parentageReport.issues)
    validateParentageReferences(
        charRec.biologicalParentage,
        charKey,
        validCharacterIdSet,
        path .. ".biologicalParentage",
        issues
    )

    -- ChronicleEntry.actorIds require valid char_* format only (no existence check).
    local chronicleReport =
        ValidationUtility.ValidatePersonalChronicle(charRec.personalChronicle, charKey)
    appendPrefixedIssues(issues, path, chronicleReport.issues)

    if typeof(charRec.knowledge) ~= "table" then
        addIssue(issues, path .. ".knowledge", "InvalidType", "knowledge must be a table.")
    else
        local knowledge = charRec.knowledge :: { [unknown]: unknown }
        checkAllowedKeys(knowledge, KNOWLEDGE_KEYS, path .. ".knowledge", issues)

        local selfReport =
            ValidationUtility.ValidateEpistemicKnowledgeState(knowledge.selfKnowledge)
        appendPrefixedIssues(issues, path .. ".knowledge.selfKnowledge", selfReport.issues)

        local ancReport = ValidationUtility.ValidateKnownAncestorsMap(
            knowledge.knownAncestors,
            validCharacterIdSet
        )
        appendPrefixedIssues(issues, path .. ".knowledge", ancReport.issues)
    end

    if typeof(charRec.hiddenPotential) ~= "table" then
        addIssue(
            issues,
            path .. ".hiddenPotential",
            "InvalidType",
            "hiddenPotential must be a table."
        )
    else
        local hp = charRec.hiddenPotential :: { [unknown]: unknown }
        local hpPath = path .. ".hiddenPotential"
        checkAllowedKeys(hp, HIDDEN_POTENTIAL_KEYS, hpPath, issues)

        local numericFields = { "potential", "affinity", "adaptability", "resonance" }
        for _, fieldName in numericFields do
            if not ValidationUtility.IsFiniteNumber(hp[fieldName]) then
                addIssue(
                    issues,
                    hpPath .. "." .. fieldName,
                    "InvalidNumber",
                    fieldName .. " must be a finite number."
                )
            end
        end

        if typeof(hp.latentTraitSeeds) ~= "table" then
            addIssue(
                issues,
                hpPath .. ".latentTraitSeeds",
                "InvalidType",
                "latentTraitSeeds must be a table."
            )
        else
            for seedKey, rawSeed in hp.latentTraitSeeds :: { [unknown]: unknown } do
                local seedPath = hpPath .. ".latentTraitSeeds[" .. tostring(seedKey) .. "]"
                if not isNonEmptyString(seedKey) then
                    addIssue(
                        issues,
                        seedPath,
                        "InvalidSeedId",
                        "seed key must be non-empty string."
                    )
                end
                if typeof(rawSeed) ~= "table" then
                    addIssue(issues, seedPath, "InvalidType", "LatentTraitSeed must be a table.")
                    continue
                end
                local seed = rawSeed :: { [unknown]: unknown }
                checkAllowedKeys(seed, LATENT_SEED_KEYS, seedPath, issues)

                if not isNonEmptyString(seed.seedId) then
                    addIssue(issues, seedPath .. ".seedId", "InvalidSeedId", "seedId is required.")
                elseif seed.seedId ~= seedKey then
                    addIssue(
                        issues,
                        seedPath .. ".seedId",
                        "KeyMismatch",
                        "seed.seedId must match its map key."
                    )
                end

                if not isNonEmptyString(seed.traitTemplateId) then
                    addIssue(
                        issues,
                        seedPath .. ".traitTemplateId",
                        "InvalidTemplateId",
                        "traitTemplateId is required."
                    )
                end

                if
                    typeof(seed.origin) ~= "string"
                    or not TRAIT_ORIGIN_SET[seed.origin :: string]
                then
                    addIssue(issues, seedPath .. ".origin", "InvalidOrigin", "Invalid seed origin.")
                end

                -- Approved decision: non-nil inheritedFromCharacterId must resolve.
                if seed.inheritedFromCharacterId ~= nil then
                    if not IdUtility.IsValidId(seed.inheritedFromCharacterId, "char") then
                        addIssue(
                            issues,
                            seedPath .. ".inheritedFromCharacterId",
                            "InvalidId",
                            "inheritedFromCharacterId must be a valid char_* id."
                        )
                    elseif not validCharacterIdSet[seed.inheritedFromCharacterId :: string] then
                        addIssue(
                            issues,
                            seedPath .. ".inheritedFromCharacterId",
                            "UnresolvedSeedSourceCharacter",
                            "inheritedFromCharacterId must resolve to an active or archived character."
                        )
                    end
                end
            end
        end
    end
end

--- Validates a complete current-schema ServerSaveEnvelope, running
--- SaveSerializer.CheckDataStoreSafe before full structural and cross-record checks.
function ServerSaveValidator.ValidateEnvelope(envelope: unknown): CommonTypes.ValidationReport
    local safety = SaveSerializer.CheckDataStoreSafe(envelope)
    if not safety.isSafe then
        local issues: { CommonTypes.ValidationIssue } = {}
        addIssue(
            issues,
            safety.errorPath or "envelope",
            safety.errorCode or "UnsafePayload",
            safety.errorMessage or "Envelope is not DataStore-safe."
        )
        return buildReport(issues)
    end

    local schemaClass = ServerSaveValidator.ClassifyEnvelopeSchemaVersion(envelope)
    if schemaClass.status ~= "SupportedCurrent" then
        local issues: { CommonTypes.ValidationIssue } = {}
        if schemaClass.issue ~= nil then
            table.insert(issues, schemaClass.issue)
        else
            addIssue(
                issues,
                "envelope.schemaVersion",
                schemaClass.status,
                "Envelope schemaVersion is not the supported current version."
            )
        end
        return buildReport(issues)
    end

    local issues: { CommonTypes.ValidationIssue } = {}
    local env = envelope :: { [unknown]: unknown }
    checkAllowedKeys(env, ENVELOPE_KEYS, "envelope", issues)

    local hasValidCurrentYear =
        ValidationUtility.IsIntegerInRange(env.currentYear, MIN_LIFE_YEAR, MAX_LIFE_YEAR)
    local currentYear = if hasValidCurrentYear then env.currentYear :: number else 0
    if not hasValidCurrentYear then
        addIssue(issues, "envelope.currentYear", "InvalidYear", "Invalid currentYear.")
    end

    local charactersOk = typeof(env.characters) == "table"
    local householdsOk = typeof(env.households) == "table"
    local legaciesOk = typeof(env.legacies) == "table"
    if not charactersOk then
        addIssue(issues, "envelope.characters", "InvalidType", "characters must be a table.")
    end
    if not householdsOk then
        addIssue(issues, "envelope.households", "InvalidType", "households must be a table.")
    end
    if not legaciesOk then
        addIssue(issues, "envelope.legacies", "InvalidType", "legacies must be a table.")
    end

    local activeCharIds: { [string]: boolean } = {}
    local householdIds: { [string]: boolean } = {}
    local legacyIds: { [string]: boolean } = {}
    local archivedCharIds: { [string]: boolean } = {}
    local validCharacterIdSet: { [string]: boolean } = {}

    -- Pass 1: build authoritative ID registries and enforce active/archived disjointness.
    if charactersOk then
        for charKey, _ in env.characters :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(charKey, "char") then
                addIssue(
                    issues,
                    "envelope.characters[" .. tostring(charKey) .. "]",
                    "InvalidId",
                    "characters keys must be valid char_* IDs."
                )
            else
                local cid = charKey :: string
                activeCharIds[cid] = true
                validCharacterIdSet[cid] = true
            end
        end
    end

    if householdsOk then
        for hhKey, _ in env.households :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(hhKey, "hhld") then
                addIssue(
                    issues,
                    "envelope.households[" .. tostring(hhKey) .. "]",
                    "InvalidId",
                    "households keys must be valid hhld_* IDs."
                )
            else
                householdIds[hhKey :: string] = true
            end
        end
    end

    if legaciesOk then
        for legKey, rawLegacy in env.legacies :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(legKey, "leg") then
                addIssue(
                    issues,
                    "envelope.legacies[" .. tostring(legKey) .. "]",
                    "InvalidId",
                    "legacies keys must be valid leg_* IDs."
                )
            else
                legacyIds[legKey :: string] = true
            end

            if typeof(rawLegacy) == "table" then
                local legRec = rawLegacy :: { [unknown]: unknown }
                if typeof(legRec.ancestorArchive) == "table" then
                    for ancKey, _ in legRec.ancestorArchive :: { [unknown]: unknown } do
                        local ancPath = "envelope.legacies["
                            .. tostring(legKey)
                            .. "].ancestorArchive["
                            .. tostring(ancKey)
                            .. "]"
                        if not IdUtility.IsValidId(ancKey, "char") then
                            addIssue(
                                issues,
                                ancPath,
                                "InvalidId",
                                "ancestorArchive keys must be valid char_* IDs."
                            )
                        else
                            local aid = ancKey :: string
                            if activeCharIds[aid] then
                                addIssue(
                                    issues,
                                    ancPath,
                                    "CharacterBothActiveAndArchived",
                                    "Character cannot exist in both characters and ancestorArchive."
                                )
                            end
                            if archivedCharIds[aid] then
                                addIssue(
                                    issues,
                                    ancPath,
                                    "DuplicateArchivedAncestor",
                                    "Archived ancestor cannot appear in multiple legacies."
                                )
                            end
                            archivedCharIds[aid] = true
                            validCharacterIdSet[aid] = true
                        end
                    end
                end
            end
        end
    end

    -- Pass 2: validate living characters.
    if charactersOk then
        for charKey, rawChar in env.characters :: { [unknown]: unknown } do
            if IdUtility.IsValidId(charKey, "char") then
                validateCharacterRecord(
                    charKey :: string,
                    rawChar,
                    currentYear,
                    hasValidCurrentYear,
                    householdIds,
                    legacyIds,
                    validCharacterIdSet,
                    issues
                )
            end
        end
    end

    -- Pass 3: validate households, membership exclusivity, and global social link invariants.
    local memberHouseholdMap: { [string]: string } = {}
    local globalRelationshipIds: { [string]: boolean } = {}
    if householdsOk then
        local charactersMap = if charactersOk then env.characters :: { [unknown]: unknown } else {}

        for hhKey, rawHh in env.households :: { [unknown]: unknown } do
            local hhPath = "envelope.households[" .. tostring(hhKey) .. "]"
            if typeof(rawHh) ~= "table" then
                addIssue(issues, hhPath, "InvalidType", "Household record must be a table.")
                continue
            end
            local hh = rawHh :: { [unknown]: unknown }
            checkAllowedKeys(hh, HOUSEHOLD_KEYS, hhPath, issues)

            if not IdUtility.IsValidId(hh.householdId, "hhld") then
                addIssue(
                    issues,
                    hhPath .. ".householdId",
                    "InvalidId",
                    "householdId must be a valid hhld_* id."
                )
            elseif hh.householdId ~= hhKey then
                addIssue(
                    issues,
                    hhPath .. ".householdId",
                    "KeyMismatch",
                    "householdId must match its map key."
                )
            end

            if not isNonEmptyString(hh.name) then
                addIssue(issues, hhPath .. ".name", "InvalidName", "Household name is required.")
            end

            local memberOk, memberMax =
                validateDenseArray(hh.memberIds, hhPath .. ".memberIds", issues)
            if memberOk then
                local members = hh.memberIds :: { [unknown]: unknown }
                local seenLocal: { [string]: boolean } = {}
                for idx = 1, memberMax do
                    local memberId = members[idx]
                    local mPath = hhPath .. ".memberIds[" .. tostring(idx) .. "]"
                    if not IdUtility.IsValidId(memberId, "char") then
                        addIssue(issues, mPath, "InvalidId", "memberId must be a valid char_* id.")
                    else
                        local cid = memberId :: string
                        if seenLocal[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "DuplicateMemberId",
                                "Duplicate memberId in household: " .. cid
                            )
                        end
                        seenLocal[cid] = true

                        if archivedCharIds[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "ArchivedCharacterInHousehold",
                                "Archived characters cannot remain active household members."
                            )
                        elseif not activeCharIds[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "UnresolvedMemberReference",
                                "memberId must reference an active character."
                            )
                        else
                            local rawChar = charactersMap[cid]
                            if
                                typeof(rawChar) == "table"
                                and (rawChar :: { [unknown]: unknown }).householdId ~= hhKey
                            then
                                addIssue(
                                    issues,
                                    mPath,
                                    "HouseholdMembershipMismatch",
                                    "member character.householdId must match household."
                                )
                            end
                            if
                                memberHouseholdMap[cid] ~= nil
                                and memberHouseholdMap[cid] ~= hhKey
                            then
                                addIssue(
                                    issues,
                                    mPath,
                                    "DuplicateActiveMembership",
                                    "Character cannot be an active member of multiple households."
                                )
                            end
                            memberHouseholdMap[cid] = hhKey :: string
                        end
                    end
                end
            end

            local linksOk, linksMax =
                validateDenseArray(hh.socialLinks, hhPath .. ".socialLinks", issues)
            local linksReport =
                ValidationUtility.ValidateHouseholdSocialLinks(hh.householdId, hh.socialLinks)
            appendPrefixedIssues(issues, hhPath, linksReport.issues)

            if linksOk then
                local links = hh.socialLinks :: { [unknown]: unknown }
                for idx = 1, linksMax do
                    local rawLink = links[idx]
                    local lPath = hhPath .. ".socialLinks[" .. tostring(idx) .. "]"
                    if typeof(rawLink) == "table" then
                        local link = rawLink :: { [unknown]: unknown }
                        if IdUtility.IsValidId(link.relationshipId, "rel") then
                            local relId = link.relationshipId :: string
                            if globalRelationshipIds[relId] then
                                addIssue(
                                    issues,
                                    lPath .. ".relationshipId",
                                    "DuplicateRelationshipIdGlobal",
                                    "relationshipId must be unique across all households: " .. relId
                                )
                            end
                            globalRelationshipIds[relId] = true
                        end
                        if
                            IdUtility.IsValidId(link.subjectCharacterId, "char")
                            and not validCharacterIdSet[link.subjectCharacterId :: string]
                        then
                            addIssue(
                                issues,
                                lPath .. ".subjectCharacterId",
                                "UnresolvedSocialLinkCharacter",
                                "subjectCharacterId must resolve to an active or archived character."
                            )
                        end
                        if
                            IdUtility.IsValidId(link.targetCharacterId, "char")
                            and not validCharacterIdSet[link.targetCharacterId :: string]
                        then
                            addIssue(
                                issues,
                                lPath .. ".targetCharacterId",
                                "UnresolvedSocialLinkCharacter",
                                "targetCharacterId must resolve to an active or archived character."
                            )
                        end
                    end
                end
            end
        end

        -- Reverse check: every living character must appear in its assigned household's memberIds.
        if charactersOk then
            for charKey, rawChar in env.characters :: { [unknown]: unknown } do
                if IdUtility.IsValidId(charKey, "char") and typeof(rawChar) == "table" then
                    local assignedHh = (rawChar :: { [unknown]: unknown }).householdId
                    if
                        IdUtility.IsValidId(assignedHh, "hhld")
                        and householdIds[assignedHh :: string]
                        and memberHouseholdMap[charKey :: string] ~= assignedHh
                    then
                        addIssue(
                            issues,
                            "envelope.characters[" .. tostring(charKey) .. "].householdId",
                            "CharacterMissingFromHousehold",
                            "Living character must appear in its household memberIds."
                        )
                    end
                end
            end
        end
    end

    -- Pass 4: validate legacies, family chronicles, ancestor archives, and archived self-knowledge.
    if legaciesOk then
        for legKey, rawLegacy in env.legacies :: { [unknown]: unknown } do
            local legPath = "envelope.legacies[" .. tostring(legKey) .. "]"
            if typeof(rawLegacy) ~= "table" then
                addIssue(issues, legPath, "InvalidType", "Legacy record must be a table.")
                continue
            end
            local leg = rawLegacy :: { [unknown]: unknown }
            checkAllowedKeys(leg, LEGACY_KEYS, legPath, issues)

            if not IdUtility.IsValidId(leg.legacyId, "leg") then
                addIssue(
                    issues,
                    legPath .. ".legacyId",
                    "InvalidId",
                    "legacyId must be a valid leg_* id."
                )
            elseif leg.legacyId ~= legKey then
                addIssue(
                    issues,
                    legPath .. ".legacyId",
                    "KeyMismatch",
                    "legacyId must match its map key."
                )
            end

            if not isNonEmptyString(leg.lineageName) then
                addIssue(issues, legPath .. ".lineageName", "InvalidName", "lineageName required.")
            end

            -- ChronicleEntry.actorIds require valid char_* format only (no existence check).
            local famChronReport =
                ValidationUtility.ValidateFamilyChronicle(leg.familyChronicle, legKey :: string)
            appendPrefixedIssues(issues, legPath, famChronReport.issues)

            local localArchiveIds: { [string]: boolean } = {}
            if typeof(leg.ancestorArchive) ~= "table" then
                addIssue(
                    issues,
                    legPath .. ".ancestorArchive",
                    "InvalidType",
                    "ancestorArchive must be a table."
                )
            else
                for ancKey, rawAnc in leg.ancestorArchive :: { [unknown]: unknown } do
                    local ancPath = legPath .. ".ancestorArchive[" .. tostring(ancKey) .. "]"
                    if IdUtility.IsValidId(ancKey, "char") then
                        localArchiveIds[ancKey :: string] = true
                    end
                    -- Approved decision: lastHouseholdId format is checked inside
                    -- ValidateAncestorArchiveEntry, without requiring household existence.
                    local ancReport = ValidationUtility.ValidateAncestorArchiveEntry(rawAnc)
                    appendPrefixedIssues(issues, ancPath, ancReport.issues)

                    if typeof(rawAnc) == "table" then
                        local anc = rawAnc :: { [unknown]: unknown }
                        if anc.characterId ~= ancKey then
                            addIssue(
                                issues,
                                ancPath .. ".characterId",
                                "KeyMismatch",
                                "Ancestor characterId must match its map key."
                            )
                        end
                        if anc.legacyId ~= legKey then
                            addIssue(
                                issues,
                                ancPath .. ".legacyId",
                                "LegacyMismatch",
                                "Ancestor legacyId must match owning legacy."
                            )
                        end
                        if
                            hasValidCurrentYear
                            and ValidationUtility.IsIntegerInRange(
                                anc.deathYear,
                                MIN_LIFE_YEAR,
                                MAX_LIFE_YEAR
                            )
                            and (anc.deathYear :: number) > currentYear
                        then
                            addIssue(
                                issues,
                                ancPath .. ".deathYear",
                                "FutureYear",
                                "Ancestor deathYear exceeds currentYear."
                            )
                        end
                        if IdUtility.IsValidId(ancKey, "char") then
                            validateParentageReferences(
                                anc.biologicalParentage,
                                ancKey :: string,
                                validCharacterIdSet,
                                ancPath .. ".biologicalParentage",
                                issues
                            )
                        end
                    end
                end
            end

            if typeof(leg.archivedCharacterSelfKnowledge) ~= "table" then
                addIssue(
                    issues,
                    legPath .. ".archivedCharacterSelfKnowledge",
                    "InvalidType",
                    "archivedCharacterSelfKnowledge must be a table."
                )
            else
                for skKey, rawSk in leg.archivedCharacterSelfKnowledge :: { [unknown]: unknown } do
                    local skPath = legPath
                        .. ".archivedCharacterSelfKnowledge["
                        .. tostring(skKey)
                        .. "]"
                    if not IdUtility.IsValidId(skKey, "char") then
                        addIssue(
                            issues,
                            skPath,
                            "InvalidId",
                            "archivedCharacterSelfKnowledge keys must be valid char_* IDs."
                        )
                    elseif not localArchiveIds[skKey :: string] then
                        addIssue(
                            issues,
                            skPath,
                            "UnresolvedArchivedSelfKnowledge",
                            "archivedCharacterSelfKnowledge key must exist in this legacy archive."
                        )
                    end
                    local skReport = ValidationUtility.ValidateEpistemicKnowledgeState(rawSk)
                    appendPrefixedIssues(issues, skPath, skReport.issues)
                end
            end
        end
    end

    -- Pass 5: validate activeCharacterId.
    if env.activeCharacterId ~= nil then
        if not IdUtility.IsValidId(env.activeCharacterId, "char") then
            addIssue(
                issues,
                "envelope.activeCharacterId",
                "InvalidId",
                "activeCharacterId must be a valid char_* id."
            )
        elseif not activeCharIds[env.activeCharacterId :: string] then
            addIssue(
                issues,
                "envelope.activeCharacterId",
                "UnresolvedActiveCharacter",
                "activeCharacterId must resolve to an active character."
            )
        end
    end

    return buildReport(issues)
end

--- Validates a full StoredPlayerRecord (Uninitialized or Active), running
--- SaveSerializer.CheckDataStoreSafe first, then header, schema status, envelope,
--- and exact IntegrityCounters verification.
function ServerSaveValidator.ValidateStoredPlayerRecord(
    rawRecord: unknown,
    expectedOwnerUserId: number?
): CommonTypes.ValidationReport
    local safety = SaveSerializer.CheckDataStoreSafe(rawRecord)
    if not safety.isSafe then
        local issues: { CommonTypes.ValidationIssue } = {}
        addIssue(
            issues,
            safety.errorPath or "record",
            safety.errorCode or "UnsafePayload",
            safety.errorMessage or "StoredPlayerRecord is not DataStore-safe."
        )
        return buildReport(issues)
    end

    local header = ServerSaveValidator.ValidateRecordHeader(rawRecord, expectedOwnerUserId)
    local issues: { CommonTypes.ValidationIssue } = {}
    for _, issue in header.issues do
        table.insert(issues, issue)
    end

    if header.recordState == "Uninitialized" then
        return buildReport(issues)
    end

    if header.recordState ~= "Active" then
        return buildReport(issues)
    end

    local schemaClass = header.schemaClassification
    if schemaClass == nil then
        return buildReport(issues)
    end

    if schemaClass.status ~= "SupportedCurrent" then
        if schemaClass.issue ~= nil then
            table.insert(issues, schemaClass.issue)
        else
            addIssue(
                issues,
                "record.envelope.schemaVersion",
                schemaClass.status,
                "Envelope schemaVersion is not the supported current version."
            )
        end
        return buildReport(issues)
    end

    local rec = rawRecord :: { [unknown]: unknown }
    local envReport = ServerSaveValidator.ValidateEnvelope(rec.envelope)
    for _, issue in envReport.issues do
        table.insert(issues, issue)
    end

    if typeof(rec.integrityCounters) == "table" and typeof(rec.envelope) == "table" then
        local env = rec.envelope :: { [unknown]: unknown }
        if
            typeof(env.characters) == "table"
            and typeof(env.households) == "table"
            and typeof(env.legacies) == "table"
        then
            local computed = ServerSaveValidator.ComputeIntegrityCounters(
                rec.envelope :: ServerCharacterTypes.ServerSaveEnvelope
            )
            local counters = rec.integrityCounters :: { [unknown]: unknown }
            if counters.activeCharacterCount ~= computed.activeCharacterCount then
                addIssue(
                    issues,
                    "record.integrityCounters.activeCharacterCount",
                    "IntegrityCounterMismatch",
                    "activeCharacterCount does not match envelope.characters count."
                )
            end
            if counters.householdCount ~= computed.householdCount then
                addIssue(
                    issues,
                    "record.integrityCounters.householdCount",
                    "IntegrityCounterMismatch",
                    "householdCount does not match envelope.households count."
                )
            end
            if counters.legacyCount ~= computed.legacyCount then
                addIssue(
                    issues,
                    "record.integrityCounters.legacyCount",
                    "IntegrityCounterMismatch",
                    "legacyCount does not match envelope.legacies count."
                )
            end
            if counters.archivedAncestorCount ~= computed.archivedAncestorCount then
                addIssue(
                    issues,
                    "record.integrityCounters.archivedAncestorCount",
                    "IntegrityCounterMismatch",
                    "archivedAncestorCount does not match total archived ancestors."
                )
            end
        end
    end

    return buildReport(issues)
end

return table.freeze(ServerSaveValidator)

end

__modules["ServerScriptService.Database.SaveMigrationRunner"] = function(script, require, game)
--!strict

--[[
    SaveMigrationRunner
    -------------------
    SERVER-ONLY pure, deterministic, stepwise (v -> v + 1) schema migration runner
    for ServerSaveEnvelope payloads. Runs SaveSerializer.CheckDataStoreSafe before
    classification, cloning, or step execution; isolates caller inputs via deep
    copying; rejects unsupported, future, corrupt, missing-step, unsafe-output,
    and post-validation-failing migrations with envelope = nil; and performs zero
    yielding, DataStore calls, session-lock operations, or external side effects.

    API Boundary: Operates strictly on ServerSaveEnvelope payloads, not
    StoredPlayerRecord wrappers. Callers (e.g., Stage 4+ PlayerSaveQueue /
    PersistenceService) are responsible for skipping migration when
    recordState == "Uninitialized" and envelope == nil. Passing nil directly
    into MigrateEnvelopeIfNeeded or MigrateWithRegistry fails closed with
    status = "CorruptData".
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = Shared:WaitForChild("Constants")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local SchemaConstants = require(Constants:WaitForChild("SchemaConstants"))
local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local DeepCopyUtility = require(Utilities:WaitForChild("DeepCopyUtility"))

local Database = script.Parent
local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local ServerSaveValidator = require(Database:WaitForChild("ServerSaveValidator"))

local MAX_SAFE_INTEGER = 9007199254740991
local MAX_EXTRACTED_ISSUES = 256

-- Production baseline is v1 (MIN_SUPPORTED == CURRENT == 1): no v0 -> v1 step exists.
local DEFAULT_MIGRATION_REGISTRY: MigrationRegistry = table.freeze({})

export type MigrationStepFn = (workingEnvelope: { [unknown]: unknown }) -> unknown
export type MigrationRegistry = { [number]: MigrationStepFn }

export type MigrationStatus =
    | "AlreadyCurrent"
    | "Migrated"
    | "CorruptData"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"
    | "MissingMigrationStep"
    | "MigrationFailed"
    | "PostValidationFailed"

export type MigrationResult = {
    success: boolean,
    status: MigrationStatus,
    sourceVersion: number?,
    targetVersion: number,
    wasMigrated: boolean,
    stepsApplied: number,
    envelope: unknown?,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string?,
}

--- Trusted developer-supplied callback contract: must validate `migrated` and return
--- a ValidationReport without mutating `migrated` or any nested table.
export type PostValidatorFn = (migrated: unknown) -> CommonTypes.ValidationReport

local SaveMigrationRunner = {}
SaveMigrationRunner.MAX_EXTRACTED_ISSUES = MAX_EXTRACTED_ISSUES

local function isPositiveSafeInteger(value: unknown): boolean
    if typeof(value) ~= "number" then
        return false
    end
    local num = value :: number
    return num == num
        and num >= 1
        and num <= MAX_SAFE_INTEGER
        and num < math.huge
        and math.floor(num) == num
end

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

local function failResult(
    status: MigrationStatus,
    sourceVersion: number?,
    targetVersion: number,
    stepsApplied: number,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string
): MigrationResult
    return {
        success = false,
        status = status,
        sourceVersion = sourceVersion,
        targetVersion = targetVersion,
        wasMigrated = false,
        stepsApplied = stepsApplied,
        envelope = nil,
        issues = issues,
        errorMessage = errorMessage,
    }
end

local function makeSingleIssue(
    path: string,
    code: string,
    message: string
): { CommonTypes.ValidationIssue }
    return {
        {
            path = path,
            code = code,
            message = message,
        },
    }
end

local function extractSafeIssues(rawReport: unknown): (
    boolean,
    boolean,
    { CommonTypes.ValidationIssue },
    string?,
    string?
)
    if typeof(rawReport) ~= "table" or hasMetatable(rawReport) then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator must return a plain ValidationReport table."
    end

    local report = rawReport :: { [unknown]: unknown }
    if typeof(report.isValid) ~= "boolean" then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.isValid must be a boolean."
    end

    if typeof(report.issues) ~= "table" or hasMetatable(report.issues) then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.issues must be a plain array table."
    end

    local copied: { CommonTypes.ValidationIssue } = {}
    local rawIssues = report.issues :: { [unknown]: unknown }
    local count = 0
    local maxIndex = 0
    for key, _ in rawIssues do
        count += 1
        if count > MAX_EXTRACTED_ISSUES then
            local msg = string.format(
                "Post-validator report.issues exceeded maximum allowed count (%d).",
                MAX_EXTRACTED_ISSUES
            )
            return false, false, {}, "PostValidatorIssueLimitExceeded", msg
        end
        if not isPositiveSafeInteger(key) then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                "Post-validator report.issues must use positive integer keys."
        end
        local idx = key :: number
        if idx > maxIndex then
            maxIndex = idx
        end
    end
    if count ~= maxIndex then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.issues cannot contain sparse holes."
    end

    for i = 1, count do
        local entry = rawIssues[i]
        if typeof(entry) ~= "table" or hasMetatable(entry) then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                string.format("Post-validator report.issues[%d] must be a plain table.", i)
        end
        local item = entry :: { [unknown]: unknown }
        if
            typeof(item.path) ~= "string"
            or typeof(item.code) ~= "string"
            or typeof(item.message) ~= "string"
        then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                string.format(
                    "Post-validator report.issues[%d] must have string path, code, and message.",
                    i
                )
        end
        table.insert(copied, {
            path = item.path :: string,
            code = item.code :: string,
            message = item.message :: string,
        })
    end

    return true, report.isValid :: boolean, copied, nil, nil
end

local function runPostValidator(
    candidate: unknown,
    postValidator: PostValidatorFn
): (boolean, { CommonTypes.ValidationIssue }, string?)
    local ok, rawReport = pcall(postValidator, candidate)
    if not ok then
        local msg = "Post-validation threw an error: " .. formatErrorMessage(rawReport)
        return false, makeSingleIssue("envelope", "PostValidatorError", msg), msg
    end

    local reportOk, isValid, copiedIssues, reportErrCode, reportErr = extractSafeIssues(rawReport)
    if not reportOk then
        local code = reportErrCode or "InvalidPostValidatorReport"
        local msg = reportErr or "Post-validator returned an invalid report."
        return false, makeSingleIssue("envelope", code, msg), msg
    end

    if not isValid then
        if #copiedIssues == 0 then
            local msg = "Post-migration validation failed."
            return false, makeSingleIssue("envelope", "PostValidationFailed", msg), msg
        end
        local firstMsg = copiedIssues[1].message
        local summary = if #copiedIssues == 1
            then firstMsg
            else string.format(
                "Post-migration validation failed with %d issues: %s",
                #copiedIssues,
                firstMsg
            )
        return false, copiedIssues, summary
    end

    return true, {}, nil
end

--- Migrates `rawEnvelope` sequentially (v -> v + 1) from `sourceVersion` up to
--- `targetCurrentVersion` using an explicit migration `registry`. Rejects unsafe,
--- corrupt, unsupported, future, missing-step, throwing, unbumped/skipped, and
--- post-validation-failing payloads without mutating caller inputs.
--- Custom `postValidator` callbacks are trusted developer-supplied callbacks and
--- must inspect `migrated` and return a ValidationReport without mutating it.
function SaveMigrationRunner.MigrateWithRegistry(
    rawEnvelope: unknown,
    registry: MigrationRegistry,
    targetCurrentVersion: number,
    targetMinSupported: number,
    postValidator: PostValidatorFn?
): MigrationResult
    if not isPositiveSafeInteger(targetMinSupported) then
        error("targetMinSupported must be a finite positive safe integer.", 2)
    end
    if not isPositiveSafeInteger(targetCurrentVersion) then
        error("targetCurrentVersion must be a finite positive safe integer.", 2)
    end
    if targetCurrentVersion < targetMinSupported then
        error("targetCurrentVersion must be >= targetMinSupported.", 2)
    end
    if typeof(registry) ~= "table" or hasMetatable(registry) then
        error("registry must be a plain table without a metatable.", 2)
    end
    if postValidator ~= nil and typeof(postValidator) ~= "function" then
        error("postValidator must be a function or nil.", 2)
    end

    local preSafety = SaveSerializer.CheckDataStoreSafe(rawEnvelope)
    if not preSafety.isSafe then
        local msg = preSafety.errorMessage or "Envelope is not DataStore-safe."
        return failResult(
            "CorruptData",
            nil,
            targetCurrentVersion,
            0,
            makeSingleIssue(
                preSafety.errorPath or "envelope",
                preSafety.errorCode or "UnsafePayload",
                msg
            ),
            msg
        )
    end

    local classification = ServerSaveValidator.ClassifyEnvelopeSchemaVersion(
        rawEnvelope,
        targetCurrentVersion,
        targetMinSupported
    )

    if classification.status == "CorruptSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "CorruptSchemaVersion",
                message = "Envelope schemaVersion is missing or corrupt.",
            }
        return failResult("CorruptData", nil, targetCurrentVersion, 0, { issue }, issue.message)
    end

    if classification.status == "UnsupportedSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "UnsupportedSchemaVersion",
                message = "Envelope schemaVersion is below minimum supported version.",
            }
        return failResult(
            "UnsupportedSchemaVersion",
            classification.schemaVersion,
            targetCurrentVersion,
            0,
            { issue },
            issue.message
        )
    end

    if classification.status == "FutureSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "FutureSchemaVersion",
                message = "Envelope schemaVersion exceeds current supported version.",
            }
        return failResult(
            "FutureSchemaVersion",
            classification.schemaVersion,
            targetCurrentVersion,
            0,
            { issue },
            issue.message
        )
    end

    local sourceVersion = classification.schemaVersion
    if sourceVersion == nil then
        local msg = "Envelope schemaVersion classification omitted version number."
        return failResult(
            "CorruptData",
            nil,
            targetCurrentVersion,
            0,
            makeSingleIssue("envelope.schemaVersion", "CorruptSchemaVersion", msg),
            msg
        )
    end

    -- Deep-copy before validation or step execution so callers remain strictly isolated.
    local working: unknown = DeepCopyUtility.DeepCopy(rawEnvelope)

    if classification.status == "SupportedCurrent" then
        if postValidator ~= nil then
            local postOk, postIssues, postErr = runPostValidator(working, postValidator)
            if not postOk then
                return failResult(
                    "PostValidationFailed",
                    sourceVersion,
                    targetCurrentVersion,
                    0,
                    postIssues,
                    postErr or "Post-migration validation failed."
                )
            end
        end

        return {
            success = true,
            status = "AlreadyCurrent",
            sourceVersion = sourceVersion,
            targetVersion = targetCurrentVersion,
            wasMigrated = false,
            stepsApplied = 0,
            envelope = working,
            issues = {},
            errorMessage = nil,
        }
    end

    -- Snapshot the full v -> v + 1 chain so partial migrations never start if a step
    -- is missing and mid-migration registry mutations cannot alter the planned chain.
    local plannedSteps: { MigrationStepFn } = {}
    for v = sourceVersion, targetCurrentVersion - 1 do
        local stepFn = registry[v]
        if typeof(stepFn) ~= "function" then
            local msg =
                string.format("Missing migration step from schema version %d to %d.", v, v + 1)
            return failResult(
                "MissingMigrationStep",
                sourceVersion,
                targetCurrentVersion,
                0,
                makeSingleIssue("envelope.schemaVersion", "MissingMigrationStep", msg),
                msg
            )
        end
        table.insert(plannedSteps, stepFn)
    end

    local stepsApplied = 0
    for v = sourceVersion, targetCurrentVersion - 1 do
        local expectedNextVersion = v + 1
        local stepFn = plannedSteps[stepsApplied + 1]
        local ok, stepResult = pcall(stepFn, working :: { [unknown]: unknown })
        if not ok then
            local msg = string.format(
                "Migration step %d -> %d failed: %s",
                v,
                expectedNextVersion,
                formatErrorMessage(stepResult)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope", "MigrationStepError", msg),
                msg
            )
        end

        if typeof(stepResult) ~= "table" then
            local msg = string.format(
                "Migration step %d -> %d must return a table (got %s).",
                v,
                expectedNextVersion,
                typeof(stepResult)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope", "InvalidMigrationOutput", msg),
                msg
            )
        end

        local stepSafety = SaveSerializer.CheckDataStoreSafe(stepResult)
        if not stepSafety.isSafe then
            local msg = string.format(
                "Migration step %d -> %d produced an unsafe table: %s",
                v,
                expectedNextVersion,
                stepSafety.errorMessage or "payload is not DataStore-safe."
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue(
                    stepSafety.errorPath or "envelope",
                    stepSafety.errorCode or "UnsafeMigrationOutput",
                    msg
                ),
                msg
            )
        end

        local nextVersion = (stepResult :: { [unknown]: unknown }).schemaVersion
        if nextVersion ~= expectedNextVersion then
            local msg = string.format(
                "Migration step %d -> %d must set schemaVersion to %d (got %s).",
                v,
                expectedNextVersion,
                expectedNextVersion,
                tostring(nextVersion)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope.schemaVersion", "InvalidStepSchemaVersion", msg),
                msg
            )
        end

        -- Re-clone after every step to prevent mutable subtable aliasing across steps.
        working = DeepCopyUtility.DeepCopy(stepResult)
        stepsApplied += 1
    end

    if postValidator ~= nil then
        local postOk, postIssues, postErr = runPostValidator(working, postValidator)
        if not postOk then
            return failResult(
                "PostValidationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                postIssues,
                postErr or "Post-migration validation failed."
            )
        end
    end

    return {
        success = true,
        status = "Migrated",
        sourceVersion = sourceVersion,
        targetVersion = targetCurrentVersion,
        wasMigrated = true,
        stepsApplied = stepsApplied,
        envelope = working,
        issues = {},
        errorMessage = nil,
    }
end

--- Migrates `rawEnvelope` against the production SchemaConstants version bounds
--- and validates the resulting envelope with ServerSaveValidator.ValidateEnvelope.
function SaveMigrationRunner.MigrateEnvelopeIfNeeded(rawEnvelope: unknown): MigrationResult
    return SaveMigrationRunner.MigrateWithRegistry(
        rawEnvelope,
        DEFAULT_MIGRATION_REGISTRY,
        SchemaConstants.CURRENT_SCHEMA_VERSION,
        SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION,
        ServerSaveValidator.ValidateEnvelope
    )
end

return table.freeze(SaveMigrationRunner)

end

local SaveMigrationRunner = __require(__nodesById["ServerScriptService.Database.SaveMigrationRunner"])
local ServerSaveValidator = __require(__nodesById["ServerScriptService.Database.ServerSaveValidator"])
local DeepCopyUtility = __require(__nodesById["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"])

local passed = 0
local failed = 0

local function runTest(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed += 1
        print("[PASS] " .. name)
    else
        failed += 1
        print("[FAIL] " .. name .. " -> " .. tostring(err))
    end
end

local function hasIssueCode(result, code)
    for _, issue in result.issues do
        if issue.code == code then
            return true
        end
    end
    return false
end

local function deepEqual(a, b)
    if typeof(a) ~= typeof(b) then
        return false
    end
    if typeof(a) ~= "table" then
        return a == b
    end
    for k, v in a do
        if not deepEqual(v, b[k]) then
            return false
        end
    end
    for k, _ in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end

local function makeBaseAttributes(val)
    local v = val or 15
    return {
        Strength = v,
        Endurance = v,
        Agility = v,
        Vitality = v,
        Intelligence = v,
        Perception = v,
        Willpower = v,
        Memory = v,
        Charisma = v,
        Persuasion = v,
        Reputation = v,
    }
end

local function makeValidV1Envelope()
    return {
        schemaVersion = 1,
        currentYear = 25,
        activeCharacterId = "char_child1",
        characters = {
            char_child1 = {
                id = "char_child1",
                fullName = "Ari Vale",
                birthYear = 10,
                biologicalLineageId = "blin_vale",
                householdId = "hhld_main",
                legacyId = "leg_vale",
                baseAttributes = makeBaseAttributes(15),
                skills = {
                    skl_sword = {
                        id = "skl_sword",
                        templateId = "swordsmanship",
                        level = 6,
                        progressToNextLevel = 0.5,
                    },
                    skl_master = {
                        id = "skl_master",
                        templateId = "stealth",
                        level = 7,
                        progressToNextLevel = 0,
                    },
                },
                traits = {
                    trt_calm = {
                        id = "trt_calm",
                        templateId = "calm_mind",
                        origin = "Inborn",
                        manifestationState = "Manifested",
                        discoveryState = "Discovered",
                        acquiredYear = 10,
                    },
                },
                supernatural = {
                    rank = "Dormant",
                    coreClass = nil,
                    aspect = nil,
                    bloodline = nil,
                    flaw = nil,
                    abilities = {
                        abl_step = {
                            id = "abl_step",
                            templateId = "shadow_step",
                        },
                    },
                },
                biologicalParentage = {
                    motherId = "char_anc1",
                    fatherId = nil,
                    isParentageActuallyUnknown = false,
                },
                personalChronicle = {
                    characterId = "char_child1",
                    entries = {
                        {
                            id = "chr_1",
                            year = 12,
                            scope = "Personal",
                            eventKey = "met_minor_npc",
                            summary = "Spoke with an unpersisted merchant.",
                            actorIds = { "char_child1", "char_minor_npc_99" },
                        },
                    },
                },
                knowledge = {
                    selfKnowledge = {
                        knowsBiologicalParentage = true,
                        knowsBiologicalLineage = true,
                    },
                    knownAncestors = {
                        char_anc1 = {
                            knowsBiologicalParentage = false,
                            knowsBiologicalLineage = true,
                        },
                    },
                },
                hiddenPotential = {
                    potential = 42.5,
                    affinity = 0.75,
                    adaptability = 10,
                    resonance = -1.25,
                    latentTraitSeeds = {
                        seed_shadow_1 = {
                            seedId = "seed_shadow_1",
                            traitTemplateId = "night_vision",
                            origin = "Inherited",
                            inheritedFromCharacterId = "char_anc1",
                        },
                    },
                },
            },
        },
        households = {
            hhld_main = {
                householdId = "hhld_main",
                name = "Vale House",
                memberIds = { "char_child1" },
                socialLinks = {
                    {
                        relationshipId = "rel_1",
                        householdId = "hhld_main",
                        subjectCharacterId = "char_anc1",
                        targetCharacterId = "char_child1",
                        relationKind = "BiologicalParent",
                        isAdoptive = false,
                        isLegalGuardian = true,
                        startYear = 10,
                        endYear = 20,
                    },
                },
            },
        },
        legacies = {
            leg_vale = {
                legacyId = "leg_vale",
                lineageName = "House Vale",
                familyChronicle = {
                    legacyId = "leg_vale",
                    entries = {
                        {
                            id = "chr_fam1",
                            year = 10,
                            scope = "Family",
                            eventKey = "birth",
                            summary = "Heir born.",
                            actorIds = { "char_child1", "char_ext_unpersisted" },
                        },
                    },
                },
                ancestorArchive = {
                    char_anc1 = {
                        characterId = "char_anc1",
                        fullName = "Mira Vale",
                        birthYear = -20,
                        deathYear = 20,
                        biologicalLineageId = "blin_vale",
                        lastHouseholdId = "hhld_dissolved_old",
                        legacyId = "leg_vale",
                        biologicalParentage = {
                            motherId = nil,
                            fatherId = nil,
                            isParentageActuallyUnknown = false,
                        },
                        highestRank = "Awakened",
                        inheritedBloodlineId = "bld_vale",
                        notableSummary = "Founder.",
                    },
                },
                archivedCharacterSelfKnowledge = {
                    char_anc1 = {
                        knowsBiologicalParentage = true,
                        knowsBiologicalLineage = true,
                    },
                },
            },
        },
    }
end

local function makeV3Validator()
    return function(migrated)
        local issues = {}
        if typeof(migrated) ~= "table" then
            return { isValid = false, issues = { { path = "envelope", code = "InvalidType", message = "Not a table." } } }
        end
        if migrated.schemaVersion ~= 3 then
            table.insert(issues, { path = "envelope.schemaVersion", code = "WrongVersion", message = "Expected v3." })
        end
        if typeof(migrated.v2Tag) ~= "string" then
            table.insert(issues, { path = "envelope.v2Tag", code = "MissingV2Tag", message = "Missing v2Tag." })
        end
        if typeof(migrated.v3Notes) ~= "table" then
            table.insert(issues, { path = "envelope.v3Notes", code = "MissingV3Notes", message = "Missing v3Notes." })
        end
        return { isValid = #issues == 0, issues = issues }
    end
end

local function makeV1ToV3Registry(log)
    return {
        [1] = function(env)
            if log ~= nil then
                table.insert(log, "1->2")
            end
            env.schemaVersion = 2
            env.v2Tag = "migrated_v2"
            return env
        end,
        [2] = function(env)
            if log ~= nil then
                table.insert(log, "2->3")
            end
            env.schemaVersion = 3
            env.v3Notes = { migratedFrom = 1 }
            return env
        end,
    }
end

runTest("SMR-01 Production v1 envelope returns AlreadyCurrent with isolated deep copy", function()
    local original = makeValidV1Envelope()
    local snapshot = DeepCopyUtility.DeepCopy(original)
    local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(original)
    assert(res.success and res.status == "AlreadyCurrent")
    assert(res.sourceVersion == 1 and res.targetVersion == 1)
    assert(not res.wasMigrated and res.stepsApplied == 0)
    assert(#res.issues == 0 and res.errorMessage == nil)
    assert(res.envelope ~= nil and res.envelope ~= original)
    assert(deepEqual(res.envelope, snapshot))

    res.envelope.currentYear = 999
    res.envelope.characters.char_child1.fullName = "Mutated"
    assert(deepEqual(original, snapshot))
end)

runTest("SMR-02 Production rejects unsupported historical versions (v0, negative)", function()
    for _, ver in { 0, -1, -100 } do
        local env = makeValidV1Envelope()
        env.schemaVersion = ver
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(env)
        assert(not res.success and res.status == "UnsupportedSchemaVersion")
        assert(res.sourceVersion == ver and res.targetVersion == 1)
        assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
        assert(#res.issues >= 1 and hasIssueCode(res, "UnsupportedSchemaVersion"))
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end
end)

runTest("SMR-03 Production rejects future schema versions (v2, v99)", function()
    for _, ver in { 2, 99 } do
        local env = makeValidV1Envelope()
        env.schemaVersion = ver
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(env)
        assert(not res.success and res.status == "FutureSchemaVersion")
        assert(res.sourceVersion == ver and res.targetVersion == 1)
        assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
        assert(#res.issues >= 1 and hasIssueCode(res, "FutureSchemaVersion"))
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end
end)

runTest("SMR-04 Production rejects malformed schema versions and non-table envelopes", function()
    for _, badEnv in {
        "not_a_table",
        123,
        true,
        { currentYear = 10 },
        { schemaVersion = "1" },
        { schemaVersion = 1.5 },
        { schemaVersion = true },
        { schemaVersion = 0 / 0 },
        { schemaVersion = math.huge },
        { schemaVersion = -math.huge },
    } do
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(badEnv)
        assert(not res.success and res.status == "CorruptData")
        assert(res.sourceVersion == nil and res.targetVersion == 1)
        assert(res.envelope == nil and #res.issues >= 1)
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end

    local nilRes = SaveMigrationRunner.MigrateEnvelopeIfNeeded(nil)
    assert(not nilRes.success and nilRes.status == "CorruptData" and nilRes.envelope == nil)
    assert(hasIssueCode(nilRes, "InvalidType"))
    assert(typeof(nilRes.errorMessage) == "string" and #nilRes.errorMessage > 0)
end)

runTest("SMR-05 Production MigrateEnvelopeIfNeeded rejects invalid v1 envelope via post-validation", function()
    local bad = makeValidV1Envelope()
    bad.characters.char_child1.effectiveAttributes = makeBaseAttributes(20)
    local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(bad)
    assert(not res.success and res.status == "PostValidationFailed")
    assert(res.sourceVersion == 1 and res.targetVersion == 1)
    assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
    assert(hasIssueCode(res, "UnexpectedKey"))
end)

runTest("SMR-06 Synthetic v1 -> v2 single-step migration succeeds", function()
    local env = makeValidV1Envelope()
    local registry = {
        [1] = function(working)
            working.schemaVersion = 2
            working.migratedFlag = true
            return working
        end,
    }
    local validator = function(migrated)
        local ok = typeof(migrated) == "table" and migrated.schemaVersion == 2 and migrated.migratedFlag == true
        return {
            isValid = ok,
            issues = if ok then {} else { { path = "envelope", code = "BadV2", message = "Invalid v2." } },
        }
    end
    local res = SaveMigrationRunner.MigrateWithRegistry(env, registry, 2, 1, validator)
    assert(res.success and res.status == "Migrated")
    assert(res.sourceVersion == 1 and res.targetVersion == 2)
    assert(res.wasMigrated and res.stepsApplied == 1)
    assert(res.envelope ~= nil and res.envelope.schemaVersion == 2 and res.envelope.migratedFlag == true)
    assert(env.schemaVersion == 1 and env.migratedFlag == nil)
end)

runTest("SMR-07 Multi-version v1 -> v2 -> v3 executes strictly sequentially without yielding", function()
    local log = {}
    local env = makeValidV1Envelope()
    local registry = makeV1ToV3Registry(log)
    local co = coroutine.create(function()
        return SaveMigrationRunner.MigrateWithRegistry(env, registry, 3, 1, makeV3Validator())
    end)
    local ok, res = coroutine.resume(co)
    assert(ok and coroutine.status(co) == "dead")
    assert(res.success and res.status == "Migrated")
    assert(res.sourceVersion == 1 and res.targetVersion == 3)
    assert(res.wasMigrated and res.stepsApplied == 2)
    assert(#log == 2 and log[1] == "1->2" and log[2] == "2->3")
    assert(res.envelope.schemaVersion == 3 and res.envelope.v2Tag == "migrated_v2")
end)

runTest("SMR-08 Migration preserves Chronicles, AncestorArchive, Lineage, Knowledge, and SocialLinks", function()
    local env = makeValidV1Envelope()
    local baseline = DeepCopyUtility.DeepCopy(env)
    local res = SaveMigrationRunner.MigrateWithRegistry(env, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(res.success and res.envelope ~= nil)

    local m = res.envelope
    assert(deepEqual(m.characters.char_child1.personalChronicle, baseline.characters.char_child1.personalChronicle))
    assert(deepEqual(m.legacies.leg_vale.familyChronicle, baseline.legacies.leg_vale.familyChronicle))
    assert(deepEqual(m.legacies.leg_vale.ancestorArchive, baseline.legacies.leg_vale.ancestorArchive))
    assert(deepEqual(m.legacies.leg_vale.archivedCharacterSelfKnowledge, baseline.legacies.leg_vale.archivedCharacterSelfKnowledge))
    assert(deepEqual(m.characters.char_child1.knowledge, baseline.characters.char_child1.knowledge))
    assert(deepEqual(m.characters.char_child1.biologicalParentage, baseline.characters.char_child1.biologicalParentage))
    assert(deepEqual(m.characters.char_child1.hiddenPotential, baseline.characters.char_child1.hiddenPotential))
    assert(deepEqual(m.households.hhld_main.socialLinks, baseline.households.hhld_main.socialLinks))
    assert(m.characters.char_child1.biologicalLineageId == baseline.characters.char_child1.biologicalLineageId)
end)

runTest("SMR-09 Input immutability on success and mid-chain failure", function()
    local env = makeValidV1Envelope()
    local snapshot = DeepCopyUtility.DeepCopy(env)
    local okRes = SaveMigrationRunner.MigrateWithRegistry(env, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(okRes.success and okRes.status == "Migrated" and okRes.envelope ~= nil)
    assert(deepEqual(env, snapshot))
    okRes.envelope.currentYear = 555
    okRes.envelope.characters.char_child1.fullName = "ChangedAfterSuccess"
    assert(deepEqual(env, snapshot))

    local failingRegistry = {
        [1] = function(working)
            working.currentYear = 999
            working.legacies.leg_vale.ancestorArchive.char_anc1.fullName = "CORRUPTED"
            working.schemaVersion = 2
            return working
        end,
        [2] = function(_working)
            error("simulated step 2 failure")
        end,
    }
    local failRes = SaveMigrationRunner.MigrateWithRegistry(env, failingRegistry, 3, 1, makeV3Validator())
    assert(not failRes.success and failRes.status == "MigrationFailed")
    assert(failRes.envelope == nil and not failRes.wasMigrated and failRes.stepsApplied == 1)
    assert(hasIssueCode(failRes, "MigrationStepError"))
    assert(deepEqual(env, snapshot))
end)

runTest("SMR-10 Stepwise isolation prevents cross-step aliasing and mid-run registry mutation", function()
    local capturedFromStep1 = nil
    local env = makeValidV1Envelope()
    local registry
    registry = {
        [1] = function(working)
            working.schemaVersion = 2
            working.v2Tag = "initial"
            working.sharedSub = { marker = "original" }
            capturedFromStep1 = working
            -- Attempt to sabotage planned step 2 mid-migration.
            registry[2] = nil
            return working
        end,
        [2] = function(working)
            working.schemaVersion = 3
            working.v2Tag = "updated_in_step_2"
            working.sharedSub.marker = "mutated_in_step_2"
            working.v3Notes = { ok = true }
            return working
        end,
    }
    local res = SaveMigrationRunner.MigrateWithRegistry(env, registry, 3, 1, makeV3Validator())
    assert(res.success and res.status == "Migrated" and res.stepsApplied == 2)
    assert(capturedFromStep1 ~= res.envelope)
    assert(capturedFromStep1.sharedSub ~= res.envelope.sharedSub)
    assert(capturedFromStep1.v2Tag == "initial")
    assert(capturedFromStep1.sharedSub.marker == "original")
    assert(res.envelope.v2Tag == "updated_in_step_2")
    assert(res.envelope.sharedSub.marker == "mutated_in_step_2")
end)

runTest("SMR-11 Determinism: repeated migrations produce deeply equivalent results and idempotent re-run", function()
    local envA = makeValidV1Envelope()
    local envB = makeValidV1Envelope()
    local resA = SaveMigrationRunner.MigrateWithRegistry(envA, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    local resB = SaveMigrationRunner.MigrateWithRegistry(envB, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(resA.success and resB.success)
    assert(resA.status == resB.status and resA.stepsApplied == resB.stepsApplied and resA.wasMigrated == resB.wasMigrated)
    assert(deepEqual(resA.envelope, resB.envelope))

    local resRerun = SaveMigrationRunner.MigrateWithRegistry(resA.envelope, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(resRerun.success and resRerun.status == "AlreadyCurrent")
    assert(not resRerun.wasMigrated and resRerun.stepsApplied == 0)
    assert(deepEqual(resRerun.envelope, resA.envelope))
end)

runTest("SMR-12 Missing migration step aborts before executing any step", function()
    local step1Calls = 0
    local env = makeValidV1Envelope()
    local missingStep2 = {
        [1] = function(working)
            step1Calls += 1
            working.schemaVersion = 2
            return working
        end,
    }
    local r1 = SaveMigrationRunner.MigrateWithRegistry(env, missingStep2, 3, 1, makeV3Validator())
    assert(not r1.success and r1.status == "MissingMigrationStep")
    assert(r1.stepsApplied == 0 and r1.envelope == nil and step1Calls == 0)
    assert(hasIssueCode(r1, "MissingMigrationStep"))

    local nonFnStep2 = {
        [1] = function(working)
            step1Calls += 1
            working.schemaVersion = 2
            return working
        end,
        [2] = "not_a_function",
    }
    local r2 = SaveMigrationRunner.MigrateWithRegistry(env, nonFnStep2, 3, 1, makeV3Validator())
    assert(not r2.success and r2.status == "MissingMigrationStep")
    assert(r2.stepsApplied == 0 and r2.envelope == nil and step1Calls == 0)
    assert(hasIssueCode(r2, "MissingMigrationStep"))
end)

runTest("SMR-13 Bad step outputs fail closed (nil, primitive, unbumped, skipped, downgraded, non-integer)", function()
    local badOutputs = {
        { name = "nil", code = "InvalidMigrationOutput", fn = function() return nil end },
        { name = "number", code = "InvalidMigrationOutput", fn = function() return 42 end },
        { name = "string", code = "InvalidMigrationOutput", fn = function() return "bad" end },
        { name = "unbumped", code = "InvalidStepSchemaVersion", fn = function(e) return e end },
        { name = "skipped_1_to_3", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 3 return e end },
        { name = "downgraded", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 0 return e end },
        { name = "string_ver", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = "2" return e end },
        { name = "float_ver", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 2.5 return e end },
    }
    for _, case in badOutputs do
        local env = makeValidV1Envelope()
        local res = SaveMigrationRunner.MigrateWithRegistry(env, { [1] = case.fn }, 2, 1, nil)
        assert(not res.success and res.status == "MigrationFailed", case.name)
        assert(res.envelope == nil and not res.wasMigrated and res.stepsApplied == 0, case.name)
        assert(hasIssueCode(res, case.code), case.name)
    end
end)

runTest("SMR-14 Unsafe step outputs fail closed without invoking metamethods", function()
    local iterCalled = false
    local indexCalled = false
    local unsafeOutputs = {
        {
            name = "cycle",
            code = "CyclicTable",
            fn = function(e)
                e.schemaVersion = 2
                e.loop = e
                return e
            end,
        },
        {
            name = "metatable",
            code = "HasMetatable",
            fn = function()
                return setmetatable({ schemaVersion = 2 }, {
                    __iter = function()
                        iterCalled = true
                        return function() return nil end
                    end,
                    __index = function()
                        indexCalled = true
                        return 2
                    end,
                })
            end,
        },
        {
            name = "nan",
            code = "NonFiniteNumber",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = 0 / 0
                return e
            end,
        },
        {
            name = "utf8",
            code = "InvalidUtf8",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = "\255"
                return e
            end,
        },
        {
            name = "fn_val",
            code = "UnsupportedType",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = function() end
                return e
            end,
        },
        {
            name = "depth_65",
            code = "MaxDepthExceeded",
            fn = function(e)
                e.schemaVersion = 2
                local cur = e
                for _ = 1, 65 do
                    local nxt = {}
                    cur.child = nxt
                    cur = nxt
                end
                return e
            end,
        },
    }
    for _, case in unsafeOutputs do
        local env = makeValidV1Envelope()
        local res = SaveMigrationRunner.MigrateWithRegistry(env, { [1] = case.fn }, 2, 1, nil)
        assert(not res.success and res.status == "MigrationFailed", case.name)
        assert(res.envelope == nil and hasIssueCode(res, case.code), case.name)
    end
    assert(not iterCalled and not indexCalled)
end)

runTest("SMR-15 Unknown or ambiguous historical fields fail safely rather than being discarded", function()
    -- Case A: Historical step fails closed when encountering an unknown historical field.
    local envWithUnknown = makeValidV1Envelope()
    envWithUnknown.mysteryLegacyField = { unmapped = true }
    local snapshot = DeepCopyUtility.DeepCopy(envWithUnknown)
    local strictStepRegistry = {
        [1] = function(working)
            if working.mysteryLegacyField ~= nil then
                error("Unknown historical field: mysteryLegacyField")
            end
            working.schemaVersion = 2
            return working
        end,
    }
    local rA = SaveMigrationRunner.MigrateWithRegistry(envWithUnknown, strictStepRegistry, 2, 1, nil)
    assert(not rA.success and rA.status == "MigrationFailed" and rA.envelope == nil)
    assert(hasIssueCode(rA, "MigrationStepError"))
    assert(deepEqual(envWithUnknown, snapshot))

    -- Case B: Production validator rejects an unknown field left on a current-schema envelope.
    local rB = SaveMigrationRunner.MigrateEnvelopeIfNeeded(envWithUnknown)
    assert(not rB.success and rB.status == "PostValidationFailed" and rB.envelope == nil)
    assert(hasIssueCode(rB, "UnexpectedKey"))
end)

runTest("SMR-16 Post-validation failure handling (invalid, empty issues, throw, malformed report)", function()
    local env1 = makeValidV1Envelope()
    local r1 = SaveMigrationRunner.MigrateWithRegistry(env1, { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = { { path = "envelope.x", code = "BadX", message = "x invalid" } } }
    end)
    assert(not r1.success and r1.status == "PostValidationFailed" and r1.envelope == nil)
    assert(not r1.wasMigrated and r1.stepsApplied == 1 and hasIssueCode(r1, "BadX"))
    assert(typeof(r1.errorMessage) == "string" and #r1.errorMessage > 0)

    local r2 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = {} }
    end)
    assert(not r2.success and r2.status == "PostValidationFailed" and r2.envelope == nil)
    assert(hasIssueCode(r2, "PostValidationFailed"))
    assert(typeof(r2.errorMessage) == "string" and #r2.errorMessage > 0)

    local r3 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        error("validator crashed")
    end)
    assert(not r3.success and r3.status == "PostValidationFailed" and r3.envelope == nil)
    assert(hasIssueCode(r3, "PostValidatorError"))
    assert(typeof(r3.errorMessage) == "string" and #r3.errorMessage > 0)

    local r4 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = true, issues = "not_an_array" }
    end)
    assert(not r4.success and r4.status == "PostValidationFailed" and r4.envelope == nil)
    assert(hasIssueCode(r4, "InvalidPostValidatorReport"))
    assert(typeof(r4.errorMessage) == "string" and #r4.errorMessage > 0)

    local r5 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = { [1] = { path = "a", code = "b", message = "c" }, [3] = { path = "d", code = "e", message = "f" } } }
    end)
    assert(not r5.success and r5.status == "PostValidationFailed" and r5.envelope == nil)
    assert(hasIssueCode(r5, "InvalidPostValidatorReport"))
    assert(typeof(r5.errorMessage) == "string" and #r5.errorMessage > 0)
end)

runTest("SMR-17 Unsafe raw inputs fail closed with zero migration steps and zero metamethod calls", function()
    local stepCalls = 0
    local registry = {
        [1] = function(e)
            stepCalls += 1
            e.schemaVersion = 2
            return e
        end,
    }

    local cyc = { schemaVersion = 1 }
    cyc.self = cyc
    local rCyc = SaveMigrationRunner.MigrateWithRegistry(cyc, registry, 2, 1, nil)
    assert(not rCyc.success and rCyc.status == "CorruptData" and hasIssueCode(rCyc, "CyclicTable"))

    local iterCalled = false
    local indexCalled = false
    local mtEnv = setmetatable({ schemaVersion = 1 }, {
        __iter = function()
            iterCalled = true
            return function() return nil end
        end,
        __index = function()
            indexCalled = true
            return 1
        end,
    })
    local rMt = SaveMigrationRunner.MigrateWithRegistry(mtEnv, registry, 2, 1, nil)
    assert(not rMt.success and rMt.status == "CorruptData" and hasIssueCode(rMt, "HasMetatable"))
    assert(not iterCalled and not indexCalled)

    local deep = { schemaVersion = 1 }
    local cur = deep
    for _ = 1, 500 do
        local nxt = {}
        cur.next = nxt
        cur = nxt
    end
    local rDeep = SaveMigrationRunner.MigrateWithRegistry(deep, registry, 2, 1, nil)
    assert(not rDeep.success and rDeep.status == "CorruptData" and hasIssueCode(rDeep, "MaxDepthExceeded"))

    local nanEnv = { schemaVersion = 1, x = 0 / 0 }
    local rNan = SaveMigrationRunner.MigrateWithRegistry(nanEnv, registry, 2, 1, nil)
    assert(not rNan.success and rNan.status == "CorruptData" and hasIssueCode(rNan, "NonFiniteNumber"))

    local utf8Env = { schemaVersion = 1, x = "\255" }
    local rUtf8 = SaveMigrationRunner.MigrateWithRegistry(utf8Env, registry, 2, 1, nil)
    assert(not rUtf8.success and rUtf8.status == "CorruptData" and hasIssueCode(rUtf8, "InvalidUtf8"))

    assert(stepCalls == 0)
end)

runTest("SMR-18 Invalid config, registry, or postValidator arguments throw clear errors", function()
    local env = makeValidV1Envelope()
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 0, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 1.5, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 0 / 0, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 9007199254740992, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 1, 2, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, "bad_reg", 2, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, setmetatable({}, {}), 2, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 1, "bad_validator"))
end)

runTest("SMR-19 Custom minSupported/current bounds classify v1 unsupported, v4 future, v2->v3 migrated", function()
    local reg = {
        [2] = function(e)
            e.schemaVersion = 3
            return e
        end,
    }
    local v1 = { schemaVersion = 1 }
    local r1 = SaveMigrationRunner.MigrateWithRegistry(v1, reg, 3, 2, nil)
    assert(not r1.success and r1.status == "UnsupportedSchemaVersion" and r1.sourceVersion == 1)

    local v4 = { schemaVersion = 4 }
    local r4 = SaveMigrationRunner.MigrateWithRegistry(v4, reg, 3, 2, nil)
    assert(not r4.success and r4.status == "FutureSchemaVersion" and r4.sourceVersion == 4)

    local v2 = { schemaVersion = 2, kept = "yes" }
    local r2 = SaveMigrationRunner.MigrateWithRegistry(v2, reg, 3, 2, nil)
    assert(r2.success and r2.status == "Migrated" and r2.stepsApplied == 1 and r2.envelope.kept == "yes")

    local v3 = { schemaVersion = 3, kept = "yes" }
    local r3 = SaveMigrationRunner.MigrateWithRegistry(v3, reg, 3, 2, nil)
    assert(r3.success and r3.status == "AlreadyCurrent" and r3.stepsApplied == 0)
end)

runTest("SMR-20 Frozen registry and frozen rawEnvelope succeed without mutation", function()
    local frozenEnv = DeepCopyUtility.DeepFreeze(makeValidV1Envelope())
    local frozenReg = table.freeze(makeV1ToV3Registry())
    local rCurrent = SaveMigrationRunner.MigrateEnvelopeIfNeeded(frozenEnv)
    assert(rCurrent.success and rCurrent.status == "AlreadyCurrent")
    assert(rCurrent.envelope ~= frozenEnv and not table.isfrozen(rCurrent.envelope))

    local rMig = SaveMigrationRunner.MigrateWithRegistry(frozenEnv, frozenReg, 3, 1, makeV3Validator())
    assert(rMig.success and rMig.status == "Migrated" and rMig.stepsApplied == 2)
    assert(not table.isfrozen(rMig.envelope))
    assert(table.isfrozen(frozenEnv) and table.isfrozen(frozenReg))
end)

runTest("SMR-21 Post-validator accepts exactly MAX_EXTRACTED_ISSUES (256) issues", function()
    local maxCount = SaveMigrationRunner.MAX_EXTRACTED_ISSUES
    assert(maxCount == 256)
    local issues = {}
    for i = 1, maxCount do
        issues[i] = {
            path = "envelope.field_" .. tostring(i),
            code = "Issue_" .. tostring(i),
            message = "msg " .. tostring(i),
        }
    end
    local res = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(e) e.schemaVersion = 2 return e end },
        2,
        1,
        function()
            return { isValid = false, issues = issues }
        end
    )
    assert(not res.success and res.status == "PostValidationFailed" and res.envelope == nil)
    assert(#res.issues == maxCount)
    assert(res.issues[1].code == "Issue_1" and res.issues[maxCount].code == "Issue_" .. tostring(maxCount))
end)

runTest("SMR-22 Post-validator rejects oversized issue arrays (257 and 50000) with PostValidatorIssueLimitExceeded", function()
    local maxCount = SaveMigrationRunner.MAX_EXTRACTED_ISSUES
    local overByOne = {}
    for i = 1, maxCount + 1 do
        overByOne[i] = {
            path = "envelope.field_" .. tostring(i),
            code = "Issue_" .. tostring(i),
            message = "msg " .. tostring(i),
        }
    end
    local r1 = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(e) e.schemaVersion = 2 return e end },
        2,
        1,
        function()
            return { isValid = false, issues = overByOne }
        end
    )
    assert(not r1.success and r1.status == "PostValidationFailed" and r1.envelope == nil)
    assert(#r1.issues == 1 and hasIssueCode(r1, "PostValidatorIssueLimitExceeded"))
    assert(typeof(r1.errorMessage) == "string" and string.find(r1.errorMessage, tostring(maxCount), 1, true) ~= nil)

    local huge = {}
    for i = 1, 50000 do
        huge[i] = { path = "p", code = "c", message = "m" }
    end
    local r2 = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(e) e.schemaVersion = 2 return e end },
        2,
        1,
        function()
            return { isValid = false, issues = huge }
        end
    )
    assert(not r2.success and r2.status == "PostValidationFailed" and r2.envelope == nil)
    assert(#r2.issues == 1 and hasIssueCode(r2, "PostValidatorIssueLimitExceeded"))
end)

runTest("SMR-23 Post-validator rejects sparse arrays, invalid keys, and metatable-bearing report/issues/entries", function()
    local stepReg = { [1] = function(e) e.schemaVersion = 2 return e end }
    local sampleIssue = { path = "envelope.x", code = "X", message = "bad x" }

    -- Small hole sparse array and huge-index sparse array
    local sparseCases = {
        { [1] = sampleIssue, [3] = sampleIssue },
        { [1] = sampleIssue, [1000000] = sampleIssue },
    }
    for _, sparseIssues in sparseCases do
        local res = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), stepReg, 2, 1, function()
            return { isValid = false, issues = sparseIssues }
        end)
        assert(not res.success and res.status == "PostValidationFailed" and res.envelope == nil)
        assert(hasIssueCode(res, "InvalidPostValidatorReport"))
    end

    -- Invalid keys: 0, -1, 1.5, string key
    local badKeyCases = {
        { [0] = sampleIssue },
        { [-1] = sampleIssue },
        { [1.5] = sampleIssue },
        { foo = sampleIssue },
    }
    for _, badIssues in badKeyCases do
        local res = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), stepReg, 2, 1, function()
            return { isValid = false, issues = badIssues }
        end)
        assert(not res.success and res.status == "PostValidationFailed" and res.envelope == nil)
        assert(hasIssueCode(res, "InvalidPostValidatorReport"))
    end

    -- Metatable-bearing report, issues table, and individual issue entry (no __iter/__index invocation)
    local reportIndexCalled = false
    local rMtReport = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), stepReg, 2, 1, function()
        return setmetatable({ isValid = false, issues = {} }, {
            __index = function()
                reportIndexCalled = true
                return nil
            end,
        })
    end)
    assert(not rMtReport.success and rMtReport.status == "PostValidationFailed" and hasIssueCode(rMtReport, "InvalidPostValidatorReport"))
    assert(not reportIndexCalled)

    local issuesIterCalled = false
    local issuesIndexCalled = false
    local rMtIssues = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), stepReg, 2, 1, function()
        return {
            isValid = false,
            issues = setmetatable({}, {
                __iter = function()
                    issuesIterCalled = true
                    return function() return nil end
                end,
                __index = function()
                    issuesIndexCalled = true
                    return sampleIssue
                end,
            }),
        }
    end)
    assert(not rMtIssues.success and rMtIssues.status == "PostValidationFailed" and hasIssueCode(rMtIssues, "InvalidPostValidatorReport"))
    assert(not issuesIterCalled and not issuesIndexCalled)

    local entryIndexCalled = false
    local rMtEntry = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), stepReg, 2, 1, function()
        return {
            isValid = false,
            issues = {
                setmetatable({}, {
                    __index = function()
                        entryIndexCalled = true
                        return "x"
                    end,
                }),
            },
        }
    end)
    assert(not rMtEntry.success and rMtEntry.status == "PostValidationFailed" and hasIssueCode(rMtEntry, "InvalidPostValidatorReport"))
    assert(not entryIndexCalled)
end)

runTest("SMR-24 Wrapper-like Uninitialized record or nil envelope fails closed as CorruptData (never UninitializedSkipped)", function()
    for _, badInput in {
        { recordState = "Uninitialized" },
        {},
    } do
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(badInput)
        assert(not res.success and res.status == "CorruptData")
        assert(res.status ~= "UninitializedSkipped" and res.envelope == nil)
        assert(hasIssueCode(res, "CorruptSchemaVersion"))
    end

    local nilRes = SaveMigrationRunner.MigrateEnvelopeIfNeeded(nil)
    assert(not nilRes.success and nilRes.status == "CorruptData")
    assert(nilRes.status ~= "UninitializedSkipped" and nilRes.envelope == nil)
    assert(hasIssueCode(nilRes, "InvalidType"))
end)

runTest("SMR-25 Migration step throwing hostile __tostring, empty string, or ordinary string returns structured failure", function()
    local throwingObj = setmetatable({}, {
        __tostring = function()
            error("hostile __tostring exploded")
        end,
    })
    local rThrow = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(_e) error(throwingObj) end },
        2,
        1,
        nil
    )
    assert(not rThrow.success and rThrow.status == "MigrationFailed" and rThrow.envelope == nil)
    assert(hasIssueCode(rThrow, "MigrationStepError"))
    assert(typeof(rThrow.errorMessage) == "string" and string.find(rThrow.errorMessage, "table", 1, true) ~= nil)

    local nonStringObj = setmetatable({}, {
        __tostring = function()
            return false
        end,
    })
    local rNonStr = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(_e) error(nonStringObj) end },
        2,
        1,
        nil
    )
    assert(not rNonStr.success and rNonStr.status == "MigrationFailed" and rNonStr.envelope == nil)
    assert(hasIssueCode(rNonStr, "MigrationStepError"))
    assert(typeof(rNonStr.errorMessage) == "string" and string.find(rNonStr.errorMessage, "table", 1, true) ~= nil)

    local rEmpty = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(_e) error("", 0) end },
        2,
        1,
        nil
    )
    assert(not rEmpty.success and rEmpty.status == "MigrationFailed" and rEmpty.envelope == nil)
    assert(hasIssueCode(rEmpty, "MigrationStepError"))
    assert(typeof(rEmpty.errorMessage) == "string" and string.find(rEmpty.errorMessage, "Empty error message", 1, true) ~= nil)

    local rPlain = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        { [1] = function(_e) error("explicit step failure text") end },
        2,
        1,
        nil
    )
    assert(not rPlain.success and rPlain.status == "MigrationFailed" and rPlain.envelope == nil)
    assert(hasIssueCode(rPlain, "MigrationStepError"))
    assert(typeof(rPlain.errorMessage) == "string" and string.find(rPlain.errorMessage, "explicit step failure text", 1, true) ~= nil)
end)

runTest("SMR-26 Post-validator throwing hostile __tostring, empty string, or ordinary string returns structured failure", function()
    local stepReg = { [1] = function(e) e.schemaVersion = 2 return e end }

    local throwingObj = setmetatable({}, {
        __tostring = function()
            error("hostile validator __tostring exploded")
        end,
    })
    local rThrow = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        stepReg,
        2,
        1,
        function(_m) error(throwingObj) end
    )
    assert(not rThrow.success and rThrow.status == "PostValidationFailed" and rThrow.envelope == nil)
    assert(hasIssueCode(rThrow, "PostValidatorError"))
    assert(typeof(rThrow.errorMessage) == "string" and string.find(rThrow.errorMessage, "table", 1, true) ~= nil)

    local nonStringObj = setmetatable({}, {
        __tostring = function()
            return false
        end,
    })
    local rNonStr = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        stepReg,
        2,
        1,
        function(_m) error(nonStringObj) end
    )
    assert(not rNonStr.success and rNonStr.status == "PostValidationFailed" and rNonStr.envelope == nil)
    assert(hasIssueCode(rNonStr, "PostValidatorError"))
    assert(typeof(rNonStr.errorMessage) == "string" and string.find(rNonStr.errorMessage, "table", 1, true) ~= nil)

    local rEmpty = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        stepReg,
        2,
        1,
        function(_m) error("", 0) end
    )
    assert(not rEmpty.success and rEmpty.status == "PostValidationFailed" and rEmpty.envelope == nil)
    assert(hasIssueCode(rEmpty, "PostValidatorError"))
    assert(typeof(rEmpty.errorMessage) == "string" and string.find(rEmpty.errorMessage, "Empty error message", 1, true) ~= nil)

    local rPlain = SaveMigrationRunner.MigrateWithRegistry(
        makeValidV1Envelope(),
        stepReg,
        2,
        1,
        function(_m) error("explicit validator failure text") end
    )
    assert(not rPlain.success and rPlain.status == "PostValidationFailed" and rPlain.envelope == nil)
    assert(hasIssueCode(rPlain, "PostValidatorError"))
    assert(typeof(rPlain.errorMessage) == "string" and string.find(rPlain.errorMessage, "explicit validator failure text", 1, true) ~= nil)
end)

local total = passed + failed
print(string.format("SUMMARY: %d passed, %d failed, %d total", passed, failed, total))
if failed > 0 then
    error("Stage 3B behavioral tests failed: " .. tostring(failed))
end
