-- HOLLOWED permanent loader. Keep using the same main/loader.lua loadstring.
-- Primary release: color-v1 / lighting-safe-07 (custom FogMesh and non-flickering Fullbright).
-- Backup is the last release known to open during live user testing.
local PLACE_ID=77356854247251
local MAIN="https://raw.githubusercontent.com/AE12IA/hollowed/282fdc527787e698843fb617620fbf28bcffcbde/standalone/hydroxide.lua"
local BACKUP="https://raw.githubusercontent.com/AE12IA/hollowed/f7da0e882a15e037439d2c246c7d059068c135df/standalone/hydroxide.lua"
local player=game:GetService("Players").LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end

local function message(reason)
    warn("[HOLLOWED loader] "..tostring(reason))
    pcall(function()
        local pg=player and player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        local prior=pg:FindFirstChild("HOLLOWED_LoaderStatus")
        if prior then prior:Destroy() end
        local gui=Instance.new("ScreenGui")
        gui.Name="HOLLOWED_LoaderStatus"
        gui.ResetOnSpawn=false
        gui.DisplayOrder=10000
        local label=Instance.new("TextLabel")
        label.Name="Status"
        label.AnchorPoint=Vector2.new(0.5,0)
        label.Position=UDim2.new(0.5,0,0,55)
        label.Size=UDim2.new(0.8,0,0,80)
        label.BackgroundColor3=Color3.fromRGB(28,18,18)
        label.TextColor3=Color3.fromRGB(255,235,235)
        label.TextWrapped=true
        label.TextSize=15
        label.Font=Enum.Font.Code
        label.Text="HOLLOWED: "..tostring(reason):sub(1,400)
        label.Parent=gui
        gui.Parent=pg
    end)
end
local function clearErrors()
    pcall(function()
        local pg=player and player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _,name in ipairs({"HOLLOWED_LoaderStatus","HOLLOWED_LoaderError","HOLLOWED_StartupError"}) do
            local gui=pg:FindFirstChild(name)
            if gui then gui:Destroy() end
        end
    end)
end
local function windowExists()
    for _,root in ipairs({player and player:FindFirstChildOfClass("PlayerGui"),game:GetService("CoreGui")}) do
        if root then
            local ok,found=pcall(function() return root:FindFirstChild("HOLLOWED_MainWindow",true) end)
            if ok and found and found:IsA("ScreenGui") then return true end
        end
    end
    return false
end
local function runVersion(url)
    local source,problem
    for attempt=1,2 do
        local cache=url.."?hollowed="..tostring(os.time()).."_"..tostring(math.random(10000,99999)).."_"..attempt
        local ok,result=pcall(function() return game:HttpGet(cache,true) end)
        if ok and type(result)=="string" and #result>1000
            and result:find("local Config = (function()",1,true)
            and result:find("HOLLOWED_MainWindow",1,true) then
            source=result
            break
        end
        problem=ok and "incomplete download" or tostring(result)
    end
    if not source then return false,"Download: "..tostring(problem) end
    local fn,compileError=loadstring(source)
    if not fn then return false,"Compile: "..tostring(compileError) end
    local ok,execError=pcall(fn)
    if not ok then return false,"Execution: "..tostring(execError) end
    if not windowExists() then
        local detailedError="Script completed but did not create HOLLOWED_MainWindow"
        pcall(function()
            local pg=player and player:FindFirstChildOfClass("PlayerGui")
            local notice=pg and pg:FindFirstChild("HOLLOWED_StartupError")
            local label=notice and notice:FindFirstChild("TextLabel")
            if label and label:IsA("TextLabel") then detailedError=label.Text end
        end)
        return false,detailedError
    end
    return true
end
if game.PlaceId~=PLACE_ID then
    message("Wrong game PlaceId: "..tostring(game.PlaceId))
    return
end
message("Loading color-v1 lighting-safe-07...")
local success,err=runVersion(MAIN)
if success then
    clearErrors()
    print("[HOLLOWED] Current build started.")
    return
end
message("Current build failed: "..tostring(err).." | Trying last working build...")
local backupOk,backupError=runVersion(BACKUP)
if backupOk then
    clearErrors()
    -- Do not hide the problem behind a silently loaded older version.
    message("Loaded previous revision (without Lighting). New lighting-safe-07 failed: "..tostring(err))
    warn("[HOLLOWED] Fallback activated: "..tostring(err))
    return
end
message("Current: "..tostring(err).." | Backup: "..tostring(backupError))
