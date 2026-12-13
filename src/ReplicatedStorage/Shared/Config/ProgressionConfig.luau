--!strict

--[[
    ProgressionConfig
    -----------------
    Deep-frozen static lookup tables for ordinary skill tiers (0-7),
    supernatural ranks (Dormant-Divine), and Soul Core classes (Beast-Titan).
    Contains metadata only; progression formulas and mechanics are excluded.
]]

local Shared = script.Parent.Parent
local CharacterConstants = require(Shared.Constants.CharacterConstants)
local SupernaturalConstants = require(Shared.Constants.SupernaturalConstants)
local CharacterTypes = require(Shared.Types.CharacterTypes)
local DeepCopyUtility = require(Shared.Utilities.DeepCopyUtility)

export type SkillTierDefinition = {
    level: CharacterTypes.SkillLevel,
    name: string,
    isTerminal: boolean,
}

export type SupernaturalRankDefinition = {
    rank: CharacterTypes.SupernaturalRank,
    order: number,
    displayName: string,
}

export type SoulCoreClassDefinition = {
    coreClass: CharacterTypes.SoulCoreClass,
    order: number,
    displayName: string,
}

local ProgressionConfig = {}

local SKILL_TIERS_BY_LEVEL: { [CharacterTypes.SkillLevel]: SkillTierDefinition } = {}
for _, tier in CharacterConstants.SKILL_TIERS do
    local level: CharacterTypes.SkillLevel = tier.level
    local definition: SkillTierDefinition = {
        level = level,
        name = tier.name,
        isTerminal = level == CharacterConstants.MAX_SKILL_LEVEL,
    }
    SKILL_TIERS_BY_LEVEL[level] = definition
end

local function createRankDefinition(
    rank: CharacterTypes.SupernaturalRank,
    order: number,
    displayName: string
): SupernaturalRankDefinition
    return {
        rank = rank,
        order = order,
        displayName = displayName,
    }
end

local function createCoreClassDefinition(
    coreClass: CharacterTypes.SoulCoreClass,
    order: number,
    displayName: string
): SoulCoreClassDefinition
    return {
        coreClass = coreClass,
        order = order,
        displayName = displayName,
    }
end

local RANKS_BY_ID: { [CharacterTypes.SupernaturalRank]: SupernaturalRankDefinition } = {}
for order = 1, #SupernaturalConstants.RANKS do
    local rank: CharacterTypes.SupernaturalRank = SupernaturalConstants.RANKS[order]
    RANKS_BY_ID[rank] = createRankDefinition(rank, order, rank)
end

local CORE_CLASSES_BY_ID: { [CharacterTypes.SoulCoreClass]: SoulCoreClassDefinition } = {}
for order = 1, #SupernaturalConstants.SOUL_CORE_CLASSES do
    local coreClass: CharacterTypes.SoulCoreClass = SupernaturalConstants.SOUL_CORE_CLASSES[order]
    CORE_CLASSES_BY_ID[coreClass] = createCoreClassDefinition(coreClass, order, coreClass)
end

local FROZEN_SKILL_TIERS = DeepCopyUtility.DeepFreeze(SKILL_TIERS_BY_LEVEL)
local FROZEN_RANKS = DeepCopyUtility.DeepFreeze(RANKS_BY_ID)
local FROZEN_CORE_CLASSES = DeepCopyUtility.DeepFreeze(CORE_CLASSES_BY_ID)

--- Returns frozen metadata for skill level 0-7.
function ProgressionConfig.GetSkillTierInfo(level: CharacterTypes.SkillLevel): SkillTierDefinition
    local info = FROZEN_SKILL_TIERS[level]
    assert(info ~= nil, "Unknown SkillLevel: " .. tostring(level))
    return info
end

--- Returns the display label for skill level 0-7.
function ProgressionConfig.GetSkillTierLabel(level: CharacterTypes.SkillLevel): string
    return ProgressionConfig.GetSkillTierInfo(level).name
end

--- Returns the 1-based rank order for a SupernaturalRank.
function ProgressionConfig.GetRankOrder(rank: CharacterTypes.SupernaturalRank): number
    local def = FROZEN_RANKS[rank]
    assert(def ~= nil, "Unknown SupernaturalRank: " .. tostring(rank))
    return def.order
end

--- Returns frozen metadata for a SupernaturalRank.
function ProgressionConfig.GetRankDefinition(
    rank: CharacterTypes.SupernaturalRank
): SupernaturalRankDefinition
    local def = FROZEN_RANKS[rank]
    assert(def ~= nil, "Unknown SupernaturalRank: " .. tostring(rank))
    return def
end

--- Returns the 1-based class order for a SoulCoreClass.
function ProgressionConfig.GetCoreClassOrder(coreClass: CharacterTypes.SoulCoreClass): number
    local def = FROZEN_CORE_CLASSES[coreClass]
    assert(def ~= nil, "Unknown SoulCoreClass: " .. tostring(coreClass))
    return def.order
end

--- Returns frozen metadata for a SoulCoreClass.
function ProgressionConfig.GetCoreClassDefinition(
    coreClass: CharacterTypes.SoulCoreClass
): SoulCoreClassDefinition
    local def = FROZEN_CORE_CLASSES[coreClass]
    assert(def ~= nil, "Unknown SoulCoreClass: " .. tostring(coreClass))
    return def
end

return table.freeze(ProgressionConfig)
