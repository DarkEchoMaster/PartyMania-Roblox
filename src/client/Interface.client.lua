local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("PartyManiaRemotes")
local placeItem = remotes:WaitForChild("PlaceItem")
local partyAction = remotes:WaitForChild("PartyAction")
local notify = remotes:WaitForChild("Notify")
local purchaseItem = remotes:WaitForChild("PurchaseItem")
local claimDaily = remotes:WaitForChild("ClaimDaily")
local beachActivity = remotes:WaitForChild("BeachActivity")
local spawnVehicle = remotes:WaitForChild("SpawnVehicle")
local summonPet = remotes:WaitForChild("SummonPet")
local getState = remotes:WaitForChild("GetState")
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
panel.Size = UDim2.new(0, 270, 0, 420)
panel.Position = UDim2.new(0, 16, 1, -505)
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
local function placeAtScreenPoint(screenPoint)
    if not selectedItem then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if player.Character then params.FilterDescendantsInstances = { player.Character } end
    local result = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
    if result then
        local grid = Config.BuildGrid
        local position = result.Position
        local x = math.floor(position.X / grid + 0.5) * grid
        local z = math.floor(position.Z / grid + 0.5) * grid
        local y = position.Y + (Config.BuildItems[selectedItem].Size.Y / 2)
        placeItem:FireServer(selectedItem, Vector3.new(x,y,z), rotation)
    end
end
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

local rotateButton = makeButton(panel, "ROTATE", UDim2.new(0.48, -8, 0, 34), UDim2.new(0, 10, 1, -42), Color3.fromRGB(67, 91, 125))
local placeButton = makeButton(panel, "PLACE SELECTED", UDim2.new(0.48, -8, 0, 34), UDim2.new(0.52, 0, 1, -42), Color3.fromRGB(52, 130, 96))
rotateButton.MouseButton1Click:Connect(function() rotation = (rotation + 1) % 4 end)
placeButton.MouseButton1Click:Connect(function() if selectedItem then heading.Text = "TAP YOUR PLOT TO PLACE" end end)

local shopButton = makeButton(gui, "LIFESTYLE SHOP", UDim2.fromOffset(150, 42), UDim2.new(0, 20, 0, 82), Color3.fromRGB(37, 128, 143))
local dailyButton = makeButton(gui, "DAILY +250", UDim2.fromOffset(150, 42), UDim2.new(0, 20, 0, 132), Color3.fromRGB(173, 125, 54))
local activityButton = makeButton(gui, "BEACH ACTIVITY", UDim2.fromOffset(150, 42), UDim2.new(0, 20, 0, 182), Color3.fromRGB(63, 133, 94))

local shopPanel = Instance.new("Frame")
shopPanel.Size = UDim2.new(0, 340, 0, 440)
shopPanel.Position = UDim2.new(0.5, -170, 0.5, -220)
shopPanel.BackgroundColor3 = Color3.fromRGB(17, 25, 43)
shopPanel.Visible = false
shopPanel.Parent = gui
round(shopPanel, 14)

local shopTitle = Instance.new("TextLabel")
shopTitle.Size = UDim2.new(1, -60, 0, 42)
shopTitle.Position = UDim2.fromOffset(14, 5)
shopTitle.BackgroundTransparency = 1
shopTitle.Text = "LIFESTYLE SHOP"
shopTitle.TextColor3 = Color3.fromRGB(255, 205, 110)
shopTitle.Font = Enum.Font.GothamBold
shopTitle.TextSize = 19
shopTitle.TextXAlignment = Enum.TextXAlignment.Left
shopTitle.Parent = shopPanel

local closeShop = makeButton(shopPanel, "X", UDim2.fromOffset(34, 32), UDim2.new(1, -45, 0, 9), Color3.fromRGB(115, 54, 65))
local shopScroll = Instance.new("ScrollingFrame")
shopScroll.Size = UDim2.new(1, -20, 1, -60)
shopScroll.Position = UDim2.fromOffset(10, 50)
shopScroll.BackgroundTransparency = 1
shopScroll.BorderSizePixel = 0
shopScroll.ScrollBarThickness = 6
shopScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
shopScroll.Parent = shopPanel
local shopLayout = Instance.new("UIListLayout")
shopLayout.Padding = UDim.new(0, 6)
shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
shopLayout.Parent = shopScroll

local function refreshShop()
    local ok, state = pcall(function() return getState:InvokeServer() end)
    if not ok or type(state) ~= "table" then return end
    for _, child in ipairs(shopScroll:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local catalog = state.ShopItems or {}
    local namesInShop = {}
    for name in pairs(catalog) do table.insert(namesInShop, name) end
    table.sort(namesInShop)
    for index, name in ipairs(namesInShop) do
        local item = catalog[name]
        local owned = (state.Inventory and state.Inventory[name]) or 0
        local oneTime = item.Category ~= "Drinks" and item.Category ~= "Food" and item.Category ~= "Parties"
        local label = name .. "  •  " .. item.Cost .. " coins"
        if owned > 0 and item.Category == "Vehicles" then
            label = "SPAWN " .. name
        elseif owned > 0 and item.Category == "Pets" then
            label = "SUMMON " .. name
        elseif oneTime and owned > 0 then
            label = name .. "  •  OWNED"
        elseif owned > 0 then
            label = label .. "  •  x" .. owned
        end
        local button = makeButton(shopScroll, label, UDim2.new(1, -8, 0, 42), UDim2.new(), Color3.fromRGB(40, 57, 78))
        button.LayoutOrder = index
        button.TextSize = 12
        button.MouseButton1Click:Connect(function()
            if owned > 0 and item.Category == "Vehicles" then
                spawnVehicle:FireServer(name)
                return
            elseif owned > 0 and item.Category == "Pets" then
                summonPet:FireServer(name)
                return
            elseif oneTime and owned > 0 then
                return
            end
            purchaseItem:FireServer(name)
            task.delay(0.6, refreshShop)
        end)
    end
    task.defer(function()
        shopScroll.CanvasSize = UDim2.new(0, 0, 0, shopLayout.AbsoluteContentSize.Y + 8)
    end)
end

shopButton.MouseButton1Click:Connect(function()
    shopPanel.Visible = not shopPanel.Visible
    if shopPanel.Visible then refreshShop() end
end)
closeShop.MouseButton1Click:Connect(function() shopPanel.Visible = false end)
dailyButton.MouseButton1Click:Connect(function() claimDaily:FireServer() end)
activityButton.MouseButton1Click:Connect(function() beachActivity:FireServer("ShellHunt") end)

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
            placeItem:FireServer(selectedItem, Vector3.new(x,y,z), rotation)
        end
    end
end)

if UserInputService.TouchEnabled then
    placeButton.Visible = true
    rotateButton.Visible = true
    UserInputService.TouchTapInWorld:Connect(function(screenPoint, processedByUI)
        if processedByUI or not panel.Visible or not selectedItem then return end
        placeAtScreenPoint(screenPoint)
    end)
else
    placeButton.Visible = false
    rotateButton.Visible = false
end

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