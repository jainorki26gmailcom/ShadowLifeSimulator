--!strict

--[[
    SaveMigrationRunner
    -------------------
    SERVER-ONLY pure, deterministic, stepwise (v -> v + 1) schema migration runner
    for ServerSaveEnvelope payloads. Runs SaveSerializer.CheckDataStoreSafe before
    classification, cloning, or step execution; isolates caller inputs via deep
    copying; rejects unsupported, future, corrupt, missing-step, unsafe-output,
    and post-validation-failing migrations with envelope = nil; and performs zero
    yielding, DataStore calls, session-lock operations, or external side effects.

    API Boundary: Operates strictly on ServerSaveEnvelope payloads, not
    StoredPlayerRecord wrappers. Callers (e.g., Stage 4+ PlayerSaveQueue /
    PersistenceService) are responsible for skipping migration when
    recordState == "Uninitialized" and envelope == nil. Passing nil directly
    into MigrateEnvelopeIfNeeded or MigrateWithRegistry fails closed with
    status = "CorruptData".
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = Shared:WaitForChild("Constants")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local SchemaConstants = require(Constants:WaitForChild("SchemaConstants"))
local CommonTypes = require(Types:WaitForChild("CommonTypes"))
local DeepCopyUtility = require(Utilities:WaitForChild("DeepCopyUtility"))

local Database = script.Parent
local SaveSerializer = require(Database:WaitForChild("SaveSerializer"))
local ServerSaveValidator = require(Database:WaitForChild("ServerSaveValidator"))

local MAX_SAFE_INTEGER = 9007199254740991
local MAX_EXTRACTED_ISSUES = 256

-- Production baseline is v1 (MIN_SUPPORTED == CURRENT == 1): no v0 -> v1 step exists.
local DEFAULT_MIGRATION_REGISTRY: MigrationRegistry = table.freeze({})

export type MigrationStepFn = (workingEnvelope: { [unknown]: unknown }) -> unknown
export type MigrationRegistry = { [number]: MigrationStepFn }

export type MigrationStatus =
    | "AlreadyCurrent"
    | "Migrated"
    | "CorruptData"
    | "UnsupportedSchemaVersion"
    | "FutureSchemaVersion"
    | "MissingMigrationStep"
    | "MigrationFailed"
    | "PostValidationFailed"

export type MigrationResult = {
    success: boolean,
    status: MigrationStatus,
    sourceVersion: number?,
    targetVersion: number,
    wasMigrated: boolean,
    stepsApplied: number,
    envelope: unknown?,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string?,
}

--- Trusted developer-supplied callback contract: must validate `migrated` and return
--- a ValidationReport without mutating `migrated` or any nested table.
export type PostValidatorFn = (migrated: unknown) -> CommonTypes.ValidationReport

local SaveMigrationRunner = {}
SaveMigrationRunner.MAX_EXTRACTED_ISSUES = MAX_EXTRACTED_ISSUES

local function isPositiveSafeInteger(value: unknown): boolean
    if typeof(value) ~= "number" then
        return false
    end
    local num = value :: number
    return num == num
        and num >= 1
        and num <= MAX_SAFE_INTEGER
        and num < math.huge
        and math.floor(num) == num
end

local function hasMetatable(value: unknown): boolean
    -- Boundary cast required because Luau's getmetatable typing rejects `unknown`.
    return typeof(value) == "table" and getmetatable(value :: any) ~= nil
end

local function formatErrorMessage(err: unknown): string
    if typeof(err) == "string" then
        return if #err > 0 then err else "Empty error message."
    end
    local ok, formatted = pcall(tostring, err)
    if ok and typeof(formatted) == "string" and #formatted > 0 then
        return formatted
    end
    return string.format("Unformattable error value (%s).", typeof(err))
end

local function failResult(
    status: MigrationStatus,
    sourceVersion: number?,
    targetVersion: number,
    stepsApplied: number,
    issues: { CommonTypes.ValidationIssue },
    errorMessage: string
): MigrationResult
    return {
        success = false,
        status = status,
        sourceVersion = sourceVersion,
        targetVersion = targetVersion,
        wasMigrated = false,
        stepsApplied = stepsApplied,
        envelope = nil,
        issues = issues,
        errorMessage = errorMessage,
    }
end

local function makeSingleIssue(
    path: string,
    code: string,
    message: string
): { CommonTypes.ValidationIssue }
    return {
        {
            path = path,
            code = code,
            message = message,
        },
    }
end

local function extractSafeIssues(rawReport: unknown): (
    boolean,
    boolean,
    { CommonTypes.ValidationIssue },
    string?,
    string?
)
    if typeof(rawReport) ~= "table" or hasMetatable(rawReport) then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator must return a plain ValidationReport table."
    end

    local report = rawReport :: { [unknown]: unknown }
    if typeof(report.isValid) ~= "boolean" then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.isValid must be a boolean."
    end

    if typeof(report.issues) ~= "table" or hasMetatable(report.issues) then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.issues must be a plain array table."
    end

    local copied: { CommonTypes.ValidationIssue } = {}
    local rawIssues = report.issues :: { [unknown]: unknown }
    local count = 0
    local maxIndex = 0
    for key, _ in rawIssues do
        count += 1
        if count > MAX_EXTRACTED_ISSUES then
            local msg = string.format(
                "Post-validator report.issues exceeded maximum allowed count (%d).",
                MAX_EXTRACTED_ISSUES
            )
            return false, false, {}, "PostValidatorIssueLimitExceeded", msg
        end
        if not isPositiveSafeInteger(key) then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                "Post-validator report.issues must use positive integer keys."
        end
        local idx = key :: number
        if idx > maxIndex then
            maxIndex = idx
        end
    end
    if count ~= maxIndex then
        return false,
            false,
            {},
            "InvalidPostValidatorReport",
            "Post-validator report.issues cannot contain sparse holes."
    end

    for i = 1, count do
        local entry = rawIssues[i]
        if typeof(entry) ~= "table" or hasMetatable(entry) then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                string.format("Post-validator report.issues[%d] must be a plain table.", i)
        end
        local item = entry :: { [unknown]: unknown }
        if
            typeof(item.path) ~= "string"
            or typeof(item.code) ~= "string"
            or typeof(item.message) ~= "string"
        then
            return false,
                false,
                {},
                "InvalidPostValidatorReport",
                string.format(
                    "Post-validator report.issues[%d] must have string path, code, and message.",
                    i
                )
        end
        table.insert(copied, {
            path = item.path :: string,
            code = item.code :: string,
            message = item.message :: string,
        })
    end

    return true, report.isValid :: boolean, copied, nil, nil
end

local function runPostValidator(
    candidate: unknown,
    postValidator: PostValidatorFn
): (boolean, { CommonTypes.ValidationIssue }, string?)
    local ok, rawReport = pcall(postValidator, candidate)
    if not ok then
        local msg = "Post-validation threw an error: " .. formatErrorMessage(rawReport)
        return false, makeSingleIssue("envelope", "PostValidatorError", msg), msg
    end

    local reportOk, isValid, copiedIssues, reportErrCode, reportErr = extractSafeIssues(rawReport)
    if not reportOk then
        local code = reportErrCode or "InvalidPostValidatorReport"
        local msg = reportErr or "Post-validator returned an invalid report."
        return false, makeSingleIssue("envelope", code, msg), msg
    end

    if not isValid then
        if #copiedIssues == 0 then
            local msg = "Post-migration validation failed."
            return false, makeSingleIssue("envelope", "PostValidationFailed", msg), msg
        end
        local firstMsg = copiedIssues[1].message
        local summary = if #copiedIssues == 1
            then firstMsg
            else string.format(
                "Post-migration validation failed with %d issues: %s",
                #copiedIssues,
                firstMsg
            )
        return false, copiedIssues, summary
    end

    return true, {}, nil
end

--- Migrates `rawEnvelope` sequentially (v -> v + 1) from `sourceVersion` up to
--- `targetCurrentVersion` using an explicit migration `registry`. Rejects unsafe,
--- corrupt, unsupported, future, missing-step, throwing, unbumped/skipped, and
--- post-validation-failing payloads without mutating caller inputs.
--- Custom `postValidator` callbacks are trusted developer-supplied callbacks and
--- must inspect `migrated` and return a ValidationReport without mutating it.
function SaveMigrationRunner.MigrateWithRegistry(
    rawEnvelope: unknown,
    registry: MigrationRegistry,
    targetCurrentVersion: number,
    targetMinSupported: number,
    postValidator: PostValidatorFn?
): MigrationResult
    if not isPositiveSafeInteger(targetMinSupported) then
        error("targetMinSupported must be a finite positive safe integer.", 2)
    end
    if not isPositiveSafeInteger(targetCurrentVersion) then
        error("targetCurrentVersion must be a finite positive safe integer.", 2)
    end
    if targetCurrentVersion < targetMinSupported then
        error("targetCurrentVersion must be >= targetMinSupported.", 2)
    end
    if typeof(registry) ~= "table" or hasMetatable(registry) then
        error("registry must be a plain table without a metatable.", 2)
    end
    if postValidator ~= nil and typeof(postValidator) ~= "function" then
        error("postValidator must be a function or nil.", 2)
    end

    local preSafety = SaveSerializer.CheckDataStoreSafe(rawEnvelope)
    if not preSafety.isSafe then
        local msg = preSafety.errorMessage or "Envelope is not DataStore-safe."
        return failResult(
            "CorruptData",
            nil,
            targetCurrentVersion,
            0,
            makeSingleIssue(
                preSafety.errorPath or "envelope",
                preSafety.errorCode or "UnsafePayload",
                msg
            ),
            msg
        )
    end

    local classification = ServerSaveValidator.ClassifyEnvelopeSchemaVersion(
        rawEnvelope,
        targetCurrentVersion,
        targetMinSupported
    )

    if classification.status == "CorruptSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "CorruptSchemaVersion",
                message = "Envelope schemaVersion is missing or corrupt.",
            }
        return failResult("CorruptData", nil, targetCurrentVersion, 0, { issue }, issue.message)
    end

    if classification.status == "UnsupportedSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "UnsupportedSchemaVersion",
                message = "Envelope schemaVersion is below minimum supported version.",
            }
        return failResult(
            "UnsupportedSchemaVersion",
            classification.schemaVersion,
            targetCurrentVersion,
            0,
            { issue },
            issue.message
        )
    end

    if classification.status == "FutureSchemaVersion" then
        local issue = classification.issue
            or {
                path = "envelope.schemaVersion",
                code = "FutureSchemaVersion",
                message = "Envelope schemaVersion exceeds current supported version.",
            }
        return failResult(
            "FutureSchemaVersion",
            classification.schemaVersion,
            targetCurrentVersion,
            0,
            { issue },
            issue.message
        )
    end

    local sourceVersion = classification.schemaVersion
    if sourceVersion == nil then
        local msg = "Envelope schemaVersion classification omitted version number."
        return failResult(
            "CorruptData",
            nil,
            targetCurrentVersion,
            0,
            makeSingleIssue("envelope.schemaVersion", "CorruptSchemaVersion", msg),
            msg
        )
    end

    -- Deep-copy before validation or step execution so callers remain strictly isolated.
    local working: unknown = DeepCopyUtility.DeepCopy(rawEnvelope)

    if classification.status == "SupportedCurrent" then
        if postValidator ~= nil then
            local postOk, postIssues, postErr = runPostValidator(working, postValidator)
            if not postOk then
                return failResult(
                    "PostValidationFailed",
                    sourceVersion,
                    targetCurrentVersion,
                    0,
                    postIssues,
                    postErr or "Post-migration validation failed."
                )
            end
        end

        return {
            success = true,
            status = "AlreadyCurrent",
            sourceVersion = sourceVersion,
            targetVersion = targetCurrentVersion,
            wasMigrated = false,
            stepsApplied = 0,
            envelope = working,
            issues = {},
            errorMessage = nil,
        }
    end

    -- Snapshot the full v -> v + 1 chain so partial migrations never start if a step
    -- is missing and mid-migration registry mutations cannot alter the planned chain.
    local plannedSteps: { MigrationStepFn } = {}
    for v = sourceVersion, targetCurrentVersion - 1 do
        local stepFn = registry[v]
        if typeof(stepFn) ~= "function" then
            local msg =
                string.format("Missing migration step from schema version %d to %d.", v, v + 1)
            return failResult(
                "MissingMigrationStep",
                sourceVersion,
                targetCurrentVersion,
                0,
                makeSingleIssue("envelope.schemaVersion", "MissingMigrationStep", msg),
                msg
            )
        end
        table.insert(plannedSteps, stepFn)
    end

    local stepsApplied = 0
    for v = sourceVersion, targetCurrentVersion - 1 do
        local expectedNextVersion = v + 1
        local stepFn = plannedSteps[stepsApplied + 1]
        local ok, stepResult = pcall(stepFn, working :: { [unknown]: unknown })
        if not ok then
            local msg = string.format(
                "Migration step %d -> %d failed: %s",
                v,
                expectedNextVersion,
                formatErrorMessage(stepResult)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope", "MigrationStepError", msg),
                msg
            )
        end

        if typeof(stepResult) ~= "table" then
            local msg = string.format(
                "Migration step %d -> %d must return a table (got %s).",
                v,
                expectedNextVersion,
                typeof(stepResult)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope", "InvalidMigrationOutput", msg),
                msg
            )
        end

        local stepSafety = SaveSerializer.CheckDataStoreSafe(stepResult)
        if not stepSafety.isSafe then
            local msg = string.format(
                "Migration step %d -> %d produced an unsafe table: %s",
                v,
                expectedNextVersion,
                stepSafety.errorMessage or "payload is not DataStore-safe."
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue(
                    stepSafety.errorPath or "envelope",
                    stepSafety.errorCode or "UnsafeMigrationOutput",
                    msg
                ),
                msg
            )
        end

        local nextVersion = (stepResult :: { [unknown]: unknown }).schemaVersion
        if nextVersion ~= expectedNextVersion then
            local msg = string.format(
                "Migration step %d -> %d must set schemaVersion to %d (got %s).",
                v,
                expectedNextVersion,
                expectedNextVersion,
                tostring(nextVersion)
            )
            return failResult(
                "MigrationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                makeSingleIssue("envelope.schemaVersion", "InvalidStepSchemaVersion", msg),
                msg
            )
        end

        -- Re-clone after every step to prevent mutable subtable aliasing across steps.
        working = DeepCopyUtility.DeepCopy(stepResult)
        stepsApplied += 1
    end

    if postValidator ~= nil then
        local postOk, postIssues, postErr = runPostValidator(working, postValidator)
        if not postOk then
            return failResult(
                "PostValidationFailed",
                sourceVersion,
                targetCurrentVersion,
                stepsApplied,
                postIssues,
                postErr or "Post-migration validation failed."
            )
        end
    end

    return {
        success = true,
        status = "Migrated",
        sourceVersion = sourceVersion,
        targetVersion = targetCurrentVersion,
        wasMigrated = true,
        stepsApplied = stepsApplied,
        envelope = working,
        issues = {},
        errorMessage = nil,
    }
end

--- Migrates `rawEnvelope` against the production SchemaConstants version bounds
--- and validates the resulting envelope with ServerSaveValidator.ValidateEnvelope.
function SaveMigrationRunner.MigrateEnvelopeIfNeeded(rawEnvelope: unknown): MigrationResult
    return SaveMigrationRunner.MigrateWithRegistry(
        rawEnvelope,
        DEFAULT_MIGRATION_REGISTRY,
        SchemaConstants.CURRENT_SCHEMA_VERSION,
        SchemaConstants.MIN_SUPPORTED_SCHEMA_VERSION,
        ServerSaveValidator.ValidateEnvelope
    )
end

return table.freeze(SaveMigrationRunner)
