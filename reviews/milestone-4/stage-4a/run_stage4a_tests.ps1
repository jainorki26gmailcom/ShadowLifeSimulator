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
$scratchDir = Join-Path ([System.IO.Path]::GetTempPath()) ("ShadowLifeSimulator_Stage4A_" + [System.Guid]::NewGuid().ToString("N"))
$tempBundlePath = Join-Path $scratchDir "stage4a_bundle.luau"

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
    @{ Id = "ServerScriptService.Database.SessionLockProtocol"; Path = "src/ServerScriptService/Database/SessionLockProtocol.luau" },
    @{ Id = "ServerScriptService.Database.PlayerSaveQueue"; Path = "src/ServerScriptService/Database/PlayerSaveQueue.luau" }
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

local function createModuleGraph()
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
    nodesById["ServerScriptService.Database.SessionLockProtocol"] = addChild(sssDb, sssDbChildren, "SessionLockProtocol", makeNode("ServerScriptService.Database.SessionLockProtocol", sssDb, {}))
    nodesById["ServerScriptService.Database.PlayerSaveQueue"] = addChild(sssDb, sssDbChildren, "PlayerSaveQueue", makeNode("ServerScriptService.Database.PlayerSaveQueue", sssDb, {}))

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
local PlayerSaveQueue = g.require(g.nodes["ServerScriptService.Database.PlayerSaveQueue"])
local DeepCopyUtility = g.require(g.nodes["ReplicatedStorage.Shared.Utilities.DeepCopyUtility"])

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
        local limit = maxSteps or 500
        while #tasks > 0 do
            steps += 1
            assert(steps <= limit, "Scheduler drain exceeded step limit (" .. tostring(limit) .. ")")
            local fn = table.remove(tasks, 1)
            local co = coroutine.create(fn)
            local ok, err = coroutine.resume(co)
            assert(ok, "Scheduled task threw: " .. tostring(err))
        end
        return steps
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
    local state = { done = false, ok = false, value = nil }
    local co = coroutine.create(function()
        local ok, res = pcall(fn)
        state.done = true
        state.ok = ok
        state.value = res
    end)
    local resumed, err = coroutine.resume(co)
    assert(resumed, "Caller coroutine launch failed: " .. tostring(err))
    state.thread = co
    return state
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

