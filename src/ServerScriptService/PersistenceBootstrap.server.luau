--!strict

--[[
    PersistenceBootstrap.server
    ---------------------------
    SERVER-ONLY Roblox bootstrap wiring RobloxDataStoreAdapter,
    PlayerPersistenceService, and PersistenceLifecycleController to
    Players.PlayerAdded, Players.PlayerRemoving, and game:BindToClose.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ServerScriptService = script.Parent
local Database = ServerScriptService:WaitForChild("Database")
local Services = ServerScriptService:WaitForChild("Services")

local PersistenceConfig = require(Database:WaitForChild("PersistenceConfig"))
local RobloxDataStoreAdapter = require(Database:WaitForChild("RobloxDataStoreAdapter"))
local PersistenceLifecycleController =
    require(Services:WaitForChild("PersistenceLifecycleController"))
local PlayerPersistenceService = require(Services:WaitForChild("PlayerPersistenceService"))

local scope = if RunService:IsStudio()
    then PersistenceConfig.STUDIO_ISOLATED_SCOPE
    else PersistenceConfig.PRODUCTION_SCOPE

local adapter = RobloxDataStoreAdapter.new({
    dataStoreService = DataStoreService,
    storeName = PersistenceConfig.STORE_NAME,
    scope = scope,
})

local service = PlayerPersistenceService.new({
    adapter = adapter,
    isPlayerPresent = function(userId: number): boolean
        return Players:GetPlayerByUserId(userId) ~= nil
    end,
    onSessionFenced = function(event)
        warn(
            string.format(
                "[Persistence] Session fenced userId=%d sessionId=%s reason=%s",
                event.userId,
                event.sessionId,
                event.reason
            )
        )
    end,
    onPayloadThreshold = function(userId, metrics)
        warn(
            string.format(
                "[Persistence] Payload threshold userId=%d status=%s bytes=%d",
                userId,
                metrics.thresholdStatus,
                metrics.encodedJsonBytes
            )
        )
    end,
    onLog = function(level, message)
        if level == "Error" or level == "Warn" then
            warn("[Persistence][" .. level .. "] " .. message)
        end
    end,
})

local controller = PersistenceLifecycleController.new({
    service = service,
    onPlayerLoadFailed = function(userId, result)
        local player = Players:GetPlayerByUserId(userId)
        if player ~= nil then
            player:Kick(
                "Could not load your save data ("
                    .. result.status
                    .. "). Please rejoin in a moment."
            )
        end
    end,
    onLog = function(level, message)
        if level == "Error" or level == "Warn" then
            warn("[PersistenceLifecycle][" .. level .. "] " .. message)
        end
    end,
})

Players.PlayerAdded:Connect(function(player: Player)
    controller.OnPlayerAdded(player.UserId)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    controller.OnPlayerRemoving(player.UserId)
end)

-- Handle any players who joined before this script finished initializing.
for _, player in Players:GetPlayers() do
    task.spawn(function()
        controller.OnPlayerAdded(player.UserId)
    end)
end

controller.StartHeartbeatLoop()

game:BindToClose(function()
    controller.OnBindToClose(PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS)
end)
