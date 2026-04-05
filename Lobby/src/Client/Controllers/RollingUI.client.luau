local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local Fusion = require(ReplicatedStorage.Packages.Fusion)
local Types = require(ReplicatedStorage.modules.types)
local KitsEnum = Types.kitsEnum
local Player = game.Players.LocalPlayer
local RunService = game:GetService("RunService")
local DatastoreService = nil
local scope = Fusion:scoped()

local RollingUiController = Knit.CreateController({ Name = "RollingUI" })

RollingUiController.visible = scope:Value(false)
RollingUiController.currentKit = scope:Value("")
RollingUiController.kits = {}
RollingUiController.coins = scope:Value(0)
RollingUiController._anim = {}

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

-- ========================
-- INIT (CLEAN NOW)
-- ========================

function RollingUiController:KnitInit()
	self:_setupKits()

	local gui = Player.PlayerGui:WaitForChild("RollingGUI", 5)
	if not gui then
		warn("RollingUI: GUI not found")
		return
	end

	self:_setupUI(gui)
	self:_setupKitObserver(gui)
	self:_setupAnimations(gui)
	self:_setupButtons(gui)
end

-- ========================
-- UI SETUP
-- ========================

function RollingUiController:_setupUI(gui)
	scope:Hydrate(gui)({ Enabled = self.visible })
	scope:Hydrate(gui.Main.CurrentKit)({ Text = self.currentKit })

	scope:Hydrate(gui.Main.CoinsLabel.TextLabel)({
		Text = scope:Computed(function(use)
			return "$" .. tostring(use(self.coins))
		end),
	})
end

-- ========================
-- KIT OBSERVER
-- ========================

function RollingUiController:_setupKitObserver(gui)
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
				warn("RollingUI: No frame for stat:", k)
				continue
			end

			local label = statFrame:FindFirstChildOfClass("TextLabel")
			if not label then
				warn("RollingUI: Missing TextLabel in:", k)
				continue
			end

			label.Text = k .. ": " .. tostring(v)
		end
	end)
end

-- ========================
-- ANIMATIONS
-- ========================

function RollingUiController:_setupAnimations(gui)
	local time = scope:Value(0)

	RunService.RenderStepped:Connect(function(dt)
		time:set(Fusion.peek(time) + dt)
	end)

	local rollButton = gui.Main.RollButton

	local isHovering = scope:Value(false)
	local shakeOffset = scope:Value(0)

	local seed = math.random() * 10
	local basePos = rollButton.Position

	local floatY = scope:Computed(function(use)
		local t = use(time)
		return math.sin(t * 2 + seed) * 5
	end)

	local hoverTarget = scope:Computed(function(use)
		return use(isHovering) and -10 or 0
	end)

	local hoverSpring = scope:Spring(hoverTarget, 25, 0.8)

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

	scope:Observer(finalPos):onChange(function()
		rollButton.Position = Fusion.peek(finalPos)
	end)

	self._anim = {
		isHovering = isHovering,
		shakeOffset = shakeOffset
	}
end

-- ========================
-- BUTTONS
-- ========================

function RollingUiController:_setupButtons(gui)
	local rollButton = gui.Main.RollButton
	local exitButton = gui.Main.ExitButton

	local isHovering = self._anim.isHovering
	local shakeOffset = self._anim.shakeOffset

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

-- ========================
-- START
-- ========================

function RollingUiController:KnitStart()
	DatastoreService = Knit.GetService("DatastoreService")

	local data = self:_getData()
	if not data then
		warn("RollingUI: Failed to load data")
		return
	end

	self.currentKit:set(data.kit)
	self.coins:set(data.coins)
end

return RollingUiController