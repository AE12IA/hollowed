-- HOLLOWED - bundled standalone Luau client runtime.
-- Generated from the canonical Studio ModuleScripts; GUI and features share one manager.

local Config = (function()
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
    ShipwreckPrefix = "Shipwreck_",
    ShipwreckMaxDistance = 2000,
    ShipwreckMaxHighlights = 30,
    ShipwreckUpdateInterval = 0.15,
    ShipwreckColor = Color3.fromRGB(112, 175, 255),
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
end)()

local Maid = (function()
--!strict
-- Lightweight owner for RBXScriptConnections, Instances and cleanup callbacks.
local Maid = {}
Maid.__index = Maid

function Maid.new()
    return setmetatable({ _items = {} }, Maid)
end

function Maid:Give(item)
    table.insert(self._items, item)
    return item
end

function Maid:Clean()
    for i = #self._items, 1, -1 do
        local item = self._items[i]
        self._items[i] = nil
        local kind = typeof(item)
        if kind == "RBXScriptConnection" then
            item:Disconnect()
        elseif kind == "Instance" then
            item:Destroy()
        elseif kind == "function" then
            item()
        end
    end
end

return Maid
end)()

local FeatureManager = (function()
--!strict
-- The only public interface through which UI code changes feature state.
local FeatureManager = {}
FeatureManager.__index = FeatureManager

function FeatureManager.new()
    return setmetatable({
        _features = {},
        _states = {},
        _closed = false,
        _stateEvent = Instance.new("BindableEvent"),
    }, FeatureManager)
end

function FeatureManager:RegisterFeature(id, controller)
    assert(not self._closed, "FeatureManager is closed")
    assert(type(id) == "string" and id ~= "", "Feature ID required")
    assert(not self._features[id], "Duplicate feature: " .. id)
    assert(type(controller) == "table" and type(controller.Enable) == "function"
        and type(controller.Disable) == "function", "Invalid feature controller")
    if type(controller.Init) == "function" then
        controller:Init()
    end
    self._features[id] = controller
    self._states[id] = false
end

function FeatureManager:GetFeatureSpeed(id)
    local feature = self._features[id]
    if feature and type(feature.GetSpeed) == "function" then
        return feature:GetSpeed()
    end
    return nil
end

function FeatureManager:SetFeatureSpeed(id, speed)
    if self._closed then
        return false, "Feature manager is closed"
    end
    local feature = self._features[id]
    if not feature or type(feature.SetSpeed) ~= "function" then
        return false, "Feature does not support speed: " .. tostring(id)
    end
    local ok, err = pcall(function() feature:SetSpeed(speed) end)
    return ok, ok and nil or tostring(err)
end

-- Optional controller parameter for server-authorized experiments.
function FeatureManager:GetFeatureDebugInfo(id)
    local feature = self._features[id]
    if feature and type(feature.GetDebugInfo) == "function" then
        local ok, info = pcall(function() return feature:GetDebugInfo() end)
        if ok then return info end
    end
    return nil
end

function FeatureManager:GetFeatureTelemetry(id)
    local feature = self._features[id]
    if feature and type(feature.GetTelemetry) == "function" then
        return feature:GetTelemetry()
    end
    return nil, nil
end

function FeatureManager:GetFeatureOffset(id)
    local feature = self._features[id]
    if feature and type(feature.GetOffset) == "function" then
        return feature:GetOffset()
    end
    return nil
end

function FeatureManager:SetFeatureOffset(id, offset)
    if self._closed then return false, "Feature manager is closed" end
    local feature = self._features[id]
    if not feature or type(feature.SetOffset) ~= "function" then
        return false, "Feature does not support offset: " .. tostring(id)
    end
    local ok, err = pcall(function() feature:SetOffset(offset) end)
    return ok, ok and nil or tostring(err)
end

function FeatureManager:HasFeature(id)
    return self._features[id] ~= nil
end

function FeatureManager:GetFeatureState(id)
    return self._states[id] == true
end

function FeatureManager:OnStateChanged(callback)
    return self._stateEvent.Event:Connect(callback)
end

function FeatureManager:SetFeatureState(id, enabled)
    if self._closed then
        return false, "Feature manager is closed"
    end
    local controller = self._features[id]
    if not controller then
        return false, "Unknown feature: " .. tostring(id)
    end
    enabled = enabled == true
    if self._states[id] == enabled then
        return true
    end
    local ok, err = pcall(function()
        if enabled then
            controller:Enable()
        else
            controller:Disable()
        end
    end)
    if not ok then
        if enabled then
            -- A partially initialized feature must not stay alive after an error.
            pcall(function() controller:Disable() end)
        end
        return false, tostring(err)
    end
    self._states[id] = enabled
    self._stateEvent:Fire(id, enabled)
    return true
end

function FeatureManager:EnableFeature(id)
    return self:SetFeatureState(id, true)
end

function FeatureManager:DisableFeature(id)
    return self:SetFeatureState(id, false)
end

function FeatureManager:Cleanup()
    if self._closed then
        return
    end
    for id, controller in pairs(self._features) do
        pcall(function() controller:Disable() end)
        if self._states[id] then
            self._states[id] = false
            self._stateEvent:Fire(id, false)
        end
        if type(controller.Cleanup) == "function" then
            pcall(function() controller:Cleanup() end)
        end
    end
    self._closed = true
    self._stateEvent:Destroy()
    table.clear(self._features)
    table.clear(self._states)
end

return FeatureManager
end)()

local ChestESP = (function()
--!strict
-- Roblox Studio-compatible client-side chest visualizer.
-- Only a feature controller: it does not create its own settings/menu UI.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
-- imported from the bundled local module scope
-- imported from the bundled local module scope

local ChestESP = {}
ChestESP.__index = ChestESP

local function isChest(instance)
    return (instance:IsA("Model") or instance:IsA("BasePart"))
        and instance.Name:sub(1, #Config.ChestPrefix) == Config.ChestPrefix
end

local function findAdornee(chest)
    if chest:IsA("BasePart") then
        return chest
    end
    return chest:FindFirstChildWhichIsA("BasePart", true)
end

local function clearVisuals(data)
    if data.Highlight then
        data.Highlight:Destroy()
        data.Highlight = nil
    end
    if data.Gui then
        data.Gui:Destroy()
        data.Gui = nil
        data.Label = nil
    end
    data.Adornee = nil
end

function ChestESP.new()
    return setmetatable({
        _enabled = false,
        _destroyed = false,
        _connections = Maid.new(),
        _tracked = {}, -- [Instance] = {Adornee, Gui, Label, Highlight, Connection}
        _elapsed = 0,
    }, ChestESP)
end

function ChestESP:Init()
    -- Feature registration must never automatically activate the ESP.
end

function ChestESP:_remove(chest)
    local data = self._tracked[chest]
    if not data then
        return
    end
    self._tracked[chest] = nil
    if data.Connection then
        data.Connection:Disconnect()
        data.Connection = nil
    end
    clearVisuals(data)
end

function ChestESP:_attach(chest)
    local data = self._tracked[chest]
    if not self._enabled or not data then
        return
    end
    if not chest:IsDescendantOf(Workspace) or not isChest(chest) then
        self:_remove(chest)
        return
    end
    local part = findAdornee(chest)
    if not part or not part:IsDescendantOf(Workspace) then
        clearVisuals(data)
        return
    end
    if data.Gui and data.Gui.Parent and data.Adornee == part then
        return
    end

    clearVisuals(data)
    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return -- retry on next update
    end

    local gui = Instance.new("BillboardGui")
    gui.Name = "HollowedChestESP"
    gui.AlwaysOnTop = true
    gui.Adornee = part
    gui.Size = UDim2.fromOffset(112, 42)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    gui.LightInfluence = 0
    gui.MaxDistance = Config.ChestMaxDistance
    gui.ResetOnSpawn = false
    gui.Enabled = false

    local diamond = Instance.new("Frame")
    diamond.Name = "Diamond"
    diamond.AnchorPoint = Vector2.new(0.5, 0)
    diamond.Position = UDim2.fromScale(0.5, 0)
    diamond.Size = UDim2.fromOffset(10, 10)
    diamond.Rotation = 45
    diamond.BackgroundColor3 = Config.ChestColor
    diamond.BorderSizePixel = 0
    diamond.Parent = gui

    local label = Instance.new("TextLabel")
    label.Name = "Distance"
    label.BackgroundTransparency = 1
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 15)
    label.Size = UDim2.fromOffset(112, 22)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Config.ChestColor
    label.TextStrokeTransparency = 0.4
    label.Text = "Chest"
    label.Parent = gui

    gui.Parent = playerGui
    data.Adornee = part
    data.Gui = gui
    data.Label = label
end

function ChestESP:_add(chest)
    if not self._enabled or not isChest(chest)
        or not chest:IsDescendantOf(Workspace) or self._tracked[chest] then
        return
    end
    local data = {}
    self._tracked[chest] = data
    data.Connection = chest.AncestryChanged:Connect(function()
        if not chest:IsDescendantOf(Workspace) then
            self:_remove(chest)
        end
    end)
    self:_attach(chest)
end

function ChestESP:_onAdded(instance)
    if isChest(instance) then
        self:_add(instance)
    end
    -- Models may stream before their BaseParts; reacquire on child arrival.
    local ancestor = instance.Parent
    while ancestor and ancestor ~= Workspace do
        if self._tracked[ancestor] then
            self:_attach(ancestor)
        elseif isChest(ancestor) then
            self:_add(ancestor)
        end
        ancestor = ancestor.Parent
    end
end

function ChestESP:_onRemoving(instance)
    -- DescendantRemoving runs while the subtree is still parented.
    for chest, data in pairs(self._tracked) do
        if chest == instance or chest:IsDescendantOf(instance) then
            self:_remove(chest)
        elseif data.Adornee
            and (data.Adornee == instance or data.Adornee:IsDescendantOf(instance)) then
            clearVisuals(data)
        end
    end
end

function ChestESP:_update()
    local camera = Workspace.CurrentCamera
    local cameraPosition = camera and camera.CFrame.Position
    local eligible = {}
    for chest, data in pairs(self._tracked) do
        if not chest:IsDescendantOf(Workspace) or not isChest(chest) then
            self:_remove(chest)
        else
            if not data.Gui or not data.Gui.Parent or not data.Adornee
                or not data.Adornee:IsDescendantOf(Workspace) then
                self:_attach(chest)
            end
            if data.Gui and data.Adornee and cameraPosition then
                local distance = (data.Adornee.Position - cameraPosition).Magnitude
                local visible = distance <= Config.ChestMaxDistance
                data.Gui.Enabled = visible
                if visible then
                    data.Label.Text = string.format("Chest [%dm]", math.floor(distance + 0.5))
                    table.insert(eligible, {
                        Chest = chest,
                        Data = data,
                        Distance = distance,
                    })
                elseif data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            else
                if data.Gui then
                    data.Gui.Enabled = false
                end
                if data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            end
        end
    end

    table.sort(eligible, function(a, b)
        return a.Distance < b.Distance
    end)
    for index, entry in ipairs(eligible) do
        local data = entry.Data
        if index <= Config.ChestMaxHighlights then
            if not data.Highlight then
                local highlight = Instance.new("Highlight")
                highlight.Name = "HollowedChestESPOutline"
                highlight.Adornee = entry.Chest
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillTransparency = 1
                highlight.OutlineColor = Config.ChestColor
                highlight.OutlineTransparency = 0.2
                highlight.Parent = entry.Chest
                data.Highlight = highlight
            end
        elseif data.Highlight then
            data.Highlight:Destroy()
            data.Highlight = nil
        end
    end
end

function ChestESP:GetTrackedCount()
    local count = 0
    for _ in pairs(self._tracked) do
        count += 1
    end
    return count
end

function ChestESP:Enable()
    if self._enabled or self._destroyed then
        return
    end
    self._enabled = true
    self._elapsed = 0

    self._connections:Give(Workspace.DescendantAdded:Connect(function(instance)
        self:_onAdded(instance)
    end))
    self._connections:Give(Workspace.DescendantRemoving:Connect(function(instance)
        self:_onRemoving(instance)
    end))
    for _, instance in ipairs(Workspace:GetDescendants()) do
        if isChest(instance) then
            self:_add(instance)
        end
    end
    self._connections:Give(RunService.RenderStepped:Connect(function(dt)
        self._elapsed += dt
        if self._elapsed >= Config.ChestUpdateInterval then
            self._elapsed = 0
            self:_update()
        end
    end))
    self:_update()
end

function ChestESP:Disable()
    if not self._enabled then
        return
    end
    self._enabled = false
    self._connections:Clean()
    -- Every chest has its own AncestryChanged connection.
    for chest in pairs(self._tracked) do
        self:_remove(chest)
    end
end

function ChestESP:Cleanup()
    self:Disable()
    self._destroyed = true
end

return ChestESP
end)()

