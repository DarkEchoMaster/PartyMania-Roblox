local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local store = DataStoreService:GetDataStore("PartyMania_PlayerData_v1")
local remotes = Instance.new("Folder")
remotes.Name = "PartyManiaRemotes"
remotes.Parent = ReplicatedStorage

local function remote(className, name)
    local object = Instance.new(className)
    object.Name = name
    object.Parent = remotes
    return object
end

local placeItem = remote("RemoteEvent", "PlaceItem")
local partyAction = remote("RemoteEvent", "PartyAction")
local notify = remote("RemoteEvent", "Notify")
local getState = remote("RemoteFunction", "GetState")
local purchaseItem = remote("RemoteEvent", "PurchaseItem")
local claimDaily = remote("RemoteEvent", "ClaimDaily")
local beachActivity = remote("RemoteEvent", "BeachActivity")
local spawnVehicle = remote("RemoteEvent", "SpawnVehicle")
local summonPet = remote("RemoteEvent", "SummonPet")

local playerData = {}
local playerPlots = {}
local plotModels = {}
local partyActive = {}
local activityCooldown = {}
local activeVehicles = {}
local activePets = {}

local function makePart(parent, name, size, position, color, material, anchored)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Anchored = anchored ~= false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = parent
    return part
end

local function createStarterHouse(plot, origin, tier)
    local styles = {
        [1] = {Name="StarterHome", Width=52, Depth=42, Height=18, Wall=Color3.fromRGB(238,238,232), Roof=Color3.fromRGB(48,57,76)},
        [2] = {Name="LuxuryVilla", Width=62, Depth=48, Height=22, Wall=Color3.fromRGB(235,225,205), Roof=Color3.fromRGB(54,78,91)},
        [3] = {Name="BeachfrontMansion", Width=70, Depth=54, Height=26, Wall=Color3.fromRGB(245,239,224), Roof=Color3.fromRGB(42,57,76)},
        [4] = {Name="MegaMansion", Width=78, Depth=58, Height=30, Wall=Color3.fromRGB(232,235,232), Roof=Color3.fromRGB(34,45,62)},
    }
    local level = math.clamp(tonumber(tier) or 1, 1, 4)
    local style = styles[level]
    local w, d, h = style.Width, style.Depth, style.Height
    local house = Instance.new("Model")
    house.Name = style.Name
    house:SetAttribute("HomeTier", level)
    house.Parent = plot
    makePart(house,"Floor",Vector3.new(w,1,d),origin+Vector3.new(0,3,-22),Color3.fromRGB(224,220,207))
    makePart(house,"BackWall",Vector3.new(w,h,2),origin+Vector3.new(0,3+h/2,-22-d/2),style.Wall)
    makePart(house,"LeftWall",Vector3.new(2,h,d),origin+Vector3.new(-w/2,3+h/2,-22),style.Wall)
    makePart(house,"RightWall",Vector3.new(2,h,d),origin+Vector3.new(w/2,3+h/2,-22),style.Wall)
    makePart(house,"FrontLeft",Vector3.new(w*0.34,h,2),origin+Vector3.new(-w*0.33,3+h/2,-22+d/2),style.Wall)
    makePart(house,"FrontRight",Vector3.new(w*0.34,h,2),origin+Vector3.new(w*0.33,3+h/2,-22+d/2),style.Wall)
    makePart(house,"Roof",Vector3.new(w+6,2,d+6),origin+Vector3.new(0,4+h,-22),style.Roof)
    makePart(house,"Door",Vector3.new(8,math.min(15,h-2),1),origin+Vector3.new(0,3+math.min(15,h-2)/2,-22+d/2+0.6),Color3.fromRGB(118,83,60))
    for _,side in ipairs({-1,1}) do
        makePart(house,"Window",Vector3.new(9,8,0.5),origin+Vector3.new(side*w*0.29,3+h*0.65,-22+d/2+0.7),Color3.fromRGB(104,191,218),Enum.Material.Glass)
    end
    if level>=2 then makePart(house,"Balcony",Vector3.new(w*0.48,1,8),origin+Vector3.new(0,15,-22+d/2+6),Color3.fromRGB(205,205,195),Enum.Material.Concrete) end
    if level>=3 then
        makePart(house,"PoolDeck",Vector3.new(22,1,14),origin+Vector3.new(w/2+7,1.5,-18),Color3.fromRGB(225,220,205),Enum.Material.Concrete)
        local pool=makePart(house,"PrivatePool",Vector3.new(18,1,10),origin+Vector3.new(w/2+7,2.2,-18),Color3.fromRGB(64,190,220),Enum.Material.Glass)
        pool.Transparency=0.25; pool.CanCollide=false
    end
    return house
end

local function upgradeHouse(player, tier)
    local index=player:GetAttribute("PlotIndex")
    local info=index and plotModels[index]
    if not info then return end
    for _,name in ipairs({"StarterHome","LuxuryVilla","BeachfrontMansion","MegaMansion"}) do
        local old=info.Model:FindFirstChild(name)
        if old then old:Destroy() end
    end
    createStarterHouse(info.Model,info.Origin,tier)
end

