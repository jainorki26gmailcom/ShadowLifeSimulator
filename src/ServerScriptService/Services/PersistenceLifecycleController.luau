--!strict

--[[
    PersistenceLifecycleController
    ------------------------------
    SERVER-ONLY testable controller wiring Roblox PlayerAdded, PlayerRemoving,
    BindToClose, and periodic heartbeat/autosave stepping to
    PlayerPersistenceService.
]]

local Services = script.Parent
local ServerScriptService = Services.Parent
local Database = ServerScriptService:WaitForChild("Database")
local ServerTypes = ServerScriptService:WaitForChild("Types")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local PlayerPersistenceService = require(Services:WaitForChild("PlayerPersistenceService"))
local PersistenceTypes = require(ServerTypes:WaitForChild("PersistenceTypes"))
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

export type ControllerDependencies = {
    service: PlayerPersistenceService.PlayerPersistenceServiceInstance,
    getFinalEnvelope: ((userId: number) -> ServerCharacterTypes.ServerSaveEnvelope?)?,
    onPlayerLoaded: ((userId: number, result: PersistenceTypes.LoadResult) -> ())?,
    onPlayerLoadFailed: ((userId: number, result: PersistenceTypes.LoadResult) -> ())?,
    onPlayerReleased: ((userId: number, result: PersistenceTypes.SaveResult) -> ())?,
    onLog: ((level: "Info" | "Warn" | "Error", message: string) -> ())?,
    spawnFn: ((fn: () -> ()) -> ())?,
    waitFn: ((seconds: number) -> ())?,
    stepIntervalSeconds: number?,
}

export type PersistenceLifecycleControllerInstance = {
    OnPlayerAdded: (
        userId: number,
        sessionId: PersistenceTypes.SessionId?
    ) -> PersistenceTypes.LoadResult,
    OnPlayerRemoving: (userId: number) -> PersistenceTypes.SaveResult?,
    OnBindToClose: (timeoutSeconds: number?) -> (boolean, number),
    StartHeartbeatLoop: () -> (),
    Stop: () -> (),
    IsRunning: () -> boolean,
}

local PersistenceLifecycleController = {}

local function defaultSpawn(fn: () -> ())
    task.spawn(fn)
end

local function defaultWait(seconds: number)
    task.wait(seconds)
end

function PersistenceLifecycleController.new(
    deps: ControllerDependencies
): PersistenceLifecycleControllerInstance
    assert(typeof(deps) == "table", "deps must be a table.")
    assert(typeof(deps.service) == "table", "deps.service must be a PlayerPersistenceService.")

    local service = deps.service
    local getFinalEnvelope = deps.getFinalEnvelope
    local onPlayerLoaded = deps.onPlayerLoaded
    local onPlayerLoadFailed = deps.onPlayerLoadFailed
    local onPlayerReleased = deps.onPlayerReleased
    local onLog = deps.onLog
    local spawnFn = if deps.spawnFn ~= nil then deps.spawnFn else defaultSpawn
    local waitFn = if deps.waitFn ~= nil then deps.waitFn else defaultWait
    local stepInterval = if deps.stepIntervalSeconds ~= nil then deps.stepIntervalSeconds else 15

    assert(stepInterval > 0, "stepIntervalSeconds must be positive.")

    local running = false
    local shuttingDown = false
    local pendingRemoveUsers: { [number]: boolean } = {}

    local function log(level: "Info" | "Warn" | "Error", message: string)
        if onLog ~= nil then
            pcall(onLog, level, message)
        end
    end

    local function onPlayerAdded(
        userId: number,
        sessionId: PersistenceTypes.SessionId?
    ): PersistenceTypes.LoadResult
        pendingRemoveUsers[userId] = nil
        local result = service.LoadPlayer(userId, sessionId)

        if result.success then
            if pendingRemoveUsers[userId] then
                pendingRemoveUsers[userId] = nil
                local releaseRes =
                    service.ReleasePlayer(userId, nil, "Urgent", "CancelledLoadRelease", true)
                if onPlayerReleased ~= nil then
                    pcall(onPlayerReleased, userId, releaseRes)
                end
                return {
                    success = false,
                    status = "CancelledDisconnect",
                    sessionId = result.sessionId,
                    recordState = nil,
                    envelope = nil,
                    saveRevision = nil,
                    wasMigrated = false,
                    wasCrashRecovery = false,
                    runtimeMetrics = nil,
                    issues = {},
                    errorMessage = "Player removed during load; lease released.",
                }
            end
            if onPlayerLoaded ~= nil then
                pcall(onPlayerLoaded, userId, result)
            end
        else
            log(
                "Warn",
                string.format(
                    "Player load failed userId=%d status=%s err=%s",
                    userId,
                    result.status,
                    tostring(result.errorMessage)
                )
            )
            if onPlayerLoadFailed ~= nil then
                pcall(onPlayerLoadFailed, userId, result)
            end
        end

        return result
    end

    local function onPlayerRemoving(userId: number): PersistenceTypes.SaveResult?
        local diag = service.GetSessionDiagnostics(userId)
        if diag == nil then
            pendingRemoveUsers[userId] = true
            return nil
        end

        if diag.lifecycleState == "Loading" then
            pendingRemoveUsers[userId] = true
            service.CancelLoad(userId)
            return nil
        end

        local finalEnvelope: ServerCharacterTypes.ServerSaveEnvelope? = nil
        if getFinalEnvelope ~= nil and diag.lifecycleState == "ActiveLoaded" then
            finalEnvelope = getFinalEnvelope(userId)
        end

        local reason: PersistenceTypes.SaveReason = if shuttingDown
            then "ServerShutdown"
            else "PlayerDeparture"
        local result = service.ReleasePlayer(userId, finalEnvelope, "Urgent", reason, false)
        if onPlayerReleased ~= nil then
            pcall(onPlayerReleased, userId, result)
        end
        return result
    end

    local function onBindToClose(timeoutSeconds: number?): (boolean, number)
        shuttingDown = true
        running = false
        local bounded = if timeoutSeconds ~= nil
            then timeoutSeconds
            else PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS
        return service.ShutdownAll(bounded)
    end

    local function startHeartbeatLoop()
        if running or shuttingDown then
            return
        end
        running = true
        spawnFn(function()
            while running and not shuttingDown do
                waitFn(stepInterval)
                if not running or shuttingDown then
                    break
                end
                local ok, err = pcall(function()
                    service.Step()
                end)
                if not ok then
                    log("Error", "Persistence heartbeat Step failed: " .. tostring(err))
                end
            end
        end)
    end

    local function stop()
        running = false
    end

    local controller: PersistenceLifecycleControllerInstance = {
        OnPlayerAdded = onPlayerAdded,
        OnPlayerRemoving = onPlayerRemoving,
        OnBindToClose = onBindToClose,
        StartHeartbeatLoop = startHeartbeatLoop,
        Stop = stop,
        IsRunning = function()
            return running
        end,
    }

    return table.freeze(controller)
end

return table.freeze(PersistenceLifecycleController)
