-- HOLLOWED permanent loader. Keep using the same main/loader.lua loadstring.
-- Stable loader: retrieves latest standalone/hydroxide.lua from main.
-- Verify the version attached to the *actual* GUI, not merely a pre-existing window.
-- No fallback to old releases; optional backup is verified JOIN-19.
-- Download/GUI versions are checked; stale client-side cached loaders are outside GitHub control.
local PLACE_ID=77356854247251
local MAIN="https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua"
-- Known-good current release if the main branch is cached by the CDN.
local CURRENT_RELEASE="https://raw.githubusercontent.com/AE12IA/hollowed/e404ebdae7df5a15c43650bf3dc0017e7d71af0b/standalone/hydroxide.lua"
local MIN_RELEASE=19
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
            if ok and found and found:IsA("ScreenGui")
                and type(found:GetAttribute("HOLLOWED_Release"))=="number"
                and found:GetAttribute("HOLLOWED_Release") >= MIN_RELEASE then
                return found:GetAttribute("HOLLOWED_Release")
            end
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
            and result:find("HOLLOWED_MainWindow",1,true)
            and (tonumber(result:match("%-%- ReleaseNumber: (%d+)")) or 0)>=MIN_RELEASE then
            source=result
            break
        end
        problem=ok and "outdated/incomplete runtime returned (requires release 19 or newer)" or tostring(result)
    end
    if not source then return false,"Download: "..tostring(problem) end
    local downloadedRelease=tonumber(source:match("%-%- ReleaseNumber: (%d+)")) or 0
    message("loader.lua ACTIVE: Downloaded release "..tostring(downloadedRelease).."; starting GUI...")
    local fn,compileError=loadstring(source)
    if not fn then return false,"Compile: "..tostring(compileError) end
    local ok,execError=pcall(fn)
    if not ok then return false,"Execution: "..tostring(execError) end
    local actualRelease=windowExists()
    if not actualRelease then
        local detailedError="Script completed but did not create HOLLOWED_MainWindow"
        pcall(function()
            local pg=player and player:FindFirstChildOfClass("PlayerGui")
            local notice=pg and pg:FindFirstChild("HOLLOWED_StartupError")
            local label=notice and notice:FindFirstChild("TextLabel")
            if label and label:IsA("TextLabel") then detailedError=label.Text end
        end)
        return false,detailedError
    end
    return true,nil,actualRelease
end
if game.PlaceId~=PLACE_ID then
    message("Wrong game PlaceId: "..tostring(game.PlaceId))
    return
end
message("loader.lua ACTIVE: fetching JOIN-19 or newer...")
local success,err,actualRelease=runVersion(MAIN)
if not success then
    -- Never downgrade. Try only the explicitly verified release 19 source
    -- when the branch CDN gives an outdated or incomplete response.
    message("main did not load release 19: "..tostring(err):sub(1,140)..". Trying verified JOIN-19...")
    local backupSuccess,backupError,backupRelease=runVersion(CURRENT_RELEASE)
    if backupSuccess then
        success=true
        actualRelease=backupRelease
    else
        err=tostring(err).." | Verified release: "..tostring(backupError)
    end
end
if success then
    message("loader.lua ACTIVE - GUI verified: release "..tostring(actualRelease)..".")
    print("[HOLLOWED] loader.lua started verified release 19 or newer.")
    task.delay(15,clearErrors)
else
    message("loader.lua ACTIVE but JOIN-19 could not start: "..tostring(err))
end
