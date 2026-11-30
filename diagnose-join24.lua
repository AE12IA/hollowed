-- HOLLOWED JOIN-24 diagnostic bootstrap; unique file to bypass previous loader URL cache.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local player=Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
local pg=player:WaitForChild("PlayerGui")
local diag=Instance.new("ScreenGui")
diag.Name="HOLLOWED_Join24Diagnostic"
diag.ResetOnSpawn=false
diag.DisplayOrder=200000
local old=pg:FindFirstChild(diag.Name)
if old then old:Destroy() end
local txt=Instance.new("TextLabel")
txt.Name="Diagnostic"
txt.AnchorPoint=Vector2.new(0.5,0)
txt.Position=UDim2.new(0.5,0,0,8)
txt.Size=UDim2.new(0.9,0,0,88)
txt.BackgroundColor3=Color3.fromRGB(28,15,32)
txt.BackgroundTransparency=0.05
txt.TextColor3=Color3.new(1,1,1)
txt.TextSize=15
txt.TextWrapped=true
txt.Font=Enum.Font.Code
txt.Text="JOIN-24 CHECK STARTED"
txt.Parent=diag
diag.Parent=pg
local function report(msg)
    local text="HOLLOWED JOIN-24 DIAGNOSTIC | "..tostring(msg)
    txt.Text=text
    warn(text)
end
local expected=77356854247251
if game.PlaceId~=expected then
    report("WRONG PLACE ID: "..tostring(game.PlaceId).." (requires "..expected.."). Previous GUI may remain.")
    return
end
local function observed()
    local versions={}
    for _,root in ipairs({pg,game:GetService("CoreGui")}) do
        for _,gui in ipairs(root:GetDescendants()) do
            if gui:IsA("ScreenGui") and gui.Name=="HOLLOWED_MainWindow" then
                table.insert(versions,tostring(gui:GetAttribute("HOLLOWED_Revision") or "unversioned"))
            end
        end
    end
    return table.concat(versions,", ")
end
report("STARTED; before: "..observed().."; downloading pinned runtime...")
local commit="8cbf8357b6fd0ac13f34867e300848acf9252343"
local url="https://raw.githubusercontent.com/AE12IA/hollowed/"..commit.."/standalone/hydroxide.lua?join24_diag="..HttpService:GenerateGUID(false)
local ok,data=pcall(function() return game:HttpGet(url,true) end)
if not ok then
    report("DOWNLOAD FAILED: "..tostring(data):sub(1,230))
    return
end
if type(data)~="string" then
    report("DOWNLOAD INVALID: "..typeof(data))
    return
end
local release=tonumber(data:match("%-%- ReleaseNumber:%s*(%d+)")) or 0
if release~=24 or not data:find('color-v1 / JOIN-24',1,true) then
    report("WRONG DOWNLOADED SOURCE: release "..release.."; bytes "..#data.."; old GUI: "..observed())
    return
end
report("DOWNLOADED release 24 ("..#data.." bytes); compiling...")
local fn,err=loadstring(data)
if not fn then
    report("COMPILE FAILED: "..tostring(err):sub(1,250))
    return
end
report("Compiled JOIN-24; starting runtime...")
local ran,executionError=pcall(fn)
if not ran then
    report("EXECUTION FAILED: "..tostring(executionError):sub(1,250))
    return
end
task.wait(1)
local versions=observed()
if versions:find("JOIN%-24") then
    report("SUCCESS: verified JOIN-24 GUI. Visible: "..versions..". Diagnostic stays for confirmation.")
else
    local startup=pg:FindFirstChild("HOLLOWED_StartupError")
    local label=startup and startup:FindFirstChildWhichIsA("TextLabel",true)
    report("RUNTIME DID NOT CREATE JOIN-24. GUI: "..versions.."; error: "..tostring(label and label.Text or "not reported"):sub(1,190))
end
