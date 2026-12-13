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
