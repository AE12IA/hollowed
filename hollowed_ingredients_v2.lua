-- HOLLOWED fixed trinket ESP launcher, 2026-11-29 v2.
local BUILD = "Ingredients-20261129-v2"
local REVISION = "783e46723fc395b2b3e64918bc60a3166ba11770"
local URL = "https://raw.githubusercontent.com/AE12IA/hollowed/" .. REVISION .. "/standalone/hydroxide.lua"
local function alert(message)
    print("[HOLLOWED " .. BUILD .. "] " .. message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title="HOLLOWED", Text=message, Duration=7,
        })
    end)
end
if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId ~= 77356854247251 then
    warn("[HOLLOWED] Wrong PlaceId: " .. tostring(game.PlaceId))
    return
end
local ok,source=pcall(function()
    return game:HttpGet(URL .. "?ingredients_v2=" .. tostring(os.time()) .. "_" .. tostring(math.random(10000,99999)), true)
end)
if not ok or type(source)~="string" then
    warn("[HOLLOWED] Download error: " .. tostring(source))
    alert("Download failed")
    return
end
if not string.find(source,BUILD,1,true) or not string.find(source,'FoiralESP',1,true) or not string.find(source,'VantaBlackESP',1,true) or not string.find(source,'HealPlantESP',1,true) or not string.find(source,'GreyMushroomESP',1,true) then
    warn("[HOLLOWED] Received stale or incorrect runtime")
    alert("Stale script blocked")
    return
end
local program,err=loadstring(source)
if not program then
    warn("[HOLLOWED] Compile error: " .. tostring(err))
    alert("Compile failed")
    return
end
local success,result=xpcall(program,function(e)
    return tostring(e) .. "\n" .. debug.traceback()
end)
if not success then
    warn("[HOLLOWED] Runtime error: " .. tostring(result))
    alert("Startup failed: check console")
    return
end
alert("Loaded " .. BUILD)