local function makeValidEnvelope(yearOverride)
    return {
        schemaVersion = 1,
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

local function makeCounters(env)
    return ServerSaveValidator.ComputeIntegrityCounters(env)
end

local function makeLock(sessionId, acquired, heartbeat, expires)
    return {
        sessionId = sessionId,
        serverJobId = "job_1",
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
        integrityCounters = makeCounters(e),
        envelope = e,
    }
end

local function makeHarness(overrides)
    overrides = overrides or {}
    local sched = makeCliScheduler()
    local adapter, controls = MockDataStoreAdapter.new({
        initialTimeSeconds = overrides.t0 or 1700000000,
        initialReadBudget = overrides.readBudget or 1000,
        initialWriteBudget = overrides.writeBudget or 1000,
        enforceRequestBudgets = overrides.enforceBudgets == true,
    })
    local mono = overrides.mono0 or 100
    local unix = overrides.t0 or 1700000000
    local idCounter = 0
    local fencedEvents = {}
    local logs = {}

    local function nextId()
        idCounter += 1
        return string.format("op_%04d", idCounter)
    end

    local queue = PlayerSaveQueue.new({
        adapter = overrides.adapter or adapter,
        scheduler = sched.adapter,
        clockUnix = function()
            return unix
        end,
        clockMonotonic = function()
            return mono
        end,
        generateId = overrides.generateId or nextId,
        waitFn = overrides.waitFn or function(sec)
            mono += sec
            unix += sec
        end,
        randomFn = overrides.randomFn or function()
            return 0
        end,
        getPlaceVersion = function()
            return 1
        end,
        getServerJobId = function()
            return "job_1"
        end,
        isPlayerPresent = overrides.isPlayerPresent,
        canDispatchForSession = overrides.canDispatchForSession,
        maxConcurrentBackgroundDispatches = overrides.maxBg,
        maxConcurrentUrgentDispatches = overrides.maxUrgent,
        globalThrottleCooldownSeconds = overrides.throttleCooldown or 1.5,
        onSessionFenced = function(ev)
            table.insert(fencedEvents, ev)
        end,
        onLog = function(level, msg)
            table.insert(logs, { level = level, message = msg })
        end,
    })

    return {
        queue = queue,
        sched = sched,
        adapter = overrides.adapter or adapter,
        controls = controls,
        fencedEvents = fencedEvents,
        logs = logs,
        getMono = function() return mono end,
        setMono = function(v) mono = v end,
        advanceMono = function(d) mono += d end,
        getUnix = function() return unix end,
        setUnix = function(v) unix = v end,
        advanceUnix = function(d) unix += d end,
    }
end

local OWNER = 1001
local KEY = StorageKeyUtility.BuildPlayerKey(OWNER)

-- Helper to acquire + commit initial Active session cleanly.
local function setupActiveSession(h, userId, sessionId)
    local key = StorageKeyUtility.BuildPlayerKey(userId)
    local acq = launchCaller(function()
        return h.queue.AcquireOrInit({ userId = userId, sessionId = sessionId })
    end)
    h.sched.drain()
    assert(acq.done and acq.ok and acq.value.success, "Acquire failed")
    local env = makeValidEnvelope(25)
    local init = launchCaller(function()
        return h.queue.EnqueueInitialCommit({
            userId = userId,
            sessionId = sessionId,
            expectedBaseRevision = acq.value.committedRevision,
            snapshotGeneration = 1,
            preparedEnvelope = env,
            preparedCounters = makeCounters(env),
            urgency = "Normal",
            reason = "InitialCharacterCommit",
        })
    end)
    h.sched.drain()
    assert(init.done and init.ok and init.value.success, "InitialCommit failed")
    return key, init.value.committedRevision, env
end

-- === PSQ-01..PSQ-24 ===

runTest("PSQ-01 Single-flight per-user serialization (Renew never overtakes unresolved Save)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    -- Inject AfterCommit fault so Save stays unresolved while Renew arrives
    h.controls.QueueFailure({ operation = "UpdateAsync", key = KEY, timing = "AfterCommit", errorMessage = "504 lost" })
    local saveCaller = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local renewCaller = launchCaller(function()
        return h.queue.EnqueueRenew({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, urgency = "Normal", reason = "IdleHeartbeatRenewal",
        })
    end)
    h.sched.drain()
    assert(saveCaller.done and saveCaller.value.success and saveCaller.value.outcome == "AlreadyCommitted_Reconciled")
    assert(renewCaller.done and renewCaller.value.success and renewCaller.value.wasCoalesced)
    assert(h.controls.PeekEntry(KEY).value.meta.saveRevision == 3)
end)

runTest("PSQ-02 Subsumption coalescing (stateVersion=2 supersedes 1; both resolve on 2)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local envHold = makeValidEnvelope(25)
    local env2 = makeValidEnvelope(26)
    local env3 = makeValidEnvelope(27)
    -- Occupy inFlightOp with a newer-than-initial save so env2/env3 queue into pendingSaveSlot.
    local cHold = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = envHold, preparedCounters = makeCounters(envHold), urgency = "Normal", reason = "Milestone",
        })
    end)
    local c1 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Background", reason = "PeriodicAutosave",
        })
    end)
    -- Mutate caller input after enqueue to confirm snapshot immutability
    env2.currentYear = 999
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 4,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "Milestone",
        })
    end)
    h.sched.drain()
    assert(cHold.done and cHold.value.success)
    assert(c1.done and c2.done)
    assert(c1.value.success and c1.value.wasCoalesced and c1.value.committedSnapshotGeneration == 4)
    assert(c2.value.success and c2.value.committedSnapshotGeneration == 4)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 27)
    assert(h.controls.PeekEntry(KEY).value.meta.saveRevision == 4)
end)

runTest("PSQ-03 Subsumed failure propagation (if gen=3 fails/fences, gen=2 waiter fails too)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    -- Foreign takeover before save executes
    h.controls.SeedEntry(KEY, makeActiveRecord(OWNER, 3, "op_foreign", h.getUnix(), makeLock("sess_B", h.getUnix(), h.getUnix(), h.getUnix() + 300)))
    local env2 = makeValidEnvelope(26)
    local env3 = makeValidEnvelope(27)
    local c1 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Background", reason = "PeriodicAutosave",
        })
    end)
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Normal", reason = "Milestone",
        })
    end)
    h.sched.drain()
    assert(c1.done and not c1.value.success and c1.value.outcome == "FenceViolation_LockLost")
    assert(c2.done and not c2.value.success and c2.value.outcome == "FenceViolation_LockLost")
    assert(#h.fencedEvents == 1)
end)

