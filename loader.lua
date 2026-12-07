-- HOLLOWED permanent latest-release loader. Fetches the highest verified runtime from main.
-- Permanent entry point: AE12IA/hollowed/main/loader.lua
-- Universal PlaceId support. Retain the verified-release fallback.
local MIN_RELEASE = 123
local REVISION_PREFIX = "JOIN-"
local PIN = "583442ef3281a14e7df24e25ac10e828eec25bcc"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
local pg = player and player:WaitForChild("PlayerGui", 15)
local core = game:GetService("CoreGui")
local roots = {pg, core}
-- Remove leftover status overlays from earlier HOLLOWED loader sessions.
for _,root in ipairs(roots) do
    if root then
        for _,child in ipairs(root:GetChildren()) do
            if child:IsA("ScreenGui") and (
                child.Name=="HOLLOWED_LoaderStatus"
                or child.Name=="HOLLOWED_Join24Diagnostic"
                or child.Name=="HOLLOWED_StartupError"
            ) then
                pcall(function() child:Destroy() end)
            end
        end
    end
end

local function status(text, failed)
    warn("[HOLLOWED loader] " .. tostring(text))
    if not pg then return end
    pcall(function()
        local old = pg:FindFirstChild("HOLLOWED_LoaderStatus")
        if old then old:Destroy() end
        local gui = Instance.new("ScreenGui")
        gui.Name = "HOLLOWED_LoaderStatus"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 100000
        local label = Instance.new("TextLabel")
        label.Name = "Status"
        label.AnchorPoint = Vector2.new(0.5, 0)
        label.Position = UDim2.new(0.5, 0, 0, 45)
        label.Size = UDim2.new(0.85, 0, 0, 64)
        label.BackgroundColor3 = Color3.fromRGB(failed and 65 or 20, 20, 26)
        label.TextColor3 = Color3.fromRGB(255, 240, 240)
        label.TextWrapped = true
        label.Font = Enum.Font.Code
        label.TextSize = 14
        label.Text = "HOLLOWED loader: " .. tostring(text):sub(1, 330)
        label.Parent = gui
        gui.Parent = pg
        -- Success notices vanish quickly; errors stay briefly for diagnosis.
        -- Guard against an older status callback deleting a newer overlay.
        task.delay(failed and 8 or 2,function()
            if gui.Parent then gui:Destroy() end
        end)
    end)
end

local function windows()
    local found = {}
    for _, root in ipairs(roots) do
        if root then
            for _, item in ipairs(root:GetDescendants()) do
                if item:IsA("ScreenGui") and item.Name == "HOLLOWED_MainWindow" then
                    table.insert(found, item)
                end
            end
        end
    end
    return found
end
local function releaseOf(gui)
    if not gui then return 0 end
    return tonumber(gui:GetAttribute("HOLLOWED_Release")) or 0
end
local function clearOldWindows()
    for _, root in ipairs(roots) do
        if root then
            for _, item in ipairs(root:GetChildren()) do
                if item:IsA("ScreenGui") and item.Name ~= "HOLLOWED_LoaderStatus" then
                    local isOld = item.Name == "HOLLOWED_MainWindow" or item.Name == "HOLLOWED_UI"
                    if not isOld then
                        local title = item:FindFirstChild("HOLLOWED", true)
                        isOld = title and title:IsA("TextLabel") and title.Text == "HOLLOWED"
                    end
                    if isOld then pcall(function() item:Destroy() end) end
                end
            end
        end
    end
