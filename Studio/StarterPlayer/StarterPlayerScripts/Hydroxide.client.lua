--!strict
-- HOLLOWED Studio bootloader. Place as a LocalScript in StarterPlayerScripts.
-- This is intentionally NOT a loadstring/game:HttpGet executor script.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
if playerGui:FindFirstChild("HOLLOWED_MainWindow") then
    warn("[HOLLOWED] Already running; refusing to create a duplicate session")
    return
end

local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "HOLLOWED_Loading"
loadingGui.ResetOnSpawn = false
loadingGui.IgnoreGuiInset = true
loadingGui.DisplayOrder = 90
loadingGui.Parent = playerGui

local message = Instance.new("TextLabel")
message.Name = "Progress"
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0, 20)
message.Size = UDim2.fromOffset(550, 68)
message.BackgroundColor3 = Color3.fromRGB(21, 21, 21)
message.BorderSizePixel = 0
message.Font = Enum.Font.Code
message.TextColor3 = Color3.fromRGB(0, 240, 255)
message.TextSize = 17
message.TextWrapped = true
message.Text = "HOLLOWED  /  Checking game..."
message.Parent = loadingGui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 7)
corner.Parent = message

local function progress(text)
    message.Text = "HOLLOWED  /  " .. text
end

local root = ReplicatedStorage:WaitForChild("HOLLOWED", 15)
if not root then
    progress("ERROR: ReplicatedStorage.HOLLOWED modules are missing.")
    message.TextColor3 = Color3.fromRGB(255, 115, 115)
    return
end

local okConfig, config = pcall(function()
    return require(root:WaitForChild("Config", 10))
end)
if not okConfig or not config then
    progress("ERROR: Unable to load shared Config.")
    message.TextColor3 = Color3.fromRGB(255, 115, 115)
    return
end

if game.PlaceId ~= config.TargetPlaceId and not RunService:IsStudio()
    and not table.find(config.AdditionalTestPlaceIds or {}, game.PlaceId) then
    progress(string.format(
        "WRONG PLACE  /  Expected %d, received %d. No features loaded.",
        config.TargetPlaceId, game.PlaceId
    ))
    message.TextColor3 = Color3.fromRGB(255, 115, 115)
    return
end

local manager = nil
local mainWindow = nil
local success, err = pcall(function()
    progress("Loading game-specific modules...")
    local GameLoader = require(root:WaitForChild("Main"):WaitForChild("GameLoader"))
    manager = GameLoader.Load(game.PlaceId, progress)

    progress("Building interface and linking controls...")
    local MainWindow = require(root:WaitForChild("GUI"):WaitForChild("ObsidianMainWindow"))
    mainWindow = MainWindow.new(manager, game.PlaceId)
    mainWindow:SetStatus("Ready")

    local featureCount = 0
    for _, featureId in ipairs({
        "ChestESP", "DiggingESP", "ShipwreckESP", "WalkSpeed",
        "FlyClassicStudio", "GroundedFlyExperimental", "ClassicWingsVisuals",
    }) do
        if manager:HasFeature(featureId) then featureCount += 1 end
    end
    progress(string.format("READY  /  %d features registered, 0 enabled.", featureCount))
end)
if not success then
    if mainWindow then
        pcall(function() mainWindow:Destroy() end)
    end
    if manager then
        pcall(function() manager:Cleanup() end)
    end
    progress("ERROR  /  " .. tostring(err))
    message.TextColor3 = Color3.fromRGB(255, 115, 115)
    warn("[HOLLOWED] Initialization error:", err)
    return
end

task.delay(0.8, function()
    if loadingGui.Parent then
        loadingGui:Destroy()
    end
end)

-- When the owning LocalScript is explicitly destroyed, clean up the feature session.
script.Destroying:Connect(function()
    if mainWindow then
        mainWindow:Destroy()
    end
    if manager then
        manager:Cleanup()
    end
    if loadingGui.Parent then
        loadingGui:Destroy()
    end
end)