local function createCoastalScenery(parent, origin, index)
    local rng = Random.new(9000 + index)

    -- Sandy shoreline directly beyond each player's lawn.
    makePart(parent, "BeachSand", Vector3.new(Config.PlotSpacing, 2, 62), origin + Vector3.new(0, 0.2, 105), Color3.fromRGB(226, 202, 151), Enum.Material.Sand)
    makePart(parent, "WetShoreline", Vector3.new(Config.PlotSpacing, 0.5, 12), origin + Vector3.new(0, 1.1, 137), Color3.fromRGB(196, 187, 145), Enum.Material.Sand)

    -- Shallow turquoise water and deeper blue ocean beyond the beach.
    local water = makePart(parent, "CoastalWater", Vector3.new(Config.PlotSpacing + 24, 2, 180), origin + Vector3.new(0, -1.4, 232), Color3.fromRGB(45, 174, 205), Enum.Material.Glass)
    water.Transparency = 0.28
    water.CanCollide = false
    local deepWater = makePart(parent, "DeepOcean", Vector3.new(Config.PlotSpacing + 24, 4, 220), origin + Vector3.new(0, -4, 422), Color3.fromRGB(28, 105, 155), Enum.Material.Glass)
    deepWater.Transparency = 0.18
    deepWater.CanCollide = false

    -- Long grassy headland and layered cliff wall behind the homes.
    makePart(parent, "CliffBase", Vector3.new(Config.PlotSpacing + 8, 30, 18), origin + Vector3.new(0, 14, -91), Color3.fromRGB(111, 104, 87), Enum.Material.Rock)
    makePart(parent, "CliffGrassTop", Vector3.new(Config.PlotSpacing + 12, 5, 24), origin + Vector3.new(0, 31, -94), Color3.fromRGB(88, 145, 83), Enum.Material.Grass)
    for side = -1, 1, 2 do
        local x = side * 76
        makePart(parent, "GrasslandRise", Vector3.new(28, 12, 64), origin + Vector3.new(x, 5, -20), Color3.fromRGB(92, 157, 91), Enum.Material.Grass)
        makePart(parent, "CliffFace", Vector3.new(24, 20, 18), origin + Vector3.new(x, 11, -70), Color3.fromRGB(125, 116, 96), Enum.Material.Rock)
    end

    -- Chunky rock outcrops and palms give the coast a playful Roblox look.
    for i = 1, 7 do
        local x = rng:NextNumber(-82, 82)
        local z = rng:NextNumber(78, 126)
        local rock = makePart(parent, "BeachRock", Vector3.new(rng:NextInteger(4, 9), rng:NextInteger(3, 7), rng:NextInteger(4, 8)), origin + Vector3.new(x, 2, z), Color3.fromRGB(124, 127, 116), Enum.Material.Rock)
        rock.Orientation = Vector3.new(0, rng:NextInteger(0, 180), rng:NextInteger(-8, 8))
    end

    for _, x in ipairs({-64, 64}) do
        local z = 88 + rng:NextInteger(0, 24)
        makePart(parent, "PalmTrunk", Vector3.new(3, 18, 3), origin + Vector3.new(x, 10, z), Color3.fromRGB(126, 91, 57), Enum.Material.Wood)
        for leaf = 1, 5 do
            local angle = (leaf / 5) * math.pi * 2
            local frond = makePart(parent, "PalmFrond", Vector3.new(3, 2, 15), origin + Vector3.new(x + math.cos(angle) * 6, 19, z + math.sin(angle) * 6), Color3.fromRGB(55, 143, 76), Enum.Material.Grass)
            frond.Orientation = Vector3.new(0, math.deg(angle), -12)
        end
    end

    -- Small grassy mounds soften the transition from plots to the cliff.
    for i = 1, 5 do
        local x = rng:NextNumber(-70, 70)
        local z = rng:NextNumber(-82, -58)
        local mound = makePart(parent, "GrassMound", Vector3.new(rng:NextInteger(12, 24), rng:NextInteger(4, 8), rng:NextInteger(12, 22)), origin + Vector3.new(x, 3, z), Color3.fromRGB(91, 151, 85), Enum.Material.Grass)
        mound.Orientation = Vector3.new(0, rng:NextInteger(0, 180), 0)
    end
end

local function makePlot(index)
    local origin = Vector3.new((index - 1) * Config.PlotSpacing, 0, 0)
    local model = Instance.new("Model")
    model.Name = "Plot_" .. index
    model:SetAttribute("PlotIndex", index)
    model.Parent = workspace:FindFirstChild("PlayerPlots") or workspace
    makePart(model, "Ground", Config.PlotSize, origin + Vector3.new(0, 0, 0), Color3.fromRGB(83, 155, 102), Enum.Material.Grass)
    createCoastalScenery(model, origin, index)
    makePart(model, "Driveway", Vector3.new(30, 0.4, 24), origin + Vector3.new(0, 1.2, 57), Color3.fromRGB(105, 108, 112), Enum.Material.Concrete)
    createStarterHouse(model, origin, 1)
    local sign = makePart(model, "PlotSign", Vector3.new(16, 8, 1), origin + Vector3.new(0, 7, 70), Color3.fromRGB(32, 43, 62))
    sign.CanCollide = false
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(220, 60)
    gui.StudsOffset = Vector3.new(0, 6, 0)
    gui.AlwaysOnTop = true
    gui.Parent = sign
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "AVAILABLE HOME"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = gui
    plotModels[index] = { Model = model, Origin = origin, Sign = label }
end

local folder = Instance.new("Folder")
folder.Name = "PlayerPlots"
folder.Parent = workspace
for i = 1, Config.PlotCount do makePlot(i) end

local function createBeachAccessPaths()
    for i = 1, Config.PlotCount do
        local origin = plotModels[i].Origin
        local path = makePart(folder, "BeachAccessPath_" .. i, Vector3.new(12, 0.35, 52), origin + Vector3.new(0, 1.25, 112), Color3.fromRGB(207, 190, 157), Enum.Material.Sand)
        path.CanCollide = true
    end
end

