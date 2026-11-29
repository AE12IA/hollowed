-- HOLLOWED World ESP: six categories, pinned runtime and visible verification.
local BUILD="WorldESP-InterestPoints-20261129-v1"
local REV="b648cf241782171c5217174a618377ea9aa8a302"
local url="https://raw.githubusercontent.com/AE12IA/hollowed/"..REV.."/standalone/hydroxide.lua"
local player=game:GetService("Players").LocalPlayer
if not player then warn("[HOLLOWED] LocalPlayer is unavailable");return end
local pg=player:WaitForChild("PlayerGui")
if not game:IsLoaded() then game.Loaded:Wait() end

local display=Instance.new("ScreenGui")
display.Name="HOLLOWED_INTERESTPOINTS_STATUS"
display.DisplayOrder=100000
display.ResetOnSpawn=false
display.IgnoreGuiInset=true
local label=Instance.new("TextLabel")
label.AnchorPoint=Vector2.new(0.5,0)
label.Position=UDim2.new(0.5,0,0,55)
label.Size=UDim2.new(0,690,0,48)
label.BackgroundColor3=Color3.fromRGB(20,25,30)
label.BorderSizePixel=0
label.Font=Enum.Font.Code
label.TextSize=16
label.TextColor3=Color3.fromRGB(255,255,255)
label.TextWrapped=true
label.Text="HOLLOWED "..BUILD..": downloading..."
label.Parent=display
local oldStatus=pg:FindFirstChild(display.Name)
if oldStatus then oldStatus:Destroy() end
display.Parent=pg
local function report(msg)
    label.Text="HOLLOWED "..BUILD.." | "..msg
    warn("[HOLLOWED INTEREST POINTS] "..msg)
end
if game.PlaceId~=77356854247251 then
    report("Wrong PlaceId: "..tostring(game.PlaceId))
    return
end
local downloaded,source=pcall(function()
    return game:HttpGet(url.."?fresh="..tostring(os.time()).."_"..tostring(math.random(10000,99999)),true)
end)
if not downloaded or type(source)~="string" then
    report("Download failed: "..tostring(source))
    return
end
for _,needle in ipairs({
    "Build: "..BUILD,
    'addToggle(espBox, "ChestESP"',
    'addToggle(espBox, "DiggingESP"',
    'addToggle(espBox, "ShipwreckESP"',
    'addToggle(espBox, "LightningFieldESP"',
    'addToggle(espBox, "BoxESP"',
    'addToggle(espBox, "BrazierESP"',
}) do
    if not string.find(source,needle,1,true) then
        report("Wrong source returned; missing "..needle)
        return
    end
end
for _,forbidden in ipairs({"IngredientFolderESP","ManaFlowerESP","IngredientLocationMemory"}) do
    if string.find(source,forbidden,1,true) then
        report("Wrong runtime with old features: "..forbidden)
        return
    end
end
report("Verified six World ESP toggles. Loading...")
local env=(type(getgenv)=="function" and getgenv()) or _G
local previous=env.HOLLOWED_StudioEdition_Session
if previous and type(previous.Cleanup)=="function" then
    pcall(function() previous:Cleanup() end)
end
local program,err=loadstring(source)
if not program then report("Compile error: "..tostring(err));return end
local ok,failure=xpcall(program,function(e)return tostring(e).."\n"..debug.traceback() end)
if not ok then report("Startup error: "..tostring(failure):sub(1,180));return end
local window=pg:FindFirstChild("HOLLOWED_MainWindow") or game:GetService("CoreGui"):FindFirstChild("HOLLOWED_MainWindow")
if not window then
    report("Script finished; GUI not found (check startup warnings)")
else
    report("SUCCESS: Six World ESP toggles loaded. Config build: "..BUILD)
end
