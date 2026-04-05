local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Types = require(ReplicatedStorage.modules.types)
local KitsEnum = Types.kitsEnum
local Player = game.Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local DatastoreService = nil
local scope = Fusion:scoped()

local RollingUiController = Knit.CreateController({ Name = "RollingUI" })

RollingUiController.visible = scope:Value(false)
RollingUiController.currentKit = scope:Value("")
RollingUiController.kits = {}
RollingUiController.coins = scope:Value(0)

local COST_PER_ROLL = 10

function RollingUiController:_getData()
	local success, data = DatastoreService:requestData():await()
	if not success or not data then
		return
	end
	return data
end

function RollingUiController:_getKit()
	local data = self:_getData()
	return data.kit
end

function RollingUiController:_getCoins()
	local data = self:_getData()
	return data.coins
end

function RollingUiController:_setData(data: any)
	DatastoreService:editData(data)
	return
end

function RollingUiController:_setupKits()
	local i = 1
	for k in KitsEnum do
		self.kits[i] = tostring(k)
		i += 1
	end
end

function RollingUiController:Roll()
	if self:_getCoins() < COST_PER_ROLL then
		return
	end
	local data = self:_getData()
	local newKit = self.kits[math.random(1, #self.kits)]
	data.kit = newKit
	data.coins = self:_getCoins() - COST_PER_ROLL
	self:_setData(data)
	self.currentKit:set(newKit)
	self.coins:set(data.coins)
end

function RollingUiController:setVisible(visible: boolean)
	self.visible:set(visible)
end

function RollingUiController:KnitInit()
	-- Safe to do here: just wiring up UI bindings to reactive state.
	-- No service calls happen yet.
	self:_setupKits()

	local gui = Player.PlayerGui:WaitForChild("RollingGUI", 5)

	scope:Hydrate(gui)({ Enabled = self.visible })
	scope:Hydrate(gui.Main.CurrentKit)({ Text = self.currentKit })

	scope:Hydrate(gui.Main.CoinsLabel.TextLabel)({
		Text = scope:Computed(function(use)
			return "$" .. tostring(use(self.coins))
		end),
	})

	-- Removed the duplicate declaration
	local kitObserver = scope:Observer(self.currentKit)
	kitObserver:onChange(function()
		local currentKitName = Fusion.peek(self.currentKit)
		local kitData = KitsEnum[currentKitName]

		if not kitData then
			warn("RollingUI: Unknown kit name:", tostring(currentKitName))
			return
		end

		local stats = gui.Main.Stats
		for k, v in kitData do
			local statFrame = stats:FindFirstChild(k)
			if not statFrame then
				warn("RollingUI: No frame found for stat:", k)
				continue
			end

			-- FindFirstChildOfClass searches by type, not by name,
			-- so it's robust regardless of what the TextLabel is named.
			local label = statFrame:FindFirstChildOfClass("TextLabel")
			if not label then
				warn("RollingUI: No TextLabel inside stat frame:", k)
				continue
			end

			label.Text = k .. ": " .. tostring(v)
		end
	end)

	-- BUTTON ANIMATIONS
	local time = scope:Value(0)

	RunService.RenderStepped:Connect(function(dt)
		time:set(Fusion.peek(time) + dt)
	end)

	local rollButton = gui.Main.RollButton
	local isHovering = scope:Value(false)
	local shakeOffset = scope:Value(0)
	local exitButton = gui.Main.ExitButton

	local seed = math.random() * 10
	local basePos = rollButton.Position

	-- FLOATING
	local floatY = scope:Computed(function(use)
		local t = use(time)
		return math.sin(t * 2 + seed) * 5
	end)

	-- HOVER SPRING
	local hoverTarget = scope:Computed(function(use)
		return use(isHovering) and -10 or 0
	end)

	local hoverSpring = scope:Spring(hoverTarget, 25, 0.8)

	-- FINAL POSITION (combining all offsets)
	local finalPos = scope:Computed(function(use)
		local floatOffset = use(floatY)
		local hoverOffset = use(hoverSpring)
		local shakeX = use(shakeOffset)

		return UDim2.new(
			basePos.X.Scale,
			basePos.X.Offset + shakeX,
			basePos.Y.Scale,
			basePos.Y.Offset + floatOffset + hoverOffset
		)
	end)

	-- APPLY REACTIVELY
	scope:Observer(finalPos):onChange(function()
		rollButton.Position = Fusion.peek(finalPos)
	end)

	-- ROLL BUTTON CLICK — shake then roll
	scope:Hydrate(rollButton)({
		[Fusion.OnEvent("Activated")] = function()
			for i = 1, 10 do
				shakeOffset:set(math.random(-5, 5))
				task.wait(0.02)
			end
			shakeOffset:set(0)
			self:Roll()
		end,
	})

	-- HOVER EVENTS
	rollButton.MouseEnter:Connect(function()
		isHovering:set(true)
	end)

	rollButton.MouseLeave:Connect(function()
		isHovering:set(false)
	end)

	scope:Hydrate(exitButton)({
		[Fusion.OnEvent("Activated")] = function()
			self:setVisible(false)
		end
	})
	exitButton.MouseEnter:Connect(function()
		isHovering:set(true)
	end)

	exitButton.MouseLeave:Connect(function()
		isHovering:set(false)
	end)
end

function RollingUiController:KnitStart()
    DatastoreService = Knit.GetService("DatastoreService")

    -- Wait for data to be available before doing anything
    local data = self:_getData()
    if not data then
        warn("RollingUI: Failed to load player data on start")
        return
    end

    self.currentKit:set(data.kit)
    self.coins:set(data.coins)
end

return RollingUiController
