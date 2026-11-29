-- HYDROXIDE - bundled standalone Luau client runtime.
-- Generated from the canonical Studio ModuleScripts; no separate GUI or separate ESP state.
-- This file is loaded by loader.lua, not executed through Roblox Studio's require system.
-- Source modules (FeatureManager, ChestESP, GUI) are scoped in this single chunk.

local Config = (function()
--!strict
-- HYDROXIDE Studio edition: shared, static configuration.
return {
    TargetPlaceId = 77356854247251,
    Brand = "HYDROXIDE",
    ChestPrefix = "ChestPreset_",
    ChestMaxDistance = 2000, -- studs
    ChestMaxHighlights = 30,
    ChestUpdateInterval = 0.15,
    ChestColor = Color3.fromRGB(255, 214, 80),
    DefaultKeybind = Enum.KeyCode.RightControl,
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
end)()

local MainWindow = (function()
--!strict
-- HYDROXIDE-inspired window: original dark scheme, sidebar tabs and 0.1s switch tweens.
-- UI only talks to FeatureManager; it never creates ESP objects itself.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

-- imported from the bundled local module scope
-- imported from the bundled local module scope

local MainWindow = {}
MainWindow.__index = MainWindow

local THEME_ORDER = { "Default", "Nord", "Dracula" }
local KEY_ORDER = { Enum.KeyCode.RightControl, Enum.KeyCode.F4, Enum.KeyCode.F6 }
local SWITCH_TWEEN = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PAGE_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
    assert(player, "HYDROXIDE needs a LocalPlayer")
    local playerGui = player:WaitForChild("PlayerGui")
    local existing = playerGui:FindFirstChild("HYDROXIDE_MainWindow")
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
    }, MainWindow)
    local palette = Config.Themes.Default

    local gui = new("ScreenGui", {
        Name = "HYDROXIDE_MainWindow",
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
    local brand = text(header, "HYDROXIDE", 21, palette.Accent, "bold")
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

    local pages = { "Home", "Visuals", "Settings" }
    for i, name in ipairs(pages) do
        local nav = new("TextButton", {
            Name = "Nav_" .. name,
            Text = (name == "Home" and "⌂   " or name == "Visuals" and "◇   " or "⚙   ") .. name,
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
    self._maid:Give(manager:OnStateChanged(function(id, enabled)
        if id == "ChestESP" then
            self:_drawChestToggle(enabled)
            self:_refreshStatus()
        end
    end))

    self:SetTheme("Default")
    self:ShowPage("Home")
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
    self:_pageTitle(page, "Home", "Your connected HYDROXIDE control center")
    local hero = self:_panel(page, 76, 110)
    local wordmark = text(hero, "H Y D R O X I D E", 24, scheme.Accent, "bold")
    wordmark.Position = UDim2.fromOffset(18, 16)
    wordmark.Size = UDim2.new(1, -36, 0, 33)
    self:_bind(wordmark, "TextColor3", "Accent")
    local description = text(hero, "Game-specific client  •  Interface connected to FeatureManager", 12, scheme.Muted)
    description.Position = UDim2.fromOffset(19, 59)
    description.Size = UDim2.new(1, -35, 0, 32)
    self:_bind(description, "TextColor3", "Muted")

    local details = self:_panel(page, 201, 140)
    self._gameLabel = self:_panelLine(details, 14, "Experience", "Resolving...")
    self:_panelLine(details, 45, "Place ID", tostring(placeId))
    self._statusLabel = self:_panelLine(details, 76, "Loader status", "Initializing")
    self._featureLabel = self:_panelLine(details, 107, "Chest ESP", "OFF")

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
    local panel = self:_panel(page, 76, 168)
    local section = text(panel, "WORLD ESP", 13, scheme.Accent, "bold")
    section.Position = UDim2.fromOffset(18, 13)
    section.Size = UDim2.new(1, -32, 0, 22)
    self:_bind(section, "TextColor3", "Accent")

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
    self:_drawChestToggle(false)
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
        local ok = self._manager:DisableFeature("ChestESP")
        if ok then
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
    local scheme = Config.Themes[self._themeName]
    local notification = new("TextLabel", {
        Name = "HYDROXIDE_Notification",
        Size = UDim2.fromOffset(390, 52),
        Position = UDim2.new(1, -410, 1, -78),
        BackgroundColor3 = scheme.Panel,
        TextColor3 = scheme.Text,
        Font = Enum.Font.Code,
        TextSize = 15,
        TextWrapped = true,
        Text = "  HYDROXIDE  •  " .. tostring(message),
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
-- imported from the bundled local module scope
-- imported from the bundled local module scope

local GameLoader = {}

local PLACE_FEATURES = {
    [77356854247251] = function(manager)
        -- Only require game-specific features after the PlaceId is validated.
-- imported from the bundled local module scope
        manager:RegisterFeature("ChestESP", ChestESP.new())
    end,
}

function GameLoader.IsSupported(placeId)
    return placeId == Config.TargetPlaceId and PLACE_FEATURES[placeId] ~= nil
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
        PLACE_FEATURES[placeId](manager)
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
local SESSION_KEY = "HYDROXIDE_StudioEdition_Session"

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if game.PlaceId ~= Config.TargetPlaceId then
    warn(string.format(
        "[HYDROXIDE] Unsupported game. PlaceId %d required; current PlaceId is %d.",
        Config.TargetPlaceId, game.PlaceId
    ))
    return
end

local player = Players.LocalPlayer
if not player then
    warn("[HYDROXIDE] LocalPlayer is unavailable (requires client execution).")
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
        print("[HYDROXIDE] " .. tostring(message))
    end
    progress("Checking place ID: " .. tostring(game.PlaceId))
    session.Manager = GameLoader.Load(game.PlaceId, progress)
    progress("Initializing HYDROXIDE interface...")
    session.Window = MainWindow.new(session.Manager, game.PlaceId)
    session.Window:SetStatus("Ready")
    session.Window:Notify("HYDROXIDE ready - Chest ESP is OFF")
    session.Window._gui.Destroying:Connect(function()
        session:Cleanup()
    end)
    progress("Ready. Visuals > Chest ESP. Key: RightControl.")
end, function(err)
    return tostring(err) .. "\n" .. debug.traceback()
end)
if not ok then
    warn("[HYDROXIDE] Startup failed: " .. tostring(failure))
    session:Cleanup()
end
