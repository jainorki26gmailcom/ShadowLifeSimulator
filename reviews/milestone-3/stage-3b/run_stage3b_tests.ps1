$ErrorActionPreference = "Stop"

$repoRoot = "c:\Projects\ShadowLifeSimulator"
$scratchDir = "C:\Users\kamal\.gemini\antigravity\brain\7c73d37b-7f97-44df-bc3e-cf1ea6b49db8\scratch"
$bundlePath = Join-Path $scratchDir "stage3b_bundle.luau"

$modules = @(
    @{ Id = "ReplicatedStorage.Shared.Constants.SchemaConstants"; Path = "src/ReplicatedStorage/Shared/Constants/SchemaConstants.luau" },
    @{ Id = "ReplicatedStorage.Shared.Constants.CharacterConstants"; Path = "src/ReplicatedStorage/Shared/Constants/CharacterConstants.luau" },
    @{ Id = "ReplicatedStorage.Shared.Constants.SupernaturalConstants"; Path = "src/ReplicatedStorage/Shared/Constants/SupernaturalConstants.luau" },
    @{ Id = "ReplicatedStorage.Shared.Types.CommonTypes"; Path = "src/ReplicatedStorage/Shared/Types/CommonTypes.luau" },
    @{ Id = "ReplicatedStorage.Shared.Types.CharacterTypes"; Path = "src/ReplicatedStorage/Shared/Types/CharacterTypes.luau" },
    @{ Id = "ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes"; Path = "src/ReplicatedStorage/Shared/Types/FamilyAndChronicleTypes.luau" },
    @{ Id = "ReplicatedStorage.Shared.Utilities.DeepCopyUtility"; Path = "src/ReplicatedStorage/Shared/Utilities/DeepCopyUtility.luau" },
    @{ Id = "ReplicatedStorage.Shared.Utilities.IdUtility"; Path = "src/ReplicatedStorage/Shared/Utilities/IdUtility.luau" },
    @{ Id = "ReplicatedStorage.Shared.Utilities.ValidationUtility"; Path = "src/ReplicatedStorage/Shared/Utilities/ValidationUtility.luau" },
    @{ Id = "ServerScriptService.Types.ServerCharacterTypes"; Path = "src/ServerScriptService/Types/ServerCharacterTypes.luau" },
    @{ Id = "ServerScriptService.Types.PersistenceTypes"; Path = "src/ServerScriptService/Types/PersistenceTypes.luau" },
    @{ Id = "ServerScriptService.Database.PersistenceConfig"; Path = "src/ServerScriptService/Database/PersistenceConfig.luau" },
    @{ Id = "ServerScriptService.Database.StorageKeyUtility"; Path = "src/ServerScriptService/Database/StorageKeyUtility.luau" },
    @{ Id = "ServerScriptService.Database.SaveSerializer"; Path = "src/ServerScriptService/Database/SaveSerializer.luau" },
    @{ Id = "ServerScriptService.Database.ServerSaveValidator"; Path = "src/ServerScriptService/Database/ServerSaveValidator.luau" },
    @{ Id = "ServerScriptService.Database.SaveMigrationRunner"; Path = "src/ServerScriptService/Database/SaveMigrationRunner.luau" }
)

$sb = [System.Text.StringBuilder]::new()

$preamble = @'
-- Generated scratch test bundle executing verbatim source files from src/.
local __modules = {}
local __cache = {}

local function makeNode(fullName, parent, children)
    local node = {
        _fullName = fullName,
        Parent = parent,
    }
    setmetatable(node, {
        __index = function(self, key)
            local child = children[key]
            if child ~= nil then
                return child
            end
            error("Unknown child '" .. tostring(key) .. "' on " .. self._fullName)
        end,
    })
    function node:WaitForChild(name)
        local child = children[name]
        if child == nil then
            error("Missing WaitForChild '" .. tostring(name) .. "' on " .. self._fullName)
        end
        return child
    end
    return node
end

local function addChild(parentNode, childrenTable, name, childNode)
    childNode.Parent = parentNode
    childrenTable[name] = childNode
    return childNode
end

local repChildren = {}
local sharedChildren = {}
local constantsChildren = {}
local typesChildren = {}
local utilitiesChildren = {}
local sssChildren = {}
local sssTypesChildren = {}
local sssDbChildren = {}

local rep = makeNode("ReplicatedStorage", nil, repChildren)
local shared = addChild(rep, repChildren, "Shared", makeNode("ReplicatedStorage.Shared", rep, sharedChildren))
local constants = addChild(shared, sharedChildren, "Constants", makeNode("ReplicatedStorage.Shared.Constants", shared, constantsChildren))
local types = addChild(shared, sharedChildren, "Types", makeNode("ReplicatedStorage.Shared.Types", shared, typesChildren))
local utilities = addChild(shared, sharedChildren, "Utilities", makeNode("ReplicatedStorage.Shared.Utilities", shared, utilitiesChildren))

