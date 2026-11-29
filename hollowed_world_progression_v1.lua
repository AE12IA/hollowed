-- HOLLOWED World ESP: roots, doors, progression, pinned and verified.
local BUILD="WorldESP-Progression-20261129-v1"
local REV="386fd0eca993813bb42ecab72ec0f3742266750c"
local URL="https://raw.githubusercontent.com/AE12IA/hollowed/"..REV.."/standalone/hydroxide.lua"
local p=game:GetService("Players").LocalPlayer
if not p then warn("[HOLLOWED] LocalPlayer unavailable");return end
local pg=p:WaitForChild("PlayerGui")
if not game:IsLoaded() then game.Loaded:Wait() end
local status=Instance.new("ScreenGui")
status.Name="HOLLOWED_PROGRESSION_STATUS"
status.DisplayOrder=100000
status.IgnoreGuiInset=true
status.ResetOnSpawn=false
local text=Instance.new("TextLabel")
text.AnchorPoint=Vector2.new(0.5,0)
text.Position=UDim2.new(0.5,0,0,55)
text.Size=UDim2.fromOffset(700,50)
text.BackgroundColor3=Color3.fromRGB(20,25,30)
text.Font=Enum.Font.Code
text.TextSize=15
text.TextWrapped=true
text.TextColor3=Color3.new(1,1,1)
text.Text="HOLLOWED "..BUILD..": downloading..."
text.Parent=status
local old=pg:FindFirstChild(status.Name)
if old then old:Destroy() end
status.Parent=pg
local function report(message)
    text.Text="HOLLOWED "..BUILD.." | "..message
    warn("[HOLLOWED PROGRESSION] "..message)
end
if game.PlaceId~=77356854247251 then
    report("Wrong PlaceId "..tostring(game.PlaceId))
    return
end
local downloaded,source=pcall(function()
    return game:HttpGet(URL.."?revision="..tostring(os.time()).."_"..tostring(math.random(10000,99999)),true)
end)
if not downloaded or type(source)~="string" then
    report("Download failed: "..tostring(source))
    return
end
for _,expected in ipairs({
    "Build: "..BUILD,
    'addToggle(espBox, "WallRootsESP"',
    'addToggle(espBox, "ElementalDoorESP"',
    'progressionBox:AddButton("Reset Progression"',
    'WorldProgression:Mark(',
}) do
    if not string.find(source,expected,1,true) then
        report("Wrong runtime returned; missing "..expected)
        return
    end
end
if string.find(source,"IngredientFolderESP",1,true) then
    report("Old ingredient code detected; stopping")
    return
end
local env=(type(getgenv)=="function" and getgenv()) or _G
local previous=env.HOLLOWED_StudioEdition_Session
if previous and type(previous.Cleanup)=="function" then
    pcall(function() previous:Cleanup() end)
end
report("Verified Roots, Doors and Reset Progression. Compiling...")
local compiled,err=loadstring(source)
if not compiled then report("Compile failed: "..tostring(err));return end
local ran,failure=xpcall(compiled,function(e)return tostring(e).."\n"..debug.traceback() end)
if not ran then report("Startup failed: "..tostring(failure):sub(1,180));return end
local window=pg:FindFirstChild("HOLLOWED_MainWindow") or game:GetService("CoreGui"):FindFirstChild("HOLLOWED_MainWindow")
if not window then report("Runtime completed but GUI not found; check startup warnings");return end
report("SUCCESS: New World ESP loaded. Config > World Progression to reset.")