runTest("PSQ-04 Identical stateVersion already in flight (equal attaches; unequal rejects even w/ same requestId)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local env2Bad = makeValidEnvelope(99)
    local c1 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, requestId = "req_1",
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local cDup = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, requestId = "req_1",
            preparedEnvelope = DeepCopyUtility.DeepCopy(env2), preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local cBad = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, requestId = "req_1",
            preparedEnvelope = env2Bad, preparedCounters = makeCounters(env2Bad), urgency = "Normal", reason = "Milestone",
        })
    end)
    assert(cBad.done and not cBad.value.success and cBad.value.rejectedAsStaleSnapshot)
    h.sched.drain()
    assert(c1.done and c1.value.success)
    assert(cDup.done and cDup.value.success and cDup.value.wasCoalesced)
end)

runTest("PSQ-05 Identical stateVersion pending (equal dedupes & upgrades urgency; unequal rejects)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local env3 = makeValidEnvelope(27)
    local env3Bad = makeValidEnvelope(88)
    -- Occupy inFlightOp with gen=2
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    -- Queue gen=3 in pendingSaveSlot
    local c3a = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3, requestId = "r3",
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Background", reason = "PeriodicAutosave",
        })
    end)
    local c3b = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3, requestId = "r3",
            preparedEnvelope = DeepCopyUtility.DeepCopy(env3), preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "Milestone",
        })
    end)
    local c3Bad = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3, requestId = "r3",
            preparedEnvelope = env3Bad, preparedCounters = makeCounters(env3Bad), urgency = "Urgent", reason = "Milestone",
        })
    end)
    assert(c3Bad.done and not c3Bad.value.success and c3Bad.value.rejectedAsStaleSnapshot)
    h.sched.drain()
    assert(c2.value.success and c3a.value.success and c3b.value.success and c3b.value.wasCoalesced)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 27)
end)

runTest("PSQ-06 Newer in-flight snapshot subsumes incoming older (> lastConfirmedVersion)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env5 = makeValidEnvelope(30)
    local env4 = makeValidEnvelope(29)
    local c5 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 5,
            preparedEnvelope = env5, preparedCounters = makeCounters(env5), urgency = "Normal", reason = "Milestone",
        })
    end)
    local c4 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 4,
            preparedEnvelope = env4, preparedCounters = makeCounters(env4), urgency = "Normal", reason = "Milestone",
        })
    end)
    h.sched.drain()
    assert(c5.value.success and c5.value.committedSnapshotGeneration == 5)
    assert(c4.value.success and c4.value.wasCoalesced and c4.value.committedSnapshotGeneration == 5)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 30)
end)

runTest("PSQ-07 Stale snapshot <= lastConfirmedVersion explicitly rejected", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env1 = makeValidEnvelope(25)
    local cStale = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 1,
            preparedEnvelope = env1, preparedCounters = makeCounters(env1), urgency = "Normal", reason = "Milestone",
        })
    end)
    assert(cStale.done and not cStale.value.success and cStale.value.rejectedAsStaleSnapshot)
    assert(cStale.value.outcome == "NotCommitted_StateUnchanged")
end)

runTest("PSQ-08 Missing/invalid snapshotGeneration fails loudly without coalescing", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env = makeValidEnvelope(26)
    for _, badGen in { 0, -1, 1.5, 0 / 0 } do
        local c = launchCaller(function()
            return h.queue.EnqueueSave({
                userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = badGen,
                preparedEnvelope = env, preparedCounters = makeCounters(env), urgency = "Normal", reason = "Milestone",
            })
        end)
        assert(c.done and not c.ok, "Expected throw for bad snapshotGeneration " .. tostring(badGen))
    end
end)

runTest("PSQ-09 BeginShutdown promotes pending Background Save into departure Release", function()
    local h = makeHarness({
        -- Prevent the 20s wake timer from fast-forwarding monotonic time before FIFO RPC callbacks run.
        waitFn = function() end,
    })
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local env3 = makeValidEnvelope(27)
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local c3 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Background", reason = "PeriodicAutosave",
        })
    end)
    h.queue.BeginShutdown(20)
    h.sched.drain()
    assert(c2.done and c2.value.success)
    assert(c3.done and c3.value.success)
    local stored = h.controls.PeekEntry(KEY).value
    assert(stored.sessionLock == nil and stored.envelope.currentYear == 27)
end)

