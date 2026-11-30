-- HOLLOWED Player Observe: pinned runtime, visible verification.
local BUILD="PlayerObserve-20261130-v1"
local REV="13cf3f2204567538498244d687103a645237aeee"
local URL="https://raw.githubusercontent.com/AE12IA/hollowed/"..REV.."/standalone/hydroxide.lua"
local p=game:GetService("Players").LocalPlayer
if not p then warn("[HOLLOWED] LocalPlayer unavailable");return end
local pg=p:WaitForChild("PlayerGui")
if not game:IsLoaded() then game.Loaded:Wait() end
local status=Instance.new("ScreenGui")
status.Name="HOLLOWED_PLAYER_OBSERVE_STATUS"
status.DisplayOrder=100000
status.IgnoreGuiInset=true
status.ResetOnSpawn=false
local text=Instance.new("TextLabel")
text.AnchorPoint=Vector2.new(0.5,0)
text.Position=UDim2.new(0.5,0,0,55)
text.Size=UDim2.fromOffset(690,50)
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
    warn("[HOLLOWED PLAYER OBSERVE] "..message)
end
if game.PlaceId~=77356854247251 then
    report("Wrong PlaceId: "..tostring(game.PlaceId))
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
    'function PlayerESP:_rightClick()',
    'function PlayerESP:Observe(player)',
    'Return to My Character',
    'addToggle(playerBox, "PlayerESP"',
    'progressionBox:AddButton("Reset Progression"',
}) do
    if not string.find(source,expected,1,true) then
        report("Wrong runtime returned; missing "..expected)
        return
    end
end
local env=(type(getgenv)=="function" and getgenv()) or _G
local previous=env.HOLLOWED_StudioEdition_Session
if previous and type(previous.Cleanup)=="function" then
    pcall(function() previous:Cleanup() end)
end
report("Verified Player Observe and World ESP. Compiling...")
local compiled,err=loadstring(source)
if not compiled then report("Compile failed: "..tostring(err));return end
local ran,failure=xpcall(compiled,function(e)return tostring(e).."\n"..debug.traceback() end)
if not ran then report("Startup failed: "..tostring(failure):sub(1,180));return end
local window=pg:FindFirstChild("HOLLOWED_MainWindow") or game:GetService("CoreGui"):FindFirstChild("HOLLOWED_MainWindow")
if not window then report("Runtime completed but GUI not found; check startup warnings");return end
report("SUCCESS: Right-click a player to observe; Return to My Character exits.")
