-- One-shot diagnostic reset launcher for the stripped World ESP build.
local BUILD="WorldESP-Only-20261129-v2"
local REV="c66036df2bf018a69d48b6bbf0bfec0b52e252ae"
local url="https://raw.githubusercontent.com/AE12IA/hollowed/"..REV.."/standalone/hydroxide.lua"
local players=game:GetService("Players")
local player=players.LocalPlayer
if not player then warn("[HOLLOWED RESET] No LocalPlayer");return end
local pg=player:WaitForChild("PlayerGui")
if not game:IsLoaded() then game.Loaded:Wait() end

local display=Instance.new("ScreenGui")
display.Name="HOLLOWED_RESET_STATUS"
display.DisplayOrder=100000
display.ResetOnSpawn=false
display.IgnoreGuiInset=true
local label=Instance.new("TextLabel")
label.AnchorPoint=Vector2.new(0.5,0)
label.Position=UDim2.new(0.5,0,0,55)
label.Size=UDim2.new(0,700,0,54)
label.BackgroundColor3=Color3.fromRGB(20,25,30)
label.BorderSizePixel=0
label.Font=Enum.Font.Code
label.TextSize=17
label.TextColor3=Color3.fromRGB(255,255,255)
label.TextWrapped=true
label.Text="HOLLOWED "..BUILD..": starting..."
label.Parent=display
local oldStatus=pg:FindFirstChild(display.Name)
if oldStatus then oldStatus:Destroy() end
display.Parent=pg
local function report(message)
    label.Text="HOLLOWED "..BUILD.." | "..message
    warn("[HOLLOWED RESET] "..message)
end
if game.PlaceId~=77356854247251 then
    report("Wrong PlaceId: "..tostring(game.PlaceId))
    return
end
local downloaded,source=pcall(function()
    return game:HttpGet(url.."?reset="..tostring(os.time()).."_"..tostring(math.random(10000,99999)),true)
end)
if not downloaded or type(source)~="string" then
    report("Download failed: "..tostring(source))
    return
end
local must={
    'Build: WorldESP-Only-20261129-v2',
    'addToggle(espBox, "ChestESP"',
    'addToggle(espBox, "DiggingESP"',
    'addToggle(espBox, "ShipwreckESP"',
}
for _,needle in ipairs(must) do
    if not string.find(source,needle,1,true) then
        report("Wrong runtime downloaded; missing "..needle)
        return
    end
end
for _,forbidden in ipairs({"IngredientFolderESP","ManaFlowerESP","IngredientLocationMemory","TrinketESP"}) do
    if string.find(source,forbidden,1,true) then
        report("Wrong runtime: found old feature "..forbidden)
        return
    end
end
report("Verified World ESP only source. Clearing old HOLLOWED GUI...")
local env=(type(getgenv)=="function" and getgenv()) or _G
local previous=env.HOLLOWED_StudioEdition_Session
if previous and type(previous.Cleanup)=="function" then
    pcall(function() previous:Cleanup() end)
end
for _,root in ipairs({pg,game:GetService("CoreGui")}) do
    for _,child in ipairs(root:GetChildren()) do
        if child:IsA("ScreenGui") and child~=display then
            local match=child.Name=="HOLLOWED_MainWindow" or child.Name=="HOLLOWED_UI"
            if not match then
                local named=child:FindFirstChild("HOLLOWED",true)
                match=named and named:IsA("TextLabel") and named.Text=="HOLLOWED"
            end
            if match then pcall(function() child:Destroy() end) end
        end
    end
end
local program,err=loadstring(source)
if not program then report("Compile error: "..tostring(err));return end
local ran,failure=xpcall(program,function(e)return tostring(e).."\n"..debug.traceback() end)
if not ran then report("Startup error: "..tostring(failure):sub(1,180));return end
local window=pg:FindFirstChild("HOLLOWED_MainWindow") or game:GetService("CoreGui"):FindFirstChild("HOLLOWED_MainWindow")
if not window then
    report("Script completed, but GUI was not created. Check game UI visibility.")
    return
end
report("SUCCESS: Correct World ESP only GUI is loaded. Close this status after checking.")