runTest("PSQ-10 Release promotes newer pendingSaveSlot over stale final snapshot & lock-only; discardPendingSaves clears", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local env4 = makeValidEnvelope(28)
    local env3 = makeValidEnvelope(27)
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local c4 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 4,
            preparedEnvelope = env4, preparedCounters = makeCounters(env4), urgency = "Normal", reason = "Milestone",
        })
    end)
    -- Stale final snapshot (gen=3 < pending gen=4) must NOT overwrite env4!
    local cRel = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    h.sched.drain()
    assert(c2.value.success and c4.value.success and cRel.value.success)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 28)
    assert(h.controls.PeekEntry(KEY).value.sessionLock == nil)

    -- discardPendingSaves clears pending save for cleanup release
    local h2 = makeHarness()
    setupActiveSession(h2, OWNER, "sess_B")
    local e2 = makeValidEnvelope(31)
    local e3 = makeValidEnvelope(32)
    local s2 = launchCaller(function()
        return h2.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = e2, preparedCounters = makeCounters(e2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local s3 = launchCaller(function()
        return h2.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = e3, preparedCounters = makeCounters(e3), urgency = "Normal", reason = "Milestone",
        })
    end)
    local rClean = launchCaller(function()
        return h2.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 2, discardPendingSaves = true,
            urgency = "Urgent", reason = "CancelledLoadRelease",
        })
    end)
    h2.sched.drain()
    assert(s2.value.success and not s3.value.success and rClean.value.success)
    assert(h2.controls.PeekEntry(KEY).value.envelope.currentYear == 31)
end)

