local Fusion = require(game:GetService("ReplicatedStorage"):WaitForChild("Packages"):WaitForChild("Fusion"))
local Knit = require(game:GetService("ReplicatedStorage"):WaitForChild("Packages"):WaitForChild("Knit"))
local scope = Fusion:scoped()

local RunService = game:GetService("RunService")

local StarterUI = game.Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("StartingGUI")

local buttons = {}

for _, button in pairs(StarterUI:GetChildren()) do
    if button:IsA("ImageButton") then
        buttons[button.Name] = button
    end
end

local time = scope:Value(0)

local RollingUI = Knit.GetController("RollingUI")
local function onRollClicked()
    RollingUI:setVisible(true)
end

RunService.RenderStepped:Connect(function(dt)
    time:set(Fusion.peek(time) + dt)
end)

for name, button in pairs(buttons) do
    local isHovering = scope:Value(false)
    local shakeOffset = scope:Value(0)

    local seed = math.random() * 10
    local basePos = button.Position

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
        button.Position = Fusion.peek(finalPos)
    end)

    if name == "PlayButton" then
        button.MouseButton1Click:Connect(function()
            -- Simple shake effect on click
            for i = 1, 10 do
                shakeOffset:set(math.random(-5, 5))
                task.wait(0.02)
            end
            shakeOffset:set(0)
        end)
    elseif name =="RollButton" then
        button.MouseButton1Click:Connect(function()
            -- Simple shake effect on click
            for i = 1, 10 do
                shakeOffset:set(math.random(-5, 5))
                task.wait(0.02)
            end
            shakeOffset:set(0)
            onRollClicked()
        end)
    end

    -- HOVER EVENTS
    button.MouseEnter:Connect(function()
        isHovering:set(true)
    end)

    button.MouseLeave:Connect(function()
        isHovering:set(false)
    end)
end