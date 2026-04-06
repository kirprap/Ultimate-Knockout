local knit = require(game:GetService("ReplicatedStorage").Packages.Knit)
local teleportService = game:GetService("TeleportService")
local memoryService = game:GetService("MemoryStoreService")

local CONFIG = {
	["queueTimeout"] = 60,
	["duelsPlaceId"] = "109438879207910",
}

local MatchmakingService = knit.CreateService({
	Name = "MatchmakingService",
	Client = {},
})

MatchmakingService._teleportingPlayers = {} -- fix 1: typo

function MatchmakingService:teleportPlayers(players)
	local accessCode = teleportService:ReserveServer(CONFIG.duelsPlaceId)

	local playerList = {}
	local teleportData = {}

	for teamName, team in pairs(players) do
		teleportData[teamName] = {}

		for _, player in pairs(team) do
			if self._teleportingPlayers[player.UserId] then return end
			table.insert(playerList, player)
			table.insert(teleportData[teamName], player.UserId)
		end
	end

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions.ReservedServerAccessCode = accessCode
	teleportOptions:SetTeleportData(teleportData)

	for _, player in ipairs(playerList) do -- fix 2: correct for loop syntax
		self._teleportingPlayers[player.UserId] = true -- fix 3 & 4: table.insert -> dictionary assign
	end

	local success, err = pcall(function() -- fix 8: wrap in pcall
		teleportService:TeleportPartyAsync(CONFIG.duelsPlaceId, playerList, teleportOptions)
	end)
	if not success then
		warn("Teleport failed:", err)
		for _, player in ipairs(playerList) do
			self._teleportingPlayers[player.UserId] = nil -- clean up on failure
		end
	end
end

function MatchmakingService:matchmake(player)
	local queueKey = "matchmaking_queue"
	local playerEntry = {
		userId = player.UserId,
		timestamp = os.time(),
	}

	local success, result = pcall(function() -- fix 5: correctly capture both return values
		return memoryService:GetSortedMap(queueKey)
	end)

	if not success then
		error("Failed to access matchmaking queue: " .. tostring(result)) -- fix 7: formatted string
		return
	end

	local queueMap = result -- fix 5: result holds the map, not success
end

function MatchmakingService:KnitInit()
	game.Players.PlayerRemoving:Connect(function(plr)
		if self._teleportingPlayers[plr.UserId] then
			self._teleportingPlayers[plr.UserId] = nil -- fix 6: bracket typo
		end
	end)
end

return MatchmakingService