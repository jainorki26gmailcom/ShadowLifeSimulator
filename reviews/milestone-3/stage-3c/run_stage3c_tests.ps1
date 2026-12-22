param(
    [string]$RepoRoot,
    [string]$OutputBundlePath,
    [switch]$BundleOnly
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $candidateFromScript = $null
    if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
        $resolved = Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..\..\..") -ErrorAction SilentlyContinue
        if ($null -ne $resolved -and (Test-Path -LiteralPath (Join-Path $resolved.Path "default.project.json"))) {
            $candidateFromScript = $resolved.Path
        }
    }
    if ($null -ne $candidateFromScript) {
        $RepoRoot = $candidateFromScript
    } elseif (Test-Path -LiteralPath (Join-Path (Get-Location).Path "default.project.json")) {
        $RepoRoot = (Get-Location).Path
    } else {
        throw "Could not determine repository root. Pass -RepoRoot pointing to ShadowLifeSimulator."
    }
}

$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$scratchDir = Join-Path ([System.IO.Path]::GetTempPath()) ("ShadowLifeSimulator_Stage3C_" + [System.Guid]::NewGuid().ToString("N"))
$tempBundlePath = Join-Path $scratchDir "stage3c_bundle.luau"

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
    @{ Id = "ServerScriptService.Database.MockDataStoreAdapter"; Path = "src/ServerScriptService/Database/MockDataStoreAdapter.luau" },
    @{ Id = "ServerScriptService.Database.SaveSerializer"; Path = "src/ServerScriptService/Database/SaveSerializer.luau" },
    @{ Id = "ServerScriptService.Database.ServerSaveValidator"; Path = "src/ServerScriptService/Database/ServerSaveValidator.luau" },
    @{ Id = "ServerScriptService.Database.SaveMigrationRunner"; Path = "src/ServerScriptService/Database/SaveMigrationRunner.luau" },
    @{ Id = "ServerScriptService.Database.SessionLockProtocol"; Path = "src/ServerScriptService/Database/SessionLockProtocol.luau" }
)

$sb = [System.Text.StringBuilder]::new()

$preamble = @'
-- Generated scratch test bundle executing verbatim source files from src/.
local __modules = {}

local function makeEnumItem(enumType, name, value)
    return {
        Name = name,
        Value = value,
        EnumType = enumType,
    }
end

local Enum = {
    DataStoreRequestType = {},
}
Enum.DataStoreRequestType.StandardRead = makeEnumItem("DataStoreRequestType", "StandardRead", 0)
Enum.DataStoreRequestType.StandardWrite = makeEnumItem("DataStoreRequestType", "StandardWrite", 1)

local __origTypeof = typeof
local function typeof(v)
    if __origTypeof(v) == "table" and getmetatable(v) == nil and v.EnumType == "DataStoreRequestType" then
        return "EnumItem"
    end
    return __origTypeof(v)
end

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

local function createModuleGraph(schemaOverrides)
    local cache = {}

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

    local nodesById = {}
    nodesById["ReplicatedStorage.Shared.Constants.SchemaConstants"] = addChild(constants, constantsChildren, "SchemaConstants", makeNode("ReplicatedStorage.Shared.Constants.SchemaConstants", constants, {}))
    nodesById["ReplicatedStorage.Shared.Constants.CharacterConstants"] = addChild(constants, constantsChildren, "CharacterConstants", makeNode("ReplicatedStorage.Shared.Constants.CharacterConstants", constants, {}))
    nodesById["ReplicatedStorage.Shared.Constants.SupernaturalConstants"] = addChild(constants, constantsChildren, "SupernaturalConstants", makeNode("ReplicatedStorage.Shared.Constants.SupernaturalConstants", constants, {}))
    nodesById["ReplicatedStorage.Shared.Types.CommonTypes"] = addChild(types, typesChildren, "CommonTypes", makeNode("ReplicatedStorage.Shared.Types.CommonTypes", types, {}))
    nodesById["ReplicatedStorage.Shared.Types.CharacterTypes"] = addChild(types, typesChildren, "CharacterTypes", makeNode("ReplicatedStorage.Shared.Types.CharacterTypes", types, {}))
    nodesById["ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes"] = addChild(types, typesChildren, "FamilyAndChronicleTypes", makeNode("ReplicatedStorage.Shared.Types.FamilyAndChronicleTypes", types, {}))
    nodesById["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"] = addChild(utilities, utilitiesChildren, "DeepCopyUtility", makeNode("ReplicatedStorage.Shared.Utilities.DeepCopyUtility", utilities, {}))
    nodesById["ReplicatedStorage.Shared.Utilities.IdUtility"] = addChild(utilities, utilitiesChildren, "IdUtility", makeNode("ReplicatedStorage.Shared.Utilities.IdUtility", utilities, {}))
    nodesById["ReplicatedStorage.Shared.Utilities.ValidationUtility"] = addChild(utilities, utilitiesChildren, "ValidationUtility", makeNode("ReplicatedStorage.Shared.Utilities.ValidationUtility", utilities, {}))
    nodesById["ServerScriptService.Types.ServerCharacterTypes"] = addChild(sssTypes, sssTypesChildren, "ServerCharacterTypes", makeNode("ServerScriptService.Types.ServerCharacterTypes", sssTypes, {}))
    nodesById["ServerScriptService.Types.PersistenceTypes"] = addChild(sssTypes, sssTypesChildren, "PersistenceTypes", makeNode("ServerScriptService.Types.PersistenceTypes", sssTypes, {}))
    nodesById["ServerScriptService.Database.PersistenceConfig"] = addChild(sssDb, sssDbChildren, "PersistenceConfig", makeNode("ServerScriptService.Database.PersistenceConfig", sssDb, {}))
    nodesById["ServerScriptService.Database.StorageKeyUtility"] = addChild(sssDb, sssDbChildren, "StorageKeyUtility", makeNode("ServerScriptService.Database.StorageKeyUtility", sssDb, {}))
    nodesById["ServerScriptService.Database.MockDataStoreAdapter"] = addChild(sssDb, sssDbChildren, "MockDataStoreAdapter", makeNode("ServerScriptService.Database.MockDataStoreAdapter", sssDb, {}))
    nodesById["ServerScriptService.Database.SaveSerializer"] = addChild(sssDb, sssDbChildren, "SaveSerializer", makeNode("ServerScriptService.Database.SaveSerializer", sssDb, {}))
    nodesById["ServerScriptService.Database.ServerSaveValidator"] = addChild(sssDb, sssDbChildren, "ServerSaveValidator", makeNode("ServerScriptService.Database.ServerSaveValidator", sssDb, {}))
    nodesById["ServerScriptService.Database.SaveMigrationRunner"] = addChild(sssDb, sssDbChildren, "SaveMigrationRunner", makeNode("ServerScriptService.Database.SaveMigrationRunner", sssDb, {}))
    nodesById["ServerScriptService.Database.SessionLockProtocol"] = addChild(sssDb, sssDbChildren, "SessionLockProtocol", makeNode("ServerScriptService.Database.SessionLockProtocol", sssDb, {}))

    local httpServiceStub = {
        JSONEncode = function(_self, _value)
            error("Live HttpService:JSONEncode unavailable in standalone Luau CLI")
        end,
    }

    local gameObj = {
        GetService = function(_self, serviceName)
            if serviceName == "ReplicatedStorage" then
                return rep
            elseif serviceName == "HttpService" then
                return httpServiceStub
            end
            error("Unexpected service: " .. tostring(serviceName))
        end,
    }

    local function req(node)
        local id = node._fullName
        if cache[id] ~= nil then
            return cache[id]
        end
        local loader = __modules[id]
        assert(loader ~= nil, "No loader for " .. tostring(id))
        local result = loader(node, req, gameObj)
        if id == "ReplicatedStorage.Shared.Constants.SchemaConstants" and schemaOverrides ~= nil then
            local overridden = {}
            for k, v in result do
                overridden[k] = v
            end
            for k, v in schemaOverrides do
                overridden[k] = v
            end
            result = table.freeze(overridden)
        end
        cache[id] = result
        return result
    end

    return {
        nodes = nodesById,
        require = req,
    }
