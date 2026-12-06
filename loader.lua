-- HOLLOWED permanent latest-release loader. Fetches the highest verified runtime from main.
-- Permanent entry point: AE12IA/hollowed/main/loader.lua
-- Universal PlaceId support. Retain the verified-release fallback.
local MIN_RELEASE = 122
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
    warn("[HOLLOWED JOIN-122 loader] " .. tostring(text))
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
        label.Text = "HOLLOWED loader JOIN-72: " .. tostring(text):sub(1, 330)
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
status("Permanent loader active: locating latest verified release (minimum JOIN-122)...", false)
local source, version, sourceId = fetchRuntime()
if not source then
    status("Latest runtime fetch failed; refusing to load older than JOIN-122. " .. tostring(sourceId), true)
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
-- If a stale teleport-queued runtime destroys the newly loaded window,
-- restore the verified release rather than merely showing an error banner.
-- Recovery is bounded to avoid repeatedly restarting a broken runtime.
local verifiedRelease=version
task.spawn(function()
    local repairs=0
    for attempt=1,30 do
        task.wait(1)
        local foundLatest=false
        local foundNewer=false
        for _,window in ipairs(windows()) do
            local release=releaseOf(window)
            if release==verifiedRelease then
                foundLatest=true
            elseif release>verifiedRelease then
                foundNewer=true
            else
                pcall(function() window:Destroy() end)
            end
        end
        if foundNewer then return end
        if not foundLatest then
            if repairs>=3 then
                status("JOIN-"..verifiedRelease.." window was repeatedly replaced. Remove stale teleport-queued HOLLOWED scripts and execute loader.lua again.",true)
                return
            end
            repairs+=1
            status("JOIN-"..verifiedRelease.." window replaced; restoring verified release ("..repairs.."/3)...",false)
            local success,reason=pcall(compiled)
            if not success then
                status("JOIN-"..verifiedRelease.." recovery failed: "..tostring(reason):sub(1,120),true)
                return
            end
        end
    end
end)
status("SUCCESS: verified JOIN-"..verifiedRelease.." (source "..sourceId..").", false)
print("[HOLLOWED] Permanent loader verified JOIN-"..tostring(version)..".")
