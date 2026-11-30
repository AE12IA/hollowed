-- HOLLOWED permanent loader (color-v1 / list-click-nohp-04)
-- Keep using loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
local EXPECTED_PLACE_ID=77356854247251
local PINNED="https://raw.githubusercontent.com/AE12IA/hollowed/9fcb28c1fad38c505bb85b12bdcbdd9ee849921d/standalone/hydroxide.lua"
local CURRENT="https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua"
if not game:IsLoaded() then game.Loaded:Wait() end
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local function report(message)
    warn("[HOLLOWED loader] "..tostring(message))
    if not player then return end
    local ok=pcall(function()
        local pg=player:WaitForChild("PlayerGui",3)
        if not pg then return end
        local old=pg:FindFirstChild("HOLLOWED_LoaderError")
        if old then old:Destroy() end
        local gui=Instance.new("ScreenGui")
        gui.Name="HOLLOWED_LoaderError"
        gui.ResetOnSpawn=false
        gui.DisplayOrder=10000
        local label=Instance.new("TextLabel")
        label.Name="Message"
        label.AnchorPoint=Vector2.new(0.5,0)
        label.Position=UDim2.new(0.5,0,0,60)
        label.Size=UDim2.new(0.8,0,0,75)
        label.BackgroundColor3=Color3.fromRGB(25,20,20)
        label.TextColor3=Color3.fromRGB(255,215,215)
        label.TextWrapped=true
        label.Font=Enum.Font.Code
        label.TextSize=15
        label.Text="HOLLOWED could not start: "..tostring(message)
        label.Parent=gui
        gui.Parent=pg
    end)
end
if game.PlaceId~=EXPECTED_PLACE_ID then
    report("Wrong PlaceId: "..tostring(game.PlaceId))
    return
end
local function valid(source)
    return type(source)=="string" and #source>1000
        and source:find("local Config = (function()",1,true)
        and source:find("HOLLOWED_MainWindow",1,true)
        and source:find("configurationBox:AddLabel(\"Build: color-v1 | Revision: list-click-nohp-04\")",1,true)
end
local source=nil
local errors={}
for _,base in ipairs({PINNED,CURRENT}) do
    for attempt=1,2 do
        local url=base.."?update="..tostring(os.time()).."_"..tostring(math.random(1000,9999)).."_"..attempt
        local ok,result=pcall(function() return game:HttpGet(url,true) end)
        if ok and valid(result) then
            source=result
            break
        end
        errors[#errors+1]=ok and ("Unexpected content from "..(base==PINNED and "pinned" or "main").." release") or tostring(result)
    end
    if source then break end
end
if not source then
    report("Download/validation failed. "..table.concat(errors," | "):sub(1,220))
    return
end
local compiled,compileErr=loadstring(source)
if not compiled then
    report("Compile error: "..tostring(compileErr):sub(1,240))
    return
end
print("[HOLLOWED loader] Starting color-v1 / list-click-nohp-04")
local ok,err=xpcall(compiled,function(e)
    local trace=tostring(e)
    if debug and debug.traceback then trace=trace.."\n"..debug.traceback() end
    return trace
end)
if not ok then
    report("Runtime error: "..tostring(err):sub(1,260))
end
