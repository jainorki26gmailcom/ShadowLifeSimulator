--!strict

--[[
    AttributeConfig
    ---------------
    Deep-frozen static metadata for the 11 canonical character attributes.
    Pure lookup configuration; contains no training or modifier formulas.
]]

local Shared = script.Parent.Parent
local CharacterConstants = require(Shared.Constants.CharacterConstants)
local CharacterTypes = require(Shared.Types.CharacterTypes)
local DeepCopyUtility = require(Shared.Utilities.DeepCopyUtility)

export type AttributeDefinition = {
    id: CharacterTypes.AttributeId,
    displayName: string,
    category: CharacterTypes.AttributeCategory,
    description: string,
    baseMin: number,
    baseMax: number,
    isDirectlyTrainable: boolean,
    canEffectiveExceedBaseMax: boolean,
    canEffectiveFallBelowBaseMin: boolean,
}

local AttributeConfig = {}

local BASE_MIN = CharacterConstants.ORDINARY_ATTRIBUTE_MIN
local BASE_MAX = CharacterConstants.ORDINARY_ATTRIBUTE_MAX

local RAW_DEFINITIONS: { [CharacterTypes.AttributeId]: AttributeDefinition } = {}

local function registerDefinition(definition: AttributeDefinition)
    RAW_DEFINITIONS[definition.id] = definition
end

registerDefinition({
    id = "Strength",
    displayName = "Strength",
    category = "Physical",
    description = "Raw muscular power, leverage, and physical force output.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Endurance",
    displayName = "Endurance",
    category = "Physical",
    description = "Stamina capacity and resistance to sustained exertion.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Agility",
    displayName = "Agility",
    category = "Physical",
    description = "Movement speed, coordination, balance, and physical reflexes.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Vitality",
    displayName = "Vitality",
    category = "Physical",
    description = "Bodily resilience, recovery capacity, and physiological robustness.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Intelligence",
    displayName = "Intelligence",
    category = "Mental",
    description = "Analytical reasoning, problem-solving, and conceptual grasp.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Perception",
    displayName = "Perception",
    category = "Mental",
    description = "Sensory acuity, situational awareness, and observation.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Willpower",
    displayName = "Willpower",
    category = "Mental",
    description = "Mental fortitude, composure under pressure, and resolve.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Memory",
    displayName = "Memory",
    category = "Mental",
    description = "Recall fidelity, retention of knowledge, and lived detail.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Charisma",
    displayName = "Charisma",
    category = "Social",
    description = "Personal magnetism, presence, and natural rapport.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Persuasion",
    displayName = "Persuasion",
    category = "Social",
    description = "Rhetorical skill, negotiation, and deliberate social influence.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = true,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

registerDefinition({
    id = "Reputation",
    displayName = "Reputation",
    category = "Social",
    description = "Public standing earned through deeds; never directly trained.",
    baseMin = BASE_MIN,
    baseMax = BASE_MAX,
    isDirectlyTrainable = false,
    canEffectiveExceedBaseMax = true,
    canEffectiveFallBelowBaseMin = true,
})

local ORDERED_LIST: { AttributeDefinition } = {}
for index = 1, #CharacterConstants.ATTRIBUTE_IDS do
    local attrId: CharacterTypes.AttributeId = CharacterConstants.ATTRIBUTE_IDS[index]
    local def = RAW_DEFINITIONS[attrId]
    assert(def ~= nil, "Missing AttributeDefinition for " .. attrId)
    table.insert(ORDERED_LIST, def)
end

local FROZEN_BY_ID = DeepCopyUtility.DeepFreeze(RAW_DEFINITIONS)
local FROZEN_LIST = DeepCopyUtility.DeepFreeze(ORDERED_LIST)

--- Returns the frozen static definition for a canonical attribute ID.
function AttributeConfig.GetDefinition(attributeId: CharacterTypes.AttributeId): AttributeDefinition
    local def = FROZEN_BY_ID[attributeId]
    assert(def ~= nil, "Unknown AttributeId: " .. tostring(attributeId))
    return def
end

--- Returns all 11 frozen AttributeDefinitions in canonical order.
function AttributeConfig.GetAllDefinitions(): { AttributeDefinition }
    return FROZEN_LIST
end

--- Returns an ordered list of AttributeIds belonging to `category`.
function AttributeConfig.GetAttributesByCategory(
    category: CharacterTypes.AttributeCategory
): { CharacterTypes.AttributeId }
    local matched: { CharacterTypes.AttributeId } = {}
    for _, def in FROZEN_LIST do
        if def.category == category then
            table.insert(matched, def.id)
        end
    end
    return matched
end

return table.freeze(AttributeConfig)
