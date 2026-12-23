param(
    [switch]$BundleOnly,
    [string]$OutputBundlePath
)

$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$scratchDir = Join-Path ([System.IO.Path]::GetTempPath()) ("ShadowLifeSimulator_Stage4B_" + [Guid]::NewGuid().ToString("N"))
$tempBundlePath = Join-Path $scratchDir "stage4b_bundle.luau"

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
    @{ Id = "ServerScriptService.Database.SessionLockProtocol"; Path = "src/ServerScriptService/Database/SessionLockProtocol.luau" },
    @{ Id = "ServerScriptService.Database.PlayerSaveQueue"; Path = "src/ServerScriptService/Database/PlayerSaveQueue.luau" },
    @{ Id = "ServerScriptService.Services.PlayerPersistenceService"; Path = "src/ServerScriptService/Services/PlayerPersistenceService.luau" }
)

$sb = New-Object System.Text.StringBuilder

$preamble = @'
-- Generated Stage 4B standalone Luau CLI test bundle (PlayerPersistenceService).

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

local DateTime = {
    now = function()
        return { UnixTimestamp = 1700000000 }
    end,
}

local task = {
    spawn = function(fn, ...)
        local co = coroutine.create(fn)
        local ok, err = coroutine.resume(co, ...)
        if not ok then
            error(err, 0)
        end
        return co
    end,
    defer = function(fn, ...)
        local co = coroutine.create(fn)
        local ok, err = coroutine.resume(co, ...)
        if not ok then
            error(err, 0)
        end
        return co
    end,
    wait = function(_sec)
        return 0
    end,
}

local __modules = {}

