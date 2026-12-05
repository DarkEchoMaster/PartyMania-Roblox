local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("PartyManiaRemotes")
local placeItem = remotes:WaitForChild("PlaceItem")
local partyAction = remotes:WaitForChild("PartyAction")
local notify = remotes:WaitForChild("Notify")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local gui = Instance.new("ScreenGui")
gui.Name = "PartyManiaHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function round(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 10)
    corner.Parent = instance
end

local function makeButton(parent, text, size, position, color)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = color or Color3.fromRGB(45, 56, 82)
    button.Text = text
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.AutoButtonColor = true
    button.Parent = parent
    round(button, 9)
    return button
end

local top = Instance.new("Frame")
top.Size = UDim2.fromOffset(330, 52)
top.Position = UDim2.new(0.5, -165, 0, 18)
top.BackgroundColor3 = Color3.fromRGB(17, 25, 43)
top.Parent = gui
round(top, 12)

local brand = Instance.new("TextLabel")
brand.Size = UDim2.new(1, -20, 1, 0)
brand.Position = UDim2.fromOffset(10, 0)
brand.BackgroundTransparency = 1
brand.Text = "PARTY MANIA  ✦  YOUR HOME, YOUR PARTY"
brand.TextColor3 = Color3.fromRGB(255, 205, 110)
brand.Font = Enum.Font.GothamBold
brand.TextSize = 14
brand.Parent = top

local buildButton = makeButton(gui, "BUILD MODE", UDim2.fromOffset(145, 48), UDim2.new(0, 20, 1, -70), Color3.fromRGB(65, 91, 145))
local partyButton = makeButton(gui, "THROW PARTY", UDim2.fromOffset(145, 48), UDim2.new(1, -165, 1, -70), Color3.fromRGB(160, 76, 135))

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(250, 360)
panel.Position = UDim2.new(0, 20, 1, -445)
panel.BackgroundColor3 = Color3.fromRGB(17, 25, 43)
panel.Visible = false
panel.Parent = gui
round(panel, 12)

local heading = Instance.new("TextLabel")
heading.Size = UDim2.new(1, -20, 0, 42)
heading.Position = UDim2.fromOffset(10, 4)
heading.BackgroundTransparency = 1
heading.Text = "HOME DESIGN"
heading.TextColor3 = Color3.fromRGB(255, 205, 110)
heading.Font = Enum.Font.GothamBold
heading.TextSize = 17
heading.Parent = panel

local selectedItem
local rotation = 0
local names = { "Sofa", "Bed", "Table", "Lamp", "Plant", "DJBooth", "DanceFloor", "Pool", "HotTub" }
for i, name in ipairs(names) do
    local item = Config.BuildItems[name]
    local button = makeButton(panel, name .. "  •  " .. item.Cost, UDim2.new(1, -20, 0, 31), UDim2.fromOffset(10, 48 + (i - 1) * 34), Color3.fromRGB(40, 57, 78))
    button.TextSize = 12
    button.MouseButton1Click:Connect(function()
        selectedItem = name
        heading.Text = "PLACE: " .. string.upper(name) .. "  (R ROTATES)"
    end)
end

buildButton.MouseButton1Click:Connect(function()
    panel.Visible = not panel.Visible
    if not panel.Visible then selectedItem = nil end
end)
partyButton.MouseButton1Click:Connect(function()
    partyAction:FireServer("StartParty")
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.R then rotation = (rotation + 1) % 4 end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and panel.Visible and selectedItem then
        local mouse = player:GetMouse()
        local hit = mouse.Hit
        if hit then
            local position = hit.Position
            local grid = Config.BuildGrid
            local x = math.floor(position.X / grid + 0.5) * grid
            local z = math.floor(position.Z / grid + 0.5) * grid
            local y = position.Y + (Config.BuildItems[selectedItem].Size.Y / 2)
            placeItem:FireServer(selectedItem, Vector3.new(x, y, z), rotation)
        end
    end
end)

local toast = Instance.new("TextLabel")
toast.Size = UDim2.fromOffset(360, 44)
toast.Position = UDim2.new(0.5, -180, 0, 82)
toast.BackgroundColor3 = Color3.fromRGB(20, 35, 52)
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamBold
toast.TextSize = 14
toast.Visible = false
toast.Parent = gui
round(toast, 10)

notify.OnClientEvent:Connect(function(message)
    toast.Text = tostring(message)
    toast.Visible = true
    task.delay(4, function() toast.Visible = false end)
end)