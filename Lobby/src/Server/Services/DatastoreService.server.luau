local knit = require(game:GetService("ReplicatedStorage").Packages.Knit)

local Players = game:GetService("Players")
local Stats = game:GetService("Stats")
local dataStoreService = game:GetService("DataStoreService")
local CONFIG = {
	["playerDataStoreName"] = "PlayerData_osdh2jfdh3", -- change this to something unique to avoid conflicts with other games
	DEFAULT_DATA = {
		coins = 0,
		wins = 0,
		kit = "pressure",
	},
}
local DatastoreService = knit.CreateService({
	Name = "DatastoreService",
	Client = {},
})

DatastoreService._tempStore = {} -- We only want to load data once per player, so we can keep it in memory for the duration of their session. This also allows us to avoid hitting DataStore limits on GetAsync/SetAsync calls.

function DatastoreService:_loadDataIntoTempStore(player: Player, data: any)
	self._tempStore[player.UserId] = data
end
function DatastoreService:_updateUserToLatestData(player:Player,data:any) -- if we add a new thing to data, this will make sure all players get it
	for k, v in pairs(CONFIG.DEFAULT_DATA) do
    	if data[k] == nil then data[k] = v end
	end
end

function DatastoreService:savePlayerData(player: Player)
	local data = self._tempStore[player.UserId]

	local playerDataStore = dataStoreService:GetDataStore(CONFIG.playerDataStoreName)
	local success, err = pcall(function()
		playerDataStore:SetAsync(tostring(player.UserId), data)
	end)
	if not success then
		warn("Failed to save data for player " .. player.Name .. ": " .. tostring(err))
	end
end

function DatastoreService:loadPlayerData(player: Player)
	local playerDataStore = dataStoreService:GetDataStore(CONFIG.playerDataStoreName)
	local success, data = pcall(function()
		return playerDataStore:GetAsync(tostring(player.UserId))
	end)
	if success then
		if data then
			data = self:_updateUserToLatestData(player,data) -- makesure people have latest data fields
			self:_loadDataIntoTempStore(player, data)
			return data
		else
			-- No existing data, initialize with default
			self:_loadDataIntoTempStore(player, CONFIG.DEFAULT_DATA)
			self:savePlayerData(player)
			return CONFIG.DEFAULT_DATA
		end
	else
		warn("Failed to load data for player " .. player.Name .. ": " .. tostring(data))
		self:_loadDataIntoTempStore(player, CONFIG.DEFAULT_DATA)
		self:savePlayerData(player) -- initialize with default data if loading fails
		return CONFIG.DEFAULT_DATA
	end
end

function DatastoreService:requestData(player: Player)
	local data = self._tempStore[player.UserId]
	return data
end
function DatastoreService.Client:requestData(player: Player)
	return self.Server:requestData(player)
end

function DatastoreService:editData(player: Player, data: any)
	self._tempStore[player.UserId] = data
end

function DatastoreService.Client:editData(player: Player, data: any) -- most unsafe function btw
	return self.Server:editData(player, data)
end

function DatastoreService:_playerAdded(player: Player)
	local data = self:loadPlayerData(player)
	print(data)
end

function DatastoreService:_playerRemoving(player: Player)
	self:savePlayerData(player)
	self._tempStore[player.UserId] = nil
end

function DatastoreService:KnitStart()
	local players = game:GetService("Players")
	for _, player in players:GetChildren() do
		self:_playerAdded(player) -- KnitStart takes some time to load, so in a server restart or in studio, we need to check for players ourselves
	end
	players.PlayerAdded:Connect(function(player) self:_playerAdded(player) end)
	players.PlayerRemoving:Connect(function(player) self:_playerRemoving(player) end)

	task.spawn(function()
		while task.wait(60) do
			for _, player in game:GetService(Players):GetChildren() do
				self:savePlayerData(player) -- autosave functionality
			end
		end
	end)
end
