-- HOLLOWED unique launch path to bypass stale loader URLs.
-- Build: TrinketESP-20261129-v1
local EXPECTED_PLACE_ID = 77356854247251
local RUNTIME_SHA = "aab2bc48968b6e5387855cf9265d181eaf1ebd4f"
local RUNTIME_URL = "https://raw.githubusercontent.com/AE12IA/hollowed/" .. RUNTIME_SHA .. "/standalone/hydroxide.lua"
local BUILD = "TrinketESP-20261129-v1"

local function report(message)
    print("[HOLLOWED " .. BUILD .. "] " .. message)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "HOLLOWED", Text = message, Duration = 7
        })
    end)
end

if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId ~= EXPECTED_PLACE_ID then
    warn("[HOLLOWED] Wrong game: " .. tostring(game.PlaceId))
    return
end

report("Starting new Trinket ESP build...")
local ok, source = pcall(function()
    return game:HttpGet(RUNTIME_URL .. "?build=trinkets_v1_" .. tostring(os.time()), true)
end)
if not ok or type(source) ~= "string" then
    warn("[HOLLOWED] Runtime download failed: " .. tostring(source))
    report("Download failed. Check executor console.")
    return
end
if not source:find(BUILD, 1, true) or source:find('main:AddTab("Player"', 1, true) then
    warn("[HOLLOWED] Wrong/stale runtime returned. Source length: " .. #source)
    report("Stale runtime blocked; no old build launched.")
    return
end
local program, compileError = loadstring(source)
if not program then
    warn("[HOLLOWED] Runtime compile error: " .. tostring(compileError))
    report("Compile error. See console.")
    return
end
local started, err = xpcall(program, function(e)
    return tostring(e) .. "\n" .. debug.traceback()
end)
if not started then
    warn("[HOLLOWED] Runtime crashed: " .. tostring(err))
    report("Runtime error. See console.")
    return
end
report("Loaded " .. BUILD .. " | Visuals + Config")