local function createModuleGraph()
    local cache = {}
    local nodesById = {}

    local function makeNode(fullName, parent, childrenMap)
        local node = {
            _fullName = fullName,
            Parent = parent,
        }
        setmetatable(node, {
            __index = function(self, key)
                local child = childrenMap[key]
                if child ~= nil then
                    return child
                end
                error("Unknown child '" .. tostring(key) .. "' on " .. self._fullName)
            end,
        })
        function node:WaitForChild(childName)
            local child = childrenMap[childName]
            if child == nil then
                error("Missing WaitForChild '" .. tostring(childName) .. "' on " .. self._fullName)
            end
            return child
        end
        return node
    end

    local function addChild(parentNode, parentChildren, name, childNode)
        parentChildren[name] = childNode
        childNode.Parent = parentNode
        return childNode
    end

    local function makeEnumItem(enumType, name, value)
        return {
            Name = name,
            Value = value,
            EnumType = enumType,
        }
    end

    local repChildren = {}
    local sharedChildren = {}
    local constantsChildren = {}
    local typesChildren = {}
    local utilitiesChildren = {}
    local sssChildren = {}
    local sssTypesChildren = {}
    local sssDbChildren = {}
    local sssSvcChildren = {}

    local rep = makeNode("ReplicatedStorage", nil, repChildren)
    local shared = addChild(rep, repChildren, "Shared", makeNode("ReplicatedStorage.Shared", rep, sharedChildren))
    local constants = addChild(shared, sharedChildren, "Constants", makeNode("ReplicatedStorage.Shared.Constants", shared, constantsChildren))
    local types = addChild(shared, sharedChildren, "Types", makeNode("ReplicatedStorage.Shared.Types", shared, typesChildren))
    local utilities = addChild(shared, sharedChildren, "Utilities", makeNode("ReplicatedStorage.Shared.Utilities", shared, utilitiesChildren))

    local sss = makeNode("ServerScriptService", nil, sssChildren)
    local sssTypes = addChild(sss, sssChildren, "Types", makeNode("ServerScriptService.Types", sss, sssTypesChildren))
    local sssDb = addChild(sss, sssChildren, "Database", makeNode("ServerScriptService.Database", sss, sssDbChildren))
    local sssSvc = addChild(sss, sssChildren, "Services", makeNode("ServerScriptService.Services", sss, sssSvcChildren))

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
    nodesById["ServerScriptService.Database.PlayerSaveQueue"] = addChild(sssDb, sssDbChildren, "PlayerSaveQueue", makeNode("ServerScriptService.Database.PlayerSaveQueue", sssDb, {}))
    nodesById["ServerScriptService.Services.PlayerPersistenceService"] = addChild(sssSvc, sssSvcChildren, "PlayerPersistenceService", makeNode("ServerScriptService.Services.PlayerPersistenceService", sssSvc, {}))
    local _unusedEnum = makeEnumItem

    local httpServiceStub = {
        JSONEncode = function(_self, _value)
            return "{}"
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
local g = createModuleGraph()
local PersistenceConfig = g.require(g.nodes["ServerScriptService.Database.PersistenceConfig"])
local StorageKeyUtility = g.require(g.nodes["ServerScriptService.Database.StorageKeyUtility"])
local MockDataStoreAdapter = g.require(g.nodes["ServerScriptService.Database.MockDataStoreAdapter"])
local ServerSaveValidator = g.require(g.nodes["ServerScriptService.Database.ServerSaveValidator"])
local PlayerPersistenceService = g.require(g.nodes["ServerScriptService.Services.PlayerPersistenceService"])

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

local function makeCliScheduler()
    local tasks = {}
    local function spawn(fn)
        table.insert(tasks, fn)
    end
    local function resumeThread(th, ...)
        if coroutine.status(th) ~= "suspended" then
            return false, "thread_not_suspended"
        end
        local ok, err = coroutine.resume(th, ...)
        if not ok then
            return false, tostring(err)
        end
        return true, nil
    end
    local function drain(maxSteps)
        local steps = 0
        local limit = maxSteps or 1000
        while #tasks > 0 do
            steps += 1
            assert(steps <= limit, "CLI scheduler drain exceeded limit")
            local fn = table.remove(tasks, 1)
            local co = coroutine.create(fn)
            local ok, err = coroutine.resume(co)
            assert(ok, "Scheduled task threw: " .. tostring(err))
        end
    end
    return {
        adapter = {
            spawn = spawn,
            resumeThread = resumeThread,
            defer = spawn,
        },
        drain = drain,
        pendingCount = function()
            return #tasks
        end,
    }
end

local function launchCaller(fn)
    local handle = { done = false, ok = false, value = nil, err = nil }
    local co = coroutine.create(function()
        local ok, res = pcall(fn)
        handle.done = true
        handle.ok = ok
        if ok then
            handle.value = res
        else
            handle.err = res
        end
    end)
    local ok, err = coroutine.resume(co)
    if not ok then
        handle.done = true
        handle.ok = false
        handle.err = err
    end
    return handle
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

local function makeValidEnvelope(currentYear)
    return {
        schemaVersion = 1,
        currentYear = currentYear or 25,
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
                            eventKey = "born",
                            summary = "Born.",
                            actorIds = { "char_child1" },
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
                        seed_1 = {
                            seedId = "seed_1",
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
                socialLinks = {},
            },
        },
        legacies = {
            leg_vale = {
                legacyId = "leg_vale",
                lineageName = "House Vale",
                familyChronicle = {
                    legacyId = "leg_vale",
                    entries = {},
                },
                ancestorArchive = {
                    char_anc1 = {
                        characterId = "char_anc1",
                        fullName = "Mira Vale",
                        birthYear = -20,
                        deathYear = 20,
                        biologicalLineageId = "blin_vale",
                        lastHouseholdId = "hhld_old",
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

local function makeLock(sessionId, acquired, heartbeat, expires)
    return {
        sessionId = sessionId,
        serverJobId = "job_old",
        acquiredAtUnix = acquired,
        heartbeatAtUnix = heartbeat,
        expiresAtUnix = expires,
    }
end

local function makeActiveRecord(userId, rev, opId, nowUnix, lock, env)
    local e = env or makeValidEnvelope(25)
    return {
        recordState = "Active",
        meta = {
            ownerUserId = userId,
            createdAtUnix = nowUnix,
            updatedAtUnix = nowUnix,
            saveRevision = rev,
            lastWriteOpId = opId,
            lastSavedPlaceVersion = 1,
        },
        sessionLock = lock,
        integrityCounters = ServerSaveValidator.ComputeIntegrityCounters(e),
        envelope = e,
    }
end

local function makeHarness(overrides)
    overrides = overrides or {}
    local sched = makeCliScheduler()
    local adapter, controls = MockDataStoreAdapter.new({
        initialTimeSeconds = overrides.t0 or 1700000000,
    })
    local mono = overrides.mono0 or 100
    local unix = overrides.t0 or 1700000000
    local idCounter = 0
    local fenced = {}
    local thresholdEvents = {}

    local function nextId()
        idCounter += 1
        return string.format("id_%04d", idCounter)
    end

    local service = PlayerPersistenceService.new({
        adapter = adapter,
        scheduler = sched.adapter,
        clockUnix = function() return unix end,
        clockMonotonic = function() return mono end,
        generateId = nextId,
        jsonEncoder = overrides.jsonEncoder or function() return "{}" end,
        waitFn = overrides.waitFn or function() end,
        randomFn = function() return 0 end,
        getPlaceVersion = function() return 1 end,
        getServerJobId = function() return "job_1" end,
        migrateEnvelope = overrides.migrateEnvelope,
        getAutosaveEnvelope = overrides.getAutosaveEnvelope,
        onSessionFenced = function(ev)
            table.insert(fenced, ev)
        end,
        onPayloadThreshold = function(uid, metrics)
            table.insert(thresholdEvents, { userId = uid, metrics = metrics })
        end,
    })

    return {
        service = service,
        sched = sched,
        controls = controls,
        fenced = fenced,
        thresholdEvents = thresholdEvents,
        getMono = function() return mono end,
        setMono = function(v) mono = v end,
        advanceMono = function(d) mono += d end,
        getUnix = function() return unix end,
        advanceUnix = function(d) unix += d end,
    }
end

local OWNER = 1001
local KEY = StorageKeyUtility.BuildPlayerKey(OWNER)

runTest("PPS-01 New player load skips migration and enters UninitializedActive", function()
    local migrateCalled = false
    local h = makeHarness({
        migrateEnvelope = function()
            migrateCalled = true
            error("Should not migrate Uninitialized record")
        end,
    })
    local load = launchCaller(function()
        return h.service.LoadPlayer(OWNER, "sess_new")
    end)
    h.sched.drain()
    assert(load.done and load.ok and load.value.success)
    assert(load.value.status == "NewPlayerReady")
    assert(load.value.recordState == "Uninitialized")
    assert(load.value.envelope == nil)
    assert(not migrateCalled)
    local diag = h.service.GetSessionDiagnostics(OWNER)
    assert(diag ~= nil and diag.lifecycleState == "UninitializedActive")
    assert(h.service.IsSessionWritable(OWNER))
end)

runTest("PPS-02 CommitInitialCharacter transitions to ActiveLoaded and persists record", function()
    local h = makeHarness({ mono0 = 200 })
    local load = launchCaller(function()
        return h.service.LoadPlayer(OWNER, "sess_init")
    end)
    h.sched.drain()
    assert(load.value.success)

    h.setMono(210)
    local env = makeValidEnvelope(25)
    local commit = launchCaller(function()
        return h.service.CommitInitialCharacter(OWNER, env)
    end)
    h.sched.drain()
    assert(commit.done and commit.value.success)
    assert(commit.value.committedRevision == 2)
    local diag = h.service.GetSessionDiagnostics(OWNER)
    assert(diag.lifecycleState == "ActiveLoaded")
    assert(diag.lastConfirmedRevision == 2)
    assert(diag.lastConfirmedRequestStartMonotonic == 210)
    assert(diag.localLeaseSafeUntilMonotonic == 210 + PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS)
    local stored = h.controls.PeekEntry(KEY).value
    assert(stored.recordState == "Active" and stored.envelope.currentYear == 25)
end)

runTest("PPS-03 Returning player load returns LoadedActive and clones envelope", function()
    local h = makeHarness()
    h.controls.SeedEntry(KEY, makeActiveRecord(OWNER, 5, "op_seed", h.getUnix(), nil, makeValidEnvelope(30)))
    local load = launchCaller(function()
        return h.service.LoadPlayer(OWNER, "sess_ret")
    end)
    h.sched.drain()
    assert(load.done and load.value.success)
    assert(load.value.status == "LoadedActive")
    assert(load.value.recordState == "Active")
    assert(load.value.saveRevision == 6)
    assert(load.value.envelope.currentYear == 30)
    assert(h.service.GetSessionDiagnostics(OWNER).lifecycleState == "ActiveLoaded")
end)

runTest("PPS-04 Crash-recovery load acquires over expired prior sessionLock", function()
    local h = makeHarness({ t0 = 1700001000 })
    local expiredLock = makeLock("sess_crashed", 1700000000, 1700000000, 1700000300)
    h.controls.SeedEntry(KEY, makeActiveRecord(OWNER, 3, "op_old", 1700000000, expiredLock, makeValidEnvelope(28)))
    local load = launchCaller(function()
        return h.service.LoadPlayer(OWNER, "sess_rec")
    end)
    h.sched.drain()
    assert(load.done and load.value.success and load.value.status == "LoadedActive")
    assert(h.controls.PeekEntry(KEY).value.sessionLock.sessionId == "sess_rec")
end)

runTest("PPS-05 Corrupt and FutureSchemaVersion loads fail closed without overwriting", function()
    local h = makeHarness()
    local futureEnv = makeValidEnvelope(25)
    futureEnv.schemaVersion = 999
    h.controls.SeedEntry(KEY, {
        recordState = "Active",
        meta = {
            ownerUserId = OWNER,
            createdAtUnix = h.getUnix(),
            updatedAtUnix = h.getUnix(),
            saveRevision = 4,
            lastWriteOpId = "op_future",
            lastSavedPlaceVersion = 1,
        },
        sessionLock = nil,
        integrityCounters = ServerSaveValidator.ComputeIntegrityCounters(makeValidEnvelope(25)),
        envelope = futureEnv,
    })
    local load = launchCaller(function()
        return h.service.LoadPlayer(OWNER, "sess_fut")
    end)
    h.sched.drain()
    assert(load.done and not load.value.success)
    assert(load.value.status == "FutureSchemaVersion" or load.value.status == "CorruptData")
    local stored = h.controls.PeekEntry(KEY).value
    assert(stored.envelope.schemaVersion == 999)
    assert(stored.sessionLock == nil)
end)

runTest("PPS-06 SavePlayer validates envelope, increments revision, rejects invalid payload", function()
    local h = makeHarness()
    local load = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_s") end)
    h.sched.drain()
    assert(load.value.success)
    local env = makeValidEnvelope(25)
    local init = launchCaller(function() return h.service.CommitInitialCharacter(OWNER, env) end)
    h.sched.drain()
    assert(init.value.success)

    -- Invalid envelope fails preflight without writing
    local badEnv = makeValidEnvelope(26)
    badEnv.schemaVersion = 999
    local badSave = launchCaller(function() return h.service.SavePlayer(OWNER, badEnv) end)
    assert(badSave.done and not badSave.value.success and badSave.value.outcome == "SchemaUnsupportedOrCorrupt")
    assert(h.controls.PeekEntry(KEY).value.meta.saveRevision == 2)

    local env2 = makeValidEnvelope(26)
    local save = launchCaller(function() return h.service.SavePlayer(OWNER, env2, "Normal", "Milestone") end)
    h.sched.drain()
    assert(save.done and save.value.success and save.value.committedRevision == 3)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 26)
end)

runTest("PPS-07 SavePlayer rejects PayloadTooLarge and notifies onPayloadThreshold", function()
    local h = makeHarness({
        jsonEncoder = function()
            return string.rep("x", PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES + 1)
        end,
    })
    local load = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_big") end)
    h.sched.drain()
    assert(load.value.success)

    local env = makeValidEnvelope(25)
    local commit = launchCaller(function() return h.service.CommitInitialCharacter(OWNER, env) end)
    assert(commit.done and not commit.value.success and commit.value.outcome == "PayloadTooLarge")
    assert(#h.thresholdEvents == 1 and h.thresholdEvents[1].metrics.thresholdStatus == "OverHardLimit")
end)

runTest("PPS-08 CancelLoad during AcquireOrInit releases lease cleanly", function()
    local h = makeHarness()
    local load = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_cancel") end)
    assert(h.service.CancelLoad(OWNER) == true)
    h.sched.drain()
    assert(load.done and not load.value.success and load.value.status == "CancelledDisconnect")
    assert(h.controls.PeekEntry(KEY).value.sessionLock == nil)
    assert(h.service.GetSessionDiagnostics(OWNER) == nil)
end)

runTest("PPS-09 Monotonic localLeaseSafeUntilMonotonic expiry fences session", function()
    local h = makeHarness({ mono0 = 100 })
    local load = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_exp") end)
    h.sched.drain()
    local init = launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()
    assert(init.value.success)

    h.advanceMono(PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS)
    assert(not h.service.IsSessionWritable(OWNER))
    local okDispatch, denyReason = h.service.CanDispatchForSession(OWNER, "sess_exp", "Save")
    assert(not okDispatch and denyReason == "LocalSafetyDeadlineExpired")
    assert(h.service.GetSessionDiagnostics(OWNER).lifecycleState == "FencedReadOnly")
    assert(#h.fenced == 1)

    local save = launchCaller(function() return h.service.SavePlayer(OWNER, makeValidEnvelope(26)) end)
    assert(save.done and not save.value.success and save.value.outcome == "FenceViolation_LockLost")
end)

runTest("PPS-10 RenewSession refreshes localLeaseSafeUntilMonotonic", function()
    local h = makeHarness({ mono0 = 100 })
    local load = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_rn") end)
    h.sched.drain()
    local init = launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()
    assert(init.value.success)

    h.setMono(250)
    local rn = launchCaller(function() return h.service.RenewSession(OWNER) end)
    h.sched.drain()
    assert(rn.done and rn.value.success)
    local diag = h.service.GetSessionDiagnostics(OWNER)
    assert(diag.localLeaseSafeUntilMonotonic == 250 + PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS)
end)

runTest("PPS-11 Step triggers renewal and dirty autosave on configured intervals", function()
    local autosaveYear = 27
    local h = makeHarness({
        mono0 = 100,
        getAutosaveEnvelope = function(_uid)
            return makeValidEnvelope(autosaveYear)
        end,
    })
    launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_step") end)
    h.sched.drain()
    launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()

    -- Renewal at +90s (clean session)
    h.setMono(100 + PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS)
    local s1 = h.service.Step()
    h.sched.drain()
    assert(s1 >= 1)
    assert(h.controls.PeekEntry(KEY).value.meta.saveRevision == 3)

    -- Autosave at +150s (dirty session)
    assert(h.service.MarkDirty(OWNER))
    h.setMono(100 + PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS)
    local s2 = h.service.Step()
    h.sched.drain()
    assert(s2 >= 1)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 27)
    assert(h.service.GetSessionDiagnostics(OWNER).isDirty == false)
end)

runTest("PPS-12 Foreign lock takeover fences session to FencedReadOnly", function()
    local h = makeHarness()
    launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_f1") end)
    h.sched.drain()
    launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()

    h.controls.SeedEntry(KEY, makeActiveRecord(OWNER, 3, "op_foreign", h.getUnix(), makeLock("sess_f2", h.getUnix(), h.getUnix(), h.getUnix() + 300), makeValidEnvelope(26)))
    local save = launchCaller(function() return h.service.SavePlayer(OWNER, makeValidEnvelope(27)) end)
    h.sched.drain()
    assert(save.done and not save.value.success and save.value.outcome == "FenceViolation_LockLost")
    assert(h.service.GetSessionDiagnostics(OWNER).lifecycleState == "FencedReadOnly")
    assert(#h.fenced >= 1)
end)

runTest("PPS-13 ReleasePlayer saves final snapshot, clears lock, and allows rejoin", function()
    local h = makeHarness()
    launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_rel1") end)
    h.sched.drain()
    launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()

    local rel = launchCaller(function()
        return h.service.ReleasePlayer(OWNER, makeValidEnvelope(29), "Urgent", "PlayerDeparture")
    end)
    h.sched.drain()
    assert(rel.done and rel.value.success)
    assert(h.service.GetSessionDiagnostics(OWNER) == nil)
    local stored = h.controls.PeekEntry(KEY).value
    assert(stored.sessionLock == nil and stored.envelope.currentYear == 29)

    local rejoin = launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_rel2") end)
    h.sched.drain()
    assert(rejoin.done and rejoin.value.success and rejoin.value.status == "LoadedActive")
    assert(rejoin.value.wasCrashRecovery == false)
end)

runTest("PPS-14 ShutdownAll rejects new loads and drains pending saves cleanly", function()
    local h = makeHarness()
    launchCaller(function() return h.service.LoadPlayer(OWNER, "sess_sd") end)
    h.sched.drain()
    launchCaller(function() return h.service.CommitInitialCharacter(OWNER, makeValidEnvelope(25)) end)
    h.sched.drain()

    local s2 = launchCaller(function() return h.service.SavePlayer(OWNER, makeValidEnvelope(26), "Normal", "Milestone") end)
    local s3 = launchCaller(function() return h.service.SavePlayer(OWNER, makeValidEnvelope(27), "Background", "PeriodicAutosave") end)
    local _clean, expired = h.service.ShutdownAll(20)
    h.sched.drain()
    assert(expired == 0)
    assert(s2.done and s2.value.success)
    assert(s3.done and s3.value.success)
    local stored = h.controls.PeekEntry(KEY).value
    assert(stored.sessionLock == nil and stored.envelope.currentYear == 27)

    local blockedLoad = launchCaller(function() return h.service.LoadPlayer(2002, "sess_after") end)
    assert(blockedLoad.done and not blockedLoad.value.success and blockedLoad.value.status == "TransientFailure")
end)

local total = passed + failed
print(string.format("SUMMARY: %d passed, %d failed, %d total", passed, failed, total))
if failed > 0 then
    error("Stage 4B behavioral tests failed: " .. tostring(failed))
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