local function createCommunityResort()
    local resort = Instance.new("Folder")
    resort.Name = "CommunityBeachResort"
    resort.Parent = workspace

    local centerX = ((Config.PlotCount - 1) * Config.PlotSpacing) / 2
    local function part(name, size, offset, color, material)
        return makePart(resort, name, size, Vector3.new(centerX + offset.X, offset.Y, offset.Z), color, material)
    end

    -- A continuous public boardwalk follows the shoreline behind the private beaches.
    part("CoastalBoardwalk", Vector3.new(Config.PlotCount * Config.PlotSpacing + 20, 1.5, 18), Vector3.new(0, 1.4, 148), Color3.fromRGB(151, 108, 73), Enum.Material.WoodPlanks)
    for side = -1, 1, 2 do
        part("BoardwalkRail", Vector3.new(Config.PlotCount * Config.PlotSpacing + 20, 3, 1), Vector3.new(0, 3.5, 138 + side * 9), Color3.fromRGB(105, 75, 55), Enum.Material.Wood)
    end

    -- Pier extends into the ocean with lamps and seating.
    part("PierDeck", Vector3.new(24, 1.5, 70), Vector3.new(0, 1.5, 195), Color3.fromRGB(143, 101, 69), Enum.Material.WoodPlanks)
    for _, x in ipairs({-10, 10}) do
        for _, z in ipairs({168, 190, 212, 234}) do
            part("PierPost", Vector3.new(2, 9, 2), Vector3.new(x, -2, z), Color3.fromRGB(91, 70, 54), Enum.Material.Wood)
        end
    end
    for _, z in ipairs({170, 220}) do
        for _, x in ipairs({-9, 9}) do
            local lamp = part("PierLamp", Vector3.new(2, 8, 2), Vector3.new(x, 6, z), Color3.fromRGB(70, 65, 54), Enum.Material.Metal)
            local light = Instance.new("PointLight")
            light.Color = Color3.fromRGB(255, 220, 155)
            light.Brightness = 1.4
            light.Range = 22
            light.Parent = lamp
        end
    end

    -- Public beach club pavilion.
    part("BeachClubDeck", Vector3.new(76, 1.5, 46), Vector3.new(0, 1.3, 88), Color3.fromRGB(225, 213, 186), Enum.Material.WoodPlanks)
    part("BeachClubBackWall", Vector3.new(68, 18, 2), Vector3.new(0, 11, 68), Color3.fromRGB(246, 239, 222))
    part("BeachClubLeftWall", Vector3.new(2, 18, 38), Vector3.new(-34, 11, 88), Color3.fromRGB(246, 239, 222))
    part("BeachClubRightWall", Vector3.new(2, 18, 38), Vector3.new(34, 11, 88), Color3.fromRGB(246, 239, 222))
    part("BeachClubRoof", Vector3.new(82, 2, 50), Vector3.new(0, 21, 88), Color3.fromRGB(43, 64, 78), Enum.Material.Slate)
    part("DJStage", Vector3.new(20, 3, 10), Vector3.new(0, 3.5, 77), Color3.fromRGB(54, 50, 88), Enum.Material.Metal)
    local sign = part("BeachClubSign", Vector3.new(30, 7, 1), Vector3.new(0, 15, 66), Color3.fromRGB(31, 53, 69), Enum.Material.SmoothPlastic)
    local signGui = Instance.new("BillboardGui")
    signGui.Size = UDim2.fromOffset(280, 70)
    signGui.AlwaysOnTop = true
    signGui.Parent = sign
    local signText = Instance.new("TextLabel")
    signText.Size = UDim2.fromScale(1, 1)
    signText.BackgroundTransparency = 1
    signText.Text = "PARTY MANIA BEACH CLUB"
    signText.TextColor3 = Color3.fromRGB(255, 218, 145)
    signText.Font = Enum.Font.GothamBold
    signText.TextScaled = true
    signText.Parent = signGui

    -- Public resort pool with a shallow deck, water surface, and loungers.
    part("CommunityPoolRim", Vector3.new(58, 2, 34), Vector3.new(0, 2, 116), Color3.fromRGB(238, 238, 224), Enum.Material.Concrete)
    local poolWater = part("CommunityPoolWater", Vector3.new(52, 1, 28), Vector3.new(0, 2.8, 116), Color3.fromRGB(64, 190, 220), Enum.Material.Glass)
    poolWater.Transparency = 0.25
    poolWater.CanCollide = false
    for _, x in ipairs({-38, 38}) do
        for _, z in ipairs({104, 128}) do
            local lounger = part("PoolLounger", Vector3.new(7, 2, 3), Vector3.new(x, 2.2, z), Color3.fromRGB(247, 239, 218), Enum.Material.SmoothPlastic)
            lounger.Orientation = Vector3.new(0, x < 0 and 20 or -20, 0)
        end
    end

    -- Decorative palms and a public dance floor make the resort a recognizable meeting point.
    for _, x in ipairs({-52, 52}) do
        part("ResortPalmTrunk", Vector3.new(3, 17, 3), Vector3.new(x, 9, 105), Color3.fromRGB(126, 91, 57), Enum.Material.Wood)
        for leaf = 1, 5 do
            local angle = leaf * math.pi * 2 / 5
            local frond = part("ResortPalmLeaf", Vector3.new(3, 2, 14), Vector3.new(x + math.cos(angle) * 6, 17, 105 + math.sin(angle) * 6), Color3.fromRGB(55, 143, 76), Enum.Material.Grass)
            frond.Orientation = Vector3.new(0, math.deg(angle), -12)
        end
    end
    local dance = part("PublicDanceFloor", Vector3.new(28, 1, 22), Vector3.new(0, 2.2, 57), Color3.fromRGB(93, 76, 155), Enum.Material.Neon)
    dance.Transparency = 0.12
