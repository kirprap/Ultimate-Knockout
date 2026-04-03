local knit = require(game:GetService("ReplicatedStorage").Packages.Knit)
local trove = require(game:GetService("ReplicatedStorage").Packages.Trove)

local Stats = game:GetService("Stats")
local dataStoreService = game:GetService("DataStoreService")
local CONFIG = {
    ["playerDataStoreName"] = "PlayerData_osdh2jfdh3", -- change this to something unique to avoid conflicts with other games
    DEFAULT_DATA = {
        coins = 0,
        wins = 0,
        kit = "pressure"
    }
}
local DatastoreService = knit.CreateService {
    Name = "DatastoreService",
    Client = {}
}

DatastoreService._tempStore = {} -- We only want to load data once per player, so we can keep it in memory for the duration of their session. This also allows us to avoid hitting DataStore limits on GetAsync/SetAsync calls.
local _trove = trove.new()

function DatastoreService:_loadDataIntoTempStore(player:Player, data:any)
    self._tempStore[player.UserId] = data
    _trove:Add(self._tempStore[player.UserId]) --stored for cleanup when player leaves
end

function DatastoreService:savePlayerData(player:Player)
    local data = self._tempStore[player.UserId]

    local playerDataStore = dataStoreService:GetDataStore(CONFIG.playerDataStoreName)
    local success, err = pcall(function()
        playerDataStore:SetAsync(tostring(player.UserId), data)
    end)
    if not success then
        warn("Failed to save data for player " .. player.Name .. ": " .. tostring(err))
    end
end

function DatastoreService:loadPlayerData(player:Player)
    local playerDataStore = dataStoreService:GetDataStore(CONFIG.playerDataStoreName)
    local success, data = pcall(function()
        return playerDataStore:GetAsync(tostring(player.UserId))
    end)
    if success then
        if data then
            self:_loadDataIntoTempStore(player,data)
            return data
        else
            -- No existing data, initialize with default
            self:_loadDataIntoTempStore(player,CONFIG.DEFAULT_DATA)
            self:savePlayerData(player)
            return CONFIG.DEFAULT_DATA
        end
    else
        warn("Failed to load data for player " .. player.Name .. ": " .. tostring(data))
        self:_loadDataIntoTempStore(player,CONFIG.DEFAULT_DATA)
        self:savePlayerData(player) -- initialize with default data if loading fails
        return CONFIG.DEFAULT_DATA
    end
end

function DatastoreService:requestData(player:Player)
    local data,err  = pcall (function()  local data = self._tempStore[player.UserId]; return data end) -- will use pcall to check if not in table
    if err or (not data) then
        data = self:loadPlayerData(player) -- incase something went wrong the first time, we have a back up
    else 
        return data
    end
end
function DatastoreService.Client:requestData(player:Player) 
    return self.Server:requestData(player) 
end

function DatastoreService:editData(player:Player,data:any)
    self._tempStore[player.UserId] = data
end

function DatastoreService.Client:editData(player:Player,data:any) -- most unsafe function btw
    return self.Server:editData(player,data)
end

function DatastoreService:_playerAdded(player:Player)
    local data = self:loadPlayerData(player)
    print(data)
end

function DatastoreService:_playerRemoving(player:Player)
    local success,err = pcall(self:savePlayerData(player))
    if success and err == nil then
        _trove:Remove(self._tempStore[player.UserId])
        return
    else
        error("Failed to save player data on removing:", err)
    end
end

function DatastoreService:KnitStart()
    local players = game:GetService("Players")
    players.PlayerAdded:Connect(self:_playerAdded())
    players.PlayerRemoving:Connect(self:_playerRemoving())
end