runTest("PSQ-11 Duplicate Release upgrades when pending, preserves newer, rejects newer when in flight", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local env3 = makeValidEnvelope(27)
    local env4 = makeValidEnvelope(28)
    local env5 = makeValidEnvelope(29)
    -- Occupy inFlightOp with Save(gen=2)
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local r1 = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    local r2 = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 4,
            preparedEnvelope = env4, preparedCounters = makeCounters(env4), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    local rOld = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    h.sched.drain()
    assert(c2.value.success and r1.value.success and r2.value.success and rOld.value.success)
    assert(h.controls.PeekEntry(KEY).value.envelope.currentYear == 28)

    -- Release already in flight rejects strictly newer snapshot
    local h2 = makeHarness()
    setupActiveSession(h2, OWNER, "sess_B")
    local rFlight = launchCaller(function()
        return h2.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 2, snapshotGeneration = 3,
            preparedEnvelope = env3, preparedCounters = makeCounters(env3), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    local rLateNew = launchCaller(function()
        return h2.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 2, snapshotGeneration = 5,
            preparedEnvelope = env5, preparedCounters = makeCounters(env5), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    assert(rLateNew.done and not rLateNew.value.success and rLateNew.value.outcome == "FenceViolation_LockLost")
    h2.sched.drain()
    assert(rFlight.value.success)
end)

runTest("PSQ-12 Renew coalesced into active/pending Save; Release cancels queued Renew", function()
    -- Part A: Renew coalesces into in-flight Save.
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    local sInFlight = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    local rnCoalesced = launchCaller(function()
        return h.queue.EnqueueRenew({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, urgency = "Background", reason = "IdleHeartbeatRenewal",
        })
    end)
    h.sched.drain()
    assert(sInFlight.done and sInFlight.value.success)
    assert(rnCoalesced.done and rnCoalesced.value.success and rnCoalesced.value.wasCoalesced)

    -- Part B: Release cancels a queued pending Renew behind an in-flight AcquireOrInit.
    local h2 = makeHarness()
    local acq = launchCaller(function()
        return h2.queue.AcquireOrInit({ userId = OWNER, sessionId = "sess_B" })
    end)
    local rnQueued = launchCaller(function()
        return h2.queue.EnqueueRenew({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 1, urgency = "Background", reason = "IdleHeartbeatRenewal",
        })
    end)
    local rel = launchCaller(function()
        return h2.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_B", expectedBaseRevision = 1, urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    assert(rnQueued.done and not rnQueued.value.success and rnQueued.value.outcome == "NotCommitted_StateUnchanged")
    h2.sched.drain()
    assert(acq.done and acq.value.success)
    assert(rel.done and rel.value.success)
end)

runTest("PSQ-13 AcquireOrInit waits for departing Release (AwaitUserDrain)", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local rel = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    local acq2 = launchCaller(function()
        return h.queue.AcquireOrInit({ userId = OWNER, sessionId = "sess_B" })
    end)
    -- Duplicate concurrent acquire rejected while first is awaiting drain
    local acqDup = launchCaller(function()
        return h.queue.AcquireOrInit({ userId = OWNER, sessionId = "sess_C" })
    end)
    assert(acqDup.done and not acqDup.value.success)
    h.sched.drain()
    assert(rel.done and rel.value.success)
    assert(acq2.done and acq2.value.success and acq2.value.committedRevision == 4)
    assert(h.controls.PeekEntry(KEY).value.sessionLock.sessionId == "sess_B")
end)

runTest("PSQ-14 AcquireOrInit contention captures fresh nowUnix with SAME opId & original requestStartMonotonic", function()
    local h = makeHarness({ t0 = 1700000000, mono0 = 500 })
    -- Foreign lock expires at t0 + 300; skew allows takeover at t0 + 330
    local seenOpIds = {}
    local seenAcquireTimes = {}
    h.controls.SeedEntry(KEY, makeActiveRecord(OWNER, 1, "op_foreign", 1700000000, makeLock("sess_old", 1700000000, 1700000000, 1700000300)))
    -- Put custom wrapper to inspect timestamps on each UpdateAsync invocation
    local origUpdate = h.adapter.UpdateAsync
    local customAdapter = {
        GetStoreName = h.adapter.GetStoreName,
        GetScopeName = h.adapter.GetScopeName,
        IsMockMode = h.adapter.IsMockMode,
        GetRequestBudgetForRequestType = h.adapter.GetRequestBudgetForRequestType,
        GetAsyncUncached = h.adapter.GetAsyncUncached,
        UpdateAsync = function(key, transform)
            local ok, val, meta, err = origUpdate(key, transform)
            if ok and val ~= nil then
                table.insert(seenOpIds, val.meta.lastWriteOpId)
                table.insert(seenAcquireTimes, val.sessionLock.acquiredAtUnix)
            end
            return ok, val, meta, err
        end,
    }
    -- Advance unix across contention wait so attempt 2 observes fresh nowUnix >= expiry + skew
    local unix = 1700000328
    local mono = 500
    local sched = makeCliScheduler()
    local q = PlayerSaveQueue.new({
        adapter = customAdapter,
        scheduler = sched.adapter,
        clockUnix = function() return unix end,
        clockMonotonic = function() return mono end,
        generateId = function() return "fixed_acq_op" end,
        waitFn = function(sec)
            mono += sec
            unix = 1700000331
        end,
        randomFn = function() return 0 end,
        getPlaceVersion = function() return 1 end,
        getServerJobId = function() return "job_2" end,
    })
    local acq = launchCaller(function()
        return q.AcquireOrInit({ userId = OWNER, sessionId = "sess_new", allowContentionRetries = true })
    end)
    sched.drain()
    assert(acq.done and acq.value.success)
    assert(acq.value.operationId == "fixed_acq_op")
    assert(acq.value.requestStartMonotonic == 500)
    assert(seenOpIds[1] == "fixed_acq_op" and seenAcquireTimes[1] == 1700000331)
end)

runTest("PSQ-15 Case 1-5 reconciliation (incl. Release w/ sessionLock==nil & anchored requestStartMonotonic)", function()
    local h = makeHarness({ mono0 = 200 })
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    h.controls.QueueFailure({ operation = "UpdateAsync", key = KEY, timing = "AfterCommit", errorMessage = "504" })
    local rel = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    h.sched.drain()
    assert(rel.done and rel.value.success and rel.value.outcome == "AlreadyCommitted_Reconciled")
    assert(rel.value.requestStartMonotonic == 200)
    assert(h.controls.PeekEntry(KEY).value.sessionLock == nil and h.controls.PeekEntry(KEY).value.meta.saveRevision == 3)
end)

runTest("PSQ-16 Coroutine waiter completed-before-yield returns immediately without yielding", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env = makeValidEnvelope(25)
    local res = nil
    local co = coroutine.create(function()
        res = h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 1,
            preparedEnvelope = env, preparedCounters = makeCounters(env), urgency = "Normal", reason = "Milestone",
        })
    end)
    local ok = coroutine.resume(co)
    assert(ok and coroutine.status(co) == "dead" and res ~= nil and res.rejectedAsStaleSnapshot)
end)

runTest("PSQ-17 Dead-thread safety & zero double-resume on watchdog + late RPC", function()
    local savedCallbacks = {}
    local manualSched = {
        spawn = function(fn)
            table.insert(savedCallbacks, fn)
        end,
        resumeThread = function(th, ...)
            if coroutine.status(th) ~= "suspended" then
                return false, "thread_not_suspended"
            end
            local ok, err = coroutine.resume(th, ...)
            return ok, if ok then nil else tostring(err)
        end,
    }
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = 1700000000 })
    local mono = 100
    local q = PlayerSaveQueue.new({
        adapter = adapter,
        scheduler = manualSched,
        clockUnix = function() return 1700000000 end,
        clockMonotonic = function() return mono end,
        generateId = function() return "op_watchdog" end,
        waitFn = function() end,
        randomFn = function() return 0 end,
        getPlaceVersion = function() return 1 end,
        getServerJobId = function() return "job_1" end,
    })
    local caller = launchCaller(function()
        return q.AcquireOrInit({ userId = OWNER, sessionId = "sess_W" })
    end)
    -- RPC callback is queued in savedCallbacks (not yet executed)
    q.BeginShutdown(5)
    mono = 200
    local expired = q.ExpireShutdownWatchdog()
    assert(expired == 1 and caller.done and caller.value.outcome == "AmbiguousUnconfirmed")
    -- Now execute late RPC callback: must not double-resume or throw!
    local late = savedCallbacks[1]
    assert(late ~= nil)
    late()
    assert(caller.done and caller.value.outcome == "AmbiguousUnconfirmed")
    assert(controls.PeekEntry(KEY) ~= nil)