local DiggingESP = (function()
--!strict
-- Client-side digging spot visualizer, independently switchable from Digging ESP.
-- Only a feature controller: it does not create its own settings/menu UI.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
-- Config provided by bundle
-- Maid provided by bundle

local DiggingESP = {}
DiggingESP.__index = DiggingESP

local function isDiggingSpot(instance)
    return (instance:IsA("Model") or instance:IsA("BasePart"))
        and instance.Name:sub(1, #Config.DiggingPrefix) == Config.DiggingPrefix
end

local function findDiggingAdornee(spot)
    if spot:IsA("BasePart") then
        return spot
    end
    return spot:FindFirstChildWhichIsA("BasePart", true)
end

local function clearVisuals(data)
    if data.Highlight then
        data.Highlight:Destroy()
        data.Highlight = nil
    end
    if data.Gui then
        data.Gui:Destroy()
        data.Gui = nil
        data.Label = nil
    end
    data.Adornee = nil
end

function DiggingESP.new()
    return setmetatable({
        _enabled = false,
        _destroyed = false,
        _connections = Maid.new(),
        _tracked = {}, -- [Instance] = {Adornee, Gui, Label, Highlight, Connection}
        _elapsed = 0,
    }, DiggingESP)
end

function DiggingESP:Init()
    -- Feature registration must never automatically activate the ESP.
end

function DiggingESP:_remove(spot)
    local data = self._tracked[spot]
    if not data then
        return
    end
    self._tracked[spot] = nil
    if data.Connection then
        data.Connection:Disconnect()
        data.Connection = nil
    end
    clearVisuals(data)
end

function DiggingESP:_attach(spot)
    local data = self._tracked[spot]
    if not self._enabled or not data then
        return
    end
    if not spot:IsDescendantOf(Workspace) or not isDiggingSpot(spot) then
        self:_remove(spot)
        return
    end
    local part = findDiggingAdornee(spot)
    if not part or not part:IsDescendantOf(Workspace) then
        clearVisuals(data)
        return
    end
    if data.Gui and data.Gui.Parent and data.Adornee == part then
        return
    end

    clearVisuals(data)
    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return -- retry on next update
    end

    local gui = Instance.new("BillboardGui")
    gui.Name = "HollowedDiggingESP"
    gui.AlwaysOnTop = true
    gui.Adornee = part
    gui.Size = UDim2.fromOffset(112, 42)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    gui.LightInfluence = 0
    gui.MaxDistance = Config.DiggingMaxDistance
    gui.ResetOnSpawn = false
    gui.Enabled = false

    local diamond = Instance.new("Frame")
    diamond.Name = "Diamond"
    diamond.AnchorPoint = Vector2.new(0.5, 0)
    diamond.Position = UDim2.fromScale(0.5, 0)
    diamond.Size = UDim2.fromOffset(10, 10)
    diamond.Rotation = 45
    diamond.BackgroundColor3 = Config.DiggingColor
    diamond.BorderSizePixel = 0
    diamond.Parent = gui

    local label = Instance.new("TextLabel")
    label.Name = "Distance"
    label.BackgroundTransparency = 1
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 15)
    label.Size = UDim2.fromOffset(112, 22)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Config.DiggingColor
    label.TextStrokeTransparency = 0.4
    label.Text = "Dig Spot"
    label.Parent = gui

    gui.Parent = playerGui
    data.Adornee = part
    data.Gui = gui
    data.Label = label
end

function DiggingESP:_add(spot)
    if not self._enabled or not isDiggingSpot(spot)
        or not spot:IsDescendantOf(Workspace) or self._tracked[spot] then
        return
    end
    local data = {}
    self._tracked[spot] = data
    data.Connection = spot.AncestryChanged:Connect(function()
        if not spot:IsDescendantOf(Workspace) then
            self:_remove(spot)
        end
    end)
    self:_attach(spot)
end

function DiggingESP:_onAdded(instance)
    if isDiggingSpot(instance) then
        self:_add(instance)
    end
    -- Models may stream before their BaseParts; reacquire on child arrival.
    local ancestor = instance.Parent
    while ancestor and ancestor ~= Workspace do
        if self._tracked[ancestor] then
            self:_attach(ancestor)
        elseif isDiggingSpot(ancestor) then
            self:_add(ancestor)
        end
        ancestor = ancestor.Parent
    end
end

function DiggingESP:_onRemoving(instance)
    -- DescendantRemoving runs while the subtree is still parented.
    for spot, data in pairs(self._tracked) do
        if spot == instance or spot:IsDescendantOf(instance) then
            self:_remove(spot)
        elseif data.Adornee
            and (data.Adornee == instance or data.Adornee:IsDescendantOf(instance)) then
            clearVisuals(data)
        end
    end
end

function DiggingESP:_update()
    local camera = Workspace.CurrentCamera
    local cameraPosition = camera and camera.CFrame.Position
    local eligible = {}
    for spot, data in pairs(self._tracked) do
        if not spot:IsDescendantOf(Workspace) or not isDiggingSpot(spot) then
            self:_remove(spot)
        else
            if not data.Gui or not data.Gui.Parent or not data.Adornee
                or not data.Adornee:IsDescendantOf(Workspace) then
                self:_attach(spot)
            end
            if data.Gui and data.Adornee and cameraPosition then
                local distance = (data.Adornee.Position - cameraPosition).Magnitude
                local visible = distance <= Config.DiggingMaxDistance
                data.Gui.Enabled = visible
                if visible then
                    data.Label.Text = string.format("Dig [%dm]", math.floor(distance + 0.5))
                    table.insert(eligible, {
                        Digging = spot,
                        Data = data,
                        Distance = distance,
                    })
                elseif data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            else
                if data.Gui then
                    data.Gui.Enabled = false
                end
                if data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            end
        end
    end

    table.sort(eligible, function(a, b)
        return a.Distance < b.Distance
    end)
    for index, entry in ipairs(eligible) do
        local data = entry.Data
        if index <= Config.DiggingMaxHighlights then
            if not data.Highlight then
                local highlight = Instance.new("Highlight")
                highlight.Name = "HollowedDiggingESPOutline"
                highlight.Adornee = entry.Digging
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillTransparency = 1
                highlight.OutlineColor = Config.DiggingColor
                highlight.OutlineTransparency = 0.2
                highlight.Parent = entry.Digging
                data.Highlight = highlight
            end
        elseif data.Highlight then
            data.Highlight:Destroy()
            data.Highlight = nil
        end
    end
end

function DiggingESP:GetTrackedCount()
    local count = 0
    for _ in pairs(self._tracked) do
        count += 1
    end
    return count
end

function DiggingESP:Enable()
    if self._enabled or self._destroyed then
        return
    end
    self._enabled = true
    self._elapsed = 0

    self._connections:Give(Workspace.DescendantAdded:Connect(function(instance)
        self:_onAdded(instance)
    end))
    self._connections:Give(Workspace.DescendantRemoving:Connect(function(instance)
        self:_onRemoving(instance)
    end))
    for _, instance in ipairs(Workspace:GetDescendants()) do
        if isDiggingSpot(instance) then
            self:_add(instance)
        end
    end
    self._connections:Give(RunService.RenderStepped:Connect(function(dt)
        self._elapsed += dt
        if self._elapsed >= Config.DiggingUpdateInterval then
            self._elapsed = 0
            self:_update()
        end
    end))
    self:_update()
end

function DiggingESP:Disable()
    if not self._enabled then
        return
    end
    self._enabled = false
    self._connections:Clean()
    -- Every spot has its own AncestryChanged connection.
    for spot in pairs(self._tracked) do
        self:_remove(spot)
    end
end

function DiggingESP:Cleanup()
    self:Disable()
    self._destroyed = true
end

return DiggingESP
end)()

local ShipwreckESP = (function()
--!strict
-- Client-side shipwreck visualizer, independent of chest and digging ESP.
-- Only a feature controller: it does not create its own settings/menu UI.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
-- Config provided by bundle
-- Maid provided by bundle

local ShipwreckESP = {}
ShipwreckESP.__index = ShipwreckESP

local function isShipwreck(instance)
    return (instance:IsA("Model") or instance:IsA("BasePart"))
        and instance.Name:sub(1, #Config.ShipwreckPrefix) == Config.ShipwreckPrefix
end

local function findShipwreckAdornee(spot)
    if spot:IsA("BasePart") then
        return spot
    end
    return spot:FindFirstChildWhichIsA("BasePart", true)
end

local function clearVisuals(data)
    if data.Highlight then
        data.Highlight:Destroy()
        data.Highlight = nil
    end
    if data.Gui then
        data.Gui:Destroy()
        data.Gui = nil
        data.Label = nil
    end
    data.Adornee = nil
end

function ShipwreckESP.new()
    return setmetatable({
        _enabled = false,
        _destroyed = false,
        _connections = Maid.new(),
        _tracked = {}, -- [Instance] = {Adornee, Gui, Label, Highlight, Connection}
        _elapsed = 0,
    }, ShipwreckESP)
end

function ShipwreckESP:Init()
    -- Feature registration must never automatically activate the ESP.
end

function ShipwreckESP:_remove(spot)
    local data = self._tracked[spot]
    if not data then
        return
    end
    self._tracked[spot] = nil
    if data.Connection then
        data.Connection:Disconnect()
        data.Connection = nil
    end
    clearVisuals(data)
end

function ShipwreckESP:_attach(spot)
    local data = self._tracked[spot]
    if not self._enabled or not data then
        return
    end
    if not spot:IsDescendantOf(Workspace) or not isShipwreck(spot) then
        self:_remove(spot)
        return
    end
    local part = findShipwreckAdornee(spot)
    if not part or not part:IsDescendantOf(Workspace) then
        clearVisuals(data)
        return
    end
    if data.Gui and data.Gui.Parent and data.Adornee == part then
        return
    end

    clearVisuals(data)
    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return -- retry on next update
    end

    local gui = Instance.new("BillboardGui")
    gui.Name = "HollowedShipwreckESP"
    gui.AlwaysOnTop = true
    gui.Adornee = part
    gui.Size = UDim2.fromOffset(112, 42)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
    gui.LightInfluence = 0
    gui.MaxDistance = Config.ShipwreckMaxDistance
    gui.ResetOnSpawn = false
    gui.Enabled = false

    local diamond = Instance.new("Frame")
    diamond.Name = "Diamond"
    diamond.AnchorPoint = Vector2.new(0.5, 0)
    diamond.Position = UDim2.fromScale(0.5, 0)
    diamond.Size = UDim2.fromOffset(10, 10)
    diamond.Rotation = 45
    diamond.BackgroundColor3 = Config.ShipwreckColor
    diamond.BorderSizePixel = 0
    diamond.Parent = gui

    local label = Instance.new("TextLabel")
    label.Name = "Distance"
    label.BackgroundTransparency = 1
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 15)
    label.Size = UDim2.fromOffset(112, 22)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Config.ShipwreckColor
    label.TextStrokeTransparency = 0.4
    label.Text = "Shipwreck"
    label.Parent = gui

    gui.Parent = playerGui
    data.Adornee = part
    data.Gui = gui
    data.Label = label
end

function ShipwreckESP:_add(spot)
    if not self._enabled or not isShipwreck(spot)
        or not spot:IsDescendantOf(Workspace) or self._tracked[spot] then
        return
    end
    local data = {}
    self._tracked[spot] = data
    data.Connection = spot.AncestryChanged:Connect(function()
        if not spot:IsDescendantOf(Workspace) then
            self:_remove(spot)
        end
    end)
    self:_attach(spot)
end

function ShipwreckESP:_onAdded(instance)
    if isShipwreck(instance) then
        self:_add(instance)
    end
    -- Models may stream before their BaseParts; reacquire on child arrival.
    local ancestor = instance.Parent
    while ancestor and ancestor ~= Workspace do
        if self._tracked[ancestor] then
            self:_attach(ancestor)
        elseif isShipwreck(ancestor) then
            self:_add(ancestor)
        end
        ancestor = ancestor.Parent
    end
end

function ShipwreckESP:_onRemoving(instance)
    -- DescendantRemoving runs while the subtree is still parented.
    for spot, data in pairs(self._tracked) do
        if spot == instance or spot:IsDescendantOf(instance) then
            self:_remove(spot)
        elseif data.Adornee
            and (data.Adornee == instance or data.Adornee:IsDescendantOf(instance)) then
            clearVisuals(data)
        end
    end
end

function ShipwreckESP:_update()
    local camera = Workspace.CurrentCamera
    local cameraPosition = camera and camera.CFrame.Position
    local eligible = {}
    for spot, data in pairs(self._tracked) do
        if not spot:IsDescendantOf(Workspace) or not isShipwreck(spot) then
            self:_remove(spot)
        else
            if not data.Gui or not data.Gui.Parent or not data.Adornee
                or not data.Adornee:IsDescendantOf(Workspace) then
                self:_attach(spot)
            end
            if data.Gui and data.Adornee and cameraPosition then
                local distance = (data.Adornee.Position - cameraPosition).Magnitude
                local visible = distance <= Config.ShipwreckMaxDistance
                data.Gui.Enabled = visible
                if visible then
                    data.Label.Text = string.format("Shipwreck [%dm]", math.floor(distance + 0.5))
                    table.insert(eligible, {
                        Shipwreck = spot,
                        Data = data,
                        Distance = distance,
                    })
                elseif data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            else
                if data.Gui then
                    data.Gui.Enabled = false
                end
                if data.Highlight then
                    data.Highlight:Destroy()
                    data.Highlight = nil
                end
            end
        end
    end

    table.sort(eligible, function(a, b)
        return a.Distance < b.Distance
    end)
    for index, entry in ipairs(eligible) do
        local data = entry.Data
        if index <= Config.ShipwreckMaxHighlights then
            if not data.Highlight then
                local highlight = Instance.new("Highlight")
                highlight.Name = "HollowedShipwreckESPOutline"
                highlight.Adornee = entry.Shipwreck
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillTransparency = 1
                highlight.OutlineColor = Config.ShipwreckColor
                highlight.OutlineTransparency = 0.2
                highlight.Parent = entry.Shipwreck
                data.Highlight = highlight
            end
        elseif data.Highlight then
            data.Highlight:Destroy()
            data.Highlight = nil
        end
    end
end

function ShipwreckESP:GetTrackedCount()
    local count = 0
    for _ in pairs(self._tracked) do
        count += 1
    end
    return count
end

function ShipwreckESP:Enable()
    if self._enabled or self._destroyed then
        return
    end
    self._enabled = true
    self._elapsed = 0

    self._connections:Give(Workspace.DescendantAdded:Connect(function(instance)
        self:_onAdded(instance)
    end))
    self._connections:Give(Workspace.DescendantRemoving:Connect(function(instance)
        self:_onRemoving(instance)
    end))
    for _, instance in ipairs(Workspace:GetDescendants()) do
        if isShipwreck(instance) then
            self:_add(instance)
        end
    end
    self._connections:Give(RunService.RenderStepped:Connect(function(dt)
        self._elapsed += dt
        if self._elapsed >= Config.ShipwreckUpdateInterval then
            self._elapsed = 0
            self:_update()
        end
    end))
    self:_update()
end

function ShipwreckESP:Disable()
    if not self._enabled then
        return
    end
    self._enabled = false
    self._connections:Clean()
    -- Every shipwreck has its own AncestryChanged connection.
    for spot in pairs(self._tracked) do
        self:_remove(spot)
    end
end

function ShipwreckESP:Cleanup()
    self:Disable()
    self._destroyed = true
end

return ShipwreckESP
end)()

local WalkSpeed = (function()
--!strict
-- Client-side WalkSpeed adjustment with normal Humanoid property semantics.
-- Upstream HYDROXIDE uses a Rogue Lineage-specific Boosts/SpeedBoost IntValue;
-- this controller intentionally does not forge that game's boost state.
local Players = game:GetService("Players")
-- Config provided by bundle
-- Maid provided by bundle

local WalkSpeed = {}
WalkSpeed.__index = WalkSpeed

function WalkSpeed.new()
    return setmetatable({
        _active = false,
        _maid = Maid.new(),
        _humanoid = nil,
        _previousSpeed = nil,
        _speed = Config.WalkSpeedDefault or 16,
    }, WalkSpeed)
end

function WalkSpeed:Init() end

function WalkSpeed:GetSpeed()
    return self._speed
end

function WalkSpeed:_restore()
    local humanoid = self._humanoid
    if humanoid and humanoid.Parent and self._previousSpeed ~= nil then
        humanoid.WalkSpeed = self._previousSpeed
    end
    self._humanoid = nil
    self._previousSpeed = nil
end

function WalkSpeed:_adopt(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid == self._humanoid then return end
    self:_restore()
    if humanoid and humanoid.Health > 0 then
        self._humanoid = humanoid
        self._previousSpeed = humanoid.WalkSpeed
        humanoid.WalkSpeed = self._speed
    end
end

function WalkSpeed:SetSpeed(speed)
    assert(type(speed) == "number" and speed == speed, "Invalid WalkSpeed")
    self._speed = math.clamp(speed, Config.WalkSpeedMin or 0, Config.WalkSpeedMax or 100)
    if self._active and self._humanoid and self._humanoid.Parent then
        self._humanoid.WalkSpeed = self._speed
    end
end

function WalkSpeed:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "WalkSpeed requires LocalPlayer")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function(character)
        self:_adopt(character)
        if not self._humanoid then
            local humanoid = character:WaitForChild("Humanoid", 5)
            if self._active and humanoid and player.Character == character then
                self:_adopt(character)
            end
        end
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function(character)
        if self._humanoid and self._humanoid.Parent == character then
            self:_restore()
        end
    end))
    self:_adopt(player.Character)
