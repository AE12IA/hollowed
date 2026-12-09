-- HOLLOWED - bundled standalone Luau client runtime.
-- Build: color-v1
-- Revision: hollowed-verified-party-class-source-195
-- ReleaseNumber: 195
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


-- Per-place World ESP progression ledger. Client reports interactions, not reward confirmation.
-- Persistent only when executor readfile/writefile are available. Reset is explicit.
local WorldProgression = {}
WorldProgression.__index=WorldProgression
local WorldProgress = setmetatable({
    _collected={},_file="HOLLOWED_world_progression_"..tostring(game.PlaceId)..".json",
    _count=0,_automatic=true,
},WorldProgression)

local function worldKey(kind, instance, part)
    if not part then return nil end
    local pos=part.Position
    -- Stable across respawns of an identical world location.
    local function quantize(v) return tostring(math.floor(v/3+0.5)) end
    return tostring(kind).."|"..tostring(instance.Name).."|"..
        quantize(pos.X)..","..quantize(pos.Y)..","..quantize(pos.Z)
end
function WorldProgression:Load()
    if type(readfile)~="function" then return end
    local ok,raw=pcall(readfile,self._file)
    if not ok or type(raw)~="string" then return end
    local parsed,decoded=pcall(function()
        return game:GetService("HttpService"):JSONDecode(raw)
    end)
    if parsed and type(decoded)=="table" then
        self._collected={}
        self._count=0
        for key,value in pairs(decoded) do
            if type(key)=="string" and value==true then
                self._collected[key]=true
                self._count+=1
            end
        end
    end
end
function WorldProgression:Save()
    if type(writefile)~="function" then return false end
    local ok=pcall(function()
        writefile(self._file,game:GetService("HttpService"):JSONEncode(self._collected))
    end)
    return ok
end
function WorldProgression:IsCollected(kind,instance,part)
    local key=worldKey(kind,instance,part)
    return key~=nil and self._collected[key]==true
end
function WorldProgression:Mark(kind,instance,part)
    local key=worldKey(kind,instance,part)
    if not key or self._collected[key] then return false end
    self._collected[key]=true
    self._count+=1
    self:Save()
    return true
end
function WorldProgression:Reset()
    table.clear(self._collected)
    self._count=0
    self:Save()
end
function WorldProgression:Count() return self._count end
WorldProgress:Load()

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
                    and not WorldProgress:IsCollected("Chest", chest, data.Adornee)
                data.Gui.MaxDistance = Config.ChestMaxDistance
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
                    and not WorldProgress:IsCollected("Digging", spot, data.Adornee)
                data.Gui.MaxDistance = Config.DiggingMaxDistance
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
                    and not WorldProgress:IsCollected("Shipwreck", spot, data.Adornee)
                data.Gui.MaxDistance = Config.ShipwreckMaxDistance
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


-- Separate World ESPs for the InterestPoints objects seen in Explorer.
-- Matching is prefix based: LightningField_, TinyMovableBlock_, FireplaceCageInteraction_.
-- Each toggle only uses client-replicated Workspace instances.
local InterestPointESP = {}
InterestPointESP.__index = InterestPointESP
local INTEREST_POINT_TYPES = {
    LightningField = {prefix="LightningField_",label="Lightning Field",color=Color3.fromRGB(255,235,105)},
    Box = {prefix="TinyMovableBlock_",additionalPrefixes={"BoxButton_"},label="Box",color=Color3.fromRGB(225,172,105)},
    Brazier = {prefix="FireplaceCageInteraction_",label="Brazier",color=Color3.fromRGB(255,137,88)},
    WallRoots = {prefix="WallOfRoots_",label="Wall of Roots",color=Color3.fromRGB(135,232,140)},
    ElementalDoor = {prefix="ElementalDoor_",label="Elemental Door",color=Color3.fromRGB(134,177,255)},
    FrozenDoor = {prefix="FrozenDoor_",label="Frozen Door",color=Color3.fromRGB(140,225,255)},
    FrozenHoarder = {prefix="FrozenHoarderInteraction_",label="Frozen Hoarder",color=Color3.fromRGB(116,180,255)},
    GaleLever = {prefix="Lever",label="Gale Gate Lever",color=Color3.fromRGB(255,209,94)},
    Snake = {prefix="Snake",label="Snake",color=Color3.fromRGB(118,245,156)},
    Hippo = {prefix="Hippo-",label="Hippo",color=Color3.fromRGB(255,178,115)},
    Crocodile = {prefix="Crocodile-",label="Crocodile",color=Color3.fromRGB(123,216,148)},
}
function InterestPointESP.new(kind)
    assert(INTEREST_POINT_TYPES[kind],"Unknown World ESP type")
    return setmetatable({
        _def=INTEREST_POINT_TYPES[kind],_kind=kind,_enabled=false,
        _tracked={},_connections={},_elapsed=0,_generation=0,
        _streamEnabled=false,_streamElapsed=0,_streamIndex=0,
        _streamPending=0,_streamNextRequest=0,_streamRequests={},
        _streamStatus="Off",_streamCompleted=0,_streamFailed=0,_streamCursor=0,
    },InterestPointESP)
end
function InterestPointESP:Init() end
function InterestPointESP:_matches(instance)
    if self._kind=="GaleLever" then
        if not (instance:IsA("Model") or instance:IsA("BasePart"))
            or (instance.Name~="Lever1" and instance.Name~="Lever2")
            or not instance:IsDescendantOf(workspace) then return false end
        local parent=instance.Parent
        if not parent or parent.Name~="Levers" then return false end
        local ancestor=parent.Parent
        while ancestor and ancestor~=workspace do
            if ancestor.Name:match("^GaleGate_") then return true end
            ancestor=ancestor.Parent
        end
        return false
    end
    if self._kind=="Hippo" or self._kind=="Crocodile" then
        -- Only track creature models, not similarly named Sounds or rig assets.
        if not instance:IsA("Model") or not instance:IsDescendantOf(workspace) then return false end
        local name=instance.Name
        if name:sub(1,#self._def.prefix)~=self._def.prefix then return false end
        -- The client character container includes current creature instances.
        local ancestor=instance.Parent
        while ancestor and ancestor~=workspace do
            if ancestor.Name=="Characters" then return true end
            ancestor=ancestor.Parent
        end
        return false
    end
    if self._kind=="Snake" then
        -- Snake rigs are Models. Never track SnakeAttack/SnakeChi Sounds,
        -- animation assets, or parts whose names merely start with Snake.
        if not instance:IsA("Model") then return false end
        local name=instance.Name
        if name~="Snake" and name:sub(1,6)~="Snake_" and name:sub(1,6)~="Snake-" then
            return false
        end
        return instance:IsDescendantOf(workspace)
    end
    if not (instance:IsA("Model") or instance:IsA("BasePart") or instance:IsA("Folder")) then
        return false
    end
    if instance.Name:sub(1,#self._def.prefix)==self._def.prefix then return true end
    for _,prefix in ipairs(self._def.additionalPrefixes or {}) do
        if instance.Name:sub(1,#prefix)==prefix then return true end
    end
    return false
end
function InterestPointESP:_part(item)
    if item:IsA("BasePart") then return item end
    if item:IsA("Model") and item.PrimaryPart then return item.PrimaryPart end
    local child=item:FindFirstChildWhichIsA("BasePart",true)
    if child then return child end
    -- Named interaction points can be markers without a physical child.
    -- Use a BasePart on an immediate parent model if available.
    local ancestor=item.Parent
    while ancestor and ancestor~=workspace and ancestor.Name~="InterestPoints" do
        if ancestor:IsA("BasePart") then return ancestor end
        if ancestor:IsA("Model") then
            local part=ancestor.PrimaryPart or ancestor:FindFirstChildWhichIsA("BasePart",true)
            if part then return part end
        end
        ancestor=ancestor.Parent
    end
    return nil
end
function InterestPointESP:_remove(item)
    local data=self._tracked[item]
    if not data then return end
    if data.gui then data.gui:Destroy() end
    if data.outline then data.outline:Destroy() end
    self._tracked[item]=nil
end
function InterestPointESP:_onAdded(item)
    if not self._enabled then return end
    if self:_matches(item) and item:IsDescendantOf(workspace) then
        self._tracked[item]=self._tracked[item] or {}
    end
    -- Resolve named markers that receive their physical parts later.
    local ancestor=item.Parent
    while ancestor and ancestor~=workspace do
        if self:_matches(ancestor) then
            self._tracked[ancestor]=self._tracked[ancestor] or {}
            break
        end
        ancestor=ancestor.Parent
    end
end
function InterestPointESP:_refresh()
    local player=game:GetService("Players").LocalPlayer
    local pg=player and player:FindFirstChildOfClass("PlayerGui")
    local camera=workspace.CurrentCamera
    if not pg or not camera then return end
    local candidates={}
    local cameraPos=camera.CFrame.Position
    for item,data in pairs(self._tracked) do
        if not item:IsDescendantOf(workspace) or not self:_matches(item) then
            self:_remove(item)
        else
            -- Cache the resolved part across refreshes; resolve again only
            -- when streaming removes or replaces the old BasePart.
            local part=data.resolvedPart
            if not (part and part:IsDescendantOf(workspace)) then
                part=self:_part(item)
                data.resolvedPart=part
            end
            if part and part:IsDescendantOf(workspace) then
                local distance=(part.Position-cameraPos).Magnitude
                if distance<=2000 and ((self._kind=="Snake" or self._kind=="Hippo" or self._kind=="Crocodile") or not WorldProgress:IsCollected(self._kind,item,part)) then
                    candidates[#candidates+1]={item=item,data=data,part=part,distance=distance}
                else
                    if data.gui then data.gui.Enabled=false end
                    if data.outline then data.outline:Destroy();data.outline=nil end
                end
            else
                if data.gui then data.gui.Enabled=false end
                if data.outline then data.outline:Destroy();data.outline=nil end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.distance<b.distance end)
    for index,entry in ipairs(candidates) do
        local data=entry.data
        if index<=90 then
            if data.part~=entry.part or not data.gui or not data.gui.Parent then
                if data.gui then data.gui:Destroy() end
                if data.outline then data.outline:Destroy();data.outline=nil end
                local gui=Instance.new("BillboardGui")
                gui.Name="HOLLOWED_WorldESP_"..self._kind
                gui.Adornee=entry.part
                gui.AlwaysOnTop=true
                gui.ResetOnSpawn=false
                gui.MaxDistance=2000
                gui.Size=UDim2.fromOffset(168,42)
                gui.StudsOffsetWorldSpace=Vector3.new(0,2.7,0)
                local text=Instance.new("TextLabel")
                text.Size=UDim2.fromScale(1,1)
                text.BackgroundTransparency=1
                text.Font=Enum.Font.GothamBold
                text.TextSize=12
                text.TextColor3=self._def.color
                text.TextStrokeTransparency=0.25
                text.Parent=gui
                gui.Parent=pg
                data.part,data.gui,data.label=entry.part,gui,text
            end
            data.gui.Enabled=true
            local displayName=self._def.label
            if self._kind=="Box" and entry.item.Name:sub(1,10)=="BoxButton_" then
                displayName="Platform"
            end
            data.label.Text=string.format("%s [%d studs]",displayName,math.floor(entry.distance+0.5))
            if index<=30 and not data.outline then
                local h=Instance.new("Highlight")
                h.Name="HOLLOWED_WorldOutline_"..self._kind
                h.Adornee=entry.item:IsA("Model") and entry.item or entry.part
                h.FillTransparency=1
                h.OutlineTransparency=0.15
                h.OutlineColor=self._def.color
                h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
                h.Parent=entry.part
                data.outline=h
            elseif index>30 and data.outline then
                data.outline:Destroy()
                data.outline=nil
            end
        else
            if data.gui then data.gui.Enabled=false end
            if data.outline then data.outline:Destroy();data.outline=nil end
        end
    end
end
function InterestPointESP:SetSnakeStreaming(enabled)
    if self._kind~="Snake" then return end
    self._streamEnabled=enabled==true
    self._streamElapsed=0
    self._streamNextRequest=0
    self._streamStatus=self._streamEnabled and "Waiting for Snake ESP and replicated snakes" or "Off"
end
function InterestPointESP:GetSnakeStreamStatus()
    if self._kind~="Snake" then return "Not a snake controller" end
    if not self._streamEnabled then return "Off" end
    if not self._enabled then return "Enable Snake ESP first" end
    local found=0
    local positioned=0
    for model in pairs(self._tracked) do
        if model:IsDescendantOf(workspace) then
            found+=1
            if self:_part(model) then positioned+=1 end
        end
    end
    return tostring(self._streamStatus)
        .." | detected "..found.." (positioned "..positioned..")"
        .." | completed "..self._streamCompleted
        .." / failed "..self._streamFailed
end
function InterestPointESP:_requestSnakeChunks()
    if self._kind~="Snake" or not self._enabled or not self._streamEnabled then return end
    local now=os.clock()
    -- Expire only bookkeeping leases; these are hints, not persistent terrain pins.
    for id,expires in pairs(self._streamRequests) do
        if expires<=now then self._streamRequests[id]=nil end
    end
    local pending=0
    for _ in pairs(self._streamRequests) do pending+=1 end
    if pending>=3 or now<self._streamNextRequest then return end
    local candidates={}
    for model in pairs(self._tracked) do
        if model:IsDescendantOf(workspace) then
            local part=self:_part(model)
            if part and part:IsDescendantOf(workspace) then
                candidates[#candidates+1]={model=model,part=part}
            end
        end
    end
    if #candidates==0 then
        self._streamStatus="No replicated snake models with positions"
        return
    end
    table.sort(candidates,function(a,b)
        return a.model:GetFullName()<b.model:GetFullName()
    end)
    self._streamIndex=self._streamIndex%#candidates+1
    local target=candidates[self._streamIndex].part.Position
    self._streamNextRequest=now+1.5
    self._streamCursor=(self._streamCursor%4)+1
    local radius=120
    local offsets={
        Vector3.new(radius,0,0),Vector3.new(0,0,radius),
        Vector3.new(-radius,0,0),Vector3.new(0,0,-radius)
    }
    -- Match observe refresh: request the center and one surrounding chunk.
    local locations={target,target+offsets[self._streamCursor]}
    local token=self._generation
    local player=game:GetService("Players").LocalPlayer
    self._streamStatus="Requesting center + adjacent chunk"
    for index,position in ipairs(locations) do
        if pending>=3 then break end
        local requestId=tostring(token)..":"..tostring(self._streamIndex)
            ..":"..tostring(index)..":"..tostring(now)
        self._streamRequests[requestId]=now+4
        pending+=1
        task.spawn(function()
            local ok,err=pcall(function()
                assert(player,"LocalPlayer unavailable")
                player:RequestStreamAroundAsync(position,1)
            end)
            if token~=self._generation then return end
            self._streamRequests[requestId]=nil
            if ok then
                self._streamCompleted+=1
                self._streamStatus="Requests completed (terrain not guaranteed)"
            else
                self._streamFailed+=1
                self._streamStatus="Request rejected: "..tostring(err):sub(1,90)
            end
        end)
    end
end
function InterestPointESP:Enable()
    if self._enabled then return end
    self._enabled=true
    self._generation+=1
    local generation=self._generation
    self._connections[#self._connections+1]=workspace.DescendantAdded:Connect(function(instance)
        self:_onAdded(instance)
    end)
    self._connections[#self._connections+1]=workspace.DescendantRemoving:Connect(function(instance)
        if self._tracked[instance] then self:_remove(instance) end
    end)
    -- One initial, batched scan. No repeated GetDescendants() loop.
    task.spawn(function()
        local descendants=workspace:GetDescendants()
        for index,instance in ipairs(descendants) do
            if not self._enabled or generation~=self._generation then return end
            if self:_matches(instance) then self:_onAdded(instance) end
            if index%350==0 then task.wait() end
        end
        self:_refresh()
    end)
    self._connections[#self._connections+1]=game:GetService("RunService").Heartbeat:Connect(function(dt)
        self._elapsed+=dt
        if self._elapsed>=0.5 then
            self._elapsed=0
            self:_refresh()
        end
        if self._kind=="Snake" and self._streamEnabled then
            self._streamElapsed+=dt
            if self._streamElapsed>=1.5 then
                self._streamElapsed=0
                self:_requestSnakeChunks()
            end
        end
    end)
end
function InterestPointESP:Disable()
    self._enabled=false
    self._generation+=1
    self._streamElapsed=0
    self._streamIndex=0
    self._streamNextRequest=0
    self._streamStatus=self._streamEnabled and "Snake ESP off" or "Off"
    table.clear(self._streamRequests)
    for _,connection in ipairs(self._connections) do connection:Disconnect() end
    table.clear(self._connections)
    for item in pairs(self._tracked) do self:_remove(item) end
end
function InterestPointESP:Cleanup() self:Disable() end



-- Ingredient ESP: live replicated objects only; no stale last-seen markers.
local IngredientESP = {}
IngredientESP.__index = IngredientESP
local INGREDIENT_DEFS={
    HealPlant={label="Heal Plant",color=Color3.fromRGB(105,245,135),
        names={"healplant","healingplant"}},
    Reizoko={label="Reizoko",color=Color3.fromRGB(112,196,255),
        names={"reizoko"}},
    VantaBlack={label="Vanta Black",color=Color3.fromRGB(205,145,240),
        names={"vantablack"}},
    FireRoot={label="Fire Root",color=Color3.fromRGB(255,154,83),
        names={"fireroot"}},
    BirdPlant={label="Bird Plant",color=Color3.fromRGB(251,218,122),
        names={"birdplant"}},
}
function IngredientESP.new(kind)
    assert(INGREDIENT_DEFS[kind],"Unknown ingredient: "..tostring(kind))
    return setmetatable({
        _kind=kind,_def=INGREDIENT_DEFS[kind],_enabled=false,_generation=0,
        _connections={},_live={},_known={},_markers={},_elapsed=0,
    },IngredientESP)
end
function IngredientESP:Init() end
local function normalizedIngredientName(name)
    return name:lower():gsub("[^%a]","")
end
function IngredientESP:_matches(instance)
    if not (instance:IsA("Model") or instance:IsA("BasePart"))
        or not instance:IsDescendantOf(workspace) then return false end
    local name=normalizedIngredientName(instance.Name)
    for _,alias in ipairs(self._def.names) do
        if name==alias or name:sub(1,#alias)==alias then return true end
    end
    return false
end
function IngredientESP:_part(item)
    if item:IsA("BasePart") then return item end
    return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart",true)
end
function IngredientESP:_see(instance)
    if not self._enabled or not self:_matches(instance) then return end
    -- A named Model and a matching part inside it are one ingredient.
    -- Do not hide two separate plants merely because they share a 5-stud cell.
    local ancestor=instance.Parent
    while ancestor and ancestor~=workspace do
        if self:_matches(ancestor) then return end
        ancestor=ancestor.Parent
    end
    local part=self:_part(instance)
    if not part or not part:IsDescendantOf(workspace) then return end
    local key=instance
    self._live[instance]=key
    local known=self._known[key]
    if not known then
        known={position=part.Position,instance=instance,seen=os.clock()}
        self._known[key]=known
    else
        known.position=part.Position
        known.instance=instance
        known.seen=os.clock()
    end
end
function IngredientESP:_clearKey(key)
    local marker=self._markers[key]
    if marker then
        if marker.gui then marker.gui:Destroy() end
        if marker.anchor then marker.anchor:Destroy() end
        self._markers[key]=nil
    end
    self._known[key]=nil
end
function IngredientESP:_forget(instance)
    local key=self._live[instance]
    if not key then return end
    self._live[instance]=nil
    local known=self._known[key]
    if known and known.instance==instance then self:_clearKey(key) end
end
function IngredientESP:_marker(key,known,playerGui)
    local marker=self._markers[key]
    if marker then return marker end
    -- A client-only anchor is purely visual; it is not a streamed game chunk.
    local anchor=Instance.new("Part")
    anchor.Name="HOLLOWED_IngredientMarkerAnchor"
    anchor.Size=Vector3.new(0.2,0.2,0.2)
    anchor.Anchored=true
    anchor.CanCollide=false
    anchor.CanTouch=false
    anchor.CanQuery=false
    anchor.Transparency=1
    anchor.Position=known.position
    anchor.Parent=workspace
    local gui=Instance.new("BillboardGui")
    gui.Name="HOLLOWED_IngredientESP"
    gui.Adornee=anchor
    gui.AlwaysOnTop=true
    gui.LightInfluence=0
    gui.Size=UDim2.fromOffset(190,44)
    gui.StudsOffsetWorldSpace=Vector3.new(0,2,0)
    gui.MaxDistance=4000
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundTransparency=1
    label.Font=Enum.Font.GothamBold
    label.TextSize=12
    label.TextStrokeTransparency=0.25
    label.TextWrapped=true
    label.Parent=gui
    gui.Parent=playerGui
    marker={anchor=anchor,gui=gui,label=label}
    self._markers[key]=marker
    return marker
end
function IngredientESP:_refresh()
    if not self._enabled then return end
    local player=game:GetService("Players").LocalPlayer
    local pg=player and player:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    for instance in pairs(self._live) do
        if not instance:IsDescendantOf(workspace) then
            self:_forget(instance)
        else
            self:_see(instance)
        end
    end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local origin=root and root.Position
    for key,known in pairs(self._known) do
        if not (known.instance and known.instance:IsDescendantOf(workspace)) then
            self:_clearKey(key)
        else
            local marker=self:_marker(key,known,pg)
            marker.anchor.Position=known.position
            local distance=origin and math.floor((origin-known.position).Magnitude+0.5) or nil
            local distanceText=distance and (" ["..distance.." studs]") or ""
            marker.label.Text=self._def.label..distanceText
            marker.label.TextColor3=self._def.color
        end
    end
end
function IngredientESP:Enable()
    if self._enabled then return end
    self._enabled=true
    self._generation+=1
    local token=self._generation
    self._connections[#self._connections+1]=workspace.DescendantAdded:Connect(function(instance)
        if self:_matches(instance) then self:_see(instance) end
        local p=instance.Parent
        while p and p~=workspace do
            if self:_matches(p) then self:_see(p);break end
            p=p.Parent
        end
    end)
    self._connections[#self._connections+1]=workspace.DescendantRemoving:Connect(function(instance)
        if self._live[instance] then self:_forget(instance) end
    end)
    task.spawn(function()
        for index,instance in ipairs(workspace:GetDescendants()) do
            if token~=self._generation then return end
            if self:_matches(instance) then self:_see(instance) end
            if index%350==0 then task.wait() end
        end
        self:_refresh()
    end)
    self._connections[#self._connections+1]=game:GetService("RunService").Heartbeat:Connect(function(dt)
        self._elapsed+=dt
        if self._elapsed>=0.75 then
            self._elapsed=0
            self:_refresh()
        end
    end)
end
function IngredientESP:Disable()
    if not self._enabled then return end
    self._enabled=false
    self._generation+=1
    for _,connection in ipairs(self._connections) do connection:Disconnect() end
    table.clear(self._connections)
    for _,marker in pairs(self._markers) do
        if marker.gui then marker.gui:Destroy() end
        if marker.anchor then marker.anchor:Destroy() end
    end
    table.clear(self._markers)
    table.clear(self._live)
    table.clear(self._known)
end
function IngredientESP:Cleanup()
    self:Disable()
    table.clear(self._known)
end

-- One-click ChestView "Collect All" experiment.
-- ChestView's normal hold is client-side, but the server still authorizes ChestClaimAll.
local InstantChestPickup={}
InstantChestPickup.__index=InstantChestPickup
function InstantChestPickup.new()
    return setmetatable({
        _enabled=false,_connections={},_buttonConnection=nil,_button=nil,
        _label=nil,_busy=false,_attempts=0,_confirmed=0,_lastClick=0,
        _status="Off",
    },InstantChestPickup)
end
function InstantChestPickup:Init() end
-- Decompiled ChestView.Open stores its current UI state in an upvalue (u6).
-- That state contains Chest = the exact instance originally passed to Open.
-- Reading it avoids confusing a nearby spawn marker or interaction Part with
-- the currently opened chest. This is optional; legacy lookup remains intact.
function InstantChestPickup:_activeChest()
    local ok,view=pcall(function()
        local modules=game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
        local ui=modules and modules:FindFirstChild("UI")
        local module=ui and ui:FindFirstChild("ChestView")
        return module and require(module)
    end)
    if not ok or type(view)~="table" then return nil end
    local function inspect(fn)
        if type(fn)~="function" then return nil end
        local getAll=(debug and debug.getupvalues) or getupvalues
        if type(getAll)=="function" then
            local worked,values=pcall(getAll,fn)
            if worked and type(values)=="table" then
                for _,value in pairs(values) do
                    if type(value)=="table" and typeof(value.Chest)=="Instance"
                        and type(value.Slots)=="table" and type(value.Counts)=="table" then
                        return value.Chest
                    end
                end
            end
        end
        local getOne=(debug and debug.getupvalue) or getupvalue
        if type(getOne)=="function" then
            for index=1,28 do
                local worked,name,value=pcall(getOne,fn,index)
                if not worked then break end
                local entry=type(name)=="table" and name or value
                if type(entry)=="table" and typeof(entry.Chest)=="Instance"
                    and type(entry.Slots)=="table" and type(entry.Counts)=="table" then
                    return entry.Chest
                end
                if name==nil and value==nil then break end
            end
        end
        return nil
    end
    local chest=inspect(view.Open) or inspect(view.Close)
    if chest and chest:IsDescendantOf(workspace) then
        local player=game:GetService("Players").LocalPlayer
        local root=player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local okPosition,position=pcall(function()
            return chest:IsA("Model") and chest:GetPivot().Position or chest.Position
        end)
        if root and okPosition and typeof(position)=="Vector3"
            and (root.Position-position).Magnitude<=15 then
            return chest
        end
    end
    return nil
end
function InstantChestPickup:_findChest()
    local active=self:_activeChest()
    if active then return active end
    local player=game:GetService("Players").LocalPlayer
    local character=player and player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local nearest,nearestDistance=nil,15
    -- Only run this scan when the user explicitly clicks Collect All.
    for _,candidate in ipairs(workspace:GetDescendants()) do
        if (candidate:IsA("Model") or candidate:IsA("BasePart"))
            and candidate.Name:sub(1,#Config.ChestPrefix)==Config.ChestPrefix then
            local ok,pivot=pcall(function()
                return candidate:IsA("Model") and candidate:GetPivot().Position or candidate.Position
            end)
            if ok and pivot then
                local distance=(root.Position-pivot).Magnitude
                if distance<nearestDistance then
                    nearest=candidate
                    nearestDistance=distance
                end
            end
        end
    end
    if nearest then return nearest end
    -- Additional chest types: use a populated chest reference when the
    -- original ChestPreset_ lookup found nothing. Never replace the old path.
    local function distanceTo(instance)
        if typeof(instance)~="Instance" or not instance:IsDescendantOf(workspace) then return nil end
        if not (instance:IsA("Model") or instance:IsA("BasePart")) then return nil end
        local ok,position=pcall(function()
            return instance:IsA("Model") and instance:GetPivot().Position or instance.Position
        end)
        return ok and position and (root.Position-position).Magnitude or nil
    end
    local fallback,closest=nil,15
    local function consider(instance)
        local distance=distanceTo(instance)
        if distance and distance<closest then
            fallback,closest=instance,distance
        end
    end
    -- ChestInfo values on numbered interaction buttons can reference the chest.
    local interactions=workspace:FindFirstChild("Interactions")
    local buttons=interactions and interactions:FindFirstChild("Button")
    if buttons then
        for _,info in ipairs(buttons:GetDescendants()) do
            if info:IsA("ObjectValue") and info.Name=="ChestInfo" and info.Value then
                consider(info.Value)
            end
        end
    end
    if fallback then return fallback end
    -- Other chest models may not use ChestPreset_ at all.
    for _,candidate in ipairs(workspace:GetDescendants()) do
        if (candidate:IsA("Model") or candidate:IsA("BasePart")) then
            local name=candidate.Name:lower():gsub("[^%a%d]","")
            if name:find("chest",1,true)
                or name:find("coffer",1,true)
                or name:find("treasurebox",1,true)
                or name:find("lootcrate",1,true) then
                consider(candidate)
            end
        end
    end
    return fallback
end
function InstantChestPickup:_click(button)
    if not self._enabled or self._busy then return end
    local pg=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local main=pg and pg:FindFirstChild("MainUI")
    local panel=main and main:FindFirstChild("ChestPanel",true)
    if not panel or not panel.Visible or not button:IsDescendantOf(panel) then return end
    if os.clock()-self._lastClick<0.7 then return end
    local chest=self:_findChest()
    if not chest then
        self._status="No nearby supported chest reference; request not sent"
        return
    end
    self._lastClick=os.clock()
    self._busy=true
    self._attempts+=1
    self._status="Requesting Collect All..."
    task.spawn(function()
        local ok,accepted,count,remaining=pcall(function()
            local modules=game:GetService("ReplicatedStorage"):WaitForChild("Modules")
            local core=require(modules.UI.UIKit.Core)
            return core.TryAsk("ChestClaimAll",chest)
        end)
        self._busy=false
        if not self._enabled then return end
        if not ok then
            self._status="Collect All error: "..tostring(accepted):sub(1,80)
        elseif accepted and type(count)=="number" and count>0 then
            self._confirmed+=1
            self._status="Server confirmed "..math.floor(count).." items"
            if type(remaining)=="table" and #remaining==0 then
                pcall(function()
                    local modules=game:GetService("ReplicatedStorage").Modules
                    require(modules.UI.ChestView).Close()
                end)
            end
            -- If the server reports leftovers, do not claim they were collected.
            -- ChestView's ChestTaken listener can reconcile server updates.
        else
            self._status="Server did not confirm collection; normal hold is available"
        end
    end)
end
function InstantChestPickup:_bind()
    if not self._enabled then return end
    local pg=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local main=pg and pg:FindFirstChild("MainUI")
    local panel=main and main:FindFirstChild("ChestPanel",true)
    local progress=panel and panel:FindFirstChild("Progress",true)
    local button=progress and progress.Parent
    if not (button and button:IsA("GuiButton")) then return end
    if self._button~=button then
        if self._buttonConnection then self._buttonConnection:Disconnect() end
        self._button=button
        self._buttonConnection=button.Activated:Connect(function()
            self:_click(button)
        end)
        self._label=button:FindFirstChild("Label",true)
        self._status="Collect All button connected"
    end
    if panel.Visible and self._label and self._label:IsA("TextLabel")
        and not self._busy and self._label.Text:lower():find("hold to collect all",1,true) then
        self._label.Text="CLICK TO COLLECT ALL"
    end
end
function InstantChestPickup:Enable()
    if self._enabled then return end
    self._enabled=true
    self._attempts=0
    self._confirmed=0
    self._status="Waiting for ChestView..."
    local elapsed=0
    self._connections[#self._connections+1]=game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<0.4 then return end
        elapsed=0
        self:_bind()
    end)
    self:_bind()
end
function InstantChestPickup:GetStatus()
    return self._status.." | requests "..self._attempts.." / confirmed "..self._confirmed
end
function InstantChestPickup:Disable()
    if not self._enabled then return end
    self._enabled=false
    for _,connection in ipairs(self._connections) do connection:Disconnect() end
    table.clear(self._connections)
    if self._buttonConnection then self._buttonConnection:Disconnect() end
    self._buttonConnection=nil
    if self._label and self._label.Parent
        and self._label:IsA("TextLabel") and self._label.Text=="CLICK TO COLLECT ALL" then
        self._label.Text="Hold to collect all"
    end
    self._button=nil
    self._label=nil
    self._status="Off"
end
function InstantChestPickup:Cleanup() self:Disable() end

-- Experimental client-side biome lock. Preserve original collision trigger states.
-- Prevent competing LOCAL biome touch triggers while a selected trigger follows the player.
-- This cannot override biome or temperature values that are server authoritative.
local TemperatureLock={}
TemperatureLock.__index=TemperatureLock
function TemperatureLock.new()
    return setmetatable({
        _enabled=false,_biome="Meldans' Forest",_part=nil,_original=nil,
        _touchOriginals=setmetatable({},{__mode="k"}),
        _connection=nil,_elapsed=0,_status="OFF",
    },TemperatureLock)
end
function TemperatureLock:Init() end
function TemperatureLock:_restore()
    if self._part and self._original and self._part.Parent then
        local part=self._part
        local data=self._original
        pcall(function()
            part.CFrame=data.CFrame
            part.Size=data.Size
        end)
    end
    self._part=nil
    self._original=nil
    for part,canTouch in pairs(self._touchOriginals) do
        if part.Parent then pcall(function() part.CanTouch=canTouch end) end
        self._touchOriginals[part]=nil
    end
end
function TemperatureLock:SetBiome(name)
    if type(name)~="string" or name=="" then return end
    if self._biome==name then return end
    self:_restore()
    self._biome=name
    if self._enabled then self:_step() end
end
function TemperatureLock:_step()
    if not self._enabled then return end
    local player=game:GetService("Players").LocalPlayer
    local char=player and player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then self._status="Waiting for character";return end
    local areas=workspace:FindFirstChild("Areas")
    local target=areas and areas:FindFirstChild(self._biome)
    local hitboxes=target and target:FindFirstChild("Hitboxes")
    if not hitboxes then
        self:_restore()
        self._status="Biome hitboxes unavailable: "..self._biome
        return
    end
    if not (self._part and self._part.Parent==hitboxes) then
        self:_restore()
        local part=hitboxes:FindFirstChildWhichIsA("BasePart")
        if not part then self._status="No hitbox parts: "..self._biome;return end
        self._part=part
        self._original={CFrame=part.CFrame,Size=part.Size}
    end
    -- The normal biome's local Touched events can undo the selection.
    -- Disable only non-selected biome triggers, retaining their original values.
    for _,area in ipairs(areas:GetChildren()) do
        local folder=area:FindFirstChild("Hitboxes")
        if folder then
            for _,part in ipairs(folder:GetDescendants()) do
                if part:IsA("BasePart") then
                    if self._touchOriginals[part]==nil then
                        self._touchOriginals[part]=part.CanTouch
                    end
                    local desired=(part==self._part) and true or false
                    if part.CanTouch~=desired then part.CanTouch=desired end
                end
            end
        end
    end
    local ok=pcall(function()
        self._part.Size=Vector3.new(12,12,12)
        self._part.CFrame=CFrame.new(root.Position)
    end)
    self._status=ok and ("LOCAL lock: "..self._biome.." (server may override)") or "Hitbox update failed"
end
function TemperatureLock:Enable()
    if self._enabled then return end
    self._enabled=true
    self._elapsed=0
    self:_step()
    self._connection=game:GetService("RunService").Heartbeat:Connect(function(dt)
        self._elapsed+=dt
        if self._elapsed<0.15 then return end
        self._elapsed=0
        self:_step()
    end)
end
function TemperatureLock:Disable()
    self._enabled=false
    if self._connection then self._connection:Disconnect();self._connection=nil end
    self:_restore()
    self._status="OFF"
end
function TemperatureLock:GetStatus() return self._status end
function TemperatureLock:Cleanup() self:Disable() end

-- Infinite Yield-style noclip: continuously disables collision on local character
-- BaseParts. On disable, restores each part's remembered collision setting.
local InfiniteYieldNoclip={}
InfiniteYieldNoclip.__index=InfiniteYieldNoclip
function InfiniteYieldNoclip.new()
    return setmetatable({
        _enabled=false,_connections={},_characterConnections={},
        _character=nil,_original=setmetatable({},{__mode="k"}),
        _traversalSupport=false,
    },InfiniteYieldNoclip)
end
function InfiniteYieldNoclip:Init() end
function InfiniteYieldNoclip:_apply(part)
    if not self._enabled or not part:IsA("BasePart") then return end
    if self._original[part]==nil then
        self._original[part]=part.CanCollide
    end
    local target=self._traversalSupport and self._original[part] or false
    if part.CanCollide~=target then part.CanCollide=target end
end
-- Keep the Noclip feature enabled, but restore ordinary floor collision
-- while the chest bot walks. Disable support only for a short wall ascent.
function InfiniteYieldNoclip:SetTraversalSupport(enabled)
    self._traversalSupport=enabled==true
    if not self._enabled then return end
    for part in pairs(self._original) do
        if part.Parent then self:_apply(part) end
    end
end
function InfiniteYieldNoclip:_attach(character)
    for _,connection in ipairs(self._characterConnections) do connection:Disconnect() end
    table.clear(self._characterConnections)
    self._character=character
    if not character then return end
    -- Apply to newly created limbs/accessories without scanning all Workspace.
    self._characterConnections[#self._characterConnections+1]=character.DescendantAdded:Connect(function(instance)
        if instance:IsA("BasePart") then self:_apply(instance) end
    end)
    for _,instance in ipairs(character:GetDescendants()) do
        if instance:IsA("BasePart") then self:_apply(instance) end
    end
end
function InfiniteYieldNoclip:Enable()
    if self._enabled then return end
    self._enabled=true
    local players=game:GetService("Players")
    local player=players.LocalPlayer
    if not player then return end
    self._connections[#self._connections+1]=player.CharacterAdded:Connect(function(character)
        self:_attach(character)
    end)
    self._connections[#self._connections+1]=game:GetService("RunService").Stepped:Connect(function()
        local character=player.Character
        if character~=self._character then self:_attach(character) end
        if not character then return end
        for _,part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then self:_apply(part) end
        end
    end)
    self:_attach(player.Character)
end
function InfiniteYieldNoclip:Disable()
    if not self._enabled then return end
    self._enabled=false
    self._traversalSupport=false
    for _,connection in ipairs(self._connections) do connection:Disconnect() end
    table.clear(self._connections)
    for _,connection in ipairs(self._characterConnections) do connection:Disconnect() end
    table.clear(self._characterConnections)
    self._character=nil
    for part,wasCollidable in pairs(self._original) do
        if part.Parent then
            pcall(function() part.CanCollide=wasCollidable end)
        end
        self._original[part]=nil
    end
end
function InfiniteYieldNoclip:Cleanup() self:Disable() end

-- Player ESP based on HOLLOWED's core Name / Box / Range / Chams options.
-- Uses standard client-side player and character objects; game-specific mana,
-- intent, racial/class and status effect sources are intentionally not fabricated.
local PlayerESP = {}
PlayerESP.__index = PlayerESP
local PLAYER_ESP_OPTIONS = {
    Name=true,Box=true,Distance=true,Chams=false,
    Range=2000,
    StreamAssist=true,
    StreamRefreshInterval=1.5,
    WiderStream=true, -- automatic whenever observing another player
    WiderStreamDistance=250,
}
function PlayerESP.new()
    return setmetatable({_enabled=false,_connections={},_tracked={},_elapsed=0,_observed=nil,_cameraBefore=nil,_lastClick="No M2 attempted",_streamStatus="Off",_streamBusy=false,_streamLast=0,_streamPosition=nil,_streamToken=0,_streamCount=0,_wideBusy=false,_wideLast=0,_wideStep=0,_wideStatus="Off",_wideStarted=0,_widePending=0},PlayerESP)
end
function PlayerESP:Init() end
function PlayerESP:_remove(player)
    if self._observed==player then self:StopObserve() end
    local data=self._tracked[player]
    if not data then return end
    if data.gui then data.gui:Destroy() end
    if data.box then data.box:Destroy() end
    if data.highlight then data.highlight:Destroy() end
    self._tracked[player]=nil
end
function PlayerESP:_track(player)
    if not self._enabled or player==game:GetService("Players").LocalPlayer then return end
    self._tracked[player]=self._tracked[player] or {}
end
function PlayerESP:_update()
    if not self._enabled then return end
    local localPlayer=game:GetService("Players").LocalPlayer
    local pg=localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
    local camera=workspace.CurrentCamera
    if not pg or not camera then return end
    local cameraPos=camera.CFrame.Position
    for player,data in pairs(self._tracked) do
        if not player.Parent then
            self:_remove(player)
        else
            local character=player.Character
            local root=character and (character:FindFirstChild("HumanoidRootPart")
                or character:FindFirstChildWhichIsA("BasePart"))
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            local visible=root and humanoid and humanoid.Health>0
                and (root.Position-cameraPos).Magnitude<=PLAYER_ESP_OPTIONS.Range
            if not visible then
                if data.gui then data.gui.Enabled=false end
                if data.box then data.box.Visible=false end
                if data.highlight then data.highlight.Enabled=false end
            else
                if data.character~=character or not data.gui or not data.gui.Parent then
                    if data.gui then data.gui:Destroy() end
                    if data.box then data.box:Destroy() end
                    if data.highlight then data.highlight:Destroy() end
                    data.character=character
                    local gui=Instance.new("BillboardGui")
                    gui.Name="HOLLOWED_PlayerESP"
                    gui.Adornee=root
                    gui.AlwaysOnTop=true
                    gui.ResetOnSpawn=false
                    gui.MaxDistance=PLAYER_ESP_OPTIONS.Range
                    gui.StudsOffsetWorldSpace=Vector3.new(0,3.8,0)
                    gui.Size=UDim2.fromOffset(215,60)
                    local label=Instance.new("TextLabel")
                    label.BackgroundTransparency=1
                    label.Size=UDim2.new(1,0,0,40)
                    label.Font=Enum.Font.GothamBold
                    label.TextSize=13
                    label.TextWrapped=true
                    label.TextColor3=Color3.fromRGB(255,255,255)
                    label.TextStrokeTransparency=0.25
                    label.Parent=gui
                    gui.Parent=pg
                    local box=Instance.new("BoxHandleAdornment")
                    box.Name="HOLLOWED_PlayerBox"
                    box.Adornee=root
                    box.Size=Vector3.new(4,6,2)
                    box.Color3=Color3.fromRGB(255,255,255)
                    box.Transparency=0.65
                    box.ZIndex=0
                    box.AlwaysOnTop=true
                    box.Parent=pg
                    local highlight=Instance.new("Highlight")
                    highlight.Name="HOLLOWED_PlayerHighlight"
                    highlight.Adornee=character
                    highlight.FillTransparency=0.75
                    highlight.OutlineTransparency=0.05
                    highlight.FillColor=Color3.fromRGB(120,165,255)
                    highlight.OutlineColor=Color3.fromRGB(255,255,255)
                    highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
                    highlight.Parent=pg
                    data.gui,data.label,data.box,data.highlight=gui,label,box,highlight
                end
                -- Known group staff use purple for their ESP decorations.
                local staff=player:GetAttribute("HOLLOWED_StaffRole")~=nil
                local accent=staff and Color3.fromRGB(180,90,255) or Color3.fromRGB(255,255,255)
                if data.label then data.label.TextColor3=accent end
                if data.box then data.box.Color3=accent end
                if data.highlight then
                    data.highlight.FillColor=staff and Color3.fromRGB(125,40,210) or Color3.fromRGB(120,165,255)
                    data.highlight.OutlineColor=accent
                end
                local distance=(root.Position-cameraPos).Magnitude
                local fragments={}
                if PLAYER_ESP_OPTIONS.Name then
                    fragments[#fragments+1]=player.DisplayName==player.Name
                        and player.Name or (player.DisplayName.." (@"..player.Name..")")
                end
                local stats={}
                if PLAYER_ESP_OPTIONS.Distance then
                    stats[#stats+1]=string.format("%d studs",math.floor(distance+0.5))
                end
                if #stats>0 then fragments[#fragments+1]=table.concat(stats," | ") end
                data.label.Text=table.concat(fragments,"\n")
                data.gui.Adornee=root
                data.gui.MaxDistance=PLAYER_ESP_OPTIONS.Range
                data.gui.Enabled=#fragments>0
                data.box.Adornee=root
                data.box.Visible=PLAYER_ESP_OPTIONS.Box
                data.highlight.Adornee=character
                data.highlight.Enabled=PLAYER_ESP_OPTIONS.Chams
            end
        end
    end
end

function PlayerESP:GetObservedPlayer()
    return self._observed
end
function PlayerESP:StopObserve()
    self._streamToken+=1
    self._streamBusy=false
    self._streamLast=0
    self._streamPosition=nil
    self._streamCount=0
    self._streamPending=0
    self._streamStarted=0
    self._streamStatus=PLAYER_ESP_OPTIONS.StreamAssist and "Idle" or "Off"
    self._wideBusy=false
    self._wideLast=0
    self._widePulse=0
    self._wideLeases={}
    self._wideStep=0
    self._wideStatus="Off"
    self._wideStarted=0
    self._widePending=0
    local camera=workspace.CurrentCamera
    self._observed=nil
    self:_refreshObservedNameColor()
    if not camera then return end
    local localPlayer=game:GetService("Players").LocalPlayer
    local myCharacter=localPlayer and localPlayer.Character
    local myHumanoid=myCharacter and myCharacter:FindFirstChildOfClass("Humanoid")
    if myHumanoid then
        camera.CameraType=Enum.CameraType.Custom
        camera.CameraSubject=myHumanoid
    end
end
function PlayerESP:Observe(player)
    if not player or player==game:GetService("Players").LocalPlayer then return end
    if self._observed==player then
        self:StopObserve()
        return
    end
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local camera=workspace.CurrentCamera
    if not camera or not humanoid or humanoid.Health<=0 then return end
    self._observed=player
    -- Automatically enable wide-area refresh for every new spectate session.
    PLAYER_ESP_OPTIONS.WiderStream=true
    self._streamToken+=1
    self._streamBusy=false
    self._streamLast=0
    self._streamPosition=nil
    self._streamCount=0
    self._streamPending=0
    self._streamStarted=0
    self._streamStatus=PLAYER_ESP_OPTIONS.StreamAssist and "Ready to request" or "Off"
    self._wideBusy=false
    self._wideLast=0
    self._widePulse=0
    self._wideLeases={}
    self._wideStep=0
    self._wideStatus=PLAYER_ESP_OPTIONS.WiderStream and "Ready" or "Off"
    self._wideStarted=0
    self._widePending=0
    camera.CameraType=Enum.CameraType.Custom
    camera.CameraSubject=humanoid
    self:_refreshObservedNameColor()
end

function PlayerESP:TryStreamAroundObserved()
    if not self._observed or not PLAYER_ESP_OPTIONS.StreamAssist then
        self._streamStatus="Off"
        return
    end
    local observed=self._observed
    local root=observed.Character and observed.Character:FindFirstChild("HumanoidRootPart")
    if not root then
        self._streamStatus="Target position unavailable"
        return
    end
    local now=os.clock()
    -- Refresh requests are only hints: server streaming can still evict terrain.
    -- A stalled RequestStreamAroundAsync must not block all future refreshes.
    -- Allow a new request after a 4-second watchdog, without allowing an
    -- unlimited pile-up of outstanding requests.
    if self._streamBusy and now-(self._streamStarted or 0)<4 then return end
    if now-self._streamLast<PLAYER_ESP_OPTIONS.StreamRefreshInterval then return end
    if self._streamBusy and (self._streamPending or 0)>=2 then
        self._streamStatus="Waiting for streaming requests (server/client may be limiting them)"
        return
    end
    self._streamLast=now
    self._streamStarted=now
    self._streamPosition=root.Position
    self._streamBusy=true
    self._streamPending=(self._streamPending or 0)+1
    self._streamCount+=1
    local requestId=self._streamCount
    self._streamStatus="Refreshing terrain (request "..requestId..")..."
    local token=self._streamToken
    local targetPosition=root.Position
    task.spawn(function()
        local ok,err=pcall(function()
            -- The duration is a request timeout, NOT terrain retention time.
            game:GetService("Players").LocalPlayer:RequestStreamAroundAsync(targetPosition,1)
        end)
        if token~=self._streamToken or self._observed~=observed then return end
        self._streamPending=math.max(0,(self._streamPending or 1)-1)
        if requestId==self._streamCount then
            self._streamBusy=false
            self._streamStatus=ok and ("Refresh "..requestId.." completed (not pinned)")
                or ("Request rejected: "..tostring(err):sub(1,80))
        elseif (self._streamPending or 0)==0 then
            self._streamBusy=false
        end
        -- Keep the normal 1.5s schedule after transient failures.
    end)
end
function PlayerESP:TryWiderStreamAroundObserved()
    if not self._observed or not PLAYER_ESP_OPTIONS.WiderStream then
        self._wideStatus="Off"
        return
    end
    local observed=self._observed
    local root=observed.Character and observed.Character:FindFirstChild("HumanoidRootPart")
    if not root then
        self._wideStatus="Target position unavailable"
        return
    end
    local now=os.clock()
    -- Repeat the refresh pulse that re-enabling the toggle initiates.
    if now-(self._wideLast or 0)<1.5 then return end
    self._wideLast=now
    self._widePulse=(self._widePulse or 0)+1
    local pulse=self._widePulse
    self._wideStep=((self._wideStep or 0)%4)+1

    -- Streaming requests sometimes yield indefinitely despite a 1-second
    -- timeout argument. Expire bookkeeping leases after 4 seconds so one
    -- hung request cannot leave the automatic loop blocked forever.
    self._wideLeases=self._wideLeases or {}
    for id,expires in pairs(self._wideLeases) do
        if expires<=now then self._wideLeases[id]=nil end
    end
    local inflight=0
    for _ in pairs(self._wideLeases) do inflight+=1 end
    if inflight>=4 then
        self._wideStatus="Auto refresh #"..pulse..": waiting for "..inflight.." requests (retrying)"
        return
    end

    local radius=PLAYER_ESP_OPTIONS.WiderStreamDistance
    local offsets={
        Vector3.new(radius,0,0), Vector3.new(0,0,radius),
        Vector3.new(-radius,0,0), Vector3.new(0,0,-radius)
    }
    -- Each refresh pulse requests both the player's current vicinity and
    -- one surrounding point. Keep these separate from the center controller.
    local locations={root.Position,root.Position+offsets[self._wideStep]}
    local token=self._streamToken
    self._wideStatus="Auto refresh #"..pulse.." (every 1.5s)"
    for index,targetPosition in ipairs(locations) do
        if inflight>=4 then break end
        local leaseId=tostring(pulse)..":"..tostring(index)
        self._wideLeases[leaseId]=now+4
        inflight+=1
        task.spawn(function()
            local ok,err=pcall(function()
                game:GetService("Players").LocalPlayer:RequestStreamAroundAsync(targetPosition,1)
            end)
            if token~=self._streamToken or self._observed~=observed then return end
            if self._wideLeases then self._wideLeases[leaseId]=nil end
            if not ok then
                self._wideStatus="Auto refresh #"..pulse.." failed: "..tostring(err):sub(1,65)
            elseif pulse==self._widePulse then
                self._wideStatus="Auto refresh #"..pulse.." requested (not pinned)"
            end
        end)
    end
end
function PlayerESP:_refreshObservedNameColor()
    -- Color only the selected player's displayed name; never overlay the row.
    local players=game:GetService("Players")
    local localPlayer=players.LocalPlayer
    local observed=self._observed
    local roots={localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}
    self._coloredNames=self._coloredNames or {}
    local matched={}
    if observed then
        for _,root in ipairs(roots) do
            if root then
                local ok,items=pcall(function() return root:GetDescendants() end)
                if ok then
                    for _,row in ipairs(items) do
                        if row.Name=="Row" and row:IsA("GuiObject") then
                            local list=row.Parent
                            while list and list~=root and list.Name~="PlayerList" do
                                list=list.Parent
                            end
                            if list and list.Name=="PlayerList" then
                                local username=row:FindFirstChild("Username",true)
                                local display=row:FindFirstChild("CharacterName",true)
                                local playerForRow=nil
                                if username and username:IsA("TextLabel") then
                                    playerForRow=players:FindFirstChild(username.Text:gsub("^@",""))
                                end
                                if not playerForRow and display and display:IsA("TextLabel") then
                                    local count=0
                                    for _,candidate in ipairs(players:GetPlayers()) do
                                        local hum=candidate.Character and candidate.Character:FindFirstChildOfClass("Humanoid")
                                        if candidate.Name==display.Text or candidate.DisplayName==display.Text
                                            or (hum and hum.DisplayName==display.Text) then
                                            playerForRow=candidate
                                            count+=1
                                        end
                                    end
                                    if count~=1 then playerForRow=nil end
                                end
                                if playerForRow==observed then
                                    if display and display:IsA("TextLabel") then matched[display]=true end
                                    if username and username:IsA("TextLabel") and username.Visible then matched[username]=true end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    for label,old in pairs(self._coloredNames) do
        if not matched[label] or not label.Parent then
            if label.Parent then pcall(function() label.TextColor3=old end) end
            self._coloredNames[label]=nil
        end
    end
    for label in pairs(matched) do
        if self._coloredNames[label]==nil then self._coloredNames[label]=label.TextColor3 end
        label.TextColor3=Color3.fromRGB(90,255,124)
    end
end
function PlayerESP:_customListPlayer(point)
    -- MouseLocation and GuiObject.AbsolutePosition use screen coordinates.
    -- Do NOT subtract GuiInset after reparenting the original PlayerList.
    local players=game:GetService("Players")
    local localPlayer=players.LocalPlayer
    local roots={localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}
    local bestPlayer,bestDistance=nil,math.huge
    local function resolvePlayer(row)
        local username=row:FindFirstChild("Username",true)
        local display=row:FindFirstChild("CharacterName",true)
        if username and username:IsA("TextLabel") then
            local raw=username.Text:gsub("^@",""):gsub("^%s+",""):gsub("%s+$","")
            local known=players:FindFirstChild(raw)
            if known then return known,username,display end
        end
        if not (display and display:IsA("TextLabel")) then return nil end
        local selected,count=nil,0
        for _,candidate in ipairs(players:GetPlayers()) do
            local humanoid=candidate.Character and candidate.Character:FindFirstChildOfClass("Humanoid")
            if candidate.Name==display.Text or candidate.DisplayName==display.Text
                or (humanoid and humanoid.DisplayName==display.Text) then
                count+=1
                selected=candidate
            end
        end
        if count~=1 then return nil end -- never guess when names duplicate
        return selected,username,display
    end
    for _,root in ipairs(roots) do
        if root then
            for _,row in ipairs(root:GetDescendants()) do
                if row.Name=="Row" and row:IsA("GuiObject") and row.Visible then
                    local list=row.Parent
                    while list and list~=root and list.Name~="PlayerList" do
                        list=list.Parent
                    end
                    if list and list.Name=="PlayerList" and list:IsA("GuiObject") and list.Visible then
                        local target,username,display=resolvePlayer(row)
                        if target and target~=localPlayer then
                            -- Only accept the visible text's true hit rectangle.
                            -- Multiple labels can overlap; prefer exact closest center.
                            local clickLabels={}
                            if display then table.insert(clickLabels,display) end
                            if username then table.insert(clickLabels,username) end
                            for _,label in ipairs(clickLabels) do
                                if label and label:IsA("TextLabel") and label.Visible and label.Text~="" then
                                    local pos,size=label.AbsolutePosition,label.AbsoluteSize
                                    local width=math.min(size.X,label.TextBounds.X)
                                    if width>0 and size.Y>0 then
                                        local left=pos.X
                                        if label.TextXAlignment==Enum.TextXAlignment.Right then
                                            left=pos.X+size.X-width
                                        elseif label.TextXAlignment==Enum.TextXAlignment.Center then
                                            left=pos.X+(size.X-width)*0.5
                                        end
                                        local centerY=pos.Y+size.Y*0.5
                                        local dy=math.abs(point.Y-centerY)
                                        if point.X>=left-3 and point.X<=left+width+3
                                            and dy<=math.min(10,size.Y*0.45) then
                                            local dist=dy+math.abs(point.X-(left+width*0.5))*0.001
                                            if dist<bestDistance then
                                                bestPlayer,bestDistance=target,dist
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPlayer
end
function PlayerESP:_rightClick(processed)
    -- Spectate ONLY when right-clicking an exact visible player-list name.
    -- No mouse.Target, world-character, or nearby-ESP fallback.
    local point=game:GetService("UserInputService"):GetMouseLocation()
    local selected=self:_customListPlayer(point)
    if selected then
        self._lastClick="Selected player list name "..selected.Name
        self:Observe(selected)
    else
        self._lastClick="Ignored M2 outside exact player list name"
    end
end
function PlayerESP:Enable()
    if self._enabled then return end
    self._enabled=true
    local players=game:GetService("Players")
    for _,player in ipairs(players:GetPlayers()) do self:_track(player) end
    self._connections[#self._connections+1]=players.PlayerAdded:Connect(function(player)
        self:_track(player)
    end)
    self._connections[#self._connections+1]=players.PlayerRemoving:Connect(function(player)
        self:_remove(player)
    end)
    self._connections[#self._connections+1]=game:GetService("RunService").Heartbeat:Connect(function(dt)
        self._elapsed+=dt
        if self._elapsed>=0.2 then
            self._elapsed=0
            self:_update()
        end
    end)
    self:_update()
end
function PlayerESP:Disable()
    self._enabled=false
    for _,connection in ipairs(self._connections) do connection:Disconnect() end
    table.clear(self._connections)
    for player in pairs(self._tracked) do self:_remove(player) end
end
function PlayerESP:Cleanup()
    self:StopObserve()
    self:Disable()
end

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
-- Reproduces original HOLLOWED's RenderStepped/direct-velocity approach for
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

local ObsidianLibrary = (function()
-- Original HYDROXIDE Obsidian UI dependency; upstream themike-fart/HYDROXIDE/DEPENDENCIES/Library.lua
-- Copyright 2026 heisenburgah; GPL-3.0-or-later, see upstream LICENSE.
-- Adapted for HOLLOWED: original UI controls retained; untrusted remote execution
-- and automatic external asset downloads removed for offline/reliable startup.
local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local SoundService: SoundService = cloneref(game:GetService("SoundService"))
local UserInputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))

local getgenv = getgenv or function()
    return shared
end
local setclipboard = setclipboard or nil
local protectgui = protectgui or (syn and syn.protect_gui) or function() end
local gethui = gethui or function()
    return CoreGui
end

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

local Labels = {}
local Buttons = {}
local Toggles = {}
local Options = {}

local Library = {
    LocalPlayer = LocalPlayer,
    DevicePlatform = nil,
    IsMobile = false,
    IsRobloxFocused = true,

    ScreenGui = nil,

    SearchText = "",
    Searching = false,
    LastSearchTabs = {},

    ActiveTab = nil,
    Tabs = {},
    DependencyBoxes = {},

    KeybindFrame = nil,
    KeybindContainer = nil,
    KeybindToggles = {},

    StatusFrame = nil,
    StatusContainer = nil,

    Notifications = {},

    ToggleKeybind = Enum.KeyCode.RightControl,
    TweenInfo = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    NotifyTweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),

    Toggled = false,
    Unloaded = false,

    Labels = Labels,
    Buttons = Buttons,
    Toggles = Toggles,
    Options = Options,

    NotifySide = "Right",
    ShowCustomCursor = true,
    ForceCheckbox = false,
    ShowToggleFrameInKeybinds = true,
    HideInactiveKeybinds = false,
    KeybindFrameEnabled = false,
    HideInactiveStatus = false,
    StatusFrameEnabled = false,
    NotifyOnError = false,

    CantDragForced = false,

    Signals = {},
    UnloadSignals = {},

    MinSize = Vector2.new(480, 360),
    DPIScale = 1,
    CornerRadius = 4,

    IsLightTheme = false,
    Scheme = {
        BackgroundColor = Color3.fromRGB(15, 15, 15),
        MainColor = Color3.fromRGB(25, 25, 25),
        AccentColor = Color3.fromRGB(125, 85, 255),
        OutlineColor = Color3.fromRGB(40, 40, 40),
        FontColor = Color3.new(1, 1, 1),
        Font = Font.fromEnum(Enum.Font.Code),

        Red = Color3.fromRGB(255, 50, 50),
        Dark = Color3.new(0, 0, 0),
        White = Color3.new(1, 1, 1),
    },

    Registry = {},
    DPIRegistry = {},
}

local ObsidianImageManager = {
    Assets = {
        TransparencyTexture = {
            RobloxId = 139785960036434,
            Path = "Obsidian/assets/TransparencyTexture.png",

            Id = nil
        },
        
        SaturationMap = {
            RobloxId = 4155801252,
            Path = "Obsidian/assets/SaturationMap.png",

            Id = nil
        }
    }
}
do
    local BaseURL = "https://raw.githubusercontent.com/deividcomsono/Obsidian/refs/heads/main/"

    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then return end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                makefolder(TraversedPath .. Segment)
            end

            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    function ObsidianImageManager.GetAsset(AssetName: string)
        if not ObsidianImageManager.Assets[AssetName] then
            return nil
        end

        local AssetData = ObsidianImageManager.Assets[AssetName]
        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", AssetData.RobloxId)

        if getcustomasset then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)

            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function ObsidianImageManager.DownloadAsset(AssetPath: string)
        if not getcustomasset or not writefile or not isfile then
            return
        end

        RecursiveCreatePath(AssetPath, true)

        if isfile(AssetPath) then
            return
        end

        local URLPath = AssetPath:gsub("Obsidian/", "")
        writefile(AssetPath, game:HttpGet(BaseURL .. URLPath))
    end

    -- HOLLOWED: use built-in Roblox asset ids, never fetch external files at startup.
end

if RunService:IsStudio() then
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        Library.IsMobile = true
        Library.MinSize = Vector2.new(480, 240)
    else
        Library.IsMobile = false
        Library.MinSize = Vector2.new(480, 360)
    end
else
    pcall(function()
        Library.DevicePlatform = UserInputService:GetPlatform()
    end)
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
    Library.MinSize = Library.IsMobile and Vector2.new(480, 240) or Vector2.new(480, 360)
end

local Templates = {
    --// UI \\-
    Frame = {
        BorderSizePixel = 0,
    },
    ImageLabel = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    },
    ImageButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
    },
    ScrollingFrame = {
        BorderSizePixel = 0,
    },
    TextLabel = {
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextBox = {
        BorderSizePixel = 0,
        FontFace = "Font",
        PlaceholderColor3 = function()
            local H, S, V = Library.Scheme.FontColor:ToHSV()
            return Color3.fromHSV(H, S, V / 2)
        end,
        Text = "",
        TextColor3 = "FontColor",
    },
    UIListLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder,
    },
    UIStroke = {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    },

    --// Library \\--
    Window = {
        Title = "No Title",
        Footer = "No Footer",
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.fromOffset(720, 600),
        IconSize = UDim2.fromOffset(30, 30),
        AutoShow = true,
        Center = true,
        Resizable = true,
        SearchbarSize = UDim2.fromScale(1, 1),
        CornerRadius = 4,
        NotifySide = "Right",
        ShowCustomCursor = true,
        Font = Enum.Font.Code,
        ToggleKeybind = Enum.KeyCode.RightControl,
        MobileButtonsSide = "Left",
    },
    Toggle = {
        Text = "Toggle",
        Default = false,

        Callback = function() end,
        Changed = function() end,

        Risky = false,
        Disabled = false,
        Visible = true,
    },
    Input = {
        Text = "Input",
        Default = "",
        Finished = false,
        Numeric = false,
        ClearTextOnFocus = true,
        Placeholder = "",
        AllowEmpty = true,
        EmptyReset = "---",

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Slider = {
        Text = "Slider",
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,

        Prefix = "",
        Suffix = "",

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Dropdown = {
        Values = {},
        DisabledValues = {},
        Multi = false,
        MaxVisibleDropdownItems = 8,

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Viewport = {
        Object = nil,
        Camera = nil,
        Clone = true,
        AutoFocus = true,
        Interactive = false,
        Height = 200,
        Visible = true,
    },
    Image = {
        Image = "",
        Transparency = 0,
        Color = Color3.new(1, 1, 1),
        RectOffset = Vector2.zero,
        RectSize = Vector2.zero,
        ScaleType = Enum.ScaleType.Fit,
        Height = 200,
        Visible = true,
    },

    --// Addons \\-
    KeyPicker = {
        Text = "KeyPicker",
        Default = "None",
        DefaultModifiers = {},
        Mode = "Toggle",
        Modes = { "Always", "Toggle", "Hold" },
        SyncToggleState = false,

        Callback = function() end,
        ChangedCallback = function() end,
        Changed = function() end,
        Clicked = function() end,
    },
    ColorPicker = {
        Default = Color3.new(1, 1, 1),

        Callback = function() end,
        Changed = function() end,
    },
}

local Places = {
    Bottom = { 0, 1 },
    Right = { 1, 0 },
}
local Sizes = {
    Left = { 0.5, 1 },
    Right = { 0.5, 1 },
}

--// Basic Functions \\--
local function ApplyDPIScale(Dimension, ExtraOffset)
    if typeof(Dimension) == "UDim" then
        return UDim.new(Dimension.Scale, Dimension.Offset * Library.DPIScale)
    end

    if ExtraOffset then
        return UDim2.new(
            Dimension.X.Scale,
            (Dimension.X.Offset * Library.DPIScale) + (ExtraOffset[1] * Library.DPIScale),
            Dimension.Y.Scale,
            (Dimension.Y.Offset * Library.DPIScale) + (ExtraOffset[2] * Library.DPIScale)
        )
    end

    return UDim2.new(
        Dimension.X.Scale,
        Dimension.X.Offset * Library.DPIScale,
        Dimension.Y.Scale,
        Dimension.Y.Offset * Library.DPIScale
    )
end
local function ApplyTextScale(TextSize)
    return TextSize * Library.DPIScale
end

local function WaitForEvent(Event, Timeout, Condition)
    local Bindable = Instance.new("BindableEvent")
    local Connection = Event:Once(function(...)
        if not Condition or typeof(Condition) == "function" and Condition(...) then
            Bindable:Fire(true)
        else
            Bindable:Fire(false)
        end
    end)
    task.delay(Timeout, function()
        Connection:Disconnect()
        Bindable:Fire(false)
    end)

    local Result = Bindable.Event:Wait()
    Bindable:Destroy()

    return Result
end

local function IsMouseInput(Input: InputObject, IncludeM2: boolean?)
    return Input.UserInputType == Enum.UserInputType.MouseButton1
        or (IncludeM2 == true and Input.UserInputType == Enum.UserInputType.MouseButton2)
        or Input.UserInputType == Enum.UserInputType.Touch
end
local function IsClickInput(Input: InputObject, IncludeM2: boolean?)
    return IsMouseInput(Input, IncludeM2)
        and Input.UserInputState == Enum.UserInputState.Begin
        and Library.IsRobloxFocused
end
local function IsHoverInput(Input: InputObject)
    return (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch)
        and Input.UserInputState == Enum.UserInputState.Change
end
local function IsDragInput(Input: InputObject, IncludeM2: boolean?)
    return IsMouseInput(Input, IncludeM2)
        and (Input.UserInputState == Enum.UserInputState.Begin or Input.UserInputState == Enum.UserInputState.Change)
        and Library.IsRobloxFocused
end

local function GetTableSize(Table: { [any]: any })
    local Size = 0

    for _, _ in pairs(Table) do
        Size += 1
    end

    return Size
end
local function StopTween(Tween: TweenBase)
    if not (Tween and Tween.PlaybackState == Enum.PlaybackState.Playing) then
        return
    end

    Tween:Cancel()
end
local function Trim(Text: string)
    return Text:match("^%s*(.-)%s*$")
end
local function Round(Value, Rounding)
    assert(Rounding >= 0, "Invalid rounding number.")

    if Rounding == 0 then
        return math.floor(Value)
    end

    return tonumber(string.format("%." .. Rounding .. "f", Value))
end

local function GetPlayers(ExcludeLocalPlayer: boolean?)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)
        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(Player1, Player2)
        return Player1.Name:lower() < Player2.Name:lower()
    end)

    return PlayerList
end
local function GetTeams()
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(Team1, Team2)
        return Team1.Name:lower() < Team2.Name:lower()
    end)

    return TeamList
end

function Library:UpdateKeybindFrame()
    if not Library.KeybindFrame then
        return
    end

    local XSize = 0
    local VisibleKeybindCount = 0

    for _, KeybindToggle in pairs(Library.KeybindToggles) do
        if not KeybindToggle.Holder.Visible then
            continue
        end

        VisibleKeybindCount = VisibleKeybindCount + 1
        local FullSize = KeybindToggle.Label.Size.X.Offset + KeybindToggle.Label.Position.X.Offset
        if FullSize > XSize then
            XSize = FullSize
        end
    end

    local shouldShow = Library.KeybindFrameEnabled
    if Library.HideInactiveKeybinds and VisibleKeybindCount == 0 then
        shouldShow = false
    end

    Library.KeybindFrame.Visible = shouldShow
    if shouldShow then
        Library.KeybindFrame.Size = UDim2.fromOffset(XSize + 18 * Library.DPIScale, 0)
    end
end

function Library:UpdateStatusFrame()
    if not Library.StatusFrame then
        return
    end

    local XSize = 0
    local StatusItemCount = 0

    for _, item in pairs(Library.StatusContainer:GetChildren()) do
        if item:IsA("TextLabel") then
            StatusItemCount = StatusItemCount + 1
            local textBounds = game:GetService("TextService"):GetTextSize(
                item.Text,
                item.TextSize,
                item.Font,
                Vector2.new(math.huge, item.Size.Y.Offset)
            )
            if textBounds.X > XSize then
                XSize = textBounds.X
            end
        end
    end

    local shouldShow = Library.StatusFrameEnabled
    if Library.HideInactiveStatus and StatusItemCount == 0 then
        shouldShow = false
    end

    Library.StatusFrame.Visible = shouldShow
    if shouldShow then
        local finalWidth = math.max(XSize + 18 * Library.DPIScale, 150 * Library.DPIScale)
        Library.StatusFrame.Size = UDim2.fromOffset(finalWidth, 0)
    end
end

function Library:RefreshKeybindVisibility()
    for _, Option in pairs(Library.Options) do
        if Option.Type == "KeyPicker" then
            Option:Update()
        end
    end
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in pairs(Library.DependencyBoxes) do
        Depbox:Update(true)
    end

    if Library.Searching then
        Library:UpdateSearch(Library.SearchText)
    end
end

local function CheckDepbox(Box, Search)
    local VisibleElements = 0

    for _, ElementInfo in pairs(Box.Elements) do
        if ElementInfo.Type == "Divider" then
            ElementInfo.Holder.Visible = false
            continue
        elseif ElementInfo.SubButton then
            --// Check if any of the Buttons Name matches with Search
            local Visible = false

            --// Check if Search matches Element's Name and if Element is Visible
            if ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                Visible = true
            else
                ElementInfo.Base.Visible = false
            end
            if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                Visible = true
            else
                ElementInfo.SubButton.Base.Visible = false
            end
            ElementInfo.Holder.Visible = Visible
            if Visible then
                VisibleElements += 1
            end

            continue
        end

        --// Check if Search matches Element's Name and if Element is Visible
        if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
            ElementInfo.Holder.Visible = true
            VisibleElements += 1
        else
            ElementInfo.Holder.Visible = false
        end
    end

    for _, Depbox in pairs(Box.DependencyBoxes) do
        if not Depbox.Visible then
            continue
        end

        VisibleElements += CheckDepbox(Depbox, Search)
    end

    return VisibleElements
end
local function RestoreDepbox(Box)
    for _, ElementInfo in pairs(Box.Elements) do
        ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

        if ElementInfo.SubButton then
            ElementInfo.Base.Visible = ElementInfo.Visible
            ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
        end
    end

    Box:Resize()
    Box.Holder.Visible = true

    for _, Depbox in pairs(Box.DependencyBoxes) do
        if not Depbox.Visible then
            continue
        end

        RestoreDepbox(Depbox)
    end
end

function Library:UpdateSearch(SearchText)
    Library.SearchText = SearchText

    --// Reset Elements Visibility in All Last Searched Tabs
    for _, LastTab in pairs(Library.LastSearchTabs) do
        for _, Groupbox in pairs(LastTab.Groupboxes) do
            for _, ElementInfo in pairs(Groupbox.Elements) do
                ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

                if ElementInfo.SubButton then
                    ElementInfo.Base.Visible = ElementInfo.Visible
                    ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
                end
            end

            for _, Depbox in pairs(Groupbox.DependencyBoxes) do
                if not Depbox.Visible then
                    continue
                end

                RestoreDepbox(Depbox)
            end

            Groupbox:Resize()
            Groupbox.Holder.Visible = true
        end

        for _, Tabbox in pairs(LastTab.Tabboxes) do
            for _, Tab in pairs(Tabbox.Tabs) do
                for _, ElementInfo in pairs(Tab.Elements) do
                    ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible
                        or true

                    if ElementInfo.SubButton then
                        ElementInfo.Base.Visible = ElementInfo.Visible
                        ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
                    end
                end

                for _, Depbox in pairs(Tab.DependencyBoxes) do
                    if not Depbox.Visible then
                        continue
                    end

                    RestoreDepbox(Depbox)
                end

                Tab.ButtonHolder.Visible = true
            end

            if Tabbox.ActiveTab then
                Tabbox.ActiveTab:Resize()
            end
            Tabbox.Holder.Visible = true
        end

        for _, DepGroupbox in pairs(LastTab.DependencyGroupboxes) do
            if not DepGroupbox.Visible then
                continue
            end

            for _, ElementInfo in pairs(DepGroupbox.Elements) do
                ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

                if ElementInfo.SubButton then
                    ElementInfo.Base.Visible = ElementInfo.Visible
                    ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
                end
            end

            for _, Depbox in pairs(DepGroupbox.DependencyBoxes) do
                if not Depbox.Visible then
                    continue
                end

                RestoreDepbox(Depbox)
            end

            DepGroupbox:Resize()
            DepGroupbox.Holder.Visible = true
        end
    end

    --// Cancel Search if Search Text is empty
    local Search = SearchText:lower()
    if Trim(Search) == "" or (Library.ActiveTab and Library.ActiveTab.IsKeyTab) then
        Library.Searching = false
        Library.LastSearchTabs = {}
        return
    end

    Library.Searching = true
    Library.LastSearchTabs = {}
    local TabMatchCounts = {}

    --// Loop through ALL tabs to search across entire UI
    for _, CurrentTab in pairs(Library.Tabs) do
        if CurrentTab.IsKeyTab then
            continue
        end

        table.insert(Library.LastSearchTabs, CurrentTab)
        TabMatchCounts[CurrentTab] = 0

        --// Loop through Groupboxes to get Elements Info
        for _, Groupbox in pairs(CurrentTab.Groupboxes) do
            local VisibleElements = 0

            for _, ElementInfo in pairs(Groupbox.Elements) do
                if ElementInfo.Type == "Divider" then
                    ElementInfo.Holder.Visible = false
                    continue
                elseif ElementInfo.SubButton then
                    --// Check if any of the Buttons Name matches with Search
                    local Visible = false

                    --// Check if Search matches Element's Name and if Element is Visible
                    if ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                        Visible = true
                    else
                        ElementInfo.Base.Visible = false
                    end
                    if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                        Visible = true
                    else
                        ElementInfo.SubButton.Base.Visible = false
                    end
                    ElementInfo.Holder.Visible = Visible
                    if Visible then
                        VisibleElements += 1
                    end

                    continue
                end

                --// Check if Search matches Element's Name and if Element is Visible
                if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                    ElementInfo.Holder.Visible = true
                    VisibleElements += 1
                else
                    ElementInfo.Holder.Visible = false
                end
            end

            for _, Depbox in pairs(Groupbox.DependencyBoxes) do
                if not Depbox.Visible then
                    continue
                end

                VisibleElements += CheckDepbox(Depbox, Search)
            end

            --// Track match count for this tab
            TabMatchCounts[CurrentTab] += VisibleElements

            --// Always resize and keep groupbox visible (clean look)
            Groupbox:Resize()
            Groupbox.Holder.Visible = true
        end

        for _, Tabbox in pairs(CurrentTab.Tabboxes) do
            local VisibleTabs = 0
            local VisibleElements = {}

            for _, Tab in pairs(Tabbox.Tabs) do
                VisibleElements[Tab] = 0

                for _, ElementInfo in pairs(Tab.Elements) do
                    if ElementInfo.Type == "Divider" then
                        ElementInfo.Holder.Visible = false
                        continue
                    elseif ElementInfo.SubButton then
                        --// Check if any of the Buttons Name matches with Search
                        local Visible = false

                        --// Check if Search matches Element's Name and if Element is Visible
                        if ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                            Visible = true
                        else
                            ElementInfo.Base.Visible = false
                        end
                        if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                            Visible = true
                        else
                            ElementInfo.SubButton.Base.Visible = false
                        end
                        ElementInfo.Holder.Visible = Visible
                        if Visible then
                            VisibleElements[Tab] += 1
                        end

                        continue
                    end

                    --// Check if Search matches Element's Name and if Element is Visible
                    if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                        ElementInfo.Holder.Visible = true
                        VisibleElements[Tab] += 1
                    else
                        ElementInfo.Holder.Visible = false
                    end
                end

                for _, Depbox in pairs(Tab.DependencyBoxes) do
                    if not Depbox.Visible then
                        continue
                    end

                    VisibleElements[Tab] += CheckDepbox(Depbox, Search)
                end
            end

            for Tab, Visible in pairs(VisibleElements) do
                Tab.ButtonHolder.Visible = Visible > 0
                if Visible > 0 then
                    VisibleTabs += 1
                    TabMatchCounts[CurrentTab] += Visible

                    if Tabbox.ActiveTab == Tab then
                        Tab:Resize()
                    elseif VisibleElements[Tabbox.ActiveTab] == 0 then
                        Tab:Show()
                    end
                end
            end

            --// Keep tabbox visible for clean look
            Tabbox.Holder.Visible = true
        end

        for _, DepGroupbox in pairs(CurrentTab.DependencyGroupboxes) do
            if not DepGroupbox.Visible then
                continue
            end

            local VisibleElements = 0

            for _, ElementInfo in pairs(DepGroupbox.Elements) do
                if ElementInfo.Type == "Divider" then
                    ElementInfo.Holder.Visible = false
                    continue
                elseif ElementInfo.SubButton then
                    --// Check if any of the Buttons Name matches with Search
                    local Visible = false

                    --// Check if Search matches Element's Name and if Element is Visible
                    if ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                        Visible = true
                    else
                        ElementInfo.Base.Visible = false
                    end
                    if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                        Visible = true
                    else
                        ElementInfo.SubButton.Base.Visible = false
                    end
                    ElementInfo.Holder.Visible = Visible
                    if Visible then
                        VisibleElements += 1
                    end

                    continue
                end

                --// Check if Search matches Element's Name and if Element is Visible
                if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                    ElementInfo.Holder.Visible = true
                    VisibleElements += 1
                else
                    ElementInfo.Holder.Visible = false
                end
            end

            for _, Depbox in pairs(DepGroupbox.DependencyBoxes) do
                if not Depbox.Visible then
                    continue
                end

                VisibleElements += CheckDepbox(Depbox, Search)
            end

            --// Track match count for this tab
            TabMatchCounts[CurrentTab] += VisibleElements

            --// Always resize and keep visible (clean look)
            DepGroupbox:Resize()
            DepGroupbox.Holder.Visible = true
        end
    end

    --// Auto-switch to first tab with matches if current tab has no matches
    if Library.ActiveTab and TabMatchCounts[Library.ActiveTab] == 0 then
        for _, CurrentTab in ipairs(Library.LastSearchTabs) do
            if not CurrentTab.IsKeyTab and TabMatchCounts[CurrentTab] and TabMatchCounts[CurrentTab] > 0 then
                CurrentTab:Show()
                break
            end
        end
    end
end

function Library:AddToRegistry(Instance, Properties)
    Library.Registry[Instance] = Properties
end

function Library:RemoveFromRegistry(Instance)
    Library.Registry[Instance] = nil
end

function Library:UpdateColorsUsingRegistry()
    for Instance, Properties in pairs(Library.Registry) do
        for Property, ColorIdx in pairs(Properties) do
            if typeof(ColorIdx) == "string" then
                Instance[Property] = Library.Scheme[ColorIdx]
            elseif typeof(ColorIdx) == "function" then
                Instance[Property] = ColorIdx()
            end
        end
    end
end

function Library:UpdateDPI(Instance, Properties)
    if not Library.DPIRegistry[Instance] then
        return
    end

    for Property, Value in pairs(Properties) do
        Library.DPIRegistry[Instance][Property] = Value and Value or nil
    end
end

function Library:SetDPIScale(DPIScale: number)
    Library.DPIScale = DPIScale / 100
    Library.MinSize *= Library.DPIScale

    for Instance, Properties in pairs(Library.DPIRegistry) do
        for Property, Value in pairs(Properties) do
            if Property == "DPIExclude" or Property == "DPIOffset" then
                continue
            elseif Property == "TextSize" then
                Instance[Property] = ApplyTextScale(Value)
            else
                Instance[Property] = ApplyDPIScale(Value, Properties["DPIOffset"][Property])
            end
        end
    end

    for _, Tab in pairs(Library.Tabs) do
        if Tab.IsKeyTab then
            continue
        end

        Tab:Resize(true)
        for _, Groupbox in pairs(Tab.Groupboxes) do
            Groupbox:Resize()
        end
        for _, Tabbox in pairs(Tab.Tabboxes) do
            for _, SubTab in pairs(Tabbox.Tabs) do
                SubTab:Resize()
            end
        end
    end

    for _, Option in pairs(Options) do
        if Option.Type == "Dropdown" then
            Option:RecalculateListSize()
        elseif Option.Type == "KeyPicker" then
            Option:Update()
        end
    end

    Library:UpdateKeybindFrame()
    for _, Notification in pairs(Library.Notifications) do
        Notification:Resize()
    end
end

function Library:GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal)
    if typeof(Connection) == "RBXScriptConnection" then
        table.insert(Library.Signals, Connection)
    end
    return Connection
end

function IsValidCustomIcon(Icon: string)
    return typeof(Icon) == "string" and (Icon:match("rbxasset") or Icon:match("roblox%.com/asset/%?id=") or Icon:match("rbxthumb://type="))
end

-- Original UI dynamically executed a third-party icon source. HOLLOWED
-- deliberately disables that remote code path; UI tabs remain fully usable.
local FetchIcons, Icons = false, nil
function Library:GetIcon(IconName: string)
    if not IconName then return nil end
    -- Stable non-network fallback for original icon slots. Prevents nil
    -- dereferences in the original search/move/keyboard graphics code.
    return {
        Url = "",
        ImageRectOffset = Vector2.zero,
        ImageRectSize = Vector2.zero,
    }
end

function Library:GetCustomIcon(IconName: string)
    if not IsValidCustomIcon(IconName) then
        return Library:GetIcon(IconName)
    else
        return {
            Url = IconName,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            Custom = true
        }
    end
end

function Library:Validate(Table: { [string]: any }, Template: { [string]: any }): { [string]: any }
    if typeof(Table) ~= "table" then
        return Template
    end

    for k, v in pairs(Template) do
        if typeof(k) == "number" then
            continue
        end

        if typeof(v) == "table" then
            Table[k] = Library:Validate(Table[k], v)
        elseif Table[k] == nil then
            Table[k] = v
        end
    end

    return Table
end

--// Creator Functions \\--
local function FillInstance(Table: { [string]: any }, Instance: GuiObject)
    local ThemeProperties = Library.Registry[Instance] or {}
    local DPIProperties = Library.DPIRegistry[Instance] or {}

    local DPIExclude = DPIProperties["DPIExclude"] or Table["DPIExclude"] or {}
    local DPIOffset = DPIProperties["DPIOffset"] or Table["DPIOffset"] or {}

    for k, v in pairs(Table) do
        if k == "DPIExclude" or k == "DPIOffset" then
            continue
        elseif ThemeProperties[k] then
            ThemeProperties[k] = nil
        elseif k ~= "Text" and (Library.Scheme[v] or typeof(v) == "function") then
            -- me when Red in dropdowns break things (temp fix - or perm idk if deivid will do something about this)
            ThemeProperties[k] = v
            Instance[k] = Library.Scheme[v] or v()
            continue
        end

        if not DPIExclude[k] then
            if k == "Position" or k == "Size" or k:match("Padding") then
                DPIProperties[k] = v
                v = ApplyDPIScale(v, DPIOffset[k])
            elseif k == "TextSize" then
                DPIProperties[k] = v
                v = ApplyTextScale(v)
            end
        end

        Instance[k] = v
    end

    if GetTableSize(ThemeProperties) > 0 then
        Library.Registry[Instance] = ThemeProperties
    end
    if GetTableSize(DPIProperties) > 0 then
        DPIProperties["DPIExclude"] = DPIExclude
        DPIProperties["DPIOffset"] = DPIOffset
        Library.DPIRegistry[Instance] = DPIProperties
    end
end

local function New(ClassName: string, Properties: { [string]: any }): any
    local Instance = Instance.new(ClassName)

    if Templates[ClassName] then
        FillInstance(Templates[ClassName], Instance)
    end
    FillInstance(Properties, Instance)

    if Properties["Parent"] and not Properties["ZIndex"] then
        pcall(function()
            Instance.ZIndex = Properties.Parent.ZIndex
        end)
    end

    return Instance
end

--// Main Instances \\-
local function SafeParentUI(Instance: Instance, Parent: Instance | () -> Instance)
    local success, _error = pcall(function()
        if not Parent then
            Parent = CoreGui
        end

        local DestinationParent
        if typeof(Parent) == "function" then
            DestinationParent = Parent()
        else
            DestinationParent = Parent
        end

        Instance.Parent = DestinationParent
    end)

    if not (success and Instance.Parent) then
        Instance.Parent = Library.LocalPlayer:WaitForChild("PlayerGui", math.huge)
    end
end

local function ParentUI(UI: Instance, SkipHiddenUI: boolean?)
    if SkipHiddenUI then
        SafeParentUI(UI, CoreGui)
        return
    end

    pcall(protectgui, UI)
    SafeParentUI(UI, gethui)
end

local ScreenGui = New("ScreenGui", {
    Name = "Obsidian",
    DisplayOrder = 999,
    ResetOnSpawn = false,
})
ParentUI(ScreenGui)
Library.ScreenGui = ScreenGui
ScreenGui.DescendantRemoving:Connect(function(Instance)
    Library:RemoveFromRegistry(Instance)
    Library.DPIRegistry[Instance] = nil
end)

local ModalElement = New("TextButton", {
    BackgroundTransparency = 1,
    Modal = false,
    Size = UDim2.fromScale(0, 0),
    AnchorPoint = Vector2.zero,
    Text = "",
    ZIndex = -999,
    Parent = ScreenGui
})

--// Cursor
local Cursor
do
    Cursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "White",
        Size = UDim2.fromOffset(9, 1),
        Visible = false,
        ZIndex = 999,
        Parent = ScreenGui,
    })
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "Dark",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 2, 1, 2),
        ZIndex = 998,
        Parent = Cursor,
    })

    local CursorV = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "White",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(1, 9),
        Parent = Cursor,
    })
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "Dark",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 2, 1, 2),
        ZIndex = 998,
        Parent = CursorV,
    })
end

--// Notification
local NotificationArea
local NotificationList
do
    NotificationArea = New("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -6, 0, 6),
        Size = UDim2.new(0, 300, 1, -6),
        Parent = ScreenGui,
    })
    NotificationList = New("UIListLayout", {
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
        Parent = NotificationArea,
    })
end

--// Lib Functions \\--
function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * (Library.IsLightTheme and -4 or 2)
    return Color3.fromRGB(
        math.clamp(Color.R * 255 + Add, 0, 255),
        math.clamp(Color.G * 255 + Add, 0, 255),
        math.clamp(Color.B * 255 + Add, 0, 255)
    )
end

function Library:GetDarkerColor(Color: Color3): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, V / 2)
end

function Library:GetKeyString(KeyCode: Enum.KeyCode)
    if KeyCode.EnumType == Enum.KeyCode and KeyCode.Value > 33 and KeyCode.Value < 127 then
        return string.char(KeyCode.Value)
    end

    return KeyCode.Name
end

function Library:GetTextBounds(Text: string, Font: Font, Size: number, Width: number?): (number, number)
    local Params = Instance.new("GetTextBoundsParams")
    Params.Text = Text
    Params.RichText = true
    Params.Font = Font
    Params.Size = Size
    Params.Width = Width or workspace.CurrentCamera.ViewportSize.X - 32

    local Bounds = TextService:GetTextBoundsAsync(Params)
    return Bounds.X, Bounds.Y
end

function Library:MouseIsOverFrame(Frame: GuiObject, Mouse: Vector2): boolean
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    return Mouse.X >= AbsPos.X
        and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y
        and Mouse.Y <= AbsPos.Y + AbsSize.Y
end

function Library:SafeCallback(Func: (...any) -> ...any, ...: any)
    if not (Func and typeof(Func) == "function") then
        return
    end

    local Result = table.pack(xpcall(Func, function(Error)
        task.defer(error, debug.traceback(Error, 2))
        if Library.NotifyOnError then
            Library:Notify(Error)
        end

        return Error
    end, ...))

    if not Result[1] then
        return nil
    end

    return table.unpack(Result, 2, Result.n)
end

function Library:MakeDraggable(UI: GuiObject, DragFrame: GuiObject, IgnoreToggled: boolean?, IsMainWindow: boolean?)
    local StartPos
    local FramePos
    local Dragging = false
    local Changed
    DragFrame.InputBegan:Connect(function(Input: InputObject)
        if not IsClickInput(Input) or IsMainWindow and Library.CantDragForced then
            return
        end

        StartPos = Input.Position
        FramePos = UI.Position
        Dragging = true

        Changed = Input.Changed:Connect(function()
            if Input.UserInputState ~= Enum.UserInputState.End then
                return
            end

            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end
        end)
    end)
    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input: InputObject)
        if
            (not IgnoreToggled and not Library.Toggled)
            or (IsMainWindow and Library.CantDragForced)
            or not (ScreenGui and ScreenGui.Parent)
        then
            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end

            return
        end

        if Dragging and IsHoverInput(Input) then
            local Delta = Input.Position - StartPos
            UI.Position =
                UDim2.new(FramePos.X.Scale, FramePos.X.Offset + Delta.X, FramePos.Y.Scale, FramePos.Y.Offset + Delta.Y)
        end
    end))
end

function Library:MakeResizable(UI: GuiObject, DragFrame: GuiObject, Callback: () -> ()?)
    local StartPos
    local FrameSize
    local Dragging = false
    local Changed
    DragFrame.InputBegan:Connect(function(Input: InputObject)
        if not IsClickInput(Input) then
            return
        end

        StartPos = Input.Position
        FrameSize = UI.Size
        Dragging = true

        Changed = Input.Changed:Connect(function()
            if Input.UserInputState ~= Enum.UserInputState.End then
                return
            end

            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end
        end)
    end)
    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input: InputObject)
        if not UI.Visible or not (ScreenGui and ScreenGui.Parent) then
            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end

            return
        end

        if Dragging and IsHoverInput(Input) then
            local Delta = Input.Position - StartPos
            UI.Size = UDim2.new(
                FrameSize.X.Scale,
                math.clamp(FrameSize.X.Offset + Delta.X, Library.MinSize.X, math.huge),
                FrameSize.Y.Scale,
                math.clamp(FrameSize.Y.Offset + Delta.Y, Library.MinSize.Y, math.huge)
            )
            if Callback then
                Library:SafeCallback(Callback)
            end
        end
    end))
end

function Library:MakeCover(Holder: GuiObject, Place: string)
    local Pos = Places[Place] or { 0, 0 }
    local Size = Sizes[Place] or { 1, 0.5 }

    local Cover = New("Frame", {
        AnchorPoint = Vector2.new(Pos[1], Pos[2]),
        BackgroundColor3 = Holder.BackgroundColor3,
        Position = UDim2.fromScale(Pos[1], Pos[2]),
        Size = UDim2.fromScale(Size[1], Size[2]),
        Parent = Holder,
    })

    return Cover
end

function Library:MakeLine(Frame: GuiObject, Info)
    local Line = New("Frame", {
        AnchorPoint = Info.AnchorPoint or Vector2.zero,
        BackgroundColor3 = "OutlineColor",
        Position = Info.Position,
        Size = Info.Size,
        Parent = Frame,
    })

    return Line
end

function Library:MakeOutline(Frame: GuiObject, Corner: number?, ZIndex: number?)
    local Holder = New("Frame", {
        BackgroundColor3 = "Dark",
        Position = UDim2.fromOffset(-2, -2),
        Size = UDim2.new(1, 4, 1, 4),
        ZIndex = ZIndex,
        Parent = Frame,
    })

    local Outline = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        ZIndex = ZIndex,
        Parent = Holder,
    })

    if Corner and Corner > 0 then
        New("UICorner", {
            CornerRadius = UDim.new(0, Corner + 1),
            Parent = Holder,
        })
        New("UICorner", {
            CornerRadius = UDim.new(0, Corner),
            Parent = Outline,
        })
    end

    return Holder
end

function Library:AddDraggableButton(Text: string, Func)
    local Table = {}

    local Button = New("TextButton", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(6, 6),
        TextSize = 16,
        ZIndex = 10,
        Parent = ScreenGui,

        DPIExclude = {
            Position = true,
        },
    })
    New("UICorner", {
        CornerRadius = UDim.new(0, Library.CornerRadius - 1),
        Parent = Button,
    })
    Library:MakeOutline(Button, Library.CornerRadius, 9)

    Table.Button = Button
    Button.MouseButton1Click:Connect(function()
        Library:SafeCallback(Func, Table)
    end)
    Library:MakeDraggable(Button, Button, true)

    function Table:SetText(NewText: string)
        local X, Y = Library:GetTextBounds(NewText, Library.Scheme.Font, 16)

        Button.Text = NewText
        Button.Size = UDim2.fromOffset(X * Library.DPIScale * 2, Y * Library.DPIScale * 2)
        Library:UpdateDPI(Button, {
            Size = UDim2.fromOffset(X * 2, Y * 2),
        })
    end
    Table:SetText(Text)

    return Table
end

function Library:AddDraggableMenu(Name: string)
    local Background = Library:MakeOutline(ScreenGui, Library.CornerRadius, 10)
    Background.AutomaticSize = Enum.AutomaticSize.Y
    Background.Position = UDim2.fromOffset(6, 6)
    Background.Size = UDim2.fromOffset(0, 0)
    Library:UpdateDPI(Background, {
        Position = false,
        Size = false,
    })

    local Holder = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.new(1, -4, 1, -4),
        Parent = Background,
    })
    New("UICorner", {
        CornerRadius = UDim.new(0, Library.CornerRadius - 1),
        Parent = Holder,
    })
    Library:MakeLine(Holder, {
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, 0, 0, 1),
    })

    local Label = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Text = Name,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })
    New("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        Parent = Label,
    })

    local Container = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 35),
        Size = UDim2.new(1, 0, 1, -35),
        Parent = Holder,
    })
    New("UIListLayout", {
        Padding = UDim.new(0, 7),
        Parent = Container,
    })
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 7),
        PaddingLeft = UDim.new(0, 7),
        PaddingRight = UDim.new(0, 7),
        PaddingTop = UDim.new(0, 7),
        Parent = Container,
    })

    Library:MakeDraggable(Background, Label, true)
    return Background, Container
end

--// Watermark \\--
do
    local WatermarkBackground = Library:MakeOutline(ScreenGui, Library.CornerRadius, 10)
    WatermarkBackground.AutomaticSize = Enum.AutomaticSize.Y
    WatermarkBackground.Position = UDim2.fromOffset(6, 6)
    WatermarkBackground.Size = UDim2.fromOffset(0, 0)
    WatermarkBackground.Visible = false

    Library:UpdateDPI(WatermarkBackground, {
        Position = false,
        Size = false,
    })

    local Holder = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.new(1, -4, 1, -4),
        Parent = WatermarkBackground,
    })
    New("UICorner", {
        CornerRadius = UDim.new(0, Library.CornerRadius - 1),
        Parent = Holder,
    })

    local WatermarkLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        Position = UDim2.fromOffset(0, -8 * Library.DPIScale + 7),
        Text = "",
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })
    New("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        Parent = WatermarkLabel,
    })

    Library:MakeDraggable(WatermarkBackground, WatermarkLabel, true)

    local function ResizeWatermark()
        local X, Y = Library:GetTextBounds(WatermarkLabel.Text, Library.Scheme.Font, 15)
        WatermarkBackground.Size = UDim2.fromOffset((12 + X + 12 + 4) * Library.DPIScale, Y * Library.DPIScale * 2 + 4)
        Library:UpdateDPI(WatermarkBackground, {
            Size = UDim2.fromOffset(12 + X + 12 + 4, Y * 2 + 4),
        })
    end

    function Library:SetWatermarkVisibility(Visible: boolean)
        WatermarkBackground.Visible = Visible
        if Visible then
            ResizeWatermark()
        end
    end

    function Library:SetWatermark(Text: string)
        WatermarkLabel.Text = Text
        ResizeWatermark()
    end
end

--// Context Menu \\--
local CurrentMenu
function Library:AddContextMenu(
    Holder: GuiObject,
    Size: UDim2 | () -> (),
    Offset: { [number]: number } | () -> {},
    List: number?,
    ActiveCallback: (Active: boolean) -> ()?
)
    local Menu
    if List then
        Menu = New("ScrollingFrame", {
            AutomaticCanvasSize = List == 2 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            AutomaticSize = List == 1 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            BackgroundColor3 = "BackgroundColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            CanvasSize = UDim2.fromOffset(0, 0),
            ScrollBarImageColor3 = "OutlineColor",
            ScrollBarThickness = List == 2 and 2 or 0,
            Size = typeof(Size) == "function" and Size() or Size,
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            Visible = false,
            ZIndex = 10,
            Parent = ScreenGui,

            DPIExclude = {
                Position = true,
            },
        })
    else
        Menu = New("Frame", {
            BackgroundColor3 = "BackgroundColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Size = typeof(Size) == "function" and Size() or Size,
            Visible = false,
            ZIndex = 10,
            Parent = ScreenGui,

            DPIExclude = {
                Position = true,
            },
        })
    end

    local Table = {
        Active = false,
        Holder = Holder,
        Menu = Menu,
        List = nil,
        Signal = nil,

        Size = Size,
    }

    if List then
        Table.List = New("UIListLayout", {
            Parent = Menu,
        })
    end

    function Table:Open()
        if CurrentMenu == Table then
            return
        elseif CurrentMenu then
            CurrentMenu:Close()
        end

        CurrentMenu = Table
        Table.Active = true

        if typeof(Offset) == "function" then
            Menu.Position = UDim2.fromOffset(
                math.floor(Holder.AbsolutePosition.X + Offset()[1]),
                math.floor(Holder.AbsolutePosition.Y + Offset()[2])
            )
        else
            Menu.Position = UDim2.fromOffset(
                math.floor(Holder.AbsolutePosition.X + Offset[1]),
                math.floor(Holder.AbsolutePosition.Y + Offset[2])
            )
        end
        if typeof(Table.Size) == "function" then
            Menu.Size = Table.Size()
        else
            Menu.Size = ApplyDPIScale(Table.Size)
        end
        if typeof(ActiveCallback) == "function" then
            Library:SafeCallback(ActiveCallback, true)
        end

        Menu.Visible = true

        Table.Signal = Holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
            if typeof(Offset) == "function" then
                Menu.Position = UDim2.fromOffset(
                    math.floor(Holder.AbsolutePosition.X + Offset()[1]),
                    math.floor(Holder.AbsolutePosition.Y + Offset()[2])
                )
            else
                Menu.Position = UDim2.fromOffset(
                    math.floor(Holder.AbsolutePosition.X + Offset[1]),
                    math.floor(Holder.AbsolutePosition.Y + Offset[2])
                )
            end
        end)
    end

    function Table:Close()
        if CurrentMenu ~= Table then
            return
        end
        Menu.Visible = false

        if Table.Signal then
            Table.Signal:Disconnect()
            Table.Signal = nil
        end
        Table.Active = false
        CurrentMenu = nil
        if typeof(ActiveCallback) == "function" then
            Library:SafeCallback(ActiveCallback, false)
        end
    end

    function Table:Toggle()
        if Table.Active then
            Table:Close()
        else
            Table:Open()
        end
    end

    function Table:SetSize(Size)
        Table.Size = Size
        Menu.Size = typeof(Size) == "function" and Size() or Size
    end

    return Table
end

Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
    if IsClickInput(Input, true) then
        local Location = Input.Position

        if
            CurrentMenu
            and not (
                Library:MouseIsOverFrame(CurrentMenu.Menu, Location)
                or Library:MouseIsOverFrame(CurrentMenu.Holder, Location)
            )
        then
            CurrentMenu:Close()
        end
    end
end))

--// Tooltip \\--
local TooltipLabel = New("TextLabel", {
    BackgroundColor3 = "BackgroundColor",
    BorderColor3 = "OutlineColor",
    BorderSizePixel = 1,
    TextSize = 14,
    TextWrapped = true,
    Visible = false,
    ZIndex = 20,
    Parent = ScreenGui,
})
TooltipLabel:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
    local X, Y = Library:GetTextBounds(
        TooltipLabel.Text,
        TooltipLabel.FontFace,
        TooltipLabel.TextSize,
        workspace.CurrentCamera.ViewportSize.X - TooltipLabel.AbsolutePosition.X - 4
    )

    TooltipLabel.Size = UDim2.fromOffset(X + 8 * Library.DPIScale, Y + 4 * Library.DPIScale)
    Library:UpdateDPI(TooltipLabel, {
        Size = UDim2.fromOffset(X, Y),
        DPIOffset = {
            Size = { 8, 4 },
        },
    })
end)

local CurrentHoverInstance
function Library:AddTooltip(InfoStr: string, DisabledInfoStr: string, HoverInstance: GuiObject)
    local TooltipTable = {
        Disabled = false,
        Hovering = false,
        Signals = {},
    }

    local function DoHover()
        if
            CurrentHoverInstance == HoverInstance
            or (CurrentMenu and Library:MouseIsOverFrame(CurrentMenu.Menu, Mouse))
            or (TooltipTable.Disabled and typeof(DisabledInfoStr) ~= "string")
            or (not TooltipTable.Disabled and typeof(InfoStr) ~= "string")
        then
            return
        end
        CurrentHoverInstance = HoverInstance

        TooltipLabel.Text = TooltipTable.Disabled and DisabledInfoStr or InfoStr
        TooltipLabel.Visible = true

        while
            Library.Toggled
            and Library:MouseIsOverFrame(HoverInstance, Mouse)
            and not (CurrentMenu and Library:MouseIsOverFrame(CurrentMenu.Menu, Mouse))
        do
            TooltipLabel.Position = UDim2.fromOffset(
                Mouse.X + (Library.ShowCustomCursor and 8 or 14),
                Mouse.Y + (Library.ShowCustomCursor and 8 or 12)
            )

            RunService.RenderStepped:Wait()
        end

        TooltipLabel.Visible = false
        CurrentHoverInstance = nil
    end

    table.insert(TooltipTable.Signals, HoverInstance.MouseEnter:Connect(DoHover))
    table.insert(TooltipTable.Signals, HoverInstance.MouseMoved:Connect(DoHover))
    table.insert(
        TooltipTable.Signals,
        HoverInstance.MouseLeave:Connect(function()
            if CurrentHoverInstance ~= HoverInstance then
                return
            end

            TooltipLabel.Visible = false
            CurrentHoverInstance = nil
        end)
    )

    function TooltipTable:Destroy()
        for Index = #TooltipTable.Signals, 1, -1 do
            local Connection = table.remove(TooltipTable.Signals, Index)
            if Connection and Connection.Connected then
                Connection:Disconnect()
            end
        end

        if CurrentHoverInstance == HoverInstance then
            TooltipLabel.Visible = false
            CurrentHoverInstance = nil
        end
    end

    return TooltipTable
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

function Library:Unload()
    for Index = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Index)
        if Connection and Connection.Connected then
            Connection:Disconnect()
        end
    end

    for _, Callback in Library.UnloadSignals do
        Library:SafeCallback(Callback)
    end

    Library.Unloaded = true
    ScreenGui:Destroy()
    getgenv().Library = nil
end

local CheckIcon = Library:GetIcon("check")
local ArrowIcon = Library:GetIcon("chevron-up")
local ResizeIcon = Library:GetIcon("move-diagonal-2")
local KeyIcon = Library:GetIcon("key")

local BaseAddons = {}
do
    local Funcs = {}

    function Funcs:AddKeyPicker(Idx, Info)
        Info = Library:Validate(Info, Templates.KeyPicker)

        local ParentObj = self
        local ToggleLabel = ParentObj.TextLabel

        local KeyPicker = {
            Text = Info.Text,
            Value = Info.Default, -- Key
            Modifiers = Info.DefaultModifiers, -- Modifiers
            DisplayValue = Info.Default, -- Picker Text

            Toggled = false,
            Mode = Info.Mode,
            SyncToggleState = Info.SyncToggleState,

            Callback = Info.Callback,
            ChangedCallback = Info.ChangedCallback,
            Changed = Info.Changed,
            Clicked = Info.Clicked,

            Type = "KeyPicker",
        }

        if KeyPicker.Mode == "Press" then
            assert(ParentObj.Type == "Label", "KeyPicker with the mode 'Press' can be only applied on Labels.")

            KeyPicker.SyncToggleState = false
            Info.Modes = { "Press" }
            Info.Mode = "Press"
        end

        if KeyPicker.SyncToggleState then
            Info.Modes = { "Toggle", "Hold" }
            if not table.find(Info.Modes, Info.Mode) then
                Info.Mode = "Toggle"
            end
        end

        local Picking = false

        -- Special Keys
        local SpecialKeys = {
            ["MB1"] = Enum.UserInputType.MouseButton1,
            ["MB2"] = Enum.UserInputType.MouseButton2,
            ["MB3"] = Enum.UserInputType.MouseButton3,
        }

        local SpecialKeysInput = {
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3",
        }

        -- Modifiers
        local Modifiers = {
            ["LAlt"] = Enum.KeyCode.LeftAlt,
            ["RAlt"] = Enum.KeyCode.RightAlt,

            ["LCtrl"] = Enum.KeyCode.LeftControl,
            ["RCtrl"] = Enum.KeyCode.RightControl,

            ["LShift"] = Enum.KeyCode.LeftShift,
            ["RShift"] = Enum.KeyCode.RightShift,

            ["Tab"] = Enum.KeyCode.Tab,
            ["CapsLock"] = Enum.KeyCode.CapsLock,
        }

        local ModifiersInput = {
            [Enum.KeyCode.LeftAlt] = "LAlt",
            [Enum.KeyCode.RightAlt] = "RAlt",

            [Enum.KeyCode.LeftControl] = "LCtrl",
            [Enum.KeyCode.RightControl] = "RCtrl",

            [Enum.KeyCode.LeftShift] = "LShift",
            [Enum.KeyCode.RightShift] = "RShift",

            [Enum.KeyCode.Tab] = "Tab",
            [Enum.KeyCode.CapsLock] = "CapsLock",
        }

        local IsModifierInput = function(Input)
            return Input.UserInputType == Enum.UserInputType.Keyboard and ModifiersInput[Input.KeyCode] ~= nil
        end

        local GetActiveModifiers = function()
            local ActiveModifiers = {}

            for Name, Input in Modifiers do
                if table.find(ActiveModifiers, Name) then
                    continue
                end
                if not UserInputService:IsKeyDown(Input) then
                    continue
                end

                table.insert(ActiveModifiers, Name)
            end

            return ActiveModifiers
        end

        local AreModifiersHeld = function(Required)
            if not (typeof(Required) == "table" and GetTableSize(Required) > 0) then
                return true
            end

            local ActiveModifiers = GetActiveModifiers()
            local Holding = true

            for _, Name in Required do
                if table.find(ActiveModifiers, Name) then
                    continue
                end

                Holding = false
                break
            end

            return Holding
        end

        local IsInputDown = function(Input)
            if not Input then
                return false
            end

            if SpecialKeysInput[Input.UserInputType] ~= nil then
                return UserInputService:IsMouseButtonPressed(Input.UserInputType)
                    and not UserInputService:GetFocusedTextBox()
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                return UserInputService:IsKeyDown(Input.KeyCode) and not UserInputService:GetFocusedTextBox()
            else
                return false
            end
        end

        local ConvertToInputModifiers = function(CurrentModifiers)
            local InputModifiers = {}

            for _, name in CurrentModifiers do
                table.insert(InputModifiers, Modifiers[name])
            end

            return InputModifiers
        end

        local VerifyModifiers = function(CurrentModifiers)
            if typeof(CurrentModifiers) ~= "table" then
                return {}
            end

            local ValidModifiers = {}

            for _, name in CurrentModifiers do
                if not Modifiers[name] then
                    continue
                end

                table.insert(ValidModifiers, name)
            end

            return ValidModifiers
        end

        KeyPicker.Modifiers = VerifyModifiers(KeyPicker.Modifiers) -- Verify default modifiers

        local Picker = New("TextButton", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Size = UDim2.fromOffset(18, 18),
            Text = KeyPicker.Value,
            TextSize = 14,
            Parent = ToggleLabel,
        })

        local KeybindsToggle = { Normal = KeyPicker.Mode ~= "Toggle" }
        do
            local Holder = New("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 16),
                Text = "",
                Visible = not Info.NoUI,
                Parent = Library.KeybindContainer,
            })

            local Label = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                TextSize = 14,
                TextTransparency = 0.5,
                Parent = Holder,

                DPIExclude = {
                    Size = true,
                },
            })

            local Checkbox = New("Frame", {
                BackgroundColor3 = "MainColor",
                Size = UDim2.fromOffset(14, 14),
                SizeConstraint = Enum.SizeConstraint.RelativeYY,
                Parent = Holder,
            })
            New("UICorner", {
                CornerRadius = UDim.new(0, Library.CornerRadius / 2),
                Parent = Checkbox,
            })
            New("UIStroke", {
                Color = "OutlineColor",
                Parent = Checkbox,
            })

            local CheckImage = New("ImageLabel", {
                Image = CheckIcon and CheckIcon.Url or "",
                ImageColor3 = "FontColor",
                ImageRectOffset = CheckIcon and CheckIcon.ImageRectOffset or Vector2.zero,
                ImageRectSize = CheckIcon and CheckIcon.ImageRectSize or Vector2.zero,
                ImageTransparency = 1,
                Position = UDim2.fromOffset(2, 2),
                Size = UDim2.new(1, -4, 1, -4),
                Parent = Checkbox,
            })

            function KeybindsToggle:Display(State)
                Label.TextTransparency = State and 0 or 0.5
                CheckImage.ImageTransparency = State and 0 or 1
            end

            function KeybindsToggle:SetText(Text)
                local X = Library:GetTextBounds(Text, Label.FontFace, Label.TextSize)
                Label.Text = Text
                Label.Size = UDim2.new(0, X, 1, 0)
            end

            function KeybindsToggle:SetVisibility(Visibility)
                Holder.Visible = Visibility
            end

            function KeybindsToggle:SetNormal(Normal)
                KeybindsToggle.Normal = Normal

                Holder.Active = not Normal
                Label.Position = Normal and UDim2.fromOffset(0, 0) or UDim2.fromOffset(22 * Library.DPIScale, 0)
                Checkbox.Visible = not Normal
            end

            KeyPicker.DoClick = function(...) end --// make luau lsp shut up
            Holder.MouseButton1Click:Connect(function()
                if KeybindsToggle.Normal then
                    return
                end

                KeyPicker.Toggled = not KeyPicker.Toggled
                KeyPicker:DoClick()
            end)

            KeybindsToggle.Holder = Holder
            KeybindsToggle.Label = Label
            KeybindsToggle.Checkbox = Checkbox
            KeybindsToggle.Loaded = true
            table.insert(Library.KeybindToggles, KeybindsToggle)
        end

        local MenuTable = Library:AddContextMenu(Picker, UDim2.fromOffset(62, 0), function()
            return { Picker.AbsoluteSize.X + 1.5, 0.5 }
        end, 1)
        KeyPicker.Menu = MenuTable

        local ModeButtons = {}
        for _, Mode in pairs(Info.Modes) do
            local ModeButton = {}

            local Button = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 21),
                Text = Mode,
                TextSize = 14,
                TextTransparency = 0.5,
                Parent = MenuTable.Menu,
            })

            function ModeButton:Select()
                for _, Button in pairs(ModeButtons) do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Button.BackgroundTransparency = 0
                Button.TextTransparency = 0

                MenuTable:Close()
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Button.BackgroundTransparency = 1
                Button.TextTransparency = 0.5
            end

            Button.MouseButton1Click:Connect(function()
                ModeButton:Select()
            end)

            if KeyPicker.Mode == Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

        function KeyPicker:Display(PickerText)
            if Library.Unloaded then
                return
            end

            local X, Y = Library:GetTextBounds(
                PickerText or KeyPicker.DisplayValue,
                Picker.FontFace,
                Picker.TextSize,
                ToggleLabel.AbsoluteSize.X
            )
            Picker.Text = PickerText or KeyPicker.DisplayValue
            Picker.Size = UDim2.fromOffset(X + 9 * Library.DPIScale, Y + 4 * Library.DPIScale)
        end

        function KeyPicker:Update()
            KeyPicker:Display()

            if Info.NoUI then
                return
            end

            if KeyPicker.Mode == "Toggle" and ParentObj.Type == "Toggle" and ParentObj.Disabled then
                KeybindsToggle:SetVisibility(false)
                return
            end

            local State = KeyPicker:GetState()

            -- Sync toggle state with parent object
            if KeyPicker.SyncToggleState and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            local ShowToggle = Library.ShowToggleFrameInKeybinds and KeyPicker.Mode == "Toggle"

            if KeybindsToggle.Loaded then
                if ShowToggle then
                    KeybindsToggle:SetNormal(false)
                else
                    KeybindsToggle:SetNormal(true)
                end

                KeybindsToggle:SetText(("[%s] %s (%s)"):format(KeyPicker.DisplayValue, KeyPicker.Text, KeyPicker.Mode))
                local ShouldShow = true
                if KeyPicker.Value == "None" then
                    ShouldShow = false
                elseif Library.HideInactiveKeybinds then
                    if KeyPicker.Mode == "Always" then
                        ShouldShow = true
                    else
                        ShouldShow = State
                    end
                end
                KeybindsToggle:SetVisibility(true)
                KeybindsToggle:Display(State)
            end

            Library:UpdateKeybindFrame()
        end

        function KeyPicker:GetState()
            if KeyPicker.Mode == "Always" then
                return true
            elseif KeyPicker.Mode == "Hold" then
                local Key = KeyPicker.Value
                if Key == "None" then
                    return false
                end

                if not AreModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if SpecialKeys[Key] ~= nil then
                    return UserInputService:IsMouseButtonPressed(SpecialKeys[Key])
                        and not UserInputService:GetFocusedTextBox()
                else
                    return UserInputService:IsKeyDown(Enum.KeyCode[Key]) and not UserInputService:GetFocusedTextBox()
                end
            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:OnChanged(Func)
            KeyPicker.Changed = Func
        end

        function KeyPicker:OnClick(Func)
            KeyPicker.Clicked = Func
        end

        function KeyPicker:DoClick()
            if KeyPicker.Mode == "Press" then
                if KeyPicker.Toggled and Info.WaitForCallback == true then
                    return
                end

                KeyPicker.Toggled = true
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)

            if KeyPicker.Mode == "Press" then
                KeyPicker.Toggled = false
            end
        end

        function KeyPicker:SetValue(Data)
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]

            local IsKeyValid, UserInputType = pcall(function()
                if Key == "None" then
                    Key = nil
                    return nil
                end

                if SpecialKeys[Key] == nil then
                    return Enum.KeyCode[Key]
                end

                return SpecialKeys[Key]
            end)

            if Key == nil then
                KeyPicker.Value = "None"
            elseif IsKeyValid then
                KeyPicker.Value = Key
            else
                KeyPicker.Value = "Unknown"
            end

            KeyPicker.Modifiers =
                VerifyModifiers(if typeof(Modifiers) == "table" then Modifiers else KeyPicker.Modifiers)
            KeyPicker.DisplayValue = if GetTableSize(KeyPicker.Modifiers) > 0
                then (table.concat(KeyPicker.Modifiers, " + ") .. " + " .. KeyPicker.Value)
                else KeyPicker.Value

            if ModeButtons[Mode] then
                ModeButtons[Mode]:Select()
            end

            local NewModifiers = ConvertToInputModifiers(KeyPicker.Modifiers)
            Library:SafeCallback(KeyPicker.ChangedCallback, UserInputType, NewModifiers)
            Library:SafeCallback(KeyPicker.Changed, UserInputType, NewModifiers)

            KeyPicker:Update()
        end

        function KeyPicker:SetText(Text)
            KeybindsToggle:SetText(Text)
            KeyPicker:Update()
        end

        Picker.MouseButton1Click:Connect(function()
            if Picking then
                return
            end

            Picking = true

            Picker.Text = "..."
            Picker.Size = UDim2.fromOffset(29 * Library.DPIScale, 18 * Library.DPIScale)

            -- Wait for an non modifier key --
            local Input
            local ActiveModifiers = {}

            local GetInput = function()
                Input = UserInputService.InputBegan:Wait()
                if UserInputService:GetFocusedTextBox() then
                    return true
                end
            end

            repeat
                task.wait()

                -- Wait for any input --
                Picker.Text = "..."
                Picker.Size = UDim2.fromOffset(29 * Library.DPIScale, 18 * Library.DPIScale)

                if GetInput() then
                    Picking = false
                    KeyPicker:Update()
                    return
                end

                -- Escape --
                if Input.KeyCode == Enum.KeyCode.Escape then
                    break
                end

                -- Handle modifier keys --
                -- In Press mode, treat modifiers as normal keys
                if IsModifierInput(Input) and KeyPicker.Mode ~= "Press" then
                    local StopLoop = false

                    repeat
                        task.wait()
                        if UserInputService:IsKeyDown(Input.KeyCode) then
                            task.wait(0.075)

                            if UserInputService:IsKeyDown(Input.KeyCode) then
                                -- Add modifier to the key list --
                                if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                    ActiveModifiers[#ActiveModifiers + 1] = ModifiersInput[Input.KeyCode]
                                    KeyPicker:Display(table.concat(ActiveModifiers, " + ") .. " + ...")
                                end

                                -- Wait for another input --
                                if GetInput() then
                                    StopLoop = true
                                    break -- Invalid Input
                                end

                                -- Escape --
                                if Input.KeyCode == Enum.KeyCode.Escape then
                                    break
                                end

                                -- Stop loop if its a normal key --
                                if not IsModifierInput(Input) then
                                    break
                                end
                            else
                                if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                    break -- Modifier is meant to be used as a normal key --
                                end
                            end
                        end
                    until false

                    if StopLoop then
                        Picking = false
                        KeyPicker:Update()
                        return
                    end
                end

                break -- Input found, end loop
            until false

            local Key = "Unknown"
            if SpecialKeysInput[Input.UserInputType] ~= nil then
                Key = SpecialKeysInput[Input.UserInputType];
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                Key = Input.KeyCode == Enum.KeyCode.Escape and "None" or Input.KeyCode.Name;
            end

            ActiveModifiers = if Input.KeyCode == Enum.KeyCode.Escape or Key == "Unknown" then {} else ActiveModifiers;

            KeyPicker.Toggled = false
            KeyPicker:SetValue({ Key, KeyPicker.Mode, ActiveModifiers })

            -- RunService.RenderStepped:Wait()
            repeat
                task.wait()
            until not IsInputDown(Input) or UserInputService:GetFocusedTextBox()
            Picking = false
        end)
        Picker.MouseButton2Click:Connect(MenuTable.Toggle)

        Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
            if Library.Unloaded then
                return
            end
            
            if
                KeyPicker.Mode == "Always"
                or KeyPicker.Value == "Unknown"
                or KeyPicker.Value == "None"
                or Picking
                or UserInputService:GetFocusedTextBox()
            then
                return
            end

            local Key = KeyPicker.Value
            local HoldingModifiers = AreModifiersHeld(KeyPicker.Modifiers)
            local HoldingKey = false

            if
                Key
                and HoldingModifiers == true
                and (
                    SpecialKeysInput[Input.UserInputType] == Key
                    or (Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Key)
                )
            then
                HoldingKey = true
            end

            if KeyPicker.Mode == "Toggle" then
                if HoldingKey then
                    KeyPicker.Toggled = not KeyPicker.Toggled
                    KeyPicker:DoClick()
                end
            elseif KeyPicker.Mode == "Press" then
                if HoldingKey then
                    KeyPicker:DoClick()
                end
            end

            KeyPicker:Update()
        end))

        Library:GiveSignal(UserInputService.InputEnded:Connect(function()
            if Library.Unloaded then
                return
            end

            if
                KeyPicker.Value == "Unknown"
                or KeyPicker.Value == "None"
                or Picking
                or UserInputService:GetFocusedTextBox()
            then
                return
            end

            KeyPicker:Update()
        end))

        KeyPicker:Update()

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        KeyPicker.Default = KeyPicker.Value
        KeyPicker.DefaultModifiers = table.clone(KeyPicker.Modifiers or {})

        Options[Idx] = KeyPicker

        return self
    end

    local HueSequenceTable = {}
    for Hue = 0, 1, 0.1 do
        table.insert(HueSequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
    end
    function Funcs:AddColorPicker(Idx, Info)
        Info = Library:Validate(Info, Templates.ColorPicker)

        local ParentObj = self
        local ToggleLabel = ParentObj.TextLabel

        local ColorPicker = {
            Value = Info.Default,
            Transparency = Info.Transparency or 0,
            Title = Info.Title,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Type = "ColorPicker",
        }
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = ColorPicker.Value:ToHSV()

        local Holder = New("TextButton", {
            BackgroundColor3 = ColorPicker.Value,
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value),
            BorderSizePixel = 1,
            Size = UDim2.fromOffset(18, 18),
            Text = "",
            Parent = ToggleLabel,
        })

        local HolderTransparency = New("ImageLabel", {
            Image = ObsidianImageManager.GetAsset("TransparencyTexture"),
            ImageTransparency = (1 - ColorPicker.Transparency),
            ScaleType = Enum.ScaleType.Tile,
            Size = UDim2.fromScale(1, 1),
            TileSize = UDim2.fromOffset(9, 9),
            Parent = Holder,
        })

        --// Color Menu \\--
        local ColorMenu = Library:AddContextMenu(
            Holder,
            UDim2.fromOffset(Info.Transparency and 256 or 234, 0),
            function()
                return { 0.5, Holder.AbsoluteSize.Y + 1.5 }
            end,
            1
        )
        ColorMenu.List.Padding = UDim.new(0, 8)
        ColorPicker.ColorMenu = ColorMenu

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 6),
            PaddingLeft = UDim.new(0, 6),
            PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 6),
            Parent = ColorMenu.Menu,
        })

        if typeof(ColorPicker.Title) == "string" then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 8),
                Text = ColorPicker.Title,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = ColorMenu.Menu,
            })
        end

        local ColorHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 200),
            Parent = ColorMenu.Menu,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
            Parent = ColorHolder,
        })

        --// Sat Map
        local SatVipMap = New("ImageButton", {
            BackgroundColor3 = ColorPicker.Value,
            Image = ObsidianImageManager.GetAsset("SaturationMap"),
            Size = UDim2.fromOffset(200, 200),
            Parent = ColorHolder,
        })

        local SatVibCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "White",
            Size = UDim2.fromOffset(6, 6),
            Parent = SatVipMap,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = SatVibCursor,
        })
        New("UIStroke", {
            Color = "Dark",
            Parent = SatVibCursor,
        })

        --// Hue
        local HueSelector = New("TextButton", {
            Size = UDim2.fromOffset(16, 200),
            Text = "",
            Parent = ColorHolder,
        })
        New("UIGradient", {
            Color = ColorSequence.new(HueSequenceTable),
            Rotation = 90,
            Parent = HueSelector,
        })

        local HueCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "White",
            BorderColor3 = "Dark",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0.5, ColorPicker.Hue),
            Size = UDim2.new(1, 2, 0, 1),
            Parent = HueSelector,
        })

        --// Alpha
        local TransparencySelector, TransparencyColor, TransparencyCursor
        if Info.Transparency then
            TransparencySelector = New("ImageButton", {
                Image = ObsidianImageManager.GetAsset("TransparencyTexture"),
                ScaleType = Enum.ScaleType.Tile,
                Size = UDim2.fromOffset(16, 200),
                TileSize = UDim2.fromOffset(8, 8),
                Parent = ColorHolder,
            })

            TransparencyColor = New("Frame", {
                BackgroundColor3 = ColorPicker.Value,
                Size = UDim2.fromScale(1, 1),
                Parent = TransparencySelector,
            })
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = TransparencyColor,
            })

            TransparencyCursor = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = "White",
                BorderColor3 = "Dark",
                BorderSizePixel = 1,
                Position = UDim2.fromScale(0.5, ColorPicker.Transparency),
                Size = UDim2.new(1, 2, 0, 1),
                Parent = TransparencySelector,
            })
        end

        local InfoHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Parent = ColorMenu.Menu,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),
            Parent = InfoHolder,
        })

        local HueBox = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = false,
            Size = UDim2.fromScale(1, 1),
            Text = "#??????",
            TextSize = 14,
            Parent = InfoHolder,
        })

        local RgbBox = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = false,
            Size = UDim2.fromScale(1, 1),
            Text = "?, ?, ?",
            TextSize = 14,
            Parent = InfoHolder,
        })

        --// Context Menu \\--
        local ContextMenu = Library:AddContextMenu(Holder, UDim2.fromOffset(93, 0), function()
            return { Holder.AbsoluteSize.X + 1.5, 0.5 }
        end, 1)
        ColorPicker.ContextMenu = ContextMenu
        do
            local function CreateButton(Text, Func)
                local Button = New("TextButton", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 21),
                    Text = Text,
                    TextSize = 14,
                    Parent = ContextMenu.Menu,
                })

                Button.MouseButton1Click:Connect(function()
                    Library:SafeCallback(Func)
                    ContextMenu:Close()
                end)
            end

            CreateButton("Copy color", function()
                Library.CopiedColor = { ColorPicker.Value, ColorPicker.Transparency }
            end)

            CreateButton("Paste color", function()
                ColorPicker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
            end)

            if setclipboard then
                CreateButton("Copy Hex", function()
                    setclipboard(tostring(ColorPicker.Value:ToHex()))
                end)
                CreateButton("Copy RGB", function()
                    setclipboard(table.concat({
                        math.floor(ColorPicker.Value.R * 255),
                        math.floor(ColorPicker.Value.G * 255),
                        math.floor(ColorPicker.Value.B * 255),
                    }, ", "))
                end)
            end
        end

        --// End \\--

        function ColorPicker:SetHSVFromRGB(Color)
            ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
        end

        function ColorPicker:Display()
            if Library.Unloaded then
                return
            end

            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)

            Holder.BackgroundColor3 = ColorPicker.Value
            Holder.BorderColor3 = Library:GetDarkerColor(ColorPicker.Value)
            HolderTransparency.ImageTransparency = (1 - ColorPicker.Transparency)

            SatVipMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
            if TransparencyColor then
                TransparencyColor.BackgroundColor3 = ColorPicker.Value
            end

            SatVibCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
            HueCursor.Position = UDim2.fromScale(0.5, ColorPicker.Hue)
            if TransparencyCursor then
                TransparencyCursor.Position = UDim2.fromScale(0.5, ColorPicker.Transparency)
            end

            HueBox.Text = "#" .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({
                math.floor(ColorPicker.Value.R * 255),
                math.floor(ColorPicker.Value.G * 255),
                math.floor(ColorPicker.Value.B * 255),
            }, ", ")
        end

        function ColorPicker:Update()
            ColorPicker:Display()

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value)
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
        end

        function ColorPicker:SetValue(HSV, Transparency)
            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

            ColorPicker.Transparency = Info.Transparency and Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Update()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Info.Transparency and Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Update()
        end

        Holder.MouseButton1Click:Connect(ColorMenu.Toggle)
        Holder.MouseButton2Click:Connect(ContextMenu.Toggle)

        SatVipMap.InputBegan:Connect(function(Input: InputObject)
            while IsDragInput(Input) do
                local MinX = SatVipMap.AbsolutePosition.X
                local MaxX = MinX + SatVipMap.AbsoluteSize.X
                local LocationX = math.clamp(Mouse.X, MinX, MaxX)

                local MinY = SatVipMap.AbsolutePosition.Y
                local MaxY = MinY + SatVipMap.AbsoluteSize.Y
                local LocationY = math.clamp(Mouse.Y, MinY, MaxY)

                local OldSat = ColorPicker.Sat
                local OldVib = ColorPicker.Vib
                ColorPicker.Sat = (LocationX - MinX) / (MaxX - MinX)
                ColorPicker.Vib = 1 - ((LocationY - MinY) / (MaxY - MinY))

                if ColorPicker.Sat ~= OldSat or ColorPicker.Vib ~= OldVib then
                    ColorPicker:Update()
                end

                RunService.RenderStepped:Wait()
            end
        end)
        HueSelector.InputBegan:Connect(function(Input: InputObject)
            while IsDragInput(Input) do
                local Min = HueSelector.AbsolutePosition.Y
                local Max = Min + HueSelector.AbsoluteSize.Y
                local Location = math.clamp(Mouse.Y, Min, Max)

                local OldHue = ColorPicker.Hue
                ColorPicker.Hue = (Location - Min) / (Max - Min)

                if ColorPicker.Hue ~= OldHue then
                    ColorPicker:Update()
                end

                RunService.RenderStepped:Wait()
            end
        end)
        if TransparencySelector then
            TransparencySelector.InputBegan:Connect(function(Input: InputObject)
                while IsDragInput(Input) do
                    local Min = TransparencySelector.AbsolutePosition.Y
                    local Max = TransparencySelector.AbsolutePosition.Y + TransparencySelector.AbsoluteSize.Y
                    local Location = math.clamp(Mouse.Y, Min, Max)

                    local OldTransparency = ColorPicker.Transparency
                    ColorPicker.Transparency = (Location - Min) / (Max - Min)

                    if ColorPicker.Transparency ~= OldTransparency then
                        ColorPicker:Update()
                    end

                    RunService.RenderStepped:Wait()
                end
            end)
        end

        HueBox.FocusLost:Connect(function(Enter)
            if not Enter then
                return
            end

            local Success, Color = pcall(Color3.fromHex, HueBox.Text)
            if Success and typeof(Color) == "Color3" then
                ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
            end

            ColorPicker:Update()
        end)
        RgbBox.FocusLost:Connect(function(Enter)
            if not Enter then
                return
            end

            local R, G, B = RgbBox.Text:match("(%d+),%s*(%d+),%s*(%d+)")
            if R and G and B then
                ColorPicker:SetHSVFromRGB(Color3.fromRGB(R, G, B))
            end

            ColorPicker:Update()
        end)

        ColorPicker:Display()

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, ColorPicker)
        end

        Options[Idx] = ColorPicker

        return self
    end

    BaseAddons.__index = Funcs
    BaseAddons.__namecall = function(_, Key, ...)
        return Funcs[Key](...)
    end
end

local BaseGroupbox = {}
do
    local Funcs = {}

    function Funcs:AddDivider()
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = New("Frame", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Size = UDim2.new(1, 0, 0, 2),
            Parent = Container,
        })

        Groupbox:Resize()

        table.insert(Groupbox.Elements, {
            Holder = Holder,
            Type = "Divider",
        })
    end

    function Funcs:AddLabel(...)
        local Data = {}
        local Addons = {}

        local First = select(1, ...)
        local Second = select(2, ...)

        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = typeof(First) == "table" and First or Second

            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap or false
            Data.Size = Params.Size or 14
            Data.Visible = Params.Visible or true
            Data.Idx = typeof(Second) == "table" and First or nil
        else
            Data.Text = First or ""
            Data.DoesWrap = Second or false
            Data.Size = 14
            Data.Visible = true
            Data.Idx = select(3, ...) or nil
        end

        local Groupbox = self
        local Container = Groupbox.Container

        local Label = {
            Text = Data.Text,
            DoesWrap = Data.DoesWrap,

            Addons = Addons,

            Visible = Data.Visible,
            Type = "Label",
        }

        local TextLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = Label.Text,
            TextSize = Data.Size,
            TextWrapped = Label.DoesWrap,
            TextXAlignment = Groupbox.IsKeyTab and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            Parent = Container,
        })

        function Label:SetVisible(Visible: boolean)
            Label.Visible = Visible

            TextLabel.Visible = Label.Visible
            Groupbox:Resize()
        end

        function Label:SetText(Text: string)
            Label.Text = Text
            TextLabel.Text = Text

            if Label.DoesWrap then
                local _, Y =
                    Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
                TextLabel.Size = UDim2.new(1, 0, 0, Y + 4 * Library.DPIScale)
            end

            Groupbox:Resize()
        end

        if Label.DoesWrap then
            local _, Y =
                Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
            TextLabel.Size = UDim2.new(1, 0, 0, Y + 4 * Library.DPIScale)
        else
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 6),
                Parent = TextLabel,
            })
        end

        if Data.DoesWrap then
            local Last = TextLabel.AbsoluteSize

            TextLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if TextLabel.AbsoluteSize == Last then
                    return
                end

                local _, Y =
                    Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
                TextLabel.Size = UDim2.new(1, 0, 0, Y + 4 * Library.DPIScale)

                Last = TextLabel.AbsoluteSize
                Groupbox:Resize()
            end)
        end

        Groupbox:Resize()

        Label.TextLabel = TextLabel
        Label.Container = Container
        if not Data.DoesWrap then
            setmetatable(Label, BaseAddons)
        end

        Label.Holder = TextLabel
        table.insert(Groupbox.Elements, Label)

        if Data.Idx then
            Labels[Data.Idx] = Label
        else
            table.insert(Labels, Label)
        end

        return Label
    end

    function Funcs:AddActionList(Params)
        Params = Params or {}
        local Groupbox = self
        local Container = Groupbox.Container

        local ActionList = {
            Actions = Params.Actions or {},
            Height = Params.Height or 120,
            Visible = Params.Visible ~= false,
            Type = "ActionList",
        }

        local Frame = New("Frame", {
            BackgroundColor3 = Library.Scheme.BackgroundColor,
            Size = UDim2.new(1, 0, 0, ActionList.Height),
            Parent = Container,
        })

        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius),
            Parent = Frame,
        })

        New("UIStroke", {
            Color = Library.Scheme.OutlineColor,
            Parent = Frame,
        })

        local Scroll = New("ScrollingFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -8, 1, -8),
            Position = UDim2.new(0, 4, 0, 4),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.Scheme.AccentColor,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Parent = Frame,
        })

        local Layout = New("UIListLayout", {
            Padding = UDim.new(0, 2),
            Parent = Scroll,
        })

        local function CreateActionEntry(index, action, isKeybind)
            local text = ""
            if action.type == "equip" then
                text = index .. ". <font color=\"#7d55ff\">Equip</font>: " .. (action.tool or "?")
            elseif action.type == "unequip" then
                text = index .. ". <font color=\"#ff5555\">Unequip</font>"
            elseif action.type == "wait" then
                text = index .. ". <font color=\"#ffaa00\">Wait</font>: " .. string.format("%.2fs", action.duration or 0)
            elseif action.type == "activate" then
                text = index .. ". <font color=\"#55ffff\">Activate</font>"
            elseif action.type == "leftclick" then
                text = index .. ". <font color=\"#00ff00\">Left Click</font>"
            elseif action.type == "rightclick" then
                text = index .. ". <font color=\"#00ffaa\">Right Click</font>"
            elseif action.type == "charge" then
                text = index .. ". <font color=\"#5555ff\">Charge Mana</font>"
            elseif action.type == "stopcharge" then
                text = index .. ". <font color=\"#ff55ff\">Stop Charge</font>"
            elseif action.type == "chargeuntil" then
                text = index .. ". <font color=\"#55aaff\">Charge Until</font>: " .. (action.amount or 50)
            elseif action.type == "nostun" then
                text = index .. ". <font color=\"#ff8800\">No Stun</font>: " .. string.format("%.2fs", action.duration or 0.2)
            elseif action.type == "punch" then
                text = index .. ". <font color=\"#ffcc00\">Punch</font>"
            elseif action.type == "heavypunch" then
                text = index .. ". <font color=\"#ffaa00\">Heavy Punch</font>"
            elseif action.type == "bufferaction" then
                text = index .. ". <font color=\"#ff00ff\">Buffer Action</font>"
            elseif action.type == "waitstun" then
                text = index .. ". <font color=\"#ff5555\">Wait Stun</font>"
            elseif action.type == "loopclick" then
                text = index .. ". <font color=\"#00ffff\">Loop Click</font>: " .. string.format("%.2fs", action.duration or 1)
            elseif action.type == "keybind" then
                if isKeybind then
                    text = index .. ". <font color=\"#ffdd00\">" .. tostring(action.key or "?") .. "</font> -> " .. tostring(action.tool or "?")
                else
                    text = index .. ". <font color=\"#ffdd00\">Keybind</font>: " .. tostring(action.key or "?") .. " -> " .. tostring(action.tool or "?")
                end
            elseif action.type == "keyclick" then
                text = index .. ". <font color=\"#44ffbb\">Key Click</font>: " .. string.format("0x%02X", action.keycode or 0)
            elseif action.type == "keypress" then
                text = index .. ". <font color=\"#44ddff\">Key Press</font>: " .. string.format("0x%02X", action.keycode or 0)
            elseif action.type == "keyrelease" then
                text = index .. ". <font color=\"#44bbff\">Key Release</font>: " .. string.format("0x%02X", action.keycode or 0)
            elseif action.type == "executecode" then
                text = index .. ". <font color=\"#ff00aa\">Execute</font>: " .. (action.file or "?")
            else
                text = index .. ". " .. tostring(action.type)
            end

            return New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 16),
                Text = text,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Scroll,
            })
        end

        function ActionList:SetActions(actions)
            ActionList.Actions = actions or {}
            for _, child in ipairs(Scroll:GetChildren()) do
                if child:IsA("TextLabel") then
                    child:Destroy()
                end
            end
            if #ActionList.Actions == 0 then
                New("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 16),
                    Text = "<font color=\"#888888\">No actions</font>",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = Scroll,
                })
            else
                -- Separate regular actions from keybind actions
                local regular_actions = {}
                local keybind_actions = {}

                for _, action in ipairs(ActionList.Actions) do
                    if action.type == "keybind" then
                        table.insert(keybind_actions, action)
                    else
                        table.insert(regular_actions, action)
                    end
                end

                -- Display regular actions first
                for i, action in ipairs(regular_actions) do
                    CreateActionEntry(i, action, false)
                end

                -- Add keybinds section if any exist
                if #keybind_actions > 0 then
                    -- Add blank line
                    New("TextLabel", {
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 8),
                        Text = "",
                        TextSize = 13,
                        Parent = Scroll,
                    })

                    -- Add keybinds header
                    New("TextLabel", {
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 16),
                        Text = "<font color=\"#aaaaaa\">- Keybinds</font>",
                        TextSize = 13,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        Parent = Scroll,
                    })

                    -- Display keybind actions
                    for i, action in ipairs(keybind_actions) do
                        CreateActionEntry(i, action, true)
                    end
                end
            end
        end

        function ActionList:SetVisible(Visible)
            ActionList.Visible = Visible
            Frame.Visible = Visible
            Groupbox:Resize()
        end

        ActionList:SetActions(ActionList.Actions)

        Groupbox:Resize()
        ActionList.Frame = Frame
        ActionList.Holder = Frame  -- For search compatibility
        ActionList.Scroll = Scroll
        table.insert(Groupbox.Elements, ActionList)

        return ActionList
    end

    function Funcs:AddButton(...)
        local function GetInfo(...)
            local Info = {}

            local First = select(1, ...)
            local Second = select(2, ...)

            if typeof(First) == "table" or typeof(Second) == "table" then
                local Params = typeof(First) == "table" and First or Second

                Info.Text = Params.Text or ""
                Info.Func = Params.Func or Params.Callback or function() end
                Info.DoubleClick = Params.DoubleClick

                Info.Tooltip = Params.Tooltip
                Info.DisabledTooltip = Params.DisabledTooltip

                Info.Risky = Params.Risky or false
                Info.Disabled = Params.Disabled or false
                Info.Visible = Params.Visible or true
                Info.Idx = typeof(Second) == "table" and First or nil
            else
                Info.Text = First or ""
                Info.Func = Second or function() end
                Info.DoubleClick = false

                Info.Tooltip = nil
                Info.DisabledTooltip = nil

                Info.Risky = false
                Info.Disabled = false
                Info.Visible = true
                Info.Idx = select(3, ...) or nil
            end

            return Info
        end
        local Info = GetInfo(...)

        local Groupbox = self
        local Container = Groupbox.Container

        local Button = {
            Text = Info.Text,
            Func = Info.Func,
            DoubleClick = Info.DoubleClick,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Tween = nil,
            Type = "Button",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 21),
            Parent = Container,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 9),
            Parent = Holder,
        })

        local function CreateButton(Button)
            local Base = New("TextButton", {
                Active = not Button.Disabled,
                BackgroundColor3 = Button.Disabled and "BackgroundColor" or "MainColor",
                Size = UDim2.fromScale(1, 1),
                Text = Button.Text,
                TextSize = 14,
                TextTransparency = 0.4,
                Visible = Button.Visible,
                Parent = Holder,
            })

            local Stroke = New("UIStroke", {
                Color = "OutlineColor",
                Transparency = Button.Disabled and 0.5 or 0,
                Parent = Base,
            })

            return Base, Stroke
        end

        local function InitEvents(Button)
            Button.Base.MouseEnter:Connect(function()
                if Button.Disabled then
                    return
                end

                Button.Tween = TweenService:Create(Button.Base, Library.TweenInfo, {
                    TextTransparency = 0,
                })
                Button.Tween:Play()
            end)
            Button.Base.MouseLeave:Connect(function()
                if Button.Disabled then
                    return
                end

                Button.Tween = TweenService:Create(Button.Base, Library.TweenInfo, {
                    TextTransparency = 0.4,
                })
                Button.Tween:Play()
            end)

            Button.Base.MouseButton1Click:Connect(function()
                if Button.Disabled or Button.Locked then
                    return
                end

                if Button.DoubleClick then
                    Button.Locked = true

                    Button.Base.Text = "Are you sure?"
                    Button.Base.TextColor3 = Library.Scheme.AccentColor
                    Library.Registry[Button.Base].TextColor3 = "AccentColor"

                    local Clicked = WaitForEvent(Button.Base.MouseButton1Click, 0.5)

                    Button.Base.Text = Button.Text
                    Button.Base.TextColor3 = Button.Risky and Library.Scheme.Red or Library.Scheme.FontColor
                    Library.Registry[Button.Base].TextColor3 = Button.Risky and "Red" or "FontColor"

                    if Clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    RunService.RenderStepped:Wait() --// Mouse Button fires without waiting (i hate roblox)
                    Button.Locked = false
                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Base, Button.Stroke = CreateButton(Button)
        InitEvents(Button)

        function Button:AddButton(...)
            local Info = GetInfo(...)

            local SubButton = {
                Text = Info.Text,
                Func = Info.Func,
                DoubleClick = Info.DoubleClick,

                Tooltip = Info.Tooltip,
                DisabledTooltip = Info.DisabledTooltip,
                TooltipTable = nil,

                Risky = Info.Risky,
                Disabled = Info.Disabled,
                Visible = Info.Visible,

                Tween = nil,
                Type = "SubButton",
            }

            Button.SubButton = SubButton
            SubButton.Base, SubButton.Stroke = CreateButton(SubButton)
            InitEvents(SubButton)

            function SubButton:UpdateColors()
                if Library.Unloaded then
                    return
                end

                StopTween(SubButton.Tween)

                SubButton.Base.BackgroundColor3 = SubButton.Disabled and Library.Scheme.BackgroundColor
                    or Library.Scheme.MainColor
                SubButton.Base.TextTransparency = SubButton.Disabled and 0.8 or 0.4
                SubButton.Stroke.Transparency = SubButton.Disabled and 0.5 or 0

                Library.Registry[SubButton.Base].BackgroundColor3 = SubButton.Disabled and "BackgroundColor"
                    or "MainColor"
            end

            function SubButton:SetDisabled(Disabled: boolean)
                SubButton.Disabled = Disabled

                if SubButton.TooltipTable then
                    SubButton.TooltipTable.Disabled = SubButton.Disabled
                end

                SubButton.Base.Active = not SubButton.Disabled
                SubButton:UpdateColors()
            end

            function SubButton:SetVisible(Visible: boolean)
                SubButton.Visible = Visible

                SubButton.Base.Visible = SubButton.Visible
                Groupbox:Resize()
            end

            function SubButton:SetText(Text: string)
                SubButton.Text = Text
                SubButton.Base.Text = Text
            end

            if typeof(SubButton.Tooltip) == "string" or typeof(SubButton.DisabledTooltip) == "string" then
                SubButton.TooltipTable =
                    Library:AddTooltip(SubButton.Tooltip, SubButton.DisabledTooltip, SubButton.Base)
                SubButton.TooltipTable.Disabled = SubButton.Disabled
            end

            if SubButton.Risky then
                SubButton.Base.TextColor3 = Library.Scheme.Red
                Library.Registry[SubButton.Base].TextColor3 = "Red"
            end

            SubButton:UpdateColors()

            if Info.Idx then
                Buttons[Info.Idx] = SubButton
            else
                table.insert(Buttons, SubButton)
            end

            return SubButton
        end

        function Button:UpdateColors()
            if Library.Unloaded then
                return
            end

            StopTween(Button.Tween)

            Button.Base.BackgroundColor3 = Button.Disabled and Library.Scheme.BackgroundColor
                or Library.Scheme.MainColor
            Button.Base.TextTransparency = Button.Disabled and 0.8 or 0.4
            Button.Stroke.Transparency = Button.Disabled and 0.5 or 0

            Library.Registry[Button.Base].BackgroundColor3 = Button.Disabled and "BackgroundColor" or "MainColor"
        end

        function Button:SetDisabled(Disabled: boolean)
            Button.Disabled = Disabled

            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Button.Disabled
            end

            Button.Base.Active = not Button.Disabled
            Button:UpdateColors()
        end

        function Button:SetVisible(Visible: boolean)
            Button.Visible = Visible

            Holder.Visible = Button.Visible
            Groupbox:Resize()
        end

        function Button:SetText(Text: string)
            Button.Text = Text
            Button.Base.Text = Text
        end

        if typeof(Button.Tooltip) == "string" or typeof(Button.DisabledTooltip) == "string" then
            Button.TooltipTable = Library:AddTooltip(Button.Tooltip, Button.DisabledTooltip, Button.Base)
            Button.TooltipTable.Disabled = Button.Disabled
        end

        if Button.Risky then
            Button.Base.TextColor3 = Library.Scheme.Red
            Library.Registry[Button.Base].TextColor3 = "Red"
        end

        Button:UpdateColors()
        Groupbox:Resize()

        Button.Holder = Holder
        table.insert(Groupbox.Elements, Button)

        if Info.Idx then
            Buttons[Info.Idx] = Button
        else
            table.insert(Buttons, Button)
        end

        return Button
    end

    function Funcs:AddCheckbox(Idx, Info)
        Info = Library:Validate(Info, Templates.Toggle)

        local Groupbox = self
        local Container = Groupbox.Container

        local Toggle = {
            Text = Info.Text,
            Value = Info.Default,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,
            Addons = {},

            Type = "Toggle",
        }

        local Button = New("TextButton", {
            Active = not Toggle.Disabled,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = "",
            Visible = Toggle.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(26, 0),
            Size = UDim2.new(1, -26, 1, 0),
            Text = Toggle.Text,
            TextSize = 14,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Button,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 6),
            Parent = Label,
        })

        local Checkbox = New("Frame", {
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromScale(1, 1),
            SizeConstraint = Enum.SizeConstraint.RelativeYY,
            Parent = Button,
        })
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius / 2),
            Parent = Checkbox,
        })

        local CheckboxStroke = New("UIStroke", {
            Color = "OutlineColor",
            Parent = Checkbox,
        })

        local CheckImage = New("ImageLabel", {
            Image = CheckIcon and CheckIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = CheckIcon and CheckIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = CheckIcon and CheckIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 1,
            Position = UDim2.fromOffset(2, 2),
            Size = UDim2.new(1, -4, 1, -4),
            Parent = Checkbox,
        })

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        function Toggle:Display()
            if Library.Unloaded then
                return
            end

            CheckboxStroke.Transparency = Toggle.Disabled and 0.5 or 0

            if Toggle.Disabled then
                Label.TextTransparency = 0.8
                CheckImage.ImageTransparency = Toggle.Value and 0.8 or 1

                Checkbox.BackgroundColor3 = Library.Scheme.BackgroundColor
                Library.Registry[Checkbox].BackgroundColor3 = "BackgroundColor"

                return
            end

            TweenService:Create(Label, Library.TweenInfo, {
                TextTransparency = Toggle.Value and 0 or 0.4,
            }):Play()
            TweenService:Create(CheckImage, Library.TweenInfo, {
                ImageTransparency = Toggle.Value and 0 or 1,
            }):Play()

            Checkbox.BackgroundColor3 = Library.Scheme.MainColor
            Library.Registry[Checkbox].BackgroundColor3 = "MainColor"
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func
        end

        function Toggle:SetValue(Value)
            if Toggle.Disabled then
                return
            end

            Toggle.Value = Value
            Toggle:Display()

            for _, Addon in pairs(Toggle.Addons) do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Toggle.Value
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value)
            Library:SafeCallback(Toggle.Changed, Toggle.Value)
            Library:UpdateDependencyBoxes()
        end

        function Toggle:SetDisabled(Disabled: boolean)
            Toggle.Disabled = Disabled

            if Toggle.TooltipTable then
                Toggle.TooltipTable.Disabled = Toggle.Disabled
            end

            for _, Addon in pairs(Toggle.Addons) do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon:Update()
                end
            end

            Button.Active = not Toggle.Disabled
            Toggle:Display()
        end

        function Toggle:SetVisible(Visible: boolean)
            Toggle.Visible = Visible

            Button.Visible = Toggle.Visible
            Groupbox:Resize()
        end

        function Toggle:SetText(Text: string)
            Toggle.Text = Text
            Label.Text = Text
        end

        Button.MouseButton1Click:Connect(function()
            if Toggle.Disabled then
                return
            end

            Toggle:SetValue(not Toggle.Value)
        end)

        if typeof(Toggle.Tooltip) == "string" or typeof(Toggle.DisabledTooltip) == "string" then
            Toggle.TooltipTable = Library:AddTooltip(Toggle.Tooltip, Toggle.DisabledTooltip, Button)
            Toggle.TooltipTable.Disabled = Toggle.Disabled
        end

        if Toggle.Risky then
            Label.TextColor3 = Library.Scheme.Red
            Library.Registry[Label].TextColor3 = "Red"
        end

        Toggle:Display()
        Groupbox:Resize()

        Toggle.TextLabel = Label
        Toggle.Container = Container
        setmetatable(Toggle, BaseAddons)

        Toggle.Holder = Button
        table.insert(Groupbox.Elements, Toggle)

        Toggles[Idx] = Toggle

        return Toggle
    end

    function Funcs:AddToggle(Idx, Info)
        if Library.ForceCheckbox then
            return Funcs.AddCheckbox(self, Idx, Info)
        end

        Info = Library:Validate(Info, Templates.Toggle)

        local Groupbox = self
        local Container = Groupbox.Container

        local Toggle = {
            Text = Info.Text,
            Value = Info.Default,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,
            Addons = {},

            Type = "Toggle",
        }

        local Button = New("TextButton", {
            Active = not Toggle.Disabled,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = "",
            Visible = Toggle.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -40, 1, 0),
            Text = Toggle.Text,
            TextSize = 14,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Button,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 6),
            Parent = Label,
        })

        local Switch = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = "MainColor",
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(32, 18),
            Parent = Button,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = Switch,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 2),
            PaddingLeft = UDim.new(0, 2),
            PaddingRight = UDim.new(0, 2),
            PaddingTop = UDim.new(0, 2),
            Parent = Switch,
        })
        local SwitchStroke = New("UIStroke", {
            Color = "OutlineColor",
            Parent = Switch,
        })

        local Ball = New("Frame", {
            BackgroundColor3 = "FontColor",
            Size = UDim2.fromScale(1, 1),
            SizeConstraint = Enum.SizeConstraint.RelativeYY,
            Parent = Switch,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = Ball,
        })

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        function Toggle:Display()
            if Library.Unloaded then
                return
            end

            local Offset = Toggle.Value and 1 or 0

            Switch.BackgroundTransparency = Toggle.Disabled and 0.75 or 0
            SwitchStroke.Transparency = Toggle.Disabled and 0.75 or 0

            Switch.BackgroundColor3 = Toggle.Value and Library.Scheme.AccentColor or Library.Scheme.MainColor
            SwitchStroke.Color = Toggle.Value and Library.Scheme.AccentColor or Library.Scheme.OutlineColor

            Library.Registry[Switch].BackgroundColor3 = Toggle.Value and "AccentColor" or "MainColor"
            Library.Registry[SwitchStroke].Color = Toggle.Value and "AccentColor" or "OutlineColor"

            if Toggle.Disabled then
                Label.TextTransparency = 0.8
                Ball.AnchorPoint = Vector2.new(Offset, 0)
                Ball.Position = UDim2.fromScale(Offset, 0)

                Ball.BackgroundColor3 = Library:GetDarkerColor(Library.Scheme.FontColor)
                Library.Registry[Ball].BackgroundColor3 = function()
                    return Library:GetDarkerColor(Library.Scheme.FontColor)
                end

                return
            end

            TweenService:Create(Label, Library.TweenInfo, {
                TextTransparency = Toggle.Value and 0 or 0.4,
            }):Play()
            TweenService:Create(Ball, Library.TweenInfo, {
                AnchorPoint = Vector2.new(Offset, 0),
                Position = UDim2.fromScale(Offset, 0),
            }):Play()

            Ball.BackgroundColor3 = Library.Scheme.FontColor
            Library.Registry[Ball].BackgroundColor3 = "FontColor"
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func
        end

        function Toggle:SetValue(Value)
            if Toggle.Disabled then
                return
            end

            Toggle.Value = Value
            Toggle:Display()

            for _, Addon in pairs(Toggle.Addons) do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Toggle.Value
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value)
            Library:SafeCallback(Toggle.Changed, Toggle.Value)
            Library:UpdateDependencyBoxes()
        end

        function Toggle:SetDisabled(Disabled: boolean)
            Toggle.Disabled = Disabled

            if Toggle.TooltipTable then
                Toggle.TooltipTable.Disabled = Toggle.Disabled
            end

            for _, Addon in pairs(Toggle.Addons) do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon:Update()
                end
            end

            Button.Active = not Toggle.Disabled
            Toggle:Display()
        end

        function Toggle:SetVisible(Visible: boolean)
            Toggle.Visible = Visible

            Button.Visible = Toggle.Visible
            Groupbox:Resize()
        end

        function Toggle:SetText(Text: string)
            Toggle.Text = Text
            Label.Text = Text
        end

        Button.MouseButton1Click:Connect(function()
            if Toggle.Disabled then
                return
            end

            Toggle:SetValue(not Toggle.Value)
        end)

        if typeof(Toggle.Tooltip) == "string" or typeof(Toggle.DisabledTooltip) == "string" then
            Toggle.TooltipTable = Library:AddTooltip(Toggle.Tooltip, Toggle.DisabledTooltip, Button)
            Toggle.TooltipTable.Disabled = Toggle.Disabled
        end

        if Toggle.Risky then
            Label.TextColor3 = Library.Scheme.Red
            Library.Registry[Label].TextColor3 = "Red"
        end

        Toggle:Display()
        Groupbox:Resize()

        Toggle.TextLabel = Label
        Toggle.Container = Container
        setmetatable(Toggle, BaseAddons)

        Toggle.Holder = Button
        table.insert(Groupbox.Elements, Toggle)

        Toggles[Idx] = Toggle

        return Toggle
    end

    function Funcs:AddInput(Idx, Info)
        Info = Library:Validate(Info, Templates.Input)

        local Groupbox = self
        local Container = Groupbox.Container

        local Input = {
            Text = Info.Text,
            Value = Info.Default,
            Finished = Info.Finished,
            Numeric = Info.Numeric,
            ClearTextOnFocus = Info.ClearTextOnFocus,
            Placeholder = Info.Placeholder,
            AllowEmpty = Info.AllowEmpty,
            EmptyReset = Info.EmptyReset,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Input",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 39),
            Visible = Input.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Text = Input.Text,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        local Box = New("TextBox", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = not Input.Disabled and Input.ClearTextOnFocus,
            PlaceholderText = Input.Placeholder,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 21),
            Text = Input.Value,
            TextEditable = not Input.Disabled,
            TextScaled = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        function Input:UpdateColors()
            if Library.Unloaded then
                return
            end

            Label.TextTransparency = Input.Disabled and 0.8 or 0
            Box.TextTransparency = Input.Disabled and 0.8 or 0
        end

        function Input:OnChanged(Func)
            Input.Changed = Func
        end

        function Input:SetValue(Text)
            if not Input.AllowEmpty and Trim(Text) == "" then
                Text = Input.EmptyReset
            end

            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Input.Numeric then
                if #tostring(Text) > 0 and not tonumber(Text) then
                    Text = Input.Value
                end
            end

            Input.Value = Text
            Box.Text = Text

            if not Input.Disabled then
                Library:SafeCallback(Input.Callback, Input.Value)
                Library:SafeCallback(Input.Changed, Input.Value)
            end
        end

        function Input:SetDisabled(Disabled: boolean)
            Input.Disabled = Disabled

            if Input.TooltipTable then
                Input.TooltipTable.Disabled = Input.Disabled
            end

            Box.ClearTextOnFocus = not Input.Disabled and Input.ClearTextOnFocus
            Box.TextEditable = not Input.Disabled
            Input:UpdateColors()
        end

        function Input:SetVisible(Visible: boolean)
            Input.Visible = Visible

            Holder.Visible = Input.Visible
            Groupbox:Resize()
        end

        function Input:SetText(Text: string)
            Input.Text = Text
            Label.Text = Text
        end

        if Input.Finished then
            Box.FocusLost:Connect(function(Enter)
                if not Enter then
                    return
                end

                Input:SetValue(Box.Text)
            end)
        else
            Box:GetPropertyChangedSignal("Text"):Connect(function()
                Input:SetValue(Box.Text)
            end)
        end

        if typeof(Input.Tooltip) == "string" or typeof(Input.DisabledTooltip) == "string" then
            Input.TooltipTable = Library:AddTooltip(Input.Tooltip, Input.DisabledTooltip, Box)
            Input.TooltipTable.Disabled = Input.Disabled
        end

        Groupbox:Resize()

        Input.Holder = Holder
        table.insert(Groupbox.Elements, Input)

        Options[Idx] = Input

        return Input
    end

    function Funcs:AddSlider(Idx, Info)
        Info = Library:Validate(Info, Templates.Slider)

        local Groupbox = self
        local Container = Groupbox.Container

        local Slider = {
            Text = Info.Text,
            Value = Info.Default,
            Min = Info.Min,
            Max = Info.Max,

            Prefix = Info.Prefix,
            Suffix = Info.Suffix,
            Compact = Info.Compact,
            Rounding = Info.Rounding,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Slider",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Compact and 13 or 31),
            Visible = Slider.Visible,
            Parent = Container,
        })

        local SliderLabel
        if not Info.Compact then
            SliderLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 14),
                Text = Slider.Text,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local Bar = New("TextButton", {
            Active = not Slider.Disabled,
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 13),
            Text = "",
            Parent = Holder,
        })

        local DisplayLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            TextSize = 14,
            ZIndex = 2,
            Parent = Bar,
        })
        New("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
            Color = "Dark",
            LineJoinMode = Enum.LineJoinMode.Miter,
            Parent = DisplayLabel,
        })

        local Fill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(0.5, 1),
            Parent = Bar,

            DPIExclude = {
                Size = true,
            },
        })

        function Slider:UpdateColors()
            if Library.Unloaded then
                return
            end

            if SliderLabel then
                SliderLabel.TextTransparency = Slider.Disabled and 0.8 or 0
            end
            DisplayLabel.TextTransparency = Slider.Disabled and 0.8 or 0

            Fill.BackgroundColor3 = Slider.Disabled and Library.Scheme.OutlineColor or Library.Scheme.AccentColor
            Library.Registry[Fill].BackgroundColor3 = Slider.Disabled and "OutlineColor" or "AccentColor"
        end

        function Slider:Display()
            if Library.Unloaded then
                return
            end

            local CustomDisplayText = nil
            if Info.FormatDisplayValue then
                CustomDisplayText = Info.FormatDisplayValue(Slider, Slider.Value)
            end

            if CustomDisplayText then
                DisplayLabel.Text = tostring(CustomDisplayText)
            else
                if Info.Compact then
                    DisplayLabel.Text = string.format("%s: %s%s%s", Slider.Text, Slider.Prefix, Slider.Value, Slider.Suffix)
                elseif Info.HideMax then
                    DisplayLabel.Text = string.format("%s%s%s", Slider.Prefix, Slider.Value, Slider.Suffix)
                else
                    DisplayLabel.Text = string.format(
                        "%s%s%s/%s%s%s",
                        Slider.Prefix,
                        Slider.Value,
                        Slider.Suffix,
                        Slider.Prefix,
                        Slider.Max,
                        Slider.Suffix
                    )
                end
            end

            local X = (Slider.Value - Slider.Min) / (Slider.Max - Slider.Min)
            Fill.Size = UDim2.fromScale(X, 1)
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func
        end

        function Slider:SetMax(Value)
            assert(Value > Slider.Min, "Max value cannot be less than the current min value.")

            Slider.Value = math.clamp(Slider.Value, Slider.Min, Value)
            Slider.Max = Value
            Slider:Display()
        end

        function Slider:SetMin(Value)
            assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")

            Slider.Value = math.clamp(Slider.Value, Value, Slider.Max)
            Slider.Min = Value
            Slider:Display()
        end

        function Slider:SetValue(Str)
            if Slider.Disabled then
                return
            end

            local Num = tonumber(Str)
            if not Num then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)

            Slider.Value = Num
            Slider:Display()

            Library:SafeCallback(Slider.Callback, Slider.Value)
            Library:SafeCallback(Slider.Changed, Slider.Value)
        end

        function Slider:SetDisabled(Disabled: boolean)
            Slider.Disabled = Disabled

            if Slider.TooltipTable then
                Slider.TooltipTable.Disabled = Slider.Disabled
            end

            Bar.Active = not Slider.Disabled
            Slider:UpdateColors()
        end

        function Slider:SetVisible(Visible: boolean)
            Slider.Visible = Visible

            Holder.Visible = Slider.Visible
            Groupbox:Resize()
        end

        function Slider:SetText(Text: string)
            Slider.Text = Text
            if SliderLabel then
                SliderLabel.Text = Text
                return
            end
            Slider:Display()
        end

        function Slider:SetPrefix(Prefix: string)
            Slider.Prefix = Prefix
            Slider:Display()
        end

        function Slider:SetSuffix(Suffix: string)
            Slider.Suffix = Suffix
            Slider:Display()
        end

        Bar.InputBegan:Connect(function(Input: InputObject)
            if not IsClickInput(Input) or Slider.Disabled then
                return
            end

            for _, Side in pairs(Library.ActiveTab.Sides) do
                Side.ScrollingEnabled = false
            end

            while IsDragInput(Input) do
                local Location = Mouse.X
                local Scale = math.clamp((Location - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X, 0, 1)

                local OldValue = Slider.Value
                Slider.Value = Round(Slider.Min + ((Slider.Max - Slider.Min) * Scale), Slider.Rounding)

                Slider:Display()
                if Slider.Value ~= OldValue then
                    Library:SafeCallback(Slider.Callback, Slider.Value)
                    Library:SafeCallback(Slider.Changed, Slider.Value)
                end

                RunService.RenderStepped:Wait()
            end

            for _, Side in pairs(Library.ActiveTab.Sides) do
                Side.ScrollingEnabled = true
            end
        end)

        if typeof(Slider.Tooltip) == "string" or typeof(Slider.DisabledTooltip) == "string" then
            Slider.TooltipTable = Library:AddTooltip(Slider.Tooltip, Slider.DisabledTooltip, Bar)
            Slider.TooltipTable.Disabled = Slider.Disabled
        end

        Slider:UpdateColors()
        Slider:Display()
        Groupbox:Resize()

        Slider.Holder = Holder
        table.insert(Groupbox.Elements, Slider)

        Options[Idx] = Slider

        return Slider
    end

    function Funcs:AddDropdown(Idx, Info)
        Info = Library:Validate(Info, Templates.Dropdown)

        local Groupbox = self
        local Container = Groupbox.Container

        if Info.SpecialType == "Player" then
            Info.Values = GetPlayers(Info.ExcludeLocalPlayer)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams()
            Info.AllowNull = true
        end
        local Dropdown = {
            Text = typeof(Info.Text) == "string" and Info.Text or nil,
            Value = Info.Multi and {} or nil,
            Values = Info.Values,
            DisabledValues = Info.DisabledValues,
            Multi = Info.Multi,

            SpecialType = Info.SpecialType,
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Dropdown",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Dropdown.Text and 39 or 21),
            Visible = Dropdown.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Text = Dropdown.Text,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = not not Info.Text,
            Parent = Holder,
        })

        local Display = New("TextButton", {
            Active = not Dropdown.Disabled,
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 21),
            Text = "---",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 4),
            Parent = Display,
        })

        local ArrowImage = New("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Image = ArrowIcon and ArrowIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = ArrowIcon and ArrowIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = ArrowIcon and ArrowIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 0.5,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(16, 16),
            Parent = Display,
        })

        local SearchBox
        if Info.Searchable then
            SearchBox = New("TextBox", {
                BackgroundTransparency = 1,
                PlaceholderText = "Search...",
                Position = UDim2.fromOffset(-8, 0),
                Size = UDim2.new(1, -12, 1, 0),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = false,
                Parent = Display,
            })
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                Parent = SearchBox,
            })
        end

        local MenuTable = Library:AddContextMenu(
            Display,
            function()
                return UDim2.fromOffset(Display.AbsoluteSize.X, 0)
            end,
            function()
                return { 0.5, Display.AbsoluteSize.Y + 1.5 }
            end,
            2,
            function(Active: boolean)
                Display.TextTransparency = (Active and SearchBox) and 1 or 0
                ArrowImage.ImageTransparency = Active and 0 or 0.5
                ArrowImage.Rotation = Active and 180 or 0
                if SearchBox then
                    SearchBox.Text = ""
                    SearchBox.Visible = Active
                end
            end
        )
        Dropdown.Menu = MenuTable
        Library:UpdateDPI(MenuTable.Menu, {
            Position = false,
            Size = false,
        })

        function Dropdown:RecalculateListSize(Count)
            local Y = math.clamp(
                (Count or GetTableSize(Dropdown.Values)) * (21 * Library.DPIScale),
                0,
                Info.MaxVisibleDropdownItems * (21 * Library.DPIScale)
            )

            MenuTable:SetSize(function()
                return UDim2.fromOffset(Display.AbsoluteSize.X, Y)
            end)
        end

        function Dropdown:UpdateColors()
            if Library.Unloaded then
                return
            end

            Label.TextTransparency = Dropdown.Disabled and 0.8 or 0
            Display.TextTransparency = Dropdown.Disabled and 0.8 or 0
            ArrowImage.ImageTransparency = Dropdown.Disabled and 0.8 or MenuTable.Active and 0 or 0.5
        end

        function Dropdown:Display()
            if Library.Unloaded then
                return
            end

            local Str = ""

            if Info.Multi then
                for _, Value in pairs(Dropdown.Values) do
                    if Dropdown.Value[Value] then
                        Str = Str
                            .. (Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(Value)) or tostring(Value))
                            .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
            else
                Str = Dropdown.Value and tostring(Dropdown.Value) or ""
                if Str ~= "" and Info.FormatDisplayValue then
                    Str = tostring(Info.FormatDisplayValue(Str))
                end
            end

            if #Str > 25 then
                Str = Str:sub(1, 22) .. "..."
            end

            Display.Text = (Str == "" and "---" or Str)
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local Table = {}

                for Value, _ in pairs(Dropdown.Value) do
                    table.insert(Table, Value)
                end

                return Table
            end

            return Dropdown.Value and 1 or 0
        end

        local Buttons = {}
        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues

            for Button, _ in pairs(Buttons) do
                Button:Destroy()
            end
            table.clear(Buttons)

            local Count = 0
            for _, Value in pairs(Values) do
                if SearchBox and not tostring(Value):lower():match(SearchBox.Text:lower()) then
                    continue
                end

                Count += 1
                local IsDisabled = table.find(DisabledValues, Value)
                local Table = {}

                local Button = New("TextButton", {
                    BackgroundColor3 = "MainColor",
                    BackgroundTransparency = 1,
                    LayoutOrder = IsDisabled and 1 or 0,
                    Size = UDim2.new(1, 0, 0, 21),
                    Text = tostring(Value),
                    TextSize = 14,
                    TextTransparency = 0.5,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = MenuTable.Menu,
                })
                New("UIPadding", {
                    PaddingLeft = UDim.new(0, 7),
                    PaddingRight = UDim.new(0, 7),
                    Parent = Button,
                })

                local Selected
                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    Button.BackgroundTransparency = Selected and 0 or 1
                    Button.TextTransparency = IsDisabled and 0.8 or Selected and 0 or 0.5
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function()
                        local Try = not Selected

                        if not (Dropdown:GetActiveValues() == 1 and not Try and not Info.AllowNull) then
                            Selected = Try
                            if Info.Multi then
                                Dropdown.Value[Value] = Selected and true or nil
                            else
                                Dropdown.Value = Selected and Value or nil
                            end

                            for _, OtherButton in pairs(Buttons) do
                                OtherButton:UpdateButton()
                            end
                        end

                        Table:UpdateButton()
                        Dropdown:Display()

                        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
                        Library:UpdateDependencyBoxes()
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                Buttons[Button] = Table
            end

            Dropdown:RecalculateListSize(Count)
        end

        function Dropdown:SetValue(Value)
            if Info.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= 'boolean' then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:Display()
            for _, Button in pairs(Buttons) do
                Button:UpdateButton()
            end

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
                Library:UpdateDependencyBoxes()
            end
        end

        function Dropdown:SetValues(Values)
            Dropdown.Values = Values
            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(Values)
            if typeof(Values) == "table" then
                for _, val in pairs(Values) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(Values) == "string" then
                table.insert(Dropdown.Values, Values)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(DisabledValues)
            Dropdown.DisabledValues = DisabledValues
            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabled(Disabled: boolean)
            Dropdown.Disabled = Disabled

            if Dropdown.TooltipTable then
                Dropdown.TooltipTable.Disabled = Dropdown.Disabled
            end

            MenuTable:Close()
            Display.Active = not Dropdown.Disabled
            Dropdown:UpdateColors()
        end

        function Dropdown:SetVisible(Visible: boolean)
            Dropdown.Visible = Visible

            Holder.Visible = Dropdown.Visible
            Groupbox:Resize()
        end

        function Dropdown:SetText(Text: string)
            Dropdown.Text = Text
            Holder.Size = UDim2.new(1, 0, 0, (Text and 39 or 21) * Library.DPIScale)

            Label.Text = Text and Text or ""
            Label.Visible = not not Text
        end

        Display.MouseButton1Click:Connect(function()
            if Dropdown.Disabled then
                return
            end

            MenuTable:Toggle()
        end)


        local Defaults = {}
        if typeof(Info.Default) == "string" then
            local Index = table.find(Dropdown.Values, Info.Default)
            if Index then
                table.insert(Defaults, Index)
            end
        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local Index = table.find(Dropdown.Values, Value)
                if Index then
                    table.insert(Defaults, Index)
                end
            end
        elseif Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end
        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if not Info.Multi then
                    break
                end
            end
        end

        if typeof(Dropdown.Tooltip) == "string" or typeof(Dropdown.DisabledTooltip) == "string" then
            Dropdown.TooltipTable = Library:AddTooltip(Dropdown.Tooltip, Dropdown.DisabledTooltip, Display)
            Dropdown.TooltipTable.Disabled = Dropdown.Disabled
        end

        Dropdown:UpdateColors()
        Dropdown:Display()
        Dropdown:BuildDropdownList()
        Groupbox:Resize()

        Dropdown.Holder = Holder
        table.insert(Groupbox.Elements, Dropdown)

        Options[Idx] = Dropdown

        return Dropdown
    end

    function Funcs:AddViewport(Idx, Info)
        Info = Library:Validate(Info, Templates.Viewport)

        local Groupbox = self
        local Container = Groupbox.Container

        local Dragging, Pinching = false, false
        local LastMousePos, LastPinchDist = nil, 0

        local ViewportObject = Info.Object
        if Info.Clone and typeof(Info.Object) == "Instance" then
            if Info.Object.Archivable then
                ViewportObject = ViewportObject:Clone()
            else
                Info.Object.Archivable = true
                ViewportObject = ViewportObject:Clone()
                Info.Object.Archivable = false
            end
        end

        local Viewport = {
            Object = ViewportObject,
            Camera = if not Info.Camera then Instance.new("Camera") else Info.Camera,
            Interactive = Info.Interactive,
            AutoFocus = Info.AutoFocus,
            Visible = Info.Visible,
            Type = "Viewport",
        }

        assert(
            typeof(Viewport.Object) == "Instance" and (Viewport.Object:IsA("BasePart") or Viewport.Object:IsA("Model")),
            "Instance must be a BasePart or Model."
        )

        assert(
            typeof(Viewport.Camera) == "Instance" and Viewport.Camera:IsA("Camera"),
            "Camera must be a valid Camera instance."
        )

        local function GetModelSize(model)
            if model:IsA("BasePart") then
                return model.Size
            end

            return select(2, model:GetBoundingBox())
        end

        local function FocusCamera()
            local ModelSize = GetModelSize(Viewport.Object)
            local MaxExtent = math.max(ModelSize.X, ModelSize.Y, ModelSize.Z)
            local CameraDistance = MaxExtent * 2
            local ModelPosition = Viewport.Object:GetPivot().Position

            Viewport.Camera.CFrame =
                CFrame.new(ModelPosition + Vector3.new(0, MaxExtent / 2, CameraDistance), ModelPosition)
        end

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Viewport.Visible,
            Parent = Container,
        })

        local Box = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ViewportFrame = New("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
            CurrentCamera = Viewport.Camera,
            Active = Viewport.Interactive,
        })

        ViewportFrame.MouseEnter:Connect(function()
            if not Viewport.Interactive then
                return
            end

            for _, Side in pairs(Groupbox.Tab.Sides) do
                Side.ScrollingEnabled = false
            end
        end)

        ViewportFrame.MouseLeave:Connect(function()
            if not Viewport.Interactive then
                return
            end

            for _, Side in pairs(Groupbox.Tab.Sides) do
                Side.ScrollingEnabled = true
            end
        end)

        ViewportFrame.InputBegan:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = true
                LastMousePos = input.Position
            elseif input.UserInputType == Enum.UserInputType.Touch and not Pinching then
                Dragging = true
                LastMousePos = input.Position
            end
        end)

        Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = false
            elseif input.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end))

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
            if not Viewport.Interactive or not Dragging or Pinching then
                return
            end

            if
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            then
                local MouseDelta = input.Position - LastMousePos
                LastMousePos = input.Position

                local Position = Viewport.Object:GetPivot().Position
                local Camera = Viewport.Camera

                local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), -MouseDelta.X * 0.01)
                Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Camera.CFrame

                local RotationX = CFrame.fromAxisAngle(Camera.CFrame.RightVector, -MouseDelta.Y * 0.01)
                local PitchedCFrame = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Camera.CFrame

                if PitchedCFrame.UpVector.Y > 0.1 then
                    Camera.CFrame = PitchedCFrame
                end
            end
        end))

        ViewportFrame.InputChanged:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local ZoomAmount = input.Position.Z * 2
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * ZoomAmount
            end
        end)

        Library:GiveSignal(UserInputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
            if not Viewport.Interactive or not Library:MouseIsOverFrame(ViewportFrame, touchPositions[1]) then
                return
            end

            if state == Enum.UserInputState.Begin then
                Pinching = true
                Dragging = false
                LastPinchDist = (touchPositions[1] - touchPositions[2]).Magnitude
            elseif state == Enum.UserInputState.Change then
                local currentDist = (touchPositions[1] - touchPositions[2]).Magnitude
                local delta = (currentDist - LastPinchDist) * 0.1
                LastPinchDist = currentDist
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * delta
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                Pinching = false
            end
        end))

        Viewport.Object.Parent = ViewportFrame
        if Viewport.AutoFocus then
            FocusCamera()
        end

        function Viewport:SetObject(Object: Instance, Clone: boolean?)
            assert(Object, "Object cannot be nil.")

            if Clone then
                Object = Object:Clone()
            end

            if Viewport.Object then
                Viewport.Object:Destroy()
            end

            Viewport.Object = Object
            Viewport.Object.Parent = ViewportFrame

            Groupbox:Resize()
        end

        function Viewport:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Viewport:Focus()
            if not Viewport.Object then
                return
            end

            FocusCamera()
        end

        function Viewport:SetCamera(Camera: Instance)
            assert(
                Camera and typeof(Camera) == "Instance" and Camera:IsA("Camera"),
                "Camera must be a valid Camera instance."
            )

            Viewport.Camera = Camera
            ViewportFrame.CurrentCamera = Camera
        end

        function Viewport:SetInteractive(Interactive: boolean)
            Viewport.Interactive = Interactive
            ViewportFrame.Active = Interactive
        end

        function Viewport:SetVisible(Visible: boolean)
            Viewport.Visible = Visible

            Holder.Visible = Viewport.Visible
            Groupbox:Resize()
        end

        Groupbox:Resize()

        Viewport.Holder = Holder
        table.insert(Groupbox.Elements, Viewport)

        Options[Idx] = Viewport

        return Viewport
    end

    function Funcs:AddImage(Idx, Info)
        Info = Library:Validate(Info, Templates.Image)

        local Groupbox = self
        local Container = Groupbox.Container

        local Image = {
            Image = Info.Image,
            Color = Info.Color,
            RectOffset = Info.RectOffset,
            RectSize = Info.RectSize,
            Height = Info.Height,
            ScaleType = Info.ScaleType,
            Transparency = Info.Transparency,

            Visible = Info.Visible,
            Type = "Image",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Image.Visible,
            Parent = Container,
        })

        local Box = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ImageProperties = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = Image.Image,
            ImageTransparency = Image.Transparency,
            ImageColor3 = Image.Color,
            ImageRectOffset = Image.RectOffset,
            ImageRectSize = Image.RectSize,
            ScaleType = Image.ScaleType,
            Parent = Box,
        }

        local Icon = Library:GetCustomIcon(ImageProperties.Image)
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        ImageProperties.Image = Icon.Url
        ImageProperties.ImageRectOffset = Icon.ImageRectOffset
        ImageProperties.ImageRectSize = Icon.ImageRectSize

        local ImageLabel = New("ImageLabel", ImageProperties)

        function Image:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Image.Height = Height
            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Image:SetImage(NewImage: string)
            assert(typeof(NewImage) == "string", "Image must be a string.")

            local Icon = Library:GetCustomIcon(NewImage)
            assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

            NewImage = Icon.Url
            Image.RectOffset = Icon.ImageRectOffset
            Image.RectSize = Icon.ImageRectSize

            ImageLabel.Image = NewImage
            Image.Image = NewImage
        end

        function Image:SetColor(Color: Color3)
            assert(typeof(Color) == "Color3", "Color must be a Color3 value.")

            ImageLabel.ImageColor3 = Color
            Image.Color = Color
        end

        function Image:SetRectOffset(RectOffset: Vector2)
            assert(typeof(RectOffset) == "Vector2", "RectOffset must be a Vector2 value.")

            ImageLabel.ImageRectOffset = RectOffset
            Image.RectOffset = RectOffset
        end

        function Image:SetRectSize(RectSize: Vector2)
            assert(typeof(RectSize) == "Vector2", "RectSize must be a Vector2 value.")

            ImageLabel.ImageRectSize = RectSize
            Image.RectSize = RectSize
        end

        function Image:SetScaleType(ScaleType: Enum.ScaleType)
            assert(
                typeof(ScaleType) == "EnumItem" and ScaleType:IsA("ScaleType"),
                "ScaleType must be a valid Enum.ScaleType."
            )

            ImageLabel.ScaleType = ScaleType
            Image.ScaleType = ScaleType
        end

        function Image:SetTransparency(Transparency: number)
            assert(typeof(Transparency) == "number", "Transparency must be a number between 0 and 1.")
            assert(Transparency >= 0 and Transparency <= 1, "Transparency must be between 0 and 1.")

            ImageLabel.ImageTransparency = Transparency
            Image.Transparency = Transparency
        end

        function Image:SetVisible(Visible: boolean)
            Image.Visible = Visible

            Holder.Visible = Image.Visible
            Groupbox:Resize()
        end

        Groupbox:Resize()

        Image.Holder = Holder
        table.insert(Groupbox.Elements, Image)

        Options[Idx] = Image

        return Image
    end

    function Funcs:AddDependencyBox()
        local Groupbox = self
        local Container = Groupbox.Container

        local DepboxContainer
        local DepboxList

        do
            DepboxContainer = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })

            DepboxList = New("UIListLayout", {
                Padding = UDim.new(0, 8),
                Parent = DepboxContainer,
            })
        end

        local Depbox = {
            Visible = false,
            Dependencies = {},

            Holder = DepboxContainer,
            Container = DepboxContainer,

            Elements = {},
            DependencyBoxes = {},
        }

        function Depbox:Resize()
            DepboxContainer.Size = UDim2.new(1, 0, 0, DepboxList.AbsoluteContentSize.Y * Library.DPIScale)
            Groupbox:Resize()
        end

        function Depbox:Update(CancelSearch)
            for _, Dependency in pairs(Depbox.Dependencies) do
                local Element = Dependency[1]
                local Value = Dependency[2]

                if Element.Type == "Toggle" and Element.Value ~= Value then
                    DepboxContainer.Visible = false
                    Depbox.Visible = false
                    return
                elseif Element.Type == "Dropdown" then
                    if typeof(Element.Value) == "table" then
                        if not Element.Value[Value] then
                            DepboxContainer.Visible = false
                            Depbox.Visible = false
                            return
                        end
                    else
                        if Element.Value ~= Value then
                            DepboxContainer.Visible = false
                            Depbox.Visible = false
                            return
                        end
                    end
                end
            end

            Depbox.Visible = true
            DepboxContainer.Visible = true
            if not Library.Searching then
                Depbox:Resize()
            elseif not CancelSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in pairs(Dependencies) do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            Depbox.Dependencies = Dependencies
            Depbox:Update()
        end

        DepboxContainer:GetPropertyChangedSignal("Visible"):Connect(function()
            Depbox:Resize()
        end)

        setmetatable(Depbox, BaseGroupbox)

        table.insert(Groupbox.DependencyBoxes, Depbox)
        table.insert(Library.DependencyBoxes, Depbox)

        return Depbox
    end

    function Funcs:AddDependencyGroupbox()
        local Groupbox = self
        local Tab = Groupbox.Tab
        local BoxHolder = Groupbox.BoxHolder

        local Background = Library:MakeOutline(BoxHolder, Library.CornerRadius)
        Background.Size = UDim2.fromScale(1, 0)
        Background.Visible = false
        Library:UpdateDPI(Background, {
            Size = false,
        })

        local DepGroupboxContainer
        local DepGroupboxList

        do
            DepGroupboxContainer = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                Position = UDim2.fromOffset(2, 2),
                Size = UDim2.new(1, -4, 1, -4),
                Parent = Background,
            })
            New("UICorner", {
                CornerRadius = UDim.new(0, Library.CornerRadius - 1),
                Parent = DepGroupboxContainer,
            })

            DepGroupboxList = New("UIListLayout", {
                Padding = UDim.new(0, 8),
                Parent = DepGroupboxContainer,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 7),
                PaddingLeft = UDim.new(0, 7),
                PaddingRight = UDim.new(0, 7),
                PaddingTop = UDim.new(0, 7),
                Parent = DepGroupboxContainer,
            })
        end

        local DepGroupbox = {
            Visible = false,
            Dependencies = {},

            BoxHolder = BoxHolder,
            Holder = Background,
            Container = DepGroupboxContainer,

            Tab = Tab,
            Elements = {},
            DependencyBoxes = {},
        }

        function DepGroupbox:Resize()
            Background.Size = UDim2.new(1, 0, 0, DepGroupboxList.AbsoluteContentSize.Y + 18 * Library.DPIScale)
        end

        -- Auto-resize when content changes
        DepGroupboxList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if not DepGroupbox.Visible then
                return
            end
            DepGroupbox:Resize()
        end)

        function DepGroupbox:Update(CancelSearch)
            for _, Dependency in pairs(DepGroupbox.Dependencies) do
                local Element = Dependency[1]
                local Value = Dependency[2]

                if Element.Type == "Toggle" and Element.Value ~= Value then
                    Background.Visible = false
                    DepGroupbox.Visible = false
                    return
                elseif Element.Type == "Dropdown" then
                    if typeof(Element.Value) == "table" then
                        if not Element.Value[Value] then
                            Background.Visible = false
                            DepGroupbox.Visible = false
                            return
                        end
                    else
                        if Element.Value ~= Value then
                            Background.Visible = false
                            DepGroupbox.Visible = false
                            return
                        end
                    end
                end
            end

            DepGroupbox.Visible = true
            Background.Visible = true
            if not Library.Searching then
                task.defer(function()
                    DepGroupbox:Resize()
                end)
            elseif not CancelSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function DepGroupbox:SetupDependencies(Dependencies)
            for _, Dependency in pairs(Dependencies) do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            DepGroupbox.Dependencies = Dependencies
            DepGroupbox:Update()
        end

        setmetatable(DepGroupbox, BaseGroupbox)

        table.insert(Tab.DependencyGroupboxes, DepGroupbox)
        table.insert(Library.DependencyBoxes, DepGroupbox)

        return DepGroupbox
    end

    BaseGroupbox.__index = Funcs
    BaseGroupbox.__namecall = function(_, Key, ...)
        return Funcs[Key](...)
    end
end

function Library:SetFont(FontFace)
    if typeof(FontFace) == "EnumItem" then
        FontFace = Font.fromEnum(FontFace)
    end

    Library.Scheme.Font = FontFace
    Library:UpdateColorsUsingRegistry()
end

function Library:SetNotifySide(Side: string)
    Library.NotifySide = Side

    if Side:lower() == "left" then
        NotificationArea.AnchorPoint = Vector2.new(0, 0)
        NotificationArea.Position = UDim2.fromOffset(6, 6)
        NotificationList.HorizontalAlignment = Enum.HorizontalAlignment.Left
    else
        NotificationArea.AnchorPoint = Vector2.new(1, 0)
        NotificationArea.Position = UDim2.new(1, -6, 0, 6)
        NotificationList.HorizontalAlignment = Enum.HorizontalAlignment.Right
    end
end

function Library:Notify(...)
    if shared and shared.cheat_client and shared.cheat_client.config and shared.cheat_client.config.notifications == false then
        return
    end
    if getgenv and getgenv().Toggles and getgenv().Toggles.notifications and getgenv().Toggles.notifications.Value == false then
        return
    end

    local Data = {}
    local Info = select(1, ...)

    if typeof(Info) == "table" then
        Data.Title = tostring(Info.Title)
        Data.Description = tostring(Info.Description)
        Data.Time = Info.Time or 5
        Data.SoundId = Info.SoundId
        Data.Steps = Info.Steps
        Data.Persist = Info.Persist
    else
        Data.Description = tostring(Info)
        Data.Time = select(2, ...) or 5
        Data.SoundId = select(3, ...)
    end
    Data.Destroyed = false

    local DeletedInstance = false
    local DeleteConnection = nil
    if typeof(Data.Time) == "Instance" then
        DeleteConnection = Data.Time.Destroying:Connect(function()
            DeletedInstance = true

            DeleteConnection:Disconnect()
            DeleteConnection = nil
        end)
    end

    local FakeBackground = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = false,
        Parent = NotificationArea,

        DPIExclude = {
            Size = true,
        },
    })

    local Background = Library:MakeOutline(FakeBackground, Library.CornerRadius, 5)
    Background.AutomaticSize = Enum.AutomaticSize.Y
    Background.Position = Library.NotifySide:lower() == "left" and UDim2.new(-1, -6, 0, -2) or UDim2.new(1, 6, 0, -2)
    Background.Size = UDim2.fromScale(1, 0)
    Library:UpdateDPI(Background, {
        Position = false,
        Size = false,
    })

    local Holder = New("Frame", {
        BackgroundColor3 = "MainColor",
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.new(1, -4, 1, -4),
        Parent = Background,
    })
    New("UICorner", {
        CornerRadius = UDim.new(0, Library.CornerRadius - 1),
        Parent = Holder,
    })
    New("UIListLayout", {
        Padding = UDim.new(0, 4),
        Parent = Holder,
    })
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        Parent = Holder,
    })

    local Title
    local Desc
    local TitleX = 0
    local DescX = 0

    local TimerFill

    if Data.Title then
        Title = New("TextLabel", {
            BackgroundTransparency = 1,
            Text = Data.Title,
            TextSize = 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Parent = Holder,

            DPIExclude = {
                Size = true,
            },
        })
    end

    if Data.Description then
        Desc = New("TextLabel", {
            BackgroundTransparency = 1,
            Text = Data.Description,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Parent = Holder,

            DPIExclude = {
                Size = true,
            },
        })
    end

    function Data:Resize()
        if Title then
            local X, Y = Library:GetTextBounds(
                Title.Text,
                Title.FontFace,
                Title.TextSize,
                NotificationArea.AbsoluteSize.X - (24 * Library.DPIScale)
            )
            Title.Size = UDim2.fromOffset(math.ceil(X), Y)
            TitleX = X
        end

        if Desc then
            local X, Y = Library:GetTextBounds(
                Desc.Text,
                Desc.FontFace,
                Desc.TextSize,
                NotificationArea.AbsoluteSize.X - (24 * Library.DPIScale)
            )
            Desc.Size = UDim2.fromOffset(math.ceil(X), Y)
            DescX = X
        end

        FakeBackground.Size = UDim2.fromOffset((TitleX > DescX and TitleX or DescX) + (24 * Library.DPIScale), 0)
    end

    function Data:ChangeTitle(NewText)
        if Title then
            Data.Title = tostring(NewText)
            Title.Text = Data.Title
            Data:Resize()
        end
    end

    function Data:ChangeDescription(NewText)
        if Desc then
            Data.Description = tostring(NewText)
            Desc.Text = Data.Description
            Data:Resize()
        end
    end

    function Data:ChangeStep(NewStep)
        if TimerFill and Data.Steps then
            NewStep = math.clamp(NewStep or 0, 0, Data.Steps)
            TimerFill.Size = UDim2.fromScale(NewStep / Data.Steps, 1)
        end
    end

    function Data:Destroy()
        Data.Destroyed = true
        if DeleteConnection then
            DeleteConnection:Disconnect()
        end

        TweenService
            :Create(Background, Library.NotifyTweenInfo, {
                Position = Library.NotifySide:lower() == "left" and UDim2.new(-1, -6, 0, -2) or UDim2.new(1, 6, 0, -2),
            })
            :Play()
        task.delay(Library.NotifyTweenInfo.Time, function()
            Library.Notifications[FakeBackground] = nil
            FakeBackground:Destroy()
        end)
    end

    Data:Resize()

    local TimerHolder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 7),
        Visible = (Data.Persist ~= true and typeof(Data.Time) ~= "Instance") or typeof(Data.Steps) == "number",
        Parent = Holder,
    })
    local TimerBar = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        BorderColor3 = "OutlineColor",
        BorderSizePixel = 1,
        Position = UDim2.fromOffset(0, 3),
        Size = UDim2.new(1, 0, 0, 2),
        Parent = TimerHolder,
    })
    TimerFill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(1, 1),
        Parent = TimerBar,
    })

    if typeof(Data.Time) == "Instance" then
        TimerFill.Size = UDim2.fromScale(0, 1)
    end
    if Data.SoundId then
        local SoundId = Data.SoundId
        if typeof(SoundId) == "number" then
            SoundId = string.format("rbxassetid://%d", SoundId)
        end

        New("Sound", {
            SoundId = SoundId,
            Volume = 3,
            PlayOnRemove = true,
            Parent = SoundService,
        }):Destroy()
    end

    Library.Notifications[FakeBackground] = Data

    FakeBackground.Visible = true
    TweenService:Create(Background, Library.NotifyTweenInfo, {
        Position = UDim2.fromOffset(-2, -2),
    }):Play()

    task.delay(Library.NotifyTweenInfo.Time, function()
        if Data.Persist then
            return
        elseif typeof(Data.Time) == "Instance" then
            repeat
                task.wait()
            until DeletedInstance or Data.Destroyed
        else
            local tweenTime = tonumber(Data.Time) or 5 -- Default to 5 seconds if invalid
            TweenService
                :Create(TimerFill, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
                    Size = UDim2.fromScale(0, 1),
                })
                :Play()
            task.wait(tweenTime)
        end

        if not Data.Destroyed then
            Data:Destroy()
        end
    end)

    return Data
end

function Library:CreateWindow(WindowInfo)
    WindowInfo = Library:Validate(WindowInfo, Templates.Window)
    local ViewportSize: Vector2 = workspace.CurrentCamera.ViewportSize
    if RunService:IsStudio() and ViewportSize.X <= 5 and ViewportSize.Y <= 5 then
        repeat
            ViewportSize = workspace.CurrentCamera.ViewportSize
            task.wait()
        until ViewportSize.X > 5 and ViewportSize.Y > 5
    end

    local MaxX = ViewportSize.X - 64
    local MaxY = ViewportSize.Y - 64

    Library.MinSize = Vector2.new(math.min(Library.MinSize.X, MaxX), math.min(Library.MinSize.Y, MaxY))
    WindowInfo.Size = UDim2.fromOffset(
        math.clamp(WindowInfo.Size.X.Offset, Library.MinSize.X, MaxX),
        math.clamp(WindowInfo.Size.Y.Offset, Library.MinSize.Y, MaxY)
    )
    if typeof(WindowInfo.Font) == "EnumItem" then
        WindowInfo.Font = Font.fromEnum(WindowInfo.Font)
    end

    Library.CornerRadius = WindowInfo.CornerRadius
    Library:SetNotifySide(WindowInfo.NotifySide)
    Library.ShowCustomCursor = WindowInfo.ShowCustomCursor
    Library.Scheme.Font = WindowInfo.Font
    Library.ToggleKeybind = WindowInfo.ToggleKeybind

    local IsDefaultSearchbarSize = WindowInfo.SearchbarSize == UDim2.fromScale(1, 1)
    local MainFrame
    local SearchBox
    local CurrentTabInfo
    local CurrentTabLabel
    local CurrentTabDescription
    local ResizeButton
    local Tabs
    local Container
    do
        Library.KeybindFrame, Library.KeybindContainer = Library:AddDraggableMenu("Keybinds")
        Library.KeybindFrame.AnchorPoint = Vector2.new(0, 0.5)
        Library.KeybindFrame.Position = UDim2.new(0, 6, 0.5, 0)
        Library.KeybindFrame.Visible = false
        Library:UpdateDPI(Library.KeybindFrame, {
            Position = false,
            Size = false,
        })

        Library.StatusFrame, Library.StatusContainer = Library:AddDraggableMenu("Status Effects")
        Library.StatusFrame.AnchorPoint = Vector2.new(0, 0)
        Library.StatusFrame.Position = UDim2.new(0, 6, 0, 46)
        Library.StatusFrame.Visible = false
        Library:UpdateDPI(Library.StatusFrame, {
            Position = false,
            Size = false,
        })

        MainFrame = New("TextButton", {
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, -1)
            end,
            Name = "Main",
            Position = WindowInfo.Position,
            Size = WindowInfo.Size,
            Text = "",
            Visible = false,
            Parent = ScreenGui,

            DPIExclude = {
                Position = true,
            },
        })
        New("UICorner", {
            CornerRadius = UDim.new(0, WindowInfo.CornerRadius - 1),
            Parent = MainFrame,
        })
        do
           local Lines = {
				{
					Position = UDim2.fromOffset(0, 48),
					Size = UDim2.new(1, 0, 0, 1),
				},
				{
					Position = UDim2.fromScale(0.3, 0.08),
					Size = UDim2.new(0, 1, 0.95, -21),
				},
				{
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, 0, 1, -20),
					Size = UDim2.new(1, 0, 0, 1),
				},
			}
			for _, Info in pairs(Lines) do
				Library:MakeLine(MainFrame, Info)
			end
			Library:MakeOutline(MainFrame, WindowInfo.CornerRadius, 0)
        end

        if WindowInfo.BackgroundImage then
            New("ImageLabel", {
                Image = WindowInfo.BackgroundImage,
                Position = UDim2.fromScale(0, 0),
                Size = UDim2.fromScale(1, 1),
                ScaleType = Enum.ScaleType.Stretch,
                ZIndex = 999,
                BackgroundTransparency = 1,
                ImageTransparency = 0.75,
                Parent = MainFrame,
            })
        end

        if WindowInfo.Center then
            MainFrame.Position = UDim2.new(0.5, -MainFrame.Size.X.Offset / 2, 0.5, -MainFrame.Size.Y.Offset / 2)
        end

        --// Top Bar \\-
        local TopBar = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 48),
            Parent = MainFrame,
        })
        Library:MakeDraggable(MainFrame, TopBar, false, true)

        --// Title
        local TitleHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0.3, -8, 1, 0),
            Parent = TopBar,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = TitleHolder,
        })
        New("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            Parent = TitleHolder,
        })

        if WindowInfo.Icon then
            New("ImageLabel", {
                Image = if tonumber(WindowInfo.Icon) then string.format("rbxassetid://%d", WindowInfo.Icon) else WindowInfo.Icon,
                Size = WindowInfo.IconSize,
                Parent = TitleHolder,
            })
        end


		local X = Library:GetTextBounds(
			WindowInfo.Title,
			Library.Scheme.Font,
			20,
			TitleHolder.AbsoluteSize.X - (WindowInfo.Icon and WindowInfo.IconSize.X.Offset + 6 or 0) - 12
		)
        New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0, X, 1, 0),
            Text = WindowInfo.Title,
            TextSize = 20,
            Parent = TitleHolder,
        })

        --// Top Right Bar
        local RightWrapper = New("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0.3, 0, 0.5, 0),
            Size = UDim2.new(0.7, -49, 1, -16),
            Parent = TopBar,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            Parent = RightWrapper,
        })

        CurrentTabInfo = New("Frame", {
            Size = UDim2.fromScale(WindowInfo.DisableSearch and 1 or 0.5, 1),
            Visible = false,
            BackgroundTransparency = 1,
            Parent = RightWrapper,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Parent = CurrentTabInfo,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 8),
            Parent = CurrentTabInfo,
        })

        CurrentTabLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = CurrentTabInfo,
        })

        CurrentTabDescription = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            TextWrapped = true,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTransparency = 0.5,
            Parent = CurrentTabInfo,
        })

        SearchBox = New("TextBox", {
            BackgroundColor3 = "MainColor",
            PlaceholderText = "Search",
            Size = WindowInfo.SearchbarSize,
            TextScaled = true,
            Visible = not (WindowInfo.DisableSearch or false),
            Parent = RightWrapper,
        })
        New("UICorner", {
            CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
            Parent = SearchBox,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 8),
            Parent = SearchBox,
        })
        New("UIStroke", {
            Color = "OutlineColor",
            Parent = SearchBox,
        })

        local SearchIcon = Library:GetIcon("search")
        if SearchIcon then
            New("ImageLabel", {
                Image = SearchIcon.Url,
                ImageColor3 = "FontColor",
                ImageRectOffset = SearchIcon.ImageRectOffset,
                ImageRectSize = SearchIcon.ImageRectSize,
                ImageTransparency = 0.5,
                Size = UDim2.fromScale(1, 1),
                SizeConstraint = Enum.SizeConstraint.RelativeYY,
                Parent = SearchBox,
            })
        end



        local MoveIcon = Library:GetIcon("move")
        if MoveIcon then
            New("ImageLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                Image = MoveIcon.Url,
                ImageColor3 = "OutlineColor",
                ImageRectOffset = MoveIcon.ImageRectOffset,
                ImageRectSize = MoveIcon.ImageRectSize,
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                SizeConstraint = Enum.SizeConstraint.RelativeYY,
                Parent = TopBar,
            })
        end

        --// Bottom Bar \\--
        local BottomBar = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 4)
            end,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 20),
            Parent = MainFrame,
        })
        do
            local Cover = Library:MakeCover(BottomBar, "Top")
            Library:AddToRegistry(Cover, {
                BackgroundColor3 = function()
                    return Library:GetBetterColor(Library.Scheme.BackgroundColor, 4)
                end,
            })
        end
        New("UICorner", {
            CornerRadius = UDim.new(0, WindowInfo.CornerRadius - 1),
            Parent = BottomBar,
        })

        --// Footer
        New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = WindowInfo.Footer,
            TextSize = 14,
            TextTransparency = 0.5,
            Parent = BottomBar,
        })

        --// Resize Button
        if WindowInfo.Resizable then
            ResizeButton = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromScale(1, 1),
                SizeConstraint = Enum.SizeConstraint.RelativeYY,
                Text = "",
                Parent = BottomBar,
            })

            Library:MakeResizable(MainFrame, ResizeButton, function()
                for _, Tab in pairs(Library.Tabs) do
                    Tab:Resize(true)
                end
            end)
        end

        New("ImageLabel", {
            Image = ResizeIcon and ResizeIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = ResizeIcon and ResizeIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = ResizeIcon and ResizeIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 0.5,
            Position = UDim2.fromOffset(2, 2),
            Size = UDim2.new(1, -4, 1, -4),
            Parent = ResizeButton,
        })

        --// Tabs \\--
        Tabs = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "BackgroundColor",
            CanvasSize = UDim2.fromScale(0, 0),
            Position = UDim2.fromOffset(0, 49),
            ScrollBarThickness = 0,
            Size = UDim2.new(0.3, 0, 1, -70),
            Parent = MainFrame,
        })

        New("UIListLayout", {
            Parent = Tabs,
        })

        --// Container \\--
        Container = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 1)
            end,
            Name = "Container",
            Position = UDim2.new(1, 0, 0, 49),
            Size = UDim2.new(0.7, -1, 1, -70),
            Parent = MainFrame,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 0),
            PaddingLeft = UDim.new(0, 6),
            PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 0),
            Parent = Container,
        })
    end

    --// Window Table \\--
    local Window = {}

    function Window:AddTab(...)
        local Name = nil
        local Icon = nil
        local Description = nil

        if select("#", ...) == 1 and typeof(...) == "table" then
            local Info = select(1, ...)
            Name = Info.Name or "Tab"
            Icon = Info.Icon
            Description = Info.Description
        else
            Name = select(1, ...)
            Icon = select(2, ...)
            Description = select(3, ...)
        end

        local TabButton: TextButton
        local TabLabel
        local TabIcon

        local TabContainer
        local TabLeft
        local TabRight
		
        local WarningBox
        local WarningBoxScrollingFrame
        local WarningTitle
        local WarningText
        local WarningStroke

        Icon = Library:GetCustomIcon(Icon)
        do
            TabButton = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 40),
                Text = "",
                Parent = Tabs,
            })

            New("UIPadding", {
                PaddingBottom = UDim.new(0, 11),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 11),
                Parent = TabButton,
            })

            TabLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -30, 1, 0),
                Text = Name,
                TextSize = 16,
                TextTransparency = 0.5,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = TabButton,
            })

            if Icon then
                TabIcon = New("ImageLabel", {
                    Image = Icon.Url,
                    ImageColor3 = Icon.Custom and "White" or "AccentColor",
                    ImageRectOffset = Icon.ImageRectOffset,
                    ImageRectSize = Icon.ImageRectSize,
                    ImageTransparency = 0.5,
                    Size = UDim2.fromScale(1, 1),
                    SizeConstraint = Enum.SizeConstraint.RelativeYY,
                    Parent = TabButton,
                })
            end

            --// Tab Container \\--
            TabContainer = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })

            TabLeft = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                ScrollBarThickness = 0,
                Parent = TabContainer,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 6),
                Parent = TabLeft,
            })
            do
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = -1,
                    Parent = TabLeft,
                })
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    Parent = TabLeft,
                })

                TabLeft.Size = UDim2.new(0, math.floor(TabContainer.AbsoluteSize.X / 2) - 3, 1, 0)
                Library:UpdateDPI(TabLeft, { Size = TabLeft.Size })
            end

            TabRight = New("ScrollingFrame", {
                AnchorPoint = Vector2.new(1, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                Position = UDim2.fromScale(1, 0),
                ScrollBarThickness = 0,
                Parent = TabContainer,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 6),
                Parent = TabRight,
            })
            do
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = -1,
                    Parent = TabRight,
                })
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    Parent = TabRight,
                })

                TabRight.Size = UDim2.new(0, math.floor(TabContainer.AbsoluteSize.X / 2) - 3, 1, 0)
                Library:UpdateDPI(TabRight, { Size = TabRight.Size })
            end

            --// Warning Box \\--
            WarningBox = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = Color3.fromRGB(127, 0, 0),
                BorderColor3 = Color3.fromRGB(255, 50, 50),
                BorderMode = Enum.BorderMode.Inset,
                BorderSizePixel = 1,
                Position = UDim2.fromOffset(0, 6),
                Size = UDim2.fromScale(1, 0),
                Visible = false,
                Parent = TabContainer,
            })

            WarningBoxScrollingFrame = New("ScrollingFrame", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, -3),
                Size = UDim2.new(1, 0, 1, -3),
                CanvasSize = UDim2.new(0, 0, 0, 0),
                ScrollBarThickness = 3,
                Parent = WarningBox,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 4),
                Parent = WarningBoxScrollingFrame,
            })

            WarningTitle = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -4, 0, 14),
                Text = "",
                TextColor3 = Color3.fromRGB(255, 50, 50),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = WarningBoxScrollingFrame,
            })
            WarningStroke = New("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Color = Color3.fromRGB(169, 0, 0),
                LineJoinMode = Enum.LineJoinMode.Miter,
                Parent = WarningTitle,
            })

            WarningText = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 16),
                Size = UDim2.new(1, -4, 0, 0),
                Text = "",
                TextSize = 14,
                TextWrapped = true,
                Parent = WarningBoxScrollingFrame,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
            })
            New("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Color = "Dark",
                LineJoinMode = Enum.LineJoinMode.Miter,
                Parent = WarningText,
            })
        end

        --// Tab Table \\--
        local Tab = {
            Groupboxes = {},
            Tabboxes = {},
            DependencyGroupboxes = {},
            Sides = {
                TabLeft,
                TabRight,
            },
            WarningBox = {
                IsNormal = false,
                LockSize = false,
                Visible = false,
                Title = "WARNING",
                Text = ""
            }
        }

        function Tab:UpdateWarningBox(Info)
            if typeof(Info.IsNormal) == "boolean"   then Tab.WarningBox.IsNormal    = Info.IsNormal end
            if typeof(Info.LockSize) == "boolean"   then Tab.WarningBox.LockSize    = Info.LockSize end
            if typeof(Info.Visible) == "boolean"    then Tab.WarningBox.Visible     = Info.Visible end
            if typeof(Info.Title) == "string"       then Tab.WarningBox.Title       = Info.Title end
            if typeof(Info.Text) == "string"        then Tab.WarningBox.Text        = Info.Text end

            WarningBox.Visible = Tab.WarningBox.Visible
            WarningTitle.Text = Tab.WarningBox.Title
            WarningText.Text = Tab.WarningBox.Text
            Tab:Resize(true)

            WarningBox.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.Scheme.BackgroundColor or Color3.fromRGB(127, 0, 0)
            WarningBox.BorderColor3 = Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(255, 50, 50)
            WarningTitle.TextColor3 = Tab.WarningBox.IsNormal == true and Library.Scheme.FontColor or Color3.fromRGB(255, 50, 50)
            WarningStroke.Color = Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(169, 0, 0)

            if not Library.Registry[WarningBox] then
                Library:AddToRegistry(WarningBox, {})
            end
            if not Library.Registry[WarningTitle] then
                Library:AddToRegistry(WarningTitle, {})
            end
            if not Library.Registry[WarningStroke] then
                Library:AddToRegistry(WarningStroke, {})
            end

            Library.Registry[WarningBox].BackgroundColor3 = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.BackgroundColor or Color3.fromRGB(127, 0, 0)
            end

            Library.Registry[WarningBox].BorderColor3 = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(255, 50, 50)
            end

            Library.Registry[WarningTitle].TextColor3 = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.FontColor or Color3.fromRGB(255, 50, 50)
            end

            Library.Registry[WarningStroke].Color = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(169, 0, 0)
            end
        end

        function Tab:Resize(ResizeWarningBox: boolean?)
            if ResizeWarningBox then
                local MaximumSize = math.floor(TabContainer.AbsoluteSize.Y / 3.25)
                local _, YText = Library:GetTextBounds(
                    WarningText.Text,
                    Library.Scheme.Font,
                    WarningText.TextSize,
                    WarningText.AbsoluteSize.X
                )

                local YBox = 24 + YText
                if Tab.WarningBox.LockSize == true and YBox >= MaximumSize then
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, YBox)
                    YBox = MaximumSize
                else
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, 0)
                end

                WarningText.Size = UDim2.new(1, -4, 0, YText)
                Library:UpdateDPI(WarningText, { Size = WarningText.Size })

                WarningBox.Size = UDim2.new(1, 0, 0, YBox)
                Library:UpdateDPI(WarningBox, { Size = WarningBox.Size })
            end

            local Offset = WarningBox.Visible and WarningBox.AbsoluteSize.Y + 6 or 0
            for _, Side in pairs(Tab.Sides) do
                Side.Position = UDim2.new(Side.Position.X.Scale, 0, 0, Offset)
                Side.Size = UDim2.new(0, math.floor(TabContainer.AbsoluteSize.X / 2) - 3, 1, -Offset)
                Library:UpdateDPI(Side, {
                    Position = Side.Position,
                    Size = Side.Size,
                })
            end
        end

        function Tab:AddGroupbox(Info)
            local BoxHolder = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                Parent = Info.Side == 1 and TabLeft or TabRight,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 6),
                Parent = BoxHolder,
            })

            local Background = Library:MakeOutline(BoxHolder, WindowInfo.CornerRadius)
            Background.Size = UDim2.fromScale(1, 0)
            Library:UpdateDPI(Background, {
                Size = false,
            })

            local GroupboxHolder
            local GroupboxLabel

            local GroupboxContainer
            local GroupboxList

            do
                GroupboxHolder = New("Frame", {
                    BackgroundColor3 = "BackgroundColor",
                    Position = UDim2.fromOffset(2, 2),
                    Size = UDim2.new(1, -4, 1, -4),
                    Parent = Background,
                })
                New("UICorner", {
                    CornerRadius = UDim.new(0, WindowInfo.CornerRadius - 1),
                    Parent = GroupboxHolder,
                })
                Library:MakeLine(GroupboxHolder, {
                    Position = UDim2.fromOffset(0, 34),
                    Size = UDim2.new(1, 0, 0, 1),
                })

                local BoxIcon = Library:GetCustomIcon(Info.IconName)
                if BoxIcon then
                    New("ImageLabel", {
                        Image = BoxIcon.Url,
                        ImageColor3 = BoxIcon.Custom and "White" or "AccentColor",
                        ImageRectOffset = BoxIcon.ImageRectOffset,
                        ImageRectSize = BoxIcon.ImageRectSize,
                        Position = UDim2.fromOffset(6, 6),
                        Size = UDim2.fromOffset(22, 22),
                        Parent = GroupboxHolder,
                    })
                end

                GroupboxLabel = New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(BoxIcon and 24 or 0, 0),
                    Size = UDim2.new(1, 0, 0, 34),
                    Text = Info.Name,
                    TextSize = 15,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = GroupboxHolder,
                })
                New("UIPadding", {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    Parent = GroupboxLabel,
                })

                GroupboxContainer = New("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 35),
                    Size = UDim2.new(1, 0, 1, -35),
                    Parent = GroupboxHolder,
                })

                GroupboxList = New("UIListLayout", {
                    Padding = UDim.new(0, 8),
                    Parent = GroupboxContainer,
                })
                New("UIPadding", {
                    PaddingBottom = UDim.new(0, 7),
                    PaddingLeft = UDim.new(0, 7),
                    PaddingRight = UDim.new(0, 7),
                    PaddingTop = UDim.new(0, 7),
                    Parent = GroupboxContainer,
                })
            end

            local Groupbox = {
                BoxHolder = BoxHolder,
                Holder = Background,
                Container = GroupboxContainer,

                Tab = Tab,
                DependencyBoxes = {},
                Elements = {},
            }

            function Groupbox:Resize()
                Background.Size = UDim2.new(1, 0, 0, GroupboxList.AbsoluteContentSize.Y + 53 * Library.DPIScale)
            end

            -- Auto-resize when content changes
            GroupboxList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Groupbox:Resize()
            end)

            setmetatable(Groupbox, BaseGroupbox)

            task.defer(function()
                Groupbox:Resize()
            end)
            Tab.Groupboxes[Info.Name] = Groupbox

            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = 1, Name = Name, IconName = IconName })
        end

        function Tab:AddRightGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = 2, Name = Name, IconName = IconName })
        end

        function Tab:AddTabbox(Info)
            local BoxHolder = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                Parent = Info.Side == 1 and TabLeft or TabRight,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 6),
                Parent = BoxHolder,
            })

            local Background = Library:MakeOutline(BoxHolder, WindowInfo.CornerRadius)
            Background.Size = UDim2.fromScale(1, 0)
            Library:UpdateDPI(Background, {
                Size = false,
            })

            local TabboxHolder
            local TabboxButtons

            do
                TabboxHolder = New("Frame", {
                    BackgroundColor3 = "BackgroundColor",
                    Position = UDim2.fromOffset(2, 2),
                    Size = UDim2.new(1, -4, 1, -4),
                    Parent = Background,
                })
                New("UICorner", {
                    CornerRadius = UDim.new(0, WindowInfo.CornerRadius - 1),
                    Parent = TabboxHolder,
                })

                TabboxButtons = New("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 34),
                    Parent = TabboxHolder,
                })
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                    Parent = TabboxButtons,
                })
            end

            local Tabbox = {
                ActiveTab = nil,

                BoxHolder = BoxHolder,
                Holder = Background,
                Tabs = {},
            }

            function Tabbox:AddTab(Name)
                local Button = New("TextButton", {
                    BackgroundColor3 = "MainColor",
                    BackgroundTransparency = 0,
                    Size = UDim2.fromOffset(0, 34),
                    Text = Name,
                    TextSize = 15,
                    TextTransparency = 0.5,
                    Parent = TabboxButtons,
                })

                local Line = Library:MakeLine(Button, {
                    AnchorPoint = Vector2.new(0, 1),
                    Position = UDim2.new(0, 0, 1, 1),
                    Size = UDim2.new(1, 0, 0, 1),
                })

                local Container = New("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 35),
                    Size = UDim2.new(1, 0, 1, -35),
                    Visible = false,
                    Parent = TabboxHolder,
                })
                local List = New("UIListLayout", {
                    Padding = UDim.new(0, 8),
                    Parent = Container,
                })
                New("UIPadding", {
                    PaddingBottom = UDim.new(0, 7),
                    PaddingLeft = UDim.new(0, 7),
                    PaddingRight = UDim.new(0, 7),
                    PaddingTop = UDim.new(0, 7),
                    Parent = Container,
                })

                local Tab = {
                    ButtonHolder = Button,
                    Container = Container,

                    Tab = Tab,
                    Elements = {},
                    DependencyBoxes = {},
                }

                function Tab:Show()
                    if Tabbox.ActiveTab then
                        Tabbox.ActiveTab:Hide()
                    end

                    Button.BackgroundTransparency = 1
                    Button.TextTransparency = 0
                    Line.Visible = false

                    Container.Visible = true

                    Tabbox.ActiveTab = Tab
                    Tab:Resize()
                end

                function Tab:Hide()
                    Button.BackgroundTransparency = 0
                    Button.TextTransparency = 0.5
                    Line.Visible = true
                    Container.Visible = false

                    Tabbox.ActiveTab = nil
                end

                function Tab:Resize()
                    if Tabbox.ActiveTab ~= Tab then
                        return
                    end
                    Background.Size = UDim2.new(1, 0, 0, List.AbsoluteContentSize.Y + 53 * Library.DPIScale)
                end

                --// Execution \\--
                if not Tabbox.ActiveTab then
                    Tab:Show()
                end

                Button.MouseButton1Click:Connect(Tab.Show)

                setmetatable(Tab, BaseGroupbox)

                Tabbox.Tabs[Name] = Tab

                return Tab
            end

            if Info.Name then
                Tab.Tabboxes[Info.Name] = Tabbox
            else
                table.insert(Tab.Tabboxes, Tabbox)
            end

            return Tabbox
        end

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Side = 1, Name = Name })
        end

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Side = 2, Name = Name })
        end

        function Tab:Hover(Hovering)
            if Library.ActiveTab == Tab then
                return
            end

            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = Hovering and 0.25 or 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = Hovering and 0.25 or 0.5,
                }):Play()
            end
        end

        function Tab:Show()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end

            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 0,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0,
                }):Play()
            end

            if Description then
                CurrentTabInfo.Visible = true


                CurrentTabLabel.Text = Name
                CurrentTabDescription.Text = Description
            end

            TabContainer.Visible = true

            Library.ActiveTab = Tab

            if Library.Searching then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Tab:Hide()
            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0.5,
                }):Play()
            end
            TabContainer.Visible = false


            CurrentTabInfo.Visible = false

            Library.ActiveTab = nil
        end

        --// Execution \\--
        if not Library.ActiveTab then
            Tab:Show()
        end

        TabButton.MouseEnter:Connect(function()
            Tab:Hover(true)
        end)
        TabButton.MouseLeave:Connect(function()
            Tab:Hover(false)
        end)
        TabButton.MouseButton1Click:Connect(Tab.Show)

        Library.Tabs[Name] = Tab

        return Tab
    end

    function Window:AddKeyTab(Name)
        local TabButton: TextButton
        local TabLabel
        local TabIcon

        local TabContainer

        do
            TabButton = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 40),
                Text = "",
                Parent = Tabs,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 11),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 11),
                Parent = TabButton,
            })

            TabLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -30, 1, 0),
                Text = Name,
                TextSize = 16,
                TextTransparency = 0.5,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = TabButton,
            })

            if KeyIcon then
                TabIcon = New("ImageLabel", {
                    Image = KeyIcon.Url,
                    ImageColor3 = "AccentColor",
                    ImageRectOffset = KeyIcon.ImageRectOffset,
                    ImageRectSize = KeyIcon.ImageRectSize,
                    ImageTransparency = 0.5,
                    Size = UDim2.fromScale(1, 1),
                    SizeConstraint = Enum.SizeConstraint.RelativeYY,
                    Parent = TabButton,
                })
            end

            --// Tab Container \\--
            TabContainer = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                ScrollBarThickness = 0,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })
            New("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Parent = TabContainer,
            })
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 1),
                PaddingRight = UDim.new(0, 1),
                Parent = TabContainer,
            })
        end

        --// Tab Table \\--
        local Tab = {
            Elements = {},
            IsKeyTab = true,
        }

        function Tab:AddKeyBox(...)
            local Data = {}

            local First = select(1, ...)

            if typeof(First) == "function" then
                Data.Callback = First
            else
                Data.ExpectedKey = First
                Data.Callback = select(2, ...)
            end

            local Holder = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(0.75, 0, 0, 21),
                Parent = TabContainer,
            })

            local Box = New("TextBox", {
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                BorderSizePixel = 1,
                PlaceholderText = "Key",
                Size = UDim2.new(1, -71, 1, 0),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                Parent = Box,
            })

            local Button = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                BorderSizePixel = 1,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 63, 1, 0),
                Text = "Execute",
                TextSize = 14,
                Parent = Holder,
            })

            Button.MouseButton1Click:Connect(function()
                if Data.ExpectedKey and Box.Text ~= Data.ExpectedKey then
                    Data.Callback(false, Box.Text)
                    return
                end

                Data.Callback(true, Box.Text)
            end)
        end

        function Tab:Resize() end

        function Tab:Hover(Hovering)
            if Library.ActiveTab == Tab then
                return
            end

            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = Hovering and 0.25 or 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = Hovering and 0.25 or 0.5,
                }):Play()
            end
        end

        function Tab:Show()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end

            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 0,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0,
                }):Play()
            end
            TabContainer.Visible = true

            Library.ActiveTab = Tab
        end

        function Tab:Hide()
            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0.5,
                }):Play()
            end
            TabContainer.Visible = false

            Library.ActiveTab = nil
        end

        --// Execution \\--
        if not Library.ActiveTab then
            Tab:Show()
        end

        TabButton.MouseEnter:Connect(function()
            Tab:Hover(true)
        end)
        TabButton.MouseLeave:Connect(function()
            Tab:Hover(false)
        end)
        TabButton.MouseButton1Click:Connect(Tab.Show)

        Tab.Container = TabContainer
        setmetatable(Tab, BaseGroupbox)

        Library.Tabs[Name] = Tab

        return Tab
    end

    function Library:Toggle(Value: boolean?)
        if typeof(Value) == "boolean" then
            Library.Toggled = Value
        else
            Library.Toggled = not Library.Toggled
        end

        MainFrame.Visible = Library.Toggled
        ModalElement.Modal = Library.Toggled

        if Library.Toggled and not Library.IsMobile then
            local OldMouseIconEnabled = UserInputService.MouseIconEnabled
            pcall(function()
                RunService:UnbindFromRenderStep("ShowCursor")
            end)
            RunService:BindToRenderStep("ShowCursor", Enum.RenderPriority.Last.Value, function()
                UserInputService.MouseIconEnabled = not Library.ShowCustomCursor

                Cursor.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
                Cursor.Visible = Library.ShowCustomCursor

                if not (Library.Toggled and ScreenGui and ScreenGui.Parent) then
                    UserInputService.MouseIconEnabled = OldMouseIconEnabled
                    Cursor.Visible = false
                    RunService:UnbindFromRenderStep("ShowCursor")
                end
            end)
        elseif not Library.Toggled then
            TooltipLabel.Visible = false
            for _, Option in pairs(Library.Options) do
                if Option.Type == "ColorPicker" then
                    Option.ColorMenu:Close()
                    Option.ContextMenu:Close()
                elseif Option.Type == "Dropdown" or Option.Type == "KeyPicker" then
                    Option.Menu:Close()
                end
            end
        end
    end

    if WindowInfo.AutoShow then
        task.spawn(Library.Toggle)
    end

    if Library.IsMobile then
        local ToggleButton = Library:AddDraggableButton("Toggle", function()
            Library:Toggle()
        end)

        local LockButton = Library:AddDraggableButton("Lock", function(self)
            Library.CantDragForced = not Library.CantDragForced
            self:SetText(Library.CantDragForced and "Unlock" or "Lock")
        end)

        if WindowInfo.MobileButtonsSide == "Right" then
            ToggleButton.Button.Position = UDim2.new(1, -6, 0, 6)
            ToggleButton.Button.AnchorPoint = Vector2.new(1, 0)

            LockButton.Button.Position = UDim2.new(1, -6, 0, 46)
            LockButton.Button.AnchorPoint = Vector2.new(1, 0)
        else
            LockButton.Button.Position = UDim2.fromOffset(6, 46)
        end
    end

    --// Execution \\--
    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        Library:UpdateSearch(SearchBox.Text)
    end)

    Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject, gameProcessed: boolean)
        if gameProcessed or UserInputService:GetFocusedTextBox() then
            return
        end

        if
            (
                typeof(Library.ToggleKeybind) == "table"
                and Library.ToggleKeybind.Type == "KeyPicker"
                and Input.KeyCode.Name == Library.ToggleKeybind.Value
            ) or Input.KeyCode == Library.ToggleKeybind
        then
            Library.Toggle()
        end
    end))

    Library:GiveSignal(UserInputService.WindowFocused:Connect(function()
        Library.IsRobloxFocused = true
    end))
    Library:GiveSignal(UserInputService.WindowFocusReleased:Connect(function()
        Library.IsRobloxFocused = false
    end))

    return Window
end

local function OnPlayerChange()
    local PlayerList, ExcludedPlayerList = GetPlayers(), GetPlayers(true)

    for _, Dropdown in pairs(Options) do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Player" then
            Dropdown:SetValues(Dropdown.ExcludeLocalPlayer and ExcludedPlayerList or PlayerList)
        end
    end
end
local function OnTeamChange()
    local TeamList = GetTeams()

    for _, Dropdown in pairs(Options) do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Team" then
            Dropdown:SetValues(TeamList)
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

Library:GiveSignal(Teams.ChildAdded:Connect(OnTeamChange))
Library:GiveSignal(Teams.ChildRemoved:Connect(OnTeamChange))

function Library:StatusWindow(windowProperties)
    local statusWindow = {
        statusItems = {},
        frame = Library.StatusFrame,
        container = Library.StatusContainer,

        SetVisible = function(self, visible)
            Library.StatusFrameEnabled = visible
            Library:UpdateStatusFrame()
        end,

        AddItem = function(self, text, color)
            local textLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 20),
                Text = text,
                TextColor3 = color or Color3.fromRGB(255, 255, 255),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = self.container,
            })

            table.insert(self.statusItems, {
                text = text,
                color = color,
                label = textLabel
            })

            Library:UpdateStatusFrame()

            return textLabel
        end,

        Clear = function(self)
            for _, item in pairs(self.statusItems) do
                if item.label then
                    item.label:Destroy()
                end
            end
            self.statusItems = {}

            Library:UpdateStatusFrame()
        end,

        UpdatePosition = function(self, x, y)
            if self.frame then
                self.frame.Position = UDim2.new(x / 100, 0, y / 100, 0)
            end
        end
    }

    return statusWindow
end

return function(shared, utility)
    if shared then
        if shared.theme then
            Library.Scheme.AccentColor = shared.theme.accent or Library.Scheme.AccentColor
        end
    end

    getgenv().Library = Library
    return Library
end
end)()

local MainWindow = (function()
--!strict
-- HOLLOWED feature adapter for the ORIGINAL HOLLOWED Obsidian UI library.
-- The visual shell, tabs, switches, sliders, fonts and groupboxes are upstream.
-- This module only connects HOLLOWED feature controllers and local diagnostics.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
-- Config provided by bundle
-- Maid provided by bundle
local originalFactory = ObsidianLibrary

local Window = {}
Window.__index = Window

-- Lighting controls are client-local, keep original values and restore
-- them whenever an option is disabled or HOLLOWED is unloaded.
local Lighting=game:GetService("Lighting")
local LightingToggles={}
LightingToggles.__index=LightingToggles
function LightingToggles.new()
    return setmetatable({
        noFog=false,originals={},atmospheres={},
        hiddenFog={},elapsed=0,fogScanToken=0,fogConnection=nil,
    },LightingToggles)
end
function LightingToggles:_setOnce(property,value)
    if self.originals[property]==nil then
        self.originals[property]=Lighting[property]
    end
    Lighting[property]=value
end
function LightingToggles:_restoreGroup(properties)
    for _,property in ipairs(properties) do
        if self.originals[property]~=nil then
            local old=self.originals[property]
            self.originals[property]=nil
            pcall(function() Lighting[property]=old end)
        end
    end
end
-- No Fog adapted from Infinite Yield's nofog behavior:
-- Lighting.FogEnd = 100000, and eliminate Atmosphere render effects.
-- Atmospheres are temporarily unparented rather than destroyed so the
-- HOLLOWED toggle can restore the scene on disable/unload.
function LightingToggles:_hideAtmosphere(instance)
    if not self.noFog or not instance:IsA("Atmosphere") then return end
    if self.atmospheres[instance] then return end
    self.atmospheres[instance]=instance.Parent
    instance.Parent=nil
end
function LightingToggles:SetNoFog(value)
    value=value==true
    if self.noFog==value then return end
    self.noFog=value
    if value then
        self:_setOnce("FogEnd",100000)
        -- Follow the exact IY scope: Lighting descendants, not workspace.
        for _,effect in ipairs(Lighting:GetDescendants()) do
            if effect:IsA("Atmosphere") then
                self:_hideAtmosphere(effect)
            end
        end
        -- An area controller may insert a replacement Atmosphere later.
        -- Only respond to additions; never scan on RenderStepped.
        self.fogConnection=Lighting.DescendantAdded:Connect(function(instance)
            if self.noFog and instance:IsA("Atmosphere") then
                self:_hideAtmosphere(instance)
            end
        end)
    else
        if self.fogConnection then
            self.fogConnection:Disconnect()
            self.fogConnection=nil
        end
        self:_restoreGroup({"FogEnd","FogStart"})
        for atmosphere,parent in pairs(self.atmospheres) do
            if atmosphere.Parent==nil and parent and parent.Parent then
                pcall(function() atmosphere.Parent=parent end)
            end
            self.atmospheres[atmosphere]=nil
        end
    end
end
function LightingToggles:Step(dt)
    -- No periodic world scans or Lighting writes.
end
function LightingToggles:Cleanup()
    self:SetNoFog(false)
end

-- Server Hop: client-only public-server search with ten-minute
-- in-memory server exclusions. No Roblox user accounts are blocked.
local TeleportService=game:GetService("TeleportService")
local HttpService=game:GetService("HttpService")
local HopMemoryKey="HOLLOWED_ServerHop_Memory_v1"
local HopTTL=600
local function getTeleportQueue()
    -- Executor-specific; not part of standard Roblox Luau.
    if type(queue_on_teleport)=="function" then return queue_on_teleport end
    local env=type(getgenv)=="function" and getgenv() or nil
    if type(env)=="table" then
        if type(env.queue_on_teleport)=="function" then return env.queue_on_teleport end
        local synObj=env.syn
        if type(synObj)=="table" and type(synObj.queue_on_teleport)=="function" then
            return synObj.queue_on_teleport
        end
        local fluxusObj=env.fluxus
        if type(fluxusObj)=="table" and type(fluxusObj.queue_on_teleport)=="function" then
            return fluxusObj.queue_on_teleport
        end
    end
    if type(syn)=="table" and type(syn.queue_on_teleport)=="function" then
        return syn.queue_on_teleport
    end
    if type(fluxus)=="table" and type(fluxus.queue_on_teleport)=="function" then
        return fluxus.queue_on_teleport
    end
    return nil
end
local AutoExecuteKey="HOLLOWED_HopAutoExecute_v1"
local function getHopAutoExecute()
    local env=type(getgenv)=="function" and getgenv() or _G
    local existing=env[AutoExecuteKey]
    if type(existing)=="boolean" then return existing end
    local ok,saved=pcall(function()
        return TeleportService:GetTeleportSetting(AutoExecuteKey)
    end)
    existing=ok and saved==true
    env[AutoExecuteKey]=existing
    return existing
end
local function setHopAutoExecute(enabled)
    local env=type(getgenv)=="function" and getgenv() or _G
    env[AutoExecuteKey]=enabled==true
    pcall(function() TeleportService:SetTeleportSetting(AutoExecuteKey,enabled==true) end)
end
local HOLLOWED_RELOAD_SCRIPT=[[
if not game:IsLoaded() then game.Loaded:Wait() end
loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?hop="..tostring(os.time()).."_"..tostring(math.random(10000,99999)),true))()
]]
local function queueHopReload(notify)
    if not getHopAutoExecute() then return true end
    local queue=getTeleportQueue()
    if not queue then
        notify("Auto Execute unavailable: executor has no teleport-queue API")
        return false
    end
    local ok,err=pcall(function() queue(HOLLOWED_RELOAD_SCRIPT) end)
    if not ok then
        notify("Auto Execute queue failed: "..tostring(err))
        return false
    end
    notify("HOLLOWED queued to run after server hop")
    return true
end
local function hopMemory()
    local env=type(getgenv)=="function" and getgenv() or _G
    local memory=env[HopMemoryKey]
    if type(memory)~="table" then
        local ok,saved=pcall(function()
            return TeleportService:GetTeleportSetting(HopMemoryKey)
        end)
        memory=ok and type(saved)=="table" and saved or {}
    end
    memory.blocked=type(memory.blocked)=="table" and memory.blocked or {}
    memory.seen=type(memory.seen)=="table" and memory.seen or {}
    env[HopMemoryKey]=memory
    return memory
end
local function pruneHopMemory(memory)
    local now=os.time()
    for id,expires in pairs(memory.blocked) do
        if type(expires)~="number" or expires<=now then
            memory.blocked[id]=nil
        end
    end
    for id,seenAt in pairs(memory.seen) do
        if type(seenAt)~="number" or now-seenAt>3600 then
            memory.seen[id]=nil
        end
    end
end
local function saveHopMemory(memory)
    pruneHopMemory(memory)
    pcall(function() TeleportService:SetTeleportSetting(HopMemoryKey,memory) end)
end
local function getPublicServers(sortOrder)
    local result={}
    local cursor=nil
    local visited={}
    local pages=0
    repeat
        pages+=1
        local url="https://games.roblox.com/v1/games/"..tostring(game.PlaceId)
            .."/servers/Public?sortOrder="..sortOrder
            .."&excludeFullGames=true&limit=50"
        if cursor and cursor~="" then
            url=url.."&cursor="..HttpService:UrlEncode(cursor)
        end
        local ok,raw=pcall(function() return game:HttpGet(url,true) end)
        if not ok then
            -- HttpService may be restricted in ordinary Roblox clients.
            ok,raw=pcall(function() return HttpService:GetAsync(url) end)
        end
        if not ok then return nil,tostring(raw) end
        local decodedOK,decoded=pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if not decodedOK or type(decoded)~="table"
            or type(decoded.data)~="table" then
            return nil,"Invalid Roblox server-list response"
        end
        for _,server in ipairs(decoded.data) do
            if type(server)=="table" and type(server.id)=="string"
                and type(server.playing)=="number"
                and type(server.maxPlayers)=="number"
                and server.playing<server.maxPlayers
                and not visited[server.id] then
                visited[server.id]=true
                result[#result+1]=server
            end
        end
        cursor=decoded.nextPageCursor
        -- Limit requests to avoid rate limits and minimize wait time.
    until not cursor or cursor=="" or pages>=5
    return result,nil
end
local function selectHopServer(mode,memory)
    pruneHopMemory(memory)
    local sortOrder=mode=="biggest" and "Desc" or "Asc"
    local servers,err=getPublicServers(sortOrder)
    if not servers then return nil,err end
    local now=os.time()
    local eligible={}
    local current=game.JobId
    for _,server in ipairs(servers) do
        if memory.seen[server.id]==nil then
            memory.seen[server.id]=now
        end
        if server.id~=current and not memory.blocked[server.id] then
            eligible[#eligible+1]=server
        end
    end
    saveHopMemory(memory)
    if #eligible==0 then
        return nil,"No eligible servers in the returned list"
    end
    table.sort(eligible,function(a,b)
        if mode=="biggest" or mode=="lowest" then
            if a.playing~=b.playing then
                if mode=="biggest" then return a.playing>b.playing end
                return a.playing<b.playing
            end
        elseif mode=="newest" or mode=="oldest" then
            local firstA=memory.seen[a.id] or now
            local firstB=memory.seen[b.id] or now
            if firstA~=firstB then
                if mode=="newest" then return firstA>firstB end
                return firstA<firstB
            end
        end
        return a.id<b.id
    end)
    return eligible[1],nil
end
local function startServerHop(mode,notify)
    local memory=hopMemory()
    local picked,err=selectHopServer(mode,memory)
    if not picked then notify("Server Hop: "..tostring(err));return end
    local untilTime=os.time()+HopTTL
    -- Block the visited server for 10 minutes, not the player account.
    if game.JobId and game.JobId~="" then
        memory.blocked[game.JobId]=untilTime
    end
    memory.blocked[picked.id]=untilTime
    saveHopMemory(memory)
    queueHopReload(notify)
    notify("Joining "..mode.." server ("..picked.playing.."/"..picked.maxPlayers..")")
    local ok,teleportError=pcall(function()
        TeleportService:TeleportToPlaceInstance(
            game.PlaceId,picked.id,game:GetService("Players").LocalPlayer
        )
    end)
    if not ok then
        memory.blocked[picked.id]=nil
        saveHopMemory(memory)
        notify("Server Hop failed: "..tostring(teleportError))
    end
end

-- Directional Mana Run: physical double-tap S/A/D within 200ms.
-- S retains the existing Backwards.ahk-style combination. A/D keep the
-- sprint-activating W key but override the local movement vector sideways.
-- Only one lightweight move update runs per frame; no per-frame key synthesis.
local DirectionalManaRun={}
DirectionalManaRun.__index=DirectionalManaRun
function DirectionalManaRun.new(notify)
    return setmetatable({
        enabled=false,active=nil,pressed={},lastTap={},sequence=0,
        connections={},held={},notify=notify,virtual=nil,syntheticSending=false,
        sideBound=false,sideBindName="HOLLOWED_ManaSideMove",
    },DirectionalManaRun)
end
local manaCodes={
    [Enum.KeyCode.W]=0x57,
    [Enum.KeyCode.Up]=0x26,
    [Enum.KeyCode.Down]=0x28,
    [Enum.KeyCode.Left]=0x25,
    [Enum.KeyCode.Right]=0x27,
}
local manaDirections={
    [Enum.KeyCode.S]=Enum.KeyCode.Down,
    [Enum.KeyCode.A]=Enum.KeyCode.Left,
    [Enum.KeyCode.D]=Enum.KeyCode.Right,
}
function DirectionalManaRun:_virtual()
    if self.virtual~=nil then return self.virtual or nil end
    local ok,service=pcall(function()
        return game:GetService("VirtualInputManager")
    end)
    self.virtual=ok and service or false
    return self.virtual or nil
end
function DirectionalManaRun:_send(key,isDown)
    self.syntheticSending=true
    local okSend=false
    local vim=self:_virtual()
    if vim then
        okSend=pcall(function()
            vim:SendKeyEvent(isDown,key,false,game)
        end)
    end
    if not okSend then
        local env=type(getgenv)=="function" and getgenv() or _G
        local fn=isDown and (env.keypress or keypress) or (env.keyrelease or keyrelease)
        if type(fn)=="function" then
            okSend=pcall(fn,manaCodes[key])
        end
    end
    self.syntheticSending=false
    return okSend
end
function DirectionalManaRun:CanSend()
    if self:_virtual() then return true end
    local env=type(getgenv)=="function" and getgenv() or _G
    return type(env.keypress or keypress)=="function"
        and type(env.keyrelease or keyrelease)=="function"
end
function DirectionalManaRun:_key(key,down)
    if not self:_send(key,down) then
        self:Stop()
        if self.notify then self.notify("Directional Mana Run: synthetic input unavailable") end
        return false
    end
    if down then self.held[key]=true else self.held[key]=nil end
    return true
end
function DirectionalManaRun:_unbindSide()
    if self.sideBound then
        self.sideBound=false
        pcall(function()
            game:GetService("RunService"):UnbindFromRenderStep(self.sideBindName)
        end)
    end
end
function DirectionalManaRun:_bindSide(key)
    self:_unbindSide()
    local direction=key==Enum.KeyCode.A and -1 or 1
    local players=game:GetService("Players")
    local humanoid=nil
    local lastCharacter=nil
    local seq=self.sequence
    self.sideBound=true
    game:GetService("RunService"):BindToRenderStep(
        self.sideBindName,Enum.RenderPriority.Input.Value+102,function()
            if not self.enabled or self.sequence~=seq or self.active~=key
                or not self.pressed[key] then return end
            local character=players.LocalPlayer.Character
            if character~=lastCharacter then
                lastCharacter=character
                humanoid=character and character:FindFirstChildOfClass("Humanoid")
            end
            if humanoid and humanoid.Parent and humanoid.Health>0 then
                -- Override the game's combined W + A/D movement after its
                -- standard player controls, without calling synthetic input.
                humanoid:Move(Vector3.new(direction,0,0),true)
            end
        end)
end
function DirectionalManaRun:Stop()
    self.sequence+=1
    self.active=nil
    self:_unbindSide()
    for key in pairs(self.held) do
        self:_send(key,false)
        self.held[key]=nil
    end
end
function DirectionalManaRun:_start(key)
    -- Other movement keys (including W) cannot cancel an active run.
    if self.active and self.pressed[self.active] then return end
    self:Stop()
    self.active=key
    local seq=self.sequence
    task.spawn(function()
        local function current()
            return self.enabled and self.sequence==seq
                and self.active==key and self.pressed[key]
        end
        if not current() then return end
        -- Match the backward sprint's original W initiation.
        -- For A/D, the movement vector is overridden to pure left/right
        -- rather than releasing W and losing the sprint state.
        if not self:_key(Enum.KeyCode.W,true) then return end
        task.wait(0.01)
        if not current() then return end
        if not self:_key(Enum.KeyCode.W,false) then return end
        task.wait(0.01)
        if not current() then return end
        if not self:_key(Enum.KeyCode.W,true) then return end
        if not self:_key(Enum.KeyCode.Up,true) then return end
        if not self:_key(Enum.KeyCode.Up,false) then return end
        if not current() then return end
        local arrow=manaDirections[key]
        if not self:_key(arrow,true) then return end
        if not self:_key(arrow,false) then return end
        if not current() then return end
        if not self:_key(arrow,true) then return end
        if key==Enum.KeyCode.A or key==Enum.KeyCode.D then
            -- Do not synthesize W release/press on physical W changes.
            self:_bindSide(key)
        end
    end)
end
function DirectionalManaRun:Enable()
    if self.enabled then return true end
    if not self:CanSend() then
        if self.notify then self.notify("Directional Mana Run requires executor key input support") end
        return false
    end
    self.enabled=true
    local input=game:GetService("UserInputService")
    self.connections[1]=input.InputBegan:Connect(function(event,processed)
        if processed or not self.enabled or self.syntheticSending then return end
        local key=event.KeyCode
        if not manaDirections[key] or self.pressed[key] then return end
        self.pressed[key]=true
        local now=os.clock()
        local previous=self.lastTap[key]
        self.lastTap[key]=now
        if previous and now-previous<=0.20 then
            self.lastTap[key]=nil
            if not (self.active and self.pressed[self.active]) then
                self:_start(key)
            end
        end
    end)
    self.connections[2]=input.InputEnded:Connect(function(event)
        if self.syntheticSending then return end
        local key=event.KeyCode
        if not manaDirections[key] then return end
        self.pressed[key]=nil
        if self.active==key then self:Stop() end
    end)
    self.connections[3]=input.WindowFocusReleased:Connect(function()
        self:Stop()
        self.pressed={}
        self.lastTap={}
    end)
    return true
end
function DirectionalManaRun:Disable()
    self.enabled=false
    self:Stop()
    for _,connection in ipairs(self.connections) do connection:Disconnect() end
    self.connections={}
    self.pressed={}
    self.lastTap={}
end

local MAX_EVENTS = 100
local REFRESH_INTERVAL = 0.20

local function fmt(v)
    return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

local function clock()
    -- Wall time and milliseconds from one clock; no os.clock fractional mismatch.
    local milliseconds = DateTime.now().UnixTimestampMillis
    return os.date("%H:%M:%S", math.floor(milliseconds / 1000))
        .. string.format(".%03d", milliseconds % 1000)
end

function Window.new(manager, placeId)
    local self = setmetatable({
        _manager = manager,
        _maid = Maid.new(),
        _closed = false,
        _syncing = false,
        _paused = false,
        _status = "Starting",
        _log = {},
        _elapsed = 0,
        _airTime = 0,
        _airStreak = 0,
        _previousPosition = nil,
        _previousFloor = nil,
        _previousState = nil,
        _previousCharacter = nil,
        _previousPlatform = false,
        _lastStateTransition = "--",
        _jumps = 0,
        _lastGroundPosition = nil,
        _labels = {},
        _toggles = {},
        _comparison = nil,
        _results = {},
        _lightingControls = LightingToggles.new(),
        _manaRun = nil,
    }, Window)

    -- Library is the same dependency used by HOLLOWED, not a visual imitation.
    local library = originalFactory(nil, nil)
    self._library = library
    library.Scheme.BackgroundColor = Color3.fromRGB(15, 15, 15)
    library.Scheme.MainColor = Color3.fromRGB(25, 25, 25)
    library.Scheme.AccentColor = Color3.fromRGB(125, 85, 255)
    library.Scheme.OutlineColor = Color3.fromRGB(40, 40, 40)
    library.Scheme.FontColor = Color3.new(1, 1, 1)
    library.Scheme.Font = Font.fromEnum(Enum.Font.Code)
    library.ShowCustomCursor = false

    local main = library:CreateWindow({
        Title = "HOLLOWED",
        Footer = "",
        NotifySide = "Left",
        Center = true,
        AutoShow = true,
        Resizable = true,
        DisableSearch = false,
        Size = UDim2.fromOffset(720, 600),
        ToggleKeybind = Config.DefaultKeybind,
        ShowCustomCursor = false,
    })
    self._window = main
    self._gui = library.ScreenGui
    self._gui.Name = "HOLLOWED_MainWindow"
    self._gui:SetAttribute("HOLLOWED_Release", 195)
    self._gui:SetAttribute("HOLLOWED_Revision", "JOIN-195")

    local visualTab = main:AddTab("Visuals", "eye")
    local utilityTab = main:AddTab("Utilities", "wrench")
    local automationTab = main:AddTab("Automation", "bot")
    local dungeonTab = main:AddTab("Dungeon", "map")
    local configTab = main:AddTab("Config", "save")

    local dungeonBox = dungeonTab:AddLeftGroupbox("Loot Room ESP")
    local espBox = visualTab:AddLeftGroupbox("World ESP")
    local enemyBox = visualTab:AddLeftGroupbox("Enemy ESP")
    local playerBox = visualTab:AddRightGroupbox("Player ESP")
    local ingredientBox = visualTab:AddRightGroupbox("Ingredient ESP")
    local proximityBox = visualTab:AddLeftGroupbox("Proximity Notifier")
    local staffBox = utilityTab:AddRightGroupbox("Staff Detection")
    local lightingBox=utilityTab:AddLeftGroupbox("Environment")
    local movementBox=utilityTab:AddLeftGroupbox("Movement")
    local serverBox=utilityTab:AddRightGroupbox("Server Hop")
    local chestUtilityBox=utilityTab:AddRightGroupbox("Chest Utilities")
    local progressionBox = configTab:AddRightGroupbox("World Progression")
    local configurationBox = configTab:AddLeftGroupbox("Session")
    configurationBox:AddLabel("color-v1 / JOIN-195")

    local function addToggle(box, featureId, label, tooltip)
        if not manager:HasFeature(featureId) then
            box:AddLabel(label .. " (unavailable)")
            return
        end
        local toggle = box:AddToggle("HOLLOWED_" .. featureId, {
            Text = label,
            Default = manager:GetFeatureState(featureId),
            Tooltip = tooltip or "",
            Callback = function(enabled)
                if self._closed or self._syncing then return end
                local ok, err = manager:SetFeatureState(featureId, enabled)
                if not ok then
                    self:Notify(label .. ": " .. tostring(err))
                end
                self:_syncToggle(featureId)
            end,
        })
        self._toggles[featureId] = toggle
    end

    addToggle(espBox, "ChestESP", "Chest ESP", "ChestPreset_ markers")
    addToggle(espBox, "DiggingESP", "Digging Spot ESP", "DiggingPoint_ markers")
    addToggle(espBox, "ShipwreckESP", "Shipwreck ESP", "Shipwreck_ markers")
    addToggle(espBox, "LightningFieldESP", "Lightning Fields ESP", "LightningField_ markers")
    addToggle(espBox, "BoxESP", "Boxes ESP", "TinyMovableBlock_ and BoxButton_ markers")
    addToggle(espBox, "BrazierESP", "Braziers ESP", "FireplaceCageInteraction_ markers")
    addToggle(espBox, "WallRootsESP", "Wall of Roots ESP", "WallOfRoots_ markers")
    addToggle(espBox, "ElementalDoorESP", "Elemental Doors ESP", "ElementalDoor_ markers")
    addToggle(espBox, "FrozenDoorESP", "Frozen Door ESP", "FrozenDoor_ markers")
    addToggle(espBox, "FrozenHoarderESP", "Frozen Hoarder ESP", "FrozenHoarderInteraction_ markers")
    addToggle(espBox, "GaleLeverESP", "Lever ESP", "GaleGate_ > AnchoredModel > Levers > Lever1/Lever2")
    addToggle(enemyBox, "SnakeESP", "Snake ESP", "Live Snake models in Workspace")
    addToggle(enemyBox, "HippoESP", "Hippo ESP", "Detects live Hippo- character models")
    addToggle(enemyBox, "CrocodileESP", "Crocodile ESP", "Detects live Crocodile- character models")
    local snakeStreamStatus=enemyBox:AddLabel("Snake chunks: Off")
    enemyBox:AddToggle("HOLLOWED_SnakeChunkLoading", {
        Text="Load chunks around snakes",
        Default=false,
        Tooltip="Requests center + nearby terrain around known snakes every 1.5s; Roblox controls streaming.",
        Callback=function(enabled)
            if self._closed then return end
            local snakes=manager._features and manager._features.SnakeESP
            if snakes then snakes:SetSnakeStreaming(enabled) end
            snakeStreamStatus:SetText("Snake chunks: "..(snakes and snakes:GetSnakeStreamStatus() or "Not available"))
        end,
    })
    local snakeStatusElapsed=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if self._closed then return end
        snakeStatusElapsed+=dt
        if snakeStatusElapsed<1.5 then return end
        snakeStatusElapsed=0
        local snakes=manager._features and manager._features.SnakeESP
        if snakes then snakeStreamStatus:SetText("Snake chunks: "..snakes:GetSnakeStreamStatus()) end
    end))
    manager:SetFeatureState("InstantChestPickup",true)
    addToggle(chestUtilityBox, "InstantChestPickup", "Instant Chest Pickup (Experimental)",
        "One click on the chest Collect All button; asks the server to claim items without the local hold timer")
    local instantChestStatus=chestUtilityBox:AddLabel("Instant chest: OFF")
    local chestStatusElapsed=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if self._closed then return end
        chestStatusElapsed+=dt
        if chestStatusElapsed<2 then return end
        chestStatusElapsed=0
        local feature=manager._features and manager._features.InstantChestPickup
        if feature then
            instantChestStatus:SetText("Instant chest: "..(manager:GetFeatureState("InstantChestPickup")
                and feature:GetStatus() or "OFF"))
        end
    end))





    -- HOLLOWED-style editable point routes. The recorded point workflow,
    -- numbered visuals and JSON format come from ROGUE/rogue_ui.lua.
    -- Movement deliberately uses real Humanoid walking rather than the
    -- original client CFrame tween, which causes rollbacks in this game.
    do
        (function()
            local Http=game:GetService("HttpService")
            local botBox=automationTab:AddLeftGroupbox("Trinket Bot")
            local routeBox=automationTab:AddRightGroupbox("Trinket Bot Config")
            local bot={
                path_points={},point_visualizations={},visualize_enabled=false,
                path_running=false,current_path_name="",token=0,
                loop_path=false,collect_chests=false,wait_time=0,
                hydroxide_tween=true,tween_speed=100,bot_climb_speed=35,active_tween=nil,
                collisions={},collision_conn=nil,
                status="Off",current_index=0,start_index=1,
                walking_after_climb=false,
            }
            local fileFolder="HOLLOWED/trinket_paths"
            local uiStatus=botBox:AddLabel("Path bot: Off")
            local botManaStatus=botBox:AddLabel("Bot Mana: Off")
            local uiCount=botBox:AddLabel("Points: 0 | Current: -")
            local uiName=routeBox:AddLabel("Currently Editing: None")
            local uiFileStatus=routeBox:AddLabel("Saved paths: file API availability pending")
            local visFolder=nil
            local stop

            local function tell(msg)
                if self._closed then return end
                uiStatus:SetText("Path bot: "..tostring(msg))
                self:Notify(tostring(msg))
            end
            local function rootAndHuman()
                local char=Players.LocalPlayer.Character
                return char and char:FindFirstChild("HumanoidRootPart"),
                    char and char:FindFirstChildOfClass("Humanoid"),char
            end
            local function updateCount()
                uiCount:SetText(string.format("Points: %d | Current: %s",
                    #bot.path_points,bot.path_running and
                    (tostring(bot.current_index).."/"..tostring(#bot.path_points)) or "-"))
            end
            local function setPathName(name)
                bot.current_path_name=tostring(name or "")
                uiName:SetText("Currently Editing: "
                    ..(bot.current_path_name~="" and bot.current_path_name or "None"))
            end
            local function destroyVisuals()
                if visFolder then pcall(function() visFolder:Destroy() end) end
                visFolder=nil
            end
            local climbAxes={
                ["+X"]=Vector3.new(1,0,0),["-X"]=Vector3.new(-1,0,0),
                ["+Z"]=Vector3.new(0,0,1),["-Z"]=Vector3.new(0,0,-1),
            }
            local selectedWallAxis="Facing"
            local selectedVerticalAxis="+Y"
            local function wallDirectionFromFacing(root,mode)
                if climbAxes[mode] then return climbAxes[mode] end
                if mode=="Auto" then return nil end
                local vector=(mode=="Left" or mode=="Right")
                    and root.CFrame.RightVector or root.CFrame.LookVector
                if mode=="Left" or mode=="Back" then vector=-vector end
                local horizontal=Vector3.new(vector.X,0,vector.Z)
                return horizontal.Magnitude>0.01 and horizontal.Unit or nil
            end
            local function pointWallDirection(point)
                local saved=point.wall_direction
                if typeof(saved)=="Vector3" then
                    local flat=Vector3.new(saved.X,0,saved.Z)
                    if flat.Magnitude>0.01 then return flat.Unit end
                end
                return climbAxes[point.wall_axis]
            end
            local function climbDirectionMarker(folder,position,direction,color,name)
                local length=4
                local shaft=Instance.new("Part")
                shaft.Name=name.." Shaft"
                shaft.Anchored=true
                shaft.CanCollide=false
                shaft.CanTouch=false
                shaft.CanQuery=false
                shaft.Material=Enum.Material.Neon
                shaft.Color=color
                shaft.Size=Vector3.new(0.23,0.23,length)
                shaft.CFrame=CFrame.lookAt(position+direction*length*0.5,position+direction*length)
                shaft.Parent=folder
                local head=Instance.new("Part")
                head.Name=name.." Tip"
                head.Shape=Enum.PartType.Ball
                head.Size=Vector3.new(0.8,0.8,0.8)
                head.Anchored=true
                head.CanCollide=false
                head.CanTouch=false
                head.CanQuery=false
                head.Material=Enum.Material.Neon
                head.Color=color
                head.Position=position+direction*length
                head.Parent=folder
            end
            local function updateVisuals()
                destroyVisuals()
                if not bot.visualize_enabled or #bot.path_points==0 then return end
                local folder=Instance.new("Folder")
                folder.Name="HOLLOWED_RecordedBotPoints"
                folder.Parent=workspace
                visFolder=folder
                local lastSphere=nil
                for index,point in ipairs(bot.path_points) do
                    local sphere=Instance.new("Part")
                    sphere.Name="Route Point "..tostring(index)
                    sphere.Shape=Enum.PartType.Ball
                    sphere.Size=Vector3.new(2,2,2)
                    sphere.Position=point.position
                    sphere.Anchored=true
                    sphere.CanCollide=false
                    sphere.CanTouch=false
                    sphere.CanQuery=false
                    sphere.CastShadow=false
                    sphere.Material=Enum.Material.Neon
                    sphere.Transparency=0.3
                    sphere.Color=point.is_gate_point and Color3.fromRGB(255,105,180)
                        or (point.climb_start and Color3.fromRGB(245,165,55)
                        or (point.climb_end and Color3.fromRGB(155,110,255)
                        or (point.wait_for_ingredient and Color3.fromRGB(65,220,140)
                        or (point.wait_for_trinket and Color3.fromRGB(0,100,255)
                        or Color3.fromRGB(255,255,255)))))
                    sphere.Parent=folder
                    if point.climb_start then
                        local wall=pointWallDirection(point)
                        if wall then
                            climbDirectionMarker(folder,point.position,wall,
                                Color3.fromRGB(255,165,55),"Wall "..point.wall_axis)
                        end
                        local vertical=(point.vertical_axis=="-Y")
                            and Vector3.new(0,-1,0) or Vector3.new(0,1,0)
                        climbDirectionMarker(folder,point.position,vertical,
                            Color3.fromRGB(80,230,255),"Climb "..(point.vertical_axis or "+Y"))
                    end
                    local billboard=Instance.new("BillboardGui")
                    billboard.Name="PointNumber"
                    billboard.Size=UDim2.fromOffset(point.is_gate_point and 105 or 54,46)
                    billboard.StudsOffsetWorldSpace=Vector3.new(0,2.4,0)
                    billboard.AlwaysOnTop=true
                    billboard.Adornee=sphere
                    billboard.Parent=sphere
                    local label=Instance.new("TextLabel")
                    label.BackgroundTransparency=1
                    label.Size=UDim2.fromScale(1,1)
                    label.Font=Enum.Font.SourceSansBold
                    label.TextScaled=true
                    label.TextColor3=sphere.Color
                    label.Text=point.is_gate_point and ("G: "..tostring(point.gate_location or "?"))
                        or tostring(index)
                    label.Parent=billboard
                    if lastSphere then
                        local a=Instance.new("Attachment")
                        a.Parent=lastSphere
                        local b=Instance.new("Attachment")
                        b.Parent=sphere
                        local beam=Instance.new("Beam")
                        beam.Name="Route Link"
                        beam.Attachment0=a
                        beam.Attachment1=b
                        beam.Width0=0.25
                        beam.Width1=0.25
                        beam.FaceCamera=true
                        beam.Transparency=NumberSequence.new(0.35)
                        beam.Color=ColorSequence.new(Color3.fromRGB(235,235,255))
                        beam.Parent=sphere
                    end
                    lastSphere=sphere
                end
            end
            local waitInput=botBox:AddInput("HOLLOWED_BotPointWaitTime",{
                Text="Point Wait Time (seconds)",
                Default="0",
                Numeric=true,
                Finished=false,
                Placeholder="0",
                Callback=function(value)
                    bot.wait_time=math.clamp(tonumber(value) or 0,0,180)
                end,
            })
            botBox:AddDropdown("HOLLOWED_ClimbWallAxis",{
                Text="Climb Start: Wall Direction",
                Values={"Facing","Back","Left","Right","Auto","+X","-X","+Z","-Z"},
                Default="Facing",Multi=false,
                Callback=function(value)
                    selectedWallAxis=tostring(value or "Facing")
                end,
            })
            botBox:AddDropdown("HOLLOWED_ClimbVerticalAxis",{
                Text="Climb Start: Y Arrow",
                Values={"+Y","-Y"},
                Default="+Y",Multi=false,
                Callback=function(value)
                    selectedVerticalAxis=value=="-Y" and "-Y" or "+Y"
                end,
            })
            local function createPoint(waitPoint,ingredientPoint,climbType)
                if bot.path_running then
                    tell("Stop the bot before editing points")
                    return
                end
                local root,human=rootAndHuman()
                if not root or not root.Parent or not human or human.Health<=0 then
                    tell("Spawn as a living character before recording a point")
                    return
                end
                local waitTime=math.clamp(tonumber(waitInput.Value) or 0,0,180)
                local position=root.Position
                if typeof(position)~="Vector3" then
                    tell("Could not read the character's location")
                    return
                end
                table.insert(bot.path_points,{
                    position=position,
                    wait_for_trinket=waitPoint==true,
                    wait_for_ingredient=ingredientPoint==true,
                    climb_start=climbType=="start",
                    climb_end=climbType=="end",
                    wall_axis=climbType=="start" and selectedWallAxis or nil,
                    wall_direction=climbType=="start" and wallDirectionFromFacing(root,selectedWallAxis) or nil,
                    vertical_axis=climbType=="start" and selectedVerticalAxis or nil,
                    wait_time=waitTime,
                    is_gate_point=false,
                })
                updateCount()
                local ok,err=pcall(updateVisuals)
                if not ok then
                    uiStatus:SetText("Path bot: Recorded point; visualization error")
                end
                tell(string.format("Point %d recorded at (%.0f, %.0f, %.0f)%s",
                    #bot.path_points,position.X,position.Y,position.Z,
                    climbType=="start" and " [CLIMB START]"
                        or (climbType=="end" and " [CLIMB END]"
                        or (ingredientPoint and " [INGREDIENT]"
                        or (waitPoint and " [CHEST]" or "")))))
            end
            botBox:AddButton("Create Point",function() createPoint(false) end)
            botBox:AddLabel("Create Point Keybind"):AddKeyPicker(
                "HOLLOWED_CreatePointKeybind",{
                    Default="T",Text="Create Point",Mode="Press",
                    Callback=function() createPoint(false) end,
                })
            botBox:AddButton("Undo Point",function()
                if bot.path_running then tell("Stop the path before editing");return end
                if #bot.path_points==0 then tell("No points to undo");return end
                table.remove(bot.path_points)
                updateCount()
                updateVisuals()
                tell("Removed last point")
            end)
            botBox:AddButton("Set Wait For Trinket (Chest Loot)",function()
                createPoint(true)
            end)
            botBox:AddButton("Set Wait For Ingredient",function()
                createPoint(false,true)
            end)
            botBox:AddButton("Set Climb Start",function()
                createPoint(false,false,"start")
            end)
            botBox:AddButton("Set Climb End",function()
                createPoint(false,false,"end")
            end)

            -- Edit large paths by waypoint number without rebuilding a route.
            do
                local editIndex=botBox:AddInput("HOLLOWED_BotEditPointIndex",{
                    Text="Edit Point # (e.g. 100)",
                    Default="100",Numeric=true,Finished=false,
                    Placeholder="Waypoint number",Callback=function() end,
                })
                local insertType="Move"
                botBox:AddDropdown("HOLLOWED_BotEditPointType",{
                    Text="New Point Type",
                    Values={"Move","Chest","Ingredient","Climb Start","Climb End"},
                    Default="Move",Multi=false,
                    Callback=function(value)
                        insertType=tostring(value or "Move")
                    end,
                })
                local function indexNumber(allowZero)
                    local number=tonumber(editIndex.Value)
                    if not number or number%1~=0
                        or number<(allowZero and 0 or 1)
                        or number>#bot.path_points then
                        tell("Choose a point number between "
                            ..(allowZero and "0" or "1").." and "..#bot.path_points)
                        return nil
                    end
                    return number
                end
                local function currentPosition()
                    local root,human=rootAndHuman()
                    if not root or not human or human.Health<=0 then
                        tell("Spawn as a living character before editing")
                        return nil
                    end
                    return root.Position
                end
                botBox:AddButton("Insert Point After #",function()
                    if bot.path_running then tell("Stop bot before editing");return end
                    local index=indexNumber(true)
                    if not index then return end
                    local position=currentPosition()
                    if not position then return end
                    local point={
                        position=position,
                        wait_for_trinket=insertType=="Chest",
                        wait_for_ingredient=insertType=="Ingredient",
                        climb_start=insertType=="Climb Start",
                        climb_end=insertType=="Climb End",
                        wall_axis=insertType=="Climb Start" and selectedWallAxis or nil,
                        wall_direction=insertType=="Climb Start" and wallDirectionFromFacing(rootAndHuman(),selectedWallAxis) or nil,
                        vertical_axis=insertType=="Climb Start" and selectedVerticalAxis or nil,
                        wait_time=math.clamp(tonumber(waitInput.Value) or 0,0,180),
                        is_gate_point=false,
                    }
                    table.insert(bot.path_points,index+1,point)
                    updateCount()
                    updateVisuals()
                    tell("Inserted "..insertType.." point at #"..(index+1)
                        .." (now "..#bot.path_points.." points). Save Path to keep changes.")
                end)
                botBox:AddButton("Move Point # To My Position",function()
                    if bot.path_running then tell("Stop bot before editing");return end
                    local index=indexNumber(false)
                    if not index then return end
                    local position=currentPosition()
                    if not position then return end
                    -- Preserve existing chest, ingredient and gate settings.
                    bot.path_points[index].position=position
                    updateVisuals()
                    tell("Moved point #"..index.." to your current position. Save Path to keep changes.")
                end)
                botBox:AddButton({Text="Delete Point #",DoubleClick=true,Func=function()
                    if bot.path_running then tell("Stop bot before editing");return end
                    local index=indexNumber(false)
                    if not index then return end
                    table.remove(bot.path_points,index)
                    updateCount()
                    updateVisuals()
                    tell("Deleted point #"..index.." (now "..#bot.path_points
                        .." points). Save Path to keep changes.")
                end})
                botBox:AddLabel("Insert after 100 = new #101; subsequent points shift forward.")
            end

            botBox:AddButton({
                Text="Clear Points",DoubleClick=true,
                Func=function()
                    if bot.path_running then tell("Stop the path before clearing");return end
                    bot.path_points={}
                    updateCount()
                    updateVisuals()
                    tell("Cleared all points")
                end,
            })
            botBox:AddToggle("HOLLOWED_VisualizeBotPoints",{
                Text="Visualize Points",Default=false,
                Callback=function(value)
                    bot.visualize_enabled=value==true
                    updateVisuals()
                end,
            })
            botBox:AddLabel("Blue point = loot ALL chests within 30 studs, then continue")
            botBox:AddLabel("White move | Blue chest | Green ingredient | Orange climb start | Purple climb end")
            botBox:AddLabel("Climb Facing = toward where your character looks WHEN recording.")
            botBox:AddLabel("Record: stand somewhere, Create Point (or T).")

            local nameInput=routeBox:AddInput("HOLLOWED_BotPathName",{
                Text="Path Name",Default="",Finished=false,
                Placeholder="Enter a name to save...",Callback=function() end,
            })
            local function cleanName(value)
                local name=tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
                if #name<1 or #name>48 or not name:match("^[%w_ %-]+$") then
                    return nil
                end
                return name
            end
            local function ensureFolder()
                if type(isfolder)~="function" or type(makefolder)~="function" then
                    return false,"File-folder API unavailable"
                end
                if not isfolder("HOLLOWED") then
                    local ok=pcall(makefolder,"HOLLOWED")
                    if not ok then return false,"Cannot create HOLLOWED folder" end
                end
                if not isfolder(fileFolder) then
                    local ok=pcall(makefolder,fileFolder)
                    if not ok then return false,"Cannot create trinket_paths folder" end
                end
                return true
            end
            local function listPaths()
                if type(listfiles)~="function" then return {} end
                local ok=pcall(ensureFolder)
                if not ok then return {} end
                local worked,items=pcall(listfiles,fileFolder)
                if not worked or type(items)~="table" then return {} end
                local names={}
                for _,item in ipairs(items) do
                    local name=tostring(item):match("([^/\\]+)%.json$")
                    if name and cleanName(name) then table.insert(names,name) end
                end
                table.sort(names)
                return names
            end
            local selectedPath=""
            local savedSpeedSlider
            local savedDropdown
            local function refreshPaths()
                local names=listPaths()
                if savedDropdown then savedDropdown:SetValues(names) end
                uiFileStatus:SetText(string.format("Saved paths: %d (HOLLOWED/trinket_paths)",#names))
            end
            local function savePath()
                if bot.path_running then tell("Stop the path before saving");return end
                local name=cleanName(nameInput.Value)
                if not name then tell("Use a path name of letters, numbers, spaces, - or _");return end
                if #bot.path_points==0 then tell("No points to save");return end
                if type(writefile)~="function" then tell("writefile not supported");return end
                local ok,err=ensureFolder()
                if not ok then tell(err);return end
                local data={points={},settings={}}
                for _,point in ipairs(bot.path_points) do
                    table.insert(data.points,{
                        x=point.position.X,y=point.position.Y,z=point.position.Z,
                        wait_for_trinket=point.wait_for_trinket==true,
                        wait_for_ingredient=point.wait_for_ingredient==true,
                        climb_start=point.climb_start==true,
                        climb_end=point.climb_end==true,
                        wall_axis=point.wall_axis,
                        wall_dx=point.wall_direction and point.wall_direction.X or nil,
                        wall_dz=point.wall_direction and point.wall_direction.Z or nil,
                        vertical_axis=point.vertical_axis,
                        wait_time=point.wait_time or 0,
                        is_gate_point=point.is_gate_point==true,
                        gate_location=point.gate_location,
                    })
                end
                data.settings.loop_path=bot.loop_path
                data.settings.tween_speed=math.clamp(tonumber(bot.tween_speed) or 100,10,300)
                data.settings.bot_climb_speed=math.clamp(tonumber(bot.bot_climb_speed) or 35,10,100)
                local success,why=pcall(function()
                    writefile(fileFolder.."/"..name..".json",Http:JSONEncode(data))
                end)
                if not success then tell("Save failed: "..tostring(why));return end
                setPathName(name)
                selectedPath=name
                refreshPaths()
                if savedDropdown then pcall(function() savedDropdown:SetValue(name) end) end
                tell(string.format("Saved '%s' (%d points)",name,#bot.path_points))
            end
            local function loadPath(name)
                if bot.path_running then tell("Stop the bot before loading");return end
                name=cleanName(name)
                if not name then return end
                if type(readfile)~="function" then tell("readfile not supported");return end
                local ok,data=pcall(function()
                    return Http:JSONDecode(readfile(fileFolder.."/"..name..".json"))
                end)
                if not ok or type(data)~="table" or type(data.points)~="table" then
                    tell("Could not read path '"..name.."'");return
                end
                local points={}
                for _,entry in ipairs(data.points) do
                    if type(entry)~="table" then break end
                    local x,y,z=tonumber(entry.x),tonumber(entry.y),tonumber(entry.z)
                    if not (x and y and z) or math.abs(x)>1e7 or math.abs(y)>1e7
                        or math.abs(z)>1e7 then break end
                    points[#points+1]={
                        position=Vector3.new(x,y,z),
                        wait_for_trinket=entry.wait_for_trinket==true,
                        wait_for_ingredient=entry.wait_for_ingredient==true,
                        climb_start=entry.climb_start==true,
                        climb_end=entry.climb_end==true,
                        wall_axis=tostring(entry.wall_axis or "Auto"),
                        wall_direction=(tonumber(entry.wall_dx) and tonumber(entry.wall_dz))
                            and Vector3.new(tonumber(entry.wall_dx),0,tonumber(entry.wall_dz)) or nil,
                        vertical_axis=entry.vertical_axis=="-Y" and "-Y" or "+Y",
                        wait_time=math.clamp(tonumber(entry.wait_time) or 0,0,180),
                        is_gate_point=entry.is_gate_point==true,
                        gate_location=entry.gate_location,
                    }
                end
                if #points==0 then tell("Path contains no valid points");return end
                bot.path_points=points
                -- Old saved paths without speed remain compatible and keep
                -- the current slider speed.
                local savedSettings=type(data.settings)=="table" and data.settings or {}
                local speed=tonumber(savedSettings.tween_speed)
                if speed and speed==speed then
                    bot.tween_speed=math.clamp(speed,10,300)
                    if savedSpeedSlider then
                        pcall(function() savedSpeedSlider:SetValue(bot.tween_speed) end)
                    end
                end
                local savedClimb=tonumber(savedSettings.bot_climb_speed)
                if savedClimb and savedClimb==savedClimb then
                    bot.bot_climb_speed=math.clamp(savedClimb,10,100)
                    local slider=library.Options and library.Options.HOLLOWED_BotClimbSpeed
                    if slider then
                        pcall(function() slider:SetValue(bot.bot_climb_speed) end)
                    end
                end
                setPathName(name)
                selectedPath=name
                nameInput:SetValue(name)
                updateVisuals()
                updateCount()
                tell(string.format("Loaded '%s' (%d points)",name,#points))
            end
            savedDropdown=routeBox:AddDropdown("HOLLOWED_BotSavedPaths",{
                Text="Saved Paths",Values={},Default=nil,Multi=false,
                Callback=function(value)
                    selectedPath=tostring(value or "")
                    if selectedPath~="" then loadPath(selectedPath) end
                end,
            })
            routeBox:AddButton("New Path",function()
                if bot.path_running then tell("Stop the bot before editing");return end
                bot.path_points={}
                setPathName("")
                selectedPath=""
                nameInput:SetValue("")
                updateVisuals()
                updateCount()
                tell("New path: move to a spot and press Create Point or T")
            end)
            routeBox:AddButton("Refresh Paths",refreshPaths)
            routeBox:AddButton("Save Path",savePath)
            routeBox:AddButton("Load Path",function()
                loadPath(selectedPath~="" and selectedPath or nameInput.Value)
            end)
            routeBox:AddButton({
                Text="Delete Path",DoubleClick=true,Func=function()
                    local name=cleanName(selectedPath~="" and selectedPath or nameInput.Value)
                    if not name then tell("Select a saved path");return end
                    if type(delfile)~="function" then tell("delfile not supported");return end
                    local ok,why=pcall(delfile,fileFolder.."/"..name..".json")
                    if not ok then tell("Delete failed: "..tostring(why));return end
                    if bot.current_path_name==name then setPathName("") end
                    selectedPath=""
                    refreshPaths()
                    tell("Deleted saved path '"..name.."'")
                end,
            })
            routeBox:AddInput("HOLLOWED_BotStartPoint",{
                Text="Start From Point #",Default="1",Numeric=true,
                Finished=false,Placeholder="1",Callback=function(value)
                    local number=tonumber(value)
                    if number and number%1==0 then
                        bot.start_index=number
                    end
                end,
            })
            routeBox:AddToggle("HOLLOWED_BotLoopPath",{
                Text="Loop Path",Default=false,
                Tooltip="Repeat points 1 through N. Off runs one cycle and stops.",
                Callback=function(v) bot.loop_path=v==true end,
            })


            routeBox:AddToggle("HOLLOWED_BotHydroxideTween",{
                Text="HOLLOWED Tween Movement",
                Default=true,
                Tooltip="Original HOLLOWED-style direct CFrame tween between route points at the chosen speed, with temporary local noclip. May cause severe server rubberbanding. Turn off to use ordinary walking.",
                Callback=function(value) bot.hydroxide_tween=value==true end,
            })
            savedSpeedSlider=routeBox:AddSlider("HOLLOWED_BotTweenSpeed",{
                Text="HOLLOWED Path Speed",
                Default=100,Min=10,Max=300,Rounding=0,
                Tooltip="CFrame tween speed in studs/s (HOLLOWED default: 100). Experimental; not server-authorized movement.",
                Callback=function(v)
                    bot.tween_speed=math.clamp(tonumber(v) or 100,10,300)
                end,
            })
            local botClimbSlider=routeBox:AddSlider("HOLLOWED_BotClimbSpeed",{
                Text="Bot Climb Speed Boost",
                Default=35,Min=10,Max=100,Rounding=0,
                Tooltip="Applies to the character's local ClimbSpeed NumberValue only during Climb Start to Climb End. Restores it afterward.",
                Callback=function(v)
                    bot.bot_climb_speed=math.clamp(tonumber(v) or 35,10,100)
                end,
            })
            local TweenService=game:GetService("TweenService")
            local function cancelTween()
                local active=bot.active_tween
                bot.active_tween=nil
                if active then pcall(function() active:Cancel() end) end
                if bot.collision_conn then
                    bot.collision_conn:Disconnect()
                    bot.collision_conn=nil
                end
                for part,original in pairs(bot.collisions) do
                    if part.Parent and part.CanCollide==false then
                        pcall(function() part.CanCollide=original end)
                    end
                    bot.collisions[part]=nil
                end
            end
            local function tweenToPoint(index,point,token)
                local root,human,char=rootAndHuman()
                if not (root and human and char and human.Health>0) then
                    return false,"Character unavailable"
                end
                local distance=(point.position-root.Position).Magnitude
                if distance>1500 then
                    return false,string.format("Point %d too far away (%.0f studs)",index,distance)
                end
                if distance<=3.5 then return true end
                local duration=distance/math.max(10,bot.tween_speed)
                local completed=false
                local tween
                local ok,err=pcall(function()
                    tween=TweenService:Create(root,TweenInfo.new(duration,
                        Enum.EasingStyle.Linear,Enum.EasingDirection.InOut),
                        {CFrame=CFrame.new(point.position)})
                    bot.active_tween=tween
                    bot.collision_conn=RunService.RenderStepped:Connect(function()
                        if not bot.path_running or bot.token~=token or self._closed then
                            return
                        end
                        -- Mirror HOLLOWED's local collision handling,
                        -- restoring original states when travel ends.
                        for _,part in ipairs(char:GetDescendants()) do
                            if part:IsA("BasePart") then
                                if bot.collisions[part]==nil then
                                    bot.collisions[part]=part.CanCollide
                                end
                                part.CanCollide=false
                            end
                        end
                    end)
                    tween.Completed:Connect(function(state)
                        completed=state==Enum.PlaybackState.Completed
                    end)
                    tween:Play()
                end)
                if not ok then
                    cancelTween()
                    return false,"Tween error: "..tostring(err)
                end
                local started=os.clock()
                while bot.path_running and bot.token==token and not self._closed
                    and char==Players.LocalPlayer.Character and human.Health>0
                    and os.clock()-started<=duration+1 do
                    if completed then break end
                    if tween.PlaybackState==Enum.PlaybackState.Cancelled then break end
                    task.wait(0.04)
                end
                local reached=completed
                    and (point.position-root.Position).Magnitude<=4.2
                    and bot.path_running and bot.token==token
                cancelTween()
                if reached then return true end
                return false,string.format(
                    "HOLLOWED tween could not reach point %d; server may have corrected movement",index)
            end
            -- Bot-owned mana charging is independent of Better Mana Charge.
            -- It only sends ManaLoad while the route is active and the player
            -- is not physically holding G, and releases on stop/error.
            local botManaToken=0
            local botManaOwned=false
            local function botManaRemote()
                local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Functions")
                local remote=folder and folder:FindFirstChild("Ask")
                return remote and remote:IsA("RemoteFunction") and remote or nil
            end
            local function botManaRelease()
                botManaToken+=1
                local owned=botManaOwned
                botManaOwned=false
                botManaStatus:SetText("Bot Mana: Off")
                if owned and not UserInputService:IsKeyDown(Enum.KeyCode.G) then
                    task.spawn(function()
                        local remote=botManaRemote()
                        if remote then
                            pcall(function() remote:InvokeServer("ManaLoad",false) end)
                        end
                    end)
                end
            end
            local function botManaRun(token)
                botManaToken+=1
                local manaToken=botManaToken
                local lastRequest=-math.huge
                local requestInFlight=false
                while bot.path_running and bot.token==token
                    and manaToken==botManaToken and not self._closed do
                    local char=Players.LocalPlayer.Character
                    local human=char and char:FindFirstChildOfClass("Humanoid")
                    if char and human and human.Health>0 then
                        local state=char:FindFirstChild("ChargingMana")
                        local recognized=char:FindFirstChild("Charge")~=nil
                            or (state and state:IsA("BoolValue") and state.Value==true)
                        local manual=UserInputService:IsKeyDown(Enum.KeyCode.G)
                        if manual then
                            botManaStatus:SetText("Bot Mana: manual G held")
                        elseif recognized then
                            botManaStatus:SetText("Bot Mana: charging")
                        elseif not requestInFlight and os.clock()-lastRequest>=0.7 then
                            lastRequest=os.clock()
                            requestInFlight=true
                            local remote=botManaRemote()
                            if remote then
                                botManaStatus:SetText("Bot Mana: requesting charge")
                                local ok=pcall(function()
                                    remote:InvokeServer("ManaLoad",true)
                                end)
                                if ok then
                                    botManaOwned=true
                                end
                                if manaToken~=botManaToken or not bot.path_running
                                    or bot.token~=token or self._closed then
                                    if ok and not UserInputService:IsKeyDown(Enum.KeyCode.G) then
                                        pcall(function() remote:InvokeServer("ManaLoad",false) end)
                                    end
                                    break
                                end
                            else
                                botManaStatus:SetText("Bot Mana: ManaLoad unavailable")
                            end
                            requestInFlight=false
                        end
                    end
                    task.wait(0.20)
                end
            end
            local botNoFallPrevious=nil
            local function stop()
                botManaRelease()
                bot.path_running=false
                bot.token+=1
                -- Restore the user's No Fall preference when the bot ends.
                if botNoFallPrevious~=nil then
                    local prior=botNoFallPrevious
                    botNoFallPrevious=nil
                    local toggle=library.Toggles and library.Toggles.HOLLOWED_NoFallDamage
                    if toggle and type(toggle.SetValue)=="function" then
                        pcall(function() toggle:SetValue(prior) end)
                    end
                end
                cancelTween()
                bot.walking_after_climb=false
                bot.current_index=0
                local root,human=rootAndHuman()
                if root and human then pcall(function() human:MoveTo(root.Position) end) end
                updateCount()
            end
            local function safeWait(duration,token)
                local untilTime=os.clock()+duration
                while bot.path_running and bot.token==token and not self._closed
                    and os.clock()<untilTime do
                    task.wait(math.min(0.15,math.max(0.02,untilTime-os.clock())))
                end
                return bot.path_running and bot.token==token and not self._closed
            end
            local function moveToPoint(index,point,token)
                if bot.hydroxide_tween and not bot.walking_after_climb then
                    return tweenToPoint(index,point,token)
                end
                local root,human,char=rootAndHuman()
                if not (root and human and human.Health>0) then
                    return false,"Character unavailable"
                end
                local begin=os.clock()
                local initial=(root.Position-point.position).Magnitude
                local timeout=math.clamp(initial/math.max(10,human.WalkSpeed)*3+10,14,140)
                local lastProgress=begin
                local previousPos=root.Position
                local progressPos=previousPos
                local lastSample=begin
                local lastMove=-1e9
                local lastJump=-1e9
                while bot.path_running and bot.token==token and not self._closed do
                    if Players.LocalPlayer.Character~=char or human.Health<=0 then
                        return false,"Character changed"
                    end
                    local now=os.clock()
                    local position=root.Position
                    local delta=point.position-position
                    local flat=Vector3.new(delta.X,0,delta.Z)
                    if flat.Magnitude<=3.5 and math.abs(delta.Y)<=3.7 then
                        human:MoveTo(position)
                        return true
                    end
                    if root.Anchored or human.PlatformStand
                        or human:GetState()==Enum.HumanoidStateType.Physics then
                        return false,"Character movement is locked"
                    end
                    local dt=now-lastSample
                    if dt>0 and dt<0.7 then
                        local moved=(position-previousPos).Magnitude
                        local limit=math.max(28,human.WalkSpeed*dt*3.0+12)
                        if moved>limit then
                            return false,"Unexpected position correction"
                        end
                    end
                    previousPos,lastSample=position,now
                    if (position-progressPos).Magnitude>=1.2 then
                        progressPos=position;lastProgress=now
                    elseif now-lastProgress>4.5 then
                        return false,string.format("Stuck before point %d; add intermediate points",index)
                    end
                    if now-begin>timeout then
                        return false,string.format("Point %d timed out",index)
                    end
                    if math.abs(delta.Y)>2.8 and flat.Magnitude<9
                        and human.FloorMaterial~=Enum.Material.Air
                        and now-lastJump>=1.2 then
                        human.Jump=true
                        lastJump=now
                    end
                    if now-lastMove>=0.35 then
                        human:MoveTo(point.position)
                        lastMove=now
                    end
                    task.wait(0.13)
                end
                return false,"Stopped"
            end
            -- Climb segments require a Climb Start directly followed by a
            -- Climb End. For ordinary walking, follow the game's Humanoid
            -- Climbing state; tween mode remains an experimental 3D traversal,
            -- not a server-authorized climb or anti-cheat bypass.
            -- Climb is a custom game action, bound to Space in the exported
            -- DefaultKeybinds module. Character.Climbing is a BoolValue; a
            -- generic Humanoid Climbing state / CFrame tween will not activate
            -- the game's actual wall climbing mechanism.
            local function climbToEnd(index,point,token,startPoint)
                local root,human,char=rootAndHuman()
                if not root or not human or human.Health<=0 then
                    return false,"Character unavailable for climb"
                end
                local previousAutoRotate=human.AutoRotate
                local climbSpeedValue=char:FindFirstChild("ClimbSpeed")
                local previousClimbSpeed=climbSpeedValue
                    and climbSpeedValue:IsA("NumberValue") and climbSpeedValue.Value or nil
                local heldDirections={}
                local directionKeys={
                    Enum.KeyCode.W,Enum.KeyCode.A,
                    Enum.KeyCode.S,Enum.KeyCode.D
                }
                local function sendKey(key,down)
                    local worked=false
                    if type(keypress)=="function" and type(keyrelease)=="function" then
                        local code=key==Enum.KeyCode.W and 0x57
                            or (key==Enum.KeyCode.A and 0x41
                            or (key==Enum.KeyCode.S and 0x53
                            or (key==Enum.KeyCode.D and 0x44 or 0x20)))
                        worked=pcall(down and keypress or keyrelease,code)
                    end
                    local vimWorked=pcall(function()
                        game:GetService("VirtualInputManager"):SendKeyEvent(down,key,false,game)
                    end)
                    return worked or vimWorked
                end
                local function clean()
                    for _,key in ipairs(directionKeys) do
                        if heldDirections[key] then
                            sendKey(key,false)
                            heldDirections[key]=nil
                        end
                    end
                    sendKey(Enum.KeyCode.Space,false)
                    if previousClimbSpeed~=nil and climbSpeedValue and climbSpeedValue.Parent then
                        pcall(function() climbSpeedValue.Value=previousClimbSpeed end)
                    end
                    if human and human.Parent then
                        human.AutoRotate=previousAutoRotate
                        human:Move(Vector3.zero,false)
                        human:MoveTo(root.Position)
                    end
                end
                local function attempt()
                    local started=os.clock()
                    local lastProgress=started
                    local lastHeight=root.Position.Y
                    local lastDoubleSpace=-math.huge
                    local climbActive=false
                    local initiated=false
                    local climbStoppedAt=nil
                    local climbValue=char:FindFirstChild("Climbing")
                    if not climbValue or not climbValue:IsA("BoolValue") then
                        return false,"Character.Climbing value unavailable"
                    end
                    local originalFlat=Vector3.new(point.position.X-root.Position.X,0,
                        point.position.Z-root.Position.Z)
                    local forward=originalFlat.Magnitude>0.75 and originalFlat.Unit
                        or Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z).Unit
                    local cast=RaycastParams.new()
                    cast.FilterType=Enum.RaycastFilterType.Exclude
                    cast.FilterDescendantsInstances={char}
                    -- The end waypoint may be almost directly ABOVE the
                    -- start, so its horizontal offset cannot identify the
                    -- wall. Search all directions for the nearest vertical
                    -- surface instead of trusting the avatar's initial angle.
                    local function nearestClimbWall()
                        local bestDistance=math.huge
                        local bestFacing=nil
                        local position=root.Position
                        for step=0,15 do
                            local angle=step*math.pi/8
                            local direction=Vector3.new(math.cos(angle),0,math.sin(angle))
                            local castOrigins={
                                position,
                                position+Vector3.new(0,1.8,0),
                            }
                            for _,origin in ipairs(castOrigins) do
                                local hit=workspace:Raycast(origin,direction*7,cast)
                                if hit and hit.Instance and hit.Instance.CanCollide
                                    and math.abs(hit.Normal.Y)<0.35 then
                                    local horizontal=Vector3.new(-hit.Normal.X,0,-hit.Normal.Z)
                                    local distance=(hit.Position-origin).Magnitude
                                    if horizontal.Magnitude>0.7 and distance<bestDistance then
                                        bestDistance=distance
                                        bestFacing=horizontal.Unit
                                    end
                                end
                            end
                        end
                        return bestFacing,bestDistance
                    end
                    local configured=startPoint and pointWallDirection(startPoint)
                    local wallDirection,wallDistance
                    if configured then
                        wallDirection=configured
                        local hit=workspace:Raycast(root.Position,configured*8,cast)
                        wallDistance=hit and (hit.Position-root.Position).Magnitude or nil
                    else
                        wallDirection,wallDistance=nearestClimbWall()
                    end
                    if wallDirection then forward=wallDirection end
                    local climbingDown=startPoint and startPoint.vertical_axis=="-Y"
                    if climbingDown and point.position.Y>=root.Position.Y then
                        return false,"Climb End must be below Start for -Y"
                    end
                    human.AutoRotate=false
                    if previousClimbSpeed~=nil then
                        climbSpeedValue.Value=bot.bot_climb_speed
                    else
                        uiStatus:SetText("Path bot: ClimbSpeed value missing; using default")
                    end
                    while bot.path_running and bot.token==token and not self._closed do
                        if Players.LocalPlayer.Character~=char or human.Health<=0 then
                            return false,"Character changed during climb"
                        end
                        local pos=root.Position
                        local toEnd=point.position-pos
                        local flat=Vector3.new(toEnd.X,0,toEnd.Z)
                        -- The custom Climbing BoolValue can stay true after reaching
                        -- the top. Do NOT keep holding the wall input once the
                        -- recorded Climb End height has been reached.
                        local verticalReached=climbingDown
                            and pos.Y<=point.position.Y+2
                            or (not climbingDown and pos.Y>=point.position.Y-2)
                        local closeToEnd=flat.Magnitude<=6 and math.abs(toEnd.Y)<=4
                        local ledgeReached=initiated and verticalReached
                            and human.FloorMaterial~=Enum.Material.Air
                        if closeToEnd or ledgeReached then
                            uiStatus:SetText("Path bot: Climb End #"..index
                                .." reached; releasing climb inputs and resuming route")
                            return true
                        end
                        -- If the endpoint is horizontally offset past the ledge,
                        -- hand control back to waypoint navigation as soon as the
                        -- required height has been reached.
                        if initiated and verticalReached then
                            uiStatus:SetText("Path bot: Climb End height reached; resuming route")
                            return true
                        end
                        local now=os.clock()
                        if now-started>35 then return false,"Climb timed out (35s)" end
                        if (not climbingDown and pos.Y>lastHeight+0.45)
                            or (climbingDown and pos.Y<lastHeight-0.45) then
                            lastHeight=pos.Y
                            lastProgress=now
                        elseif now-lastProgress>8 then
                            return false,"No vertical progress; check X/Z arrow, wall, or Space input"
                        end
                        climbActive=climbValue.Value==true
                        if climbActive then
                            initiated=true
                            climbStoppedAt=nil
                        elseif initiated then
                            -- The game released its climbing state before the
                            -- recorded Climb End. Debounce brief state changes.
                            climbStoppedAt=climbStoppedAt or now
                            if now-climbStoppedAt>=0.35 then
                                uiStatus:SetText("Path bot: Climb interrupted; flying to Climb End #"..index)
                                return "flight"
                            end
                        end
                        -- Face the surface itself, independent of the camera.
                        -- Only change yaw; retain the root's current position.
                        if forward.Magnitude>0.1 then
                            local horizontal=Vector3.new(forward.X,0,forward.Z).Unit
                            local facing=CFrame.lookAt(pos,pos+horizontal)
                            root.CFrame=facing
                        end
                        -- This game's controller requires held movement
                        -- input to climb, not just Humanoid:Move. Select the
                        -- input relative to the CURRENT camera so the actual
                        -- movement stays toward the same wall when the user
                        -- looks around (W/A/S/D can change dynamically).
                        local camera=workspace.CurrentCamera
                        local desired={}
                        if camera then
                            local camLook=camera.CFrame.LookVector
                            local camRight=camera.CFrame.RightVector
                            local horizontalLook=Vector3.new(camLook.X,0,camLook.Z)
                            local horizontalRight=Vector3.new(camRight.X,0,camRight.Z)
                            if horizontalLook.Magnitude>0.1
                                and horizontalRight.Magnitude>0.1 then
                                local ahead=forward:Dot(horizontalLook.Unit)
                                local side=forward:Dot(horizontalRight.Unit)
                                -- Choose the dominant horizontal input axis;
                                -- prevents an accidental diagonal motion.
                                if math.abs(ahead)>=math.abs(side) then
                                    desired[ahead>=0 and Enum.KeyCode.W
                                        or Enum.KeyCode.S]=true
                                else
                                    desired[side>=0 and Enum.KeyCode.D
                                        or Enum.KeyCode.A]=true
                                end
                            else
                                desired[Enum.KeyCode.W]=true
                            end
                        else
                            desired[Enum.KeyCode.W]=true
                        end
                        -- Once climbing is active, movement is relative to the
                        -- wall, not camera/world X/Z. Holding A or D makes the
                        -- avatar traverse sideways rather than ascend.
                        -- Keep the camera-relative wall approach only BEFORE
                        -- the custom climbing state activates.
                        if climbActive then
                            desired={[climbingDown and Enum.KeyCode.S
                                or Enum.KeyCode.W]=true}
                        end
                        for _,key in ipairs(directionKeys) do
                            if heldDirections[key] and not desired[key] then
                                sendKey(key,false)
                                heldDirections[key]=nil
                            end
                        end
                        for _,key in ipairs(directionKeys) do
                            if desired[key] and not heldDirections[key] then
                                heldDirections[key]=sendKey(key,true)
                            end
                        end
                        -- Approach the wall before activation only. During
                        -- Climbing the game's own W/S controller handles
                        -- vertical movement. World-space forward Move() on
                        -- every tick causes sideways drift on the wall.
                        if not climbActive then
                            human:Move(forward,false)
                        else
                            human:Move(Vector3.zero,false)
                        end
                        -- Custom climbing needs an initial jump followed by
                        -- a second Space press while airborne and facing wall.
                        -- Only retry after giving the climb state time to update.
                        if not climbActive and now-lastDoubleSpace>=2.0 then
                            lastDoubleSpace=now
                            sendKey(Enum.KeyCode.Space,true)
                            human.Jump=true
                            task.wait(0.09)
                            sendKey(Enum.KeyCode.Space,false)
                            task.wait(0.17)
                            if bot.path_running and bot.token==token
                                and not self._closed and not climbValue.Value then
                                sendKey(Enum.KeyCode.Space,true)
                                task.wait(0.11)
                                sendKey(Enum.KeyCode.Space,false)
                            end
                        end
                        if previousClimbSpeed~=nil and climbSpeedValue.Parent
                            and climbSpeedValue.Value~=bot.bot_climb_speed then
                            climbSpeedValue.Value=bot.bot_climb_speed
                        end
                        local mana=char:FindFirstChild("Mana")
                        uiStatus:SetText("Path bot: Climb "..index
                            .." | Wall="..(wallDirection and string.format("%.1f",wallDistance).."st" or "not detected")
                            .." | Climbing="..tostring(climbActive)
                            .." | Mana="..(mana and tostring(math.floor(mana.Value)) or "?")
                            .." | ClimbSpeed="..tostring(bot.bot_climb_speed)
                            .." | Axis="..(startPoint and tostring(startPoint.wall_axis or "Auto") or "Auto")
                            .."/"..(climbingDown and "-Y" or "+Y")
                            .." | Key="..(climbActive and (climbingDown and "S (down)" or "W (up)") or "approach")
                            .." | Y remaining="..tostring(math.floor(math.abs(toEnd.Y))))
                        if not initiated and now-started>8 then
                            return false,"Climb never activated (Space/wall not recognized)"
                        end
                        task.wait(0.12)
                    end
                    return false,"Stopped"
                end
                local ok,reached,why=pcall(attempt)
                clean()
                if not ok then return false,"Climb input error: "..tostring(reached) end
                if reached=="flight" then
                    -- Existing tween flight owns its own cancellation and
                    -- restores temporary collision changes afterward.
                    -- Only resume the route after the end point was reached.
                    if not bot.path_running or bot.token~=token or self._closed then
                        return false,"Bot stopped before climb flight"
                    end
                    uiStatus:SetText("Path bot: Flying remaining distance to Climb End #"..index)
                    local flown,flightReason=tweenToPoint(index,point,token)
                    if not flown then
                        return false,"Climb flight failed: "..tostring(flightReason)
                    end
                    return true
                end
                return reached,why
            end
            -- Chest loot point: use the same server-confirmed Collect All request
            -- as InstantChestPickup. Never advance based on a fixed timer alone.
            -- One blue waypoint services every nearby chest (19 studs from
            -- the recorded waypoint, not the character's changing position).
            local CHEST_POINT_RADIUS=30
            local function chestPosition(chest)
                if typeof(chest)~="Instance" or not chest:IsDescendantOf(workspace) then return nil end
                local ok,pos=pcall(function()
                    if chest:IsA("Model") then return chest:GetPivot().Position end
                    if chest:IsA("BasePart") then return chest.Position end
                end)
                return ok and typeof(pos)=="Vector3" and pos or nil
            end
            -- Cache discovery between scans. Enumerating all Workspace parts
            -- every 0.25 seconds caused severe frame drops on large maps.
            local chestScanCache={}
            local chestScanTime=-math.huge
            local function nearbyChestTargets(center,done)
                local now=os.clock()
                if now-chestScanTime>=2.5 then
                    chestScanTime=now
                    local seen={}
                    local found={}
                    local function register(chest,info,part)
                        if not chest or seen[chest] then return end
                        local pos=chestPosition(chest)
                        if not pos or (pos-center).Magnitude>CHEST_POINT_RADIUS then return end
                        seen[chest]=true
                        found[#found+1]={chest=chest,info=info,position=pos,distance=(pos-center).Magnitude}
                    end
                    local interactions=workspace:FindFirstChild("Interactions")
                    local buttons=interactions and interactions:FindFirstChild("Button")
                    if buttons then
                        for _,info in ipairs(buttons:GetDescendants()) do
                            if info:IsA("ObjectValue") and info.Name=="ChestInfo" and info.Value then
                                local part=info.Parent
                                while part and not part:IsA("BasePart") do part=part.Parent end
                                register(info.Value,info,part)
                            end
                        end
                    end
                    local esp=manager._features and manager._features.ChestESP
                    if esp and esp._tracked then
                        for chest,data in pairs(esp._tracked) do
                            register(chest,nil,data and data.Adornee)
                        end
                    end
                    -- Fallback only once per scan interval, not every frame.
                    for _,obj in ipairs(workspace:GetDescendants()) do
                        if obj:IsA("Model") or obj:IsA("BasePart") then
                            local name=obj.Name
                            if name:sub(1,#Config.ChestPrefix)==Config.ChestPrefix then
                                register(obj,nil,nil)
                            elseif obj:IsA("Model") then
                                local lower=name:lower()
                                if lower:find("chest",1,true)
                                    or lower:find("coffer",1,true)
                                    or lower:find("treasurebox",1,true)
                                    or lower:find("lootcrate",1,true) then
                                    register(obj,nil,nil)
                                end
                            end
                        end
                    end
                    table.sort(found,function(x,y) return x.distance<y.distance end)
                    chestScanCache=found
                end
                local result={}
                for _,entry in ipairs(chestScanCache) do
                    local chest=entry.chest
                    if not done[chest] and chest:IsDescendantOf(workspace) then
                        result[#result+1]=entry
                    end
                end
                return result
            end
            local function chestPanelVisible()
                local pg=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
                local main=pg and pg:FindFirstChild("MainUI")
                local panel=main and main:FindFirstChild("ChestPanel",true)
                return panel and panel.Visible==true
            end
            -- Based on the exported chest modules: a chest's server-side
            -- SetupInteraction creates a RemoteFunction named Trigger on the
            -- chest model. Use the ordinary E interaction first; if that does
            -- not open ChestView, retry the same server interaction endpoint.
            local function openNearbyChest(info,chest)
                if info and info.Parent then
                    for _,obj in ipairs(info.Parent:GetDescendants()) do
                        if obj:IsA("ProximityPrompt") and type(fireproximityprompt)=="function" then
                            pcall(fireproximityprompt,obj)
                        elseif obj:IsA("ClickDetector") and type(fireclickdetector)=="function" then
                            pcall(fireclickdetector,obj)
                        end
                    end
                end
                local keySent=false
                if type(keypress)=="function" and type(keyrelease)=="function" then
                    local down=pcall(keypress,0x45)
                    task.wait(0.13)
                    pcall(keyrelease,0x45)
                    keySent=down
                end
                -- Executor keypress may return success without delivering an
                -- input event to Roblox. Also send the native virtual input;
                -- never treat pcall success as proof the chest opened.
                local virtualSent=pcall(function()
                    local vim=game:GetService("VirtualInputManager")
                    vim:SendKeyEvent(true,Enum.KeyCode.E,false,game)
                    task.wait(0.20)
                    vim:SendKeyEvent(false,Enum.KeyCode.E,false,game)
                end)
                if not keySent and not virtualSent then
                    uiStatus:SetText("Path bot: E input unavailable in this executor")
                end
                if chest and chest:IsDescendantOf(workspace) then
                    -- The export shows Trigger as a child of each chest model;
                    -- some executor-simulated keys do not reach the custom E UI.
                    local trigger=chest:FindFirstChild("Trigger")
                    if trigger and trigger:IsA("RemoteFunction") then
                        task.spawn(function()
                            task.wait(0.25)
                            if not chestPanelVisible() and chest:IsDescendantOf(workspace) then
                                pcall(function() trigger:InvokeServer() end)
                            end
                        end)
                    end
                end
            end
            local function lootChestPoint(index,point,token)
                local done={}
                local completed=0
                local idleSince=os.clock()
                while bot.path_running and bot.token==token and not self._closed do
                    local targets=nearbyChestTargets(point.position,done)
                    if #targets==0 then
                        -- An empty checkpoint is a valid route point. After a
                        -- short scan grace period continue, rather than hanging.
                        if os.clock()-idleSince>=3.0 then
                            uiStatus:SetText("Path bot: Chest "..index.." - "
                                ..(completed>0 and ("collected "..completed) or "no chests")
                                .."; continuing")
                            return true
                        end
                        uiStatus:SetText("Path bot: Chest "..index.." - scanning within 30 studs")
                        task.wait(0.25)
                    else
                        idleSince=os.clock()
                        local target=targets[1]
                        local chest=target.chest
                        local root,human=rootAndHuman()
                        if not root or not human or human.Health<=0 then return false end
                        -- A 30-stud search radius does not mean E works at 30
                        -- studs. Walk toward each chest until interaction range.
                        local distance=(root.Position-target.position).Magnitude
                        if distance>7 then
                            local delta=root.Position-target.position
                            local dir=delta.Magnitude>0.1 and delta.Unit or Vector3.new(0,0,1)
                            local approach=target.position+dir*5
                            uiStatus:SetText("Path bot: Chest "..index.." - approaching "..(completed+1))
                            local ok,reason=moveToPoint(index,{position=approach},token)
                            if not ok then
                                tell("Chest approach failed: "..tostring(reason))
                                return false
                            end
                        end
                        local opened=false
                        local nextOpen=0
                        local lastClaim=0
                        local started=os.clock()
                        local attempts=0
                        while bot.path_running and bot.token==token and not self._closed do
                            if not chest:IsDescendantOf(workspace) then
                                done[chest]=true
                                completed+=1
                                break
                            end
                            -- Cached progression must not count as a newly
                            -- collected chest. Only a live server confirmation
                            -- or object removal finishes this target.
                            local now=os.clock()
                            if chestPanelVisible() then
                                opened=true
                                if now-lastClaim>=0.7 then
                                    lastClaim=now
                                    uiStatus:SetText("Path bot: Chest "..index.." - looting "..(completed+1))
                                    local picker=manager._features and manager._features.InstantChestPickup
                                    local active=nil
                                    if picker then
                                        local ok,obj=pcall(function() return picker:_activeChest() end)
                                        if ok then active=obj end
                                    end
                                    local current=active or chest
                                    local ok,accepted,count,remaining=pcall(function()
                                        local modules=game:GetService("ReplicatedStorage"):WaitForChild("Modules",2)
                                        return require(modules.UI.UIKit.Core).TryAsk("ChestClaimAll",current)
                                    end)
                                    if ok and accepted and type(count)=="number" and count>0
                                        and type(remaining)=="table" and next(remaining)==nil then
                                        done[chest]=true
                                        pcall(function() WorldProgress:Mark("Chest",chest) end)
                                        pcall(function()
                                            local modules=game:GetService("ReplicatedStorage").Modules
                                            require(modules.UI.ChestView).Close()
                                        end)
                                        completed+=1
                                        break
                                    end
                                end
                            elseif opened then
                                -- If the panel closed without confirmed loot,
                                -- attempt the interaction again, not a false success.
                                opened=false
                            end
                            if not chestPanelVisible() and now-nextOpen>=1.0 then
                                nextOpen=now
                                attempts+=1
                                local trigger=chest:FindFirstChild("Trigger")
                                local triggerInfo=trigger and trigger.ClassName or "none"
                                uiStatus:SetText("Path bot: Chest "..index.." E attempt "..attempts
                                    .." | "..chest.Name.." | Trigger="..triggerInfo)
                                openNearbyChest(target.info,chest)
                            end
                            if now-started>20 then
                                uiStatus:SetText("Path bot: Chest "..index.." - E not opening chest; check interaction target")
                                started=now
                            end
                            task.wait(0.16)
                        end
                    end
                end
                return false
            end
            -- Search radius measured from the recorded ingredient waypoint.
            -- Use already-tracked ESP objects when available; the fallback scan
            -- runs once per checkpoint to avoid repeated 300 MB map scans.
            local INGREDIENT_RADIUS=120
            -- HYDROXIDE plays this sound for its artifact discovery batch.
            -- HOLLOWED uses the same asset specifically for Vanta Black.
            local vantaAlerted=setmetatable({},{__mode="k"})
            local function vantaFound(obj)
                if not bot.path_running or not obj or vantaAlerted[obj]
                    or not obj:IsDescendantOf(workspace) then return end
                local root=Players.LocalPlayer.Character
                root=root and root:FindFirstChild("HumanoidRootPart")
                if not root then return end
                local part=obj:IsA("BasePart") and obj
                    or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart",true)))
                if not part or (part.Position-root.Position).Magnitude>300 then return end
                vantaAlerted[obj]=true
                local sound=Instance.new("Sound")
                sound.Name="HOLLOWED_VantaBlackAlert"
                sound.SoundId="rbxassetid://6432593850"
                sound.Volume=2
                sound.Parent=game:GetService("SoundService")
                pcall(function() sound:Play() end)
                game:GetService("Debris"):AddItem(sound,5)
                self:Notify("Vanta Black detected nearby!")
            end
            self._maid:Give(workspace.DescendantAdded:Connect(function(obj)
                if bot.path_running
                    and (obj:IsA("Model") or obj:IsA("BasePart"))
                    and normalizedIngredientName(obj.Name):sub(1,10)=="vantablack" then
                    vantaFound(obj)
                end
            end))

            local function ingredientCandidates(center)
                local seen={}
                local found={}
                local function ingredientName(obj)
                    if not obj then return nil end
                    local name=normalizedIngredientName(obj.Name)
                    for _,def in pairs(INGREDIENT_DEFS) do
                        for _,alias in ipairs(def.names) do
                            if name==alias or name:sub(1,#alias)==alias then
                                return obj.Name
                            end
                        end
                    end
                    return nil
                end
                local function add(obj,spot)
                    if not obj or not obj:IsDescendantOf(workspace) then return end
                    local name=ingredientName(obj)
                    if not name then return end
                    local part=spot
                    if not part then
                        part=obj:IsA("BasePart") and obj
                            or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart",true)))
                    end
                    if not part or not part:IsA("BasePart") then return end
                    local distance=(part.Position-center).Magnitude
                    if distance>INGREDIENT_RADIUS then return end
                    local key=spot or obj
                    if seen[key] then return end
                    seen[key]=true
                    if normalizedIngredientName(name):sub(1,10)=="vantablack" then
                        vantaFound(obj)
                    end
                    found[#found+1]={
                        object=obj,spot=spot,part=part,name=name,
                        position=part.Position,distance=distance,
                    }
                end
                -- The game's TrinketLoad client makes one TrinketSpot per
                -- rendered item. MainObj.Value points to the exact plant.
                local interactions=workspace:FindFirstChild("Interactions")
                if interactions then
                    for _,groupName in ipairs({"Mouse","Button"}) do
                        local group=interactions:FindFirstChild(groupName)
                        if group then
                            for _,spot in ipairs(group:GetChildren()) do
                                if spot:IsA("BasePart") and spot.Name=="TrinketSpot" then
                                    local mainObj=spot:FindFirstChild("MainObj")
                                    if mainObj and mainObj:IsA("ObjectValue") then
                                        add(mainObj.Value,spot)
                                    end
                                end
                            end
                        end
                    end
                end
                -- Fallback to the same live model instances shown by ESP.
                for _,kind in ipairs({"HealPlant","Reizoko","VantaBlack","FireRoot","BirdPlant"}) do
                    local esp=manager._features and manager._features[kind.."ESP"]
                    if esp and esp._known then
                        for obj in pairs(esp._known) do
                            local spot=obj.Parent
                            if spot and spot.Name=="TrinketSpot" then
                                add(obj,spot)
                            else
                                add(obj,nil)
                            end
                        end
                    end
                end
                table.sort(found,function(a,b) return a.distance<b.distance end)
                return found
            end
            local function collectIngredientsAtPoint(index,point,token)
                local tried={}
                local confirmed=0
                local attempts=0
                local scanStart=os.clock()
                local quietSince=os.clock()
                local maxCheckpoint=60
                -- Re-scan after each attempted pickup: nearby plants may stream
                -- in as the player travels toward another ingredient.
                while bot.path_running and bot.token==token and not self._closed
                    and os.clock()-scanStart<maxCheckpoint do
                    local candidates=ingredientCandidates(point.position)
                    local nextEntry=nil
                    for _,entry in ipairs(candidates) do
                        local id=entry.spot or entry.object
                        if not tried[id] then
                            nextEntry=entry
                            break
                        end
                    end
                    if not nextEntry then
                        if os.clock()-quietSince>=4.5 then
                            uiStatus:SetText("Path bot: Ingredient "..index
                                .." - attempted "..attempts..", collected "..confirmed
                                .."; no new plants, continuing")
                            return true
                        end
                        uiStatus:SetText("Path bot: Ingredient "..index
                            .." - scanning again ("..#candidates.." visible)")
                        task.wait(0.5)
                    else
                        quietSince=os.clock()
                        local entry=nextEntry
                        tried[entry.spot or entry.object]=true
                        attempts+=1
                    if not bot.path_running or bot.token~=token or self._closed then return false end
                    local obj=entry.object
                    local spot=entry.spot
                    local part=entry.part
                    if obj:IsDescendantOf(workspace) and part:IsDescendantOf(workspace) then
                        local root,human=rootAndHuman()
                        if not root or not human or human.Health<=0 then return false end
                        local distance=(root.Position-part.Position).Magnitude
                        if distance>6 then
                            local delta=root.Position-part.Position
                            local approach=part.Position+(delta.Magnitude>0.1 and delta.Unit or Vector3.new(0,0,1))*3
                            uiStatus:SetText("Path bot: Ingredient "..index.." - going to "..entry.name)
                            local reached=moveToPoint(index,{position=approach},token)
                            if not reached then
                                uiStatus:SetText("Path bot: Ingredient "..index.." - couldn't reach "..entry.name)
                            end
                        end
                        local began=os.clock()
                        local lastTry=-math.huge
                        while bot.path_running and bot.token==token and not self._closed
                            and obj:IsDescendantOf(workspace) and os.clock()-began<5 do
                            local currentRoot=rootAndHuman()
                            if not currentRoot or (currentRoot.Position-part.Position).Magnitude>9 then
                                uiStatus:SetText("Path bot: Ingredient "..index.." - out of pickup range")
                                break
                            end
                            if os.clock()-lastTry>=0.95 then
                                lastTry=os.clock()
                                uiStatus:SetText("Path bot: Ingredient "..index.." - requesting "..entry.name)
                                -- The XML confirms that Trinket.Request is a
                                -- RemoteEvent and CustomArgument1 is a Vector3.
                                -- A direct request might be rejected; also send
                                -- the ordinary E interaction visible on screen.
                                local requestOk=false
                                local requestPath="no TrinketSpot"
                                if spot and spot:IsDescendantOf(workspace) then
                                    local custom=spot:FindFirstChild("CustomCall")
                                    local remote=custom and custom:IsA("ObjectValue") and custom.Value
                                    local argument=spot:GetAttribute("CustomArgument1")
                                    if remote and remote:IsA("RemoteEvent")
                                        and typeof(argument)=="Vector3" then
                                        requestPath="Request event fired"
                                        requestOk=pcall(function() remote:FireServer(argument) end)
                                    else
                                        requestPath="missing valid CustomCall/position"
                                    end
                                end
                                local promptOwner=spot or obj
                                for _,desc in ipairs(promptOwner:GetDescendants()) do
                                    if desc:IsA("ProximityPrompt")
                                        and type(fireproximityprompt)=="function" then
                                        pcall(fireproximityprompt,desc)
                                    elseif desc:IsA("ClickDetector")
                                        and type(fireclickdetector)=="function" then
                                        pcall(fireclickdetector,desc)
                                    end
                                end
                                -- Restore E-key fallback removed in JOIN-162.
                                if type(keypress)=="function" and type(keyrelease)=="function" then
                                    pcall(keypress,0x45)
                                    task.wait(0.20)
                                    pcall(keyrelease,0x45)
                                end
                                pcall(function()
                                    local vim=game:GetService("VirtualInputManager")
                                    vim:SendKeyEvent(true,Enum.KeyCode.E,false,game)
                                    task.wait(0.20)
                                    vim:SendKeyEvent(false,Enum.KeyCode.E,false,game)
                                end)
                                uiStatus:SetText("Path bot: "..entry.name.." - "
                                    ..requestPath..(requestOk and " + E" or "; E fallback"))
                            end
                            task.wait(0.16)
                        end
                        if not obj:IsDescendantOf(workspace) then confirmed+=1 end
                    end
                    end
                end
                uiStatus:SetText("Path bot: Ingredient "..index
                    .." - scan limit reached; attempted "..attempts..", collected "
                    ..confirmed.."; continuing")
                return bot.path_running and bot.token==token and not self._closed
            end
            local function runPath(testMode,token)
                local cycles=0
                repeat
                    cycles+=1
                    local index=bot.start_index
                    while index<=#bot.path_points do
                        local point=bot.path_points[index]
                        if not bot.path_running or bot.token~=token or self._closed then
                            return
                        end
                        bot.current_index=index
                        updateCount()
                        uiStatus:SetText(string.format("Path bot: Point %d/%d (%s)",
                            index,#bot.path_points,testMode and "test" or "start"))
                        if point.is_gate_point then
                            tell("Point "..index.." is a HOLLOWED gate point; gate execution is unavailable here")
                            stop()
                            return
                        end
                        local ok,reason
                        if point.climb_end then
                            tell("Point "..index.." is a Climb End without a preceding Climb Start")
                            stop()
                            return
                        end
                        ok,reason=moveToPoint(index,point,token)
                        if not ok then
                            tell(reason)
                            stop()
                            return
                        end
                        if point.climb_start then
                            local nextPoint=bot.path_points[index+1]
                            if not nextPoint or not nextPoint.climb_end then
                                tell("Climb Start #"..index.." must be immediately followed by Climb End")
                                stop()
                                return
                            end
                            uiStatus:SetText("Path bot: Climbing "..index.." -> "..(index+1))
                            local climbed,climbReason=climbToEnd(index+1,nextPoint,token,point)
                            if not climbed then
                                tell(climbReason)
                                stop()
                                return
                            end
                            index+=1
                            point=nextPoint
                            -- climbToEnd() releases all simulated keys, restores
                            -- AutoRotate and cancels the last MoveTo. Immediately
                            -- use the selected ordinary bot movement for the next point.
                            bot.walking_after_climb=false
                            uiStatus:SetText("Path bot: Climb End #"..index
                                .." complete; normal path navigation restored")
                        end
                        if point.wait_time>0 and not safeWait(point.wait_time,token) then
                            return
                        end
                        if point.wait_for_ingredient and not testMode then
                            if not collectIngredientsAtPoint(index,point,token) then return end
                        end
                        if point.wait_for_trinket and not testMode then
                            -- A blue trinket point is now a chest-loot checkpoint.
                            -- Resume only after the server reports no remaining loot
                            -- or the chest is confirmed gone/collected.
                            if not lootChestPoint(index,point,token) then return end
                        end
                        if bot.walking_after_climb and not point.climb_end then
                            bot.walking_after_climb=false
                        end
                        index+=1
                    end
                    if not bot.loop_path or testMode then break end
                until not bot.path_running or bot.token~=token or self._closed
                if bot.path_running and bot.token==token then
                    stop()
                    tell(string.format("Path finished (%d points, %d cycle%s)",
                        #bot.path_points,cycles,cycles==1 and "" or "s"))
                end
            end
            local function start(testMode)
                if bot.path_running then tell("Path already running");return end
                if #bot.path_points==0 then
                    tell("No points: stand at a location and press Create Point or T")
                    return
                end
                if library.Toggles and
                    ((library.Toggles.HOLLOWED_TyphoonFly
                        and library.Toggles.HOLLOWED_TyphoonFly.Value)
                    or (library.Toggles.HOLLOWED_SkywalkerGlide
                        and library.Toggles.HOLLOWED_SkywalkerGlide.Value)) then
                    tell("Disable Fly or Glide before running the point route")
                    return
                end
                local root,human=rootAndHuman()
                if not (root and human and human.Health>0) then
                    tell("Character not found");return
                end
                if bot.start_index<1 or bot.start_index>#bot.path_points
                    or bot.start_index%1~=0 then
                    tell("Start From Point must be between 1 and "..#bot.path_points)
                    return
                end
                if bot.path_points[bot.start_index].climb_end then
                    tell("Choose the Climb Start point, not its Climb End")
                    return
                end
                -- Running any route automatically enables No Fall for the
                -- whole run, including Test Path; stop restores prior state.
                local noFallToggle=library.Toggles and library.Toggles.HOLLOWED_NoFallDamage
                botNoFallPrevious=nil
                if noFallToggle and type(noFallToggle.SetValue)=="function" then
                    botNoFallPrevious=noFallToggle.Value==true
                    pcall(function() noFallToggle:SetValue(true) end)
                end
                bot.path_running=true
                bot.walking_after_climb=false
                vantaAlerted=setmetatable({},{__mode="k"})
                -- Check currently tracked live Vanta Black plants on start.
                local vantaESP=manager._features and manager._features.VantaBlackESP
                if vantaESP and vantaESP._known then
                    for obj in pairs(vantaESP._known) do vantaFound(obj) end
                end
                bot.token+=1
                bot.current_index=0
                local token=bot.token
                task.spawn(function() botManaRun(token) end)
                task.spawn(function()
                    local ok,err=pcall(runPath,testMode,token)
                    if not ok and bot.token==token then
                        stop()
                        tell("Path error: "..tostring(err):sub(1,170))
                    end
                end)
            end
            routeBox:AddButton("Start Path",function() start(false) end)
            routeBox:AddButton("Test Path",function() start(true) end)
            routeBox:AddButton("Stop Bot",function()
                stop()
                tell("Stopped")
            end)
            routeBox:AddLabel("Test Path: one pass, no chest claiming.")
            routeBox:AddLabel("Name + Save Path to keep recorded points.")
            refreshPaths()
            updateCount()
            self._autoChestCleanup=function()
                stop()
                destroyVisuals()
            end
        end)()
    end

    -- Infinite Yield-style Freecam: local camera movement, no character teleport.
    -- Adapted from EdgeIY/infiniteyield (MIT), with independent HOLLOWED control
    -- bindings, state restore, and teardown. No extra script is executed.
    do
        local UIS=game:GetService("UserInputService")
        local CAS=game:GetService("ContextActionService")
        local camera=nil
        local active=false
        local speed=1
        local pos=Vector3.zero
        local rotation=Vector2.zero
        local mouseDelta=Vector2.zero
        local velocity=Vector3.zero
        local panVelocity=Vector2.zero
        local keys={W=0,A=0,S=0,D=0,E=0,Q=0,Up=0,Down=0}
        local oldState=nil
        local renderName="HOLLOWED_DungeonFreecam"
        local keyName="HOLLOWED_FreecamKeyboard"
        local mouseName="HOLLOWED_FreecamMouse"
        local status=dungeonBox:AddLabel("Freecam: Off")
        local function spring(current,velocityValue,goal,frequency,dt)
            local f=frequency*2*math.pi
            local decay=math.exp(-f*dt)
            local offset=goal-current
            local nextValue=goal+(velocityValue*dt-offset*(f*dt+1))*decay
            local nextVelocity=(f*dt*(offset*f-velocityValue)+velocityValue)*decay
            return nextValue,nextVelocity
        end
        local function keyHandler(_,state,input)
            if keys[input.KeyCode.Name]~=nil then
                keys[input.KeyCode.Name]=state==Enum.UserInputState.Begin and 1 or 0
            end
            return Enum.ContextActionResult.Sink
        end
        local function mouseHandler(_,state,input)
            if state==Enum.UserInputState.Change then
                mouseDelta+=Vector2.new(-input.Delta.Y,-input.Delta.X)
            end
            return Enum.ContextActionResult.Sink
        end
        local function stop()
            if not active then return end
            active=false
            CAS:UnbindAction(keyName)
            CAS:UnbindAction(mouseName)
            RunService:UnbindFromRenderStep(renderName)
            if camera and oldState then
                pcall(function()
                    camera.CameraType=oldState.type
                    camera.CameraSubject=oldState.subject
                    camera.CFrame=oldState.cframe
                    camera.Focus=oldState.focus
                    camera.FieldOfView=oldState.fov
                end)
            end
            if oldState then
                UIS.MouseBehavior=oldState.mouseBehavior
                UIS.MouseIconEnabled=oldState.mouseIcon
            end
            oldState=nil
            table.clear(keys)
            for _,name in ipairs({"W","A","S","D","E","Q","Up","Down"}) do keys[name]=0 end
            velocity=Vector3.zero
            panVelocity=Vector2.zero
            mouseDelta=Vector2.zero
            status:SetText("Freecam: Off")
        end
        local function start()
            if active then return end
            camera=workspace.CurrentCamera
            if not camera then self:Notify("No active camera");return end
            oldState={
                type=camera.CameraType,subject=camera.CameraSubject,
                cframe=camera.CFrame,focus=camera.Focus,fov=camera.FieldOfView,
                mouseBehavior=UIS.MouseBehavior,mouseIcon=UIS.MouseIconEnabled,
            }
            pos=camera.CFrame.Position
            local pitch,yaw=camera.CFrame:ToOrientation()
            rotation=Vector2.new(pitch,yaw)
            velocity=Vector3.zero
            panVelocity=Vector2.zero
            mouseDelta=Vector2.zero
            camera.CameraType=Enum.CameraType.Scriptable
            UIS.MouseIconEnabled=true
            UIS.MouseBehavior=Enum.MouseBehavior.Default
            active=true
            CAS:BindActionAtPriority(keyName,keyHandler,false,
                Enum.ContextActionPriority.High.Value,
                Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,
                Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.Up,Enum.KeyCode.Down)
            CAS:BindActionAtPriority(mouseName,mouseHandler,false,
                Enum.ContextActionPriority.High.Value,Enum.UserInputType.MouseMovement)
            local ok,err=pcall(function()
                RunService:BindToRenderStep(renderName,Enum.RenderPriority.Camera.Value+1,function(dt)
                    if not active then return end
                    local cameraNow=workspace.CurrentCamera
                    if not cameraNow then return end
                    dt=math.min(dt,0.12)
                    local wheelSpeed=(keys.Up-keys.Down)*dt*0.75
                    if wheelSpeed~=0 then speed=math.clamp(speed+wheelSpeed,0.05,4) end
                    local target=Vector3.new(keys.D-keys.A,keys.E-keys.Q,keys.S-keys.W)
                    local shift=UIS:IsKeyDown(Enum.KeyCode.LeftShift)
                    target*=speed*(shift and 0.25 or 1)
                    velocity=select(1,spring(velocity,Vector3.zero,target,5,dt))
                    local nextPan
                    nextPan,panVelocity=spring(mouseDelta*(math.pi/64),panVelocity,Vector2.zero,5,dt)
                    mouseDelta=Vector2.zero
                    rotation+=nextPan*Vector2.new(0.75,1)*8*dt
                    rotation=Vector2.new(math.clamp(rotation.X,-math.rad(89),math.rad(89)),rotation.Y%(2*math.pi))
                    local cf=CFrame.new(pos)*CFrame.fromOrientation(rotation.X,rotation.Y,0)
                        *CFrame.new(velocity*64*dt)
                    pos=cf.Position
                    cameraNow.CameraType=Enum.CameraType.Scriptable
                    cameraNow.CFrame=cf
                    cameraNow.Focus=cf*CFrame.new(0,0,-16)
                end)
            end)
            if not ok then
                stop()
                self:Notify("Freecam failed: "..tostring(err))
                return
            end
            status:SetText("Freecam: ON | WASD move, E/Q up/down")
            self:Notify("Freecam ON: WASD, E/Q, mouse look; Shift slow, Up/Down speed")
        end
        dungeonBox:AddToggle("HOLLOWED_DungeonFreecam",{
            Text="Freecam (Infinite Yield style)",Default=false,
            Tooltip="Client camera only: WASD move, E/Q vertical, mouse look, Shift slow, arrows adjust speed",
            Callback=function(value)
                if self._closed then return end
                if value then start() else stop() end
            end,
        })
        dungeonBox:AddSlider("HOLLOWED_DungeonFreecamSpeed",{
            Text="Freecam Speed",Default=100,Min=5,Max=400,Rounding=0,
            Suffix="%",
            Callback=function(value) speed=(tonumber(value) or 100)/100 end,
        })
        dungeonBox:AddLabel("WASD: move | E/Q: up/down | Mouse: look")
        dungeonBox:AddLabel("Shift: slow | Up/Down: adjust movement speed")
        self._dungeonFreecamCleanup=stop
    end

    -- Dungeon loot-room ESP for place 115800450420681.
    -- The export shows CustomRoom modules expecting EnterDoor and EndDoor;
    -- a room matching both door markers is considerably more reliable than
    -- generic name-only "room" detection. No unreplicated room can be shown.
    do
        local enabled=false
        local distanceLimit=4000
        local records={}
        local subscriptions={}
        local tickElapsed=0
        local status=dungeonBox:AddLabel("Loot rooms: Off")
        local function isLootRoom(model)
            if not model:IsA("Model") or not model:IsDescendantOf(workspace) then return false end
            local lower=model.Name:lower():gsub("[^%a]","")
            if lower:find("lootroom",1,true) or lower=="customroom" then return true end
            -- Every exported CustomRoom template has both door assemblies.
            return model:FindFirstChild("EnterDoor")~=nil and model:FindFirstChild("EndDoor")~=nil
        end
        local function anchorFor(model)
            if model.PrimaryPart then return model.PrimaryPart end
            local door=model:FindFirstChild("EnterDoor")
            if door then
                if door:IsA("BasePart") then return door end
                local part=door:FindFirstChildWhichIsA("BasePart",true)
                if part then return part end
            end
            return model:FindFirstChildWhichIsA("BasePart",true)
        end
        local function clear()
            for _,con in ipairs(subscriptions) do con:Disconnect() end
            table.clear(subscriptions)
            for _,data in pairs(records) do
                if data.billboard then data.billboard:Destroy() end
                if data.highlight then data.highlight:Destroy() end
            end
            table.clear(records)
            tickElapsed=0
        end
        local function track(model)
            if not enabled or records[model] or not isLootRoom(model) then return end
            local part=anchorFor(model)
            if not part then return end
            local bill=Instance.new("BillboardGui")
            bill.Name="HOLLOWED_DungeonLootRoomMarker"
            bill.Adornee=part
            bill.AlwaysOnTop=true
            bill.Size=UDim2.fromOffset(180,42)
            bill.StudsOffsetWorldSpace=Vector3.new(0,7,0)
            bill.Enabled=false
            local label=Instance.new("TextLabel")
            label.BackgroundColor3=Color3.fromRGB(20,15,32)
            label.BackgroundTransparency=0.15
            label.Size=UDim2.fromScale(1,1)
            label.Font=Enum.Font.GothamBold
            label.TextSize=14
            label.TextColor3=Color3.fromRGB(241,195,255)
            label.TextStrokeTransparency=0.45
            label.Text="LOOT ROOM"
            label.Parent=bill
            bill.Parent=part
            local highlight=Instance.new("Highlight")
            highlight.Name="HOLLOWED_LootRoomHighlight"
            highlight.Adornee=model
            highlight.FillColor=Color3.fromRGB(164,75,225)
            highlight.OutlineColor=Color3.fromRGB(245,192,255)
            highlight.FillTransparency=0.85
            highlight.OutlineTransparency=0.15
            highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Enabled=false
            highlight.Parent=model
            records[model]={part=part,billboard=bill,label=label,highlight=highlight}
        end
        local function inspect(obj)
            if not enabled then return end
            if obj:IsA("Model") then
                track(obj)
                if obj.Name=="EnterDoor" or obj.Name=="EndDoor" then
                    local parent=obj.Parent
                    if parent and parent:IsA("Model") then track(parent) end
                end
            elseif obj.Name=="EnterDoor" or obj.Name=="EndDoor" then
                local parent=obj.Parent
                if parent and parent:IsA("Model") then track(parent) end
            end
        end
        local function update()
            if not enabled or self._closed then return end
            local player=Players.LocalPlayer
            local char=player and player.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            local visible=0
            local total=0
            for model,data in pairs(records) do
                if not model:IsDescendantOf(workspace) or not data.part:IsDescendantOf(workspace) then
                    data.billboard:Destroy()
                    data.highlight:Destroy()
                    records[model]=nil
                else
                    total+=1
                    local dist=root and (root.Position-data.part.Position).Magnitude or math.huge
                    local shown=dist<=distanceLimit
                    data.billboard.Enabled=shown
                    data.highlight.Enabled=shown
                    if shown then
                        visible+=1
                        data.label.Text="LOOT ROOM | "..math.floor(dist).." studs"
                    end
                end
            end
            status:SetText("Loot rooms: "..visible.." nearby / "..total.." loaded")
        end
        dungeonBox:AddToggle("HOLLOWED_DungeonLootRoomESP",{
            Text="Loot Room ESP",
            Default=false,
            Tooltip="Highlight replicated dungeon loot rooms; works only for rooms loaded on your client",
            Callback=function(value)
                clear()
                enabled=value==true
                if not enabled then status:SetText("Loot rooms: Off");return end
                subscriptions[#subscriptions+1]=workspace.DescendantAdded:Connect(function(obj)
                    -- Most dungeon descendants are unrelated geometry.
                    -- Only queue new models and known door-marker names.
                    if not (obj:IsA("Model")
                        or obj.Name=="EnterDoor" or obj.Name=="EndDoor") then return end
                    task.defer(function() if enabled then inspect(obj) end end)
                end)
                task.spawn(function()
                    for i,obj in ipairs(workspace:GetDescendants()) do
                        if not enabled or self._closed then return end
                        if obj:IsA("Model") and isLootRoom(obj) then track(obj) end
                        if i%1500==0 then task.wait() end
                    end
                    update()
                end)
            end,
        })
        dungeonBox:AddSlider("HOLLOWED_DungeonLootRange",{
            Text="Loot Room ESP Range",Default=4000,Min=100,Max=10000,
            Rounding=0,Suffix=" studs",
            Callback=function(value) distanceLimit=tonumber(value) or 4000;update() end,
        })
        dungeonBox:AddLabel("Only rooms replicated to the client can be highlighted.")
        self._maid:Give(RunService.Heartbeat:Connect(function(dt)
            if not enabled or self._closed then return end
            tickElapsed+=dt
            if tickElapsed>=1 then tickElapsed=0;update() end
        end))
        self._dungeonLootCleanup=function() enabled=false;clear() end
    end

    -- Death Rose ESP: the dungeon map tags recoverable bodies as AbyssRose
    -- and exposes the associated name through the RoseName attribute.
    -- Only currently replicated, tagged instances are shown.
    do
        local CollectionService=game:GetService("CollectionService")
        local enabled=false
        local maxRange=4000
        local elapsed=0
        local items={}
        local connections={}
        local status=dungeonBox:AddLabel("Death Roses: Off")
        local function getPart(rose)
            if rose:IsA("BasePart") then return rose end
            if rose:IsA("Model") then
                return rose.PrimaryPart or rose:FindFirstChildWhichIsA("BasePart",true)
            end
            return rose:FindFirstChildWhichIsA("BasePart",true)
        end
        local function getName(rose)
            local name=rose:GetAttribute("RoseName")
            if type(name)~="string" or name=="" then
                name=rose.Name=="AbyssRose" and "Unknown player" or rose.Name
            end
            return tostring(name)
        end
        local function remove(rose)
            local data=items[rose]
            if not data then return end
            if data.gui then data.gui:Destroy() end
            if data.highlight then data.highlight:Destroy() end
            items[rose]=nil
        end
        local function add(rose)
            if not enabled or items[rose] or not rose:IsDescendantOf(workspace)
                or not CollectionService:HasTag(rose,"AbyssRose") then return end
            local part=getPart(rose)
            if not part then return end
            local gui=Instance.new("BillboardGui")
            gui.Name="HOLLOWED_AbyssRoseESP"
            gui.Adornee=part
            gui.AlwaysOnTop=true
            gui.MaxDistance=maxRange
            gui.Size=UDim2.fromOffset(210,44)
            gui.StudsOffsetWorldSpace=Vector3.new(0,3,0)
            gui.Enabled=false
            local label=Instance.new("TextLabel")
            label.BackgroundTransparency=1
            label.Size=UDim2.fromScale(1,1)
            label.TextColor3=Color3.fromRGB(255,123,166)
            label.TextStrokeTransparency=0.15
            label.Font=Enum.Font.GothamBold
            label.TextSize=13
            label.TextWrapped=true
            label.Text="ROSE"
            label.Parent=gui
            gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
            local highlight=Instance.new("Highlight")
            highlight.Name="HOLLOWED_AbyssRoseOutline"
            highlight.Adornee=rose:IsA("Model") and rose or part
            highlight.FillColor=Color3.fromRGB(218,65,123)
            highlight.OutlineColor=Color3.fromRGB(255,168,196)
            highlight.FillTransparency=0.82
            highlight.OutlineTransparency=0
            highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Enabled=false
            highlight.Parent=part
            items[rose]={part=part,gui=gui,label=label,highlight=highlight}
        end
        local function update()
            if not enabled or self._closed then return end
            local char=Players.LocalPlayer.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            local visible=0
            local total=0
            for rose,data in pairs(items) do
                if not rose:IsDescendantOf(workspace)
                    or not CollectionService:HasTag(rose,"AbyssRose") then
                    remove(rose)
                else
                    local part=data.part
                    if not part:IsDescendantOf(workspace) then
                        part=getPart(rose)
                        if part then
                            data.part=part
                            data.gui.Adornee=part
                        else
                            remove(rose)
                        end
                    end
                    if items[rose] then
                        total+=1
                        local distance=root and (root.Position-data.part.Position).Magnitude or math.huge
                        local show=distance<=maxRange
                        data.gui.Enabled=show
                        data.highlight.Enabled=show
                        if show then
                            visible+=1
                            data.label.Text="DEATH ROSE: "..getName(rose)
                                .." ["..math.floor(distance+0.5).." studs]"
                        end
                    end
                end
            end
            status:SetText("Death Roses: "..visible.." nearby / "..total.." loaded")
        end
        local function disable()
            enabled=false
            elapsed=0
            for _,con in ipairs(connections) do con:Disconnect() end
            table.clear(connections)
            for rose in pairs(items) do remove(rose) end
            status:SetText("Death Roses: Off")
        end
        dungeonBox:AddToggle("HOLLOWED_DungeonDeathRoseESP",{
            Text="Death Rose ESP",
            Default=false,
            Tooltip="Highlight tagged AbyssRose bodies, player names and distance in the current dungeon",
            Callback=function(value)
                disable()
                if not value or self._closed then return end
                enabled=true
                connections[#connections+1]=CollectionService:GetInstanceAddedSignal("AbyssRose"):Connect(function(rose)
                    add(rose)
                end)
                connections[#connections+1]=CollectionService:GetInstanceRemovedSignal("AbyssRose"):Connect(remove)
                for _,rose in ipairs(CollectionService:GetTagged("AbyssRose")) do add(rose) end
                update()
            end,
        })
        dungeonBox:AddSlider("HOLLOWED_DungeonDeathRoseRange",{
            Text="Death Rose ESP Range",
            Default=4000,Min=50,Max=10000,Rounding=0,Suffix=" studs",
            Callback=function(value)
                maxRange=tonumber(value) or 4000
                for _,data in pairs(items) do data.gui.MaxDistance=maxRange end
                update()
            end,
        })
        dungeonBox:AddLabel("Displays roses tagged AbyssRose and their RoseName.")
        self._maid:Give(RunService.Heartbeat:Connect(function(dt)
            if not enabled or self._closed then return end
            elapsed+=dt
            if elapsed>=0.75 then elapsed=0;update() end
        end))
        self._dungeonRoseCleanup=disable
    end

    -- Experimental dungeon hazard contact suppression.
    -- The exported dungeon place does not include authoritative server damage
    -- handlers. CanTouch is local only; it is NOT server-side invulnerability.
    do
        local enabled=false
        local originals=setmetatable({},{__mode="k"})
        local onAdded=nil
        local onCharacter=nil
        local status=dungeonBox:AddLabel("No Kill Bricks: Off")
        local active=0
        local function qualifies(part)
            if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then return false end
            local player=Players.LocalPlayer
            if player and player.Character and part:IsDescendantOf(player.Character) then return false end
            local n=part.Name:lower():gsub("[^%a]","")
            -- Only explicit hazard names; don't accidentally disable all
            -- dungeon geometry or combat-created decorative spike effects.
            return n=="killbrick" or n=="killpart" or n=="deathbrick"
                or n=="deathpart" or n=="instantkill" or n=="killzone"
                or n=="lava" or n=="lavapart" or n=="acid"
                or n=="acidpool" or n=="hazard" or n=="damagepart"
        end
        local function updateStatus()
            status:SetText(enabled and ("No Kill Bricks: "..active.." local touch targets (experimental)")
                or "No Kill Bricks: Off")
        end
        local function suppress(part)
            if not enabled or not qualifies(part) or originals[part]~=nil then return end
            originals[part]=part.CanTouch and "touch" or "untouch"
            local ok=pcall(function() part.CanTouch=false end)
            if ok then active+=1 else originals[part]=nil end
            -- Do not redraw a UI label for every part in the initial scan.
        end
        local function reset()
            enabled=false
            if onAdded then onAdded:Disconnect();onAdded=nil end
            if onCharacter then onCharacter:Disconnect();onCharacter=nil end
            for part,original in pairs(originals) do
                if part.Parent then
                    pcall(function() part.CanTouch=original=="touch" end)
                end
                originals[part]=nil
            end
            active=0
            updateStatus()
        end
        dungeonBox:AddToggle("HOLLOWED_DungeonNoKillBricks",{
            Text="No Kill Bricks (Experimental)",
            Default=false,
            Tooltip="Client-side CanTouch suppression for explicitly named hazards; server damage can still occur",
            Callback=function(value)
                reset()
                if not value or self._closed then return end
                enabled=true
                onAdded=workspace.DescendantAdded:Connect(function(obj)
                    if not qualifies(obj) then return end
                    task.defer(function()
                        suppress(obj)
                        if enabled then updateStatus() end
                    end)
                end)
                onCharacter=Players.LocalPlayer.CharacterAdded:Connect(function()
                    -- Newly loaded hazard parts are tracked by DescendantAdded.
                    updateStatus()
                end)
                task.spawn(function()
                    for i,obj in ipairs(workspace:GetDescendants()) do
                        if not enabled or self._closed then return end
                        if obj:IsA("BasePart") then suppress(obj) end
                        if i%1500==0 then task.wait() end
                    end
                    updateStatus()
                    self:Notify("No Kill Bricks: client-only experiment; server hazards can still damage you")
                end)
            end,
        })
        dungeonBox:AddLabel("Disables local touch on named hazards only.")
        dungeonBox:AddLabel("Server-side damage is NOT prevented.")
        self._dungeonHazardCleanup=reset
    end

    addToggle(playerBox, "PlayerESP", "Player ESP", "Player name, distance, box and highlights")
    addToggle(ingredientBox, "HealPlantESP", "Heal Plant ESP", "Only currently replicated Heal Plants")
    addToggle(ingredientBox, "ReizokoESP", "Reizoko ESP", "Only currently replicated Reizoko")
    addToggle(ingredientBox, "VantaBlackESP", "Vanta Black ESP", "Only currently replicated Vanta Black")
    -- Independent Vanta Black proximity notifications, even with bot and ESP off.
    -- Uses only replicated instances; never claims unstreamed plants are known.
    do
        local enabled=false
        local radius=300
        local elapsed=0
        local tracked=setmetatable({},{__mode="k"})
        local announced=setmetatable({},{__mode="k"})
        local watchedConnection=nil
        local function canonicalVanta(obj)
            if not (obj and (obj:IsA("Model") or obj:IsA("BasePart"))
                and obj:IsDescendantOf(workspace)) then return nil end
            if normalizedIngredientName(obj.Name):sub(1,10)~="vantablack" then return nil end
            local parent=obj.Parent
            while parent and parent~=workspace do
                if (parent:IsA("Model") or parent:IsA("BasePart"))
                    and normalizedIngredientName(parent.Name):sub(1,10)=="vantablack" then
                    return nil
                end
                parent=parent.Parent
            end
            return obj
        end
        local function addCandidate(obj)
            local target=canonicalVanta(obj)
            if target then tracked[target]=true end
        end
        local function rescan()
            local esp=manager._features and manager._features.VantaBlackESP
            if esp and esp._known then
                for obj in pairs(esp._known) do addCandidate(obj) end
            end
            local interactions=workspace:FindFirstChild("Interactions")
            if interactions then
                for _,groupName in ipairs({"Mouse","Button"}) do
                    local group=interactions:FindFirstChild(groupName)
                    if group then
                        for _,spot in ipairs(group:GetChildren()) do
                            if spot.Name=="TrinketSpot" then
                                local value=spot:FindFirstChild("MainObj")
                                if value and value:IsA("ObjectValue") then
                                    addCandidate(value.Value)
                                end
                            end
                        end
                    end
                end
            end
        end
        local function scanNearby()
            if not enabled or self._closed then return end
            rescan()
            local char=Players.LocalPlayer.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            for obj in pairs(tracked) do
                if not obj:IsDescendantOf(workspace) then
                    tracked[obj]=nil
                    announced[obj]=nil
                else
                    local part=obj:IsA("BasePart") and obj
                        or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart",true)))
                    if part then
                        local distance=(part.Position-root.Position).Magnitude
                        if distance<=radius then
                            if not announced[obj] then
                                announced[obj]=true
                                self:Notify("Vanta Black nearby! ("..math.floor(distance).." studs)")
                                local sound=Instance.new("Sound")
                                sound.Name="HOLLOWED_VantaBlackProximity"
                                sound.SoundId="rbxassetid://6432593850"
                                sound.Volume=6
                                sound.Parent=game:GetService("SoundService")
                                pcall(function() sound:Play() end)
                                game:GetService("Debris"):AddItem(sound,5)
                            end
                        else
                            announced[obj]=nil
                        end
                    end
                end
            end
        end
        local function disable()
            enabled=false
            elapsed=0
            if watchedConnection then watchedConnection:Disconnect();watchedConnection=nil end
            table.clear(tracked)
            table.clear(announced)
        end
        ingredientBox:AddToggle("HOLLOWED_VantaBlackNotifier",{
            Text="Vanta Black Nearby Notification",
            Default=false,
            Tooltip="Notify once when a replicated Vanta Black enters your selected range, with sound",
            Callback=function(value)
                if self._closed then return end
                disable()
                enabled=value==true
                if enabled then
                    watchedConnection=workspace.DescendantAdded:Connect(addCandidate)
                    -- Initial discovery also works when Vanta Black ESP is disabled.
                    task.spawn(function()
                        for i,obj in ipairs(workspace:GetDescendants()) do
                            if not enabled or self._closed then return end
                            if (obj:IsA("Model") or obj:IsA("BasePart"))
                                and normalizedIngredientName(obj.Name):sub(1,10)=="vantablack" then
                                addCandidate(obj)
                            end
                            if i%1500==0 then task.wait() end
                        end
                        scanNearby()
                    end)
                end
            end,
        })
        ingredientBox:AddSlider("HOLLOWED_VantaBlackNotifyRange",{
            Text="Vanta Black Notify Range",Default=300,Min=25,Max=2000,
            Rounding=0,Suffix=" studs",
            Callback=function(value) radius=tonumber(value) or 300 end,
        })
        self._maid:Give(RunService.Heartbeat:Connect(function(dt)
            if not enabled or self._closed then return end
            elapsed+=dt
            if elapsed>=1.5 then elapsed=0;scanNearby() end
        end))
        self._vantaNotifyCleanup=disable
    end
    addToggle(ingredientBox, "FireRootESP", "Fire Root ESP", "Only currently replicated Fire Root")
    addToggle(ingredientBox, "BirdPlantESP", "Bird Plant ESP", "Only currently replicated Bird Plants")

    -- Long-range ingredient / item-spawn location overlay.
    -- The exported TrinketLoad client script obtains potential spawn positions
    -- from RequestSharedTable and uses RenderRequest for the actual item type.
    -- Do not misrepresent potential item positions as confirmed plant spawns.
    do
        (function()
            local enabled=false
            local generation=0
            local radius=3000
            local cap=140
            local shared=nil
            local status=ingredientBox:AddLabel("Spawn locations: Off")
            local anchors={}
            local observed={}
            local elapsed=0
            local lastCenter=nil
            local function spotKey(v)
                return string.format("%.1f/%.1f/%.1f",v.X,v.Y,v.Z)
            end
            local function removeMarker(key)
                local m=anchors[key]
                if not m then return end
                anchors[key]=nil
                if m.gui then m.gui:Destroy() end
                if m.anchor then m.anchor:Destroy() end
            end
            local function clearMarkers()
                for key in pairs(anchors) do removeMarker(key) end
            end
            local function makeMarker(key,position)
                local pg=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if not pg then return nil end
                local anchor=Instance.new("Part")
                anchor.Name="HOLLOWED_PotentialSpawnAnchor"
                anchor.Size=Vector3.new(0.2,0.2,0.2)
                anchor.Position=position
                anchor.Anchored=true
                anchor.CanCollide=false
                anchor.CanTouch=false
                anchor.CanQuery=false
                anchor.Transparency=1
                anchor.Parent=workspace
                local gui=Instance.new("BillboardGui")
                gui.Name="HOLLOWED_IngredientSpawnLocationESP"
                gui.Adornee=anchor
                gui.Size=UDim2.fromOffset(195,40)
                gui.StudsOffsetWorldSpace=Vector3.new(0,2.1,0)
                gui.AlwaysOnTop=true
                gui.MaxDistance=6000
                gui.LightInfluence=0
                local lbl=Instance.new("TextLabel")
                lbl.BackgroundTransparency=1
                lbl.Size=UDim2.fromScale(1,1)
                lbl.Font=Enum.Font.GothamBold
                lbl.TextSize=12
                lbl.TextWrapped=true
                lbl.TextStrokeTransparency=0.25
                lbl.Parent=gui
                gui.Parent=pg
                local marker={anchor=anchor,gui=gui,label=lbl}
                anchors[key]=marker
                return marker
            end
            local function collectObserved()
                local interactions=workspace:FindFirstChild("Interactions")
                if not interactions then return end
                local plants=game:GetService("ReplicatedStorage"):FindFirstChild("Models")
                plants=plants and plants:FindFirstChild("Plants")
                if not plants then return end
                for _,folderName in ipairs({"Mouse","Button"}) do
                    local folder=interactions:FindFirstChild(folderName)
                    if folder then
                        for _,spot in ipairs(folder:GetChildren()) do
                            if spot:IsA("BasePart") and spot.Name=="TrinketSpot" then
                                local val=spot:FindFirstChild("MainObj")
                                local obj=val and val:IsA("ObjectValue") and val.Value
                                if obj and plants:FindFirstChild(obj.Name) then
                                    observed[spotKey(spot.Position)]={position=spot.Position,name=obj.Name}
                                end
                            end
                        end
                    end
                end
            end
            local function refresh()
                if not enabled then return end
                local root=Players.LocalPlayer.Character
                root=root and root:FindFirstChild("HumanoidRootPart")
                if not root then clearMarkers();return end
                local center=root.Position
                collectObserved()
                local candidates={}
                local unique={}
                local function add(position,plantName)
                    if typeof(position)~="Vector3" then return end
                    local distance=(position-center).Magnitude
                    if distance>radius then return end
                    local key=spotKey(position)
                    local old=unique[key]
                    if old then
                        if plantName then old.plant=plantName end
                        return
                    end
                    local entry={key=key,position=position,distance=distance,plant=plantName}
                    unique[key]=entry
                    candidates[#candidates+1]=entry
                end
                if type(shared)=="table" then
                    local cx=math.floor(center.X/100)
                    local cz=math.floor(center.Z/100)
                    local cells=math.ceil(radius/100)+1
                    for x=cx-cells,cx+cells do
                        for z=cz-cells,cz+cells do
                            local batch=shared[x.."/"..z]
                            if type(batch)=="table" then
                                for _,position in pairs(batch) do add(position,nil) end
                            end
                        end
                    end
                end
                for _,record in pairs(observed) do
                    add(record.position,record.name)
                end
                table.sort(candidates,function(a,b) return a.distance<b.distance end)
                local visible={}
                local count=math.min(cap,#candidates)
                for i=1,count do
                    local entry=candidates[i]
                    visible[entry.key]=true
                    local m=anchors[entry.key] or makeMarker(entry.key,entry.position)
                    if m then
                        m.label.Text=entry.plant
                            and ("Observed plant spot: "..entry.plant.." ["..math.floor(entry.distance).." studs]")
                            or ("Potential item spawn ["..math.floor(entry.distance).." studs]")
                        m.label.TextColor3=entry.plant
                            and Color3.fromRGB(90,255,170)
                            or Color3.fromRGB(255,215,95)
                    end
                end
                for key in pairs(anchors) do
                    if not visible[key] then removeMarker(key) end
                end
                status:SetText(string.format("Spawn locations: %d visible / %d in range (possible item + observed plants)",count,#candidates))
            end
            ingredientBox:AddToggle("HOLLOWED_IngredientSpawnLocationESP",{
                Text="Ingredient / Item Spawn Locations",
                Default=false,
                Tooltip="Yellow: possible item spawns, including trinkets. Green: ingredient spot actually observed this session. Not a guarantee that a plant will spawn.",
                Callback=function(value)
                    enabled=value==true
                    generation+=1
                    local myGeneration=generation
                    if not enabled then
                        clearMarkers()
                        status:SetText("Spawn locations: Off")
                        return
                    end
                    status:SetText("Spawn locations: requesting known item coordinates...")
                    task.spawn(function()
                        if shared==nil then
                            local ok,result=pcall(function()
                                local folder=workspace:WaitForChild("ItemSpawns",6)
                                local trinket=folder and folder:WaitForChild("Trinket",6)
                                local call=trinket and trinket:WaitForChild("Call",6)
                                return call and call:InvokeServer("RequestSharedTable")
                            end)
                            if ok and type(result)=="table" then shared=result end
                        end
                        if enabled and myGeneration==generation then
                            if type(shared)~="table" then
                                status:SetText("Spawn locations: coordinate table unavailable; observed plants only")
                            end
                            refresh()
                        end
                    end)
                end,
            })
            ingredientBox:AddSlider("HOLLOWED_IngredientSpawnRange",{
                Text="Spawn ESP Range (studs)",
                Default=3000,Min=500,Max=6000,Rounding=0,
                Callback=function(value)
                    radius=math.clamp(tonumber(value) or 3000,500,6000)
                    if enabled then refresh() end
                end,
            })
            self._maid:Give(RunService.Heartbeat:Connect(function(dt)
                if self._closed or not enabled then return end
                elapsed+=dt
                if elapsed<2.5 then return end
                elapsed=0
                refresh()
            end))
            self._ingredientSpawnCleanup=function()
                enabled=false
                generation+=1
                clearMarkers()
            end
        end)()
    end

    self._manaRun=DirectionalManaRun.new(function(msg)
        if not self._closed then self:Notify(msg) end
    end)
    -- Separate function scope: flight feature locals must not consume
    -- Window.new's Luau register budget (max 200 local registers).
    do
        (function()
    -- Client-side experimental Skywalker flight state. Keep the two Typhoon
    -- NumberValues at 100 and ForceTyphoonWings BoolValue true while flying.
    -- Motion still uses the existing local velocity controller; these values
    -- do not grant any server-authorized Skywalker ability.
    local flyEnabled=false
    local glideTurnOff=nil
    local flyTracked={}
    local flySpeed=40
    local flyCharacter=nil
    local flyHumanoid=nil
    local flyRoot=nil
    local flyAttachment=nil
    local flyVelocity=nil
    local flyOrientation=nil
    local flyOriginal=nil
    local flyWindowFocused=true
    local flyStatus={SetText=function() end}
    local function flyStopMotion()
        if flyVelocity then
            pcall(function() flyVelocity:Destroy() end)
            flyVelocity=nil
        end
        if flyOrientation then
            pcall(function() flyOrientation:Destroy() end)
            flyOrientation=nil
        end
        if flyAttachment then
            pcall(function() flyAttachment:Destroy() end)
            flyAttachment=nil
        end
        if flyHumanoid and flyHumanoid.Parent and flyOriginal then
            pcall(function()
                -- Never undo the game's current ragdoll / knockback state.
                if not flyHumanoid.PlatformStand
                    and flyHumanoid:GetState()~=Enum.HumanoidStateType.Physics then
                    flyHumanoid.AutoRotate=flyOriginal.autoRotate
                end
            end)
        end
        flyCharacter=nil
        flyHumanoid=nil
        flyRoot=nil
        flyOriginal=nil
    end
    local function flyRestore()
        flyEnabled=false
        flyStopMotion()
        for instance,record in pairs(flyTracked) do
            pcall(function()
                if record.created then
                    instance:Destroy()
                elseif instance.Parent then
                    instance.Value=record.original
                end
            end)
            flyTracked[instance]=nil
        end
        flyStatus:SetText("Fly: Off")
    end
    local function flySet(instance,created,targetValue)
        if not flyTracked[instance] then
            flyTracked[instance]={created=created,original=instance.Value}
        end
        if instance.Value~=targetValue then instance.Value=targetValue end
    end
    local function flyApply(character)
        if not flyEnabled or not character or not character.Parent then return end
        local forceWings=character:FindFirstChild("ForceTyphoonWings")
        if forceWings and not forceWings:IsA("BoolValue") then
            flyStatus:SetText("Fly: ForceTyphoonWings is not a BoolValue")
            return
        end
        if not forceWings then
            forceWings=Instance.new("BoolValue")
            forceWings.Name="ForceTyphoonWings"
            forceWings.Value=true
            flySet(forceWings,true,true)
            forceWings.Parent=character
        else
            flySet(forceWings,false,true)
        end
        local timer=character:FindFirstChild("TyphoonWingsTime")
        if timer and not timer:IsA("NumberValue") then
            flyStatus:SetText("Fly: TyphoonWingsTime is not a NumberValue")
            return
        end
        if not timer then
            timer=Instance.new("NumberValue")
            timer.Name="TyphoonWingsTime"
            timer.Value=100
            flySet(timer,true,100)
            timer.Parent=character
        else
            flySet(timer,false,100)
        end
        local maxFly=timer:FindFirstChild("MaxFly")
        if maxFly and not maxFly:IsA("NumberValue") then
            flyStatus:SetText("Fly: MaxFly is not a NumberValue")
            return
        end
        if not maxFly then
            maxFly=Instance.new("NumberValue")
            maxFly.Name="MaxFly"
            maxFly.Value=100
            flySet(maxFly,true,100)
            maxFly.Parent=timer
        else
            flySet(maxFly,false,100)
        end
        flyStatus:SetText("Fly: ON | "..math.floor(flySpeed).." speed | Wings true / 100 / 100 (local)")
    end
    local function flyStartMotion(character)
        if not flyEnabled or not character or not character.Parent then return false end
        if flyCharacter==character and flyVelocity and flyVelocity.Parent then return true end
        local human=character:FindFirstChildOfClass("Humanoid")
        local root=character:FindFirstChild("HumanoidRootPart")
        if not (human and root and human.Health>0 and not root.Anchored) then
            return false
        end
        local ragdoll=character:FindFirstChild("Ragdoll")
        if human.PlatformStand
            or human:GetState()==Enum.HumanoidStateType.Physics
            or (ragdoll and ragdoll:IsA("BoolValue") and ragdoll.Value) then
            return false
        end
        flyStopMotion()
        flyCharacter=character
        flyHumanoid=human
        flyRoot=root
        flyOriginal={autoRotate=human.AutoRotate}
        local ok,reason=pcall(function()
            local attach=Instance.new("Attachment")
            attach.Name="HOLLOWED_FlyAttachment"
            attach.Parent=root
            flyAttachment=attach
            local velocity=Instance.new("LinearVelocity")
            velocity.Name="HOLLOWED_FlyVelocity"
            velocity.Attachment0=attach
            velocity.RelativeTo=Enum.ActuatorRelativeTo.World
            velocity.VelocityConstraintMode=Enum.VelocityConstraintMode.Vector
            velocity.ForceLimitsEnabled=false
            velocity.VectorVelocity=Vector3.zero
            velocity.Parent=root
            flyVelocity=velocity
            local orientation=Instance.new("AlignOrientation")
            orientation.Name="HOLLOWED_FlyOrientation"
            orientation.Mode=Enum.OrientationAlignmentMode.OneAttachment
            orientation.Attachment0=attach
            orientation.RigidityEnabled=false
            orientation.MaxTorque=100000
            orientation.Responsiveness=12
            orientation.Parent=root
            flyOrientation=orientation
            -- Keep the game's humanoid state machine in control: PlatformStand
            -- can overlap with its PlatformStanding/Physics recovery handlers.
            human.AutoRotate=false
        end)
        if not ok then
            flyStopMotion()
            flyStatus:SetText("Fly: setup failed - "..tostring(reason):sub(1,70))
            return false
        end
        return true
    end
    local function flyTick()
        if not flyEnabled or self._closed then return end
        local character=Players.LocalPlayer.Character
        if character~=flyCharacter or not flyVelocity or not flyVelocity.Parent then
            if not flyStartMotion(character) then return end
        end
        local human=flyHumanoid
        local root=flyRoot
        if not (human and root and human.Parent and root.Parent and human.Health>0) then
            flyStopMotion()
            return
        end
        -- Suspend constraints while the game owns Physics / ragdoll / anchored
        -- movement instead of fighting its recovery positioning.
        local ragdoll=character:FindFirstChild("Ragdoll")
        local stun=character:FindFirstChild("Stun")
        local blocked=root.Anchored or human.PlatformStand
            or human:GetState()==Enum.HumanoidStateType.Physics
            or (ragdoll and ragdoll:IsA("BoolValue") and ragdoll.Value)
            or (stun and stun:IsA("BoolValue") and stun.Value)
        if blocked then
            flyVelocity.Enabled=false
            if flyOrientation then flyOrientation.Enabled=false end
            return
        end
        flyVelocity.Enabled=true
        if flyOrientation then flyOrientation.Enabled=true end
        local camera=workspace.CurrentCamera
        local look=camera and camera.CFrame.LookVector or root.CFrame.LookVector
        local planarLook=Vector3.new(look.X,0,look.Z)
        if planarLook.Magnitude<=0.01 then
            local rootLook=root.CFrame.LookVector
            planarLook=Vector3.new(rootLook.X,0,rootLook.Z)
        end
        planarLook=planarLook.Magnitude>0.01 and planarLook.Unit or Vector3.new(0,0,-1)
        local planarRight=Vector3.new(-planarLook.Z,0,planarLook.X)
        -- These inputs are independent of G (mana) and MouseButton1 (M1).
        local canMove=flyWindowFocused and not UserInputService:GetFocusedTextBox()
        local move=Vector3.zero
        if canMove then
            local forward=(UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
                -(UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            local side=(UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
                -(UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            local vertical=(UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
                -((UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) and 1 or 0)
            move=planarLook*forward+planarRight*side+Vector3.new(0,vertical,0)
        end
        if move.Magnitude>1 then move=move.Unit end
        flyVelocity.VectorVelocity=move*flySpeed
        if flyOrientation then
            flyOrientation.CFrame=CFrame.lookAt(Vector3.zero,planarLook)
        end
    end
    -- Fly controls removed. Controller remains inactive.
    self._maid:Give(Players.LocalPlayer.CharacterAdded:Connect(function(character)
        if flyEnabled then
            flyStopMotion()
            task.defer(function()
                if flyEnabled and not self._closed then flyApply(character) end
            end)
        end
    end))
    self._maid:Give(UserInputService.WindowFocusReleased:Connect(function()
        flyWindowFocused=false
        if flyVelocity then flyVelocity.VectorVelocity=Vector3.zero end
    end))
    self._maid:Give(UserInputService.WindowFocused:Connect(function()
        flyWindowFocused=true
    end))
    local flyCheckElapsed=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if not flyEnabled or self._closed then return end
        flyTick()
        flyCheckElapsed+=dt
        if flyCheckElapsed<0.7 then return end
        flyCheckElapsed=0
        flyApply(Players.LocalPlayer.Character)
    end))
    self._flyCleanup=flyRestore

    -- Experimental local glide modeled on the exported game's
    -- ClientVFX.EventCalls.TyphoonWingsEffect / StartGlide:
    -- forward 35 studs/sec, downward 5 studs/sec, limited 8 sec,
    -- stops near the ground or when stunned. It does NOT send SKFly,
    -- grant a class or override server-side movement validation.
    do -- Restrict Glide locals to this block; prevents Luau 200-register overflow
    local glideEnabled=false
    local glideActive=false
    local glideVelocity=nil
    local glideAttachment=nil
    local glideRoot=nil
    local glideHuman=nil
    local glideCharacter=nil
    local glideStartTime=0
    local glideLastStop=-1e9
    local glideDuration=8
    local glideLastDisplay=0
    local glideTracks={}
    local glideState={}
    local glideStatus={SetText=function() end}
    local function glideRestoreState()
        for instance,record in pairs(glideState) do
            pcall(function()
                if record.created then
                    instance:Destroy()
                elseif instance.Parent then
                    instance.Value=record.original
                end
            end)
            glideState[instance]=nil
        end
    end
    local function glideSet(instance,created,value)
        if not glideState[instance] then
            glideState[instance]={created=created,original=instance.Value}
        end
        instance.Value=value
    end
    local function glideEnsureState(char,remaining)
        if not (char and char.Parent) then return end
        local flag=char:FindFirstChild("ForceTyphoonWings")
        if flag and not flag:IsA("BoolValue") then return end
        if not flag then
            flag=Instance.new("BoolValue")
            flag.Name="ForceTyphoonWings"
            glideSet(flag,true,true)
            flag.Parent=char
        else
            glideSet(flag,false,true)
        end
        local timer=char:FindFirstChild("TyphoonWingsTime")
        if timer and not timer:IsA("NumberValue") then return end
        if not timer then
            timer=Instance.new("NumberValue")
            timer.Name="TyphoonWingsTime"
            glideSet(timer,true,remaining)
            timer.Parent=char
        else
            glideSet(timer,false,remaining)
        end
        local maxFly=timer:FindFirstChild("MaxFly")
        if maxFly and not maxFly:IsA("NumberValue") then return end
        if not maxFly then
            maxFly=Instance.new("NumberValue")
            maxFly.Name="MaxFly"
            glideSet(maxFly,true,glideDuration)
            maxFly.Parent=timer
        else
            glideSet(maxFly,false,glideDuration)
        end
    end
    local function glideStop(reason)
        local wasActive=glideActive
        glideActive=false
        if glideVelocity then
            pcall(function() glideVelocity:Destroy() end)
            glideVelocity=nil
        end
        if glideAttachment then
            pcall(function() glideAttachment:Destroy() end)
            glideAttachment=nil
        end
        for _,track in ipairs(glideTracks) do
            pcall(function() track:Stop(0.2) end)
        end
        table.clear(glideTracks)
        glideRoot=nil
        glideHuman=nil
        glideCharacter=nil
        glideRestoreState()
        if wasActive then glideLastStop=os.clock() end
        if glideEnabled then
            glideStatus:SetText("Skywalker Glide: "..(reason or "Ready — jump, then Space"))
        else
            glideStatus:SetText("Skywalker Glide: Off")
        end
    end
    local function glideRayParams(char)
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={char}
        params.RespectCanCollide=true
        return params
    end
    local function glideNearGround(root,char)
        return workspace:Raycast(root.Position,Vector3.new(0,-6,0),glideRayParams(char))~=nil
    end
    local function glideIsBlocked(char)
        for _,name in ipairs({"Stun","Ragdoll","Dead"}) do
            local state=char:FindFirstChild(name)
            if state then
                if state:IsA("BoolValue") and state.Value then return true end
                if (state:IsA("NumberValue") or state:IsA("IntValue"))
                    and state.Value>0 then return true end
            end
        end
        return false
    end
    local function glideTryStart()
        if not glideEnabled or glideActive or self._closed then return end
        if os.clock()-glideLastStop<2 then
            glideStatus:SetText("Skywalker Glide: 2-second reset")
            return
        end
        local char=Players.LocalPlayer.Character
        local human=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not (human and root and human.Health>0 and not root.Anchored) then
            glideStatus:SetText("Skywalker Glide: Character unavailable")
            return
        end
        if glideIsBlocked(char) then
            glideStatus:SetText("Skywalker Glide: Blocked by character state")
            return
        end
        if human.FloorMaterial~=Enum.Material.Air or glideNearGround(root,char) then
            glideStatus:SetText("Skywalker Glide: Jump into open air, press Space again")
            return
        end
        local tempAttachment=nil
        local tempVelocity=nil
        local ok,err=pcall(function()
            local attach=root:FindFirstChild("RootAttachment")
            if not attach then
                attach=Instance.new("Attachment")
                attach.Name="HOLLOWED_GlideAttachment"
                attach.Parent=root
                tempAttachment=attach
            end
            tempVelocity=Instance.new("LinearVelocity")
            tempVelocity.Name="HOLLOWED_SkywalkerGlide"
            tempVelocity.Attachment0=attach
            tempVelocity.RelativeTo=Enum.ActuatorRelativeTo.World
            tempVelocity.VelocityConstraintMode=Enum.VelocityConstraintMode.Vector
            tempVelocity.ForceLimitsEnabled=true
            -- Original Skywalker starts at 3000 and gradually increases force
            -- to 9000 over one second. This is local movement only.
            tempVelocity.MaxForce=3000
            tempVelocity.VectorVelocity=root.CFrame.LookVector*35-Vector3.new(0,5,0)
            tempVelocity.Parent=root
        end)
        if not ok then
            if tempVelocity then pcall(function() tempVelocity:Destroy() end) end
            if tempAttachment then pcall(function() tempAttachment:Destroy() end) end
            glideStatus:SetText("Skywalker Glide: Setup failed "..tostring(err):sub(1,55))
            return
        end
        glideCharacter=char
        glideRoot=root
        glideHuman=human
        glideVelocity=tempVelocity
        glideAttachment=tempAttachment
        glideStartTime=os.clock()
        glideLastDisplay=0
        glideActive=true
        glideEnsureState(char,glideDuration)
        -- Play the existing Skywalker flight animations where available.
        pcall(function()
            local animations=game:GetService("ReplicatedStorage"):FindFirstChild("Animations")
            local folder=animations and animations:FindFirstChild("Character")
            local animator=human:FindFirstChildOfClass("Animator")
            if folder then
                for _,name in ipairs({"SkyWalkerWingsFly","SkyWalkerWingsLoop"}) do
                    local animation=folder:FindFirstChild(name)
                    if animation then
                        local track=animator and animator:LoadAnimation(animation)
                            or human:LoadAnimation(animation)
                        track:Play(0.2)
                        table.insert(glideTracks,track)
                    end
                end
            end
        end)
        glideStatus:SetText("Skywalker Glide: Forward glide active")
    end
    glideTurnOff=function()
        local toggle=library.Toggles and library.Toggles.HOLLOWED_SkywalkerGlide
        if toggle and toggle.Value then
            toggle:SetValue(false)
        elseif glideEnabled then
            glideEnabled=false
            glideStop("Stopped")
        end
    end
    -- Skywalker Glide controls removed. Controller remains inactive.
    self._maid:Give(UserInputService.InputBegan:Connect(function(input,processed)
        if not glideEnabled or self._closed or processed then return end
        if input.KeyCode~=Enum.KeyCode.Space then return end
        if UserInputService:GetFocusedTextBox() then return end
        if glideActive then
            glideStop("Stopped by Space")
        else
            glideTryStart()
        end
    end))
    self._maid:Give(Players.LocalPlayer.CharacterAdded:Connect(function()
        if glideActive then glideStop("Respawned — ready") end
    end))
    self._maid:Give(RunService.Heartbeat:Connect(function()
        if not glideEnabled or not glideActive or self._closed then return end
        local char=glideCharacter
        local human=glideHuman
        local root=glideRoot
        local elapsed=os.clock()-glideStartTime
        local remaining=glideDuration-elapsed
        if not char or Players.LocalPlayer.Character~=char
            or not root or not root.Parent or not human or human.Health<=0 then
            glideStop("Character changed")
            return
        end
        if glideIsBlocked(char) then
            glideStop("Interrupted by character state")
            return
        end
        if remaining<=0 then
            glideStop("Duration reached — ready after 2 seconds")
            return
        end
        if human.FloorMaterial~=Enum.Material.Air or glideNearGround(root,char) then
            glideStop("Ground reached")
            return
        end
        if not glideVelocity or not glideVelocity.Parent then
            glideStop("Movement constraint removed")
            return
        end
        -- Heartbeat ramp avoids spawning a separate tween/loop per glide.
        -- Do not overwrite or imitate the server's Skywalker authorization.
        glideVelocity.MaxForce=3000+6000*math.clamp(elapsed,0,1)
        glideVelocity.VectorVelocity=root.CFrame.LookVector*35-Vector3.new(0,5,0)
        if os.clock()-glideLastDisplay>=0.25 then
            glideEnsureState(char,remaining)
            glideStatus:SetText("Skywalker Glide: "..string.format("%.1f",remaining).." s remaining")
            glideLastDisplay=os.clock()
        end
    end))
    self._glideCleanup=function()
        glideEnabled=false
        glideStop()
    end
    end -- Skywalker Glide local scope

        end)()
    end

    addToggle(movementBox, "InfiniteYieldNoclip", "Noclip",
        "Continuously disables collision on your character locally; server collision checks may still apply")
    movementBox:AddToggle("HOLLOWED_DirectionalManaRun", {
        Text="Directional Mana Run",
        Default=false,
        Callback=function(enabled)
            if self._closed then return end
            if enabled then
                if not self._manaRun:Enable() then
                    local t=library.Toggles and library.Toggles.HOLLOWED_DirectionalManaRun
                    if t then t:SetValue(false) end
                end
            else
                self._manaRun:Disable()
            end
        end,
    })
    -- Experimental client-side No Stun. The decompiled Animate script checks
    -- Character.Stun.Value == true. This only clears a locally visible BoolValue;
    -- server-enforced combat/movement locks are not affected.
    local noStunEnabled=false
    local noStunConnections={}
    local noStunWatched=nil
    local noStunCharacter=nil
    local noStunClearCount=0
    local noStunStatus={SetText=function() end}
    local function clearNoStunConnections()
        for _,conn in ipairs(noStunConnections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(noStunConnections)
        noStunWatched=nil
        noStunCharacter=nil
    end
    local function watchStunValue(value)
        if not noStunEnabled or not value or value.Name~="Stun"
            or not value:IsA("BoolValue") or value~=noStunCharacter:FindFirstChild("Stun") then return end
        if noStunWatched==value then return end
        noStunWatched=value
        local function clearStun()
            if not noStunEnabled or noStunWatched~=value or not value.Parent then return end
            if value.Value then
                local ok=pcall(function() value.Value=false end)
                if ok then
                    noStunClearCount+=1
                    noStunStatus:SetText("No Stun: local reset #" .. noStunClearCount
                        .. " (server restrictions may remain)")
                end
            end
        end
        noStunConnections[#noStunConnections+1]=value:GetPropertyChangedSignal("Value"):Connect(clearStun)
        clearStun()
    end
    local function attachNoStun(character)
        clearNoStunConnections()
        if not noStunEnabled or not character then return end
        noStunCharacter=character
        noStunConnections[#noStunConnections+1]=character.ChildAdded:Connect(function(child)
            if child.Name=="Stun" and child:IsA("BoolValue") then
                watchStunValue(child)
            end
        end)
        noStunConnections[#noStunConnections+1]=character.ChildRemoved:Connect(function(child)
            if child==noStunWatched then
                noStunWatched=nil
            end
        end)
        watchStunValue(character:FindFirstChild("Stun"))
    end
    local noStunPlayer=game:GetService("Players").LocalPlayer
    movementBox:AddToggle("HOLLOWED_NoStun",{
        Text="No Stun (Experimental)",
        Default=false,
        Tooltip="Attempts to clear the local character Stun BoolValue. Does not bypass server stun.",
        Callback=function(enabled)
            if self._closed then return end
            noStunEnabled=enabled==true
            if noStunEnabled then
                noStunClearCount=0
                attachNoStun(noStunPlayer and noStunPlayer.Character)
                noStunStatus:SetText("No Stun: monitoring local Stun BoolValue")
            else
                clearNoStunConnections()
                noStunStatus:SetText("No Stun: off")
            end
        end,
    })
    local noStunRespawn=noStunPlayer.CharacterAdded:Connect(function(character)
        if noStunEnabled then attachNoStun(character) end
    end)
    self._noStunCleanup=function()
        noStunEnabled=false
        clearNoStunConnections()
        noStunRespawn:Disconnect()
    end
    -- Climb Speed Boost uses the live character's ClimbSpeed NumberValue.
    -- The template in StarterCharacterScripts provides the default (10),
    -- but only the live character value can influence its local controller.
    local climbSpeedPlayer=game:GetService("Players").LocalPlayer
    local climbSpeedEnabled=false
    local climbSpeedAmount=10
    local climbSpeedOriginals=setmetatable({},{__mode="k"})
    local climbSpeedCharacterConnection=nil
    local climbSpeedValueConnection=nil
    local climbSpeedStatus={SetText=function() end}
    local function climbSpeedDisconnectValue()
        if climbSpeedValueConnection then
            climbSpeedValueConnection:Disconnect()
            climbSpeedValueConnection=nil
        end
    end
    local function climbSpeedRestore()
        climbSpeedDisconnectValue()
        for value,original in pairs(climbSpeedOriginals) do
            if value.Parent and value:IsA("NumberValue") then
                pcall(function() value.Value=original end)
            end
            climbSpeedOriginals[value]=nil
        end
    end
    local function climbSpeedAttach(character)
        climbSpeedDisconnectValue()
        if climbSpeedCharacterConnection then
            climbSpeedCharacterConnection:Disconnect()
            climbSpeedCharacterConnection=nil
        end
        if not climbSpeedEnabled or not character then return end
        local function apply(value)
            if not climbSpeedEnabled or not value or value.Name~="ClimbSpeed"
                or not value:IsA("NumberValue") then return end
            if climbSpeedOriginals[value]==nil then
                climbSpeedOriginals[value]=value.Value
            end
            value.Value=climbSpeedAmount
            climbSpeedStatus:SetText("Climb Speed Boost: "..tostring(climbSpeedAmount)
                .." (local value applied)")
            climbSpeedDisconnectValue()
            -- Follow server/template resets without creating a polling loop.
            climbSpeedValueConnection=value:GetPropertyChangedSignal("Value"):Connect(function()
                if not climbSpeedEnabled or not value.Parent then return end
                if value.Value~=climbSpeedAmount then
                    climbSpeedOriginals[value]=value.Value
                    value.Value=climbSpeedAmount
                end
            end)
        end
        climbSpeedCharacterConnection=character.ChildAdded:Connect(function(child)
            if child.Name=="ClimbSpeed" then apply(child) end
        end)
        local existing=character:FindFirstChild("ClimbSpeed")
        if existing then apply(existing) else
            climbSpeedStatus:SetText("Climb Speed Boost: waiting for character value")
        end
    end
    movementBox:AddToggle("HOLLOWED_ClimbSpeedBoost",{
        Text="Climb Speed Boost",
        Default=false,
        Tooltip="Overrides your local character ClimbSpeed NumberValue. Server may correct movement.",
        Callback=function(enabled)
            if self._closed then return end
            climbSpeedEnabled=enabled==true
            if climbSpeedEnabled then
                climbSpeedAttach(climbSpeedPlayer.Character)
            else
                if climbSpeedCharacterConnection then
                    climbSpeedCharacterConnection:Disconnect()
                    climbSpeedCharacterConnection=nil
                end
                climbSpeedRestore()
                climbSpeedStatus:SetText("Climb Speed Boost: off")
            end
        end,
    })
    movementBox:AddSlider("HOLLOWED_ClimbSpeedValue",{
        Text="Climb Speed",
        Default=10,Min=1,Max=100,Rounding=0,
        Tooltip="Default 10. Applies while Climb Speed Boost is enabled.",
        Callback=function(value)
            climbSpeedAmount=math.clamp(tonumber(value) or 10,1,100)
            if climbSpeedEnabled and not self._closed then
                climbSpeedAttach(climbSpeedPlayer.Character)
            end
        end,
    })
    self._maid:Give(climbSpeedPlayer.CharacterAdded:Connect(function(character)
        if climbSpeedEnabled then climbSpeedAttach(character) end
    end))
    self._climbSpeedCleanup=function()
        climbSpeedEnabled=false
        if climbSpeedCharacterConnection then
            climbSpeedCharacterConnection:Disconnect()
            climbSpeedCharacterConnection=nil
        end
        climbSpeedRestore()
    end
    -- Movement Speed Boost (client-side): change Humanoid.WalkSpeed, not ClimbSpeed.
    -- Preserve the pre-toggle speed, restore it on disable, and attach after respawn.
    local speedBoostPlayer=game:GetService("Players").LocalPlayer
    local speedBoostEnabled=false
    local speedBoostAmount=24
    local speedBoostOriginals=setmetatable({},{__mode="k"})
    local speedBoostValueConnection=nil
    local speedBoostCurrentHumanoid=nil
    local speedBoostApplying=false
    local function speedBoostDisconnect()
        if speedBoostValueConnection then
            speedBoostValueConnection:Disconnect()
            speedBoostValueConnection=nil
        end
        speedBoostCurrentHumanoid=nil
    end
    local function speedBoostRestore()
        speedBoostDisconnect()
        for humanoid,original in pairs(speedBoostOriginals) do
            if humanoid.Parent then
                pcall(function() humanoid.WalkSpeed=original end)
            end
            speedBoostOriginals[humanoid]=nil
        end
    end
    local function speedBoostApply(humanoid)
        if not speedBoostEnabled or not humanoid or not humanoid:IsA("Humanoid") then return end
        if speedBoostOriginals[humanoid]==nil then
            speedBoostOriginals[humanoid]=humanoid.WalkSpeed
        end
        speedBoostApplying=true
        humanoid.WalkSpeed=speedBoostAmount
        speedBoostApplying=false
        if speedBoostCurrentHumanoid==humanoid then return end
        speedBoostDisconnect()
        speedBoostCurrentHumanoid=humanoid
        speedBoostValueConnection=humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            if not speedBoostEnabled or not humanoid.Parent or speedBoostApplying then return end
            if humanoid.WalkSpeed~=speedBoostAmount then
                speedBoostApplying=true
                humanoid.WalkSpeed=speedBoostAmount
                speedBoostApplying=false
            end
        end)
    end
    local function speedBoostAttach(character)
        speedBoostDisconnect()
        if not speedBoostEnabled or not character then return end
        local humanoid=character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            speedBoostApply(humanoid)
        else
            task.spawn(function()
                local found=character:WaitForChild("Humanoid",10)
                if speedBoostEnabled and character==speedBoostPlayer.Character then
                    speedBoostApply(found)
                end
            end)
        end
    end
    movementBox:AddToggle("HOLLOWED_SpeedBoost",{
        Text="Speed Boost",
        Default=false,
        Tooltip="Adjusts local running/walking speed. The game server may override movement.",
        Callback=function(enabled)
            if self._closed then return end
            speedBoostEnabled=enabled==true
            if speedBoostEnabled then
                speedBoostAttach(speedBoostPlayer.Character)
            else
                speedBoostRestore()
            end
        end,
    })
    movementBox:AddSlider("HOLLOWED_SpeedBoostValue",{
        Text="Movement Speed",
        Default=24,Min=16,Max=145,Rounding=0,
        Tooltip="Normal Roblox speed is 16. Applies while Speed Boost is enabled.",
        Callback=function(value)
            speedBoostAmount=math.clamp(tonumber(value) or 24,16,145)
            if speedBoostEnabled and not self._closed then
                speedBoostApply(speedBoostCurrentHumanoid
                    or (speedBoostPlayer.Character and speedBoostPlayer.Character:FindFirstChildOfClass("Humanoid")))
            end
        end,
    })
    self._maid:Give(speedBoostPlayer.CharacterAdded:Connect(function(character)
        if speedBoostEnabled then speedBoostAttach(character) end
    end))
    self._speedBoostCleanup=function()
        speedBoostEnabled=false
        speedBoostRestore()
    end
    -- Experimental No Fall: exact CharEvent("FallDamage") interception.
    -- Only one source pathway (water entry) was confirmed in the decompilation.
    local noFallPlayer=game:GetService("Players").LocalPlayer
    local noFallState=nil
    local noFallStatus={SetText=function() end}
    local function getNoFallHookState()
        local environment=_G
        if type(getgenv)=="function" then
            local ok,result=pcall(getgenv)
            if ok and type(result)=="table" then environment=result end
        end
        local state=rawget(environment,"HOLLOWED_NoFallHook_v1")
        if state then return state end
        state={enabled=false,intercepted=0,installed=false}
        rawset(environment,"HOLLOWED_NoFallHook_v1",state)
        return state
    end
    local function installNoFallHook()
        local state=getNoFallHookState()
        noFallState=state
        if state.installed then return true end
        if type(hookmetamethod)~="function" or type(getnamecallmethod)~="function" then
            return false,"executor does not expose namecall hooks"
        end
        local previous
        local function intercept(target,...)
            if state.enabled and getnamecallmethod()=="FireServer"
                and typeof(target)=="Instance" and target.Name=="CharEvent"
                and target.Parent==noFallPlayer.Character then
                local action=select(1,...)
                if action=="FallDamage" then
                    state.intercepted+=1
                    return nil
                end
            end
            return previous(target,...)
        end
        local wrapper=type(newcclosure)=="function" and newcclosure(intercept) or intercept
        local ok,result=pcall(function()
            return hookmetamethod(game,"__namecall",wrapper)
        end)
        if not ok or type(result)~="function" then
            return false,"could not install namecall hook"
        end
        previous=result
        state.installed=true
        return true
    end
    movementBox:AddToggle("HOLLOWED_NoFallDamage",{
        Text="No Fall Damage (Experimental)",
        Default=false,
        Tooltip="Suppresses the exact character FallDamage remote only when namecall hooks are available. Does not guarantee immunity.",
        Callback=function(enabled)
            if self._closed then return end
            local state=getNoFallHookState()
            noFallState=state
            if enabled then
                local ok,reason=installNoFallHook()
                state.enabled=ok
                if ok then
                    noFallStatus:SetText("No Fall: intercepting FallDamage (water pathway)")
                else
                    noFallStatus:SetText("No Fall: unavailable - "..tostring(reason))
                end
            else
                state.enabled=false
                noFallStatus:SetText("No Fall: off ("..tostring(state.intercepted).." blocked)")
            end
        end,
    })
    self._maid:Give(RunService.Heartbeat:Connect(function()
        if self._closed then return end
        if noFallState and noFallState.enabled and noFallState.intercepted>0 then
            local count=noFallState.intercepted
            if count~=self._noFallLastCount then
                self._noFallLastCount=count
                noFallStatus:SetText("No Fall: blocked "..count.." FallDamage report(s)")
            end
        end
    end))
    self._noFallCleanup=function()
        if noFallState then noFallState.enabled=false end
    end
    local biomeSpoof=manager._features and manager._features.TemperatureLock
    local biomeOptions={}
    local biomeAreas=workspace:FindFirstChild("Areas")
    if biomeAreas then
        for _,child in ipairs(biomeAreas:GetChildren()) do
            if child:FindFirstChild("Hitboxes") then
                table.insert(biomeOptions,child.Name)
            end
        end
    end
    if not table.find(biomeOptions,"Meldans' Forest") then
        table.insert(biomeOptions,"Meldans' Forest")
    end
    table.sort(biomeOptions)
    lightingBox:AddDropdown("HOLLOWED_TemperatureLockTarget",{
        Text="Biome to simulate (local)",
        Values=biomeOptions,
        Default="Meldans' Forest",
        Callback=function(value)
            if biomeSpoof and not self._closed then biomeSpoof:SetBiome(value) end
        end,
    })
    addToggle(lightingBox,"TemperatureLock","Temp Lock",
        "Simulates the chosen biome using a local hitbox. Server-side biome and cold damage may remain unchanged.")
    local tempLockStatus=lightingBox:AddLabel("Temp Lock: OFF")
    local tempLockElapsed=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if self._closed then return end
        tempLockElapsed+=dt
        if tempLockElapsed<0.7 then return end
        tempLockElapsed=0
        if biomeSpoof then tempLockStatus:SetText("Temp Lock: "..biomeSpoof:GetStatus()) end
    end))
    local fogOK,fogError=pcall(function()
        lightingBox:AddToggle("HOLLOWED_NoFog", {
            Text="No Fog",Default=false,
            Callback=function(enabled)
                if not self._closed then self._lightingControls:SetNoFog(enabled) end
            end,
        })
    end)
    if not fogOK then
        warn("[HOLLOWED] Lighting controls failed: "..tostring(fogError))
    end
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        self._lightingControls:Step(dt)
    end))
    -- Join Player searches actual Roblox usernames (not display names).
    -- Roblox only exposes another player's instance within the same game
    -- and subject to their privacy/join restrictions.
    local joinBox=utilityTab:AddRightGroupbox("Join Player")
    local joinName=""
    local joinInput=joinBox:AddInput("HOLLOWED_JoinUsername", {
        Text="Player username",
        Default="",
        Placeholder="Exact Roblox username",
        Finished=false,
        MaxLength=20,
        Callback=function(value)
            joinName=tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
        end,
    })
    local joinStatus=joinBox:AddLabel("Uses Roblox Presence API; join permissions apply.")
    local joinBusy=false
    joinBox:AddButton("Join Player Server",function()
        if joinBusy or self._closed then return end
        local username=tostring(joinInput.Value or "")
            :gsub("^%s+",""):gsub("%s+$","")
        if username:sub(1,1)=="@" then username=username:sub(2) end
        if not username:match("^[%w_]+$") or #username<3 or #username>20 then
            self:Notify("Join Player: enter a valid Roblox username")
            joinStatus:SetText("Invalid username")
            return
        end
        joinBusy=true
        joinStatus:SetText("Searching for "..username.."...")
        task.spawn(function()
            local players=game:GetService("Players")
            local lookupOK,userId=pcall(function()
                return players:GetUserIdFromNameAsync(username)
            end)
            if self._closed then joinBusy=false;return end
            if not lookupOK then
                joinStatus:SetText("Username not found")
                self:Notify("Join Player: "..tostring(userId))
                joinBusy=false
                return
            end
            if userId==players.LocalPlayer.UserId then
                joinStatus:SetText("You are already here")
                joinBusy=false
                return
            end
            -- HOLLOWED-style presence lookup through the executor HTTP API.
            -- Does not access private server data or bypass Roblox join settings.
            local requestFn
            local okRequest, resolvedRequest=pcall(function()
                local env=type(getgenv)=="function" and getgenv() or _G
                return env.request or env.http_request or (type(env.syn)=="table" and env.syn.request)
                    or request or http_request or (type(syn)=="table" and syn.request)
            end)
            if okRequest and type(resolvedRequest)=="function" then requestFn=resolvedRequest end
            if not requestFn then
                joinStatus:SetText("Presence lookup requires executor HTTP")
                self:Notify("Join Player: no request/http_request/syn.request API available")
                joinBusy=false
                return
            end
            joinStatus:SetText("Checking Roblox presence...")
            local requestOK,response=pcall(function()
                return requestFn({
                    Url="https://presence.roblox.com/v1/presence/users",
                    Method="POST",
                    Headers={["Content-Type"]="application/json",["Accept"]="application/json"},
                    Body=game:GetService("HttpService"):JSONEncode({userIds={userId}}),
                })
            end)
            if self._closed then joinBusy=false;return end
            if not requestOK or type(response)~="table" then
                joinStatus:SetText("Presence request failed")
                self:Notify("Join Player: "..tostring(response):sub(1,180))
                joinBusy=false
                return
            end
            local statusCode=tonumber(response.StatusCode or response.Status or response.status_code) or 0
            if response.Success==false or statusCode~=200 then
                joinStatus:SetText("Presence API HTTP "..tostring(statusCode))
                self:Notify("Join Player: presence access denied/unavailable (HTTP "..tostring(statusCode)..")")
                joinBusy=false
                return
            end
            local decodeOK,body=pcall(function()
                return game:GetService("HttpService"):JSONDecode(tostring(response.Body or response.body or ""))
            end)
            local target=decodeOK and type(body)=="table"
                and type(body.userPresences)=="table" and body.userPresences[1]
            if type(target)~="table" then
                joinStatus:SetText("Presence response unavailable")
                joinBusy=false
                return
            end
            local presenceType=tonumber(target.userPresenceType) or 0
            local placeId=tonumber(target.placeId)
            local instanceId=type(target.gameId)=="string" and target.gameId or nil
            if presenceType~=2 or not placeId or not instanceId or instanceId=="" then
                joinStatus:SetText("No public joinable server returned")
                self:Notify("Join Player: Roblox presence did not provide a game server; privacy or API restrictions may apply")
                joinBusy=false
                return
            end
            if placeId==game.PlaceId and instanceId==game.JobId then
                joinStatus:SetText(username.." is already in this server")
                joinBusy=false
                return
            end
            joinStatus:SetText("Joining "..username.."...")
            queueHopReload(function(msg) self:Notify(msg) end)
            local success,joinErr=pcall(function()
                TeleportService:TeleportToPlaceInstance(placeId,instanceId,players.LocalPlayer)
            end)
            if not success then
                joinStatus:SetText("Teleport failed")
                self:Notify("Join Player: "..tostring(joinErr):sub(1,180))
            end
            joinBusy=false
        end)
    end)
    -- Client-side alternative: join a public server when its JobId is already known.
    -- Username-to-server resolution is server-only and cannot be supplied by this GUI.
    joinBox:AddLabel("Known public server ID (JobId):")
    local jobInput=joinBox:AddInput("HOLLOWED_KnownServerJobId",{
        Text="Server JobId",
        Default="",
        Placeholder="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
        Finished=false,
        Callback=function() end,
    })
    joinBox:AddButton("Join Server ID",function()
        if self._closed then return end
        local jobId=tostring(jobInput.Value or ""):gsub("^%s+",""):gsub("%s+$","")
        if not jobId:match("^[%x]+%-[%x]+%-[%x]+%-[%x]+%-[%x]+$") then
            joinStatus:SetText("Enter a valid server JobId")
            return
        end
        if jobId==game.JobId then
            joinStatus:SetText("Already in that server")
            return
        end
        joinStatus:SetText("Joining server ID...")
        queueHopReload(function(msg) self:Notify(msg) end)
        local ok,err=pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId,jobId,game:GetService("Players").LocalPlayer)
        end)
        if not ok then
            joinStatus:SetText("Server join failed")
            self:Notify("Join Server ID: "..tostring(err):sub(1,180))
        end
    end)
    serverBox:AddToggle("HOLLOWED_HopAutoExecute", {
        Text="Auto Execute After Server Hop",
        Default=getHopAutoExecute(),
        Callback=function(enabled)
            if enabled and not getTeleportQueue() then
                setHopAutoExecute(false)
                self:Notify("Auto Execute unavailable: teleport queue not supported")
                local toggle=library.Toggles and library.Toggles.HOLLOWED_HopAutoExecute
                if toggle then toggle:SetValue(false) end
                return
            end
            setHopAutoExecute(enabled)
            self:Notify(enabled and "Auto Execute enabled for server hops"
                or "Auto Execute disabled")
        end,
    })
    local hopBusy=false
    local function hop(mode)
        if hopBusy then
            self:Notify("Server Hop: request already running")
            return
        end
        hopBusy=true
        task.spawn(function()
            local ok,err=pcall(function()
                startServerHop(mode,function(message)
                    if not self._closed then self:Notify(message) end
                end)
            end)
            hopBusy=false
            if not ok and not self._closed then
                self:Notify("Server Hop error: "..tostring(err))
            end
        end)
    end
    serverBox:AddButton("Biggest Server",function() hop("biggest") end)
    serverBox:AddButton("Lowest Server",function() hop("lowest") end)
    serverBox:AddButton("Newest Server (estimated)",function() hop("newest") end)
    serverBox:AddButton("Oldest Server (estimated)",function() hop("oldest") end)
    serverBox:AddButton("Clear 10-min Exclusions",function()
        local memory=hopMemory()
        memory.blocked={}
        saveHopMemory(memory)
        self:Notify("Server Hop exclusions cleared")
    end)

    for _,setting in ipairs({
        {"Name","Name"},{"Box","Box"},
        {"Distance","Distance"},{"Chams","Player Highlights"},
    }) do
        playerBox:AddToggle("HOLLOWED_Player_"..setting[1], {
            Text=setting[2],
            Default=PLAYER_ESP_OPTIONS[setting[1]],
            Callback=function(enabled) PLAYER_ESP_OPTIONS[setting[1]]=enabled end,
        })
    end
    playerBox:AddSlider("HOLLOWED_PlayerRange", {
        Text="Range",
        Default=2000,Min=50,Max=9000,Rounding=0,
        Suffix=" studs",
        Callback=function(range) PLAYER_ESP_OPTIONS.Range=range end,
    })
    -- HOLLOWED Proximity Notifier: nearest player, name, distance, ~10 FPS.
    -- Same HUD dimensions/placement/font and distance range as upstream.
    -- HOLLOWED has no upstream friend/ally registry, so Ignore Allies
    -- considers Roblox teammates and confirmed Roblox friends.
    local proximityEnabled=false
    local proximityIgnoreAllies=false
    local proximityDistance=100
    local proximityElapsed=0
    local proximityGui=nil
    local proximityLabel=nil
    local localPlayer=Players.LocalPlayer
    local friendCache={}
    local function hideProximity()
        if proximityLabel then proximityLabel.Visible=false end
    end
    local function clearProximity()
        proximityEnabled=false
        if proximityGui then
            pcall(function() proximityGui:Destroy() end)
            proximityGui=nil
            proximityLabel=nil
        end
    end
    local function isProximityAlly(other)
        if localPlayer.Team~=nil and localPlayer.Team==other.Team then return true end
        local cached=friendCache[other.UserId]
        if cached==nil then
            local ok,isFriend=pcall(function()
                return localPlayer:IsFriendsWith(other.UserId)
            end)
            cached=ok and isFriend or false
            friendCache[other.UserId]=cached
        end
        return cached
    end
    local function setupProximity()
        if proximityGui then return end
        local gui=Instance.new("ScreenGui")
        gui.Name="HOLLOWED_NearbyNotifier"
        gui.ResetOnSpawn=false
        gui.DisplayOrder=100
        gui.IgnoreGuiInset=false
        local label=Instance.new("TextLabel")
        label.Name="NearbyText"
        label.Size=UDim2.new(0,400,0,50)
        label.Position=UDim2.new(0.5,-200,0,150)
        label.BackgroundTransparency=1
        label.TextColor3=Color3.fromRGB(255,255,255)
        label.TextStrokeTransparency=0
        label.TextSize=32
        label.Font=Enum.Font.SourceSansBold
        label.Text=""
        label.Visible=false
        label.Parent=gui
        gui.Parent=localPlayer:WaitForChild("PlayerGui")
        proximityGui=gui
        proximityLabel=label
    end
    proximityBox:AddToggle("HOLLOWED_ProximityNotifier", {
        Text="Proximity Notifier",
        Default=false,
        Callback=function(value)
            if self._closed then return end
            proximityEnabled=value==true
            if proximityEnabled then setupProximity() else clearProximity() end
        end,
    })
    proximityBox:AddToggle("HOLLOWED_ProximityIgnoreAllies", {
        Text="Ignore Allies",
        Default=false,
        Tooltip="Ignore Roblox teammates and friends",
        Callback=function(value)
            proximityIgnoreAllies=value==true
        end,
    })
    proximityBox:AddSlider("HOLLOWED_ProximityDistance", {
        Text="Distance Threshold",
        Default=100,Min=0,Max=1000,Rounding=0,
        Suffix=" studs",
        Callback=function(value) proximityDistance=tonumber(value) or 100 end,
    })
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if not proximityEnabled or self._closed then return end
        proximityElapsed+=dt
        if proximityElapsed<0.1 then return end
        proximityElapsed=0
        if not proximityLabel or proximityDistance<=0 then hideProximity();return end
        local myChar=localPlayer.Character
        local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then hideProximity();return end
        local nearest=nil
        local nearestDistance=math.huge
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=localPlayer and (not proximityIgnoreAllies or not isProximityAlly(other)) then
                local char=other.Character
                local root=char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    local distance=(myRoot.Position-root.Position).Magnitude
                    if distance<=proximityDistance and distance<nearestDistance then
                        nearest=other
                        nearestDistance=distance
                    end
                end
            end
        end
        if nearest then
            proximityLabel.Text=string.format("%s (%s) is nearby! [%d]",
                nearest.DisplayName,nearest.Name,math.floor(nearestDistance))
            proximityLabel.Visible=true
        else
            hideProximity()
        end
    end))
    self._proximityCleanup=clearProximity

    -- HOLLOWED-style staff detection. Group roles are checked by name,
    -- because group rank numbers vary and need not be consecutive.
    local STAFF_GROUP_ID=8291158
    local STAFF_ROLES={
        ["early tester h2"]=true,["early testers"]=true,
        ["junior moderators"]=true,["junior moderator"]=true,
        ["insider"]=true,["moderators"]=true,["moderator"]=true,
        ["head moderators"]=true,["head moderator"]=true,
        ["contributors"]=true,["contributor"]=true,
        ["support developers"]=true,["support developer"]=true,
        ["developers"]=true,["developer"]=true,
        ["owner"]=true,
    }
    local staffEnabled=true
    local staffSoundEnabled=false
    local alertedStaff={}
    local staffToken=0
    local staffBannerToken=0
    local staffColor=Color3.fromRGB(180,90,255)
    local staffOriginalColors={}
    local function clearStaffColors()
        for label,original in pairs(staffOriginalColors) do
            if label and label.Parent then pcall(function() label.TextColor3=original end) end
        end
        table.clear(staffOriginalColors)
    end
    local staffNotice=staffBox:AddLabel("Group 8291158 | scanning current server")
    local staffSound=Instance.new("Sound")
    staffSound.Name="HOLLOWED_StaffAlert"
    -- Moderate playback volume to avoid apparent distortion/clipping.
    staffSound.Volume=1
    staffSound.Parent=game:GetService("SoundService")
    self._maid:Give(staffSound)
    -- Prefer GitHub-hosted custom audio (executor filesystem + getcustomasset).
    -- Roblox SoundId alone cannot resolve an HTTP(S) MP3 URL.
    local STAFF_AUDIO_URL="https://raw.githubusercontent.com/AE12IA/hollowed/main/assets/staff_alert.mp3"
    -- Content-hash versioned path prevents previously cached 4.7 KB audio
    -- from being silently reused after the GitHub asset was replaced.
    local STAFF_AUDIO_FILE="HOLLOWED/staff_alert_8039efa5_52.mp3"
    local staffAudioReady=false
    local staffAudioLoading=false
    local pendingStaffAlert=false
    local staffAudioStatus=staffBox:AddLabel("GitHub staff audio: not loaded")
    local function loadStaffGitHubAudio(force)
        if staffAudioLoading then return end
        if staffAudioReady and not force then return end
        staffAudioLoading=true
        task.spawn(function()
            local env=type(getgenv)=="function" and getgenv() or _G
            local write=env.writefile or writefile
            local folder=env.makefolder or makefolder
            local fileExists=env.isfile or isfile
            local customAsset=env.getcustomasset or env.getsynasset or getcustomasset or getsynasset
            if type(write)~="function" or type(customAsset)~="function" then
                staffAudioStatus:SetText("GitHub audio requires writefile + getcustomasset")
                staffAudioLoading=false
                return
            end
            local ok,err=pcall(function()
                if type(folder)=="function" then
                    pcall(folder,"HOLLOWED")
                end
                -- Cached local file is reused unless explicitly reloading.
                local cached=type(fileExists)=="function" and fileExists(STAFF_AUDIO_FILE)
                if force or not cached then
                    local url=STAFF_AUDIO_URL.."?v=8039efa5-"..tostring(os.time())
                    local bytes=game:HttpGet(url,true)
                    assert(type(bytes)=="string" and #bytes>512,"MP3 missing or empty on GitHub")
                    local header=bytes:sub(1,3)
                    assert(header=="ID3" or (bytes:byte(1)==255 and (bytes:byte(2) or 0)>=224),
                        "GitHub returned non-MP3 content")
                    write(STAFF_AUDIO_FILE,bytes)
                end
                staffSound.SoundId=customAsset(STAFF_AUDIO_FILE)
                staffAudioReady=true
            end)
            staffAudioLoading=false
            if not ok then
                staffAudioReady=false
                staffAudioStatus:SetText("GitHub alert unavailable: "..tostring(err):sub(1,90))
                return
            end
            staffAudioStatus:SetText("GitHub staff alert loaded")
            if pendingStaffAlert and staffSoundEnabled and staffEnabled then
                pendingStaffAlert=false
                staffSound.TimePosition=0
                staffSound:Play()
            end
        end)
    end
    loadStaffGitHubAudio(false)
    local function detectStaff(player)
        if not player or player==Players.LocalPlayer or not staffEnabled then return end
        local token=staffToken
        task.spawn(function()
            local ok,role=pcall(function()
                return player:GetRoleInGroup(STAFF_GROUP_ID)
            end)
            if self._closed or not staffEnabled or token~=staffToken or not player.Parent then return end
            if not ok then
                warn("[HOLLOWED] Staff role lookup failed for "..player.Name..": "..tostring(role))
                return
            end
            role=tostring(role or ""):gsub("^%s+",""):gsub("%s+$","")
            if not STAFF_ROLES[role:lower()] or alertedStaff[player.UserId] then return end
            alertedStaff[player.UserId]=true
            pcall(function() player:SetAttribute("HOLLOWED_StaffRole",role) end)
            staffNotice:SetText("DETECTED: "..player.Name.." ("..role..")")
            local notice="STAFF DETECTED: "..player.DisplayName.." (@"..player.Name..") - "..role
            warn("[HOLLOWED] "..notice)
            self:Notify(notice)
            if staffSoundEnabled then
                if staffAudioReady then
                    pcall(function()
                        staffSound.TimePosition=0
                        staffSound:Play()
                    end)
                else
                    pendingStaffAlert=true
                    loadStaffGitHubAudio(false)
                end
            end
            staffBannerToken+=1
            local bannerToken=staffBannerToken
            if self._staffBannerText then
                self._staffBannerText.Text=notice
                self._staffBannerText.Visible=true
                task.delay(10,function()
                    if self._staffBannerText and bannerToken==staffBannerToken then
                        self._staffBannerText.Visible=false
                    end
                end)
            end
        end)
    end
    staffBox:AddToggle("HOLLOWED_StaffDetection",{
        Text="Staff Detection",Default=true,
        Callback=function(enabled)
            staffEnabled=enabled==true
            staffToken+=1
            if not staffEnabled then
                staffBannerToken+=1
                clearStaffColors()
                for _,p in ipairs(Players:GetPlayers()) do
                    pcall(function() p:SetAttribute("HOLLOWED_StaffRole",nil) end)
                end
                staffNotice:SetText("Staff detection disabled")
                if self._staffBannerText then self._staffBannerText.Visible=false end
                staffSound:Stop()
                pendingStaffAlert=false
            else
                table.clear(alertedStaff)
                staffNotice:SetText("Scanning server for group roles...")
                for _,p in ipairs(Players:GetPlayers()) do detectStaff(p) end
            end
        end,
    })
    staffBox:AddToggle("HOLLOWED_StaffDetectionSound",{
        Text="Sound Cue",Default=false,
        Callback=function(enabled)
            staffSoundEnabled=enabled==true
            if not staffSoundEnabled then
                pendingStaffAlert=false
                staffSound:Stop()
            end
        end,
    })
    staffBox:AddButton("Reload GitHub Alert",function()
        staffAudioReady=false
        loadStaffGitHubAudio(true)
    end)
    staffBox:AddButton("Test Alert Audio",function()
        if not staffAudioReady then
            pendingStaffAlert=true
            loadStaffGitHubAudio(false)
            staffAudioStatus:SetText("Fetching GitHub alert audio...")
            return
        end
        staffSound:Stop()
        staffSound.TimePosition=0
        staffSound:Play()
    end)
    staffBox:AddLabel("Source: GitHub assets/staff_alert.mp3 (fresh cache)")
    staffBox:AddLabel("Detects selected roles in group 8291158.")
    local bannerGui=Instance.new("ScreenGui")
    bannerGui.Name="HOLLOWED_StaffWarnings"
    bannerGui.ResetOnSpawn=false
    bannerGui.IgnoreGuiInset=false
    bannerGui.DisplayOrder=1001
    local banner=Instance.new("TextLabel")
    banner.Name="StaffWarning"
    banner.AnchorPoint=Vector2.new(0.5,0)
    banner.Position=UDim2.new(0.5,0,0,12)
    banner.Size=UDim2.new(0.8,0,0,42)
    banner.BackgroundColor3=Color3.fromRGB(100,20,20)
    banner.BackgroundTransparency=0.15
    banner.TextColor3=Color3.fromRGB(255,255,255)
    banner.TextStrokeTransparency=0.5
    banner.TextSize=17
    banner.Font=Enum.Font.SourceSansBold
    banner.TextWrapped=true
    banner.Visible=false
    banner.Parent=bannerGui
    bannerGui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
    self._staffBannerText=banner
    self._maid:Give(bannerGui)
    self._maid:Give(Players.PlayerAdded:Connect(detectStaff))
    self._maid:Give(Players.PlayerRemoving:Connect(function(player)
        alertedStaff[player.UserId]=nil
        pcall(function() player:SetAttribute("HOLLOWED_StaffRole",nil) end)
    end))
    for _,p in ipairs(Players:GetPlayers()) do detectStaff(p) end

    -- Recolor the game's existing player-list rows only for identified staff.
    local function tintStaffNames()
        if not staffEnabled then return end
        local keep={}
        for _,root in ipairs({Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}) do
            if root then
                for _,list in ipairs(root:GetDescendants()) do
                    if list.Name=="PlayerList" and list:IsA("GuiObject") then
                        for _,row in ipairs(list:GetDescendants()) do
                            if row.Name=="Row" and row:IsA("GuiObject") then
                                local username=row:FindFirstChild("Username",true)
                                local display=row:FindFirstChild("CharacterName",true)
                                local candidate=nil
                                if username and username:IsA("TextLabel") then
                                    candidate=Players:FindFirstChild(username.Text:gsub("^@",""))
                                end
                                if not candidate and display and display:IsA("TextLabel") then
                                    for _,p in ipairs(Players:GetPlayers()) do
                                        if p.Name==display.Text or p.DisplayName==display.Text then
                                            candidate=p
                                            break
                                        end
                                    end
                                end
                                if candidate and candidate:GetAttribute("HOLLOWED_StaffRole") then
                                    for _,label in ipairs({username,display}) do
                                        if label and label:IsA("TextLabel") then
                                            if staffOriginalColors[label]==nil then
                                                staffOriginalColors[label]=label.TextColor3
                                            end
                                            label.TextColor3=staffColor
                                            keep[label]=true
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        for label,original in pairs(staffOriginalColors) do
            if not keep[label] or not label.Parent then
                if label.Parent then pcall(function() label.TextColor3=original end) end
                staffOriginalColors[label]=nil
            end
        end
    end
    local staffTintElapsed=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        staffTintElapsed+=dt
        if staffTintElapsed<0.5 then return end
        staffTintElapsed=0
        tintStaffNames()
    end))
    self._staffColorsCleanup=function()
        clearStaffColors()
        for _,p in ipairs(Players:GetPlayers()) do
            pcall(function() p:SetAttribute("HOLLOWED_StaffRole",nil) end)
        end
    end

    -- Register-preserving wrapper only. Better Mana Charge and Attack Mana
    -- Charge bodies below are intentionally unchanged.
    do
        (function()
    -- Better Mana Charge: HOLLOWED's ping-adjusted missing-Charge loop,
    -- adapted to this game's decompiled ManaLoad RemoteFunction.
    -- No synthetic key events, periodic sound scans, or blind RP retries.
    local betterManaEnabled=false
    local chargeToken=0
    local physicalGHeld=false
    local requestInFlight=false
    local manaControls=utilityTab:AddLeftGroupbox("Mana")
    local manaStatus={SetText=function() end}
    local askRemote=game:GetService("ReplicatedStorage"):WaitForChild("Functions",5)
    askRemote=askRemote and askRemote:FindFirstChild("Ask")
    if askRemote and not askRemote:IsA("RemoteFunction") then askRemote=nil end

    local function getManaPing()
        local ok,value=pcall(function()
            local performance=game:GetService("Stats"):FindFirstChild("PerformanceStats")
            local ping=performance and performance:FindFirstChild("Ping")
            return ping and tonumber(ping:GetValue()) or 0
        end)
        return ok and math.max(0,tonumber(value) or 0) or 0
    end
    local function pingDelay()
        return 0.1+getManaPing()/900
    end
    local function chargeRecognized(character)
        -- Original HOLLOWED checks for the replicated Charge instance.
        -- This experience also exposes a ChargingMana BoolValue.
        if character:FindFirstChild("Charge") then return true end
        local state=character:FindFirstChild("ChargingMana")
        return state and state:IsA("BoolValue") and state.Value==true or false
    end
    local function stillHolding(token,character)
        return betterManaEnabled and physicalGHeld and not self._closed
            and chargeToken==token and Players.LocalPlayer.Character==character
            and UserInputService:IsKeyDown(Enum.KeyCode.G)
    end
    local function remoteRequest(isCharging,token,character)
        -- Serializes start attempts; release requests are independent so they
        -- cannot be blocked by a slow in-flight start InvokeServer.
        if isCharging then
            if requestInFlight then return end
            requestInFlight=true
        end
        task.spawn(function()
            local remote=askRemote
            if not remote or not remote.Parent then
                local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Functions")
                remote=folder and folder:FindFirstChild("Ask")
                if not (remote and remote:IsA("RemoteFunction")) then
                    if isCharging then requestInFlight=false end
                    manaStatus:SetText("ManaLoad remote unavailable")
                    return
                end
                askRemote=remote
            end
            local ok,err=pcall(function()
                remote:InvokeServer("ManaLoad",isCharging)
            end)
            if isCharging then
                requestInFlight=false
                -- If the G key was released while an InvokeServer yielded,
                -- reassert stop; never leave an orphaned charge request.
                if not stillHolding(token,character) then
                    pcall(function() remote:InvokeServer("ManaLoad",false) end)
                end
            end
            if not ok and stillHolding(token,character) then
                manaStatus:SetText("ManaLoad request failed: "..tostring(err):sub(1,80))
            end
        end)
    end
    local function stopMana()
        local wasHeld=physicalGHeld
        chargeToken+=1
        physicalGHeld=false
        if wasHeld then
            remoteRequest(false,chargeToken,Players.LocalPlayer.Character)
        end
    end
    manaControls:AddToggle("HOLLOWED_BetterManaCharge",{
        Text="Better Mana Charge",
        Default=false,
        Tooltip="When G is held, retry ManaLoad only when Charge/ChargingMana is absent; ping-adjusted.",
        Callback=function(enabled)
            betterManaEnabled=enabled==true
            if not betterManaEnabled then
                stopMana()
                manaStatus:SetText("Better Mana Charge: off (G)")
            else
                manaStatus:SetText("Hold G - monitor Charge / ChargingMana")
            end
        end,
    })
    self._maid:Give(UserInputService.InputBegan:Connect(function(input,processed)
        if processed or self._closed or not betterManaEnabled or physicalGHeld
            or input.KeyCode~=Enum.KeyCode.G then return end
        local character=Players.LocalPlayer.Character
        if not character then return end
        physicalGHeld=true
        chargeToken+=1
        local token=chargeToken
        manaStatus:SetText("G held - starting ManaLoad")
        if not chargeRecognized(character) then
            remoteRequest(true,token,character)
        end
        task.spawn(function()
            -- Match original HOLLOWED timing; check replicated charge state
            -- rather than constantly injecting G or listening for RP sounds.
            task.wait(pingDelay())
            local lastStart=os.clock()
            while stillHolding(token,character) do
                local charging=chargeRecognized(character)
                if charging then
                    manaStatus:SetText("Charging active - hold G")
                elseif not requestInFlight and os.clock()-lastStart>=math.max(0.35,pingDelay()) then
                    remoteRequest(true,token,character)
                    lastStart=os.clock()
                    manaStatus:SetText("Charge missing - requested restart")
                end
                task.wait(math.max(0.12,pingDelay()))
            end
            if physicalGHeld and token==chargeToken then
                stopMana()
                manaStatus:SetText("G released - charging stopped")
            end
        end)
    end))
    self._maid:Give(UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode~=Enum.KeyCode.G or not physicalGHeld then return end
        stopMana()
        if betterManaEnabled and not self._closed then
            manaStatus:SetText("G released - charging stopped")
        end
    end))
    self._maid:Give(UserInputService.WindowFocusReleased:Connect(function()
        if physicalGHeld then
            stopMana()
            manaStatus:SetText("Window unfocused - charging stopped")
        end
    end))
    self._maid:Give(Players.LocalPlayer.CharacterRemoving:Connect(function()
        if physicalGHeld then stopMana() end
    end))
    self._betterManaCleanup=stopMana
    -- Attack Mana Charge is independent of Better Mana Charge above.
    -- G remains the charge input. In attack windows, clear only the
    -- locally replicated M1Cooldown flag; server action rules may still block mana.
    -- The worker waits a frame after G InputBegan to avoid premature exit.
    local attackManaEnabled=false
    local attackManaGHeld=false
    local attackManaToken=0
    local attackManaInFlight=false
    local attackManaWindowUntil=0
    local attackManaStatus={SetText=function() end}
    local function attackManaHolding(token,character)
        return attackManaEnabled and attackManaGHeld and not self._closed
            and attackManaToken==token and Players.LocalPlayer.Character==character
            and UserInputService:IsKeyDown(Enum.KeyCode.G)
    end
    local function attackManaRequest(token,character)
        if attackManaInFlight or not attackManaHolding(token,character) then return end
        attackManaInFlight=true
        task.spawn(function()
            local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Functions")
            local remote=folder and folder:FindFirstChild("Ask")
            if not (remote and remote:IsA("RemoteFunction")) then
                attackManaInFlight=false
                attackManaStatus:SetText("Attack mana: ManaLoad remote unavailable")
                return
            end
            local ok,result=pcall(function()
                return remote:InvokeServer("ManaLoad",true)
            end)
            attackManaInFlight=false
            if not attackManaHolding(token,character)
                and not (betterManaEnabled and physicalGHeld) then
                pcall(function() remote:InvokeServer("ManaLoad",false) end)
            end
            if not ok and attackManaHolding(token,character) then
                attackManaStatus:SetText("Attack mana request failed: "..tostring(result):sub(1,65))
            end
        end)
    end
    local function stopAttackMana()
        local wasHeld=attackManaGHeld
        attackManaGHeld=false
        attackManaWindowUntil=0
        attackManaToken+=1
        if wasHeld and not (betterManaEnabled and physicalGHeld) then
            local folder=game:GetService("ReplicatedStorage"):FindFirstChild("Functions")
            local remote=folder and folder:FindFirstChild("Ask")
            if remote and remote:IsA("RemoteFunction") then
                task.spawn(function()
                    pcall(function() remote:InvokeServer("ManaLoad",false) end)
                end)
            end
        end
    end
    local function attackManaWeaponEquipped(character)
        if not character then return false end
        for _,child in ipairs(character:GetChildren()) do
            if child:IsA("Tool") then return true end
        end
        return false
    end
    manaControls:AddToggle("HOLLOWED_AttackManaCharge",{
        Text="Attack Mana Charge (G)",
        Default=false,
        Tooltip="While holding G during weapon M1 attacks, locally clear M1Cooldown and retry mana charging; server restrictions may still apply.",
        Callback=function(enabled)
            attackManaEnabled=enabled==true
            if not attackManaEnabled then
                stopAttackMana()
                attackManaStatus:SetText("Attack mana: off")
            else
                attackManaStatus:SetText("Hold G while attacking with M1")
            end
        end,
    })
    self._maid:Give(UserInputService.InputBegan:Connect(function(input,processed)
        if self._closed or not attackManaEnabled then return end
        if input.UserInputType==Enum.UserInputType.MouseButton1 and not processed then
            if attackManaWeaponEquipped(Players.LocalPlayer.Character) then
                attackManaWindowUntil=os.clock()+1
            end
            return
        end
        if input.KeyCode~=Enum.KeyCode.G or attackManaGHeld then return end
        if UserInputService:GetFocusedTextBox() then return end
        local character=Players.LocalPlayer.Character
        if not character then return end
        attackManaGHeld=true
        attackManaToken+=1
        local token=attackManaToken
        task.spawn(function()
            -- InputBegan can fire before IsKeyDown(G) reflects the new state.
            -- Yield one frame so the worker is not cancelled on its first check.
            game:GetService("RunService").Heartbeat:Wait()
            local lastAttempt=0
            local cooldown=character:FindFirstChild("M1Cooldown")
            local cooldownConnection=nil
            local function clearLocalCooldown()
                if not attackManaHolding(token,character) then return end
                if not (os.clock()<attackManaWindowUntil or
                    (cooldown and cooldown:IsA("BoolValue") and cooldown.Value)) then return end
                if cooldown and cooldown:IsA("BoolValue") and cooldown.Value then
                    cooldown.Value=false
                    attackManaStatus:SetText("G + attack: locally cleared M1Cooldown")
                end
            end
            if cooldown and cooldown:IsA("BoolValue") then
                cooldownConnection=cooldown:GetPropertyChangedSignal("Value"):Connect(clearLocalCooldown)
            end
            while attackManaHolding(token,character) do
                -- Only reassert during an attack; normal G charging remains
                -- the responsibility of the untouched Better Mana Charge.
                if (os.clock()<attackManaWindowUntil
                        or (character:FindFirstChild("M1Cooldown")
                            and character.M1Cooldown:IsA("BoolValue")
                            and character.M1Cooldown.Value)) then
                    clearLocalCooldown()
                    if not chargeRecognized(character)
                        and not attackManaInFlight
                        and os.clock()-lastAttempt>=math.max(0.3,pingDelay()) then
                        attackManaRequest(token,character)
                        lastAttempt=os.clock()
                        attackManaStatus:SetText("G + attack: requesting charge")
                    elseif chargeRecognized(character) then
                        attackManaStatus:SetText("G + attack: charge recognized")
                    end
                end
                task.wait(0.06)
            end
            if cooldownConnection then cooldownConnection:Disconnect() end
        end)
    end))
    self._maid:Give(UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode==Enum.KeyCode.G and attackManaGHeld then
            stopAttackMana()
            if attackManaEnabled and not self._closed then
                attackManaStatus:SetText("G released - attack charge stopped")
            end
        end
    end))
    self._maid:Give(UserInputService.WindowFocusReleased:Connect(function()
        if attackManaGHeld then stopAttackMana() end
    end))
    self._maid:Give(Players.LocalPlayer.CharacterRemoving:Connect(function()
        if attackManaGHeld then stopAttackMana() end
    end))
    self._attackManaCleanup=stopAttackMana
        end)()
    end

    -- Isolated setup: spectate, progression, and session controls are
    -- registered in their own function so Window.new does not keep every
    -- UI helper local in the same 200-register Luau compilation frame.
    (function()
    -- Spectate automatically refreshes terrain every 1.5s, at 250 studs.
    -- Keep the panel focused on controls rather than explanatory/debug labels.
    local observeController=manager._features.PlayerESP
    -- Bind right-click to the ACTUAL GUI row, not cursor coordinates.
    -- The prior hit-test could click June and spectate Niko when screen insets
    -- or menu layout altered AbsolutePosition. GUI InputBegan solves that.
    local spectateRowBindings={}
    local recentSpectateClick=0
    local function resolveSpectateRow(row)
        local players=game:GetService("Players")
        local username=row:FindFirstChild("Username",true)
        if username and username:IsA("TextLabel") then
            local raw=username.Text:gsub("^@",""):gsub("^%s+",""):gsub("%s+$","")
            local exact=players:FindFirstChild(raw)
            if exact then return exact end
        end
        local display=row:FindFirstChild("CharacterName",true)
        if not (display and display:IsA("TextLabel")) then return nil end
        local found,number=nil,0
        for _,candidate in ipairs(players:GetPlayers()) do
            local humanoid=candidate.Character and candidate.Character:FindFirstChildOfClass("Humanoid")
            if display.Text==candidate.Name or display.Text==candidate.DisplayName
                or (humanoid and humanoid.DisplayName==display.Text) then
                found=candidate
                number+=1
            end
        end
        return number==1 and found or nil
    end
    -- Class-only player card. Reuses the existing game's PlayerList rows;
    -- unknown data stays unknown instead of guessing character appearance.
    local classCardGui=nil
    local classCardSelected=nil
    local classCardElapsed=0
    local lastClassClick=0
    local classCardLabel=nil
    local classCardTitle=nil
    local partyClassClient=nil
    do
        local modules=game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
        local module=modules and modules:FindFirstChild("PartyClient")
        if module and module:IsA("ModuleScript") then
            local ok,result=pcall(require,module)
            if ok and type(result)=="table" then partyClassClient=result end
        end
    end
    local function readClass(player)
        if not player then return "UNKNOWN CLASS" end
        local character=player.Character
        -- Only use values actually replicated for this player.
        local names={"Classes","Class","SecondClass","Class1","Class2","SecondaryClass","ClassName"}
        local found,unique={},{}
        local function collect(value)
            if type(value)=="string" then
                for item in value:gmatch("[^,;/|]+") do
                    item=item:gsub("^%s+",""):gsub("%s+$","")
                    if item~="" and item:lower()~="none" and item:lower()~="unknown"
                        and not unique[item:lower()] then
                        unique[item:lower()]=true
                        found[#found+1]=item
                    end
                end
            end
        end
        for _,container in ipairs({player,character}) do
            if container then
                for _,name in ipairs(names) do
                    local attr=container:GetAttribute(name)
                    collect(attr)
                    local obj=container:FindFirstChild(name)
                    if obj then
                        if obj:IsA("StringValue") then collect(obj.Value) end
                        if name=="Classes" then
                            for _,child in ipairs(obj:GetChildren()) do
                                if child:IsA("StringValue") then collect(child.Value) end
                            end
                        end
                    end
                end
            end
        end
        -- Actual game source: PartyClient.Info[userId].Classes is populated
        -- by Core.TryAsk("Party_Info"), but only for players whose info
        -- the server returned. Do not query arbitrary user IDs or invent data.
        if partyClassClient and type(partyClassClient.Info)=="table" then
            local info=partyClassClient.Info[player.UserId]
            if type(info)=="table" then
                if type(info.Classes)=="table" then
                    for _,class in ipairs(info.Classes) do collect(class) end
                end
                collect(info.Class)
                collect(info.SecondClass)
            end
        end
        return #found>0 and table.concat(found," / ") or "UNKNOWN CLASS"
    end
    local function hideClassCard()
        classCardSelected=nil
        classCardLabel=nil
        classCardTitle=nil
        if classCardGui then classCardGui:Destroy();classCardGui=nil end
    end
    local function showClassCard(player)
        hideClassCard()
        if not player then return end
        classCardSelected=player
        local pg=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        local gui=Instance.new("ScreenGui")
        gui.Name="HOLLOWED_PlayerClassCard"
        gui.ResetOnSpawn=false
        gui.DisplayOrder=500
        local panel=Instance.new("Frame")
        panel.Size=UDim2.fromOffset(250,113)
        panel.AnchorPoint=Vector2.new(1,0)
        panel.Position=UDim2.new(1,-24,0,180)
        panel.BackgroundColor3=Color3.fromRGB(20,20,28)
        panel.BorderSizePixel=0
        panel.Parent=gui
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,7)
        corner.Parent=panel
        local stroke=Instance.new("UIStroke")
        stroke.Color=Color3.fromRGB(125,85,255)
        stroke.Thickness=1
        stroke.Parent=panel
        local title=Instance.new("TextLabel")
        title.Size=UDim2.new(1,-45,0,37)
        title.Position=UDim2.fromOffset(12,6)
        title.BackgroundTransparency=1
        title.TextXAlignment=Enum.TextXAlignment.Left
        title.TextColor3=Color3.fromRGB(240,240,245)
        title.Font=Enum.Font.GothamBold
        title.TextSize=15
        title.TextTruncate=Enum.TextTruncate.AtEnd
        title.Text=player.DisplayName.." (@"..player.Name..")"
        title.Parent=panel
        classCardTitle=title
        local label=Instance.new("TextLabel")
        label.Size=UDim2.new(1,-24,0,51)
        label.Position=UDim2.fromOffset(12,49)
        label.BackgroundTransparency=1
        label.TextXAlignment=Enum.TextXAlignment.Left
        label.TextYAlignment=Enum.TextYAlignment.Top
        label.TextWrapped=true
        label.TextColor3=Color3.fromRGB(198,166,255)
        label.Font=Enum.Font.GothamBold
        label.TextSize=14
        label.Text="CLASS: "..readClass(player)
        label.Parent=panel
        classCardLabel=label
        local close=Instance.new("TextButton")
        close.Size=UDim2.fromOffset(27,27)
        close.Position=UDim2.new(1,-34,0,9)
        close.BackgroundColor3=Color3.fromRGB(51,41,69)
        close.Text="X"
        close.TextColor3=Color3.fromRGB(255,255,255)
        close.Font=Enum.Font.GothamBold
        close.TextSize=13
        close.Parent=panel
        close.MouseButton1Click:Connect(hideClassCard)
        gui.Parent=pg
        classCardGui=gui
    end
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        classCardElapsed+=dt
        if classCardElapsed<0.7 then return end
        classCardElapsed=0
        if not classCardSelected then return end
        if not classCardSelected.Parent then hideClassCard();return end
        if classCardLabel then classCardLabel.Text="CLASS: "..readClass(classCardSelected) end
    end))
    local function bindSpectateRow(row)
        if spectateRowBindings[row] then return end
        local objects={row}
        for _,name in ipairs({"CharacterName","Username"}) do
            local label=row:FindFirstChild(name,true)
            if label and label:IsA("GuiObject") then
                table.insert(objects,label)
            end
        end
        local binding={connections={},active={}}
        spectateRowBindings[row]=binding
        for _,obj in ipairs(objects) do
            binding.active[obj]=obj.Active
            obj.Active=true
            binding.connections[#binding.connections+1]=obj.InputBegan:Connect(function(input)
                if self._closed or not observeController then return end
                if input.UserInputType==Enum.UserInputType.MouseButton1 then
                    if not row.Visible or not row:IsDescendantOf(game) then return end
                    local stamp=os.clock()
                    if stamp-lastClassClick<0.1 then return end
                    local chosen=resolveSpectateRow(row)
                    if not chosen then return end
                    lastClassClick=stamp
                    showClassCard(chosen)
                    return
                end
                if input.UserInputType~=Enum.UserInputType.MouseButton2 then return end
                if not row.Visible or not row:IsDescendantOf(game) then return end
                local stamp=os.clock()
                if stamp-recentSpectateClick<0.08 then return end
                local chosen=resolveSpectateRow(row)
                if not chosen or chosen==Players.LocalPlayer then return end
                recentSpectateClick=stamp
                observeController._lastClick="Direct GUI row clicked: "..chosen.Name
                observeController:Observe(chosen)
            end)
        end
    end
    local function clearSpectateRows()
        for row,binding in pairs(spectateRowBindings) do
            for _,connection in ipairs(binding.connections) do
                pcall(function() connection:Disconnect() end)
            end
            for obj,original in pairs(binding.active) do
                if obj.Parent then pcall(function() obj.Active=original end) end
            end
            spectateRowBindings[row]=nil
        end
    end
    local rowRefresh=0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        rowRefresh+=dt
        if rowRefresh<0.4 then return end
        rowRefresh=0
        local live={}
        for _,root in ipairs({Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}) do
            if root then
                for _,list in ipairs(root:GetDescendants()) do
                    if list.Name=="PlayerList" and list:IsA("GuiObject") then
                        for _,row in ipairs(list:GetDescendants()) do
                            if row.Name=="Row" and row:IsA("GuiObject") then
                                live[row]=true
                                bindSpectateRow(row)
                            end
                        end
                    end
                end
            end
        end
        for row,binding in pairs(spectateRowBindings) do
            if not live[row] then
                for _,connection in ipairs(binding.connections) do
                    pcall(function() connection:Disconnect() end)
                end
                for obj,original in pairs(binding.active) do
                    if obj.Parent then pcall(function() obj.Active=original end) end
                end
                spectateRowBindings[row]=nil
            end
        end
    end))
    self._spectateRowCleanup=function()
        clearSpectateRows()
        hideClassCard()
    end
    self._maid:Give(game:GetService("UserInputService").InputBegan:Connect(function(input)
        if not observeController then return end
        if input.KeyCode==Enum.KeyCode.Escape and observeController:GetObservedPlayer() then
            observeController:StopObserve()
        end
    end))
    local cameraClock=0
    self._maid:Give(game:GetService("RunService").Heartbeat:Connect(function(dt)
        cameraClock+=dt
        if cameraClock<0.25 then return end
        cameraClock=0
        local observed=observeController and observeController:GetObservedPlayer()
        if observeController then observeController:_refreshObservedNameColor() end
        if not observed then return end
        observeController:TryStreamAroundObserved()
        observeController:TryWiderStreamAroundObserved()
        local hum=observed.Character and observed.Character:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or not observed.Parent then
            observeController:StopObserve()
        elseif workspace.CurrentCamera and workspace.CurrentCamera.CameraSubject~=hum then
            workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
            workspace.CurrentCamera.CameraSubject=hum
        end
    end))
    -- Spectate uses Roblox's standard interactive camera, with no
    -- per-frame Scriptable CFrame override or forced character orientation.
    -- The old menu-camera override locked the user's mouse-look direction.
    local observedStatus=playerBox:AddLabel("Observing: nobody")
    playerBox:AddButton("Return to My Character",function()
        local controller=manager._features.PlayerESP
        if controller then controller:StopObserve() end
        observedStatus:SetText("Observing: nobody")
    end)
    local observeClock=0
    self._maid:Give(game:GetService("RunService").Heartbeat:Connect(function(dt)
        observeClock+=dt
        if observeClock<0.5 then return end
        observeClock=0
        local controller=manager._features.PlayerESP
        local observed=controller and controller:GetObservedPlayer()
        observedStatus:SetText("Observing: "..(observed and observed.DisplayName or "nobody"))
    end))
    progressionBox:AddLabel("Previously interacted locations are hidden.")
    progressionBox:AddLabel("Auto-mark: prompt interaction (not reward verification).")
    local progressStatus=progressionBox:AddLabel("Hidden: "..WorldProgress:Count())
    progressionBox:AddToggle("HOLLOWED_AutoMarkProgress", {
        Text="Auto-mark on interaction",
        Default=true,
        Callback=function(enabled) WorldProgress._automatic=enabled end,
    })
    progressionBox:AddButton("Mark Nearest Collected",function()
        local player=game:GetService("Players").LocalPlayer
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then self:Notify("No character position");return end
        local nearestKind,nearestItem,nearestPart,nearestDist=nil,nil,nil,18
        local controllers={
            {"Chest","ChestESP"},{"Digging","DiggingESP"},{"Shipwreck","ShipwreckESP"},
            {"LightningField","LightningFieldESP"},{"Box","BoxESP"},{"Brazier","BrazierESP"},
            {"WallRoots","WallRootsESP"},{"ElementalDoor","ElementalDoorESP"},
        }
        for _,info in ipairs(controllers) do
            local controller=manager._features[info[2]]
            if controller and controller._tracked then
                for item,data in pairs(controller._tracked) do
                    local part=data.Adornee or data.part
                    if not part and controller._part then part=controller:_part(item) end
                    if part and part:IsDescendantOf(workspace) then
                        local dist=(part.Position-root.Position).Magnitude
                        if dist<nearestDist and not WorldProgress:IsCollected(info[1],item,part) then
                            nearestDist,nearestKind,nearestItem,nearestPart=dist,info[1],item,part
                        end
                    end
                end
            end
        end
        if nearestItem and WorldProgress:Mark(nearestKind,nearestItem,nearestPart) then
            self:Notify("Hidden "..nearestItem.Name.." at "..math.floor(nearestDist).." studs")
            progressStatus:SetText("Hidden: "..WorldProgress:Count())
        else
            self:Notify("No uncollected World ESP object within 18 studs")
        end
    end)
    progressionBox:AddButton("Reset Progression",function()
        WorldProgress:Reset()
        progressStatus:SetText("Hidden: 0")
        self:Notify("Progression reset: all markers may return")
    end)
    self._maid:Give(game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,triggeringPlayer)
        if not WorldProgress._automatic or triggeringPlayer~=game:GetService("Players").LocalPlayer then return end
        local candidate=prompt.Parent
        local controllers={
            {"Chest","ChestESP"},{"Digging","DiggingESP"},{"Shipwreck","ShipwreckESP"},
            {"LightningField","LightningFieldESP"},{"Box","BoxESP"},{"Brazier","BrazierESP"},
            {"WallRoots","WallRootsESP"},{"ElementalDoor","ElementalDoorESP"},
        }
        local player=game:GetService("Players").LocalPlayer
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        for _,info in ipairs(controllers) do
            local controller=manager._features[info[2]]
            if controller and controller._tracked then
                for item,data in pairs(controller._tracked) do
                    if candidate==item or candidate:IsDescendantOf(item) or item:IsDescendantOf(candidate) then
                        local part=data.Adornee or data.part
                        if not part and controller._part then part=controller:_part(item) end
                        if part and (part.Position-root.Position).Magnitude<=20 then
                            if WorldProgress:Mark(info[1],item,part) then
                                progressStatus:SetText("Hidden: "..WorldProgress:Count())
                            end
                            return
                        end
                    end
                end
            end
        end
    end))
    configurationBox:AddButton("Disable All Features", function()
        for _, featureId in ipairs({
            "ChestESP", "InstantChestPickup", "TemperatureLock", "DiggingESP", "ShipwreckESP",
            "LightningFieldESP", "BoxESP", "BrazierESP",
            "WallRootsESP", "ElementalDoorESP", "FrozenDoorESP", "FrozenHoarderESP", "GaleLeverESP", "SnakeESP", "HippoESP", "CrocodileESP", "HealPlantESP", "ReizokoESP", "VantaBlackESP", "FireRootESP", "BirdPlantESP", "PlayerESP",
        }) do
            if manager:HasFeature(featureId) then
                manager:SetFeatureState(featureId, false)
            end
        end
        self._lightingControls:Cleanup()
        if self._manaRun then self._manaRun:Disable() end
        if library.Toggles and library.Toggles.HOLLOWED_DirectionalManaRun then
            library.Toggles.HOLLOWED_DirectionalManaRun:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_NoFog then
            library.Toggles.HOLLOWED_NoFog:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_VantaBlackNotifier then
            library.Toggles.HOLLOWED_VantaBlackNotifier:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_DungeonDeathRoseESP then
            library.Toggles.HOLLOWED_DungeonDeathRoseESP:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_DungeonLootRoomESP then
            library.Toggles.HOLLOWED_DungeonLootRoomESP:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_DungeonNoKillBricks then
            library.Toggles.HOLLOWED_DungeonNoKillBricks:SetValue(false)
        end
        if library.Toggles and library.Toggles.HOLLOWED_DungeonFreecam then
            library.Toggles.HOLLOWED_DungeonFreecam:SetValue(false)
        end
        self:Notify("All features disabled")
    end)
    configurationBox:AddButton("Unload HOLLOWED", function()
        self:Destroy()
    end)
    configurationBox:AddLabel("GUI license: GPL-3.0-or-later")
    end)()

    self._maid:Give(manager:OnStateChanged(function(id, enabled)
        self:_syncToggle(id)
        self:_appendLog(id .. (enabled and " enabled" or " disabled"))
    end))
    self._maid:Give(self._gui.Destroying:Connect(function()
        if not self._closed then self:Destroy() end
    end))
    self:_appendLog("HOLLOWED original-style UI initialized")
    self:SetStatus("Ready")
    return self
end

function Window:_syncToggle(id)
    local toggle = self._toggles[id]
    if not toggle then return end
    local actual = self._manager:GetFeatureState(id)
    if toggle.Value == actual then return end
    self._syncing = true
    toggle:SetValue(actual)
    self._syncing = false
end

function Window:_appendLog(message)
    if self._closed then return end
    self._log[#self._log + 1] = "[" .. clock() .. "] " .. tostring(message)
    while #self._log > MAX_EVENTS do table.remove(self._log, 1) end
    self:_drawLog()
end

function Window:_drawLog()
    if not self._labels or not self._labels.log then return end
    -- The complete last-100 history is exported; display a short live tail
    -- to keep Obsidian's compact groupbox comfortable.
    local tail = {}
    for i = math.max(1, #self._log - 9), #self._log do
        tail[#tail + 1] = self._log[i]
    end
    self._labels.log:SetText(#tail > 0 and table.concat(tail, "\n") or "No events recorded.")
end

function Window:_activeController()
    for _, pair in ipairs({
        { "WalkSpeed", "WalkSpeed" }, { "FlyClassicStudio", "Classic Fly" },
        { "GroundedFlyExperimental", "Grounded Fly (local)" },
    }) do
        if self._manager:GetFeatureState(pair[1]) then return pair[2] end
    end
    return "OFF"
end

function Window:_comparisonText(s)
    if not s then return "no sample" end
    return string.format("total %.1fs, air %.1fs, longest %.1fs, jumps %d",
        s.duration, s.air, s.longest, s.jumps)
end

function Window:_drawComparison()
    if not self._labels.summary then return end
    local active = self._comparison and ("Recording " .. self._comparison.label .. "\n") or ""
    self._labels.summary:SetText(active .. "Skywalker: " ..
        self:_comparisonText(self._results.Skywalker) .. "\nClassic: " ..
        self:_comparisonText(self._results.Classic))
end

function Window:_startComparison(label)
    self:_stopComparison()
    self._comparison = {
        label = label, started = os.clock(),
        duration = 0, air = 0, streak = 0, longest = 0, jumps = 0,
    }
    self:_appendLog("Recording manual " .. label .. " reference; client only")
    self:_drawComparison()
end

function Window:_stopComparison()
    local s = self._comparison
    if not s then return end
    s.duration = os.clock() - s.started
    self._results[s.label] = s
    self._comparison = nil
    self:_appendLog(s.label .. " reference saved: " .. self:_comparisonText(s))
    self:_drawComparison()
end

function Window:_diagnosticsText()
    local lines = {
        "HOLLOWED | DIAGNOSTICS",
        "Captured at " .. os.date("%Y-%m-%d %H:%M:%S"),
        "LOCAL CLIENT ONLY - server authority unavailable",
        "Controller: " .. self:_activeController(),
        "",
        "LIVE VALUES",
    }
    for _, key in ipairs({
        "character", "humanoid", "floor", "position", "velocity", "anchored",
        "controller", "speed", "air", "transition", "jumps",
        "groundedEnabled", "platformExists", "platformPos", "offset",
        "contact", "distance", "server",
    }) do
        lines[#lines + 1] = self._labels[key] and self._labels[key].Text or (key .. ": --")
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "FLIGHT COMPARISON (MANUAL)"
    for _, name in ipairs({ "Skywalker", "Classic" }) do
        lines[#lines + 1] = name .. ": " .. self:_comparisonText(self._results[name])
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "EVENT LOG (last 100)"
    for _, entry in ipairs(self._log) do
        lines[#lines + 1] = entry
    end
    return table.concat(lines, "\n")
end

function Window:_sample(dt)
    if self._closed then return end
    self._elapsed += dt
    if self._elapsed < REFRESH_INTERVAL then return end
    local elapsed = self._elapsed
    self._elapsed = 0
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root and not root:IsA("BasePart") then root = nil end
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local state = humanoid and humanoid:GetState().Name or "Unknown"
    local floor = humanoid and humanoid.FloorMaterial.Name or "Unknown"
    if character ~= self._previousCharacter then
        self._previousCharacter = character
        self._previousPosition = nil
        self._previousFloor = nil
        self._previousState = nil
        self._airTime = 0
        self:_appendLog(character and "Character loaded/respawned" or "Character removed")
    end
    if floor ~= self._previousFloor and self._previousFloor then
        self:_appendLog("FloorMaterial: " .. self._previousFloor .. " > " .. floor)
    end
    if state ~= self._previousState and self._previousState then
        self._lastStateTransition = self._previousState .. " > " .. state
        self:_appendLog("Humanoid: " .. self._lastStateTransition)
    end
    self._previousFloor, self._previousState = floor, state
    if floor == "Air" then
        self._airTime += elapsed
    else
        self._airTime = 0
        if root then self._lastGroundPosition = root.Position end
    end
    local s = self._comparison
    if s then
        if (s.label == "Classic" and not self._manager:GetFeatureState("FlyClassicStudio"))
            or (s.label == "Skywalker" and self:_activeController() ~= "OFF") then
            self:_stopComparison()
        else
            s.duration = os.clock() - s.started
            if floor == "Air" then
                s.air += elapsed
                s.streak += elapsed
                s.longest = math.max(s.longest, s.streak)
            else
                s.streak = 0
            end
        end
    end
    if root then
        if self._previousPosition then
            local distance = (root.Position - self._previousPosition).Magnitude
            if distance > math.max(50, elapsed * 180) then
                self._jumps += 1
                if self._comparison then self._comparison.jumps += 1 end
                self:_appendLog(string.format(
                    "Large position change: %.1f studs / %.2fs; %s/%s; anchored %s; air %.1fs (local)",
                    distance, elapsed, floor, state, tostring(root.Anchored), self._airTime))
            end
        end
        self._previousPosition = root.Position
    else
        self._previousPosition = nil
    end
    local info = self._manager:GetFeatureDebugInfo("GroundedFlyExperimental")
    local platform = info and info.PlatformExists == true
    if platform ~= self._previousPlatform then
        self._previousPlatform = platform
        self:_appendLog("Local support " .. (platform and "created" or "removed"))
    end
    if self._paused then return end
    local speed = self._manager:GetFeatureState("FlyClassicStudio")
        and self._manager:GetFeatureSpeed("FlyClassicStudio")
        or self._manager:GetFeatureSpeed("WalkSpeed") or 0
    local values = {
        character = character and "YES" or "NO",
        humanoid = state,
        floor = floor,
        position = root and fmt(root.Position) or "--",
        velocity = root and fmt(root.AssemblyLinearVelocity) or "--",
        anchored = root and tostring(root.Anchored) or "--",
        controller = self:_activeController(),
        speed = tostring(speed) .. " studs/s",
        air = string.format("%.1fs (client)", self._airTime),
        transition = self._lastStateTransition,
        jumps = tostring(self._jumps),
        groundedEnabled = self._manager:GetFeatureState("GroundedFlyExperimental") and "ON" or "OFF",
        platformExists = platform and "YES (local)" or "NO",
        platformPos = info and info.PlatformPosition and fmt(info.PlatformPosition) or "--",
        offset = info and string.format("%+.2f studs", info.VerticalOffset or 0) or "--",
        contact = info and (info.LocalContactCandidate and "Candidate YES" or "Candidate NO") or "--",
        distance = info and info.FeetToPlatform and string.format("%.2f studs", info.FeetToPlatform) or "--",
        server = "NOT AVAILABLE",
    }
    for id, value in pairs(values) do
        local label = self._labels[id]
        if label then
            local caption = {
                character = "Character", humanoid = "Humanoid", floor = "FloorMaterial",
                position = "Root Position", velocity = "Root Velocity", anchored = "Anchored",
                controller = "Active Controller", speed = "Speed", air = "Airborne",
                transition = "State Transition", jumps = "Position Jumps",
                groundedEnabled = "Controller", platformExists = "Platform",
                platformPos = "Platform Position", offset = "Offset", contact = "Contact",
                distance = "Feet Distance", server = "Server Authority",
            }
            label:SetText((caption[id] or id) .. ": " .. tostring(value))
        end
    end
    self:_drawComparison()
end

function Window:Notify(message)
    if self._closed then return end
    pcall(function() self._library:Notify(tostring(message), 3) end)
end

function Window:SetStatus(status)
    self._status = tostring(status)
end

function Window:Destroy()
    if self._closed then return end
    self._closed = true
    self._lightingControls:Cleanup()
    if self._proximityCleanup then self._proximityCleanup() end
    if self._staffColorsCleanup then self._staffColorsCleanup() end
    if self._menuCameraCleanup then self._menuCameraCleanup() end
    if self._spectateRowCleanup then self._spectateRowCleanup() end
    if self._betterManaCleanup then self._betterManaCleanup() end
    if self._attackManaCleanup then self._attackManaCleanup() end
    if self._autoChestCleanup then self._autoChestCleanup() end
    if self._ingredientSpawnCleanup then self._ingredientSpawnCleanup() end
    if self._vantaNotifyCleanup then self._vantaNotifyCleanup() end
    if self._dungeonLootCleanup then self._dungeonLootCleanup() end
    if self._dungeonRoseCleanup then self._dungeonRoseCleanup() end
    if self._dungeonHazardCleanup then self._dungeonHazardCleanup() end
    if self._dungeonFreecamCleanup then self._dungeonFreecamCleanup() end
    if self._flyCleanup then self._flyCleanup() end
    if self._glideCleanup then self._glideCleanup() end
    if self._manaRun then self._manaRun:Disable() end
    if self._noStunCleanup then self._noStunCleanup() end
    if self._climbSpeedCleanup then self._climbSpeedCleanup() end
    if self._speedBoostCleanup then self._speedBoostCleanup() end
    if self._noFallCleanup then self._noFallCleanup() end
    self._maid:Clean()
    pcall(function() self._library:Unload() end)
end

return Window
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
        manager:RegisterFeature("InstantChestPickup", InstantChestPickup.new())
        manager:RegisterFeature("InfiniteYieldNoclip", InfiniteYieldNoclip.new())
        manager:RegisterFeature("TemperatureLock", TemperatureLock.new())
        -- DiggingESP provided by bundle
        manager:RegisterFeature("DiggingESP", DiggingESP.new())
        -- ShipwreckESP provided by bundle
        manager:RegisterFeature("ShipwreckESP", ShipwreckESP.new())
        manager:RegisterFeature("LightningFieldESP", InterestPointESP.new("LightningField"))
        manager:RegisterFeature("BoxESP", InterestPointESP.new("Box"))
        manager:RegisterFeature("BrazierESP", InterestPointESP.new("Brazier"))
        manager:RegisterFeature("WallRootsESP", InterestPointESP.new("WallRoots"))
        manager:RegisterFeature("ElementalDoorESP", InterestPointESP.new("ElementalDoor"))
        manager:RegisterFeature("FrozenDoorESP", InterestPointESP.new("FrozenDoor"))
        manager:RegisterFeature("FrozenHoarderESP", InterestPointESP.new("FrozenHoarder"))
        manager:RegisterFeature("GaleLeverESP", InterestPointESP.new("GaleLever"))
        manager:RegisterFeature("SnakeESP", InterestPointESP.new("Snake"))
        manager:RegisterFeature("HippoESP", InterestPointESP.new("Hippo"))
        manager:RegisterFeature("CrocodileESP", InterestPointESP.new("Crocodile"))
        manager:RegisterFeature("HealPlantESP", IngredientESP.new("HealPlant"))
        manager:RegisterFeature("ReizokoESP", IngredientESP.new("Reizoko"))
        manager:RegisterFeature("VantaBlackESP", IngredientESP.new("VantaBlack"))
        manager:RegisterFeature("FireRootESP", IngredientESP.new("FireRoot"))
        manager:RegisterFeature("BirdPlantESP", IngredientESP.new("BirdPlant"))
        manager:RegisterFeature("PlayerESP", PlayerESP.new())
    end,
}

function GameLoader.IsSupported(placeId)
    -- HOLLOWED can initialize in any Roblox experience.
    -- Individual features may require objects unique to the original game.
    return true
end

function GameLoader.Load(placeId, reportProgress)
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

local player = Players.LocalPlayer
if not player then
    warn("[HOLLOWED] LocalPlayer is unavailable (requires client execution).")
    return
end
player:WaitForChild("PlayerGui")
-- Remove any leftover green selection overlays from earlier color-v1 runs.
for _,container in ipairs({player:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}) do
    if container then
        for _,item in ipairs(container:GetDescendants()) do
            if item.Name=="HOLLOWED_ObservedPlayer_color_v1" or item.Name=="HOLLOWED_ObservedPlayerStroke" then
                pcall(function() item:Destroy() end)
            end
        end
    end
end

-- Remove stale HOLLOWED windows before creating the new one. Some old builds
-- gave their ScreenGui a different name, so check the title as a fallback.
for _, container in ipairs({ player:FindFirstChildOfClass("PlayerGui"), game:GetService("CoreGui") }) do
    if container then
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("ScreenGui") then
                local obsolete = child.Name == "HOLLOWED_MainWindow"
                    or child.Name == "HOLLOWED_UI"
                if not obsolete then
                    local label = child:FindFirstChild("HOLLOWED", true)
                    obsolete = label ~= nil and label:IsA("TextLabel") and label.Text == "HOLLOWED"
                end
                if obsolete then pcall(function() child:Destroy() end) end
            end
        end
    end
end

-- Disarm older No Fall interception if it was previously installed.
local previousHook = environment["HOLLOWED_HydroxideNoFallHook_v1"]
if type(previousHook)=="table" then previousHook.enabled=false end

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
    progress("Build: color-v1 | JOIN-98 | Initializing on PlaceId: " .. tostring(game.PlaceId))
    session.Manager = GameLoader.Load(game.PlaceId, progress)
    progress("Initializing HOLLOWED interface...")
    session.Window = MainWindow.new(session.Manager, game.PlaceId)
    session.Window:SetStatus("Ready")
    session.Window:Notify("HOLLOWED ready - some features are game-specific")
    session.Window._gui.Destroying:Connect(function()
        session:Cleanup()
    end)
    progress("Ready. HOLLOWED UI: World ESP plus Player Observe and Progression / Config. Key: RightControl.")
end, function(err)
    return tostring(err) .. "\n" .. debug.traceback()
end)
if not ok then
    warn("[HOLLOWED] Startup failed: " .. tostring(failure))
    session:Cleanup()
    -- This runtime handles startup errors internally, so the loader's
    -- xpcall does not detect them. Display the reason in-game.
    pcall(function()
        local pg=player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        local previous=pg:FindFirstChild("HOLLOWED_StartupError")
        if previous then previous:Destroy() end
        local gui=Instance.new("ScreenGui")
        gui.Name="HOLLOWED_StartupError"
        gui.ResetOnSpawn=false
        gui.DisplayOrder=10000
        local label=Instance.new("TextLabel")
        label.Size=UDim2.fromOffset(850,90)
        label.AnchorPoint=Vector2.new(0.5,0)
        label.Position=UDim2.new(0.5,0,0,65)
        label.BackgroundColor3=Color3.fromRGB(34,12,12)
        label.TextColor3=Color3.fromRGB(255,230,230)
        label.TextWrapped=true
        label.Font=Enum.Font.Code
        label.TextSize=15
        label.Text="HOLLOWED runtime startup error: "..tostring(failure):sub(1,370)
        label.Parent=gui
        gui.Parent=pg
    end)
end