end)

runTest("PSQ-18 Synchronous budget reservation & Background reserve deferral (read/write) + cap 2", function()
    local h = makeHarness({ readBudget = 11, writeBudget = 11, enforceBudgets = true, maxBg = 2 })
    local u1, u2, u3 = 2001, 2002, 2003
    local _, r1 = setupActiveSession(h, u1, "s1")
    local _, r2 = setupActiveSession(h, u2, "s2")
    local _, r3 = setupActiveSession(h, u3, "s3")
    -- Re-set budgets so only 1 Background op clears reserve (11 >= 10+1, after 1st reserved 10 < 11)
    h.controls.SetRequestBudget(Enum.DataStoreRequestType.StandardRead, 11)
    h.controls.SetRequestBudget(Enum.DataStoreRequestType.StandardWrite, 11)
    local e = makeValidEnvelope(26)
    launchCaller(function()
        return h.queue.EnqueueSave({ userId = u1, sessionId = "s1", expectedBaseRevision = r1, snapshotGeneration = 2, preparedEnvelope = e, preparedCounters = makeCounters(e), urgency = "Background", reason = "PeriodicAutosave" })
    end)
    launchCaller(function()
        return h.queue.EnqueueSave({ userId = u2, sessionId = "s2", expectedBaseRevision = r2, snapshotGeneration = 2, preparedEnvelope = e, preparedCounters = makeCounters(e), urgency = "Background", reason = "PeriodicAutosave" })
    end)
    launchCaller(function()
        return h.queue.EnqueueSave({ userId = u3, sessionId = "s3", expectedBaseRevision = r3, snapshotGeneration = 2, preparedEnvelope = e, preparedCounters = makeCounters(e), urgency = "Background", reason = "PeriodicAutosave" })
    end)
    local diag = h.queue.GetCoordinatorDiagnostics()
    assert(diag.reservedInFlightReads == 1 and diag.reservedInFlightWrites == 1 and diag.inFlightBackgroundCount == 1)
    assert(h.queue.GetUserDiagnostics(u2).lastDeferralReason == "BackgroundBudgetReserve")
    assert(h.queue.GetUserDiagnostics(u3).lastDeferralReason == "BackgroundBudgetReserve")
    h.sched.drain()
    local diagAfter = h.queue.GetCoordinatorDiagnostics()
    assert(diagAfter.reservedInFlightReads == 0 and diagAfter.reservedInFlightWrites == 0)
end)

