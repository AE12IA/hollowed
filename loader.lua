-- HOLLOWED stable entry point. Keep using:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
-- Every release updates standalone/hydroxide.lua; this loader follows main.
-- Current target build: PlayerListObserve-20261130-v10 (custom PlayerList M2 spectating).
local EXPECTED_PLACE_ID = 77356854247251
local RUNTIME_URL = "https://raw.githubusercontent.com/AE12IA/hollowed/main/standalone/hydroxide.lua"

if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId ~= EXPECTED_PLACE_ID then
    warn("[HOLLOWED] Wrong PlaceId: " .. tostring(game.PlaceId))
    return
end

local function nonce()
    return tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
end

local url = RUNTIME_URL .. "?hollowed_update=" .. nonce()
local downloaded, source = pcall(function()
    return game:HttpGet(url, true)
end)
if not downloaded or type(source) ~= "string" or #source < 1000 then
    warn("[HOLLOWED] Could not download current runtime: " .. tostring(source))
    return
end

-- Don't silently launch a GitHub error response or an unrelated script.
if not string.find(source, 'local Config = (function()', 1, true)
    or not string.find(source, 'HOLLOWED_MainWindow', 1, true) then
    warn("[HOLLOWED] Downloaded data is not the expected runtime.")
    return
end

local build = string.match(source, 'Build: ([%w%-_]+)') or "unknown"
print("[HOLLOWED] Downloaded live main runtime build: " .. build)

local program, compileError = loadstring(source)
if not program then
    warn("[HOLLOWED] Compile error in " .. build .. ": " .. tostring(compileError))
    return
end

local started, runtimeError = xpcall(program, function(message)
    return tostring(message) .. "\n" .. debug.traceback()
end)
if not started then
    warn("[HOLLOWED] Startup failed in " .. build .. ": " .. tostring(runtimeError))
end
