local knit = require(game:GetService("ReplicatedStorage").Packages.Knit)
local teleportService = game:GetService("TeleportService")
local memoryService = game:GetService("MemoryStoreService")

local CONFIG = {
	["queueTimeout"] = 60, -- seconds
	["duelsPlaceId"] = "109438879207910",
}

local MatchmakingService = knit.CreateService({
	Name = "MatchmakingService",
	Client = {}, -- useful for solo queue(?)
})

function MatchmakingService:teleportPlayers(players)
	local accessCode = teleportService:ReserveServer(CONFIG.duelsPlaceId)

	local playerList = {}
	local teleportData = {}

	for teamName, team in pairs(players) do
		teleportData[teamName] = {}

		for _, player in pairs(team) do
			table.insert(playerList, player)
			table.insert(teleportData[teamName], player.UserId)
		end
	end

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions.ReservedServerAccessCode = accessCode
	teleportOptions:SetTeleportData(teleportData)

	teleportService:TeleportPartyAsync(CONFIG.duelsPlaceId, playerList, teleportOptions)
end

function MatchmakingService:matchmake(player)
	local queueKey = "matchmaking_queue"
	local playerEntry = {
		userId = player.UserId,
		timestamp = os.time(),
	}
	local success, err = pcall(function()
		return memoryService:GetSortedMap(queueKey)
	end)
	if err then
		error("Failed to access matchmaking queue:", err)
		return
	end
	local queueMap = success
end

return MatchmakingService