runTest("PSQ-19 RAII releaseReservation releases exactly once on throw & keeps held past watchdog", function()
    local throwNext = true
    local baseAdapter, _controls = MockDataStoreAdapter.new({ initialTimeSeconds = 1700000000 })
    local throwingAdapter = {
        GetStoreName = baseAdapter.GetStoreName,
        GetScopeName = baseAdapter.GetScopeName,
        IsMockMode = baseAdapter.IsMockMode,
        GetRequestBudgetForRequestType = baseAdapter.GetRequestBudgetForRequestType,
        GetAsyncUncached = baseAdapter.GetAsyncUncached,
        UpdateAsync = function(key, transform)
            if throwNext then
                throwNext = false
                error("unexpected adapter throw")
            end
            return baseAdapter.UpdateAsync(key, transform)
        end,
    }
    local saved = {}
    local manualSched = {
        spawn = function(fn) table.insert(saved, fn) end,
        resumeThread = function(th, ...)
            if coroutine.status(th) ~= "suspended" then return false, "not_suspended" end
            local ok, err = coroutine.resume(th, ...)
            return ok, if ok then nil else tostring(err)
        end,
    }
    local mono = 100
    local q = PlayerSaveQueue.new({
        adapter = throwingAdapter,
        scheduler = manualSched,
        clockUnix = function() return 1700000000 end,
        clockMonotonic = function() return mono end,
        generateId = function() return "op_raii" end,
        waitFn = function(s) mono += s end,
        randomFn = function() return 0 end,
        getPlaceVersion = function() return 1 end,
        getServerJobId = function() return "job_1" end,
    })
    launchCaller(function()
        return q.AcquireOrInit({ userId = OWNER, sessionId = "sess_R" })
    end)
    assert(q.GetCoordinatorDiagnostics().reservedInFlightReads == 1)
    assert(q.GetCoordinatorDiagnostics().reservedInFlightWrites == 1)
    -- Watchdog expires BEFORE yielded RPC returns: reservation MUST stay held!
    q.BeginShutdown(5)
    mono = 200
    q.ExpireShutdownWatchdog()
    assert(q.GetCoordinatorDiagnostics().reservedInFlightReads == 1)
    assert(q.GetCoordinatorDiagnostics().reservedInFlightWrites == 1)
    -- Now throwing RPC returns: releases exactly once down to 0!
    saved[1]()
    assert(q.GetCoordinatorDiagnostics().reservedInFlightReads == 0)
    assert(q.GetCoordinatorDiagnostics().reservedInFlightWrites == 0)
end)

runTest("PSQ-20 Per-user backoff does not stall other users + global throttle cooldown", function()
    local h = makeHarness({ throttleCooldown = 2 })
    local u1, u2 = 3001, 3002
    local k1, r1 = setupActiveSession(h, u1, "s1")
    local _k2, r2 = setupActiveSession(h, u2, "s2")
    h.controls.QueueFailure({ operation = "UpdateAsync", key = k1, timing = "BeforeCommit", errorMessage = "304 Throttled" })
    local e = makeValidEnvelope(26)
    local c1 = launchCaller(function()
        return h.queue.EnqueueSave({ userId = u1, sessionId = "s1", expectedBaseRevision = r1, snapshotGeneration = 2, preparedEnvelope = e, preparedCounters = makeCounters(e), urgency = "Normal", reason = "Milestone" })
    end)
    h.sched.drain()
    -- Both players advance through cooldown/backoff cleanly without deadlock
    assert(c1.done and c1.value.success)
    local c2 = launchCaller(function()
        return h.queue.EnqueueSave({ userId = u2, sessionId = "s2", expectedBaseRevision = r2, snapshotGeneration = 2, preparedEnvelope = e, preparedCounters = makeCounters(e), urgency = "Normal", reason = "Milestone" })
    end)
    h.sched.drain()
    assert(c2.done and c2.value.success)
end)

