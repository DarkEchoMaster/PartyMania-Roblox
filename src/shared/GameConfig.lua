local Config = {}

Config.PlotCount = 8
Config.PlotSpacing = 180
Config.PlotSize = Vector3.new(140, 2, 140)
Config.StartingCoins = 1200
Config.PartyDuration = 180
Config.MaxPartyGuests = 8
Config.BuildGrid = 2

Config.BuildItems = {
    Sofa = { Cost = 120, Size = Vector3.new(12, 5, 5), Color = Color3.fromRGB(93, 118, 151), Category = "Furniture" },
    Bed = { Cost = 180, Size = Vector3.new(12, 3, 18), Color = Color3.fromRGB(180, 190, 205), Category = "Furniture" },
    Table = { Cost = 75, Size = Vector3.new(10, 4, 8), Color = Color3.fromRGB(133, 91, 61), Category = "Furniture" },
    Lamp = { Cost = 65, Size = Vector3.new(2, 9, 2), Color = Color3.fromRGB(255, 220, 130), Category = "Decor" },
    Plant = { Cost = 50, Size = Vector3.new(5, 7, 5), Color = Color3.fromRGB(65, 155, 91), Category = "Decor" },
    DJBooth = { Cost = 350, Size = Vector3.new(14, 6, 6), Color = Color3.fromRGB(85, 65, 145), Category = "Party" },
    DanceFloor = { Cost = 450, Size = Vector3.new(24, 1, 24), Color = Color3.fromRGB(75, 175, 205), Category = "Party" },
    Pool = { Cost = 600, Size = Vector3.new(32, 2, 24), Color = Color3.fromRGB(45, 155, 210), Category = "Outdoor" },
    HotTub = { Cost = 500, Size = Vector3.new(16, 3, 16), Color = Color3.fromRGB(65, 180, 205), Category = "Outdoor" },
}
return Config