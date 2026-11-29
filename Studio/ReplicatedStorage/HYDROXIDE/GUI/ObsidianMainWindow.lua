--!strict
-- HOLLOWED feature adapter for the ORIGINAL HYDROXIDE Obsidian UI library.
-- The visual shell, tabs, switches, sliders, fonts and groupboxes are upstream.
-- This module only connects HOLLOWED feature controllers and local diagnostics.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)
local originalFactory = require(script.Parent.ObsidianLibrary)

local Window = {}
Window.__index = Window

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
    }, Window)

    -- Library is the same dependency used by HYDROXIDE, not a visual imitation.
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
        Footer = "HYDROXIDE-style interface  |  client-side tools",
        NotifySide = "Left",
        Center = true,
        AutoShow = true,
        Resizable = true,
        DisableSearch = false,
        Size = UDim2.fromOffset(780, 600),
        ToggleKeybind = Config.DefaultKeybind,
        ShowCustomCursor = false,
    })
    self._window = main
    self._gui = library.ScreenGui
    self._gui.Name = "HOLLOWED_MainWindow"

    local visualTab = main:AddTab("Visuals", "eye")
    local worldTab = main:AddTab("World", "globe")
    local movementTab = main:AddTab("Movement", "wind")
    local diagnosticTab = main:AddTab("Diagnostics", "activity")
    local interfaceTab = main:AddTab("Interface", "monitor")
    local configTab = main:AddTab("Config", "save")

    local espBox = visualTab:AddLeftGroupbox("World ESP")
    local worldInfo = worldTab:AddLeftGroupbox("Interest Points")
    local movementBox = movementTab:AddLeftGroupbox("Movement")
    local movementOptions = movementTab:AddRightGroupbox("Experimental")
    local characterBox = diagnosticTab:AddLeftGroupbox("Character / Movement")
    local supportBox = diagnosticTab:AddRightGroupbox("Grounded Fly (Local)")
    local logBox = diagnosticTab:AddLeftGroupbox("Event Log")
    local comparisonBox = diagnosticTab:AddRightGroupbox("Flight Comparison")
    local interfaceBox = interfaceTab:AddLeftGroupbox("HOLLOWED")
    local configurationBox = configTab:AddLeftGroupbox("Session")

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
                -- Only one movement/flight physics controller at a time.
                if enabled then
                    if featureId == "FlyClassicStudio" or featureId == "GroundedFlyExperimental" then
                        for _, other in ipairs({ "WalkSpeed", "FlyClassicStudio", "GroundedFlyExperimental" }) do
                            if other ~= featureId and manager:HasFeature(other) then
                                manager:SetFeatureState(other, false)
                            end
                        end
                    elseif featureId == "WalkSpeed" then
                        for _, other in ipairs({ "FlyClassicStudio", "GroundedFlyExperimental" }) do
                            if manager:HasFeature(other) then
                                manager:SetFeatureState(other, false)
                            end
                        end
                    elseif featureId == "ClassicWingsVisuals"
                        and not manager:GetFeatureState("FlyClassicStudio") then
                        self:Notify("Enable Classic Fly first; wings are cosmetic only")
                        self:_syncToggle(featureId)
                        return
                    end
                end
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
    worldInfo:AddLabel("InterestPoints • locally streamed locations")
    worldInfo:AddLabel("Chest / Digging / Shipwreck: each up to 30 outlines")
    worldInfo:AddLabel("Markers reflect client-visible objects only.")

    addToggle(movementBox, "WalkSpeed", "WalkSpeed", "Local Humanoid.WalkSpeed")
    addToggle(movementBox, "FlyClassicStudio", "Classic Fly", "Original RenderStepped flight")
    addToggle(movementBox, "GroundedFlyExperimental", "Grounded Fly (Client)", "Local support only")
    addToggle(movementOptions, "ClassicWingsVisuals", "Classic Wings Visuals", "Cosmetic only; no Skywalker authority")

    movementBox:AddSlider("HOLLOWED_MovementSpeed", {
        Text = "Movement Speed",
        Default = Config.WalkSpeedDefault or 16,
        Min = 0,
        Max = Config.FlyMaxSpeed,
        Rounding = 0,
        Suffix = " studs/s",
        Callback = function(speed)
            if self._closed then return end
            for _, featureId in ipairs({ "WalkSpeed", "FlyClassicStudio", "GroundedFlyExperimental" }) do
                if manager:HasFeature(featureId) then
                    manager:SetFeatureSpeed(featureId, speed)
                end
            end
        end,
    })
    movementOptions:AddSlider("HOLLOWED_SupportOffset", {
        Text = "Local Support Offset",
        Default = 0, Min = -1.5, Max = 1.5, Rounding = 2,
        Suffix = " studs",
        Callback = function(offset)
            if manager:HasFeature("GroundedFlyExperimental") then
                manager:SetFeatureOffset("GroundedFlyExperimental", offset)
            end
        end,
    })
    movementOptions:AddLabel("Local support does NOT establish server ground.")
    movementOptions:AddLabel("Wings are cosmetic and cannot authorize flight.")

    for _, entry in ipairs({
        { "Character", "character" }, { "Humanoid", "humanoid" },
        { "FloorMaterial", "floor" }, { "Root Position", "position" },
        { "Root Velocity", "velocity" }, { "Anchored", "anchored" },
        { "Active Controller", "controller" }, { "Speed", "speed" },
        { "Airborne", "air" }, { "State Transition", "transition" },
        { "Position Jumps", "jumps" },
    }) do
        self._labels[entry[2]] = characterBox:AddLabel(entry[1] .. ": --")
    end
    for _, entry in ipairs({
        { "Controller", "groundedEnabled" }, { "Platform", "platformExists" },
        { "Platform Position", "platformPos" }, { "Offset", "offset" },
        { "Contact", "contact" }, { "Feet Distance", "distance" },
        { "Server Authority", "server" },
    }) do
        self._labels[entry[2]] = supportBox:AddLabel(entry[1] .. ": --")
    end
    self._labels.server:SetText("Server Authority: NOT AVAILABLE")

    self._labels.log = logBox:AddLabel("No events recorded.", true)
    self._labels.summary = comparisonBox:AddLabel("Skywalker: no sample\nClassic: no sample", true)

    logBox:AddButton("Clear Logs", function()
        table.clear(self._log)
        self:_drawLog()
    end)
    logBox:AddButton("Copy Diagnostics", function()
        local snapshot = self:_diagnosticsText()
        local clipboard = (type(setclipboard) == "function" and setclipboard)
            or (type(toclipboard) == "function" and toclipboard)
        if clipboard then
            local ok = pcall(clipboard, snapshot)
            if ok then
                self:Notify("Diagnostics copied")
                return
            end
        end
        -- Upstream library supports a TextBox via AddInput; expose a selectable
        -- fallback in the original style rather than depending on F9.
        if self._copyInput and self._copyInput.SetValue then
            self._copyInput:SetValue(snapshot)
        end
        self:Notify("Clipboard unavailable: select export text below")
    end)
    self._copyInput = logBox:AddInput("HOLLOWED_Export", {
        Text = "Selectable Export",
        Default = "Press Copy Diagnostics",
        Finished = false,
        ClearTextOnFocus = false,
    })
    logBox:AddButton("Pause / Resume Live Values", function()
        self._paused = not self._paused
        self:Notify(self._paused and "Live display paused" or "Live display resumed")
    end)
    comparisonBox:AddLabel("Activate genuine Skywalker yourself, then record.")
    comparisonBox:AddButton("Record Skywalker", function()
        if self:_activeController() ~= "OFF" then
            self:Notify("Disable HOLLOWED movement controllers first")
            return
        end
        self:_startComparison("Skywalker")
    end)
    comparisonBox:AddButton("Record Classic", function()
        if not manager:GetFeatureState("FlyClassicStudio") then
            self:Notify("Enable Classic Fly before recording")
            return
        end
        self:_startComparison("Classic")
    end)
    comparisonBox:AddButton("Stop / Save", function()
        self:_stopComparison()
    end)

    interfaceBox:AddLabel("Original HYDROXIDE Obsidian UI library")
    interfaceBox:AddLabel("HOLLOWED functionality / original visual components")
    interfaceBox:AddLabel("RightControl: show or hide")
    interfaceBox:AddButton("Hide Window", function()
        library:Toggle(false)
    end)
    configurationBox:AddButton("Disable All Features", function()
        for _, featureId in ipairs({
            "ClassicWingsVisuals", "ChestESP", "DiggingESP", "ShipwreckESP",
            "WalkSpeed", "FlyClassicStudio", "GroundedFlyExperimental",
        }) do
            if manager:HasFeature(featureId) then
                manager:SetFeatureState(featureId, false)
            end
        end
        self:Notify("All features disabled")
    end)
    configurationBox:AddButton("Unload HOLLOWED", function()
        self:Destroy()
    end)
    configurationBox:AddLabel("GUI license: GPL-3.0-or-later (original HYDROXIDE)")

    self._maid:Give(manager:OnStateChanged(function(id, enabled)
        self:_syncToggle(id)
        self:_appendLog(id .. (enabled and " enabled" or " disabled"))
    end))
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        self:_sample(dt)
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
        "HOLLOWED | ORIGINAL HYDROXIDE STYLE",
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
    self._maid:Clean()
    pcall(function() self._library:Unload() end)
end

return Window
