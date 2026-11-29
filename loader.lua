-- HOLLOWED standalone loader.
-- Usage:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
-- The full HOLLOWED GUI and ESP are bundled in standalone/hydroxide.lua.
local EXPECTED_PLACE_ID = 77356854247251
local BUILD = "WorldESP-InterestPoints-20261129-v1"
local RUNTIME_COMMIT = "b648cf241782171c5217174a618377ea9aa8a302"
local RUNTIME_URL = "https://raw.githubusercontent.com/AE12IA/hollowed/" .. RUNTIME_COMMIT .. "/standalone/hydroxide.lua"

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if game.PlaceId ~= EXPECTED_PLACE_ID then
    warn(string.format(
        "[HOLLOWED] Wrong game. Expected PlaceId %d, found %d. Nothing started.",
        EXPECTED_PLACE_ID, game.PlaceId
    ))
    return
end

print("[HOLLOWED] Downloading client build " .. BUILD)
local downloadOk, source = pcall(function()
    return game:HttpGet(RUNTIME_URL .. "?nocache=" .. tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999)), true)
end)

if not downloadOk or type(source) ~= "string" or #source < 1000 then
    warn("[HOLLOWED] Download failed: " .. tostring(source))
    return
end

if type(loadstring) ~= "function" then
    warn("[HOLLOWED] This environment does not provide loadstring.")
    return
end

local program, compileError = loadstring(source)
if not program then
    warn("[HOLLOWED] Compile error: " .. tostring(compileError))
    return
end

local started, runtimeError = pcall(program)
if not started then
    warn("[HOLLOWED] Runtime error: " .. tostring(runtimeError))
end
