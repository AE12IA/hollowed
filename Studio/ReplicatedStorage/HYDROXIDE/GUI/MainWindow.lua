--!strict
-- HOLLOWED-inspired window: original dark scheme, sidebar tabs and 0.1s switch tweens.
-- UI only talks to FeatureManager; it never creates ESP objects itself.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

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
