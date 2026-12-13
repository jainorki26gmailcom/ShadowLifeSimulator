--!strict

--[[
    ReplicatedStateTypes
    --------------------
    Explicitly whitelisted, client-safe DTO contracts.
    Every nested structure is isolated from server persistence schemas and
    domain records so future server fields never replicate automatically.
]]

local CommonTypes = require(script.Parent.CommonTypes)
local CharacterTypes = require(script.Parent.CharacterTypes)
local FamilyAndChronicleTypes = require(script.Parent.FamilyAndChronicleTypes)

export type ClientAttributeMap = {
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

export type ClientSkillView = {
    id: CommonTypes.SkillId,
    templateId: string,
    level: CharacterTypes.SkillLevel,
    progressToNextLevel: number,
}

-- Only traits with discoveryState == "Discovered" are ever projected here.
export type ClientTraitView = {
    id: CommonTypes.TraitId,
    templateId: string,
    origin: CharacterTypes.TraitOrigin,
    manifestationState: CharacterTypes.TraitManifestationState,
    acquiredYear: CommonTypes.LifeYear,
}

export type ClientAbilityView = {
    id: CommonTypes.AbilityId,
    templateId: string,
}

export type ClientAspectView = {
    id: CommonTypes.AspectId,
    templateId: string,
}

export type ClientBloodlineView = {
    id: CommonTypes.BloodlineId,
    templateId: string,
}

export type ClientFlawView = {
    id: CommonTypes.FlawId,
    templateId: string,
}

export type ClientSupernaturalView = {
    rank: CharacterTypes.SupernaturalRank,
    coreClass: CharacterTypes.SoulCoreClass?,
    aspect: ClientAspectView?,
    -- Nil when the active character does not know their biological lineage.
    bloodline: ClientBloodlineView?,
    flaw: ClientFlawView?,
    abilities: { [CommonTypes.AbilityId]: ClientAbilityView },
}

export type ClientSocialLinkView = {
    relationshipId: CommonTypes.RelationshipId,
    householdId: CommonTypes.HouseholdId,
    subjectCharacterId: CommonTypes.CharacterId,
    targetCharacterId: CommonTypes.CharacterId,
    relationKind: FamilyAndChronicleTypes.SocialRelationKind,
    isAdoptive: boolean,
    isLegalGuardian: boolean,
    startYear: CommonTypes.LifeYear,
    endYear: CommonTypes.LifeYear?,
}

export type ClientBiologicalParentageView = {
    motherId: CommonTypes.CharacterId?,
    fatherId: CommonTypes.CharacterId?,
    -- False whenever isParentageActuallyUnknown is true OR character lacks knowledge.
    isParentageKnown: boolean,
}

export type ClientAncestorSummary = {
    characterId: CommonTypes.CharacterId,
    fullName: string,
    birthYear: CommonTypes.LifeYear,
    deathYear: CommonTypes.LifeYear,
    legacyId: CommonTypes.LegacyId,
    -- Nil when the current character does not know this ancestor's lineage.
    biologicalLineageId: CommonTypes.BiologicalLineageId?,
    isBiologicalLineageKnown: boolean,
    biologicalParentage: ClientBiologicalParentageView,
    highestRank: CharacterTypes.SupernaturalRank,
    -- Nil when the current character does not know this ancestor's lineage.
    inheritedBloodlineId: CommonTypes.BloodlineId?,
    notableSummary: string?,
}

export type ClientChronicleEntry = {
    id: CommonTypes.ChronicleEntryId,
    year: CommonTypes.LifeYear,
    scope: FamilyAndChronicleTypes.ChronicleScope,
    eventKey: string,
    summary: string,
    actorIds: { CommonTypes.CharacterId },
}

export type ClientPersonalChronicleView = {
    characterId: CommonTypes.CharacterId,
    entries: { ClientChronicleEntry },
}

export type ClientFamilyChronicleView = {
    legacyId: CommonTypes.LegacyId,
    entries: { ClientChronicleEntry },
}

export type ClientCharacterSnapshot = {
    id: CommonTypes.CharacterId,
    fullName: string,
    birthYear: CommonTypes.LifeYear,
    currentAge: CommonTypes.LifeAge,
    effectiveAttributes: ClientAttributeMap,
    skills: { [CommonTypes.SkillId]: ClientSkillView },
    traits: { [CommonTypes.TraitId]: ClientTraitView },
    supernatural: ClientSupernaturalView,
}

export type ClientFamilyView = {
    currentHouseholdId: CommonTypes.HouseholdId,
    currentHouseholdName: string,
    legacyId: CommonTypes.LegacyId,
    biologicalLineageId: CommonTypes.BiologicalLineageId?,
    isBiologicalLineageKnown: boolean,
    biologicalParentage: ClientBiologicalParentageView,
    socialLinks: { ClientSocialLinkView },
    ancestors: { ClientAncestorSummary },
}

export type ClientChronicleView = {
    personalChronicle: ClientPersonalChronicleView,
    familyChronicle: ClientFamilyChronicleView,
}

export type ClientSimulationSnapshot = {
    schemaVersion: CommonTypes.SchemaVersion,
    currentYear: CommonTypes.LifeYear,
    character: ClientCharacterSnapshot,
    family: ClientFamilyView,
    chronicle: ClientChronicleView,
}

return table.freeze({})
