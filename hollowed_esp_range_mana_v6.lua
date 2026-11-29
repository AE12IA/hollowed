-- HOLLOWED fixed trinket ESP launcher, 2026-11-29 corrected range.
local BUILD = "ESP-Performance-ManaFlower-v5"
local REVISION = "ea1fe640087bf3ed321f7ae24b8c537b2d969f72"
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
    return game:HttpGet(URL .. "?esp_performance_v5=" .. tostring(os.time()) .. "_" .. tostring(math.random(10000,99999)), true)
end)
if not ok or type(source)~="string" then
    warn("[HOLLOWED] Download error: " .. tostring(source))
    alert("Download failed")
    return
end
if not string.find(source,BUILD,1,true) or not string.find(source,'FoiralESP',1,true) or not string.find(source,'VantaBlackESP',1,true) or not string.find(source,'HealPlantESP',1,true) or not string.find(source,'GreyMushroomESP',1,true) or not string.find(source,'ManaFlowerESP',1,true) or not string.find(source,'HOLLOWED_ESPDistance',1,true) then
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
