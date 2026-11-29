-- HYDROXIDE standalone loader.
-- Usage:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
-- The full HYDROXIDE GUI and ESP are bundled in standalone/hydroxide.lua.
local EXPECTED_PLACE_ID = 77356854247251
local RUNTIME_URL = "https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua"

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if game.PlaceId ~= EXPECTED_PLACE_ID then
    warn(string.format(
        "[HYDROXIDE] Wrong game. Expected PlaceId %d, found %d. Nothing started.",
        EXPECTED_PLACE_ID, game.PlaceId
    ))
    return
end

print("[HYDROXIDE] Downloading client...")
local downloadOk, source = pcall(function()
    return game:HttpGet(RUNTIME_URL .. "?nocache=" .. tostring(os.time()), true)
end)

if not downloadOk or type(source) ~= "string" or #source < 1000 then
    warn("[HYDROXIDE] Download failed: " .. tostring(source))
    return
end

if type(loadstring) ~= "function" then
    warn("[HYDROXIDE] This environment does not provide loadstring.")
    return
end

local program, compileError = loadstring(source)
if not program then
    warn("[HYDROXIDE] Compile error: " .. tostring(compileError))
    return
end

local started, runtimeError = pcall(program)
if not started then
    warn("[HYDROXIDE] Runtime error: " .. tostring(runtimeError))
end