end

'@

[void]$sb.AppendLine($preamble)

foreach ($m in $modules) {
    $relPath = $m.Path -replace '/', [System.IO.Path]::DirectorySeparatorChar
    $fullPath = Join-Path $RepoRoot $relPath
    if (-not (Test-Path -LiteralPath $fullPath)) {
        throw "Missing required module file: $fullPath"
    }
    $content = [System.IO.File]::ReadAllText($fullPath, $utf8NoBom)
    [void]$sb.AppendLine("__modules[`"$($m.Id)`"] = function(script, require, game)")
    [void]$sb.AppendLine($content)
    [void]$sb.AppendLine("end")
    [void]$sb.AppendLine("")
}

$tests = @'
local g1 = createModuleGraph(nil)
local PersistenceConfig = g1.require(g1.nodes["ServerScriptService.Database.PersistenceConfig"])
local StorageKeyUtility = g1.require(g1.nodes["ServerScriptService.Database.StorageKeyUtility"])
local MockDataStoreAdapter = g1.require(g1.nodes["ServerScriptService.Database.MockDataStoreAdapter"])
local ServerSaveValidator = g1.require(g1.nodes["ServerScriptService.Database.ServerSaveValidator"])
local SessionLockProtocol = g1.require(g1.nodes["ServerScriptService.Database.SessionLockProtocol"])
local DeepCopyUtility = g1.require(g1.nodes["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"])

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

local function makeValidEnvelope(schemaVersion, yearOverride)
    return {
        schemaVersion = schemaVersion or 1,
        currentYear = yearOverride or 25,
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

local function makeUninitializedRecord(ownerUserId, rev, opId, nowUnix, lockSpec)
    return {
        recordState = "Uninitialized",
        meta = {
            ownerUserId = ownerUserId,
            createdAtUnix = nowUnix,
            updatedAtUnix = nowUnix,
            saveRevision = rev,
            lastWriteOpId = opId,
            lastSavedPlaceVersion = 1,
        },
        sessionLock = lockSpec,
        integrityCounters = nil,
        envelope = nil,
    }
end

local function makeActiveRecord(ownerUserId, rev, opId, nowUnix, lockSpec, envOverride)
    local env = envOverride or makeValidEnvelope(1, 25)
    return {
        recordState = "Active",
        meta = {
            ownerUserId = ownerUserId,
            createdAtUnix = nowUnix,
            updatedAtUnix = nowUnix,
            saveRevision = rev,
            lastWriteOpId = opId,
            lastSavedPlaceVersion = 1,
        },
        sessionLock = lockSpec,
        integrityCounters = ServerSaveValidator.ComputeIntegrityCounters(env),
        envelope = env,
    }
end

local function makeLock(sessionId, serverJobId, acquired, heartbeat, expires)
    return {
        sessionId = sessionId,
        serverJobId = serverJobId,
        acquiredAtUnix = acquired,
        heartbeatAtUnix = heartbeat,
        expiresAtUnix = expires,
    }
end

local function invokeNonYielding(fn, existing)
    local co = coroutine.create(function()
        return fn(existing, nil)
    end)
    local ok, result = coroutine.resume(co)
    assert(ok, "Transform threw: " .. tostring(result))
    assert(coroutine.status(co) == "dead", "Transform yielded!")
    return result
end

-- === Sanity check config constant ===
local OWNER = 12345
local KEY = StorageKeyUtility.BuildPlayerKey(OWNER)
local T0 = 1700000000
assert(PersistenceConfig.MAX_CLOCK_SKEW_SECONDS == 30)
assert(PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS == 240)

-- === Layer A: Direct Transform Tests (SLP-D01 .. SLP-D10) ===

runTest("SLP-D01 All 5 builders are repeat-safe, deterministic, pure, non-mutating, and non-yielding", function()
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local cases = {
        {
            name = "AcquireOrInit",
            fn = SessionLockProtocol.BuildAcquireOrInitTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_acq", nowUnix = T0, placeVersion = 1,
            }),
            existing = nil,
        },
        {
            name = "InitialCommit",
            fn = SessionLockProtocol.BuildInitialCommitTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_init", nowUnix = T0 + 10, placeVersion = 1,
                expectedBaseRevision = 1, preparedEnvelope = env, preparedIntegrityCounters = counters,
            }),
            existing = makeUninitializedRecord(OWNER, 1, "op_acq", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300)),
        },
        {
            name = "Save",
            fn = SessionLockProtocol.BuildSaveTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_save", nowUnix = T0 + 20, placeVersion = 2,
                expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
            }),
            existing = makeActiveRecord(OWNER, 2, "op_init", T0 + 10, makeLock("sess_A", "job_A", T0, T0 + 10, T0 + 310)),
        },
        {
            name = "Renew",
            fn = SessionLockProtocol.BuildRenewTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_renew", nowUnix = T0 + 90, placeVersion = 2, expectedBaseRevision = 3,
            }),
            existing = makeActiveRecord(OWNER, 3, "op_save", T0 + 20, makeLock("sess_A", "job_A", T0, T0 + 20, T0 + 320)),
        },
        {
            name = "ReleaseLockOnly",
            fn = SessionLockProtocol.BuildReleaseTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_rel_lock", nowUnix = T0 + 100, placeVersion = 2, expectedBaseRevision = 4,
            }),
            existing = makeActiveRecord(OWNER, 4, "op_renew", T0 + 90, makeLock("sess_A", "job_A", T0, T0 + 90, T0 + 390)),
        },
        {
            name = "ReleaseWithEnvelope",
            fn = SessionLockProtocol.BuildReleaseTransform({
                ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
                opId = "op_rel_env", nowUnix = T0 + 100, placeVersion = 2,
                expectedBaseRevision = 4, preparedEnvelope = env, preparedIntegrityCounters = counters,
            }),
            existing = makeActiveRecord(OWNER, 4, "op_renew", T0 + 90, makeLock("sess_A", "job_A", T0, T0 + 90, T0 + 390)),
        },
    }

    for _, c in cases do
        local existingSnap = if c.existing ~= nil then DeepCopyUtility.DeepCopy(c.existing) else nil
        local out1 = invokeNonYielding(c.fn, c.existing)
        local out2 = invokeNonYielding(c.fn, c.existing)
        local out3 = invokeNonYielding(c.fn, c.existing)
        assert(out1 ~= nil, c.name .. " returned nil")
        assert(deepEqual(out1, out2) and deepEqual(out2, out3), c.name .. " non-deterministic")
        assert(deepEqual(c.existing, existingSnap), c.name .. " mutated existing")
        assert(ServerSaveValidator.ValidateRecordHeader(out1, OWNER).isValid, c.name .. " header invalid")
    end
end)

runTest("SLP-D02 Builder parameter and prepared-data immutability across all 5 builders", function()
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)

    local acqParams = { ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_acq", nowUnix = T0, placeVersion = 1 }
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform(acqParams)
    acqParams.sessionId = "MUTATED"
    acqParams.nowUnix = T0 + 999
    local acqOut = invokeNonYielding(acqFn, nil)
    assert(acqOut.sessionLock.sessionId == "sess_A" and acqOut.meta.createdAtUnix == T0)

    local initParams = {
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_init", nowUnix = T0 + 5, placeVersion = 1,
        expectedBaseRevision = 1, preparedEnvelope = env, preparedIntegrityCounters = counters,
    }
    local initFn = SessionLockProtocol.BuildInitialCommitTransform(initParams)
    env.currentYear = 999
    counters.activeCharacterCount = 999
    local uninitRec = makeUninitializedRecord(OWNER, 1, "op_acq", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300))
    local initOut1 = invokeNonYielding(initFn, uninitRec)
    assert(initOut1.envelope.currentYear == 25 and initOut1.integrityCounters.activeCharacterCount == 1)
    initOut1.envelope.currentYear = 777
    local initOut2 = invokeNonYielding(initFn, uninitRec)
    assert(initOut2.envelope.currentYear == 25)

    local env2 = makeValidEnvelope(1, 30)
    local c2 = ServerSaveValidator.ComputeIntegrityCounters(env2)
    local saveParams = {
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_save", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env2, preparedIntegrityCounters = c2,
    }
    local saveFn = SessionLockProtocol.BuildSaveTransform(saveParams)
    env2.currentYear = 888
    local activeRec = makeActiveRecord(OWNER, 2, "op_init", T0 + 5, makeLock("sess_A", "job_A", T0, T0 + 5, T0 + 305))
    local saveOut1 = invokeNonYielding(saveFn, activeRec)
    assert(saveOut1.envelope.currentYear == 30)
    saveOut1.envelope.currentYear = 666
    local saveOut2 = invokeNonYielding(saveFn, activeRec)
    assert(saveOut2.envelope.currentYear == 30)

    local renewParams = { ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_renew", nowUnix = T0 + 90, placeVersion = 2, expectedBaseRevision = 2 }
    local renewFn = SessionLockProtocol.BuildRenewTransform(renewParams)
    renewParams.placeVersion = 999
    renewParams.nowUnix = T0 + 500
    local renewOut = invokeNonYielding(renewFn, activeRec)
    assert(renewOut.meta.lastSavedPlaceVersion == 2 and renewOut.sessionLock.heartbeatAtUnix == T0 + 90)

    local env3 = makeValidEnvelope(1, 40)
    local c3 = ServerSaveValidator.ComputeIntegrityCounters(env3)
    local relParams = {
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_rel", nowUnix = T0 + 100, placeVersion = 3,
        expectedBaseRevision = 2, preparedEnvelope = env3, preparedIntegrityCounters = c3,
    }
    local relFn = SessionLockProtocol.BuildReleaseTransform(relParams)
    env3.currentYear = 1234
    local relOut1 = invokeNonYielding(relFn, activeRec)
    assert(relOut1.envelope.currentYear == 40)
    relOut1.envelope.currentYear = 5678
    local relOut2 = invokeNonYielding(relFn, activeRec)
    assert(relOut2.envelope.currentYear == 40)
end)

runTest("SLP-D03 Existing envelope preserved verbatim by reference (depth-500 and cyclic)", function()
    local deepEnv = { schemaVersion = 1 }
    local cur = deepEnv
    for _ = 1, 500 do
        local nxt = {}
        cur.child = nxt
        cur = nxt
    end
    local deepRec = {
        recordState = "Active",
        meta = { ownerUserId = OWNER, createdAtUnix = T0, updatedAtUnix = T0, saveRevision = 2, lastWriteOpId = "op_prev", lastSavedPlaceVersion = 1 },
        sessionLock = nil,
        integrityCounters = { activeCharacterCount = 0, householdCount = 0, legacyCount = 0, archivedAncestorCount = 0 },
        envelope = deepEnv,
    }

    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_acq", nowUnix = T0 + 10, placeVersion = 1,
    })
    local acqOut = invokeNonYielding(acqFn, deepRec)
    assert(acqOut ~= nil and acqOut.envelope == deepEnv)

    local cycEnv = { schemaVersion = 1 }
    cycEnv.selfRef = cycEnv
    local cycRec = {
        recordState = "Active",
        meta = { ownerUserId = OWNER, createdAtUnix = T0, updatedAtUnix = T0, saveRevision = 3, lastWriteOpId = "op_prev", lastSavedPlaceVersion = 1 },
        sessionLock = makeLock("sess_A", "job_A", T0, T0, T0 + 300),
        integrityCounters = { activeCharacterCount = 0, householdCount = 0, legacyCount = 0, archivedAncestorCount = 0 },
        envelope = cycEnv,
    }

    local renewFn = SessionLockProtocol.BuildRenewTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_renew", nowUnix = T0 + 90, placeVersion = 1, expectedBaseRevision = 3,
    })
    local renewOut = invokeNonYielding(renewFn, cycRec)
    assert(renewOut ~= nil and renewOut.envelope == cycEnv)

    local relFn = SessionLockProtocol.BuildReleaseTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_rel", nowUnix = T0 + 100, placeVersion = 1, expectedBaseRevision = 3,
    })
    local relOut = invokeNonYielding(relFn, cycRec)
    assert(relOut ~= nil and relOut.envelope == cycEnv and relOut.sessionLock == nil)
end)

runTest("SLP-D04 Builder validation matrix rejects malformed params, specs, and Option A envelopes", function()
    local validEnv = makeValidEnvelope(1, 25)
    local validCounters = ServerSaveValidator.ComputeIntegrityCounters(validEnv)

    local function base(overrides)
        local p = {
            ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A",
            opId = "op_1", nowUnix = T0, placeVersion = 0,
        }
        if overrides ~= nil then
            for k, v in overrides do p[k] = v end
        end
        return p
    end

    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, "not_table"))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, setmetatable(base(), {})))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ ownerUserId = 0 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ ownerUserId = 9007199254740992 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ sessionId = "" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ sessionId = string.rep("s", 129) })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ sessionId = "\255" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ serverJobId = "" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ serverJobId = string.rep("j", 129) })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ serverJobId = "\255" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ opId = "" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ opId = string.rep("o", 129) })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ opId = "\255" })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ nowUnix = -1 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ nowUnix = 0 / 0 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ nowUnix = math.huge })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ nowUnix = SessionLockProtocol.MAX_SAFE_TIMESTAMP_UNIX + 1 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ placeVersion = -1 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ placeVersion = 1.5 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ leaseSeconds = 0 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ leaseSeconds = -5 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ leaseSeconds = 86401 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ leaseSeconds = 0 / 0 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ clockSkewAllowanceSeconds = -1 })))
    assert(not pcall(SessionLockProtocol.BuildAcquireOrInitTransform, base({ clockSkewAllowanceSeconds = 301 })))

    -- expectedBaseRevision boundaries
    assert(not pcall(SessionLockProtocol.BuildRenewTransform, base({ expectedBaseRevision = 0 })))
    assert(not pcall(SessionLockProtocol.BuildRenewTransform, base({ expectedBaseRevision = StorageKeyUtility.MAX_SAFE_INTEGER })))

    -- Mismatched counters and invalid Option A envelope
    local badCounters = DeepCopyUtility.DeepCopy(validCounters)
    badCounters.archivedAncestorCount = 99
    assert(not pcall(SessionLockProtocol.BuildSaveTransform, base({
        expectedBaseRevision = 1, preparedEnvelope = validEnv, preparedIntegrityCounters = badCounters,
    })))
    local badEnv = DeepCopyUtility.DeepCopy(validEnv)
    badEnv.characters.char_child1.effectiveAttributes = makeBaseAttributes(10)
    assert(not pcall(SessionLockProtocol.BuildSaveTransform, base({
        expectedBaseRevision = 1, preparedEnvelope = badEnv, preparedIntegrityCounters = validCounters,
    })))
    local badSkillEnv = DeepCopyUtility.DeepCopy(validEnv)
    badSkillEnv.characters.char_child1.skills.skl_sword.progressToNextLevel = 1
    assert(not pcall(SessionLockProtocol.BuildInitialCommitTransform, base({
        expectedBaseRevision = 1, preparedEnvelope = badSkillEnv, preparedIntegrityCounters = validCounters,
    })))

    -- Half-supplied Release envelope/counters
    assert(not pcall(SessionLockProtocol.BuildReleaseTransform, base({
        expectedBaseRevision = 1, preparedEnvelope = validEnv,
    })))
    assert(not pcall(SessionLockProtocol.BuildReleaseTransform, base({
        expectedBaseRevision = 1, preparedIntegrityCounters = validCounters,
    })))

    -- Classifier spec validation
    assert(not pcall(SessionLockProtocol.ClassifyPersistedStateForOp, setmetatable({ opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "s", opId = "o", nowUnix = T0 }, {}), nil))
    assert(not pcall(SessionLockProtocol.ClassifyPersistedStateForOp, { opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "s", opId = "o", nowUnix = T0, expectedBaseRevision = 1 }, nil))
    assert(not pcall(SessionLockProtocol.ClassifyPersistedStateForOp, { opKind = "BadKind", ownerUserId = OWNER, sessionId = "s", opId = "o", nowUnix = T0 }, nil))
end)

runTest("SLP-D05 Overflow-proof skew guard (1e308), exact +29/+30 boundary, and MAX_SAFE_INTEGER rev guard", function()
    local hugeExpires = makeActiveRecord(OWNER, 2, "op_old", T0, makeLock("sess_A", "job_A", T0, T0, 1e308))
    local acqHuge = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_b", nowUnix = T0 + 500, placeVersion = 1,
    })
    assert(invokeNonYielding(acqHuge, hugeExpires) == nil)
    local clsHuge = SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_b", nowUnix = T0 + 500,
    }, hugeExpires)
    assert(clsHuge.state == "LockedByOtherServer")

    local expRec = makeActiveRecord(OWNER, 2, "op_old", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300))
    local acq29 = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_b", nowUnix = T0 + 329, placeVersion = 1,
    })
    assert(invokeNonYielding(acq29, expRec) == nil)
    local acq30 = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_b", nowUnix = T0 + 330, placeVersion = 1,
    })
    local tookOver = invokeNonYielding(acq30, expRec)
    assert(tookOver ~= nil and tookOver.sessionLock.sessionId == "sess_B" and tookOver.meta.saveRevision == 3)

    -- MAX_SAFE_INTEGER saveRevision guard on AcquireOrInit and active ops
    local maxRevRec = makeActiveRecord(
        OWNER, StorageKeyUtility.MAX_SAFE_INTEGER, "op_old", T0,
        makeLock("sess_A", "job_A", T0, T0, T0 + 300)
    )
    local acqMax = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_b", nowUnix = T0 + 400, placeVersion = 1,
    })
    assert(invokeNonYielding(acqMax, maxRevRec) == nil)
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local saveMax = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_s", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = SessionLockProtocol.MAX_SAFE_REVISION, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    assert(invokeNonYielding(saveMax, maxRevRec) == nil)
    local renewMax = SessionLockProtocol.BuildRenewTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_r", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = SessionLockProtocol.MAX_SAFE_REVISION,
    })
    assert(invokeNonYielding(renewMax, maxRevRec) == nil)
    local relMax = SessionLockProtocol.BuildReleaseTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_l", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = SessionLockProtocol.MAX_SAFE_REVISION,
    })
    assert(invokeNonYielding(relMax, maxRevRec) == nil)
    local maxUninit = makeUninitializedRecord(OWNER, StorageKeyUtility.MAX_SAFE_INTEGER, "op_old", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300))
    local initMax = SessionLockProtocol.BuildInitialCommitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_i", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = SessionLockProtocol.MAX_SAFE_REVISION, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    assert(invokeNonYielding(initMax, maxUninit) == nil)
end)

runTest("SLP-D06 Complete (recordState, schemaStatus, opKind) refusal matrix", function()
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local lock = makeLock("sess_A", "job_A", T0, T0, T0 + 300)

    local active = makeActiveRecord(OWNER, 2, "op_prev", T0, lock)
    local uninit = makeUninitializedRecord(OWNER, 2, "op_prev", T0, lock)
    local future = makeActiveRecord(OWNER, 2, "op_prev", T0, lock, makeValidEnvelope(2, 25))
    local unsupported = makeActiveRecord(OWNER, 2, "op_prev", T0, lock, makeValidEnvelope(0, 25))
    local corruptEnv = {
        recordState = "Active",
        meta = { ownerUserId = OWNER, createdAtUnix = T0, updatedAtUnix = T0, saveRevision = 2, lastWriteOpId = "op_prev", lastSavedPlaceVersion = 1 },
        sessionLock = lock,
        integrityCounters = counters,
        envelope = { schemaVersion = "bad" },
    }

    local initFn = SessionLockProtocol.BuildInitialCommitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_i", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local saveFn = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_s", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local renewFn = SessionLockProtocol.BuildRenewTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_r", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2,
    })
    local relEnvFn = SessionLockProtocol.BuildReleaseTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_le", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local relLockFn = SessionLockProtocol.BuildReleaseTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_ll", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2,
    })
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_a", nowUnix = T0 + 400, placeVersion = 1,
    })

    assert(invokeNonYielding(initFn, active) == nil)
    assert(invokeNonYielding(saveFn, uninit) == nil)
    assert(invokeNonYielding(relEnvFn, uninit) == nil)

    for _, badRec in { future, unsupported, corruptEnv } do
        assert(invokeNonYielding(acqFn, badRec) == nil)
        assert(invokeNonYielding(initFn, badRec) == nil)
        assert(invokeNonYielding(saveFn, badRec) == nil)
        assert(invokeNonYielding(renewFn, badRec) == nil)
        assert(invokeNonYielding(relEnvFn, badRec) == nil)
        assert(invokeNonYielding(relLockFn, badRec) == nil)
    end
end)

runTest("SLP-D07 Backward NTP clock skew (-10s) preserves valid monotonic header invariants", function()
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local lock = makeLock("sess_A", "job_A", T0, T0 + 50, T0 + 350)
    local active = makeActiveRecord(OWNER, 2, "op_prev", T0 + 50, lock)
    local uninit = makeUninitializedRecord(OWNER, 2, "op_prev", T0 + 50, lock)

    local renewFn = SessionLockProtocol.BuildRenewTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_r", nowUnix = T0 + 40, placeVersion = 1, expectedBaseRevision = 2,
    })
    local rOut = invokeNonYielding(renewFn, active)
    assert(ServerSaveValidator.ValidateRecordHeader(rOut, OWNER).isValid)
    assert(rOut.sessionLock.heartbeatAtUnix == T0 + 50 and rOut.sessionLock.expiresAtUnix == T0 + 350)

    local initFn = SessionLockProtocol.BuildInitialCommitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_i", nowUnix = T0 + 40, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    assert(ServerSaveValidator.ValidateRecordHeader(invokeNonYielding(initFn, uninit), OWNER).isValid)

    local saveFn = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_s", nowUnix = T0 + 40, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    assert(ServerSaveValidator.ValidateRecordHeader(invokeNonYielding(saveFn, active), OWNER).isValid)
end)

runTest("SLP-D08 Acquire existing valid Active record with sessionLock == nil preserves envelope ref", function()
    local existingEnv = makeValidEnvelope(1, 25)
    local unlocked = makeActiveRecord(OWNER, 3, "op_rel_prev", T0, nil, existingEnv)
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_new", serverJobId = "job_new", opId = "op_acq_3", nowUnix = T0 + 50, placeVersion = 2,
    })
    local out = invokeNonYielding(acqFn, unlocked)
    assert(out ~= nil and out.recordState == "Active" and out.meta.saveRevision == 4)
    assert(out.sessionLock ~= nil and out.sessionLock.sessionId == "sess_new")
    assert(out.envelope == existingEnv)
    assert(ServerSaveValidator.ValidateRecordHeader(out, OWNER).isValid)
end)

runTest("SLP-D09 Acquire expired Uninitialized record owned by another session then InitialCommit", function()
    local foreignExpired = makeUninitializedRecord(OWNER, 2, "op_prev", T0, makeLock("sess_old", "job_old", T0, T0, T0 + 300))
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_new", serverJobId = "job_new", opId = "op_takeover", nowUnix = T0 + 330, placeVersion = 2,
    })
    local acquired = invokeNonYielding(acqFn, foreignExpired)
    assert(acquired ~= nil and acquired.recordState == "Uninitialized" and acquired.meta.saveRevision == 3)
    assert(acquired.envelope == nil and acquired.integrityCounters == nil)
    assert(acquired.sessionLock.sessionId == "sess_new")

    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local initFn = SessionLockProtocol.BuildInitialCommitTransform({
        ownerUserId = OWNER, sessionId = "sess_new", serverJobId = "job_new", opId = "op_init_new", nowUnix = T0 + 335, placeVersion = 2,
        expectedBaseRevision = 3, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local activated = invokeNonYielding(initFn, acquired)
    assert(activated ~= nil and activated.recordState == "Active" and activated.meta.saveRevision == 4)
    assert(activated.sessionLock.sessionId == "sess_new")
end)

runTest("SLP-D10 Unexpired foreign Uninitialized record returns nil and classifies LockedByOtherServer", function()
    local foreignActive = makeUninitializedRecord(OWNER, 2, "op_prev", T0, makeLock("sess_old", "job_old", T0, T0, T0 + 300))
    local snap = DeepCopyUtility.DeepCopy(foreignActive)
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_new", serverJobId = "job_new", opId = "op_try", nowUnix = T0 + 329, placeVersion = 2,
    })
    assert(invokeNonYielding(acqFn, foreignActive) == nil)
    local cls = SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_new", opId = "op_try", nowUnix = T0 + 329,
    }, foreignActive)
    assert(cls.state == "LockedByOtherServer" and cls.saveRevision == 2)
    assert(deepEqual(foreignActive, snap))
end)

-- === Layer B: MockDataStoreAdapter Integration Tests (SLP-M01 .. SLP-M12) ===

runTest("SLP-M01 AcquireOrInit on nil creates Uninitialized locked record (rev=1)", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_acq", nowUnix = T0, placeVersion = 1,
    })
    local ok, val = adapter.UpdateAsync(KEY, acqFn)
    assert(ok and val ~= nil)
    local ver = SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_acq", nowUnix = T0,
    }, val)
    assert(ver.isVerified and ver.recordState == "Uninitialized" and ver.saveRevision == 1)
    assert(controls.PeekEntry(KEY).value.sessionLock.expiresAtUnix == T0 + 300)
end)

runTest("SLP-M02 Dual-server CAS contention via QueueUpdateCasRetries", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    controls.QueueUpdateCasRetries(KEY, 1, function()
        controls.SeedEntry(KEY, makeUninitializedRecord(OWNER, 1, "op_A", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300)))
    end)
    local acqB = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_B", nowUnix = T0 + 1, placeVersion = 1,
    })
    local ok, val = adapter.UpdateAsync(KEY, acqB)
    assert(ok and val == nil)
    local getOk, persisted = adapter.GetAsyncUncached(KEY)
    assert(getOk)
    local cls = SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_B", nowUnix = T0 + 1,
    }, persisted)
    assert(cls.state == "LockedByOtherServer" and cls.sessionId == "sess_A")
end)

runTest("SLP-M03 Expiry + 30s skew guard (+299/+300/+329 locked, +330 takeover fences old owner)", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local env = makeValidEnvelope(1, 25)
    controls.SeedEntry(KEY, makeActiveRecord(OWNER, 2, "op_A", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300), env))

    for _, offset in { 299, 300, 329 } do
        controls.SetTimeSeconds(T0 + offset)
        local acqTry = SessionLockProtocol.BuildAcquireOrInitTransform({
            ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_B", nowUnix = T0 + offset, placeVersion = 1,
        })
        local ok, val = adapter.UpdateAsync(KEY, acqTry)
        assert(ok and val == nil)
        local _, persisted = adapter.GetAsyncUncached(KEY)
        local cls = SessionLockProtocol.ClassifyPersistedStateForOp({
            opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_B", nowUnix = T0 + offset,
        }, persisted)
        assert(cls.state == "LockedByOtherServer")
    end

    controls.SetTimeSeconds(T0 + 330)
    local acqTake = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_B", serverJobId = "job_B", opId = "op_B", nowUnix = T0 + 330, placeVersion = 1,
    })
    local ok, val = adapter.UpdateAsync(KEY, acqTake)
    assert(ok and val ~= nil and val.meta.saveRevision == 3 and val.sessionLock.sessionId == "sess_B")
    assert(val.meta.createdAtUnix == T0 and deepEqual(val.envelope, env))

    -- Old server A is fenced on Save, Renew, and Release
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    local staleSave = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_A_stale", nowUnix = T0 + 335, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local sOk, sVal = adapter.UpdateAsync(KEY, staleSave)
    assert(sOk and sVal == nil)
    local _, p = adapter.GetAsyncUncached(KEY)
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_A_stale", nowUnix = T0 + 335, expectedBaseRevision = 2,
    }, p).state == "FenceViolation_LockLost")
end)

runTest("SLP-M04 AfterCommit idempotency across all 5 ops (including Release with sessionLock == nil)", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)

    local steps = {
        { kind = "AcquireOrInit", rev = nil, opId = "op_1", now = T0, build = function()
            return SessionLockProtocol.BuildAcquireOrInitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_1", nowUnix = T0, placeVersion = 1 })
        end, expectedRev = 1 },
        { kind = "InitialCommit", rev = 1, opId = "op_2", now = T0 + 5, build = function()
            return SessionLockProtocol.BuildInitialCommitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_2", nowUnix = T0 + 5, placeVersion = 1, expectedBaseRevision = 1, preparedEnvelope = env, preparedIntegrityCounters = counters })
        end, expectedRev = 2 },
        { kind = "Save", rev = 2, opId = "op_3", now = T0 + 15, build = function()
            return SessionLockProtocol.BuildSaveTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_3", nowUnix = T0 + 15, placeVersion = 1, expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters })
        end, expectedRev = 3 },
        { kind = "Renew", rev = 3, opId = "op_4", now = T0 + 95, build = function()
            return SessionLockProtocol.BuildRenewTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_4", nowUnix = T0 + 95, placeVersion = 1, expectedBaseRevision = 3 })
        end, expectedRev = 4 },
        { kind = "Release", rev = 4, opId = "op_5", now = T0 + 100, build = function()
            return SessionLockProtocol.BuildReleaseTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_5", nowUnix = T0 + 100, placeVersion = 1, expectedBaseRevision = 4 })
        end, expectedRev = 5 },
    }

    for _, st in steps do
        controls.QueueFailure({ operation = "UpdateAsync", key = KEY, timing = "AfterCommit", errorMessage = "504 lost response" })
        local ok1 = adapter.UpdateAsync(KEY, st.build())
        assert(not ok1)
        -- Retry with identical opId hits Rule A -> returns nil, zero double bump
        local ok2, val2 = adapter.UpdateAsync(KEY, st.build())
        assert(ok2 and val2 == nil)
        local _, persisted = adapter.GetAsyncUncached(KEY)
        local cls = SessionLockProtocol.ClassifyPersistedStateForOp({
            opKind = st.kind, ownerUserId = OWNER, sessionId = "sess_A", opId = st.opId, nowUnix = st.now, expectedBaseRevision = st.rev,
        }, persisted)
        assert(cls.state == "AlreadyCommitted_Reconciled" and cls.saveRevision == st.expectedRev, st.kind)
    end
end)

runTest("SLP-M05 BeforeCommit fault runs transform 0 times and classifies NotCommitted_StateUnchanged", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local calls = 0
    local acqFn = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_acq", nowUnix = T0, placeVersion = 1,
    })
    controls.QueueFailure({ operation = "UpdateAsync", key = KEY, timing = "BeforeCommit", errorMessage = "304" })
    local ok = adapter.UpdateAsync(KEY, function(ex, m)
        calls += 1
        return acqFn(ex, m)
    end)
    assert(not ok and calls == 0)
    local _, p = adapter.GetAsyncUncached(KEY)
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_acq", nowUnix = T0,
    }, p).state == "NotCommitted_StateUnchanged")

    -- Unlocked and expired foreign records also classify NotCommitted_StateUnchanged
    controls.SeedEntry(KEY, makeActiveRecord(OWNER, 2, "op_prev", T0, nil))
    local _, pUnlocked = adapter.GetAsyncUncached(KEY)
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_acq", nowUnix = T0 + 1,
    }, pUnlocked).state == "NotCommitted_StateUnchanged")
end)

runTest("SLP-M06 All 5 ops through QueueUpdateCasRetries (3 attempts) remain deterministic", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)

    local ops = {
        { kind = "AcquireOrInit", rev = nil, opId = "op_1", now = T0, fn = SessionLockProtocol.BuildAcquireOrInitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_1", nowUnix = T0, placeVersion = 1 }) },
        { kind = "InitialCommit", rev = 1, opId = "op_2", now = T0 + 5, fn = SessionLockProtocol.BuildInitialCommitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_2", nowUnix = T0 + 5, placeVersion = 1, expectedBaseRevision = 1, preparedEnvelope = env, preparedIntegrityCounters = counters }) },
        { kind = "Save", rev = 2, opId = "op_3", now = T0 + 15, fn = SessionLockProtocol.BuildSaveTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_3", nowUnix = T0 + 15, placeVersion = 1, expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters }) },
        { kind = "Renew", rev = 3, opId = "op_4", now = T0 + 95, fn = SessionLockProtocol.BuildRenewTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_4", nowUnix = T0 + 95, placeVersion = 1, expectedBaseRevision = 3 }) },
        { kind = "Release", rev = 4, opId = "op_5", now = T0 + 100, fn = SessionLockProtocol.BuildReleaseTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_5", nowUnix = T0 + 100, placeVersion = 1, expectedBaseRevision = 4 }) },
    }
    for _, op in ops do
        local invocations = 0
        controls.QueueUpdateCasRetries(KEY, 2, nil)
        local ok, val = adapter.UpdateAsync(KEY, function(ex, m)
            invocations += 1
            return op.fn(ex, m)
        end)
        assert(ok and val ~= nil and invocations == 3)
        local ver = SessionLockProtocol.VerifyCommittedRecordForOp({
            opKind = op.kind, ownerUserId = OWNER, sessionId = "sess_A", opId = op.opId, nowUnix = op.now, expectedBaseRevision = op.rev,
        }, val)
        assert(ver.isVerified, op.kind)
    end
end)

runTest("SLP-M07 Cancelled UpdateAsync under AfterCommit preserves (true, nil, nil, nil)", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)
    controls.SeedEntry(KEY, makeActiveRecord(OWNER, 2, "op_prev", T0, makeLock("sess_B", "job_B", T0, T0, T0 + 300), env))
    controls.QueueFailure({ operation = "UpdateAsync", key = KEY, timing = "AfterCommit", errorMessage = "504" })
    local fencedSave = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_s", nowUnix = T0 + 10, placeVersion = 1,
        expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters,
    })
    local ok, val, meta, err = adapter.UpdateAsync(KEY, fencedSave)
    assert(ok and val == nil and meta == nil and err == nil)
end)

runTest("SLP-M08 SessionAlreadyOwned (active & expired), RevisionConflict, OwnershipMismatch, schema statuses", function()
    local activeOwned = makeActiveRecord(OWNER, 2, "op_orig", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300))
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_diff", nowUnix = T0 + 10,
    }, activeOwned).state == "SessionAlreadyOwned")
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_diff", nowUnix = T0 + 400,
    }, activeOwned).state == "SessionAlreadyOwned")

    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_diff", nowUnix = T0 + 10, expectedBaseRevision = 1,
    }, activeOwned).state == "RevisionConflict")

    local wrongOwner = makeActiveRecord(99999, 2, "op_orig", T0, makeLock("sess_A", "job_A", T0, T0, T0 + 300))
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_b", nowUnix = T0 + 10,
    }, wrongOwner).state == "OwnershipMismatch")

    local v0 = makeActiveRecord(OWNER, 2, "op_orig", T0, nil, makeValidEnvelope(0, 25))
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_b", nowUnix = T0 + 10,
    }, v0).state == "UnsupportedSchemaVersion")

    local v2 = makeActiveRecord(OWNER, 2, "op_orig", T0, nil, makeValidEnvelope(2, 25))
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_b", nowUnix = T0 + 10,
    }, v2).state == "FutureSchemaVersion")

    local corrupt = { recordState = "BadState", meta = {} }
    assert(SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_B", opId = "op_b", nowUnix = T0 + 10,
    }, corrupt).state == "SchemaUnsupportedOrCorrupt")
end)

runTest("SLP-M09 Complete v1 -> v2 migration lifecycle via isolated SchemaConstants graph", function()
    local g2 = createModuleGraph({ CURRENT_SCHEMA_VERSION = 2, MIN_SUPPORTED_SCHEMA_VERSION = 1 })
    local SSV2 = g2.require(g2.nodes["ServerScriptService.Database.ServerSaveValidator"])
    local SMR2 = g2.require(g2.nodes["ServerScriptService.Database.SaveMigrationRunner"])
    local SLP2 = g2.require(g2.nodes["ServerScriptService.Database.SessionLockProtocol"])
    local MDS2 = g2.require(g2.nodes["ServerScriptService.Database.MockDataStoreAdapter"])

    local adapter, controls = MDS2.new({ initialTimeSeconds = T0 })
    local v1Env = makeValidEnvelope(1, 25)
    local v1Snap = DeepCopyUtility.DeepCopy(v1Env)
    controls.SeedEntry(KEY, {
        recordState = "Active",
        meta = { ownerUserId = OWNER, createdAtUnix = T0, updatedAtUnix = T0, saveRevision = 1, lastWriteOpId = "op_seed", lastSavedPlaceVersion = 1 },
        sessionLock = nil,
        integrityCounters = SSV2.ComputeIntegrityCounters(v1Env),
        envelope = v1Env,
    })

    -- Step 2: AcquireOrInit preserves original v1 envelope
    local okAcq, acqVal = adapter.UpdateAsync(KEY, SLP2.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_m", serverJobId = "job_m", opId = "op_acq", nowUnix = T0 + 10, placeVersion = 2,
    }))
    assert(okAcq and acqVal ~= nil and acqVal.meta.saveRevision == 2)
    assert(deepEqual(acqVal.envelope, v1Snap))

    -- Step 3: Migrate outside UpdateAsync
    local reg = {
        [1] = function(working)
            working.schemaVersion = 2
            return working
        end,
    }
    local migRes = SMR2.MigrateWithRegistry(acqVal.envelope, reg, 2, 1, SSV2.ValidateEnvelope)
    assert(migRes.success and migRes.status == "Migrated" and migRes.envelope ~= nil)

    -- Step 4: Save migrated v2 envelope
    local v2Counters = SSV2.ComputeIntegrityCounters(migRes.envelope)
    local okSave, saveVal = adapter.UpdateAsync(KEY, SLP2.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_m", serverJobId = "job_m", opId = "op_save_v2", nowUnix = T0 + 20, placeVersion = 2,
        expectedBaseRevision = 2, preparedEnvelope = migRes.envelope, preparedIntegrityCounters = v2Counters,
    }))
    assert(okSave and saveVal ~= nil and saveVal.meta.saveRevision == 3 and saveVal.envelope.schemaVersion == 2)

    -- Step 5: Historical data preserved intact
    local m = saveVal.envelope
    assert(deepEqual(m.characters.char_child1.personalChronicle, v1Snap.characters.char_child1.personalChronicle))
    assert(deepEqual(m.legacies.leg_vale.familyChronicle, v1Snap.legacies.leg_vale.familyChronicle))
    assert(deepEqual(m.legacies.leg_vale.ancestorArchive, v1Snap.legacies.leg_vale.ancestorArchive))
    assert(deepEqual(m.legacies.leg_vale.archivedCharacterSelfKnowledge, v1Snap.legacies.leg_vale.archivedCharacterSelfKnowledge))
    assert(deepEqual(m.characters.char_child1.knowledge, v1Snap.characters.char_child1.knowledge))
    assert(deepEqual(m.households.hhld_main.socialLinks, v1Snap.households.hhld_main.socialLinks))

    -- Step 6: Reject downgrade attempt (Option A builder rejects v1 on v2 server)
    assert(not pcall(SLP2.BuildSaveTransform, {
        ownerUserId = OWNER, sessionId = "sess_m", serverJobId = "job_m", opId = "op_down", nowUnix = T0 + 30, placeVersion = 2,
        expectedBaseRevision = 3, preparedEnvelope = v1Env, preparedIntegrityCounters = SSV2.ComputeIntegrityCounters(v1Env),
    }))
    -- Also verify v2->v1 direct transform check on g1 (v1 server refuses existing v2 record)
    local v1ServerSave = SessionLockProtocol.BuildSaveTransform({
        ownerUserId = OWNER, sessionId = "sess_m", serverJobId = "job_m", opId = "op_down2", nowUnix = T0 + 30, placeVersion = 2,
        expectedBaseRevision = 3, preparedEnvelope = v1Env, preparedIntegrityCounters = ServerSaveValidator.ComputeIntegrityCounters(v1Env),
    })
    assert(invokeNonYielding(v1ServerSave, saveVal) == nil)

    -- Step 7 & 8: Re-seed v1, acquire, simulate failed migration, lock-only Release leaves v1 untouched
    controls.SeedEntry(KEY, {
        recordState = "Active",
        meta = { ownerUserId = OWNER, createdAtUnix = T0, updatedAtUnix = T0, saveRevision = 1, lastWriteOpId = "op_seed2", lastSavedPlaceVersion = 1 },
        sessionLock = nil,
        integrityCounters = SSV2.ComputeIntegrityCounters(v1Snap),
        envelope = DeepCopyUtility.DeepCopy(v1Snap),
    })
    local okAcq2, acqVal2 = adapter.UpdateAsync(KEY, SLP2.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_f", serverJobId = "job_f", opId = "op_acq2", nowUnix = T0 + 40, placeVersion = 2,
    }))
    assert(okAcq2 and acqVal2.meta.saveRevision == 2)
    local failMig = SMR2.MigrateWithRegistry(acqVal2.envelope, { [1] = function() error("boom") end }, 2, 1, SSV2.ValidateEnvelope)
    assert(not failMig.success and failMig.status == "MigrationFailed")
    local okRel, relVal = adapter.UpdateAsync(KEY, SLP2.BuildReleaseTransform({
        ownerUserId = OWNER, sessionId = "sess_f", serverJobId = "job_f", opId = "op_rel_fail", nowUnix = T0 + 45, placeVersion = 2,
        expectedBaseRevision = 2,
    }))
    assert(okRel and relVal ~= nil and relVal.meta.saveRevision == 3 and relVal.sessionLock == nil)
    assert(deepEqual(controls.PeekEntry(KEY).value.envelope, v1Snap))
end)

runTest("SLP-M10 VerifyCommittedRecordForOp accepts valid returns and rejects mismatches", function()
    local env = makeValidEnvelope(1, 25)
    local rec = makeActiveRecord(OWNER, 3, "op_save", T0 + 20, makeLock("sess_A", "job_A", T0, T0 + 20, T0 + 320), env)
    assert(SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_save", nowUnix = T0 + 20, expectedBaseRevision = 2,
    }, rec).isVerified)
    assert(not SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Save", ownerUserId = 99999, sessionId = "sess_A", opId = "op_save", nowUnix = T0 + 20, expectedBaseRevision = 2,
    }, rec).isVerified)
    assert(not SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_wrong", nowUnix = T0 + 20, expectedBaseRevision = 2,
    }, rec).isVerified)
    assert(not SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_wrong", opId = "op_save", nowUnix = T0 + 20, expectedBaseRevision = 2,
    }, rec).isVerified)
    assert(not SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Save", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_save", nowUnix = T0 + 20, expectedBaseRevision = 1,
    }, rec).isVerified)
    local uninit = makeUninitializedRecord(OWNER, 3, "op_save", T0 + 20, nil)
    assert(not SessionLockProtocol.VerifyCommittedRecordForOp({
        opKind = "Release", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_save", nowUnix = T0 + 20, expectedBaseRevision = 2, expectActiveEnvelope = true,
    }, uninit).isVerified)
end)

runTest("SLP-M11 Full happy-path revision progression (nil->1->2->3->4->5)", function()
    local adapter = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local env = makeValidEnvelope(1, 25)
    local counters = ServerSaveValidator.ComputeIntegrityCounters(env)

    local ok1, v1 = adapter.UpdateAsync(KEY, SessionLockProtocol.BuildAcquireOrInitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_1", nowUnix = T0, placeVersion = 1 }))
    assert(ok1 and v1.meta.saveRevision == 1 and v1.recordState == "Uninitialized")

    local ok2, v2 = adapter.UpdateAsync(KEY, SessionLockProtocol.BuildInitialCommitTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_2", nowUnix = T0 + 5, placeVersion = 1, expectedBaseRevision = 1, preparedEnvelope = env, preparedIntegrityCounters = counters }))
    assert(ok2 and v2.meta.saveRevision == 2 and v2.recordState == "Active" and v2.sessionLock.acquiredAtUnix == T0)

    local ok3, v3 = adapter.UpdateAsync(KEY, SessionLockProtocol.BuildSaveTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_3", nowUnix = T0 + 15, placeVersion = 1, expectedBaseRevision = 2, preparedEnvelope = env, preparedIntegrityCounters = counters }))
    assert(ok3 and v3.meta.saveRevision == 3 and v3.sessionLock.acquiredAtUnix == T0)

    local ok4, v4 = adapter.UpdateAsync(KEY, SessionLockProtocol.BuildRenewTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_4", nowUnix = T0 + 95, placeVersion = 1, expectedBaseRevision = 3 }))
    assert(ok4 and v4.meta.saveRevision == 4 and v4.sessionLock.acquiredAtUnix == T0)

    local ok5, v5 = adapter.UpdateAsync(KEY, SessionLockProtocol.BuildReleaseTransform({ ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_5", nowUnix = T0 + 120, placeVersion = 1, expectedBaseRevision = 4, preparedEnvelope = env, preparedIntegrityCounters = counters }))
    assert(ok5 and v5.meta.saveRevision == 5 and v5.recordState == "Active" and v5.sessionLock == nil)
end)

runTest("SLP-M12 Stale AcquireOrInit retry after later same-session op returns SessionAlreadyOwned", function()
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = T0 })
    local acqOpA = SessionLockProtocol.BuildAcquireOrInitTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_A", nowUnix = T0, placeVersion = 1,
    })
    local ok1, v1 = adapter.UpdateAsync(KEY, acqOpA)
    assert(ok1 and v1.meta.saveRevision == 1 and v1.meta.lastWriteOpId == "op_A")

    -- Subsequent op from the same session overwrites lastWriteOpId with op_B
    local renewOpB = SessionLockProtocol.BuildRenewTransform({
        ownerUserId = OWNER, sessionId = "sess_A", serverJobId = "job_A", opId = "op_B", nowUnix = T0 + 90, placeVersion = 1, expectedBaseRevision = 1,
    })
    local ok2, v2 = adapter.UpdateAsync(KEY, renewOpB)
    assert(ok2 and v2.meta.saveRevision == 2 and v2.meta.lastWriteOpId == "op_B")

    -- Delayed retry of AcquireOrInit(op_A) hits Branch 2 (not Rule A)
    local ok3, v3 = adapter.UpdateAsync(KEY, acqOpA)
    assert(ok3 and v3 == nil)
    local _, persisted = adapter.GetAsyncUncached(KEY)
    local cls = SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit", ownerUserId = OWNER, sessionId = "sess_A", opId = "op_A", nowUnix = T0 + 95,
    }, persisted)
    assert(cls.state == "SessionAlreadyOwned" and cls.saveRevision == 2)
    assert(controls.PeekEntry(KEY).value.meta.saveRevision == 2)
end)

runTest("SLP-M13 Rule A verifies saveRevision == expectedBaseRevision + 1 for non-Acquire ops", function()
    local ownedLock = makeLock("sess_A", "job_A", T0, T0 + 20, T0 + 320)
    local activeRec = makeActiveRecord(OWNER, 4, "op_match", T0 + 20, ownedLock)
    local releasedRec = makeActiveRecord(OWNER, 5, "op_rel_match", T0 + 30, nil)

    local cases = {
        {
            kind = "InitialCommit",
            record = activeRec,
            opId = "op_match",
            expectedBase = 3,
            badLow = 2,
            badHigh = 4,
            expectedSession = "sess_A",
        },
        {
            kind = "Save",
            record = activeRec,
            opId = "op_match",
            expectedBase = 3,
            badLow = 2,
            badHigh = 4,
            expectedSession = "sess_A",
        },
        {
            kind = "Renew",
            record = activeRec,
            opId = "op_match",
            expectedBase = 3,
            badLow = 2,
            badHigh = 4,
            expectedSession = "sess_A",
        },
        {
            kind = "Release",
            record = releasedRec,
            opId = "op_rel_match",
            expectedBase = 4,
            badLow = 3,
            badHigh = 5,
            expectedSession = nil,
        },
    }

    for _, c in cases do
        local good = SessionLockProtocol.ClassifyPersistedStateForOp({
            opKind = c.kind,
            ownerUserId = OWNER,
            sessionId = "sess_A",
            opId = c.opId,
            nowUnix = T0 + 35,
            expectedBaseRevision = c.expectedBase,
        }, c.record)
        assert(
            good.state == "AlreadyCommitted_Reconciled"
                and good.saveRevision == c.expectedBase + 1
                and good.sessionId == c.expectedSession,
            c.kind .. " expected AlreadyCommitted_Reconciled"
        )

        local wrongLow = SessionLockProtocol.ClassifyPersistedStateForOp({
            opKind = c.kind,
            ownerUserId = OWNER,
            sessionId = "sess_A",
            opId = c.opId,
            nowUnix = T0 + 35,
            expectedBaseRevision = c.badLow,
        }, c.record)
        assert(
            wrongLow.state == "RevisionConflict"
                and wrongLow.saveRevision == c.expectedBase + 1
                and wrongLow.sessionId == c.expectedSession,
            c.kind .. " low base expected RevisionConflict"
        )

        local wrongHigh = SessionLockProtocol.ClassifyPersistedStateForOp({
            opKind = c.kind,
            ownerUserId = OWNER,
            sessionId = "sess_A",
            opId = c.opId,
            nowUnix = T0 + 35,
            expectedBaseRevision = c.badHigh,
        }, c.record)
        assert(
            wrongHigh.state == "RevisionConflict"
                and wrongHigh.saveRevision == c.expectedBase + 1
                and wrongHigh.sessionId == c.expectedSession,
            c.kind .. " high base expected RevisionConflict"
        )
    end

    -- Verify AcquireOrInit Rule A semantics remain unchanged (no expectedBaseRevision).
    local acqMatch = SessionLockProtocol.ClassifyPersistedStateForOp({
        opKind = "AcquireOrInit",
        ownerUserId = OWNER,
        sessionId = "sess_A",
        opId = "op_match",
        nowUnix = T0 + 35,
    }, activeRec)
    assert(acqMatch.state == "AlreadyCommitted_Reconciled" and acqMatch.saveRevision == 4)
end)

local total = passed + failed
print(string.format("SUMMARY: %d passed, %d failed, %d total", passed, failed, total))
if failed > 0 then
    error("Stage 3C behavioral tests failed: " .. tostring(failed))
end
'@

[void]$sb.AppendLine($tests)
$bundleText = $sb.ToString()

New-Item -ItemType Directory -Path $scratchDir -Force | Out-Null
try {
    [System.IO.File]::WriteAllText($tempBundlePath, $bundleText, $utf8NoBom)

    if (-not [string]::IsNullOrWhiteSpace($OutputBundlePath)) {
        $resolvedOut = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputBundlePath)
        $outDir = Split-Path -Parent $resolvedOut
        if (-not [string]::IsNullOrWhiteSpace($outDir) -and -not (Test-Path -LiteralPath $outDir)) {
            New-Item -ItemType Directory -Path $outDir -Force | Out-Null
        }
        [System.IO.File]::WriteAllText($resolvedOut, $bundleText, $utf8NoBom)
        Write-Output "Bundled tests to $resolvedOut"
    }

    if (-not $BundleOnly) {
        $luauCmd = Get-Command luau -ErrorAction SilentlyContinue
        if ($null -eq $luauCmd) {
            throw "luau executable not found on PATH."
        }
        & $luauCmd.Source $tempBundlePath
        if ($LASTEXITCODE -ne 0) {
            exit $LASTEXITCODE
        }
    }
} finally {
    if (Test-Path -LiteralPath $scratchDir) {
        Remove-Item -LiteralPath $scratchDir -Recurse -Force
    }
}
