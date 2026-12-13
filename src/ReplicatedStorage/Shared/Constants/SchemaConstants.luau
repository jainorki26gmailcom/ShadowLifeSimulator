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
