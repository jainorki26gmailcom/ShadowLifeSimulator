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
