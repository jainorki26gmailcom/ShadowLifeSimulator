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
