--!strict
-- Roblox Studio-compatible client-side chest visualizer.
-- Only a feature controller: it does not create its own settings/menu UI.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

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
    gui.Name = "HydroxideChestESP"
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
                highlight.Name = "HydroxideChestESPOutline"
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