end

function WalkSpeed:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_restore()
end

function WalkSpeed:Cleanup()
    self:Disable()
end

return WalkSpeed
end)()

local FlyClassicStudio = (function()
--!strict
-- Classic RenderStepped comparison controller. Client-side movement only.
-- Reproduces original HYDROXIDE's RenderStepped/direct-velocity approach for
-- controlled comparison. Server-side movement validation is not modified.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
-- Config provided by bundle
-- Maid provided by bundle

local Classic = {}
Classic.__index = Classic

function Classic.new()
    return setmetatable({
        _active = false,
        _speed = Config.FlyDefaultSpeed,
        _maid = Maid.new(),
        _root = nil,
        _character = nil,
        _priorAnchored = false,
        _priorAutoRotate = true,
    }, Classic)
end

function Classic:Init()
    -- Uses only standard client-side Roblox APIs.
end

function Classic:GetSpeed()
    return self._speed
end

function Classic:SetSpeed(speed)
    assert(type(speed) == "number" and speed == speed, "Invalid speed")
    self._speed = math.clamp(speed, Config.FlyMinSpeed, Config.FlyMaxSpeed)
end

function Classic:_releaseRoot()
    local root = self._root
    if root and root.Parent then
        root.Anchored = self._priorAnchored
        root.AssemblyLinearVelocity = Vector3.zero
    end
    local character = self._character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.AutoRotate = self._priorAutoRotate
    end
    self._root = nil
    self._character = nil
end

function Classic:_adoptCharacter(character)
    self:_releaseRoot()
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
        self._character = character
        self._root = root
        self._priorAnchored = root.Anchored
        self._priorAutoRotate = humanoid.AutoRotate
        humanoid.AutoRotate = false
    end
end

function Classic:_frame()
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = self._root
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if character ~= self._character or not root or not root.Parent
        or (not self._character and character and humanoid) then
        self:_adoptCharacter(character)
        root = self._root
    end
    if not root then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    if UserInputService:GetFocusedTextBox() then
        root.AssemblyLinearVelocity = Vector3.zero
        return
    end
    local cf = camera.CFrame
    local forward = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if forward.Magnitude < 0.01 then
        forward = Vector3.new(0, 0, -1)
    else
        forward = forward.Unit
    end
    local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
    if right.Magnitude < 0.01 then
        right = Vector3.new(-forward.Z, 0, forward.X)
    else
        right = right.Unit
    end
    local direction = Vector3.zero
    local function held(key)
        return UserInputService:IsKeyDown(key)
    end
    if held(Enum.KeyCode.W) then direction += forward end
    if held(Enum.KeyCode.S) then direction -= forward end
    if held(Enum.KeyCode.D) then direction += right end
    if held(Enum.KeyCode.A) then direction -= right end
    if held(Enum.KeyCode.Space) then direction += cf.UpVector end
    if held(Enum.KeyCode.LeftShift) then direction -= cf.UpVector end

    if direction.Magnitude > 0.001 and self._speed > 0 then
        root.Anchored = false
        root.AssemblyLinearVelocity = direction.Unit * self._speed
    else
        root.AssemblyLinearVelocity = Vector3.zero
        root.Anchored = true
    end
end

function Classic:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "Classic Fly requires a local player")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function(character)
        self:_adoptCharacter(character)
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function(character)
        if self._character == character then self:_releaseRoot() end
    end))
    self:_adoptCharacter(player.Character)
    self._maid:Give(RunService.RenderStepped:Connect(function()
        self:_frame()
    end))
end

function Classic:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_releaseRoot()
end

function Classic:Cleanup()
    self:Disable()
end

return Classic
end)()

local GroundedFlyClient = (function()
--!strict
-- Client-only grounded-contact experiment. Not server-owned, not authoritative.
-- Observe local Humanoid floor/state while a transparent collidable part follows
-- the local character. This does NOT verify accepted movement on the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
-- Config provided by bundle
-- Maid provided by bundle

local GroundedClient = {}
GroundedClient.__index = GroundedClient

local PART_NAME = "HOLLOWED_LocalSupport_Experimental"
local WIDTH = 7
local THICKNESS = 0.8
local MIN_OFFSET, MAX_OFFSET = -1.5, 1.5

function GroundedClient.new()
    return setmetatable({
        _active = false,
        _maid = Maid.new(),
        _character = nil,
        _root = nil,
        _humanoid = nil,
        _platform = nil,
        _speed = Config.FlyDefaultSpeed,
        _offset = 0,
        _lastFloor = nil,
        _lastState = nil,
        _localContact = false,
    }, GroundedClient)
end

function GroundedClient:Init() end

function GroundedClient:GetSpeed()
    return self._speed
end

function GroundedClient:SetSpeed(value)
    assert(type(value) == "number" and value == value, "Invalid follow speed")
    self._speed = math.clamp(value, Config.FlyMinSpeed, Config.FlyMaxSpeed)
end

function GroundedClient:GetOffset()
    return self._offset
end

function GroundedClient:SetOffset(value)
    assert(type(value) == "number" and value == value, "Invalid support offset")
    self._offset = math.clamp(value, MIN_OFFSET, MAX_OFFSET)
end

function GroundedClient:GetTelemetry()
    local state = self._lastFloor or "Unknown"
    return nil, string.format("LOCAL ONLY: %s / contact %s", state,
        self._localContact and "Y" or "N")
end

-- Read-only inspection for the in-GUI debug panel. All readings are LOCAL.
function GroundedClient:GetDebugInfo()
    local part = self._platform
    local root = self._root
    local humanoid = self._humanoid
    local exists = part ~= nil and part.Parent ~= nil
    local feetDistance = nil
    if exists and root and root.Parent and humanoid then
        local feetY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
        feetDistance = feetY - (part.Position.Y + part.Size.Y / 2)
    end
    return {
        Enabled = self._active,
        PlatformExists = exists,
        PlatformPosition = exists and part.Position or nil,
        VerticalOffset = self._offset,
        LocalContactCandidate = self._localContact,
        FeetToPlatform = feetDistance,
        FloorMaterial = humanoid and humanoid.FloorMaterial.Name or "Unknown",
        HumanoidState = humanoid and humanoid:GetState().Name or "Unknown",
        Authority = "Client only - server contact unknown",
    }
end

function GroundedClient:_removePlatform()
    if self._platform then
        self._platform:Destroy()
        self._platform = nil
    end
    self._character = nil
    self._root = nil
    self._humanoid = nil
    self._lastFloor = nil
    self._lastState = nil
    self._localContact = false
end

function GroundedClient:_attach()
    if not self._active then return end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 or not character.Parent then
        self:_removePlatform()
        return
    end
    if self._character == character and self._root == root
        and self._humanoid == humanoid and self._platform then
        return
    end
    self:_removePlatform()
    self._character, self._root, self._humanoid = character, root, humanoid

    local part = Instance.new("Part")
    part.Name = PART_NAME
    part.Size = Vector3.new(WIDTH, THICKNESS, WIDTH)
    part.Anchored = true
    part.Transparency = 1
    part.CanCollide = true
    part.CanTouch = false
    part.CanQuery = true
    part.CastShadow = false
    part.CFrame = CFrame.new(root.Position.X,
        root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 - THICKNESS / 2
            + self._offset, root.Position.Z)
    part.Parent = workspace
    self._platform = part
end

function GroundedClient:_sample(dt)
    if not self._active then return end
    local player = Players.LocalPlayer
    if player and (player.Character ~= self._character
        or not self._root or not self._root.Parent
        or not self._platform or not self._platform.Parent
        or not self._humanoid or self._humanoid.Health <= 0) then
        self:_attach()
    end
    local root, humanoid, part = self._root, self._humanoid, self._platform
    if not root or not humanoid or not part then return end

    local feetY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
    local wantedY = feetY - THICKNESS / 2 + self._offset
    local currentY = part.Position.Y
    local step = math.max(0, math.min(dt, 0.1))
    local nextY = currentY + math.clamp(wantedY - currentY,
        -self._speed * step, self._speed * step)
    -- Only the local part is moved, never the character or HumanoidRootPart.
    part.CFrame = CFrame.new(root.Position.X, nextY, root.Position.Z)

    local floor = humanoid.FloorMaterial.Name
    local state = humanoid:GetState().Name
    local top = part.Position.Y + THICKNESS / 2
    -- Geometric proximity is not a verified contact manifold or server claim.
    local distance = feetY - top
    self._localContact = distance >= -0.5 and distance <= 1.5
        and math.abs(root.Position.X - part.Position.X) < WIDTH / 2
        and math.abs(root.Position.Z - part.Position.Z) < WIDTH / 2
    if floor ~= self._lastFloor or state ~= self._lastState then
        print(string.format(
            "[HOLLOWED local support] state=%s floor=%s candidateContact=%s feetToSupport=%.2f anchoredPart=%s (CLIENT ONLY)",
            state, floor, tostring(self._localContact), distance,
            tostring(part.Anchored)))
        self._lastFloor = floor
        self._lastState = state
    end
end

function GroundedClient:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "Local grounded experiment requires LocalPlayer")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function()
        self:_removePlatform()
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function()
        self:_removePlatform()
    end))
    self:_attach()
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        self:_sample(dt)
    end))
end

function GroundedClient:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_removePlatform()
end

function GroundedClient:Cleanup()
    self:Disable()
end

return GroundedClient
end)()