end
local function fetchRuntime()
    -- Do not select an old pinned release ahead of main. The highest verified
    -- main-branch release wins, even when CDN endpoints disagree.
    local sources = {
        "https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua",
        "https://cdn.jsdelivr.net/gh/AE12IA/hollowed@main/standalone/hydroxide.lua",
        "https://raw.githubusercontent.com/AE12IA/hollowed/"..PIN.."/standalone/hydroxide.lua",
    }
    local bestSource, bestNumber, bestId = nil, MIN_RELEASE-1, nil
    local problems = {}
    for i, url in ipairs(sources) do
        for attempt=1,2 do
            local suffix=(url:find("?",1,true) and "&" or "?").."hollowed_latest="..HttpService:GenerateGUID(false)
            local ok, body=pcall(function() return game:HttpGet(url..suffix,true) end)
            if ok and type(body)=="string" then
                local number=tonumber(body:match("%-%- ReleaseNumber:%s*(%d+)")) or 0
                local expected="color-v1 / JOIN-"..tostring(number)
                local guiRelease='self._gui:SetAttribute("HOLLOWED_Release", '..tostring(number)..')'
                local guiRevision='self._gui:SetAttribute("HOLLOWED_Revision", "JOIN-'..tostring(number)..'")'
                if number>=MIN_RELEASE and body:find(expected,1,true)
                    and body:find("HOLLOWED_MainWindow",1,true)
                    and body:find(guiRelease,1,true)
                    and body:find(guiRevision,1,true)
                    and number>bestNumber then
                    bestSource,bestNumber,bestId=body,number,i
                elseif number>=MIN_RELEASE and
                    (not body:find(guiRelease,1,true) or not body:find(guiRevision,1,true)) then
                    table.insert(problems,"source "..i.." GUI attributes mismatch release "..number)
                elseif number<MIN_RELEASE then
                    table.insert(problems,"source "..i.." returned stale release "..number)
                elseif number>bestNumber and not body:find(expected,1,true) then
                    table.insert(problems,"source "..i.." lacks matching revision marker")
                end
            else
                table.insert(problems,"source "..i..": "..tostring(body):sub(1,90))
            end
        end
    end
    return bestSource,bestNumber,bestId or table.concat(problems," | ")
end
status("Permanent loader active: locating latest verified release (minimum JOIN-123)...", false)
local source, version, sourceId = fetchRuntime()
if not source then
    status("Latest runtime fetch failed; refusing to load older than JOIN-123. " .. tostring(sourceId), true)
    return
end
local compiled, compileError = loadstring(source)
if not compiled then
    status("Runtime compile failed: " .. tostring(compileError), true)
    return
end
clearOldWindows()
status("Verified release " .. version .. " from source " .. sourceId .. "; starting...", false)
local ok, failure = pcall(compiled)
if not ok then
    status("Runtime execution failed: " .. tostring(failure), true)
    return
end
local verified
for _, window in ipairs(windows()) do
    if releaseOf(window) == version and window:GetAttribute("HOLLOWED_Revision") == REVISION_PREFIX..tostring(version) then
        verified = window
        break
    end
