--!strict

--[[
    ServerSaveValidator
    -------------------
    SERVER-ONLY pure structural, schema-version, header, integrity-counter, and
    cross-record invariant validator for StoredPlayerRecord and ServerSaveEnvelope.
    Reuses SaveSerializer.CheckDataStoreSafe before full validation. Never mutates
    records, never repairs corruption, and never deletes historical entries.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = Shared:WaitForChild("Constants")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local CharacterConstants = require(Constants:WaitForChild("CharacterConstants"))
local SchemaConstants = require(Constants:WaitForChild("SchemaConstants"))
local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local IdUtility = require(Utilities:WaitForChild("IdUtility"))
local ValidationUtility = require(Utilities:WaitForChild("ValidationUtility"))

local Database = script.Parent
local ServerScriptService = Database.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")

local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local StorageKeyUtility = require(Database:WaitForChild("StorageKeyUtility"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

-- Provisional limits aligned with ValidationUtility and SaveSerializer.
local MIN_LIFE_YEAR = -1000000
local MAX_LIFE_YEAR = 1000000
local MAX_ARRAY_LENGTH = 10000000

export type SchemaVersionStatus =
    | "SupportedCurrent"
    | "NeedsMigration"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"
    | "CorruptSchemaVersion"

export type SchemaVersionClassification = {
    status: SchemaVersionStatus,
    schemaVersion: number?,
    issue: CommonTypes.ValidationIssue?,
}

export type RecordHeaderReport = {
    isValid: boolean,
    recordState: PersistenceTypes.RecordState?,
    ownerUserId: number?,
    saveRevision: number?,
    lastWriteOpId: string?,
    hasSessionLock: boolean,
    schemaClassification: SchemaVersionClassification?,
    issues: { CommonTypes.ValidationIssue },
}

local STORED_RECORD_KEYS: { [string]: boolean } = table.freeze({
    recordState = true,
    meta = true,
    sessionLock = true,
    integrityCounters = true,
    envelope = true,
})
local STORED_RECORD_KEY_COUNT = 5

local META_KEYS: { [string]: boolean } = table.freeze({
    ownerUserId = true,
    createdAtUnix = true,
    updatedAtUnix = true,
    saveRevision = true,
    lastWriteOpId = true,
    lastSavedPlaceVersion = true,
})
local META_KEY_COUNT = 6

local LOCK_KEYS: { [string]: boolean } = table.freeze({
    sessionId = true,
    serverJobId = true,
    acquiredAtUnix = true,
    heartbeatAtUnix = true,
    expiresAtUnix = true,
})
local LOCK_KEY_COUNT = 5

local COUNTER_KEYS: { [string]: boolean } = table.freeze({
    activeCharacterCount = true,
    householdCount = true,
    legacyCount = true,
    archivedAncestorCount = true,
})
local COUNTER_KEY_COUNT = 4

local ENVELOPE_KEYS: { [string]: boolean } = table.freeze({
    schemaVersion = true,
    currentYear = true,
    activeCharacterId = true,
    characters = true,
    households = true,
    legacies = true,
})

local CHARACTER_KEYS: { [string]: boolean } = table.freeze({
    id = true,
    fullName = true,
    birthYear = true,
    biologicalLineageId = true,
    householdId = true,
    legacyId = true,
    baseAttributes = true,
    skills = true,
    traits = true,
    supernatural = true,
    biologicalParentage = true,
    personalChronicle = true,
    knowledge = true,
    hiddenPotential = true,
})

local HOUSEHOLD_KEYS: { [string]: boolean } = table.freeze({
    householdId = true,
    name = true,
    memberIds = true,
    socialLinks = true,
})

local LEGACY_KEYS: { [string]: boolean } = table.freeze({
    legacyId = true,
    lineageName = true,
    familyChronicle = true,
    ancestorArchive = true,
    archivedCharacterSelfKnowledge = true,
})

local KNOWLEDGE_KEYS: { [string]: boolean } = table.freeze({
    selfKnowledge = true,
    knownAncestors = true,
})

local HIDDEN_POTENTIAL_KEYS: { [string]: boolean } = table.freeze({
    potential = true,
    affinity = true,
    adaptability = true,
    resonance = true,
    latentTraitSeeds = true,
})

local LATENT_SEED_KEYS: { [string]: boolean } = table.freeze({
    seedId = true,
    traitTemplateId = true,
    origin = true,
    inheritedFromCharacterId = true,
})

local TRAIT_ORIGIN_SET: { [string]: boolean } = {}
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Inborn] = true
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Inherited] = true
TRAIT_ORIGIN_SET[CharacterConstants.TRAIT_ORIGINS.Acquired] = true
table.freeze(TRAIT_ORIGIN_SET)

local ServerSaveValidator = {}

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

local function appendPrefixedIssues(
    target: { CommonTypes.ValidationIssue },
    prefix: string,
    source: { CommonTypes.ValidationIssue }
)
    for _, issue in source do
        addIssue(target, prefix .. "." .. issue.path, issue.code, issue.message)
    end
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

local function isNonNegativeFinite(value: unknown): boolean
    return ValidationUtility.IsFiniteNumber(value) and (value :: number) >= 0
end

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function checkAllowedKeys(
    tbl: { [unknown]: unknown },
    allowedKeys: { [string]: boolean },
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if hasMetatable(tbl) then
        addIssue(issues, basePath, "HasMetatable", basePath .. " cannot have a metatable.")
        return
    end

    for key, _ in tbl do
        if typeof(key) ~= "string" or not allowedKeys[key :: string] then
            addIssue(
                issues,
                basePath .. "." .. tostring(key),
                "UnexpectedKey",
                "Unexpected field in " .. basePath .. ": " .. tostring(key)
            )
        end
    end
end

local function checkAllowedKeysBounded(
    tbl: { [unknown]: unknown },
    allowedKeys: { [string]: boolean },
    allowedKeyCount: number,
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if hasMetatable(tbl) then
        addIssue(issues, basePath, "HasMetatable", basePath .. " cannot have a metatable.")
        return
    end

    local examined = 0
    local emittedUnexpected = false
    for key, _ in tbl do
        examined += 1
        if typeof(key) ~= "string" or not allowedKeys[key :: string] then
            emittedUnexpected = true
            addIssue(
                issues,
                basePath .. "." .. tostring(key),
                "UnexpectedKey",
                "Unexpected field in " .. basePath .. ": " .. tostring(key)
            )
        end
        if examined > allowedKeyCount then
            if not emittedUnexpected then
                addIssue(
                    issues,
                    basePath,
                    "UnexpectedKey",
                    basePath .. " contains more keys than allowed."
                )
            end
            return
        end
    end
end

local function validateDenseArray(
    value: unknown,
    path: string,
    issues: { CommonTypes.ValidationIssue }
): (boolean, number)
    if typeof(value) ~= "table" then
        addIssue(issues, path, "InvalidType", path .. " must be an array.")
        return false, 0
    end

    local tbl = value :: { [unknown]: unknown }
    local count = 0
    local maxIndex = 0
    for key, _ in tbl do
        if not ValidationUtility.IsIntegerInRange(key, 1, MAX_ARRAY_LENGTH) then
            addIssue(issues, path, "InvalidArrayKey", path .. " must use positive integer keys.")
            return false, 0
        end
        local idx = key :: number
        count += 1
        if idx > maxIndex then
            maxIndex = idx
        end
    end

    if count ~= maxIndex then
        addIssue(issues, path, "SparseArray", path .. " cannot contain sparse holes.")
        return false, 0
    end

    return true, maxIndex
end

local function countMapEntries(tbl: { [unknown]: unknown }): number
    local count = 0
    for _, _ in tbl do
        count += 1
    end
    return count
end

local function validateParentageReferences(
    parentage: unknown,
    selfCharacterId: string,
    validCharacterIdSet: { [string]: boolean },
    basePath: string,
    issues: { CommonTypes.ValidationIssue }
)
    if typeof(parentage) ~= "table" then
        return
    end
    local rec = parentage :: { [unknown]: unknown }
    if rec.isParentageActuallyUnknown == true then
        return
    end

    if rec.motherId ~= nil and IdUtility.IsValidId(rec.motherId, "char") then
        local motherId = rec.motherId :: string
        if motherId == selfCharacterId then
            addIssue(
                issues,
                basePath .. ".motherId",
                "SelfParentReference",
                "Character cannot be its own biological mother."
            )
        elseif not validCharacterIdSet[motherId] then
            addIssue(
                issues,
                basePath .. ".motherId",
                "UnresolvedParentReference",
                "motherId must resolve to an active character or archived ancestor."
            )
        end
    end

    if rec.fatherId ~= nil and IdUtility.IsValidId(rec.fatherId, "char") then
        local fatherId = rec.fatherId :: string
        if fatherId == selfCharacterId then
            addIssue(
                issues,
                basePath .. ".fatherId",
                "SelfParentReference",
                "Character cannot be its own biological father."
            )
        elseif not validCharacterIdSet[fatherId] then
            addIssue(
                issues,
                basePath .. ".fatherId",
                "UnresolvedParentReference",
                "fatherId must resolve to an active character or archived ancestor."
            )
        end
    end
end

local function validateIntegrityCountersTable(
    rawCounters: unknown,
    issues: { CommonTypes.ValidationIssue }
): boolean
    if typeof(rawCounters) ~= "table" then
        addIssue(
            issues,
            "integrityCounters",
            "InvalidType",
            "integrityCounters must be a table for Active records."
        )
        return false
    end
    if hasMetatable(rawCounters) then
        addIssue(
            issues,
            "integrityCounters",
            "HasMetatable",
            "integrityCounters cannot have a metatable."
        )
        return false
    end

    local counters = rawCounters :: { [unknown]: unknown }
    checkAllowedKeysBounded(counters, COUNTER_KEYS, COUNTER_KEY_COUNT, "integrityCounters", issues)

    local allValid = true
    local fields = {
        "activeCharacterCount",
        "householdCount",
        "legacyCount",
        "archivedAncestorCount",
    }
    for _, fieldName in fields do
        if
            not ValidationUtility.IsIntegerInRange(
                counters[fieldName],
                0,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            allValid = false
            addIssue(
                issues,
                "integrityCounters." .. fieldName,
                "InvalidCounter",
                fieldName .. " must be a finite non-negative safe integer."
            )
        end
    end
    return allValid
end

--- Classifies an envelope's schemaVersion cleanly into current, migratable,
--- unsupported (< minSupported), future (> current), or corrupt.
function ServerSaveValidator.ClassifyEnvelopeSchemaVersion(
    envelope: unknown,
    currentVersionOverride: number?,
    minSupportedOverride: number?
): SchemaVersionClassification
    local currentVersion = if currentVersionOverride ~= nil
        then currentVersionOverride
        else SchemaConstants.CURRENT_SCHEMA_VERSION
    local minSupported = if minSupportedOverride ~= nil
        then minSupportedOverride
        else SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION

    assert(
        ValidationUtility.IsIntegerInRange(minSupported, 1, StorageKeyUtility.MAX_SAFE_INTEGER),
        "minSupported must be a positive safe integer."
    )
    assert(
        ValidationUtility.IsIntegerInRange(
            currentVersion,
            minSupported,
            StorageKeyUtility.MAX_SAFE_INTEGER
        ),
        "currentVersion must be an integer >= minSupported."
    )

    if typeof(envelope) ~= "table" then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope",
                code = "InvalidType",
                message = "envelope must be a table.",
            },
        }
    end
    if hasMetatable(envelope) then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope",
                code = "HasMetatable",
                message = "envelope cannot have a metatable.",
            },
        }
    end

    local rawVersion = (envelope :: { [unknown]: unknown }).schemaVersion
    if
        not ValidationUtility.IsFiniteNumber(rawVersion)
        or math.floor(rawVersion :: number) ~= (rawVersion :: number)
    then
        return {
            status = "CorruptSchemaVersion",
            schemaVersion = nil,
            issue = {
                path = "envelope.schemaVersion",
                code = "CorruptSchemaVersion",
                message = "schemaVersion must be a finite integer.",
            },
        }
    end

    local version = rawVersion :: number
    if version < minSupported then
        return {
            status = "UnsupportedSchemaVersion",
            schemaVersion = version,
            issue = {
                path = "envelope.schemaVersion",
                code = "UnsupportedSchemaVersion",
                message = string.format(
                    "schemaVersion %d is below minimum supported version %d.",
                    version,
                    minSupported
                ),
            },
        }
    end

    if version > currentVersion then
        return {
            status = "FutureSchemaVersion",
            schemaVersion = version,
            issue = {
                path = "envelope.schemaVersion",
                code = "FutureSchemaVersion",
                message = string.format(
                    "schemaVersion %d exceeds current version %d.",
                    version,
                    currentVersion
                ),
            },
        }
    end

    if version < currentVersion then
        return {
            status = "NeedsMigration",
            schemaVersion = version,
            issue = nil,
        }
    end

    return {
        status = "SupportedCurrent",
        schemaVersion = version,
        issue = nil,
    }
end

--- Fast, bounded header validator for StoredPlayerRecord wrappers. Does not
--- traverse character graphs or chronicles. Distinguishes schema status cleanly
--- in `schemaClassification` when `recordState == "Active"`.
function ServerSaveValidator.ValidateRecordHeader(
    rawRecord: unknown,
    expectedOwnerUserId: number?
): RecordHeaderReport
    local issues: { CommonTypes.ValidationIssue } = {}
    local report: RecordHeaderReport = {
        isValid = false,
        recordState = nil,
        ownerUserId = nil,
        saveRevision = nil,
        lastWriteOpId = nil,
        hasSessionLock = false,
        schemaClassification = nil,
        issues = issues,
    }

    if typeof(rawRecord) ~= "table" then
        addIssue(issues, "record", "InvalidType", "StoredPlayerRecord must be a table.")
        return report
    end

    if hasMetatable(rawRecord) then
        addIssue(issues, "record", "HasMetatable", "StoredPlayerRecord cannot have a metatable.")
        return report
    end

    local rec = rawRecord :: { [unknown]: unknown }
    checkAllowedKeysBounded(rec, STORED_RECORD_KEYS, STORED_RECORD_KEY_COUNT, "record", issues)

    local recordState = rec.recordState
    if recordState == "Uninitialized" or recordState == "Active" then
        report.recordState = recordState :: PersistenceTypes.RecordState
    else
        addIssue(
            issues,
            "record.recordState",
            "InvalidRecordState",
            "recordState must be 'Uninitialized' or 'Active'."
        )
    end

    if typeof(rec.meta) ~= "table" then
        addIssue(issues, "record.meta", "InvalidType", "meta must be a table.")
    elseif hasMetatable(rec.meta) then
        addIssue(issues, "record.meta", "HasMetatable", "meta cannot have a metatable.")
    else
        local meta = rec.meta :: { [unknown]: unknown }
        checkAllowedKeysBounded(meta, META_KEYS, META_KEY_COUNT, "record.meta", issues)

        local isOwnerValid, ownerErr = StorageKeyUtility.ValidateUserId(meta.ownerUserId)
        if not isOwnerValid then
            addIssue(
                issues,
                "record.meta.ownerUserId",
                "InvalidOwnerUserId",
                ownerErr or "ownerUserId is invalid."
            )
        else
            local ownerId = meta.ownerUserId :: number
            report.ownerUserId = ownerId
            if expectedOwnerUserId ~= nil and ownerId ~= expectedOwnerUserId then
                addIssue(
                    issues,
                    "record.meta.ownerUserId",
                    "OwnerMismatch",
                    "meta.ownerUserId does not match expected player UserId."
                )
            end
        end

        local createdOk = isNonNegativeFinite(meta.createdAtUnix)
        if not createdOk then
            addIssue(
                issues,
                "record.meta.createdAtUnix",
                "InvalidTimestamp",
                "createdAtUnix must be a finite non-negative number."
            )
        end
        local updatedOk = isNonNegativeFinite(meta.updatedAtUnix)
        if not updatedOk then
            addIssue(
                issues,
                "record.meta.updatedAtUnix",
                "InvalidTimestamp",
                "updatedAtUnix must be a finite non-negative number."
            )
        elseif createdOk and (meta.updatedAtUnix :: number) < (meta.createdAtUnix :: number) then
            addIssue(
                issues,
                "record.meta.updatedAtUnix",
                "TimestampOrder",
                "updatedAtUnix must be >= createdAtUnix."
            )
        end

        if
            not ValidationUtility.IsIntegerInRange(
                meta.saveRevision,
                1,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            addIssue(
                issues,
                "record.meta.saveRevision",
                "InvalidSaveRevision",
                "saveRevision must be a positive safe integer."
            )
        else
            report.saveRevision = meta.saveRevision :: number
        end

        if not isNonEmptyString(meta.lastWriteOpId) then
            addIssue(
                issues,
                "record.meta.lastWriteOpId",
                "InvalidOperationId",
                "lastWriteOpId must be a non-empty string."
            )
        else
            report.lastWriteOpId = meta.lastWriteOpId :: string
        end

        if
            not ValidationUtility.IsIntegerInRange(
                meta.lastSavedPlaceVersion,
                0,
                StorageKeyUtility.MAX_SAFE_INTEGER
            )
        then
            addIssue(
                issues,
                "record.meta.lastSavedPlaceVersion",
                "InvalidPlaceVersion",
                "lastSavedPlaceVersion must be a finite non-negative safe integer."
            )
        end
    end

    if rec.sessionLock ~= nil then
        report.hasSessionLock = true
        if typeof(rec.sessionLock) ~= "table" then
            addIssue(issues, "record.sessionLock", "InvalidType", "sessionLock must be a table.")
        elseif hasMetatable(rec.sessionLock) then
            addIssue(
                issues,
                "record.sessionLock",
                "HasMetatable",
                "sessionLock cannot have a metatable."
            )
        else
            local lock = rec.sessionLock :: { [unknown]: unknown }
            checkAllowedKeysBounded(lock, LOCK_KEYS, LOCK_KEY_COUNT, "record.sessionLock", issues)

            if not isNonEmptyString(lock.sessionId) then
                addIssue(
                    issues,
                    "record.sessionLock.sessionId",
                    "InvalidSessionId",
                    "sessionId must be a non-empty string."
                )
            end
            if not isNonEmptyString(lock.serverJobId) then
                addIssue(
                    issues,
                    "record.sessionLock.serverJobId",
                    "InvalidServerJobId",
                    "serverJobId must be a non-empty string."
                )
            end

            local acquiredOk = isNonNegativeFinite(lock.acquiredAtUnix)
            if not acquiredOk then
                addIssue(
                    issues,
                    "record.sessionLock.acquiredAtUnix",
                    "InvalidTimestamp",
                    "acquiredAtUnix must be a finite non-negative number."
                )
            end
            local heartbeatOk = isNonNegativeFinite(lock.heartbeatAtUnix)
            if not heartbeatOk then
                addIssue(
                    issues,
                    "record.sessionLock.heartbeatAtUnix",
                    "InvalidTimestamp",
                    "heartbeatAtUnix must be a finite non-negative number."
                )
            elseif
                acquiredOk
                and (lock.heartbeatAtUnix :: number) < (lock.acquiredAtUnix :: number)
            then
                addIssue(
                    issues,
                    "record.sessionLock.heartbeatAtUnix",
                    "TimestampOrder",
                    "heartbeatAtUnix must be >= acquiredAtUnix."
                )
            end
            local expiresOk = isNonNegativeFinite(lock.expiresAtUnix)
            if not expiresOk then
                addIssue(
                    issues,
                    "record.sessionLock.expiresAtUnix",
                    "InvalidTimestamp",
                    "expiresAtUnix must be a finite non-negative number."
                )
            elseif
                heartbeatOk
                and (lock.expiresAtUnix :: number) < (lock.heartbeatAtUnix :: number)
            then
                addIssue(
                    issues,
                    "record.sessionLock.expiresAtUnix",
                    "TimestampOrder",
                    "expiresAtUnix must be >= heartbeatAtUnix."
                )
            end
        end
    end

    if report.recordState == "Uninitialized" then
        if rec.envelope ~= nil then
            addIssue(
                issues,
                "record.envelope",
                "UninitializedHasEnvelope",
                "Uninitialized records must have envelope == nil."
            )
        end
        if rec.integrityCounters ~= nil then
            addIssue(
                issues,
                "record.integrityCounters",
                "UninitializedHasCounters",
                "Uninitialized records must have integrityCounters == nil."
            )
        end
    elseif report.recordState == "Active" then
        validateIntegrityCountersTable(rec.integrityCounters, issues)
        if typeof(rec.envelope) ~= "table" then
            addIssue(
                issues,
                "record.envelope",
                "MissingEnvelope",
                "Active records must contain an envelope table."
            )
        elseif hasMetatable(rec.envelope) then
            addIssue(issues, "record.envelope", "HasMetatable", "envelope cannot have a metatable.")
            report.schemaClassification = {
                status = "CorruptSchemaVersion",
                schemaVersion = nil,
                issue = {
                    path = "record.envelope",
                    code = "HasMetatable",
                    message = "envelope cannot have a metatable.",
                },
            }
        else
            report.schemaClassification =
                ServerSaveValidator.ClassifyEnvelopeSchemaVersion(rec.envelope)
        end
    end

    report.isValid = #issues == 0
    return report
end

--- Computes exact IntegrityCounters for a ServerSaveEnvelope.
function ServerSaveValidator.ComputeIntegrityCounters(
    envelope: ServerCharacterTypes.ServerSaveEnvelope
): PersistenceTypes.IntegrityCounters
    local archivedCount = 0
    for _, legacy in envelope.legacies do
        if typeof(legacy) == "table" and typeof(legacy.ancestorArchive) == "table" then
            for _, _ in legacy.ancestorArchive do
                archivedCount += 1
            end
        end
    end

    return {
        activeCharacterCount = countMapEntries(envelope.characters :: { [unknown]: unknown }),
        householdCount = countMapEntries(envelope.households :: { [unknown]: unknown }),
        legacyCount = countMapEntries(envelope.legacies :: { [unknown]: unknown }),
        archivedAncestorCount = archivedCount,
    }
end

local function validateCharacterRecord(
    charKey: string,
    rawChar: unknown,
    currentYear: number,
    hasValidCurrentYear: boolean,
    householdIds: { [string]: boolean },
    legacyIds: { [string]: boolean },
    validCharacterIdSet: { [string]: boolean },
    issues: { CommonTypes.ValidationIssue }
)
    local path = "envelope.characters[" .. charKey .. "]"
    if typeof(rawChar) ~= "table" then
        addIssue(issues, path, "InvalidType", "Character record must be a table.")
        return
    end

    local charRec = rawChar :: { [unknown]: unknown }
    checkAllowedKeys(charRec, CHARACTER_KEYS, path, issues)

    if not IdUtility.IsValidId(charRec.id, "char") then
        addIssue(issues, path .. ".id", "InvalidId", "Character id must be a valid char_* id.")
    elseif charRec.id ~= charKey then
        addIssue(issues, path .. ".id", "KeyMismatch", "Character id must match its map key.")
    end

    if not isNonEmptyString(charRec.fullName) then
        addIssue(issues, path .. ".fullName", "InvalidName", "fullName is required.")
    end

    if not ValidationUtility.IsIntegerInRange(charRec.birthYear, MIN_LIFE_YEAR, MAX_LIFE_YEAR) then
        addIssue(issues, path .. ".birthYear", "InvalidYear", "Invalid birthYear.")
    elseif hasValidCurrentYear and (charRec.birthYear :: number) > currentYear then
        addIssue(issues, path .. ".birthYear", "FutureYear", "birthYear exceeds currentYear.")
    end

    if not IdUtility.IsValidId(charRec.biologicalLineageId, "blin") then
        addIssue(
            issues,
            path .. ".biologicalLineageId",
            "InvalidId",
            "biologicalLineageId must be a valid blin_* id."
        )
    end

    if not IdUtility.IsValidId(charRec.householdId, "hhld") then
        addIssue(
            issues,
            path .. ".householdId",
            "InvalidId",
            "householdId must be a valid hhld_* id."
        )
    elseif not householdIds[charRec.householdId :: string] then
        addIssue(
            issues,
            path .. ".householdId",
            "UnresolvedHouseholdReference",
            "Character householdId must resolve to an existing household."
        )
    end

    if not IdUtility.IsValidId(charRec.legacyId, "leg") then
        addIssue(issues, path .. ".legacyId", "InvalidId", "legacyId must be a valid leg_* id.")
    elseif not legacyIds[charRec.legacyId :: string] then
        addIssue(
            issues,
            path .. ".legacyId",
            "UnresolvedLegacyReference",
            "Character legacyId must resolve to an existing legacy."
        )
    end

    local attrReport = ValidationUtility.ValidateBaseAttributeMap(charRec.baseAttributes)
    appendPrefixedIssues(issues, path .. ".baseAttributes", attrReport.issues)

    if typeof(charRec.skills) ~= "table" then
        addIssue(issues, path .. ".skills", "InvalidType", "skills must be a table.")
    else
        for skillKey, skillVal in charRec.skills :: { [unknown]: unknown } do
            local skillPath = path .. ".skills[" .. tostring(skillKey) .. "]"
            if not IdUtility.IsValidId(skillKey, "skl") then
                addIssue(issues, skillPath, "InvalidId", "Skill key must be a valid skl_* id.")
            end
            local skillReport = ValidationUtility.ValidateSkillRecord(skillVal)
            appendPrefixedIssues(issues, skillPath, skillReport.issues)
            if typeof(skillVal) == "table" then
                local skillRec = skillVal :: { [unknown]: unknown }
                if skillRec.id ~= skillKey then
                    addIssue(
                        issues,
                        skillPath .. ".id",
                        "KeyMismatch",
                        "Skill record id must match its map key."
                    )
                end
            end
        end
    end

    if typeof(charRec.traits) ~= "table" then
        addIssue(issues, path .. ".traits", "InvalidType", "traits must be a table.")
    else
        for traitKey, traitVal in charRec.traits :: { [unknown]: unknown } do
            local traitPath = path .. ".traits[" .. tostring(traitKey) .. "]"
            if not IdUtility.IsValidId(traitKey, "trt") then
                addIssue(issues, traitPath, "InvalidId", "Trait key must be a valid trt_* id.")
            end
            local traitReport = ValidationUtility.ValidateTraitRecord(traitVal)
            appendPrefixedIssues(issues, traitPath, traitReport.issues)
            if typeof(traitVal) == "table" then
                local traitRec = traitVal :: { [unknown]: unknown }
                if traitRec.id ~= traitKey then
                    addIssue(
                        issues,
                        traitPath .. ".id",
                        "KeyMismatch",
                        "Trait record id must match its map key."
                    )
                end
                if
                    hasValidCurrentYear
                    and ValidationUtility.IsIntegerInRange(
                        traitRec.acquiredYear,
                        MIN_LIFE_YEAR,
                        MAX_LIFE_YEAR
                    )
                    and (traitRec.acquiredYear :: number) > currentYear
                then
                    addIssue(
                        issues,
                        traitPath .. ".acquiredYear",
                        "FutureYear",
                        "trait.acquiredYear exceeds currentYear."
                    )
                end
            end
        end
    end

    local supernaturalReport =
        ValidationUtility.ValidateSupernaturalProgression(charRec.supernatural)
    appendPrefixedIssues(issues, path .. ".supernatural", supernaturalReport.issues)

    local parentageReport =
        ValidationUtility.ValidateBiologicalParentage(charRec.biologicalParentage)
    appendPrefixedIssues(issues, path .. ".biologicalParentage", parentageReport.issues)
    validateParentageReferences(
        charRec.biologicalParentage,
        charKey,
        validCharacterIdSet,
        path .. ".biologicalParentage",
        issues
    )

    -- ChronicleEntry.actorIds require valid char_* format only (no existence check).
    local chronicleReport =
        ValidationUtility.ValidatePersonalChronicle(charRec.personalChronicle, charKey)
    appendPrefixedIssues(issues, path, chronicleReport.issues)

    if typeof(charRec.knowledge) ~= "table" then
        addIssue(issues, path .. ".knowledge", "InvalidType", "knowledge must be a table.")
    else
        local knowledge = charRec.knowledge :: { [unknown]: unknown }
        checkAllowedKeys(knowledge, KNOWLEDGE_KEYS, path .. ".knowledge", issues)

        local selfReport =
            ValidationUtility.ValidateEpistemicKnowledgeState(knowledge.selfKnowledge)
        appendPrefixedIssues(issues, path .. ".knowledge.selfKnowledge", selfReport.issues)

        local ancReport = ValidationUtility.ValidateKnownAncestorsMap(
            knowledge.knownAncestors,
            validCharacterIdSet
        )
        appendPrefixedIssues(issues, path .. ".knowledge", ancReport.issues)
    end

    if typeof(charRec.hiddenPotential) ~= "table" then
        addIssue(
            issues,
            path .. ".hiddenPotential",
            "InvalidType",
            "hiddenPotential must be a table."
        )
    else
        local hp = charRec.hiddenPotential :: { [unknown]: unknown }
        local hpPath = path .. ".hiddenPotential"
        checkAllowedKeys(hp, HIDDEN_POTENTIAL_KEYS, hpPath, issues)

        local numericFields = { "potential", "affinity", "adaptability", "resonance" }
        for _, fieldName in numericFields do
            if not ValidationUtility.IsFiniteNumber(hp[fieldName]) then
                addIssue(
                    issues,
                    hpPath .. "." .. fieldName,
                    "InvalidNumber",
                    fieldName .. " must be a finite number."
                )
            end
        end

        if typeof(hp.latentTraitSeeds) ~= "table" then
            addIssue(
                issues,
                hpPath .. ".latentTraitSeeds",
                "InvalidType",
                "latentTraitSeeds must be a table."
            )
        else
            for seedKey, rawSeed in hp.latentTraitSeeds :: { [unknown]: unknown } do
                local seedPath = hpPath .. ".latentTraitSeeds[" .. tostring(seedKey) .. "]"
                if not isNonEmptyString(seedKey) then
                    addIssue(
                        issues,
                        seedPath,
                        "InvalidSeedId",
                        "seed key must be non-empty string."
                    )
                end
                if typeof(rawSeed) ~= "table" then
                    addIssue(issues, seedPath, "InvalidType", "LatentTraitSeed must be a table.")
                    continue
                end
                local seed = rawSeed :: { [unknown]: unknown }
                checkAllowedKeys(seed, LATENT_SEED_KEYS, seedPath, issues)

                if not isNonEmptyString(seed.seedId) then
                    addIssue(issues, seedPath .. ".seedId", "InvalidSeedId", "seedId is required.")
                elseif seed.seedId ~= seedKey then
                    addIssue(
                        issues,
                        seedPath .. ".seedId",
                        "KeyMismatch",
                        "seed.seedId must match its map key."
                    )
                end

                if not isNonEmptyString(seed.traitTemplateId) then
                    addIssue(
                        issues,
                        seedPath .. ".traitTemplateId",
                        "InvalidTemplateId",
                        "traitTemplateId is required."
                    )
                end

                if
                    typeof(seed.origin) ~= "string"
                    or not TRAIT_ORIGIN_SET[seed.origin :: string]
                then
                    addIssue(issues, seedPath .. ".origin", "InvalidOrigin", "Invalid seed origin.")
                end

                -- Approved decision: non-nil inheritedFromCharacterId must resolve.
                if seed.inheritedFromCharacterId ~= nil then
                    if not IdUtility.IsValidId(seed.inheritedFromCharacterId, "char") then
                        addIssue(
                            issues,
                            seedPath .. ".inheritedFromCharacterId",
                            "InvalidId",
                            "inheritedFromCharacterId must be a valid char_* id."
                        )
                    elseif not validCharacterIdSet[seed.inheritedFromCharacterId :: string] then
                        addIssue(
                            issues,
                            seedPath .. ".inheritedFromCharacterId",
                            "UnresolvedSeedSourceCharacter",
                            "inheritedFromCharacterId must resolve to an active or archived character."
                        )
                    end
                end
            end
        end
    end
end

--- Validates a complete current-schema ServerSaveEnvelope, running
--- SaveSerializer.CheckDataStoreSafe before full structural and cross-record checks.
function ServerSaveValidator.ValidateEnvelope(envelope: unknown): CommonTypes.ValidationReport
    local safety = SaveSerializer.CheckDataStoreSafe(envelope)
    if not safety.isSafe then
        local issues: { CommonTypes.ValidationIssue } = {}
        addIssue(
            issues,
            safety.errorPath or "envelope",
            safety.errorCode or "UnsafePayload",
            safety.errorMessage or "Envelope is not DataStore-safe."
        )
        return buildReport(issues)
    end

    local schemaClass = ServerSaveValidator.ClassifyEnvelopeSchemaVersion(envelope)
    if schemaClass.status ~= "SupportedCurrent" then
        local issues: { CommonTypes.ValidationIssue } = {}
        if schemaClass.issue ~= nil then
            table.insert(issues, schemaClass.issue)
        else
            addIssue(
                issues,
                "envelope.schemaVersion",
                schemaClass.status,
                "Envelope schemaVersion is not the supported current version."
            )
        end
        return buildReport(issues)
    end

    local issues: { CommonTypes.ValidationIssue } = {}
    local env = envelope :: { [unknown]: unknown }
    checkAllowedKeys(env, ENVELOPE_KEYS, "envelope", issues)

    local hasValidCurrentYear =
        ValidationUtility.IsIntegerInRange(env.currentYear, MIN_LIFE_YEAR, MAX_LIFE_YEAR)
    local currentYear = if hasValidCurrentYear then env.currentYear :: number else 0
    if not hasValidCurrentYear then
        addIssue(issues, "envelope.currentYear", "InvalidYear", "Invalid currentYear.")
    end

    local charactersOk = typeof(env.characters) == "table"
    local householdsOk = typeof(env.households) == "table"
    local legaciesOk = typeof(env.legacies) == "table"
    if not charactersOk then
        addIssue(issues, "envelope.characters", "InvalidType", "characters must be a table.")
    end
    if not householdsOk then
        addIssue(issues, "envelope.households", "InvalidType", "households must be a table.")
    end
    if not legaciesOk then
        addIssue(issues, "envelope.legacies", "InvalidType", "legacies must be a table.")
    end

    local activeCharIds: { [string]: boolean } = {}
    local householdIds: { [string]: boolean } = {}
    local legacyIds: { [string]: boolean } = {}
    local archivedCharIds: { [string]: boolean } = {}
    local validCharacterIdSet: { [string]: boolean } = {}

    -- Pass 1: build authoritative ID registries and enforce active/archived disjointness.
    if charactersOk then
        for charKey, _ in env.characters :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(charKey, "char") then
                addIssue(
                    issues,
                    "envelope.characters[" .. tostring(charKey) .. "]",
                    "InvalidId",
                    "characters keys must be valid char_* IDs."
                )
            else
                local cid = charKey :: string
                activeCharIds[cid] = true
                validCharacterIdSet[cid] = true
            end
        end
    end

    if householdsOk then
        for hhKey, _ in env.households :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(hhKey, "hhld") then
                addIssue(
                    issues,
                    "envelope.households[" .. tostring(hhKey) .. "]",
                    "InvalidId",
                    "households keys must be valid hhld_* IDs."
                )
            else
                householdIds[hhKey :: string] = true
            end
        end
    end

    if legaciesOk then
        for legKey, rawLegacy in env.legacies :: { [unknown]: unknown } do
            if not IdUtility.IsValidId(legKey, "leg") then
                addIssue(
                    issues,
                    "envelope.legacies[" .. tostring(legKey) .. "]",
                    "InvalidId",
                    "legacies keys must be valid leg_* IDs."
                )
            else
                legacyIds[legKey :: string] = true
            end

            if typeof(rawLegacy) == "table" then
                local legRec = rawLegacy :: { [unknown]: unknown }
                if typeof(legRec.ancestorArchive) == "table" then
                    for ancKey, _ in legRec.ancestorArchive :: { [unknown]: unknown } do
                        local ancPath = "envelope.legacies["
                            .. tostring(legKey)
                            .. "].ancestorArchive["
                            .. tostring(ancKey)
                            .. "]"
                        if not IdUtility.IsValidId(ancKey, "char") then
                            addIssue(
                                issues,
                                ancPath,
                                "InvalidId",
                                "ancestorArchive keys must be valid char_* IDs."
                            )
                        else
                            local aid = ancKey :: string
                            if activeCharIds[aid] then
                                addIssue(
                                    issues,
                                    ancPath,
                                    "CharacterBothActiveAndArchived",
                                    "Character cannot exist in both characters and ancestorArchive."
                                )
                            end
                            if archivedCharIds[aid] then
                                addIssue(
                                    issues,
                                    ancPath,
                                    "DuplicateArchivedAncestor",
                                    "Archived ancestor cannot appear in multiple legacies."
                                )
                            end
                            archivedCharIds[aid] = true
                            validCharacterIdSet[aid] = true
                        end
                    end
                end
            end
        end
    end

    -- Pass 2: validate living characters.
    if charactersOk then
        for charKey, rawChar in env.characters :: { [unknown]: unknown } do
            if IdUtility.IsValidId(charKey, "char") then
                validateCharacterRecord(
                    charKey :: string,
                    rawChar,
                    currentYear,
                    hasValidCurrentYear,
                    householdIds,
                    legacyIds,
                    validCharacterIdSet,
                    issues
                )
            end
        end
    end

    -- Pass 3: validate households, membership exclusivity, and global social link invariants.
    local memberHouseholdMap: { [string]: string } = {}
    local globalRelationshipIds: { [string]: boolean } = {}
    if householdsOk then
        local charactersMap = if charactersOk then env.characters :: { [unknown]: unknown } else {}

        for hhKey, rawHh in env.households :: { [unknown]: unknown } do
            local hhPath = "envelope.households[" .. tostring(hhKey) .. "]"
            if typeof(rawHh) ~= "table" then
                addIssue(issues, hhPath, "InvalidType", "Household record must be a table.")
                continue
            end
            local hh = rawHh :: { [unknown]: unknown }
            checkAllowedKeys(hh, HOUSEHOLD_KEYS, hhPath, issues)

            if not IdUtility.IsValidId(hh.householdId, "hhld") then
                addIssue(
                    issues,
                    hhPath .. ".householdId",
                    "InvalidId",
                    "householdId must be a valid hhld_* id."
                )
            elseif hh.householdId ~= hhKey then
                addIssue(
                    issues,
                    hhPath .. ".householdId",
                    "KeyMismatch",
                    "householdId must match its map key."
                )
            end

            if not isNonEmptyString(hh.name) then
                addIssue(issues, hhPath .. ".name", "InvalidName", "Household name is required.")
            end

            local memberOk, memberMax =
                validateDenseArray(hh.memberIds, hhPath .. ".memberIds", issues)
            if memberOk then
                local members = hh.memberIds :: { [unknown]: unknown }
                local seenLocal: { [string]: boolean } = {}
                for idx = 1, memberMax do
                    local memberId = members[idx]
                    local mPath = hhPath .. ".memberIds[" .. tostring(idx) .. "]"
                    if not IdUtility.IsValidId(memberId, "char") then
                        addIssue(issues, mPath, "InvalidId", "memberId must be a valid char_* id.")
                    else
                        local cid = memberId :: string
                        if seenLocal[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "DuplicateMemberId",
                                "Duplicate memberId in household: " .. cid
                            )
                        end
                        seenLocal[cid] = true

                        if archivedCharIds[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "ArchivedCharacterInHousehold",
                                "Archived characters cannot remain active household members."
                            )
                        elseif not activeCharIds[cid] then
                            addIssue(
                                issues,
                                mPath,
                                "UnresolvedMemberReference",
                                "memberId must reference an active character."
                            )
                        else
                            local rawChar = charactersMap[cid]
                            if
                                typeof(rawChar) == "table"
                                and (rawChar :: { [unknown]: unknown }).householdId ~= hhKey
                            then
                                addIssue(
                                    issues,
                                    mPath,
                                    "HouseholdMembershipMismatch",
                                    "member character.householdId must match household."
                                )
                            end
                            if
                                memberHouseholdMap[cid] ~= nil
                                and memberHouseholdMap[cid] ~= hhKey
                            then
                                addIssue(
                                    issues,
                                    mPath,
                                    "DuplicateActiveMembership",
                                    "Character cannot be an active member of multiple households."
                                )
                            end
                            memberHouseholdMap[cid] = hhKey :: string
                        end
                    end
                end
            end

            local linksOk, linksMax =
                validateDenseArray(hh.socialLinks, hhPath .. ".socialLinks", issues)
            local linksReport =
                ValidationUtility.ValidateHouseholdSocialLinks(hh.householdId, hh.socialLinks)
            appendPrefixedIssues(issues, hhPath, linksReport.issues)

            if linksOk then
                local links = hh.socialLinks :: { [unknown]: unknown }
                for idx = 1, linksMax do
                    local rawLink = links[idx]
                    local lPath = hhPath .. ".socialLinks[" .. tostring(idx) .. "]"
                    if typeof(rawLink) == "table" then
                        local link = rawLink :: { [unknown]: unknown }
                        if IdUtility.IsValidId(link.relationshipId, "rel") then
                            local relId = link.relationshipId :: string
                            if globalRelationshipIds[relId] then
                                addIssue(
                                    issues,
                                    lPath .. ".relationshipId",
                                    "DuplicateRelationshipIdGlobal",
                                    "relationshipId must be unique across all households: " .. relId
                                )
                            end
                            globalRelationshipIds[relId] = true
                        end
                        if
                            IdUtility.IsValidId(link.subjectCharacterId, "char")
                            and not validCharacterIdSet[link.subjectCharacterId :: string]
                        then
                            addIssue(
                                issues,
                                lPath .. ".subjectCharacterId",
                                "UnresolvedSocialLinkCharacter",
                                "subjectCharacterId must resolve to an active or archived character."
                            )
                        end
                        if
                            IdUtility.IsValidId(link.targetCharacterId, "char")
                            and not validCharacterIdSet[link.targetCharacterId :: string]
                        then
                            addIssue(
                                issues,
                                lPath .. ".targetCharacterId",
                                "UnresolvedSocialLinkCharacter",
                                "targetCharacterId must resolve to an active or archived character."
                            )
                        end
                    end
                end
            end
        end

        -- Reverse check: every living character must appear in its assigned household's memberIds.
        if charactersOk then
            for charKey, rawChar in env.characters :: { [unknown]: unknown } do
                if IdUtility.IsValidId(charKey, "char") and typeof(rawChar) == "table" then
                    local assignedHh = (rawChar :: { [unknown]: unknown }).householdId
                    if
                        IdUtility.IsValidId(assignedHh, "hhld")
                        and householdIds[assignedHh :: string]
                        and memberHouseholdMap[charKey :: string] ~= assignedHh
                    then
                        addIssue(
                            issues,
                            "envelope.characters[" .. tostring(charKey) .. "].householdId",
                            "CharacterMissingFromHousehold",
                            "Living character must appear in its household memberIds."
                        )
                    end
                end
            end
        end
    end

    -- Pass 4: validate legacies, family chronicles, ancestor archives, and archived self-knowledge.
    if legaciesOk then
        for legKey, rawLegacy in env.legacies :: { [unknown]: unknown } do
            local legPath = "envelope.legacies[" .. tostring(legKey) .. "]"
            if typeof(rawLegacy) ~= "table" then
                addIssue(issues, legPath, "InvalidType", "Legacy record must be a table.")
                continue
            end
            local leg = rawLegacy :: { [unknown]: unknown }
            checkAllowedKeys(leg, LEGACY_KEYS, legPath, issues)

            if not IdUtility.IsValidId(leg.legacyId, "leg") then
                addIssue(
                    issues,
                    legPath .. ".legacyId",
                    "InvalidId",
                    "legacyId must be a valid leg_* id."
                )
            elseif leg.legacyId ~= legKey then
                addIssue(
                    issues,
                    legPath .. ".legacyId",
                    "KeyMismatch",
                    "legacyId must match its map key."
                )
            end

            if not isNonEmptyString(leg.lineageName) then
                addIssue(issues, legPath .. ".lineageName", "InvalidName", "lineageName required.")
            end

            -- ChronicleEntry.actorIds require valid char_* format only (no existence check).
            local famChronReport =
                ValidationUtility.ValidateFamilyChronicle(leg.familyChronicle, legKey :: string)
            appendPrefixedIssues(issues, legPath, famChronReport.issues)

            local localArchiveIds: { [string]: boolean } = {}
            if typeof(leg.ancestorArchive) ~= "table" then
                addIssue(
                    issues,
                    legPath .. ".ancestorArchive",
                    "InvalidType",
                    "ancestorArchive must be a table."
                )
            else
                for ancKey, rawAnc in leg.ancestorArchive :: { [unknown]: unknown } do
                    local ancPath = legPath .. ".ancestorArchive[" .. tostring(ancKey) .. "]"
                    if IdUtility.IsValidId(ancKey, "char") then
                        localArchiveIds[ancKey :: string] = true
                    end
                    -- Approved decision: lastHouseholdId format is checked inside
                    -- ValidateAncestorArchiveEntry, without requiring household existence.
                    local ancReport = ValidationUtility.ValidateAncestorArchiveEntry(rawAnc)
                    appendPrefixedIssues(issues, ancPath, ancReport.issues)

                    if typeof(rawAnc) == "table" then
                        local anc = rawAnc :: { [unknown]: unknown }
                        if anc.characterId ~= ancKey then
                            addIssue(
                                issues,
                                ancPath .. ".characterId",
                                "KeyMismatch",
                                "Ancestor characterId must match its map key."
                            )
                        end
                        if anc.legacyId ~= legKey then
                            addIssue(
                                issues,
                                ancPath .. ".legacyId",
                                "LegacyMismatch",
                                "Ancestor legacyId must match owning legacy."
                            )
                        end
                        if
                            hasValidCurrentYear
                            and ValidationUtility.IsIntegerInRange(
                                anc.deathYear,
                                MIN_LIFE_YEAR,
                                MAX_LIFE_YEAR
                            )
                            and (anc.deathYear :: number) > currentYear
                        then
                            addIssue(
                                issues,
                                ancPath .. ".deathYear",
                                "FutureYear",
                                "Ancestor deathYear exceeds currentYear."
                            )
                        end
                        if IdUtility.IsValidId(ancKey, "char") then
                            validateParentageReferences(
                                anc.biologicalParentage,
                                ancKey :: string,
                                validCharacterIdSet,
                                ancPath .. ".biologicalParentage",
                                issues
                            )
                        end
                    end
                end
            end

            if typeof(leg.archivedCharacterSelfKnowledge) ~= "table" then
                addIssue(
                    issues,
                    legPath .. ".archivedCharacterSelfKnowledge",
                    "InvalidType",
                    "archivedCharacterSelfKnowledge must be a table."
                )
            else
                for skKey, rawSk in leg.archivedCharacterSelfKnowledge :: { [unknown]: unknown } do
                    local skPath = legPath
                        .. ".archivedCharacterSelfKnowledge["
                        .. tostring(skKey)
                        .. "]"
                    if not IdUtility.IsValidId(skKey, "char") then
                        addIssue(
                            issues,
                            skPath,
                            "InvalidId",
                            "archivedCharacterSelfKnowledge keys must be valid char_* IDs."
                        )
                    elseif not localArchiveIds[skKey :: string] then
                        addIssue(
                            issues,
                            skPath,
                            "UnresolvedArchivedSelfKnowledge",
                            "archivedCharacterSelfKnowledge key must exist in this legacy archive."
                        )
                    end
                    local skReport = ValidationUtility.ValidateEpistemicKnowledgeState(rawSk)
                    appendPrefixedIssues(issues, skPath, skReport.issues)
                end
            end
        end
    end

    -- Pass 5: validate activeCharacterId.
    if env.activeCharacterId ~= nil then
        if not IdUtility.IsValidId(env.activeCharacterId, "char") then
            addIssue(
                issues,
                "envelope.activeCharacterId",
                "InvalidId",
                "activeCharacterId must be a valid char_* id."
            )
        elseif not activeCharIds[env.activeCharacterId :: string] then
            addIssue(
                issues,
                "envelope.activeCharacterId",
                "UnresolvedActiveCharacter",
                "activeCharacterId must resolve to an active character."
            )
        end
    end

    return buildReport(issues)
end

--- Validates a full StoredPlayerRecord (Uninitialized or Active), running
--- SaveSerializer.CheckDataStoreSafe first, then header, schema status, envelope,
--- and exact IntegrityCounters verification.
function ServerSaveValidator.ValidateStoredPlayerRecord(
    rawRecord: unknown,
    expectedOwnerUserId: number?
): CommonTypes.ValidationReport
    local safety = SaveSerializer.CheckDataStoreSafe(rawRecord)
    if not safety.isSafe then
        local issues: { CommonTypes.ValidationIssue } = {}
        addIssue(
            issues,
            safety.errorPath or "record",
            safety.errorCode or "UnsafePayload",
            safety.errorMessage or "StoredPlayerRecord is not DataStore-safe."
        )
        return buildReport(issues)
    end

    local header = ServerSaveValidator.ValidateRecordHeader(rawRecord, expectedOwnerUserId)
    local issues: { CommonTypes.ValidationIssue } = {}
    for _, issue in header.issues do
        table.insert(issues, issue)
    end

    if header.recordState == "Uninitialized" then
        return buildReport(issues)
    end

    if header.recordState ~= "Active" then
        return buildReport(issues)
    end

    local schemaClass = header.schemaClassification
    if schemaClass == nil then
        return buildReport(issues)
    end

    if schemaClass.status ~= "SupportedCurrent" then
        if schemaClass.issue ~= nil then
            table.insert(issues, schemaClass.issue)
        else
            addIssue(
                issues,
                "record.envelope.schemaVersion",
                schemaClass.status,
                "Envelope schemaVersion is not the supported current version."
            )
        end
        return buildReport(issues)
    end

    local rec = rawRecord :: { [unknown]: unknown }
    local envReport = ServerSaveValidator.ValidateEnvelope(rec.envelope)
    for _, issue in envReport.issues do
        table.insert(issues, issue)
    end

    if typeof(rec.integrityCounters) == "table" and typeof(rec.envelope) == "table" then
        local env = rec.envelope :: { [unknown]: unknown }
        if
            typeof(env.characters) == "table"
            and typeof(env.households) == "table"
            and typeof(env.legacies) == "table"
        then
            local computed = ServerSaveValidator.ComputeIntegrityCounters(
                rec.envelope :: ServerCharacterTypes.ServerSaveEnvelope
            )
            local counters = rec.integrityCounters :: { [unknown]: unknown }
            if counters.activeCharacterCount ~= computed.activeCharacterCount then
                addIssue(
                    issues,
                    "record.integrityCounters.activeCharacterCount",
                    "IntegrityCounterMismatch",
                    "activeCharacterCount does not match envelope.characters count."
                )
            end
            if counters.householdCount ~= computed.householdCount then
                addIssue(
                    issues,
                    "record.integrityCounters.householdCount",
                    "IntegrityCounterMismatch",
                    "householdCount does not match envelope.households count."
                )
            end
            if counters.legacyCount ~= computed.legacyCount then
                addIssue(
                    issues,
                    "record.integrityCounters.legacyCount",
                    "IntegrityCounterMismatch",
                    "legacyCount does not match envelope.legacies count."
                )
            end
            if counters.archivedAncestorCount ~= computed.archivedAncestorCount then
                addIssue(
                    issues,
                    "record.integrityCounters.archivedAncestorCount",
                    "IntegrityCounterMismatch",
                    "archivedAncestorCount does not match total archived ancestors."
                )
            end
        end
    end

    return buildReport(issues)
end

return table.freeze(ServerSaveValidator)