local ClassicWingsVisuals = (function()
--!strict
-- Local cosmetic wings only. Never impersonates the Skywalker ability, changes
-- character physics, writes class values, or calls any game-specific remotes.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
-- Maid provided by bundle

local ClassicWingsVisuals = {}
ClassicWingsVisuals.__index = ClassicWingsVisuals

function ClassicWingsVisuals.new(manager)
    return setmetatable({
        _manager = manager,
        _active = false,
        _maid = Maid.new(),
        _visualMaid = Maid.new(),
        _watch = Maid.new(),
        _visual = nil,
    }, ClassicWingsVisuals)
end

function ClassicWingsVisuals:Init()
    -- The feature is independently registered, but only allowed while Classic Fly
    -- is actually running. Disable via FeatureManager so the GUI remains truthful.
    self._watch:Give(self._manager:OnStateChanged(function(id, enabled)
        if id == "FlyClassicStudio" and not enabled
            and self._manager:GetFeatureState("ClassicWingsVisuals") then
            self._manager:SetFeatureState("ClassicWingsVisuals", false)
        end
    end))
end

function ClassicWingsVisuals:_remove()
    self._visualMaid:Clean()
    if self._visual then
        self._visual:Destroy()
        self._visual = nil
    end
end

function ClassicWingsVisuals:_attach()
    self:_remove()
    if not self._active or not self._manager:GetFeatureState("FlyClassicStudio") then
        return
    end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    local torso = character and (character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("HumanoidRootPart"))
    if not torso or not torso:IsA("BasePart") or not playerGui then return end

    local gui = Instance.new("BillboardGui")
    gui.Name = "HOLLOWED_ClassicCosmeticWings"
    gui.Adornee = torso
    gui.Size = UDim2.fromOffset(320, 150)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 0.6, 0)
    gui.MaxDistance = 250
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.ResetOnSpawn = false

    -- Stylized feather silhouette using UI objects; no welded parts, collisions,
    -- external asset IDs, animation tracks, or gameplay state changes.
    local colors = {
        Color3.fromRGB(180, 246, 255),
        Color3.fromRGB(85, 205, 235),
        Color3.fromRGB(35, 122, 171),
    }
    for side = -1, 1, 2 do
        for i = 1, 7 do
            local feather = Instance.new("Frame")
            feather.Name = (side == -1 and "Left" or "Right") .. "Feather" .. i
            feather.AnchorPoint = Vector2.new(0.5, 0.15)
            feather.Position = UDim2.fromOffset(160 + side * (19 + i * 14), 63 + i * 3)
            feather.Size = UDim2.fromOffset(13 + i * 2, 80 - i * 6)
            feather.Rotation = side * (-45 + i * 7)
            feather.BackgroundColor3 = colors[1 + (i % #colors)]
            feather.BackgroundTransparency = 0.14
            feather.BorderSizePixel = 0
            feather.ZIndex = 2
            feather.Parent = gui
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = feather
            local pulse = TweenService:Create(feather,
                TweenInfo.new(0.9 + i * 0.11, Enum.EasingStyle.Sine,
                    Enum.EasingDirection.InOut, -1, true),
                { BackgroundTransparency = 0.42 })
            pulse:Play()
            -- Tween is owned so it can be canceled on disable/respawn.
            self._visualMaid:Give(function() pulse:Cancel() end)
        end
    end
    gui.Parent = playerGui
    self._visual = gui
end

function ClassicWingsVisuals:Enable()
    if self._active then return end
    assert(self._manager:GetFeatureState("FlyClassicStudio"),
        "Enable Classic Fly before Wings Visuals")
    self._active = true
    local player = Players.LocalPlayer
    assert(player, "LocalPlayer missing")
    self._maid:Give(player.CharacterAdded:Connect(function()
        -- Character parts may arrive after CharacterAdded; retry briefly.
        task.defer(function()
            if not self._active then return end
            local character = player.Character
            local torso = character and (character:FindFirstChild("UpperTorso")
                or character:FindFirstChild("Torso")
                or character:WaitForChild("HumanoidRootPart", 2))
            if torso and self._active then self:_attach() end
        end)
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function()
        self:_remove()
    end))
    self:_attach()
end

function ClassicWingsVisuals:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_remove()
end

function ClassicWingsVisuals:Cleanup()
    self:Disable()
    self._watch:Clean()
end

return ClassicWingsVisuals
end)()

local MainWindow = (function()
--!strict
-- HOLLOWED-inspired window: original dark scheme, sidebar tabs and 0.1s switch tweens.
-- UI only talks to FeatureManager; it never creates ESP objects itself.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

-- Config provided by bundle
-- Maid provided by bundle

local MainWindow = {}
MainWindow.__index = MainWindow

local THEME_ORDER = { "Default", "Nord", "Dracula" }
local KEY_ORDER = { Enum.KeyCode.RightControl, Enum.KeyCode.F4, Enum.KeyCode.F6 }
local SWITCH_TWEEN = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PAGE_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
-- Client-only safety cutoff; abrupt position changes may have several causes.
local FLY_JUMP_WINDOW = 12 -- seconds
local FLY_JUMP_LIMIT = 2
local FLY_START_GRACE = 2 -- seconds

local function new(kind, props, parent)
    local object = Instance.new(kind)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function rounded(parent, pixels)
    return new("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

local function text(parent, value, size, color, weight)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = value,
        Font = weight == "bold" and Enum.Font.Code or Enum.Font.Gotham,
        TextSize = size,
        TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, parent)
end

function MainWindow.new(manager, placeId)
    local player = Players.LocalPlayer
    assert(player, "HOLLOWED needs a LocalPlayer")
    local playerGui = player:WaitForChild("PlayerGui")
    local existing = playerGui:FindFirstChild("HOLLOWED_MainWindow")
    if existing then
        existing:Destroy()
    end
    local self = setmetatable({
        _manager = manager,
        _maid = Maid.new(),
        _themeName = "Default",
        _style = {},
        _pages = {},
        _navigation = {},
        _activePage = "Home",
        _keybind = Config.DefaultKeybind,
        _hidden = false,
        _minimized = false,
        _closed = false,
        _status = "Initializing",
        _diagnosticElapsed = 0,
        _diagnosticAirTime = 0,
        _diagnosticLastPosition = nil,
        _diagnosticLastCharacter = nil,
        _diagnosticLastSample = nil,
        _diagnosticJumpCount = 0,
        _diagnosticGroundJumps = 0,
        _diagnosticAirJumps = 0,
        _diagnosticLastSurface = nil,
        _diagnosticLastState = nil,
        _recentFlyJumps = {},
        _flyEnabledAt = nil,
        _flySafetyMessage = "Inactive",
        _flySafetyStopPending = false,
        _debugLog = {},
        _debugPaused = false,
        _debugElapsed = 0,
        _debugLastTransition = "None",
        _debugSawCharacter = false,
        _debugLastPlatform = false,
        _debugLastContact = false,
        _debugLastController = "OFF",
        _debugSnapshot = "Waiting for first sample",
        _debugToastCooldowns = {},
        _comparisonActive = nil,
        _comparisonResults = {},
        _comparisonLastCharacter = nil,
    }, MainWindow)
    local palette = Config.Themes.Default

    local gui = new("ScreenGui", {
        Name = "HOLLOWED_MainWindow",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 60,
    }, playerGui)
    self._gui = gui
    self._maid:Give(gui)

    -- Floating reopen button remains available when the main window is hidden.
    local reopen = new("TextButton", {
        Name = "Reopen",
        Size = UDim2.fromOffset(48, 48),
        Position = UDim2.new(0, 20, 0.5, -24),
        Text = "H",
        Font = Enum.Font.Code,
        TextSize = 26,
        TextColor3 = palette.Text,
        BackgroundColor3 = palette.Panel,
        Visible = false,
        AutoButtonColor = false,
        ZIndex = 8,
    }, gui)
    rounded(reopen, 10)
    self:_bind(reopen, "BackgroundColor3", "Panel")
    self:_bind(reopen, "TextColor3", "Text")

    local window = new("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(760, 474),
        BackgroundColor3 = palette.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, gui)
    self._window = window
    self._reopen = reopen
    self:_bind(window, "BackgroundColor3", "Background")
    rounded(window, 8)
    local stroke = new("UIStroke", { Color = palette.Outline, Thickness = 1 }, window)
    self:_bind(stroke, "Color", "Outline")

    local header = new("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 55),
        BackgroundColor3 = palette.Panel,
        BorderSizePixel = 0,
    }, window)
    self._header = header
    self:_bind(header, "BackgroundColor3", "Panel")
    local brand = text(header, "HOLLOWED", 21, palette.Accent, "bold")
    brand.Size = UDim2.fromOffset(205, 28)
    brand.Position = UDim2.fromOffset(18, 8)
    self:_bind(brand, "TextColor3", "Accent")
    local caption = text(header, "GAME CLIENT  /  " .. tostring(placeId), 10, palette.Muted)
    caption.Size = UDim2.fromOffset(380, 16)
    caption.Position = UDim2.fromOffset(19, 34)
    self:_bind(caption, "TextColor3", "Muted")

    local function headerControl(label, x, callback)
        local button = new("TextButton", {
            Name = label,
            Size = UDim2.fromOffset(32, 29),
            Position = UDim2.new(1, x, 0, 13),
            BackgroundColor3 = palette.Elevated,
            TextColor3 = palette.Text,
            Text = label,
            Font = Enum.Font.Code,
            TextSize = 17,
            AutoButtonColor = false,
            BorderSizePixel = 0,
        }, header)
        rounded(button, 5)
        self:_bind(button, "BackgroundColor3", "Elevated")
        self:_bind(button, "TextColor3", "Text")
        self._maid:Give(button.MouseButton1Click:Connect(callback))
    end
    headerControl("–", -83, function()
        self._minimized = not self._minimized
        if self._body then
            self._body.Visible = not self._minimized
        end
        window.Size = self._minimized and UDim2.fromOffset(760, 55) or UDim2.fromOffset(760, 474)
    end)
    headerControl("×", -44, function()
        self:SetVisible(false)
    end)

    local body = new("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, -55),
        Position = UDim2.fromOffset(0, 55),
    }, window)
    self._body = body

    local sidebar = new("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = palette.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 176, 1, 0),
    }, body)
    self:_bind(sidebar, "BackgroundColor3", "Panel")
    new("UIPadding", {
        PaddingTop = UDim.new(0, 20),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, sidebar)
    new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

    local contentPanel = new("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(176, 0),
        Size = UDim2.new(1, -176, 1, 0),
    }, body)
    local pageHolder = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(27, 24),
        Size = UDim2.new(1, -54, 1, -48),
        ClipsDescendants = true,
    }, contentPanel)

    local pages = { "Home", "Visuals", "Movement", "Diagnostics", "Settings" }
    for i, name in ipairs(pages) do
        local nav = new("TextButton", {
            Name = "Nav_" .. name,
            Text = (name == "Home" and "⌂   " or name == "Visuals" and "◇   " or name == "Movement" and "➤   " or name == "Diagnostics" and "◷   " or "⚙   ") .. name,
            Font = Enum.Font.Code,
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = palette.Muted,
            BackgroundColor3 = palette.Panel,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 39),
            LayoutOrder = i,
        }, sidebar)
        new("UIPadding", { PaddingLeft = UDim.new(0, 12) }, nav)
        rounded(nav, 5)
        self._navigation[name] = nav
        self._maid:Give(nav.MouseButton1Click:Connect(function()
            self:ShowPage(name)
        end))
        local page = new("Frame", {
            Name = "Page_" .. name,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = name == "Home",
        }, pageHolder)
        self._pages[name] = page
    end

    self:_buildHome(self._pages.Home, placeId)
    self:_buildVisuals(self._pages.Visuals)
    self:_buildMovement(self._pages.Movement)
    self:_buildDiagnostics(self._pages.Diagnostics)
    self:_buildSettings(self._pages.Settings)
    self:_makeDraggable(window, header)

    self._maid:Give(reopen.MouseButton1Click:Connect(function()
        self:SetVisible(true)
    end))
    self._maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or UserInputService:GetFocusedTextBox() then
            return
        end
        if input.KeyCode == self._keybind then
            self:SetVisible(self._hidden)
        end
    end))
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        self:_sampleDiagnostics(dt)
        self:_sampleDebugPanel(dt)
    end))
    self._maid:Give(manager:OnStateChanged(function(id, enabled)
        local featureNames = { WalkSpeed = "WalkSpeed", FlyClassicStudio = "Classic Fly",
            GroundedFlyExperimental = "Grounded Fly (client)", ChestESP = "Chest ESP",
            DiggingESP = "Digging ESP", ShipwreckESP = "Shipwreck ESP",
            ClassicWingsVisuals = "Classic Wings Visuals" }
        self:_appendDebugLog((featureNames[id] or tostring(id)) ..
            (enabled and " enabled" or " disabled"))
        if id == "ClassicWingsVisuals" then
            self:_drawClassicWingsToggle(enabled)
        elseif id == "ShipwreckESP" then
            self:_drawShipwreckToggle(enabled)
        elseif id == "DiggingESP" then
            self:_drawDiggingToggle(enabled)
            self:_refreshStatus()
        elseif id == "ChestESP" then
            self:_drawChestToggle(enabled)
            self:_refreshStatus()
        elseif id == "GroundedFlyExperimental" then
            self:_drawGroundedFlyToggle(enabled)
            self:_drawFlySpeed()
            self:_refreshStatus()
        elseif id == "FlyClassicStudio" then
            self:_drawClassicFlyToggle(enabled)
            self:_drawFlySpeed()
            self:_refreshStatus()
        elseif id == "WalkSpeed" then
            self._recentFlyJumps = {}
            self._diagnosticLastPosition = nil
            self._diagnosticLastSample = nil
            if enabled then
                self._flyEnabledAt = os.clock()
                self._flySafetyMessage = "N/A (WalkSpeed only)"
            else
                self._flyEnabledAt = nil
                if not self._flySafetyStopPending then
                    self._flySafetyMessage = "Inactive"
                end
            end
            self:_drawWalkSpeedToggle(enabled)
            self:_drawFlySpeed()
            self:_refreshStatus()
        end
    end))

    self:SetTheme("Default")
    self:ShowPage("Home")
    self:_appendDebugLog("Diagnostics initialized (client only)")
    return self
end

function MainWindow:_bind(object, property, themeKey)
    table.insert(self._style, { Object = object, Property = property, Key = themeKey })
end

function MainWindow:_applyTheme()
    local scheme = Config.Themes[self._themeName]
    for _, record in ipairs(self._style) do
        if record.Object.Parent then
            record.Object[record.Property] = scheme[record.Key]
        end
    end
    self:_refreshNavigation()
    self:_drawChestToggle(self._manager:GetFeatureState("ChestESP"))
    self:_drawDiggingToggle(self._manager:GetFeatureState("DiggingESP"))
    self:_drawShipwreckToggle(self._manager:GetFeatureState("ShipwreckESP"))
    self:_drawWalkSpeedToggle(self._manager:GetFeatureState("WalkSpeed"))
    self:_drawClassicFlyToggle(self._manager:GetFeatureState("FlyClassicStudio"))
    self:_drawClassicWingsToggle(self._manager:GetFeatureState("ClassicWingsVisuals"))
    self:_drawGroundedFlyToggle(self._manager:GetFeatureState("GroundedFlyExperimental"))
    self:_drawGroundedOffset()
end

function MainWindow:SetTheme(themeName)
    if not Config.Themes[themeName] then
        return
    end
    self._themeName = themeName
    self:_applyTheme()
    if self._themeButton then
        self._themeButton.Text = "Theme: " .. themeName .. "    ↻"
    end
end

function MainWindow:_refreshNavigation()
    local scheme = Config.Themes[self._themeName]
    for name, button in pairs(self._navigation) do
        local active = name == self._activePage
        button.BackgroundColor3 = active and scheme.Elevated or scheme.Panel
        button.TextColor3 = active and scheme.Accent or scheme.Muted
    end
end

function MainWindow:ShowPage(name)
    if not self._pages[name] then
        return
    end
    self._activePage = name
    for pageName, page in pairs(self._pages) do
        page.Visible = pageName == name
        if page.Visible then
            page.Position = UDim2.fromOffset(8, 0)
            TweenService:Create(page, PAGE_TWEEN, { Position = UDim2.fromOffset(0, 0) }):Play()
        end
    end
    self:_refreshNavigation()
end

function MainWindow:_pageTitle(page, titleText, subtitle)
    local scheme = Config.Themes.Default
    local titleLabel = text(page, titleText, 23, scheme.Text, "bold")
    titleLabel.Size = UDim2.new(1, 0, 0, 35)
    self:_bind(titleLabel, "TextColor3", "Text")
    local sub = text(page, subtitle, 12, scheme.Muted)
    sub.Position = UDim2.fromOffset(0, 38)
    sub.Size = UDim2.new(1, 0, 0, 22)
    self:_bind(sub, "TextColor3", "Muted")
end

function MainWindow:_panel(page, y, height)
    local scheme = Config.Themes.Default
    local frame = new("Frame", {
        BackgroundColor3 = scheme.Panel,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, y),
        Size = UDim2.new(1, 0, 0, height),
    }, page)
    rounded(frame, 7)
    self:_bind(frame, "BackgroundColor3", "Panel")
    return frame
end

function MainWindow:_panelLine(panel, y, left, right, rightColor)
    local scheme = Config.Themes.Default
    local label = text(panel, left, 14, scheme.Muted)
    label.Position = UDim2.fromOffset(17, y)
    label.Size = UDim2.new(0.56, 0, 0, 23)
    self:_bind(label, "TextColor3", "Muted")
    local value = text(panel, right, 14, rightColor or scheme.Text, "bold")
    value.Position = UDim2.new(0.56, 0, 0, y)
    value.Size = UDim2.new(0.42, 0, 0, 23)
    value.TextXAlignment = Enum.TextXAlignment.Right
    if not rightColor then
        self:_bind(value, "TextColor3", "Text")
    end
    return value
end

function MainWindow:_buildHome(page, placeId)
    local scheme = Config.Themes.Default
    self:_pageTitle(page, "Home", "Your connected HOLLOWED control center")
    local hero = self:_panel(page, 76, 110)
    local wordmark = text(hero, "H O L L O W E D", 24, scheme.Accent, "bold")
    wordmark.Position = UDim2.fromOffset(18, 16)
    wordmark.Size = UDim2.new(1, -36, 0, 33)
    self:_bind(wordmark, "TextColor3", "Accent")
    local description = text(hero, "Game-specific client  •  Interface connected to FeatureManager", 12, scheme.Muted)
    description.Position = UDim2.fromOffset(19, 59)
    description.Size = UDim2.new(1, -35, 0, 32)
    self:_bind(description, "TextColor3", "Muted")

    local details = self:_panel(page, 201, 171)
    self._gameLabel = self:_panelLine(details, 14, "Experience", "Resolving...")
    self:_panelLine(details, 45, "Place ID", tostring(placeId))
    self._statusLabel = self:_panelLine(details, 76, "Loader status", "Initializing")
    self._featureLabel = self:_panelLine(details, 107, "Chest ESP", "OFF")
    self._flyStatusLabel = self:_panelLine(details, 138, "Movement", "OFF")

    -- Game titles are looked up dynamically, not guessed.
    task.spawn(function()
        local ok, info = pcall(function()
            return MarketplaceService:GetProductInfo(placeId, Enum.InfoType.Asset)
        end)
        if not self._closed and self._gameLabel and self._gameLabel.Parent then
            self._gameLabel.Text = (ok and info and info.Name) or "Target experience"
        end
    end)
end