end

-- A continuous neighborhood lane connects each driveway to the coastal road.
local function createNeighborhoodRoad()
    local centerX = ((Config.PlotCount - 1) * Config.PlotSpacing) / 2
    local road = makePart(folder, "NeighborhoodRoad",
        Vector3.new(Config.PlotCount * Config.PlotSpacing + 24, 0.6, 10),
        Vector3.new(centerX, 1.15, 72),
        Color3.fromRGB(66, 70, 76), Enum.Material.Asphalt)
    road.CanCollide = true
    for index = 1, Config.PlotCount do
        local origin = plotModels[index].Origin
        for _, xOffset in ipairs({-10, 10}) do
            local marking = makePart(folder, "RoadMarking",
                Vector3.new(1, 0.08, 3), origin + Vector3.new(xOffset, 1.48, 72),
                Color3.fromRGB(236, 222, 170), Enum.Material.Neon)
            marking.CanCollide = false
        end
    end
end

createNeighborhoodRoad()
createBeachAccessPaths()
createCommunityResort()

local function assignPlot(player)
    for index, info in ipairs(plotModels) do
        if not playerPlots[index] then
            playerPlots[index] = player
            player:SetAttribute("PlotIndex", index)
            info.Sign.Text = player.DisplayName .. "'s HOME"
            return index
        end
    end
    return nil
end

local function loadData(player)
    local data = { Coins = Config.StartingCoins, Popularity = 0, Placed = {}, Inventory = {}, LastDaily = 0, HomeTier = 1 }
    local ok, saved = pcall(function() return store:GetAsync("u_" .. player.UserId) end)
    if ok and type(saved) == "table" then
        data.Coins = tonumber(saved.Coins) or Config.StartingCoins
        data.Popularity = tonumber(saved.Popularity) or 0
        data.Placed = type(saved.Placed) == "table" and saved.Placed or {}
        data.Inventory = type(saved.Inventory) == "table" and saved.Inventory or {}
        data.LastDaily = tonumber(saved.LastDaily) or 0
        data.HomeTier = math.clamp(tonumber(saved.HomeTier) or 1, 1, 4)
    end
    playerData[player.UserId] = data
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player
    local coins = Instance.new("IntValue")
    coins.Name = "Coins"
    coins.Value = data.Coins
    coins.Parent = leaderstats
    local popularity = Instance.new("IntValue")
    popularity.Name = "Popularity"
    popularity.Value = data.Popularity
    popularity.Parent = leaderstats
end

local function saveData(player)
    local data = playerData[player.UserId]
    if not data then return end
    local stats = player:FindFirstChild("leaderstats")
    if stats then
        data.Coins = stats.Coins.Value
        data.Popularity = stats.Popularity.Value
    end
    pcall(function() store:SetAsync("u_" .. player.UserId, data) end)
end

local function getPlotOrigin(player)
    local index = player:GetAttribute("PlotIndex")
    return index and plotModels[index] and plotModels[index].Origin
end

local partyTransport = {}

