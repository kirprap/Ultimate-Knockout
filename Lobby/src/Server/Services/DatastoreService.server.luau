local knit = require(game:GetService("ReplicatedStorage").Packages.Knit)

local Players = game:GetService("Players")
local dataStoreService = game:GetService("DataStoreService")

type Data = {
	coins: number,
	wins: number,
	kit: string,
}
type Config = {
	playerDataStoreName: string,
	DEFAULT_DATA: Data,
}

local CONFIG: Config = {
	playerDataStoreName = "PlayerData_osdh2jfdh3",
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

DatastoreService._tempStore = {}

function DatastoreService:_loadDataIntoTempStore(player: Player, data: any)
	self._tempStore[player.UserId] = data
end

function DatastoreService:_updateUserToLatestData(player: Player, data: Data)
	for k, v in pairs(CONFIG.DEFAULT_DATA) do
		if data[k] == nil then
			data[k] = v
		end
	end
	return data
end

function DatastoreService:_isValidChange(oldData: Data, newData: Data)
	if not oldData or not newData then
		return false
	end

	local validChanges = {
		coins = true,
		wins = false,
		kit = true,
	}

	for k in pairs(oldData) do
		if oldData[k] ~= newData[k] then
			if validChanges[k] ~= true then
				return false
			elseif k == "coins" then
				if newData[k] > oldData[k] then --increasing coins should be set by the server
					return false
				end
			end
		end
	end

	return true
end

function DatastoreService:savePlayerData(player: Player)
	local data = self._tempStore[player.UserId]
	if not data then
		warn("No data in tempStore for player " .. player.Name .. ", skipping save.")
		return
	end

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
			data = self:_updateUserToLatestData(player, data)
			self:_loadDataIntoTempStore(player, data)
			return data
		else
			local defaultData = table.clone(CONFIG.DEFAULT_DATA)
			self:_loadDataIntoTempStore(player, defaultData)
			self:savePlayerData(player)
			return defaultData
		end
	else
		warn("Failed to load data for player " .. player.Name .. ": " .. tostring(data))
		-- Use defaults in memory only — do NOT save, in case this is a transient error
		-- and we'd overwrite real data
		local defaultData = table.clone(CONFIG.DEFAULT_DATA)
		self:_loadDataIntoTempStore(player, defaultData)
		return defaultData
	end
end

function DatastoreService:requestData(player: Player)
	return self._tempStore[player.UserId]
end

function DatastoreService.Client:requestData(player: Player)
	return self.Server:requestData(player)
end

function DatastoreService:editData(player: Player, data: Data)
	self._tempStore[player.UserId] = data
end

function DatastoreService.Client:editData(player: Player, data: any)
	if self.Server:_isValidChange(self.Server._tempStore[player.UserId], data) then
		self.Server:editData(player, data)
		return
	else
		error("Hacking in my game is not allowed bro")
	end
end

function DatastoreService:_playerAdded(player: Player)
	local data = self:loadPlayerData(player)
	print(self._tempStore[player.UserId])
end

function DatastoreService:_playerRemoving(player: Player)
	self:savePlayerData(player)
	self._tempStore[player.UserId] = nil
end

function DatastoreService:KnitStart()
	for _, player in Players:GetChildren() do
		self:_playerAdded(player)
	end

	Players.PlayerAdded:Connect(function(player)
		self:_playerAdded(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self:_playerRemoving(player)
	end)

	task.spawn(function()
		while task.wait(60) do
			for _, player in Players:GetChildren() do
				self:savePlayerData(player)
			end
		end
	end)
end

return DatastoreService