function MainWindow:_buildVisuals(page)
    local scheme = Config.Themes.Default
    self:_pageTitle(page, "Visuals", "World ESP and visual enhancements")
    local panel = self:_panel(page, 76, 335)
    local section = text(panel, "WORLD ESP", 13, scheme.Accent, "bold")
    section.Position = UDim2.fromOffset(18, 13)
    section.Size = UDim2.new(1, -32, 0, 22)
    self:_bind(section, "TextColor3", "Accent")
    local openDiagnostics = new("TextButton", {
        Name = "MovementDiagnostics",
        Position = UDim2.new(1, -143, 0, 9),
        Size = UDim2.fromOffset(128, 27),
        Text = "Diagnostics  >",
        Font = Enum.Font.Code,
        TextSize = 12,
        TextColor3 = scheme.Accent,
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, panel)
    rounded(openDiagnostics, 5)
    self:_bind(openDiagnostics, "TextColor3", "Accent")
    self:_bind(openDiagnostics, "BackgroundColor3", "Elevated")
    self._maid:Give(openDiagnostics.MouseButton1Click:Connect(function()
        self:ShowPage("Diagnostics")
    end))

    local row = new("TextButton", {
        Name = "ChestESP_Toggle",
        Position = UDim2.fromOffset(16, 49),
        Size = UDim2.new(1, -32, 0, 43),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local label = text(row, "Chest ESP", 16, scheme.Text, "bold")
    label.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(label, "TextColor3", "Text")
    local switch = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, row)
    rounded(switch, 9)
    self._switch = switch
    local dot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, switch)
    rounded(dot, 7)
    self._switchDot = dot

    local subtitle = text(panel, "ChestPreset_   •   2,000 studs   •   nearest 30 outlines", 11, scheme.Muted)
    subtitle.Position = UDim2.fromOffset(17, 100)
    subtitle.Size = UDim2.new(1, -34, 0, 38)
    self:_bind(subtitle, "TextColor3", "Muted")
    self._maid:Give(row.MouseButton1Click:Connect(function()
        local desired = not self._manager:GetFeatureState("ChestESP")
        local ok, err = self._manager:SetFeatureState("ChestESP", desired)
        if ok then
            self:Notify("Chest ESP " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("Chest ESP error: " .. tostring(err))
            self:_drawChestToggle(self._manager:GetFeatureState("ChestESP"))
        end
    end))
    -- Digging spots appear as DiggingPoint_<id> under InterestPoints.
    -- This toggle is independent of Chest ESP.
    local diggingRow = new("TextButton", {
        Name = "DiggingESP_Toggle",
        Position = UDim2.fromOffset(16, 151),
        Size = UDim2.new(1, -32, 0, 43),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local diggingLabel = text(diggingRow, "Digging Spot ESP", 16, scheme.Text, "bold")
    diggingLabel.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(diggingLabel, "TextColor3", "Text")
    local diggingSwitch = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, diggingRow)
    rounded(diggingSwitch, 9)
    self._diggingSwitch = diggingSwitch
    local diggingDot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, diggingSwitch)
    rounded(diggingDot, 7)
    self._diggingSwitchDot = diggingDot

    local diggingInfo = text(panel, "DiggingPoint_   •   2,000 studs   •   nearest 30 outlines",
        11, scheme.Muted)
    diggingInfo.Position = UDim2.fromOffset(17, 200)
    diggingInfo.Size = UDim2.new(1, -34, 0, 38)
    self:_bind(diggingInfo, "TextColor3", "Muted")
    self._maid:Give(diggingRow.MouseButton1Click:Connect(function()
        local desired = not self._manager:GetFeatureState("DiggingESP")
        local ok, err = self._manager:SetFeatureState("DiggingESP", desired)
        if ok then
            self:Notify("Digging ESP " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("Digging ESP error: " .. tostring(err))
            self:_drawDiggingToggle(self._manager:GetFeatureState("DiggingESP"))
        end
    end))
    -- Shipwreck_<id> objects appear alongside the game's InterestPoints.
    local shipwreckRow = new("TextButton", {
        Name = "ShipwreckESP_Toggle",
        Position = UDim2.fromOffset(16, 244),
        Size = UDim2.new(1, -32, 0, 40),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local shipwreckLabel = text(shipwreckRow, "Shipwreck ESP", 16, scheme.Text, "bold")
    shipwreckLabel.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(shipwreckLabel, "TextColor3", "Text")
    local shipwreckSwitch = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, shipwreckRow)
    rounded(shipwreckSwitch, 9)
    self._shipwreckSwitch = shipwreckSwitch
    local shipwreckDot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, shipwreckSwitch)
    rounded(shipwreckDot, 7)
    self._shipwreckSwitchDot = shipwreckDot

    local shipwreckInfo = text(panel, "Shipwreck_   •   2,000 studs   •   nearest 30 outlines", 11, scheme.Muted)
    shipwreckInfo.Position = UDim2.fromOffset(17, 290)
    shipwreckInfo.Size = UDim2.new(1, -34, 0, 33)
    self:_bind(shipwreckInfo, "TextColor3", "Muted")
    self._maid:Give(shipwreckRow.MouseButton1Click:Connect(function()
        local desired = not self._manager:GetFeatureState("ShipwreckESP")
        local ok, err = self._manager:SetFeatureState("ShipwreckESP", desired)
        if ok then
            self:Notify("Shipwreck ESP " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("Shipwreck ESP error: " .. tostring(err))
            self:_drawShipwreckToggle(self._manager:GetFeatureState("ShipwreckESP"))
        end
    end))
    self:_drawChestToggle(false)
    self:_drawDiggingToggle(false)
    self:_drawShipwreckToggle(false)
end

function MainWindow:_drawShipwreckToggle(enabled)
    if not self._shipwreckSwitch or not self._shipwreckSwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._shipwreckSwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._shipwreckSwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawDiggingToggle(enabled)
    if not self._diggingSwitch or not self._diggingSwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._diggingSwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._diggingSwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawChestToggle(enabled)
    if not self._switch or not self._switchDot then
        return
    end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._switch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._switchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_buildMovement(page)
    local scheme = Config.Themes.Default
    self:_pageTitle(page, "Movement", "WalkSpeed adjustment and optional flight experiments")
    local panel = self:_panel(page, 70, 295)

    local section = text(panel, "MOVEMENT", 13, scheme.Accent, "bold")
    section.Position = UDim2.fromOffset(18, 12)
    section.Size = UDim2.new(1, -30, 0, 24)
    self:_bind(section, "TextColor3", "Accent")

    local row = new("TextButton", {
        Name = "WalkSpeed_Toggle",
        Position = UDim2.fromOffset(16, 43),
        Size = UDim2.new(1, -32, 0, 37),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local label = text(row, "WalkSpeed", 16, scheme.Text, "bold")
    label.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(label, "TextColor3", "Text")

    local switch = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, row)
    rounded(switch, 9)
    self._flySwitch = switch

    local dot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, switch)
    rounded(dot, 7)
    self._flySwitchDot = dot

    self._maid:Give(row.MouseButton1Click:Connect(function()
        local desired = not self._manager:GetFeatureState("WalkSpeed")
        if desired and self._manager:HasFeature("GroundedFlyExperimental") then
            local ok, err = self._manager:SetFeatureState("GroundedFlyExperimental", false)
            if not ok then self:Notify(tostring(err)); return end
        end
        if desired and self._manager:HasFeature("FlyClassicStudio") then
            local stopped, reason = self._manager:SetFeatureState("FlyClassicStudio", false)
            if not stopped then
                self:Notify("Could not stop Classic Fly: " .. tostring(reason))
                return
            end
        end
        local ok, err = self._manager:SetFeatureState("WalkSpeed", desired)
        if ok then
            self:Notify("WalkSpeed " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("WalkSpeed error: " .. tostring(err))
            self:_drawWalkSpeedToggle(self._manager:GetFeatureState("WalkSpeed"))
        end
    end))

    -- WalkSpeed and the original Classic Fly remain separate features.
    -- Only show as usable when the actual controller is registered.
    local studioAvailable = self._manager:HasFeature("FlyClassicStudio")
    local classicRow = new("TextButton", {
        Name = "FlyClassicStudio_Toggle",
        Position = UDim2.fromOffset(16, 85),
        Size = UDim2.new(1, -32, 0, 37),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local classicLabel = text(classicRow,
        studioAvailable and "Classic Fly" or "Classic Fly (unavailable)",
        15, studioAvailable and scheme.Text or scheme.Muted, "bold")
    classicLabel.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(classicLabel, "TextColor3", studioAvailable and "Text" or "Muted")
    local classicSwitch = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, classicRow)
    rounded(classicSwitch, 9)
    self._classicFlySwitch = classicSwitch
    local classicDot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, classicSwitch)
    rounded(classicDot, 7)
    self._classicFlySwitchDot = classicDot
    self._maid:Give(classicRow.MouseButton1Click:Connect(function()
        if not studioAvailable then
            self:Notify("Classic Fly controller is not registered")
            return
        end
        local desired = not self._manager:GetFeatureState("FlyClassicStudio")
        if desired and self._manager:HasFeature("GroundedFlyExperimental") then
            local ok, err = self._manager:SetFeatureState("GroundedFlyExperimental", false)
            if not ok then self:Notify(tostring(err)); return end
        end
        if desired then
            local stopped, reason = self._manager:SetFeatureState("WalkSpeed", false)
            if not stopped then
                self:Notify("Could not stop WalkSpeed: " .. tostring(reason))
                return
            end
        end
        local ok, err = self._manager:SetFeatureState("FlyClassicStudio", desired)
        if ok then
            self:Notify("Classic Fly " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("Classic Fly error: " .. tostring(err))
            self:_drawClassicFlyToggle(self._manager:GetFeatureState("FlyClassicStudio"))
        end
    end))

    -- Local-only support contact experiment; no server authorization claimed.
    local groundedAvailable = self._manager:HasFeature("GroundedFlyExperimental")
    local groundedRow = new("TextButton", {
        Name = "GroundedFlyExperimental_Toggle",
        Position = UDim2.fromOffset(16, 127),
        Size = UDim2.new(1, -32, 0, 37),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, panel)
    local groundedLabel = text(groundedRow,
        groundedAvailable and "Grounded Fly Experimental (Client)" or "Grounded Fly (unavailable)",
        14, groundedAvailable and scheme.Text or scheme.Muted, "bold")
    groundedLabel.Size = UDim2.new(1, -80, 0, 29)
    self:_bind(groundedLabel, "TextColor3", groundedAvailable and "Text" or "Muted")
    local gs = new("Frame", {
        Position = UDim2.new(1, -34, 0, 4), Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated, BorderSizePixel = 0,
    }, groundedRow)
    rounded(gs, 9)
    self._groundedFlySwitch = gs
    local gd = new("Frame", {
        Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text, BorderSizePixel = 0,
    }, gs)
    rounded(gd, 7)
    self._groundedFlySwitchDot = gd
    self._maid:Give(groundedRow.MouseButton1Click:Connect(function()
        if not groundedAvailable then
            self:Notify("Local support controller unavailable")
            return
        end
        local desired = not self._manager:GetFeatureState("GroundedFlyExperimental")
        if desired then
            for _, featureId in ipairs({ "WalkSpeed", "FlyClassicStudio" }) do
                local ok, err = self._manager:SetFeatureState(featureId, false)
                if not ok then self:Notify(tostring(err)); return end
            end
        end
        local ok, err = self._manager:SetFeatureState("GroundedFlyExperimental", desired)
        if ok then
            self:Notify("Local support " .. (desired and "active (client only)" or "disabled"))
        else
            self:Notify("Grounded Fly error: " .. tostring(err))
            self:_drawGroundedFlyToggle(self._manager:GetFeatureState("GroundedFlyExperimental"))
        end
    end))

    local speedTitle = text(panel, "Movement Speed", 14, scheme.Muted, "bold")
    self._flySpeedTitle = speedTitle
    speedTitle.Position = UDim2.fromOffset(17, 169)
    speedTitle.Size = UDim2.fromOffset(200, 26)
    self:_bind(speedTitle, "TextColor3", "Muted")
    local speedLabel = text(panel, "16", 14, scheme.Accent, "bold")
    speedLabel.TextXAlignment = Enum.TextXAlignment.Right
    speedLabel.Position = UDim2.new(1, -78, 0, 169)
    speedLabel.Size = UDim2.fromOffset(60, 26)
    self:_bind(speedLabel, "TextColor3", "Accent")
    self._flySpeedLabel = speedLabel

    local track = new("Frame", {
        Name = "FlySpeedSlider",
        Position = UDim2.fromOffset(19, 207),
        Size = UDim2.new(1, -38, 0, 7),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
        Active = true,
    }, panel)
    rounded(track, 4)
    self:_bind(track, "BackgroundColor3", "Elevated")
    local fill = new("Frame", {
        Name = "Fill",
        Size = UDim2.fromScale(Config.WalkSpeedDefault / Config.FlyMaxSpeed, 1),
        BackgroundColor3 = scheme.Accent,
        BorderSizePixel = 0,
    }, track)
    rounded(fill, 4)
    self:_bind(fill, "BackgroundColor3", "Accent")
    self._flySpeedFill = fill

    local hitbox = new("TextButton", {
        Name = "SliderHitbox",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, -13),
        Size = UDim2.new(1, 0, 0, 33),
        Text = "",
        AutoButtonColor = false,
    }, track)

    local dragging = false
    local function updateSpeedFromX(x)
        if not track.Parent or track.AbsoluteSize.X < 1 then return end
        local fraction = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local speed = math.floor(Config.FlyMinSpeed + fraction * (Config.FlyMaxSpeed - Config.FlyMinSpeed) + 0.5)
        local ok, err = self._manager:SetFeatureSpeed("WalkSpeed", speed)
        if ok and studioAvailable then
            ok, err = self._manager:SetFeatureSpeed("FlyClassicStudio", speed)
        end
        if ok and groundedAvailable then
            ok, err = self._manager:SetFeatureSpeed("GroundedFlyExperimental", speed)
        end
        if ok then
            self:_drawFlySpeed()
        else
            self:Notify("Movement speed error: " .. tostring(err))
        end
    end
    self._maid:Give(hitbox.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = true
        updateSpeedFromX(input.Position.X)
    end))
    self._maid:Give(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            updateSpeedFromX(input.Position.X)
        end
    end))
    self._maid:Give(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
    local controls = text(panel, "WASD: normal walk  •  WalkSpeed is client-side only", 11, scheme.Muted)
    controls.Position = UDim2.fromOffset(17, 225)
    controls.Size = UDim2.new(1, -34, 0, 30)
    self:_bind(controls, "TextColor3", "Muted")
    local offsetLabel = text(panel, "Support offset: +0.00 studs", 12, scheme.Muted)
    offsetLabel.Position = UDim2.fromOffset(17, 261)
    offsetLabel.Size = UDim2.new(1, -145, 0, 23)
    self:_bind(offsetLabel, "TextColor3", "Muted")
    self._groundedOffsetLabel = offsetLabel
    local function offsetBy(delta)
        if not groundedAvailable then
            self:Notify("Local support controller unavailable")
            return
        end
        local value = math.clamp((self._manager:GetFeatureOffset("GroundedFlyExperimental") or 0) + delta, -1.5, 1.5)
        local ok, err = self._manager:SetFeatureOffset("GroundedFlyExperimental", value)
        if ok then self:_drawGroundedOffset() else self:Notify(tostring(err)) end
    end
    local minus = self:_actionButton(panel, 256, "−", function() offsetBy(-0.25) end)
    minus.Position = UDim2.new(1, -126, 0, 256)
    minus.Size = UDim2.fromOffset(44, 30)
    local plus = self:_actionButton(panel, 256, "+", function() offsetBy(0.25) end)
    plus.Position = UDim2.new(1, -72, 0, 256)
    plus.Size = UDim2.fromOffset(44, 30)
    self:_drawWalkSpeedToggle(false)
    self:_drawClassicFlyToggle(false)
    self:_drawGroundedFlyToggle(false)
    self:_drawGroundedOffset()
    self:_drawFlySpeed()

    local wingsPanel = self:_panel(page, 372, 50)
    local wingsRow = new("TextButton", {
        Name = "ClassicWingsVisuals_Toggle",
        Position = UDim2.fromOffset(15, 5),
        Size = UDim2.new(1, -30, 0, 40),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, wingsPanel)
    local wingsLabel = text(wingsRow, "Classic Fly - Wings Visuals (cosmetic)", 13, scheme.Text, "bold")
    wingsLabel.Position = UDim2.fromOffset(2, 0)
    wingsLabel.Size = UDim2.new(1, -85, 1, 0)
    self:_bind(wingsLabel, "TextColor3", "Text")
    local wingsSwitch = new("Frame", {
        Position = UDim2.new(1, -36, 0, 10),
        Size = UDim2.fromOffset(32, 18),
        BackgroundColor3 = scheme.Elevated,
        BorderSizePixel = 0,
    }, wingsRow)
    rounded(wingsSwitch, 9)
    self._classicWingsSwitch = wingsSwitch
    local wingsDot = new("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = scheme.Text,
        BorderSizePixel = 0,
    }, wingsSwitch)
    rounded(wingsDot, 7)
    self._classicWingsSwitchDot = wingsDot
    self._maid:Give(wingsRow.MouseButton1Click:Connect(function()
        if not self._manager:GetFeatureState("FlyClassicStudio") then
            self:Notify("Enable Classic Fly first - wings are visual only")
            return
        end
        local desired = not self._manager:GetFeatureState("ClassicWingsVisuals")
        local ok, err = self._manager:SetFeatureState("ClassicWingsVisuals", desired)
        if ok then
            self:Notify("Cosmetic wings " .. (desired and "enabled" or "disabled"))
        else
            self:Notify("Wings error: " .. tostring(err))
            self:_drawClassicWingsToggle(self._manager:GetFeatureState("ClassicWingsVisuals"))
        end
    end))
    self:_drawClassicWingsToggle(false)
end

function MainWindow:_drawClassicWingsToggle(enabled)
    if not self._classicWingsSwitch or not self._classicWingsSwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._classicWingsSwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._classicWingsSwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawWalkSpeedToggle(enabled)
    if not self._flySwitch or not self._flySwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._flySwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._flySwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawClassicFlyToggle(enabled)
    if not self._classicFlySwitch or not self._classicFlySwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._classicFlySwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._classicFlySwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawGroundedFlyToggle(enabled)
    if not self._groundedFlySwitch or not self._groundedFlySwitchDot then return end
    local scheme = Config.Themes[self._themeName]
    TweenService:Create(self._groundedFlySwitch, SWITCH_TWEEN, {
        BackgroundColor3 = enabled and scheme.Accent or scheme.Elevated,
    }):Play()
    TweenService:Create(self._groundedFlySwitchDot, SWITCH_TWEEN, {
        Position = UDim2.fromOffset(enabled and 16 or 2, 2),
        BackgroundColor3 = enabled and scheme.Background or scheme.Text,
    }):Play()
end

function MainWindow:_drawGroundedOffset()
    if not self._groundedOffsetLabel then return end
    local offset = self._manager:GetFeatureOffset("GroundedFlyExperimental") or 0
    self._groundedOffsetLabel.Text = string.format("Support offset: %+.2f studs", offset)
end

function MainWindow:_drawFlySpeed()
    local speed = (self._manager:GetFeatureState("GroundedFlyExperimental")
        and self._manager:GetFeatureSpeed("GroundedFlyExperimental"))
        or (self._manager:GetFeatureState("FlyClassicStudio")
            and self._manager:GetFeatureSpeed("FlyClassicStudio"))
        or self._manager:GetFeatureSpeed("WalkSpeed") or Config.WalkSpeedDefault
    if self._flySpeedTitle then
        self._flySpeedTitle.Text = self._manager:GetFeatureState("GroundedFlyExperimental")
            and "Support follow speed"
            or (self._manager:GetFeatureState("FlyClassicStudio") and "Classic Fly Speed" or "WalkSpeed")
    end
    if self._flySpeedLabel then
        self._flySpeedLabel.Text = tostring(math.floor(speed + 0.5))
    end
    if self._flySpeedFill then
        local frac = (speed - Config.FlyMinSpeed) / (Config.FlyMaxSpeed - Config.FlyMinSpeed)
        self._flySpeedFill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
    end
end

function MainWindow:_actionButton(parent, y, caption, click)
    local scheme = Config.Themes.Default
    local button = new("TextButton", {
        Position = UDim2.fromOffset(16, y),
        Size = UDim2.new(1, -32, 0, 37),
        Text = caption,
        Font = Enum.Font.Code,
        TextSize = 15,
        TextColor3 = scheme.Text,
        TextXAlignment = Enum.TextXAlignment.Center,
        BackgroundColor3 = scheme.Elevated,
        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, parent)
    rounded(button, 5)
    self:_bind(button, "TextColor3", "Text")
    self:_bind(button, "BackgroundColor3", "Elevated")
    self._maid:Give(button.MouseButton1Click:Connect(click))
    return button
end

function MainWindow:_buildDiagnostics(page)
    -- Scrollable overview: retains all existing diagnostics and adds an in-GUI
    -- live debug panel plus a bounded event history.
    local scroll = new("ScrollingFrame", {
        Name = "MovementDiagnosticsScroll",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(0, 0, 0, 1210),
        ScrollBarThickness = 5,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, page)
    page = scroll
    self:_pageTitle(page, "Diagnostics", "Movement > Diagnostics  •  Client-only live telemetry")
    local scheme = Config.Themes.Default
    local panel = self:_panel(page, 76, 262)
    self._diagnosticValues = {}
    local rows = {
        { "Movement mode", "fly" },
        { "Selected speed", "speed" },
        { "Character", "character" },
        { "Root present", "root" },
        { "Flight objects", "objects" },
        { "Position (XYZ)", "position" },
        { "Velocity (XYZ)", "velocity" },
        { "Rotation (XYZ)", "rotation" },
        { "Humanoid", "humanoid" },
        { "Time in air", "air" },
        { "Large position jumps", "jumps" },
        { "Fly safety", "safety" },
        { "Grounded support test", "serverGap" },
    }
    for i, row in ipairs(rows) do
        local y = 9 + (i - 1) * 19
        local left = text(panel, row[1], 12, scheme.Muted)
        left.Position = UDim2.fromOffset(15, y)
        left.Size = UDim2.new(0.38, -15, 0, 19)
        self:_bind(left, "TextColor3", "Muted")
        local right = text(panel, "--", 12, scheme.Text, "bold")
        right.Position = UDim2.new(0.38, 0, 0, y)
        right.Size = UDim2.new(0.62, -16, 0, 19)
        right.TextXAlignment = Enum.TextXAlignment.Right
        right.TextTruncate = Enum.TextTruncate.AtEnd
        self:_bind(right, "TextColor3", "Text")
        self._diagnosticValues[row[2]] = right
    end

    local note = self:_panel(page, 342, 27)
    local description = text(note,
        "No F9 needed. Local physics only; server position and contact are unknown.",
        12, scheme.Muted)
    description.Position = UDim2.fromOffset(15, 5)
    description.Size = UDim2.new(1, -30, 1, -10)
    self:_bind(description, "TextColor3", "Muted")

    local debugPanel = self:_panel(page, 379, 343)
    local debugTitle = text(debugPanel, "LIVE DEBUG  /  LOCAL CLIENT", 14, scheme.Accent, "bold")
    debugTitle.Position = UDim2.fromOffset(15, 8)
    debugTitle.Size = UDim2.new(1, -30, 0, 23)
    self:_bind(debugTitle, "TextColor3", "Accent")
    self._debugValues = {}
    local fields = {
        { "Character loaded", "characterLoaded" },
        { "Humanoid state", "state" },
        { "FloorMaterial", "floor" },
        { "Root position", "rootPosition" },
        { "Root velocity", "rootVelocity" },
        { "Root anchored", "anchored" },
        { "Grounded controller", "groundedEnabled" },
        { "Support platform", "platformExists" },
        { "Platform position", "platformPosition" },
        { "Vertical offset", "offset" },
        { "Local contact candidate", "contact" },
        { "Feet-to-platform", "distance" },
        { "Active controller", "activeController" },
        { "Selected speed", "activeSpeed" },
        { "Ground state", "groundState" },
        { "Last state transition", "transition" },
    }
    for i, field in ipairs(fields) do
        local y = 33 + (i - 1) * 18
        local label = text(debugPanel, field[1], 12, scheme.Muted)
        label.Position = UDim2.fromOffset(15, y)
        label.Size = UDim2.new(0.43, -15, 0, 18)
        self:_bind(label, "TextColor3", "Muted")
        local value = text(debugPanel, "--", 12, scheme.Text, "bold")
        value.Position = UDim2.new(0.43, 0, 0, y)
        value.Size = UDim2.new(0.57, -15, 0, 18)
        value.TextTruncate = Enum.TextTruncate.AtEnd
        value.TextXAlignment = Enum.TextXAlignment.Right
        self:_bind(value, "TextColor3", "Text")
        self._debugValues[field[2]] = value
    end

    -- Manual read-only reference sampling: this never activates Skywalker.
    local compare = self:_panel(page, 731, 146)
    local compareTitle = text(compare, "FLIGHT COMPARISON  /  OBSERVATION ONLY", 13, scheme.Accent, "bold")
    compareTitle.Position = UDim2.fromOffset(15, 7)
    compareTitle.Size = UDim2.new(1, -30, 0, 23)
    self:_bind(compareTitle, "TextColor3", "Accent")
    local compareHint = text(compare,
        "Activate the real Skywalker ability yourself before recording it.", 11, scheme.Muted)
    compareHint.Position = UDim2.fromOffset(15, 30)
    compareHint.Size = UDim2.new(1, -30, 0, 18)
    self:_bind(compareHint, "TextColor3", "Muted")
    local function compareButton(caption, x, width, callback)
        local button = new("TextButton", {
            Name = caption:gsub("[^%a]", ""),
            Text = caption, Position = UDim2.fromOffset(x, 54),
            Size = UDim2.fromOffset(width, 29),
            Font = Enum.Font.Code, TextSize = 12,
            BackgroundColor3 = scheme.Elevated,
            TextColor3 = scheme.Text, BorderSizePixel = 0,
        }, compare)
        rounded(button, 5)
        self:_bind(button, "BackgroundColor3", "Elevated")
        self:_bind(button, "TextColor3", "Text")
        self._maid:Give(button.MouseButton1Click:Connect(callback))
    end
    compareButton("Record Skywalker", 15, 154, function()
        if self:_activeControllerName() ~= "OFF" then
            self:Notify("Disable HOLLOWED Fly before recording real Skywalker")
            return
        end
        self:_startFlightComparison("Skywalker")
    end)
    compareButton("Record Classic", 177, 139, function()
        if not self._manager:GetFeatureState("FlyClassicStudio") then
            self:Notify("Enable Classic Fly before recording Classic")
            return
        end
        self:_startFlightComparison("Classic")
    end)
    compareButton("Stop / Save", 324, 122, function()
        self:_finishFlightComparison("user stop")
    end)
    local summary = text(compare, "Skywalker: no sample    Classic: no sample", 11, scheme.Text)
    summary.Position = UDim2.fromOffset(15, 90)
    summary.Size = UDim2.new(1, -30, 0, 42)
    summary.TextYAlignment = Enum.TextYAlignment.Top
    self:_bind(summary, "TextColor3", "Text")
    self._comparisonLabel = summary

    local logsPanel = self:_panel(page, 886, 306)
    local heading = text(logsPanel, "EVENT LOG  /  LAST 100", 14, scheme.Accent, "bold")
    heading.Position = UDim2.fromOffset(15, 8)
    heading.Size = UDim2.new(1, -30, 0, 24)
    self:_bind(heading, "TextColor3", "Accent")

    local buttons = {
        { "Clear Logs", 15, 104, function()
            table.clear(self._debugLog)
            self:_drawDebugLog()
        end },
        { "Copy Diagnostics", 128, 147, function()
            local snapshot = self:_diagnosticsText()
            local clipboard = (type(setclipboard) == "function" and setclipboard)
                or (type(toclipboard) == "function" and toclipboard)
            if clipboard then
                local ok = pcall(clipboard, snapshot)
                if ok then
                    self:Notify("Diagnostics copied to clipboard")
                    return
                end
            end
            if self._debugCopyBox then
                self._debugCopyBox.Visible = true
                if self._debugCloseCopy then self._debugCloseCopy.Visible = true end
                self._debugCopyBox.Text = snapshot
                self._debugCopyBox:CaptureFocus()
                self._debugCopyBox.CursorPosition = 1
                self._debugCopyBox.SelectionStart = #snapshot + 1
            end
            self:Notify("Clipboard unavailable: select/copy the text in the box")
        end },
        { "Pause Updates", 285, 124, function()
            self._debugPaused = not self._debugPaused
            if self._debugPauseButton then
                self._debugPauseButton.Text = self._debugPaused and "Resume Updates" or "Pause Updates"
            end
            self:_appendDebugLog(self._debugPaused and "Live display paused" or "Live display resumed")
        end },
    }
    for _, descriptor in ipairs(buttons) do
        local btn = new("TextButton", {
            Name = descriptor[1]:gsub("%s", ""),
            Text = descriptor[1],
            Position = UDim2.fromOffset(descriptor[2], 39),
            Size = UDim2.fromOffset(descriptor[3], 29),
            Font = Enum.Font.Code,
            TextSize = 12,
            BackgroundColor3 = scheme.Elevated,
            TextColor3 = scheme.Text,
            BorderSizePixel = 0,
        }, logsPanel)
        rounded(btn, 5)
        self:_bind(btn, "BackgroundColor3", "Elevated")
        self:_bind(btn, "TextColor3", "Text")
        self._maid:Give(btn.MouseButton1Click:Connect(descriptor[4]))
        if descriptor[1] == "Pause Updates" then self._debugPauseButton = btn end
    end

    local logScroll = new("ScrollingFrame", {
        Name = "RecentEvents",
        Position = UDim2.fromOffset(15, 78),
        Size = UDim2.new(1, -30, 0, 208),
        CanvasSize = UDim2.fromOffset(0, 208),
        ScrollBarThickness = 5,
        BackgroundColor3 = scheme.Background,
        BorderSizePixel = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, logsPanel)
    rounded(logScroll, 5)
    self:_bind(logScroll, "BackgroundColor3", "Background")
    local logText = text(logScroll, "No events yet", 12, scheme.Text)
    logText.Name = "LogText"
    logText.Font = Enum.Font.Code
    logText.TextXAlignment = Enum.TextXAlignment.Left
    logText.TextYAlignment = Enum.TextYAlignment.Top
    logText.TextWrapped = true
    logText.Position = UDim2.fromOffset(8, 6)
    logText.Size = UDim2.new(1, -24, 0, 200)
    self:_bind(logText, "TextColor3", "Text")
    self._debugLogLabel = logText
    self._debugLogScroller = logScroll

    -- Selectable fallback: user may focus, select all, and copy manually.
    local copyBox = new("TextBox", {
        Name = "SelectDiagnosticsText",
        Visible = false,
        Position = UDim2.fromOffset(15, 79),
        Size = UDim2.new(1, -30, 0, 207),
        Text = "",
        TextEditable = true,
        ClearTextOnFocus = false,
        MultiLine = true,
        TextWrapped = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Code,
        TextSize = 12,
        TextColor3 = scheme.Text,
        BackgroundColor3 = scheme.Background,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, logsPanel)
    self._debugCopyBox = copyBox
    self:_bind(copyBox, "TextColor3", "Text")
    self:_bind(copyBox, "BackgroundColor3", "Background")
    local closeCopy = new("TextButton", {
        Name = "CloseCopyView",
        Text = "Close text view",
        Position = UDim2.new(1, -146, 0, 8),
        Size = UDim2.fromOffset(128, 25),
        Font = Enum.Font.Code,
        TextSize = 12,
        TextColor3 = scheme.Text,
        BackgroundColor3 = scheme.Elevated,
        Visible = false,
        ZIndex = 6,
    }, logsPanel)
    self:_bind(closeCopy, "TextColor3", "Text")
    self:_bind(closeCopy, "BackgroundColor3", "Elevated")
    self._debugCloseCopy = closeCopy
    self._maid:Give(closeCopy.MouseButton1Click:Connect(function()
        copyBox.Visible = false
        closeCopy.Visible = false
    end))
end

local function diagnosticVector(vector)
    return string.format("%.1f, %.1f, %.1f", vector.X, vector.Y, vector.Z)
end

local function debugClock()
    return os.date("%H:%M:%S") .. string.format(".%02d", math.floor(os.clock() * 100) % 100)
end

function MainWindow:_drawDebugLog()
    local lines = self._debugLog
    if not self._debugLogLabel then return end
    self._debugLogLabel.Text = #lines > 0 and table.concat(lines, "\n") or "No events yet"
    local totalHeight = math.max(200, 8 + #lines * 33)
    self._debugLogLabel.Size = UDim2.new(1, -24, 0, totalHeight)
    self._debugLogScroller.CanvasSize = UDim2.fromOffset(0, totalHeight + 10)
    self._debugLogScroller.CanvasPosition = Vector2.new(0,
        math.max(0, totalHeight + 10 - self._debugLogScroller.AbsoluteSize.Y))
end

function MainWindow:_appendDebugLog(message)
    if self._closed then return end
    local entry = "[" .. debugClock() .. "] " .. tostring(message)
    local history = self._debugLog
    history[#history + 1] = entry
    while #history > 100 do table.remove(history, 1) end
    self:_drawDebugLog()
end

function MainWindow:_debugToast(key, message, minimumInterval)
    if self._closed then return end
    local now = os.clock()
    if now - (self._debugToastCooldowns[key] or -math.huge) < (minimumInterval or 10) then
        return
    end
    self._debugToastCooldowns[key] = now
    self:Notify(message)
end

function MainWindow:_activeControllerName()
    if self._manager:GetFeatureState("WalkSpeed") then return "WalkSpeed" end
    if self._manager:GetFeatureState("FlyClassicStudio") then return "Classic Fly" end
    if self._manager:GetFeatureState("GroundedFlyExperimental") then
        return "Grounded Fly (client only)"
    end
    return "OFF"
end

function MainWindow:_comparisonSummary(sample)
    if not sample then return "no sample" end
    return string.format("%.1fs, airborne %.1fs (max %.1fs), jumps %d, anchored %d/%d",
        sample.Duration, sample.Airborne, sample.MaxAirStreak,
        sample.Jumps, sample.AnchoredSamples, sample.Samples)
end

function MainWindow:_drawComparison()
    if not self._comparisonLabel then return end
    local active = self._comparisonActive
    local sky = self._comparisonResults.Skywalker
    local classic = self._comparisonResults.Classic
    local status = active and ("Recording " .. active.Label .. " (manual reference)")
        or "Idle (Skywalker activation not controlled by HOLLOWED)"
    self._comparisonLabel.Text = status .. "\n" ..
        "Skywalker: " .. self:_comparisonSummary(sky) .. "\n" ..
        "Classic: " .. self:_comparisonSummary(classic)
end

function MainWindow:_startFlightComparison(label)
    if self._comparisonActive then
        self:_finishFlightComparison("switched reference")
    end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root:IsA("BasePart") then
        self:Notify("Cannot sample: character components missing")
        return
    end
    self._comparisonActive = {
        Label = label, Started = os.clock(), Character = character,
        Duration = 0, Airborne = 0, AirStreak = 0, MaxAirStreak = 0,
        Jumps = 0, Samples = 0, AnchoredSamples = 0,
        LastFloor = humanoid.FloorMaterial.Name,
        LastState = humanoid:GetState().Name,
        FinalFloor = humanoid.FloorMaterial.Name,
        FinalState = humanoid:GetState().Name,
    }
    self:_appendDebugLog("Started manual " .. label ..
        " reference (read-only; no ability activation)")
    self:_drawComparison()
end

function MainWindow:_finishFlightComparison(reason)
    local sample = self._comparisonActive
    if not sample then return end
    sample.Duration = os.clock() - sample.Started
    self._comparisonActive = nil
    self._comparisonResults[sample.Label] = sample
    self:_appendDebugLog(string.format(
        "%s reference saved (%s): %.1fs total; %.1fs airborne; longest air %.1fs; jumps %d; anchored samples %d/%d; final %s/%s",
        sample.Label, tostring(reason), sample.Duration, sample.Airborne,
        sample.MaxAirStreak, sample.Jumps, sample.AnchoredSamples,
        sample.Samples, sample.FinalFloor, sample.FinalState))
    self:_drawComparison()
end

function MainWindow:_sampleFlightComparison(dt, character, root, humanoid, floor, state)
    local sample = self._comparisonActive
    if not sample then return end
    if character ~= sample.Character or not root or not root:IsA("BasePart")
        or not humanoid then
        self:_finishFlightComparison("character changed")
        return
    end
    if sample.Label == "Classic" and not self._manager:GetFeatureState("FlyClassicStudio") then
        self:_finishFlightComparison("Classic disabled")
        return
    end
    if sample.Label == "Skywalker" and self:_activeControllerName() ~= "OFF" then
        self:_finishFlightComparison("HOLLOWED controller enabled")
        return
    end
    local elapsed = math.max(0, math.min(dt, 0.5))
    sample.Duration = os.clock() - sample.Started
    sample.Samples += 1
    if root.Anchored then sample.AnchoredSamples += 1 end
    if floor == "Air" then
        sample.Airborne += elapsed
        sample.AirStreak += elapsed
        sample.MaxAirStreak = math.max(sample.MaxAirStreak, sample.AirStreak)
    else
        sample.AirStreak = 0
    end
    sample.FinalFloor, sample.FinalState = floor, state
    if sample.LastFloor ~= floor or sample.LastState ~= state then
        self:_appendDebugLog(string.format(
            "%s reference: floor %s > %s, state %s > %s, elapsed %.1fs",
            sample.Label, sample.LastFloor, floor, sample.LastState, state,
            sample.Duration))
        sample.LastFloor, sample.LastState = floor, state
    end
    self:_drawComparison()
end

function MainWindow:_diagnosticsText()
    local lines = {
        "HOLLOWED - LOCAL CLIENT DIAGNOSTICS",
        "Captured at " .. os.date("%Y-%m-%d %H:%M:%S"),
        "Server authority: NOT AVAILABLE",
        "Active controller: " .. self:_activeControllerName(),
        "",
        "LIVE VALUES",
    }
    if self._debugValues then
        local keys = {
            "characterLoaded", "state", "floor", "rootPosition",
            "rootVelocity", "anchored", "groundedEnabled",
            "platformExists", "platformPosition", "offset", "contact",
            "distance", "activeController", "activeSpeed",
            "groundState", "transition",
        }
        for _, key in ipairs(keys) do
            local field = self._debugValues[key]
            lines[#lines + 1] = key .. ": " .. (field and field.Text or "--")
        end
    end
    if self._diagnosticValues then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "ORIGINAL DIAGNOSTICS"
        for _, key in ipairs({
            "fly", "speed", "character", "root", "objects", "position",
            "velocity", "rotation", "humanoid", "air", "jumps", "safety", "serverGap",
        }) do
            local label = self._diagnosticValues[key]
            lines[#lines + 1] = key .. ": " .. (label and label.Text or "--")
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "FLIGHT COMPARISON (MANUALLY LABELED)"
    if self._comparisonActive then
        lines[#lines + 1] = "Currently recording: " .. self._comparisonActive.Label
    end
    for _, label in ipairs({ "Skywalker", "Classic" }) do
        local sample = self._comparisonResults[label]
        lines[#lines + 1] = label .. ": " .. self:_comparisonSummary(sample)
        if sample then
            lines[#lines + 1] = "  final floor/state: " ..
                sample.FinalFloor .. "/" .. sample.FinalState
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "EVENT LOG (last 100)"
    for _, entry in ipairs(self._debugLog) do
        lines[#lines + 1] = entry
    end
    return table.concat(lines, "\n")
end

function MainWindow:_sampleDebugPanel(dt)
    if self._closed then return end
    self._debugElapsed += dt
    if self._debugElapsed < 0.2 then return end
    self._debugElapsed = 0

    local player = Players.LocalPlayer
    local character = player and player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and not root:IsA("BasePart") then root = nil end
    local info = self._manager:GetFeatureDebugInfo("GroundedFlyExperimental")
    local enabled = self._manager:GetFeatureState("GroundedFlyExperimental")
    local supportExists = info ~= nil and info.PlatformExists == true
    local supportPos = info and info.PlatformPosition
    local floor = humanoid and humanoid.FloorMaterial.Name or "Unknown"
    local state = humanoid and humanoid:GetState().Name or "Unknown"
    local controller = self:_activeControllerName()
    local movementSpeed = enabled and self._manager:GetFeatureSpeed("GroundedFlyExperimental")
        or (controller == "Classic Fly" and self._manager:GetFeatureSpeed("FlyClassicStudio"))
        or self._manager:GetFeatureSpeed("WalkSpeed") or 0
    local possibleContact = info and info.LocalContactCandidate == true
    local feetDistance = info and info.FeetToPlatform

    if supportExists ~= self._debugLastPlatform then
        self._debugLastPlatform = supportExists
        self:_appendDebugLog("Local support platform " ..
            (supportExists and "created" or "removed"))
        self:_debugToast("platform:" .. tostring(supportExists),
            supportExists and "Local support platform created" or "Local support platform removed", 8)
    end
    if possibleContact ~= self._debugLastContact then
        self._debugLastContact = possibleContact
        self:_appendDebugLog("Local support proximity " ..
            (possibleContact and "detected (candidate only)" or "lost"))
        if possibleContact then
            self:_debugToast("contact", "Local support proximity detected (not server contact)", 15)
        end
    end
    if controller ~= self._debugLastController then
        self._debugLastController = controller
        self:_appendDebugLog("Active controller: " .. controller)
    end

    if self._debugPaused or not self._debugValues then return end
    local v = self._debugValues
    v.characterLoaded.Text = character and "YES" or "NO"
    v.state.Text = state
    v.floor.Text = floor
    v.rootPosition.Text = root and diagnosticVector(root.Position) or "--"
    v.rootVelocity.Text = root and diagnosticVector(root.AssemblyLinearVelocity) or "--"
    v.anchored.Text = root and tostring(root.Anchored) or "--"
    v.groundedEnabled.Text = enabled and "ON (LOCAL)" or "OFF"
    v.platformExists.Text = supportExists and "YES (LOCAL)" or "NO"
    v.platformPosition.Text = supportPos and diagnosticVector(supportPos) or "--"
    v.offset.Text = info and string.format("%+.2f studs", info.VerticalOffset or 0) or "--"
    v.contact.Text = info and (possibleContact and "Candidate YES" or "Candidate NO") or "--"
    v.distance.Text = feetDistance and string.format("%.2f studs (feet/top)", feetDistance) or "--"
    v.activeController.Text = controller
    v.activeSpeed.Text = string.format("%.0f studs/s", movementSpeed)
    v.groundState.Text = not humanoid and "Unknown" or (floor == "Air" and "Airborne (local)" or "Grounded (local)")
    v.transition.Text = self._debugLastTransition
    self._debugSnapshot = self:_diagnosticsText()
end

function MainWindow:_sampleDiagnostics(dt)
    -- Low-overhead, read-only client telemetry; no physics or character writes.
    if self._closed then return end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local now = os.clock()
    if character ~= self._diagnosticLastCharacter then
        if character then
            if self._debugSawCharacter then
                self:_appendDebugLog("Character respawned")
                self:_debugToast("respawn", "Character respawn detected", 5)
            else
                self:_appendDebugLog("Character loaded")
                self._debugSawCharacter = true
            end
        elseif self._diagnosticLastCharacter ~= nil then
            self:_appendDebugLog("Character removed")
        end
        self._debugLastTransition = "None"
        self._diagnosticLastCharacter = character
        self._diagnosticLastPosition = nil
        self._diagnosticLastSample = nil
        self._diagnosticAirTime = 0
        self._diagnosticJumpCount = 0
        self._diagnosticGroundJumps = 0
        self._diagnosticAirJumps = 0
        self._diagnosticLastSurface = nil
        self._diagnosticLastState = nil
        self._recentFlyJumps = {}
        -- Movement diagnostics remain active; WalkSpeed needs no flight-safety timer.
    end
    local floor = humanoid and humanoid.FloorMaterial.Name or "Unknown"
    local state = humanoid and humanoid:GetState().Name or "Unknown"
    local airborne = floor == "Air"
    if floor ~= self._diagnosticLastSurface or state ~= self._diagnosticLastState then
        if self._diagnosticLastState ~= nil and state ~= self._diagnosticLastState then
            self._debugLastTransition = self._diagnosticLastState .. " > " .. state
            self:_appendDebugLog("Humanoid state: " .. self._debugLastTransition)
            if state == "Freefall" then
                self:_debugToast("freefall", "Character entered Freefall (client)", 10)
            end
        end
        if self._diagnosticLastSurface ~= nil and floor ~= self._diagnosticLastSurface then
            self:_appendDebugLog("FloorMaterial: " .. self._diagnosticLastSurface .. " > " .. floor)
        end
        if self._diagnosticLastSurface ~= nil and self._diagnosticLastState ~= nil then
            print(string.format("[HOLLOWED telemetry] %.2f sec: state %s -> %s; floor %s -> %s; rootAnchored=%s; velocity=%s",
                now, self._diagnosticLastState, state, self._diagnosticLastSurface, floor,
                tostring(root and root:IsA("BasePart") and root.Anchored or false),
                (root and root:IsA("BasePart")) and diagnosticVector(root.AssemblyLinearVelocity) or "--"))
        end
        self._diagnosticLastSurface = floor
        self._diagnosticLastState = state
    end
    if airborne then
        self._diagnosticAirTime += math.max(0, math.min(dt, 0.5))
    else
        self._diagnosticAirTime = 0
    end
    self._diagnosticElapsed += dt
    if self._diagnosticElapsed < 0.25 then return end
    local sampleElapsed = self._diagnosticElapsed
    self._diagnosticElapsed = 0
    self:_sampleFlightComparison(sampleElapsed, character, root, humanoid, floor, state)

    if root and root:IsA("BasePart") then
        if self._diagnosticLastPosition and self._diagnosticLastSample then
            local elapsed = math.max(now - self._diagnosticLastSample, 0.001)
            local displacement = (root.Position - self._diagnosticLastPosition).Magnitude
            local selectedSpeed = self._manager:GetFeatureSpeed("WalkSpeed") or 0
            -- Count anomalously large jumps, but never identify them as anti-cheat.
            if displacement > math.max(50, (selectedSpeed + 30) * elapsed * 2.5) then
                self._diagnosticJumpCount += 1
                if self._comparisonActive then
                    self._comparisonActive.Jumps += 1
                    self:_appendDebugLog(string.format(
                        "%s reference position jump: %.1f studs after %.1fs (floor=%s state=%s; local observation)",
                        self._comparisonActive.Label, displacement,
                        os.clock() - self._comparisonActive.Started, floor, state))
                end
                self:_appendDebugLog(string.format(
                    "Unexpected position change: %.1f studs / %.3fs; %s; %s (client only)",
                    displacement, elapsed, floor, state))
                self:_debugToast("positionJump", "Large client position change detected", 10)
                if airborne then
                    self._diagnosticAirJumps += 1
                else
                    self._diagnosticGroundJumps += 1
                end
                print(string.format("[HOLLOWED telemetry] anomalous displacement %.1f studs / %.3f sec; floor=%s; state=%s; anchored=%s; controller=%s",
                    displacement, elapsed, floor, state, tostring(root.Anchored),
                    self._manager:GetFeatureState("WalkSpeed") and "WalkSpeed"
                        or (self._manager:GetFeatureState("FlyClassicStudio") and "Classic"
            or (self._manager:GetFeatureState("GroundedFlyExperimental") and "Grounded Local" or "OFF"))))
                -- WalkSpeed adjusts Humanoid.WalkSpeed only; do not auto-disable
                -- it due to unrelated airborne teleports or large position changes.
            end
        end
        self._diagnosticLastPosition = root.Position
        self._diagnosticLastSample = now
    else
        self._diagnosticLastPosition = nil
        self._diagnosticLastSample = nil
    end
    -- Pause affects display updates, not safety monitoring or event capture.
    if self._debugPaused or not self._diagnosticValues then return end

    local values = self._diagnosticValues
    values.fly.Text = self._manager:GetFeatureState("WalkSpeed") and "WalkSpeed"
        or (self._manager:GetFeatureState("FlyClassicStudio") and "Classic"
                or (self._manager:GetFeatureState("GroundedFlyExperimental") and "Grounded Exp" or "OFF"))
    values.speed.Text = tostring(
        (self._manager:GetFeatureState("GroundedFlyExperimental")
            and self._manager:GetFeatureSpeed("GroundedFlyExperimental"))
        or (self._manager:GetFeatureState("FlyClassicStudio")
            and self._manager:GetFeatureSpeed("FlyClassicStudio"))
        or self._manager:GetFeatureSpeed("WalkSpeed") or "--")
    values.character.Text = character and character:GetFullName() or "Not found"
    values.root.Text = (root and root:IsA("BasePart")) and "YES" or "NO"
    if root and root:IsA("BasePart") then
        local attachment = root:FindFirstChild("HollowedFlyAttachment")
        local velocity = root:FindFirstChild("HollowedFlyLinearVelocity")
        local orientation = root:FindFirstChild("HollowedFlyOrientation")
        values.objects.Text = string.format("A %s / V %s / O %s / Anchored %s",
            attachment and "Y" or "N", velocity and "Y" or "N", orientation and "Y" or "N",
            root.Anchored and "Y" or "N")
        values.position.Text = diagnosticVector(root.Position)
        values.velocity.Text = diagnosticVector(root.AssemblyLinearVelocity)
        values.rotation.Text = diagnosticVector(root.Orientation)
    else
        values.objects.Text = "No HumanoidRootPart"
        values.position.Text = "--"
        values.velocity.Text = "--"
        values.rotation.Text = "--"
    end
    values.humanoid.Text = humanoid and
        (state .. " / Floor " .. floor .. " / Stand " .. tostring(humanoid.PlatformStand)) or "Not found"
    values.air.Text = string.format("%.1f seconds (client)", self._diagnosticAirTime)
    values.jumps.Text = string.format("%d (ground %d / air %d; unverified)",
        self._diagnosticJumpCount, self._diagnosticGroundJumps, self._diagnosticAirJumps)
    values.safety.Text = self._flySafetyMessage
    if self._manager:GetFeatureState("GroundedFlyExperimental") then
        local _, localState = self._manager:GetFeatureTelemetry("GroundedFlyExperimental")
        values.serverGap.Text = localState or "Local support active"
    else
        values.serverGap.Text = "OFF (client only)"
    end
end

function MainWindow:_buildSettings(page)
    self:_pageTitle(page, "Settings", "Functional interface preferences")
    local p1 = self:_panel(page, 76, 112)
    self._themeButton = self:_actionButton(p1, 13, "Theme: Default", function()
        local idx = table.find(THEME_ORDER, self._themeName) or 1
        self:SetTheme(THEME_ORDER[(idx % #THEME_ORDER) + 1])
        self:Notify("Theme: " .. self._themeName)
    end)
    self._keyButton = self:_actionButton(p1, 60, "Show/hide key: RightControl", function()
        local idx = table.find(KEY_ORDER, self._keybind) or 1
        self._keybind = KEY_ORDER[(idx % #KEY_ORDER) + 1]
        self._keyButton.Text = "Show/hide key: " .. self._keybind.Name
        self:Notify("Keybind: " .. self._keybind.Name)
    end)

    local p2 = self:_panel(page, 202, 97)
    self:_actionButton(p2, 11, "Hide window (use keybind or H to reopen)", function()
        self:SetVisible(false)
    end)
    self:_actionButton(p2, 53, "Disable all features", function()
        local chestOk = self._manager:DisableFeature("ChestESP")
        local diggingOk = self._manager:DisableFeature("DiggingESP")
        local shipwreckOk = self._manager:DisableFeature("ShipwreckESP")
        local flyOk = self._manager:DisableFeature("WalkSpeed")
        local classicOk = not self._manager:HasFeature("FlyClassicStudio") or self._manager:DisableFeature("FlyClassicStudio")
        local groundedOk = not self._manager:HasFeature("GroundedFlyExperimental") or self._manager:DisableFeature("GroundedFlyExperimental")
        local wingsOk = not self._manager:HasFeature("ClassicWingsVisuals") or self._manager:DisableFeature("ClassicWingsVisuals")
        if chestOk and diggingOk and shipwreckOk and flyOk and classicOk and groundedOk and wingsOk then
            self:Notify("All features disabled")
        end
    end)
end

function MainWindow:_refreshStatus()
    if self._statusLabel then
        self._statusLabel.Text = self._status
    end
    if self._featureLabel then
        self._featureLabel.Text = self._manager:GetFeatureState("ChestESP") and "ON" or "OFF"
    end
    if self._flyStatusLabel then
        self._flyStatusLabel.Text = self._manager:GetFeatureState("WalkSpeed") and "WalkSpeed"
            or (self._manager:GetFeatureState("FlyClassicStudio") and "Classic"
                or (self._manager:GetFeatureState("GroundedFlyExperimental") and "Grounded Exp" or "OFF"))
    end
end

function MainWindow:SetStatus(status)
    self._status = status
    self:_refreshStatus()
end

function MainWindow:SetVisible(visible)
    self._hidden = not visible
    self._window.Visible = visible
    self._reopen.Visible = not visible
end

function MainWindow:_makeDraggable(window, grip)
    local dragging = false
    local origin
    local startPosition
    self._maid:Give(grip.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        dragging = true
        origin = input.Position
        startPosition = window.Position
        local endConnection
        endConnection = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                if endConnection then
                    endConnection:Disconnect()
                end
            end
        end)
        self._maid:Give(endConnection)
    end))
    self._maid:Give(UserInputService.InputChanged:Connect(function(input)
        if not dragging or (input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch) then
            return
        end
        local delta = input.Position - origin
        window.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end))
end

function MainWindow:Notify(message)
    if self._closed then
        return
    end
    local lower = string.lower(tostring(message))
    if lower:find("error", 1, true) or lower:find("failed", 1, true)
        or lower:find("warning", 1, true) then
        self:_appendDebugLog("Warning/error: " .. tostring(message))
    end
    local scheme = Config.Themes[self._themeName]
    local notification = new("TextLabel", {
        Name = "HOLLOWED_Notification",
        Size = UDim2.fromOffset(390, 52),
        Position = UDim2.new(1, -410, 1, -78),
        BackgroundColor3 = scheme.Panel,
        TextColor3 = scheme.Text,
        Font = Enum.Font.Code,
        TextSize = 15,
        TextWrapped = true,
        Text = "  HOLLOWED  •  " .. tostring(message),
        ZIndex = 20,
    }, self._gui)
    rounded(notification, 6)
    local outline = new("UIStroke", {Color = scheme.Accent, Thickness = 1}, notification)
    -- Toasts own their lifetime; no fake clickable action.
    task.delay(3, function()
        if notification.Parent then
            TweenService:Create(notification, TweenInfo.new(0.2), {
                TextTransparency = 1, BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(outline, TweenInfo.new(0.2), {Transparency = 1}):Play()
            task.delay(0.25, function()
                notification:Destroy()
            end)
        end
    end)
end

function MainWindow:Destroy()
    if self._closed then
        return
    end
    self._closed = true
    self._maid:Clean()
end

return MainWindow
end)()

local GameLoader = (function()
--!strict
-- Central registry for place-specific feature bundles.
-- Future games can be added here without editing the interface or bootstrap.
-- Config provided by bundle
-- FeatureManager provided by bundle
local RunService = game:GetService("RunService")

local GameLoader = {}

local PLACE_FEATURES = {
    [77356854247251] = function(manager)
        -- Only require game-specific features after the PlaceId is validated.
        -- ChestESP provided by bundle
        manager:RegisterFeature("ChestESP", ChestESP.new())
        -- DiggingESP provided by bundle
        manager:RegisterFeature("DiggingESP", DiggingESP.new())
        -- ShipwreckESP provided by bundle
        manager:RegisterFeature("ShipwreckESP", ShipwreckESP.new())
        -- WalkSpeed provided by bundle
        manager:RegisterFeature("WalkSpeed", WalkSpeed.new())
        -- FlyClassicStudio provided by bundle
        manager:RegisterFeature("FlyClassicStudio", FlyClassicStudio.new())
        -- ClassicWingsVisuals provided by bundle
        manager:RegisterFeature("ClassicWingsVisuals", ClassicWingsVisuals.new(manager))
        -- Local-only support contact diagnostic: never asks the server for authority.
        -- The separate server-backed module remains available for owned test places.
        -- GroundedFlyClient provided by bundle
        manager:RegisterFeature("GroundedFlyExperimental", GroundedFlyClient.new())
    end,
}

function GameLoader.IsSupported(placeId)
    return placeId == Config.TargetPlaceId or RunService:IsStudio()
        or table.find(Config.AdditionalTestPlaceIds or {}, placeId) ~= nil
end

function GameLoader.Load(placeId, reportProgress)
    if not GameLoader.IsSupported(placeId) then
        error(string.format(
            "Unsupported place: expected %d, received %d",
            Config.TargetPlaceId, placeId
        ))
    end

    local manager = FeatureManager.new()
    local ok, err = pcall(function()
        if reportProgress then
            reportProgress("Registering game features...")
        end
        PLACE_FEATURES[Config.TargetPlaceId](manager)
    end)
    if not ok then
        manager:Cleanup()
        error("Unable to initialize place features: " .. tostring(err))
    end
    return manager
end

return GameLoader
end)()

-- Entry point: the only place where the UI and feature modules are wired together.
local Players = game:GetService("Players")
local environment = type(getgenv) == "function" and getgenv() or _G
local SESSION_KEY = "HOLLOWED_StudioEdition_Session"

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if game.PlaceId ~= Config.TargetPlaceId then
    warn(string.format(
        "[HOLLOWED] Unsupported game. PlaceId %d required; current PlaceId is %d.",
        Config.TargetPlaceId, game.PlaceId
    ))
    return
end

local player = Players.LocalPlayer
if not player then
    warn("[HOLLOWED] LocalPlayer is unavailable (requires client execution).")
    return
end
player:WaitForChild("PlayerGui")

local previous = environment[SESSION_KEY]
if previous and type(previous.Cleanup) == "function" then
    pcall(function() previous:Cleanup() end)
end

local session = {
    Manager = nil,
    Window = nil,
    Closed = false,
}
function session:Cleanup()
    if self.Closed then
        return
    end
    self.Closed = true
    if self.Window then
        pcall(function() self.Window:Destroy() end)
        self.Window = nil
    end
    if self.Manager then
        pcall(function() self.Manager:Cleanup() end)
        self.Manager = nil
    end
    if environment[SESSION_KEY] == self then
        environment[SESSION_KEY] = nil
    end
end
environment[SESSION_KEY] = session

local ok, failure = xpcall(function()
    local function progress(message)
        print("[HOLLOWED] " .. tostring(message))
    end
    progress("Checking place ID: " .. tostring(game.PlaceId))
    session.Manager = GameLoader.Load(game.PlaceId, progress)
    progress("Initializing HOLLOWED interface...")
    session.Window = MainWindow.new(session.Manager, game.PlaceId)
    session.Window:SetStatus("Ready")
    session.Window:Notify("HOLLOWED ready - Chest ESP is OFF")
    session.Window._gui.Destroying:Connect(function()
        session:Cleanup()
    end)
    progress("Ready. Visuals > Chest ESP; Movement > Fly. Key: RightControl.")
end, function(err)
    return tostring(err) .. "\n" .. debug.traceback()
end)
if not ok then
    warn("[HOLLOWED] Startup failed: " .. tostring(failure))
    session:Cleanup()
end