local function vehiclePart(model, name, size, localCFrame, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Anchored = true
    part.CanCollide = false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    if shape then part.Shape = shape end
    part.CFrame = localCFrame
    part.Parent = model
    return part
end

local function restorePlacedItems(player)
    local data=playerData[player.UserId]
    local index=player:GetAttribute("PlotIndex")
    local info=index and plotModels[index]
    if not data or not info then return end
    local folder=Instance.new("Folder"); folder.Name="PlacedItems"; folder.Parent=info.Model
    for _,record in ipairs(data.Placed or {}) do
        local item=Config.BuildItems[record.Name]
        if item and type(record.X)=="number" and type(record.Y)=="number" and type(record.Z)=="number" then
            local part=makePart(folder,record.Name,item.Size,info.Origin+Vector3.new(record.X,record.Y,record.Z),item.Color,record.Name=="Pool" and Enum.Material.Glass or Enum.Material.SmoothPlastic)
            part:SetAttribute("OwnerUserId",player.UserId); part:SetAttribute("ItemName",record.Name); part:SetAttribute("Cost",item.Cost)
            part.Orientation=Vector3.new(0,math.clamp(tonumber(record.Rotation) or 0,0,3)*90,0)
            if record.Name=="Pool" or record.Name=="HotTub" then part.Transparency=0.28; part.CanCollide=true end
        end
    end
end

local function buildOwnedVehicle(player, vehicleName)
    local origin=getPlotOrigin(player)
    local data=playerData[player.UserId]
    if not origin or not data or (data.Inventory[vehicleName] or 0)<1 then notify:FireClient(player,"You need to own this vehicle first."); return end
    local kinds={Convertible="Car",JetSki="JetSki",Speedboat="Boat",Sailboat="Boat",PartyCatamaran="Boat",LuxuryYacht="Yacht",SuperYacht="Yacht"}
    local kind=kinds[vehicleName]
    if not kind then return end
    if activeVehicles[player.UserId] then activeVehicles[player.UserId]:Destroy() end
    local model=Instance.new("Model"); model.Name="Owned_"..vehicleName; model:SetAttribute("OwnerUserId",player.UserId); model.Parent=workspace
    local size=kind=="JetSki" and Vector3.new(4,1.5,8) or Vector3.new(10,2,kind=="Yacht" and 28 or 18)
    local root=vehiclePart(model,"Chassis",size,CFrame.new(),kind=="Car" and Color3.fromRGB(65,115,180) or (kind=="JetSki" and Color3.fromRGB(245,125,55) or Color3.fromRGB(35,105,145)),Enum.Material.Metal)
    model.PrimaryPart=root
    if kind=="Car" then
        vehiclePart(model,"Cabin",Vector3.new(6,3,6),CFrame.new(0,2.2,-1),Color3.fromRGB(130,194,210),Enum.Material.Glass)
        for _,x in ipairs({-4.2,4.2}) do for _,z in ipairs({-4,4}) do vehiclePart(model,"Wheel",Vector3.new(1.2,2.8,2.8),CFrame.new(x,-1,z),Color3.fromRGB(30,32,35),Enum.Material.Rubber,Enum.PartType.Cylinder) end end
    elseif kind=="JetSki" then
        vehiclePart(model,"SeatBack",Vector3.new(2,1.5,2),CFrame.new(0,1.2,1),Color3.fromRGB(35,39,45),Enum.Material.Leather)
        vehiclePart(model,"Handlebars",Vector3.new(3,0.25,0.25),CFrame.new(0,1.5,-2),Color3.fromRGB(40,43,48),Enum.Material.Metal)
    else
        vehiclePart(model,"Deck",Vector3.new(size.X-2,0.6,size.Z*0.55),CFrame.new(0,1.2,2),Color3.fromRGB(236,225,202),Enum.Material.WoodPlanks)
        vehiclePart(model,"Cabin",Vector3.new(6,3.5,6),CFrame.new(0,3,-3),Color3.fromRGB(239,241,235),Enum.Material.SmoothPlastic)
    end
    local seat=Instance.new("VehicleSeat"); seat.Name="DriverSeat"; seat.Size=Vector3.new(2,1,2); seat.CFrame=CFrame.new(0,2.2,0); seat.Anchored=true; seat.CanCollide=false; seat.Parent=model
    local weld=Instance.new("WeldConstraint"); weld.Part0=root; weld.Part1=seat; weld.Parent=seat
    local spawn=kind=="Car" and origin+Vector3.new(0,4,57) or origin+Vector3.new(0,2,190)
    model:PivotTo(CFrame.new(spawn)); activeVehicles[player.UserId]=model
    task.spawn(function()
        while model.Parent and activeVehicles[player.UserId]==model do
            local humanoid=seat.Occupant
            if humanoid then
                local driver=humanoid.Parent and Players:GetPlayerFromCharacter(humanoid.Parent)
                if driver~=player then humanoid.Sit=false
                else
                    local speed=kind=="Car" and 0.95 or (kind=="JetSki" and 1.05 or 0.72)
                    local pivot=model:GetPivot()
                    local yaw=-seat.SteerFloat*0.035
                    local moved=pivot*CFrame.Angles(0,yaw,0)*CFrame.new(0,0,-seat.ThrottleFloat*speed)
                    model:PivotTo(CFrame.new(moved.Position.X,spawn.Y,moved.Position.Z)*(moved-moved.Position))
                end
            end
            task.wait(0.03)
        end
    end)
    notify:FireClient(player,vehicleName.." spawned. Sit in the driver seat to drive.")
end

local function spawnPetForPlayer(player, petName)
    local data=playerData[player.UserId]
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if not data or not root or (data.Inventory[petName] or 0)<1 then notify:FireClient(player,"You need to own that pet first."); return end
    if activePets[player.UserId] then activePets[player.UserId]:Destroy() end
    local colors={GoldenRetriever=Color3.fromRGB(194,151,82),Cat=Color3.fromRGB(95,95,105),Parrot=Color3.fromRGB(55,185,110),Turtle=Color3.fromRGB(75,145,95),Dolphin=Color3.fromRGB(90,175,205)}
    local color=colors[petName] or Color3.fromRGB(180,180,180)
    local pet=Instance.new("Model"); pet.Name="Pet_"..petName; pet.Parent=workspace
    local body=vehiclePart(pet,"Body",Vector3.new(2.5,1.7,3),CFrame.new(),color,Enum.Material.SmoothPlastic); pet.PrimaryPart=body
    vehiclePart(pet,"Head",Vector3.new(1.6,1.5,1.5),CFrame.new(0,0.7,-1.7),color,Enum.Material.SmoothPlastic)
    for _,x in ipairs({-0.4,0.4}) do vehiclePart(pet,"Eye",Vector3.new(0.2,0.2,0.2),CFrame.new(x,1,-2.35),Color3.new(0,0,0),Enum.Material.Neon) end
    pet:PivotTo(root.CFrame*CFrame.new(3,-2,3)); activePets[player.UserId]=pet
    task.spawn(function()
        while pet.Parent and activePets[player.UserId]==pet and player.Parent do
            local char=player.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart")
            if hrp then pet:PivotTo(pet:GetPivot():Lerp(hrp.CFrame*CFrame.new(3,-2,3),0.16)) end
            task.wait(0.05)
        end
    end)
    notify:FireClient(player,petName.." is following you.")
end

local function buildAICar(parent, name, bodyColor)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    local root = vehiclePart(model, "Chassis", Vector3.new(9, 2, 15), CFrame.new(0, 0, 0), bodyColor, Enum.Material.Metal)
    model.PrimaryPart = root
    vehiclePart(model, "Cabin", Vector3.new(7, 3.2, 7), CFrame.new(0, 2.3, -1), Color3.fromRGB(130, 194, 210), Enum.Material.Glass)
    vehiclePart(model, "Roof", Vector3.new(7.2, 0.5, 7.2), CFrame.new(0, 4.1, -1), bodyColor, Enum.Material.Metal)
    vehiclePart(model, "FrontBumper", Vector3.new(9.2, 0.7, 0.8), CFrame.new(0, -0.35, -7.6), Color3.fromRGB(45, 48, 52), Enum.Material.Metal)
    vehiclePart(model, "RearBumper", Vector3.new(9.2, 0.7, 0.8), CFrame.new(0, -0.35, 7.6), Color3.fromRGB(45, 48, 52), Enum.Material.Metal)
    for _, x in ipairs({-4.7, 4.7}) do
        for _, z in ipairs({-4.8, 4.8}) do
            vehiclePart(model, "Wheel", Vector3.new(1.2, 3.2, 3.2),
                CFrame.new(x, -1, z),
                Color3.fromRGB(32, 34, 38), Enum.Material.Rubber, Enum.PartType.Cylinder)
        end
    end
    for _, x in ipairs({-3, 3}) do
        vehiclePart(model, "Headlight", Vector3.new(1.4, 0.8, 0.25), CFrame.new(x, 0.1, -7.65), Color3.fromRGB(255, 239, 170), Enum.Material.Neon)
    end
    return model
end

local function buildAIBoat(parent, name, jetSki)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    local hullSize = jetSki and Vector3.new(4, 1.5, 8) or Vector3.new(10, 2, 18)
    local hullColor = jetSki and Color3.fromRGB(246, 126, 58) or Color3.fromRGB(35, 105, 145)
    local root = vehiclePart(model, "Hull", hullSize, CFrame.new(0, 0, 0), hullColor, Enum.Material.Metal)
    model.PrimaryPart = root
    if jetSki then
        vehiclePart(model, "Seat", Vector3.new(2.4, 1, 2.8), CFrame.new(0, 1.1, 0.8), Color3.fromRGB(35, 39, 45), Enum.Material.Leather)
        vehiclePart(model, "Handlebars", Vector3.new(3.2, 0.25, 0.25), CFrame.new(0, 1.6, -2.2), Color3.fromRGB(40, 43, 48), Enum.Material.Metal)
    else
        vehiclePart(model, "Deck", Vector3.new(8, 0.6, 10), CFrame.new(0, 1.2, 1.5), Color3.fromRGB(236, 225, 202), Enum.Material.WoodPlanks)
        vehiclePart(model, "Cabin", Vector3.new(6, 3.5, 5), CFrame.new(0, 3.1, -2.5), Color3.fromRGB(239, 241, 235), Enum.Material.SmoothPlastic)
        vehiclePart(model, "Windshield", Vector3.new(5.4, 2, 0.2), CFrame.new(0, 3.4, -5.1), Color3.fromRGB(111, 190, 211), Enum.Material.Glass)
        vehiclePart(model, "Canopy", Vector3.new(7, 0.5, 6), CFrame.new(0, 5, -2.5), Color3.fromRGB(36, 61, 83), Enum.Material.SmoothPlastic)
    end
    return model
end

local function moveVehicle(model, waypoints, speed)
    for index = 1, #waypoints - 1 do
        local from = waypoints[index]
        local to = waypoints[index + 1]
        local distance = (to - from).Magnitude
        local steps = math.max(1, math.ceil(distance / 1.8))
        for step = 1, steps do
            if not model.Parent or not model.PrimaryPart then return end
            local alpha = step / steps
            local position = from:Lerp(to, alpha)
            local direction = (to - from)
            if direction.Magnitude > 0 then
                model:PivotTo(CFrame.lookAt(position, position + direction.Unit))
            end
            task.wait(math.max(0.025, 1.8 / speed))
        end
    end
end

local function spawnPartyTraffic(player)
    local origin = getPlotOrigin(player)
    if not origin then return end
    local trafficFolder = Instance.new("Folder")
    trafficFolder.Name = "PartyTraffic_" .. player.UserId
    trafficFolder.Parent = workspace:FindFirstChild("AITransport") or workspace
    partyTransport[player.UserId] = trafficFolder

    -- Cars approach along the neighborhood lane, turn into the driveway, and park.
    local carColors = {
        Color3.fromRGB(55, 112, 180),
        Color3.fromRGB(190, 75, 65),
        Color3.fromRGB(225, 190, 75),
    }
    for index = 1, Config.AITraffic.CarsPerParty do
        local side = index == 1 and -1 or 1
        local car = buildAICar(trafficFolder, "GuestCar_" .. index, carColors[index] or Color3.fromRGB(80, 145, 115))
        local start = origin + Vector3.new(side * 105, 4.1, 72)
        car:PivotTo(CFrame.new(start))
        local parkX = side * (index == 1 and 7 or 0)
        local route = {
            start,
            origin + Vector3.new(side * 38, 4.1, 72),
            origin + Vector3.new(parkX, 4.1, 57),
        }
        task.spawn(moveVehicle, car, route, Config.AITraffic.CarSpeed)
    end

    -- A small cruiser and a jet ski arrive through the ocean lane and idle offshore.
    local boat = buildAIBoat(trafficFolder, "GuestCruiser", false)
    local boatStart = origin + Vector3.new(-92, 1.5, 275)
    boat:PivotTo(CFrame.new(boatStart))
    task.spawn(moveVehicle, boat, {
        boatStart,
        origin + Vector3.new(-68, 1.5, 235),
        origin + Vector3.new(-28, 1.5, 198),
        origin + Vector3.new(-25, 1.5, 184),
    }, Config.AITraffic.BoatSpeed)

    local jetSki = buildAIBoat(trafficFolder, "GuestJetSki", true)
    local jetStart = origin + Vector3.new(92, 1.5, 285)
    jetSki:PivotTo(CFrame.new(jetStart))
    task.spawn(moveVehicle, jetSki, {
        jetStart,
        origin + Vector3.new(72, 1.5, 245),
        origin + Vector3.new(34, 1.5, 205),
        origin + Vector3.new(22, 1.5, 184),
    }, Config.AITraffic.JetSkiSpeed)
end

local function spawnGuest(player, index)
    local origin = getPlotOrigin(player)
    if not origin then return end
    local guests = plotModels[player:GetAttribute("PlotIndex")].Model:FindFirstChild("PartyGuests")
    if not guests then
        guests = Instance.new("Folder")
        guests.Name = "PartyGuests"
        guests.Parent = plotModels[player:GetAttribute("PlotIndex")].Model
    end
    local description = Instance.new("HumanoidDescription")
    local ok, rig = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
    end)
    if not ok or not rig then return end
    rig.Name = "PartyGuest_" .. index
    rig.Parent = guests
    rig:PivotTo(CFrame.new(origin + Vector3.new(index % 2 == 0 and -8 or 8, 5, 72)))
    local humanoid = rig:FindFirstChildOfClass("Humanoid")
    task.spawn(function()
        local socialSpots = { Vector3.new(-18,4,-20), Vector3.new(18,4,-18), Vector3.new(0,4,8), Vector3.new(-12,4,18), Vector3.new(12,4,18) }
        humanoid:MoveTo(origin + Vector3.new(math.random(-12,12),4,18))
        task.wait(2)
        while partyActive[player.UserId] and rig.Parent and humanoid and humanoid.Health > 0 do
            local spot = socialSpots[math.random(1,#socialSpots)]
            humanoid:MoveTo(origin + spot)
            task.wait(math.random(3,5))
            if math.random() < 0.65 then pcall(function() humanoid:PlayEmote("dance") end) end
            task.wait(math.random(3,6))
        end
        if rig.Parent and humanoid and humanoid.Health > 0 then
            humanoid:MoveTo(origin + Vector3.new(0,4,72))
            task.wait(3)
        end
        if rig.Parent then rig:Destroy() end
    end)
end

placeItem.OnServerEvent:Connect(function(player, itemName, position, rotation)
    local item = Config.BuildItems[itemName]
    local origin = getPlotOrigin(player)
    local data = playerData[player.UserId]
    if not item or not origin or not data or typeof(position) ~= "Vector3" then return end
    local relative = position - origin
    if math.abs(relative.X) > 62 or relative.Z < -62 or relative.Z > 62 or relative.Y < 1 or relative.Y > 45 then return end
    local stats = player:FindFirstChild("leaderstats")
    if not stats or stats.Coins.Value < item.Cost then
        notify:FireClient(player, "You need more coins for that item.")
        return
    end
    stats.Coins.Value -= item.Cost
    local plot = plotModels[player:GetAttribute("PlotIndex")].Model
    local placed = plot:FindFirstChild("PlacedItems") or Instance.new("Folder")
    placed.Name = "PlacedItems"
    placed.Parent = plot
    local part = makePart(placed, itemName, item.Size, position, item.Color, itemName == "Pool" and Enum.Material.Glass or Enum.Material.SmoothPlastic)
    part:SetAttribute("OwnerUserId", player.UserId)
    part:SetAttribute("ItemName", itemName)
    part:SetAttribute("Cost", item.Cost)
    part.Orientation = Vector3.new(0, math.clamp(tonumber(rotation) or 0, 0, 3) * 90, 0)
    if itemName == "Pool" or itemName == "HotTub" then
        part.Transparency = 0.28
        part.CanCollide = true
    end
    table.insert(data.Placed, { Name = itemName, X = relative.X, Y = relative.Y, Z = relative.Z, Rotation = rotation or 0 })
end)


purchaseItem.OnServerEvent:Connect(function(player, itemName)
    local item = Config.ShopItems[itemName]
    local data = playerData[player.UserId]
    local stats = player:FindFirstChild("leaderstats")
    if not item or not data or not stats then return end
    data.Inventory = data.Inventory or {}
    local owned = data.Inventory[itemName] or 0
    local isConsumable = item.Category == "Drinks" or item.Category == "Food" or item.Category == "Parties"
    if not isConsumable and owned > 0 then
        notify:FireClient(player, "You already own " .. itemName .. ".")
        return
    end
    local homeTiers = { LuxuryVilla = 2, BeachfrontMansion = 3, MegaMansion = 4 }
    if homeTiers[itemName] and homeTiers[itemName] <= (data.HomeTier or 1) then
        notify:FireClient(player, "Your current home is already this tier or better.")
        return
    end
    if stats.Coins.Value < item.Cost then
        notify:FireClient(player, "You need " .. (item.Cost - stats.Coins.Value) .. " more coins.")
        return
    end
    stats.Coins.Value -= item.Cost
    data.Inventory[itemName] = owned + 1
    local homeTiers = { LuxuryVilla = 2, BeachfrontMansion = 3, MegaMansion = 4 }
    if homeTiers[itemName] then
        data.HomeTier = math.max(data.HomeTier or 1, homeTiers[itemName])
        upgradeHouse(player, data.HomeTier)
        notify:FireClient(player, "Your home has been upgraded to " .. itemName .. "!")
    elseif item.Category == "Pets" then
        spawnPetForPlayer(player, itemName)
    else
        notify:FireClient(player, "Purchased " .. itemName .. "! It is now in your inventory.")
    end
end)

claimDaily.OnServerEvent:Connect(function(player)
    local data = playerData[player.UserId]
    local stats = player:FindFirstChild("leaderstats")
    if not data or not stats then return end
    local day = math.floor(os.time() / 86400)
    if data.LastDaily == day then
        notify:FireClient(player, "Your daily bonus has already been claimed.")
        return
    end
    data.LastDaily = day
    stats.Coins.Value += 250
    notify:FireClient(player, "Daily bonus claimed: +250 coins!")
end)

beachActivity.OnServerEvent:Connect(function(player, activityName)
    local allowed = { BeachWalk = true, ShellHunt = true, BeachCleanup = true }
    if not allowed[activityName] then return end
    local now = os.clock()
    local previous = activityCooldown[player.UserId] or 0
    if now - previous < 60 then
        notify:FireClient(player, "Try another beach activity in a little while.")
        return
    end
    local origin = getPlotOrigin(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not origin or not root or (root.Position - (origin + Vector3.new(0, 0, 110))).Magnitude > 190 then
        notify:FireClient(player, "Head to the beach to complete an activity.")
        return
    end
    activityCooldown[player.UserId] = now
    local reward = activityName == "BeachCleanup" and 300 or (activityName == "ShellHunt" and 200 or 100)
    local stats = player:FindFirstChild("leaderstats")
    if stats then
        stats.Coins.Value += reward
        notify:FireClient(player, activityName .. " complete! +" .. reward .. " coins.")
    end
end)

partyAction.OnServerEvent:Connect(function(player, action)
    if action ~= "StartParty" or partyActive[player.UserId] then return end
    local origin = getPlotOrigin(player)
    if not origin then return end
    local data = playerData[player.UserId]
    local packageRewards = {
        BeachHangout = 250,
        PoolParty = 600,
        BirthdayParty = 900,
        YachtParty = 1600,
        MansionParty = 3000,
        BeachFestival = 6000,
    }
    local packageName
    if data and data.Inventory then
        for _, name in ipairs({"BeachFestival", "MansionParty", "YachtParty", "BirthdayParty", "PoolParty", "BeachHangout"}) do
            if (data.Inventory[name] or 0) > 0 then
                packageName = name
                data.Inventory[name] -= 1
                break
            end
        end
    end
    partyActive[player.UserId] = true
    spawnPartyTraffic(player)
    local guests = math.min(Config.MaxPartyGuests, 4 + math.floor((player.leaderstats.Popularity.Value or 0) / 10))
    for i = 1, guests do task.delay(i * 1.2, function() spawnGuest(player, i) end) end
    notify:FireClient(player, packageName and ("Your " .. packageName .. " is underway! Guests are arriving.") or "Your party has started! Guests are arriving.")
    task.delay(Config.PartyDuration, function()
        if not partyActive[player.UserId] then return end
        partyActive[player.UserId] = nil
        local traffic = partyTransport[player.UserId]
        if traffic then traffic:Destroy() end
        partyTransport[player.UserId] = nil
        local stats = player:FindFirstChild("leaderstats")
        if stats then
            local bonus = packageName and (packageRewards[packageName] or 0) or 0
            local reward = 250 + bonus
            stats.Coins.Value += reward
            stats.Popularity.Value += 5
            notify:FireClient(player, "Party complete! +" .. reward .. " coins and +5 popularity.")
        end
    end)
end)

spawnVehicle.OnServerEvent:Connect(function(player, vehicleName)
    if type(vehicleName) == "string" then buildOwnedVehicle(player, vehicleName) end
end)
summonPet.OnServerEvent:Connect(function(player, petName)
    if type(petName) == "string" then spawnPetForPlayer(player, petName) end
end)

getState.OnServerInvoke = function(player)
    local data = playerData[player.UserId] or {}
    return { Coins = data.Coins or Config.StartingCoins, Popularity = data.Popularity or 0, PlotIndex = player:GetAttribute("PlotIndex"), Inventory = data.Inventory or {}, ShopItems = Config.ShopItems }
end

Players.PlayerAdded:Connect(function(player)
    loadData(player)
    local index = assignPlot(player)
    if index then
        upgradeHouse(player, playerData[player.UserId].HomeTier or 1)
        restorePlacedItems(player)
    end
    player.CharacterAdded:Connect(function(character)
        local root = character:WaitForChild("HumanoidRootPart", 10)
        local origin = getPlotOrigin(player)
        if root and origin then root.CFrame = CFrame.new(origin + Vector3.new(0, 6, 62)) end
        task.delay(1, function()
            local data = playerData[player.UserId]
            if data and data.Inventory then
                for _, petName in ipairs({"GoldenRetriever","Cat","Parrot","Turtle","Dolphin"}) do
                    if (data.Inventory[petName] or 0) > 0 then
                        spawnPetForPlayer(player, petName)
                        break
                    end
                end
            end
        end)
    end)
    if not index then notify:FireClient(player, "All plots are currently occupied.") end
end)

Players.PlayerRemoving:Connect(function(player)
    saveData(player)
    local index = player:GetAttribute("PlotIndex")
    if index then
        playerPlots[index] = nil
        local info = plotModels[index]
        if info then
            info.Sign.Text = "AVAILABLE HOME"
            local guestsFolder = info.Model:FindFirstChild("PartyGuests")
            if guestsFolder then guestsFolder:Destroy() end
            local placedFolder = info.Model:FindFirstChild("PlacedItems")
            if placedFolder then placedFolder:Destroy() end
        end
    end
    partyActive[player.UserId] = nil
    local traffic = partyTransport[player.UserId]
    if traffic then traffic:Destroy() end
    partyTransport[player.UserId] = nil
    activityCooldown[player.UserId] = nil
    if activeVehicles[player.UserId] then activeVehicles[player.UserId]:Destroy() end
    activeVehicles[player.UserId] = nil
    if activePets[player.UserId] then activePets[player.UserId]:Destroy() end
    activePets[player.UserId] = nil
    playerData[player.UserId] = nil
end)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do saveData(player) end
end)