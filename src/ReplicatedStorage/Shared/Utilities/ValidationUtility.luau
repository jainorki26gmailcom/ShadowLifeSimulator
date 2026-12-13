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
