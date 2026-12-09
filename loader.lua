-- HOLLOWED permanent latest-release loader. Fetches the highest verified runtime from main.
-- Permanent entry point: AE12IA/hollowed/main/loader.lua
-- Universal PlaceId support. Retain the verified-release fallback.
local MIN_RELEASE = 193
local REVISION_PREFIX = "JOIN-"
local PIN = "6b11170b05d2521e14a884a613dc4e3b1773e0a8"
local FALLBACK_PIN = "cb1afdce668a8375e1bdba5761a2fbc928d96001"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
local pg = player and player:WaitForChild("PlayerGui", 15)
local core = game:GetService("CoreGui")
local roots = {pg, core}
-- Remove any legacy flight telemetry from previous loader sessions.
-- Fire its cleanup event first, so Heartbeat sampling disconnects cleanly.
for _,root in ipairs(roots) do
    if root then
        local existing = root:FindFirstChild("HOLLOWED_FlyTelemetry")
        if existing then
            local signal = existing:FindFirstChild("CleanupSignal")
            if signal and signal:IsA("BindableEvent") then
                pcall(function() signal:Fire() end)
            end
            pcall(function() existing:Destroy() end)
        end
    end
end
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
    -- Exact JOIN-193 snapshot only. Never select a stale or mismatched
    -- main/CDN copy bearing the same release marker.
    local sources = {
        "https://raw.githubusercontent.com/AE12IA/hollowed/"..PIN.."/standalone/hydroxide.lua",
        "https://raw.githubusercontent.com/AE12IA/hollowed/"..FALLBACK_PIN.."/standalone/hydroxide.lua",
    }
    local bestSource, bestNumber, bestId = nil, 191, nil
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
                if number>=192 and body:find(expected,1,true)
                    and body:find("HOLLOWED_MainWindow",1,true)
                    and body:find(guiRelease,1,true)
                    and body:find(guiRevision,1,true)
                    and number>bestNumber then
                    bestSource,bestNumber,bestId=body,number,i
                elseif number>=192 and
                    (not body:find(guiRelease,1,true) or not body:find(guiRevision,1,true)) then
                    table.insert(problems,"source "..i.." GUI attributes mismatch release "..number)
                elseif number<192 then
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
status("Permanent loader active: locating latest verified release (minimum JOIN-"..MIN_RELEASE..")...", false)
local source, version, sourceId = fetchRuntime()
if not source then
    status("Latest runtime fetch failed; refusing to load older than JOIN-"..MIN_RELEASE..". " .. tostring(sourceId), true)
    return
end
local compiled, compileError = loadstring(source)
if not compiled then
    -- JOIN-193 has a known compiler failure. Use the last user-confirmed
    -- working JOIN-192 snapshot rather than leaving the user with no GUI.
    status("JOIN-"..tostring(version).." failed compilation; trying JOIN-192 backup...", true)
    local fallbackUrl="https://raw.githubusercontent.com/AE12IA/hollowed/"..FALLBACK_PIN.."/standalone/hydroxide.lua?hollowed_latest="..HttpService:GenerateGUID(false)
    local got, backup=pcall(function() return game:HttpGet(fallbackUrl,true) end)
    if got and type(backup)=="string" and backup:find("-- ReleaseNumber: 192",1,true)
        and backup:find("color-v1 / JOIN-192",1,true) then
        local backupCompiled,backupError=loadstring(backup)
        if backupCompiled then
            compiled,source,version,sourceId=backupCompiled,backup,192,"fallback-192"
        else
            status("Both JOIN-193 and JOIN-192 failed compilation: "..tostring(backupError),true)
            return
        end
    else
        status("JOIN-193 compilation failed and JOIN-192 backup fetch failed: "..tostring(compileError),true)
        return
    end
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
