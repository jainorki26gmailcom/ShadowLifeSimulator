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
