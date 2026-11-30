-- HOLLOWED JOIN-24 recovery launcher (unique entrypoint).
-- Permanent entry point: AE12IA/hollowed/main/loader.lua
local EXPECTED_PLACE = 77356854247251
local MIN_RELEASE = 24
local REVISION = "JOIN-24"
local PIN = "8cbf8357b6fd0ac13f34867e300848acf9252343"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
local pg = player and player:WaitForChild("PlayerGui", 15)
local core = game:GetService("CoreGui")
local roots = {pg, core}

local function status(text, failed)
    warn("[HOLLOWED JOIN-24 loader] " .. tostring(text))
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
        label.Text = "HOLLOWED loader JOIN-24: " .. tostring(text):sub(1, 330)
        label.Parent = gui
        gui.Parent = pg
        if not failed then
            task.delay(12, function()
                if gui.Parent then gui:Destroy() end
            end)
        end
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
    local path = "/AE12IA/hollowed/" .. PIN .. "/standalone/hydroxide.lua"
    local sources = {
        "https://raw.githubusercontent.com" .. path,
        "https://cdn.jsdelivr.net/gh/AE12IA/hollowed@" .. PIN .. "/standalone/hydroxide.lua",
        "https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua"
    }
    local problems = {}
    for i, url in ipairs(sources) do
        for attempt = 1, 2 do
            local cacheBust = (url:find("?", 1, true) and "&" or "?") .. "hollowed_join24=" .. HttpService:GenerateGUID(false)
            local ok, body = pcall(function() return game:HttpGet(url .. cacheBust, true) end)
            if ok and type(body) == "string" then
                local number = tonumber(body:match("%-%- ReleaseNumber:%s*(%d+)")) or 0
                if number >= MIN_RELEASE and body:find("color-v1 / JOIN-24", 1, true) and body:find("HOLLOWED_MainWindow", 1, true) then
                    return body, number, i
                end
                table.insert(problems, "source " .. i .. " gave release " .. number)
            else
                table.insert(problems, "source " .. i .. ": " .. tostring(body):sub(1, 110))
            end
        end
    end
    return nil, nil, table.concat(problems, " | ")
end

if game.PlaceId ~= EXPECTED_PLACE then
    status("Cannot run JOIN-24 here. Current PlaceId: " .. tostring(game.PlaceId) .. "; required: " .. tostring(EXPECTED_PLACE), true)
    return
end
status("Recovery launcher active; PlaceId "..tostring(game.PlaceId).."; fetching JOIN-24...", false)
local source, version, sourceId = fetchRuntime()
if not source then
    status("Could not retrieve JOIN-24; refusing to run MANA-18. " .. tostring(sourceId), true)
    return
end
local compiled, compileError = loadstring(source)
if not compiled then
    status("JOIN-24 compile failed: " .. tostring(compileError), true)
    return
end
clearOldWindows()
status("Verified release " .. version .. " from source " .. sourceId .. "; starting...", false)
local ok, failure = pcall(compiled)
if not ok then
    status("JOIN-24 execution failed: " .. tostring(failure), true)
    return
end
local verified
for _, window in ipairs(windows()) do
    if releaseOf(window) >= MIN_RELEASE and window:GetAttribute("HOLLOWED_Revision") == REVISION then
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
    status("JOIN-24 startup failed in PlaceId "..tostring(game.PlaceId)..". "..tostring(startup or "Check client script and existing stale GUI."), true)
    return
end
status("SUCCESS: verified JOIN-24 GUI (release " .. releaseOf(verified) .. ", source " .. sourceId .. ").", false)
print("[HOLLOWED] JOIN-24 confirmed; old MANA-18 window was replaced.")
