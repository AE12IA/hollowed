--!strict
-- HOLLOWED Studio edition: shared, static configuration.
return {
    TargetPlaceId = 77356854247251,
    AdditionalTestPlaceIds = {}, -- add numeric PlaceIds of owned published test experiences
    Brand = "HOLLOWED",
    ChestPrefix = "ChestPreset_",
    ChestMaxDistance = 2000, -- studs
    ChestMaxHighlights = 30,
    ChestUpdateInterval = 0.15,
    ChestColor = Color3.fromRGB(255, 214, 80),
    DiggingPrefix = "DiggingPoint_",
    DiggingMaxDistance = 2000,
    DiggingMaxHighlights = 30,
    DiggingUpdateInterval = 0.15,
    DiggingColor = Color3.fromRGB(114, 226, 180),
    DefaultKeybind = Enum.KeyCode.RightControl,
    WalkSpeedDefault = 16,
    WalkSpeedMin = 0,
    WalkSpeedMax = 145,
    FlyDefaultSpeed = 100,
    FlyMinSpeed = 0,
    FlyMaxSpeed = 145,
    Themes = {
        Default = {
            Background = Color3.fromRGB(21, 21, 21),
            Panel = Color3.fromRGB(33, 33, 33),
            Elevated = Color3.fromRGB(42, 42, 42),
            Accent = Color3.fromRGB(0, 240, 255),
            Outline = Color3.fromRGB(56, 56, 56),
            Text = Color3.fromRGB(238, 255, 255),
            Muted = Color3.fromRGB(150, 161, 168),
        },
        Nord = {
            Background = Color3.fromRGB(46, 52, 64),
            Panel = Color3.fromRGB(59, 66, 82),
            Elevated = Color3.fromRGB(67, 76, 94),
            Accent = Color3.fromRGB(136, 192, 208),
            Outline = Color3.fromRGB(76, 86, 106),
            Text = Color3.fromRGB(236, 239, 244),
            Muted = Color3.fromRGB(180, 190, 204),
        },
        Dracula = {
            Background = Color3.fromRGB(40, 42, 54),
            Panel = Color3.fromRGB(68, 71, 90),
            Elevated = Color3.fromRGB(77, 80, 99),
            Accent = Color3.fromRGB(255, 121, 198),
            Outline = Color3.fromRGB(98, 114, 164),
            Text = Color3.fromRGB(248, 248, 242),
            Muted = Color3.fromRGB(186, 190, 203),
        },
    },
}