end
if not verified then
    local startup
    if pg then
        local notice = pg:FindFirstChild("HOLLOWED_StartupError")
        local label = notice and notice:FindFirstChildWhichIsA("TextLabel", true)
        startup = label and label.Text
    end
    local found={}
    for _,window in ipairs(windows()) do
        table.insert(found,tostring(releaseOf(window)).."/"..tostring(window:GetAttribute("HOLLOWED_Revision")))
    end
    status("Release "..tostring(version).." did not create its matching GUI. "
        ..tostring(startup or "No runtime error overlay.")
        .." Found windows: "..(#found>0 and table.concat(found,", ") or "none")
        .."; source "..tostring(sourceId), true)
    return
end
-- No automatic window restoration: a disappeared window stays closed.
local verifiedRelease=version
status("SUCCESS: verified JOIN-"..verifiedRelease.." (source "..sourceId..").", false)
print("[HOLLOWED] Permanent loader verified JOIN-"..tostring(version)..".")



-- Client-only flight telemetry v3: grounded/takeoff position, airtime,
-- recent motion/physics trace, collision probe and respawn suppression.
-- Read-only observations cannot identify or disable server-side validation.
do
    local RunService = game:GetService("RunService")
    if pg then
        local existing = pg:FindFirstChild("HOLLOWED_FlyTelemetry")
        if existing then
            local priorCleanup = existing:FindFirstChild("CleanupSignal")
            if priorCleanup and priorCleanup:IsA("BindableEvent") then
                priorCleanup:Fire()
            end
            existing:Destroy()
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "HOLLOWED_FlyTelemetry"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 100001
        gui.IgnoreGuiInset = true
        gui.Parent = pg

        local frame = Instance.new("Frame")
        frame.Name = "TelemetryPanel"
        frame.Size = UDim2.fromOffset(390, 419)
        frame.Position = UDim2.new(1, -404, 0, 100)
        frame.BackgroundColor3 = Color3.fromRGB(25, 27, 34)
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 7)
        corner.Parent = frame

        local function label(name, pos, size, textValue, fontSize)
            local l = Instance.new("TextLabel")
            l.Name = name
            l.Position = pos
            l.Size = size
            l.BackgroundTransparency = 1
            l.TextColor3 = Color3.fromRGB(233, 239, 246)
            l.Font = Enum.Font.Code
            l.TextSize = fontSize
            l.TextWrapped = true
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextYAlignment = Enum.TextYAlignment.Top
            l.Text = textValue
            l.Parent = frame
            return l
        end
        label("Title", UDim2.fromOffset(10, 9), UDim2.fromOffset(310, 22),
            "HOLLOWED | Client Fly Telemetry v3", 14)
        local stats = label("Stats", UDim2.fromOffset(10, 37), UDim2.fromOffset(370, 160),
            "Waiting for character...", 12)

        local function button(name, txt, pos, size)
            local b = Instance.new("TextButton")
            b.Name = name
            b.Position = pos
            b.Size = size
            b.BackgroundColor3 = Color3.fromRGB(53, 58, 68)
            b.TextColor3 = Color3.fromRGB(242, 245, 249)
            b.BorderSizePixel = 0
            b.Font = Enum.Font.Code
            b.TextSize = 12
            b.Text = txt
            b.Parent = frame
            return b
        end

        local minimize = button("Minimize", "-", UDim2.new(1, -32, 0, 7), UDim2.fromOffset(24, 23))
        local copyButton = button("CopyReport", "Copy report", UDim2.fromOffset(10, 381), UDim2.fromOffset(104, 26))
        local hint = label("Hint", UDim2.fromOffset(123, 384), UDim2.fromOffset(260, 25),
            "Network owner/server position not observable", 11)
        hint.TextColor3 = Color3.fromRGB(183, 190, 202)

        local scroll = Instance.new("ScrollingFrame")
        scroll.Name = "Events"
        scroll.Position = UDim2.fromOffset(10, 203)
        scroll.Size = UDim2.fromOffset(370, 171)
        scroll.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = UDim2.fromOffset(0, 150)
        scroll.Parent = frame

        local logText = Instance.new("TextLabel")
        logText.Name = "EventText"
        logText.Position = UDim2.fromOffset(5, 5)
        logText.Size = UDim2.new(1, -12, 0, 140)
        logText.BackgroundTransparency = 1
        logText.TextColor3 = Color3.fromRGB(213, 227, 236)
        logText.Font = Enum.Font.Code
        logText.TextSize = 11
        logText.TextWrapped = true
        logText.TextXAlignment = Enum.TextXAlignment.Left
        logText.TextYAlignment = Enum.TextYAlignment.Top
        logText.Text = ""
        logText.Parent = scroll

        local connections = {}
        local closed = false
        local function cleanup()
            if closed then return end
            closed = true
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
        end
        local cleanupSignal = Instance.new("BindableEvent")
        cleanupSignal.Name = "CleanupSignal"
        cleanupSignal.Parent = gui
        table.insert(connections, cleanupSignal.Event:Connect(cleanup))
        table.insert(connections, gui.Destroying:Connect(cleanup))

        local started = os.clock()
        local events = {}
        local snapshot = "Waiting for a character"
        local snapbacks = 0
        local function refreshLog()
            logText.Text = table.concat(events, "\n")
            local height = math.max(140, math.ceil(#logText.Text / 48) * 17 + #events * 8)
            logText.Size = UDim2.new(1, -12, 0, height)
            scroll.CanvasSize = UDim2.fromOffset(0, height + 10)
            scroll.CanvasPosition = Vector2.zero
        end
        local function record(message)
            local event = string.format("+%.1fs %s", os.clock() - started, message)
            table.insert(events, 1, event)
            if #events > 100 then table.remove(events) end
            refreshLog()
        end

        local minimized = false
        table.insert(connections, minimize.MouseButton1Click:Connect(function()
            minimized = not minimized
            minimize.Text = minimized and "+" or "-"
            frame.Size = UDim2.fromOffset(390, minimized and 193 or 419)
            scroll.Visible = not minimized
            copyButton.Visible = not minimized
            hint.Visible = not minimized
        end))
        table.insert(connections, copyButton.MouseButton1Click:Connect(function()
            local report = "HOLLOWED client-only movement report\nRelease JOIN-" .. tostring(version)
                .. "\n" .. snapshot .. "\n" .. table.concat(events, "\n")
            local clipboard = setclipboard or toclipboard
            if type(clipboard) == "function" then
                local success = pcall(clipboard, report)
                record(success and "Report copied to clipboard" or "Clipboard failed")
            else
                record("Clipboard unavailable in this client")
            end
        end))

        -- Suppress false positives during character replacement/spawn.
        local lastRoot, lastChar, lastPos, lastVelocity, lastSample
        local seenCharacter = player.Character ~= nil
        local lastState, lastAnchored, lastFloor
        local lastCorrectionAt, lastUI = -1e9, 0
        local characterChangedAt = os.clock()
        local respawns = 0

        -- Only persist a grounded position after continuous ground contact.
        -- This is a local observation, not the server's saved "safe" position.
        local groundedCandidateAt = nil
        local groundedPosition = nil
        local takeoffGround = nil
        local airborneSince = nil
        local lastCorrectionDestination = nil
        local flightMode = nil
        local rawAirSince = nil
        local samples = {}
        local lastTraceSample = -1e9
        local postCorrectionUntil = -1e9
        local lastPostSample = -1e9
        local lastPlatformStand, lastAutoRotate
        local latestGroundProbe = "not sampled"
        local latestReceiveAge = "unavailable"

        local function fmt(p)
            if not p then return "unknown" end
            return string.format("(%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
        end
        local function groundProbe(character, position)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {character}
            params.RespectCanCollide = true
            local hit = workspace:Raycast(position, Vector3.new(0, -8, 0), params)
            if hit then
                return string.format("%.1f studs / %s",
                    (position - hit.Position).Magnitude, hit.Material.Name)
            end
            return "none within 8 studs"
        end
        local function sampleLine(at, position, velocity, state, floor, root, humanoid, mode)
            local age = "n/a"
            local okAge, receiveAge = pcall(function() return root.ReceiveAge end)
            if okAge and type(receiveAge) == "number" then
                age = string.format("%.3f", receiveAge)
            end
            local move = humanoid.MoveDirection.Magnitude
            return string.format(
                "+%.2fs pos=%s v=(%.0f,%.0f,%.0f) [%.0f] state=%s floor=%s platform=%s anchored=%s move=%.1f actuator=%s recvAge=%s",
                at - started, fmt(position), velocity.X, velocity.Y, velocity.Z,
                velocity.Magnitude, state, floor, tostring(humanoid.PlatformStand),
                tostring(root.Anchored), move, mode, age)
        end

        local function resetCharacter(reason)
            lastRoot, lastPos, lastVelocity, lastSample = nil, nil, nil, nil
            lastState, lastAnchored, lastFloor = nil, nil, nil
            groundedCandidateAt, groundedPosition, takeoffGround = nil, nil, nil
            airborneSince, lastCorrectionDestination, flightMode = nil, nil, nil
            rawAirSince, lastPlatformStand, lastAutoRotate = nil, nil, nil
            samples, lastTraceSample = {}, -1e9
            postCorrectionUntil, lastPostSample = -1e9, -1e9
            latestGroundProbe, latestReceiveAge = "not sampled", "unavailable"
            characterChangedAt = os.clock()
            if reason then record(reason) end
        end
        record("Read-only telemetry v3: client traces only; server position and network owner unavailable")
        table.insert(connections, player.CharacterAdded:Connect(function(newCharacter)
            if seenCharacter then
                respawns += 1
            end
            seenCharacter = true
            lastChar = newCharacter
            resetCharacter("Character added / spawn guard active (not a correction)")
        end))
        table.insert(connections, player.CharacterRemoving:Connect(function()
            resetCharacter("Character removing (excluded from corrections)")
        end))
        table.insert(connections, RunService.Heartbeat:Connect(function()
            if closed then return end
            local now = os.clock()
            local character = player.Character
            if character ~= lastChar then
                lastChar = character
                if character then seenCharacter = true end
                resetCharacter("Character changed / spawn guard active")
            end

            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if root ~= lastRoot then
                lastRoot, lastPos, lastVelocity, lastSample = root, nil, nil, nil
                lastState, lastAnchored, lastFloor = nil, nil, nil
                groundedCandidateAt = nil
                groundedPosition, takeoffGround, airborneSince = nil, nil, nil
                lastCorrectionDestination, flightMode = nil, nil
                rawAirSince, lastPlatformStand, lastAutoRotate = nil, nil, nil
                samples, lastTraceSample = {}, -1e9
                postCorrectionUntil, lastPostSample = -1e9, -1e9
                latestGroundProbe, latestReceiveAge = "not sampled", "unavailable"
                characterChangedAt = now
                if root then
                    record("Character root acquired; excluding first 2s from correction detection")
                end
            end
            if not root or not humanoid then
                if now - lastUI >= 0.3 then
                    stats.Text = "Waiting for Character / Humanoid / HRP..."
                    lastUI = now
                end
                return
            end

            local position = root.Position
            local velocity = root.AssemblyLinearVelocity
            local state = humanoid:GetState().Name
            local floor = humanoid.FloorMaterial.Name
            local anchored = root.Anchored
            local alive = humanoid.Health > 0 and state ~= "Dead" and state ~= "None"
            if floor == "Air" then
                rawAirSince = rawAirSince or now
            else
                rawAirSince = nil
            end

            -- These flags identify HOLLOWED actuators, NOT native Skywalker flight.
            local flyActuator = root:FindFirstChild("HOLLOWED_FlyVelocity")
            local glideActuator = root:FindFirstChild("HOLLOWED_SkywalkerGlide")
            local mode = "OFF/OTHER"
            if flyActuator then
                mode = flyActuator.Enabled and "HOLLOWED Fly ACTIVE" or "HOLLOWED Fly PAUSED"
            elseif glideActuator then
                mode = glideActuator.Enabled and "HOLLOWED Glide ACTIVE" or "HOLLOWED Glide PAUSED"
            end
            if flightMode ~= mode then
                if flightMode ~= nil or mode ~= "OFF/OTHER" then
                    record("Client actuator: " .. tostring(flightMode or "unknown") .. " -> " .. mode)
                end
                flightMode = mode
            end

            -- Lightweight 5-Hz client history; includes a collision raycast
            -- only when sampled, not on every Heartbeat frame.
            if now - lastTraceSample >= 0.20 then
                lastTraceSample = now
                latestGroundProbe = groundProbe(character, position)
                local okAge, receiveAge = pcall(function() return root.ReceiveAge end)
                latestReceiveAge = okAge and type(receiveAge) == "number"
                    and string.format("%.3fs (proxy)", receiveAge) or "unavailable"
                table.insert(samples, sampleLine(now, position, velocity,
                    state, floor, root, humanoid, mode))
                if #samples > 11 then table.remove(samples, 1) end
            end

            -- Treat brief ground contacts during a glide as part of one flight.
            -- Save grounded position only after at least 0.35s of stable contact.
            local isGrounded = floor ~= "Air" and alive and not anchored
                and state ~= "Jumping" and state ~= "Freefall"
                and state ~= "Physics" and not humanoid.PlatformStand
            if isGrounded then
                groundedCandidateAt = groundedCandidateAt or now
                if now - groundedCandidateAt > 0.35 and now - lastCorrectionAt > 0.5 then
                    groundedPosition = position
                    if airborneSince then
                        record(string.format("Grounded after %.2fs; at %s",
                            now - airborneSince, fmt(position)))
                        airborneSince = nil
                        takeoffGround = nil
                    end
                end
            else
                groundedCandidateAt = nil
                if floor == "Air" and alive and not airborneSince then
                    airborneSince = now
                    takeoffGround = groundedPosition
                    record("Airborne from " .. fmt(takeoffGround))
                end
            end

            if lastPos and lastSample and lastVelocity and alive
                and now - characterChangedAt > 2.0 and lastState ~= "None"
                and not anchored and not lastAnchored then
                local dt = now - lastSample
                if dt > 0 and dt < 0.35 then
                    local delta = position - lastPos
                    local distance = delta.Magnitude
                    local expected = math.max(24,
                        math.max(lastVelocity.Magnitude, velocity.Magnitude) * dt * 2.4 + 12)
                    if distance > expected and now - lastCorrectionAt > 0.65 then
                        snapbacks += 1
                        lastCorrectionAt = now
                        local takeoffDistance = takeoffGround and
                            (position - takeoffGround).Magnitude or nil
                        local previousDistance = lastCorrectionDestination and
                            (position - lastCorrectionDestination).Magnitude or nil
                        record("  PRETRACE (oldest to newest; 5Hz client snapshots):\n    "
                            .. table.concat(samples, "\n    "))
                        record("  TRIGGER (same-frame): "..sampleLine(now, position,
                            velocity, state, floor, root, humanoid, mode))
                        record(string.format(
                            "  PREVIOUS FRAME velocity=%s; dt=%.3fs; net displacement=%.0f",
                            fmt(lastVelocity), dt, distance))
                        record(string.format(
                            "POSSIBLE CORRECTION #%d: %.0f studs in %.3fs | delta %.0f, %.0f, %.0f",
                            snapbacks, distance, dt, delta.X, delta.Y, delta.Z))
                        postCorrectionUntil = now + 0.65
                        lastPostSample = now
                        record(string.format(
                            "  FROM %s TO %s | airborne %.2fs | dist to takeoff %s | dist to previous correction %s | actuator %s",
                            fmt(lastPos), fmt(position),
                            airborneSince and now - airborneSince or 0,
                            takeoffDistance and string.format("%.0f", takeoffDistance) or "n/a",
                            previousDistance and string.format("%.0f", previousDistance) or "n/a",
                            mode))
                        lastCorrectionDestination = position
                    end
                end
            end

            if now < postCorrectionUntil and now - lastPostSample >= 0.20 then
                lastPostSample = now
                record("  POSTTRACE: " .. sampleLine(now, position, velocity,
                    state, floor, root, humanoid, mode))
            end

            if lastState and lastState ~= state then
                record("State: " .. lastState .. " -> " .. state)
            end
            if lastPlatformStand ~= nil and lastPlatformStand ~= humanoid.PlatformStand then
                record("PlatformStand: "..tostring(lastPlatformStand).." -> "
                    ..tostring(humanoid.PlatformStand))
            end
            if lastAutoRotate ~= nil and lastAutoRotate ~= humanoid.AutoRotate then
                record("AutoRotate: "..tostring(lastAutoRotate).." -> "
                    ..tostring(humanoid.AutoRotate))
            end
            if lastAnchored ~= nil and lastAnchored ~= anchored then
                record("HRP Anchored: " .. tostring(anchored))
            end
            if lastFloor and (lastFloor == "Air") ~= (floor == "Air") then
                record("Floor: " .. lastFloor .. " -> " .. floor)
            end

            lastPos, lastVelocity, lastSample = position, velocity, now
            lastState, lastAnchored, lastFloor = state, anchored, floor
            lastPlatformStand, lastAutoRotate = humanoid.PlatformStand, humanoid.AutoRotate
            if now - lastUI > 0.24 then
                snapshot = string.format(
                    "State %s | Floor %s | Anchored %s\nPlatformStand %s | Velocity %.1f studs/s\nAir segment %.1fs | Air material %.1fs | %s\nPos %s | Ground %s\nMove %.1f | WalkSpeed %.1f | AutoRotate %s\nGround probe %s\nReceiveAge %s; network owner unknown\nPossible corrections %d | Respawns %d",
                    state, floor, tostring(anchored), tostring(humanoid.PlatformStand),
                    velocity.Magnitude, airborneSince and now - airborneSince or 0,
                    rawAirSince and now - rawAirSince or 0, mode,
                    fmt(position), fmt(groundedPosition),
                    humanoid.MoveDirection.Magnitude, humanoid.WalkSpeed, tostring(humanoid.AutoRotate),
                    latestGroundProbe, latestReceiveAge, snapbacks, respawns)
                stats.Text = snapshot
                lastUI = now
            end
        end))
    end
end