local sss = makeNode("ServerScriptService", nil, sssChildren)
local sssTypes = addChild(sss, sssChildren, "Types", makeNode("ServerScriptService.Types", sss, sssTypesChildren))
local sssDb = addChild(sss, sssChildren, "Database", makeNode("ServerScriptService.Database", sss, sssDbChildren))

local __nodesById = {}
__nodesById["ReplicatedStorage.Shared.Constants.SchemaConstants"] = addChild(constants, constantsChildren, "SchemaConstants", makeNode("ReplicatedStorage.Shared.Constants.SchemaConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Constants.CharacterConstants"] = addChild(constants, constantsChildren, "CharacterConstants", makeNode("ReplicatedStorage.Shared.Constants.CharacterConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Constants.SupernaturalConstants"] = addChild(constants, constantsChildren, "SupernaturalConstants", makeNode("ReplicatedStorage.Shared.Constants.SupernaturalConstants", constants, {}))
__nodesById["ReplicatedStorage.Shared.Types.CommonTypes"] = addChild(types, typesChildren, "CommonTypes", makeNode("ReplicatedStorage.Shared.Types.CommonTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Types.CharacterTypes"] = addChild(types, typesChildren, "CharacterTypes", makeNode("ReplicatedStorage.Shared.Types.CharacterTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes"] = addChild(types, typesChildren, "FamilyAndChronicleTypes", makeNode("ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes", types, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"] = addChild(utilities, utilitiesChildren, "DeepCopyUtility", makeNode("ReplicatedStorage.Shared.Utilities.DeepCopyUtility", utilities, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.IdUtility"] = addChild(utilities, utilitiesChildren, "IdUtility", makeNode("ReplicatedStorage.Shared.Utilities.IdUtility", utilities, {}))
__nodesById["ReplicatedStorage.Shared.Utilities.ValidationUtility"] = addChild(utilities, utilitiesChildren, "ValidationUtility", makeNode("ReplicatedStorage.Shared.Utilities.ValidationUtility", utilities, {}))
__nodesById["ServerScriptService.Types.ServerCharacterTypes"] = addChild(sssTypes, sssTypesChildren, "ServerCharacterTypes", makeNode("ServerScriptService.Types.ServerCharacterTypes", sssTypes, {}))
__nodesById["ServerScriptService.Types.PersistenceTypes"] = addChild(sssTypes, sssTypesChildren, "PersistenceTypes", makeNode("ServerScriptService.Types.PersistenceTypes", sssTypes, {}))
__nodesById["ServerScriptService.Database.PersistenceConfig"] = addChild(sssDb, sssDbChildren, "PersistenceConfig", makeNode("ServerScriptService.Database.PersistenceConfig", sssDb, {}))
__nodesById["ServerScriptService.Database.StorageKeyUtility"] = addChild(sssDb, sssDbChildren, "StorageKeyUtility", makeNode("ServerScriptService.Database.StorageKeyUtility", sssDb, {}))
__nodesById["ServerScriptService.Database.SaveSerializer"] = addChild(sssDb, sssDbChildren, "SaveSerializer", makeNode("ServerScriptService.Database.SaveSerializer", sssDb, {}))
__nodesById["ServerScriptService.Database.ServerSaveValidator"] = addChild(sssDb, sssDbChildren, "ServerSaveValidator", makeNode("ServerScriptService.Database.ServerSaveValidator", sssDb, {}))
__nodesById["ServerScriptService.Database.SaveMigrationRunner"] = addChild(sssDb, sssDbChildren, "SaveMigrationRunner", makeNode("ServerScriptService.Database.SaveMigrationRunner", sssDb, {}))

local httpServiceStub = {
    JSONEncode = function(_self, _value)
        error("Live HttpService:JSONEncode unavailable in standalone Luau CLI")
    end,
}

local game = {
    GetService = function(_self, serviceName)
        if serviceName == "ReplicatedStorage" then
            return rep
        elseif serviceName == "HttpService" then
            return httpServiceStub
        end
        error("Unexpected service: " .. tostring(serviceName))
    end,
}

local function __require(node)
    local id = node._fullName
    if __cache[id] ~= nil then
        return __cache[id]
    end
    local loader = __modules[id]
    assert(loader ~= nil, "No loader for " .. tostring(id))
    local result = loader(node, __require, game)
    __cache[id] = result
    return result
end

'@

[void]$sb.AppendLine($preamble)

foreach ($m in $modules) {
    $fullPath = Join-Path $repoRoot $m.Path
    $content = Get-Content -Raw -Path $fullPath
    [void]$sb.AppendLine("__modules[`"$($m.Id)`"] = function(script, require, game)")
    [void]$sb.AppendLine($content)
    [void]$sb.AppendLine("end")
    [void]$sb.AppendLine("")
}

$tests = @'
local SaveMigrationRunner = __require(__nodesById["ServerScriptService.Database.SaveMigrationRunner"])
local ServerSaveValidator = __require(__nodesById["ServerScriptService.Database.ServerSaveValidator"])
local DeepCopyUtility = __require(__nodesById["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"])

local passed = 0
local failed = 0

local function runTest(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed += 1
        print("[PASS] " .. name)
    else
        failed += 1
        print("[FAIL] " .. name .. " -> " .. tostring(err))
    end
end

local function hasIssueCode(result, code)
    for _, issue in result.issues do
        if issue.code == code then
            return true
        end
    end
    return false
end

local function deepEqual(a, b)
    if typeof(a) ~= typeof(b) then
        return false
    end
    if typeof(a) ~= "table" then
        return a == b
    end
    for k, v in a do
        if not deepEqual(v, b[k]) then
            return false
        end
    end
    for k, _ in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end

local function makeBaseAttributes(val)
    local v = val or 15
    return {
        Strength = v,
        Endurance = v,
        Agility = v,
        Vitality = v,
        Intelligence = v,
        Perception = v,
        Willpower = v,
        Memory = v,
        Charisma = v,
        Persuasion = v,
        Reputation = v,
    }
end

local function makeValidV1Envelope()
    return {
        schemaVersion = 1,
        currentYear = 25,
        activeCharacterId = "char_child1",
        characters = {
            char_child1 = {
                id = "char_child1",
                fullName = "Ari Vale",
                birthYear = 10,
                biologicalLineageId = "blin_vale",
                householdId = "hhld_main",
                legacyId = "leg_vale",
                baseAttributes = makeBaseAttributes(15),
                skills = {
                    skl_sword = {
                        id = "skl_sword",
                        templateId = "swordsmanship",
                        level = 6,
                        progressToNextLevel = 0.5,
                    },
                    skl_master = {
                        id = "skl_master",
                        templateId = "stealth",
                        level = 7,
                        progressToNextLevel = 0,
                    },
                },
                traits = {
                    trt_calm = {
                        id = "trt_calm",
                        templateId = "calm_mind",
                        origin = "Inborn",
                        manifestationState = "Manifested",
                        discoveryState = "Discovered",
                        acquiredYear = 10,
                    },
                },
                supernatural = {
                    rank = "Dormant",
                    coreClass = nil,
                    aspect = nil,
                    bloodline = nil,
                    flaw = nil,
                    abilities = {
                        abl_step = {
                            id = "abl_step",
                            templateId = "shadow_step",
                        },
                    },
                },
                biologicalParentage = {
                    motherId = "char_anc1",
                    fatherId = nil,
                    isParentageActuallyUnknown = false,
                },
                personalChronicle = {
                    characterId = "char_child1",
                    entries = {
                        {
                            id = "chr_1",
                            year = 12,
                            scope = "Personal",
                            eventKey = "met_minor_npc",
                            summary = "Spoke with an unpersisted merchant.",
                            actorIds = { "char_child1", "char_minor_npc_99" },
                        },
                    },
                },
                knowledge = {
                    selfKnowledge = {
                        knowsBiologicalParentage = true,
                        knowsBiologicalLineage = true,
                    },
                    knownAncestors = {
                        char_anc1 = {
                            knowsBiologicalParentage = false,
                            knowsBiologicalLineage = true,
                        },
                    },
                },
                hiddenPotential = {
                    potential = 42.5,
                    affinity = 0.75,
                    adaptability = 10,
                    resonance = -1.25,
                    latentTraitSeeds = {
                        seed_shadow_1 = {
                            seedId = "seed_shadow_1",
                            traitTemplateId = "night_vision",
                            origin = "Inherited",
                            inheritedFromCharacterId = "char_anc1",
                        },
                    },
                },
            },
        },
        households = {
            hhld_main = {
                householdId = "hhld_main",
                name = "Vale House",
                memberIds = { "char_child1" },
                socialLinks = {
                    {
                        relationshipId = "rel_1",
                        householdId = "hhld_main",
                        subjectCharacterId = "char_anc1",
                        targetCharacterId = "char_child1",
                        relationKind = "BiologicalParent",
                        isAdoptive = false,
                        isLegalGuardian = true,
                        startYear = 10,
                        endYear = 20,
                    },
                },
            },
        },
        legacies = {
            leg_vale = {
                legacyId = "leg_vale",
                lineageName = "House Vale",
                familyChronicle = {
                    legacyId = "leg_vale",
                    entries = {
                        {
                            id = "chr_fam1",
                            year = 10,
                            scope = "Family",
                            eventKey = "birth",
                            summary = "Heir born.",
                            actorIds = { "char_child1", "char_ext_unpersisted" },
                        },
                    },
                },
                ancestorArchive = {
                    char_anc1 = {
                        characterId = "char_anc1",
                        fullName = "Mira Vale",
                        birthYear = -20,
                        deathYear = 20,
                        biologicalLineageId = "blin_vale",
                        lastHouseholdId = "hhld_dissolved_old",
                        legacyId = "leg_vale",
                        biologicalParentage = {
                            motherId = nil,
                            fatherId = nil,
                            isParentageActuallyUnknown = false,
                        },
                        highestRank = "Awakened",
                        inheritedBloodlineId = "bld_vale",
                        notableSummary = "Founder.",
                    },
                },
                archivedCharacterSelfKnowledge = {
                    char_anc1 = {
                        knowsBiologicalParentage = true,
                        knowsBiologicalLineage = true,
                    },
                },
            },
        },
    }
end

local function makeV3Validator()
    return function(migrated)
        local issues = {}
        if typeof(migrated) ~= "table" then
            return { isValid = false, issues = { { path = "envelope", code = "InvalidType", message = "Not a table." } } }
        end
        if migrated.schemaVersion ~= 3 then
            table.insert(issues, { path = "envelope.schemaVersion", code = "WrongVersion", message = "Expected v3." })
        end
        if typeof(migrated.v2Tag) ~= "string" then
            table.insert(issues, { path = "envelope.v2Tag", code = "MissingV2Tag", message = "Missing v2Tag." })
        end
        if typeof(migrated.v3Notes) ~= "table" then
            table.insert(issues, { path = "envelope.v3Notes", code = "MissingV3Notes", message = "Missing v3Notes." })
        end
        return { isValid = #issues == 0, issues = issues }
    end
end

local function makeV1ToV3Registry(log)
    return {
        [1] = function(env)
            if log ~= nil then
                table.insert(log, "1->2")
            end
            env.schemaVersion = 2
            env.v2Tag = "migrated_v2"
            return env
        end,
        [2] = function(env)
            if log ~= nil then
                table.insert(log, "2->3")
            end
            env.schemaVersion = 3
            env.v3Notes = { migratedFrom = 1 }
            return env
        end,
    }
end

runTest("SMR-01 Production v1 envelope returns AlreadyCurrent with isolated deep copy", function()
    local original = makeValidV1Envelope()
    local snapshot = DeepCopyUtility.DeepCopy(original)
    local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(original)
    assert(res.success and res.status == "AlreadyCurrent")
    assert(res.sourceVersion == 1 and res.targetVersion == 1)
    assert(not res.wasMigrated and res.stepsApplied == 0)
    assert(#res.issues == 0 and res.errorMessage == nil)
    assert(res.envelope ~= nil and res.envelope ~= original)
    assert(deepEqual(res.envelope, snapshot))

    res.envelope.currentYear = 999
    res.envelope.characters.char_child1.fullName = "Mutated"
    assert(deepEqual(original, snapshot))
end)

runTest("SMR-02 Production rejects unsupported historical versions (v0, negative)", function()
    for _, ver in { 0, -1, -100 } do
        local env = makeValidV1Envelope()
        env.schemaVersion = ver
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(env)
        assert(not res.success and res.status == "UnsupportedSchemaVersion")
        assert(res.sourceVersion == ver and res.targetVersion == 1)
        assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
        assert(#res.issues >= 1 and hasIssueCode(res, "UnsupportedSchemaVersion"))
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end
end)

runTest("SMR-03 Production rejects future schema versions (v2, v99)", function()
    for _, ver in { 2, 99 } do
        local env = makeValidV1Envelope()
        env.schemaVersion = ver
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(env)
        assert(not res.success and res.status == "FutureSchemaVersion")
        assert(res.sourceVersion == ver and res.targetVersion == 1)
        assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
        assert(#res.issues >= 1 and hasIssueCode(res, "FutureSchemaVersion"))
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end
end)

runTest("SMR-04 Production rejects malformed schema versions and non-table envelopes", function()
    for _, badEnv in {
        "not_a_table",
        123,
        true,
        { currentYear = 10 },
        { schemaVersion = "1" },
        { schemaVersion = 1.5 },
        { schemaVersion = true },
        { schemaVersion = 0 / 0 },
        { schemaVersion = math.huge },
        { schemaVersion = -math.huge },
    } do
        local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(badEnv)
        assert(not res.success and res.status == "CorruptData")
        assert(res.sourceVersion == nil and res.targetVersion == 1)
        assert(res.envelope == nil and #res.issues >= 1)
        assert(typeof(res.errorMessage) == "string" and #res.errorMessage > 0)
    end

    local nilRes = SaveMigrationRunner.MigrateEnvelopeIfNeeded(nil)
    assert(not nilRes.success and nilRes.status == "CorruptData" and nilRes.envelope == nil)
end)

runTest("SMR-05 Production MigrateEnvelopeIfNeeded rejects invalid v1 envelope via post-validation", function()
    local bad = makeValidV1Envelope()
    bad.characters.char_child1.effectiveAttributes = makeBaseAttributes(20)
    local res = SaveMigrationRunner.MigrateEnvelopeIfNeeded(bad)
    assert(not res.success and res.status == "PostValidationFailed")
    assert(res.sourceVersion == 1 and res.targetVersion == 1)
    assert(not res.wasMigrated and res.stepsApplied == 0 and res.envelope == nil)
    assert(hasIssueCode(res, "UnexpectedKey"))
end)

runTest("SMR-06 Synthetic v1 -> v2 single-step migration succeeds", function()
    local env = makeValidV1Envelope()
    local registry = {
        [1] = function(working)
            working.schemaVersion = 2
            working.migratedFlag = true
            return working
        end,
    }
    local validator = function(migrated)
        local ok = typeof(migrated) == "table" and migrated.schemaVersion == 2 and migrated.migratedFlag == true
        return {
            isValid = ok,
            issues = if ok then {} else { { path = "envelope", code = "BadV2", message = "Invalid v2." } },
        }
    end
    local res = SaveMigrationRunner.MigrateWithRegistry(env, registry, 2, 1, validator)
    assert(res.success and res.status == "Migrated")
    assert(res.sourceVersion == 1 and res.targetVersion == 2)
    assert(res.wasMigrated and res.stepsApplied == 1)
    assert(res.envelope ~= nil and res.envelope.schemaVersion == 2 and res.envelope.migratedFlag == true)
    assert(env.schemaVersion == 1 and env.migratedFlag == nil)
end)

runTest("SMR-07 Multi-version v1 -> v2 -> v3 executes strictly sequentially without yielding", function()
    local log = {}
    local env = makeValidV1Envelope()
    local registry = makeV1ToV3Registry(log)
    local co = coroutine.create(function()
        return SaveMigrationRunner.MigrateWithRegistry(env, registry, 3, 1, makeV3Validator())
    end)
    local ok, res = coroutine.resume(co)
    assert(ok and coroutine.status(co) == "dead")
    assert(res.success and res.status == "Migrated")
    assert(res.sourceVersion == 1 and res.targetVersion == 3)
    assert(res.wasMigrated and res.stepsApplied == 2)
    assert(#log == 2 and log[1] == "1->2" and log[2] == "2->3")
    assert(res.envelope.schemaVersion == 3 and res.envelope.v2Tag == "migrated_v2")
end)

runTest("SMR-08 Migration preserves Chronicles, AncestorArchive, Lineage, Knowledge, and SocialLinks", function()
    local env = makeValidV1Envelope()
    local baseline = DeepCopyUtility.DeepCopy(env)
    local res = SaveMigrationRunner.MigrateWithRegistry(env, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(res.success and res.envelope ~= nil)

    local m = res.envelope
    assert(deepEqual(m.characters.char_child1.personalChronicle, baseline.characters.char_child1.personalChronicle))
    assert(deepEqual(m.legacies.leg_vale.familyChronicle, baseline.legacies.leg_vale.familyChronicle))
    assert(deepEqual(m.legacies.leg_vale.ancestorArchive, baseline.legacies.leg_vale.ancestorArchive))
    assert(deepEqual(m.legacies.leg_vale.archivedCharacterSelfKnowledge, baseline.legacies.leg_vale.archivedCharacterSelfKnowledge))
    assert(deepEqual(m.characters.char_child1.knowledge, baseline.characters.char_child1.knowledge))
    assert(deepEqual(m.characters.char_child1.biologicalParentage, baseline.characters.char_child1.biologicalParentage))
    assert(deepEqual(m.characters.char_child1.hiddenPotential, baseline.characters.char_child1.hiddenPotential))
    assert(deepEqual(m.households.hhld_main.socialLinks, baseline.households.hhld_main.socialLinks))
    assert(m.characters.char_child1.biologicalLineageId == baseline.characters.char_child1.biologicalLineageId)
end)

runTest("SMR-09 Input immutability on success and mid-chain failure", function()
    local env = makeValidV1Envelope()
    local snapshot = DeepCopyUtility.DeepCopy(env)
    local failingRegistry = {
        [1] = function(working)
            working.currentYear = 999
            working.legacies.leg_vale.ancestorArchive.char_anc1.fullName = "CORRUPTED"
            working.schemaVersion = 2
            return working
        end,
        [2] = function(_working)
            error("simulated step 2 failure")
        end,
    }
    local failRes = SaveMigrationRunner.MigrateWithRegistry(env, failingRegistry, 3, 1, makeV3Validator())
    assert(not failRes.success and failRes.status == "MigrationFailed")
    assert(failRes.envelope == nil and not failRes.wasMigrated and failRes.stepsApplied == 1)
    assert(hasIssueCode(failRes, "MigrationStepError"))
    assert(deepEqual(env, snapshot))
end)

runTest("SMR-10 Stepwise isolation prevents cross-step aliasing and mid-run registry mutation", function()
    local capturedFromStep1 = nil
    local env = makeValidV1Envelope()
    local registry
    registry = {
        [1] = function(working)
            working.schemaVersion = 2
            working.v2Tag = "initial"
            working.sharedSub = { marker = "original" }
            capturedFromStep1 = working
            -- Attempt to sabotage planned step 2 mid-migration.
            registry[2] = nil
            return working
        end,
        [2] = function(working)
            working.schemaVersion = 3
            working.v2Tag = "updated_in_step_2"
            working.sharedSub.marker = "mutated_in_step_2"
            working.v3Notes = { ok = true }
            return working
        end,
    }
    local res = SaveMigrationRunner.MigrateWithRegistry(env, registry, 3, 1, makeV3Validator())
    assert(res.success and res.status == "Migrated" and res.stepsApplied == 2)
    assert(capturedFromStep1.v2Tag == "initial")
    assert(capturedFromStep1.sharedSub.marker == "original")
    assert(res.envelope.v2Tag == "updated_in_step_2")
    assert(res.envelope.sharedSub.marker == "mutated_in_step_2")
end)

runTest("SMR-11 Determinism: repeated migrations produce deeply equivalent results and idempotent re-run", function()
    local envA = makeValidV1Envelope()
    local envB = makeValidV1Envelope()
    local resA = SaveMigrationRunner.MigrateWithRegistry(envA, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    local resB = SaveMigrationRunner.MigrateWithRegistry(envB, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(resA.success and resB.success)
    assert(deepEqual(resA.envelope, resB.envelope))

    local resRerun = SaveMigrationRunner.MigrateWithRegistry(resA.envelope, makeV1ToV3Registry(), 3, 1, makeV3Validator())
    assert(resRerun.success and resRerun.status == "AlreadyCurrent")
    assert(not resRerun.wasMigrated and resRerun.stepsApplied == 0)
    assert(deepEqual(resRerun.envelope, resA.envelope))
end)

runTest("SMR-12 Missing migration step aborts before executing any step", function()
    local step1Calls = 0
    local env = makeValidV1Envelope()
    local missingStep2 = {
        [1] = function(working)
            step1Calls += 1
            working.schemaVersion = 2
            return working
        end,
    }
    local r1 = SaveMigrationRunner.MigrateWithRegistry(env, missingStep2, 3, 1, makeV3Validator())
    assert(not r1.success and r1.status == "MissingMigrationStep")
    assert(r1.stepsApplied == 0 and r1.envelope == nil and step1Calls == 0)
    assert(hasIssueCode(r1, "MissingMigrationStep"))

    local nonFnStep2 = {
        [1] = function(working)
            step1Calls += 1
            working.schemaVersion = 2
            return working
        end,
        [2] = "not_a_function",
    }
    local r2 = SaveMigrationRunner.MigrateWithRegistry(env, nonFnStep2, 3, 1, makeV3Validator())
    assert(not r2.success and r2.status == "MissingMigrationStep")
    assert(r2.stepsApplied == 0 and r2.envelope == nil and step1Calls == 0)
end)

runTest("SMR-13 Bad step outputs fail closed (nil, primitive, unbumped, skipped, downgraded, non-integer)", function()
    local badOutputs = {
        { name = "nil", code = "InvalidMigrationOutput", fn = function() return nil end },
        { name = "number", code = "InvalidMigrationOutput", fn = function() return 42 end },
        { name = "string", code = "InvalidMigrationOutput", fn = function() return "bad" end },
        { name = "unbumped", code = "InvalidStepSchemaVersion", fn = function(e) return e end },
        { name = "skipped_1_to_3", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 3 return e end },
        { name = "downgraded", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 0 return e end },
        { name = "string_ver", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = "2" return e end },
        { name = "float_ver", code = "InvalidStepSchemaVersion", fn = function(e) e.schemaVersion = 2.5 return e end },
    }
    for _, case in badOutputs do
        local env = makeValidV1Envelope()
        local res = SaveMigrationRunner.MigrateWithRegistry(env, { [1] = case.fn }, 2, 1, nil)
        assert(not res.success and res.status == "MigrationFailed", case.name)
        assert(res.envelope == nil and not res.wasMigrated and res.stepsApplied == 0, case.name)
        assert(hasIssueCode(res, case.code), case.name)
    end
end)

runTest("SMR-14 Unsafe step outputs fail closed without invoking metamethods", function()
    local iterCalled = false
    local indexCalled = false
    local unsafeOutputs = {
        {
            name = "cycle",
            code = "CyclicTable",
            fn = function(e)
                e.schemaVersion = 2
                e.loop = e
                return e
            end,
        },
        {
            name = "metatable",
            code = "HasMetatable",
            fn = function()
                return setmetatable({ schemaVersion = 2 }, {
                    __iter = function()
                        iterCalled = true
                        return function() return nil end
                    end,
                    __index = function()
                        indexCalled = true
                        return 2
                    end,
                })
            end,
        },
        {
            name = "nan",
            code = "NonFiniteNumber",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = 0 / 0
                return e
            end,
        },
        {
            name = "utf8",
            code = "InvalidUtf8",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = "\255"
                return e
            end,
        },
        {
            name = "fn_val",
            code = "UnsupportedType",
            fn = function(e)
                e.schemaVersion = 2
                e.bad = function() end
                return e
            end,
        },
        {
            name = "depth_65",
            code = "MaxDepthExceeded",
            fn = function(e)
                e.schemaVersion = 2
                local cur = e
                for _ = 1, 65 do
                    local nxt = {}
                    cur.child = nxt
                    cur = nxt
                end
                return e
            end,
        },
    }
    for _, case in unsafeOutputs do
        local env = makeValidV1Envelope()
        local res = SaveMigrationRunner.MigrateWithRegistry(env, { [1] = case.fn }, 2, 1, nil)
        assert(not res.success and res.status == "MigrationFailed", case.name)
        assert(res.envelope == nil and hasIssueCode(res, case.code), case.name)
    end
    assert(not iterCalled and not indexCalled)
end)

runTest("SMR-15 Unknown or ambiguous historical fields fail safely rather than being discarded", function()
    -- Case A: Historical step fails closed when encountering an unknown historical field.
    local envWithUnknown = makeValidV1Envelope()
    envWithUnknown.mysteryLegacyField = { unmapped = true }
    local snapshot = DeepCopyUtility.DeepCopy(envWithUnknown)
    local strictStepRegistry = {
        [1] = function(working)
            if working.mysteryLegacyField ~= nil then
                error("Unknown historical field: mysteryLegacyField")
            end
            working.schemaVersion = 2
            return working
        end,
    }
    local rA = SaveMigrationRunner.MigrateWithRegistry(envWithUnknown, strictStepRegistry, 2, 1, nil)
    assert(not rA.success and rA.status == "MigrationFailed" and rA.envelope == nil)
    assert(hasIssueCode(rA, "MigrationStepError"))
    assert(deepEqual(envWithUnknown, snapshot))

    -- Case B: Production validator rejects an unknown field left on a current-schema envelope.
    local rB = SaveMigrationRunner.MigrateEnvelopeIfNeeded(envWithUnknown)
    assert(not rB.success and rB.status == "PostValidationFailed" and rB.envelope == nil)
    assert(hasIssueCode(rB, "UnexpectedKey"))
end)

runTest("SMR-16 Post-validation failure handling (invalid, empty issues, throw, malformed report)", function()
    local env1 = makeValidV1Envelope()
    local r1 = SaveMigrationRunner.MigrateWithRegistry(env1, { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = { { path = "envelope.x", code = "BadX", message = "x invalid" } } }
    end)
    assert(not r1.success and r1.status == "PostValidationFailed" and r1.envelope == nil)
    assert(not r1.wasMigrated and r1.stepsApplied == 1 and hasIssueCode(r1, "BadX"))

    local r2 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = {} }
    end)
    assert(not r2.success and r2.status == "PostValidationFailed" and r2.envelope == nil)
    assert(hasIssueCode(r2, "PostValidationFailed"))

    local r3 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        error("validator crashed")
    end)
    assert(not r3.success and r3.status == "PostValidationFailed" and r3.envelope == nil)
    assert(hasIssueCode(r3, "PostValidatorError"))

    local r4 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = true, issues = "not_an_array" }
    end)
    assert(not r4.success and r4.status == "PostValidationFailed" and r4.envelope == nil)
    assert(hasIssueCode(r4, "InvalidPostValidatorReport"))

    local r5 = SaveMigrationRunner.MigrateWithRegistry(makeValidV1Envelope(), { [1] = function(e) e.schemaVersion = 2 return e end }, 2, 1, function()
        return { isValid = false, issues = { [1] = { path = "a", code = "b", message = "c" }, [3] = { path = "d", code = "e", message = "f" } } }
    end)
    assert(not r5.success and r5.status == "PostValidationFailed" and r5.envelope == nil)
    assert(hasIssueCode(r5, "InvalidPostValidatorReport"))
end)

runTest("SMR-17 Unsafe raw inputs fail closed with zero migration steps and zero metamethod calls", function()
    local stepCalls = 0
    local registry = {
        [1] = function(e)
            stepCalls += 1
            e.schemaVersion = 2
            return e
        end,
    }

    local cyc = { schemaVersion = 1 }
    cyc.self = cyc
    local rCyc = SaveMigrationRunner.MigrateWithRegistry(cyc, registry, 2, 1, nil)
    assert(not rCyc.success and rCyc.status == "CorruptData" and hasIssueCode(rCyc, "CyclicTable"))

    local iterCalled = false
    local indexCalled = false
    local mtEnv = setmetatable({ schemaVersion = 1 }, {
        __iter = function()
            iterCalled = true
            return function() return nil end
        end,
        __index = function()
            indexCalled = true
            return 1
        end,
    })
    local rMt = SaveMigrationRunner.MigrateWithRegistry(mtEnv, registry, 2, 1, nil)
    assert(not rMt.success and rMt.status == "CorruptData" and hasIssueCode(rMt, "HasMetatable"))
    assert(not iterCalled and not indexCalled)

    local deep = { schemaVersion = 1 }
    local cur = deep
    for _ = 1, 500 do
        local nxt = {}
        cur.next = nxt
        cur = nxt
    end
    local rDeep = SaveMigrationRunner.MigrateWithRegistry(deep, registry, 2, 1, nil)
    assert(not rDeep.success and rDeep.status == "CorruptData" and hasIssueCode(rDeep, "MaxDepthExceeded"))

    local nanEnv = { schemaVersion = 1, x = 0 / 0 }
    local rNan = SaveMigrationRunner.MigrateWithRegistry(nanEnv, registry, 2, 1, nil)
    assert(not rNan.success and rNan.status == "CorruptData" and hasIssueCode(rNan, "NonFiniteNumber"))

    local utf8Env = { schemaVersion = 1, x = "\255" }
    local rUtf8 = SaveMigrationRunner.MigrateWithRegistry(utf8Env, registry, 2, 1, nil)
    assert(not rUtf8.success and rUtf8.status == "CorruptData" and hasIssueCode(rUtf8, "InvalidUtf8"))

    assert(stepCalls == 0)
end)

runTest("SMR-18 Invalid config, registry, or postValidator arguments throw clear errors", function()
    local env = makeValidV1Envelope()
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 0, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 1.5, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 0 / 0, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 9007199254740992, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 1, 2, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, "bad_reg", 2, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, setmetatable({}, {}), 2, 1, nil))
    assert(not pcall(SaveMigrationRunner.MigrateWithRegistry, env, {}, 2, 1, "bad_validator"))
end)

runTest("SMR-19 Custom minSupported/current bounds classify v1 unsupported, v4 future, v2->v3 migrated", function()
    local reg = {
        [2] = function(e)
            e.schemaVersion = 3
            return e
        end,
    }
    local v1 = { schemaVersion = 1 }
    local r1 = SaveMigrationRunner.MigrateWithRegistry(v1, reg, 3, 2, nil)
    assert(not r1.success and r1.status == "UnsupportedSchemaVersion" and r1.sourceVersion == 1)

    local v4 = { schemaVersion = 4 }
    local r4 = SaveMigrationRunner.MigrateWithRegistry(v4, reg, 3, 2, nil)
    assert(not r4.success and r4.status == "FutureSchemaVersion" and r4.sourceVersion == 4)

    local v2 = { schemaVersion = 2, kept = "yes" }
    local r2 = SaveMigrationRunner.MigrateWithRegistry(v2, reg, 3, 2, nil)
    assert(r2.success and r2.status == "Migrated" and r2.stepsApplied == 1 and r2.envelope.kept == "yes")

    local v3 = { schemaVersion = 3, kept = "yes" }
    local r3 = SaveMigrationRunner.MigrateWithRegistry(v3, reg, 3, 2, nil)
    assert(r3.success and r3.status == "AlreadyCurrent" and r3.stepsApplied == 0)
end)

runTest("SMR-20 Frozen registry and frozen rawEnvelope succeed without mutation", function()
    local frozenEnv = DeepCopyUtility.DeepFreeze(makeValidV1Envelope())
    local frozenReg = table.freeze(makeV1ToV3Registry())
    local rCurrent = SaveMigrationRunner.MigrateEnvelopeIfNeeded(frozenEnv)
    assert(rCurrent.success and rCurrent.status == "AlreadyCurrent")

    local rMig = SaveMigrationRunner.MigrateWithRegistry(frozenEnv, frozenReg, 3, 1, makeV3Validator())
    assert(rMig.success and rMig.status == "Migrated" and rMig.stepsApplied == 2)
    assert(not table.isfrozen(rMig.envelope))
end)

print(string.format("SUMMARY: %d passed, %d failed", passed, failed))
if failed > 0 then
    error("Stage 3B behavioral tests failed: " .. tostring(failed))
end
'@

[void]$sb.AppendLine($tests)
[System.IO.File]::WriteAllText($bundlePath, $sb.ToString(), [System.Text.UTF8Encoding]::new($false))
Write-Output "Bundled tests to $bundlePath"
