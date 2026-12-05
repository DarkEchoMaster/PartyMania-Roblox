local Config = {}

Config.PlotCount = 8
Config.PlotSpacing = 180
Config.PlotSize = Vector3.new(140, 2, 140)
Config.StartingCoins = 1200
Config.PartyDuration = 180
Config.MaxPartyGuests = 8
Config.BuildGrid = 2

Config.AITraffic = {
    CarsPerParty = 2,
    CarSpeed = 38,
    BoatSpeed = 30,
    JetSkiSpeed = 48,
}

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

Config.ShopItems = {
    Convertible = { Cost = 8500, Category = "Vehicles", Description = "Your own coastal cruiser car" },
    JetSki = { Cost = 2500, Category = "Vehicles", Description = "Personal jet ski" },
    Speedboat = { Cost = 12000, Category = "Vehicles", Description = "Fast coastal speedboat" },
    Sailboat = { Cost = 28000, Category = "Vehicles", Description = "Relaxing sailing boat" },
    PartyCatamaran = { Cost = 65000, Category = "Vehicles", Description = "Group party boat" },
    LuxuryYacht = { Cost = 150000, Category = "Vehicles", Description = "Luxury ocean yacht" },
    SuperYacht = { Cost = 450000, Category = "Vehicles", Description = "The ultimate floating mansion" },
    LuxuryVilla = { Cost = 50000, Category = "Homes", Description = "Upgrade your starter home" },
    BeachfrontMansion = { Cost = 250000, Category = "Homes", Description = "A spacious beachfront mansion" },
    MegaMansion = { Cost = 1000000, Category = "Homes", Description = "The ultimate coastal estate" },
    GoldenRetriever = { Cost = 3500, Category = "Pets", Description = "A loyal beach companion" },
    Cat = { Cost = 2500, Category = "Pets", Description = "A playful house cat" },
    Parrot = { Cost = 5000, Category = "Pets", Description = "A colorful tropical companion" },
    Turtle = { Cost = 1800, Category = "Pets", Description = "A tiny beach turtle" },
    Dolphin = { Cost = 12000, Category = "Pets", Description = "A rare ocean companion" },
    Smoothie = { Cost = 50, Category = "Drinks", Description = "A refreshing fruit smoothie" },
    FruitJuice = { Cost = 35, Category = "Drinks", Description = "Fresh tropical juice" },
    BubbleTea = { Cost = 75, Category = "Drinks", Description = "Sweet bubble tea" },
    IceCream = { Cost = 60, Category = "Food", Description = "A cool tropical treat" },
    BeachHangout = { Cost = 500, Category = "Parties", Description = "A relaxed beach get-together" },
    PoolParty = { Cost = 1500, Category = "Parties", Description = "A poolside celebration" },
    BirthdayParty = { Cost = 2500, Category = "Parties", Description = "A birthday party package" },
    YachtParty = { Cost = 5000, Category = "Parties", Description = "A yacht party package" },
    MansionParty = { Cost = 10000, Category = "Parties", Description = "A luxury mansion party" },
    BeachFestival = { Cost = 25000, Category = "Parties", Description = "A grand community beach festival" },
}
return Config