runTest("PSQ-21 AmbiguousUnconfirmed halts queue & blocks new Release opId", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local env2 = makeValidEnvelope(26)
    h.controls.SetPersistentFailure({ operation = "Any", key = KEY, timing = "BeforeCommit", errorMessage = "500 backend down" })
    local cSave = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    h.sched.drain()
    assert(cSave.done and not cSave.value.success and cSave.value.outcome == "AmbiguousUnconfirmed")
    assert(h.queue.HasUnresolvedOperations())
    h.controls.ClearFailures()
    local historyBefore = #h.controls.GetOperationHistory()
    local cRel = launchCaller(function()
        return h.queue.EnqueueRelease({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, urgency = "Urgent", reason = "PlayerDeparture",
        })
    end)
    assert(cRel.done and not cRel.value.success and cRel.value.outcome == "AmbiguousUnconfirmed")
    assert(#h.controls.GetOperationHistory() == historyBefore)
end)

runTest("PSQ-22 Pre-dispatch canDispatchForSession aborts queued non-Release op after fence", function()
    local allow = true
    local h = makeHarness({
        canDispatchForSession = function(_uid, _sid, _kind)
            return allow, "LocalSafetyDeadlineExpired"
        end,
    })
    setupActiveSession(h, OWNER, "sess_A")
    allow = false
    local env2 = makeValidEnvelope(26)
    local historyBefore = #h.controls.GetOperationHistory()
    local cSave = launchCaller(function()
        return h.queue.EnqueueSave({
            userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2,
            preparedEnvelope = env2, preparedCounters = makeCounters(env2), urgency = "Normal", reason = "Milestone",
        })
    end)
    h.sched.drain()
    assert(cSave.done and not cSave.value.success and cSave.value.outcome == "FenceViolation_LockLost")
    assert(#h.controls.GetOperationHistory() == historyBefore)
end)

runTest("PSQ-23 ShutdownAll caps urgent fan-out at maxConcurrentUrgentDispatches=8", function()
    local saved = {}
    local manualSched = {
        spawn = function(fn) table.insert(saved, fn) end,
        resumeThread = function(th, ...)
            if coroutine.status(th) ~= "suspended" then return false, "not_suspended" end
            local ok, err = coroutine.resume(th, ...)
            return ok, if ok then nil else tostring(err)
        end,
    }
    local adapter, controls = MockDataStoreAdapter.new({ initialTimeSeconds = 1700000000 })
    local q = PlayerSaveQueue.new({
        adapter = adapter,
        scheduler = manualSched,
        clockUnix = function() return 1700000000 end,
        clockMonotonic = function() return 100 end,
        generateId = function() return "op_u" end,
        waitFn = function() end,
        randomFn = function() return 0 end,
        getPlaceVersion = function() return 1 end,
        getServerJobId = function() return "job_1" end,
        maxConcurrentUrgentDispatches = 8,
    })
    for i = 1, 10 do
        local uid = 4000 + i
        local key = StorageKeyUtility.BuildPlayerKey(uid)
        controls.SeedEntry(key, makeActiveRecord(uid, 2, "op_seed", 1700000000, makeLock("s_" .. i, 1700000000, 1700000000, 1700000300)))
        launchCaller(function()
            return q.EnqueueRelease({
                userId = uid, sessionId = "s_" .. i, expectedBaseRevision = 2, urgency = "Urgent", reason = "ServerShutdown",
            })
        end)
    end
    assert(q.GetCoordinatorDiagnostics().inFlightUrgentCount == 8)
    while #saved > 0 do
        local fn = table.remove(saved, 1)
        fn()
    end
    assert(q.GetCoordinatorDiagnostics().inFlightUrgentCount == 0)
end)

runTest("PSQ-24 Same-version structural equality handles unordered dicts and detects nested mismatches", function()
    local h = makeHarness()
    setupActiveSession(h, OWNER, "sess_A")
    local envA = makeValidEnvelope(26)
    local envB = makeValidEnvelope(26)
    -- Insert keys in different order inside nested table
    envB.characters.char_child1.baseAttributes = {
        Reputation = 15, Persuasion = 15, Charisma = 15, Memory = 15, Willpower = 15,
        Perception = 15, Intelligence = 15, Vitality = 15, Agility = 15, Endurance = 15, Strength = 15,
    }
    local envDiff = DeepCopyUtility.DeepCopy(envA)
    envDiff.characters.char_child1.baseAttributes.Strength = 16

    local cA = launchCaller(function()
        return h.queue.EnqueueSave({ userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, preparedEnvelope = envA, preparedCounters = makeCounters(envA), urgency = "Normal", reason = "Milestone" })
    end)
    local cB = launchCaller(function()
        return h.queue.EnqueueSave({ userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, preparedEnvelope = envB, preparedCounters = makeCounters(envB), urgency = "Normal", reason = "Milestone" })
    end)
    local cDiff = launchCaller(function()
        return h.queue.EnqueueSave({ userId = OWNER, sessionId = "sess_A", expectedBaseRevision = 2, snapshotGeneration = 2, preparedEnvelope = envDiff, preparedCounters = makeCounters(envDiff), urgency = "Normal", reason = "Milestone" })
    end)
    assert(cDiff.done and not cDiff.value.success and cDiff.value.rejectedAsStaleSnapshot)
    h.sched.drain()
    assert(cA.done and cA.value.success)
    assert(cB.done and cB.value.success and cB.value.wasCoalesced)
end)

local total = passed + failed
print(string.format("SUMMARY: %d passed, %d failed, %d total", passed, failed, total))
if failed > 0 then
    error("Stage 4A behavioral tests failed: " .. tostring(failed))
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
