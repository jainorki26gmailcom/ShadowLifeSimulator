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
