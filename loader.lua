-- HOLLOWED stable entry point. Keep using:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua"))()
-- Permanent loader: always use this same main/loader.lua URL.
-- Runtime is pinned to a verified GitHub commit to prevent stale main/CDN reads.
-- For future releases, update this pin in loader.lua when publishing the runtime.
-- Current release: color-v1 / color-name-hp-03; green name only and qualified health fallback.
local EXPECTED_PLACE_ID = 77356854247251
local RUNTIME_URL = "https://raw.githubusercontent.com/AE12IA/hollowed/4718f40003a291ef79933dd30a2bfad3fe2174bc/standalone/hydroxide.lua"

if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId ~= EXPECTED_PLACE_ID then
    warn("[HOLLOWED] Wrong PlaceId: " .. tostring(game.PlaceId))
    return
end

local function nonce()
    return tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
end

-- Require the spectate-auto-refresh release. Never silently launch an old
-- cached GUI that still contains the manual Wider Spectate Terrain toggle.
local source
local lastError="unavailable"
for attempt=1,3 do
    local url=RUNTIME_URL .. "?hollowed_update=" .. nonce() .. "_" .. tostring(attempt)
    local downloaded, candidate=pcall(function()
        return game:HttpGet(url, true)
    end)
    if downloaded and type(candidate)=="string" and #candidate>1000
        and string.find(candidate, 'local Config = (function()', 1, true)
        and string.find(candidate, 'HOLLOWED_MainWindow', 1, true)
        and string.find(candidate, 'WiderStreamDistance=250', 1, true)
        and string.find(candidate, 'observeController:TryWiderStreamAroundObserved()', 1, true)
        and string.find(candidate, 'M2 on player list; no exact player row matched', 1, true)
        and not string.find(candidate, 'function PlayerESP:_refreshObservedRowHighlight()', 1, true)
        and string.find(candidate, 'Build: color-v1', 1, true)
        and string.find(candidate, 'configurationBox:AddLabel("Build: color-v1 | Revision: color-name-hp-03")', 1, true)
        and string.find(candidate, '-- Revision: color-name-hp-03', 1, true)
        and not string.find(candidate, 'configurationBox:AddLabel("Build: PlayerListObserve-', 1, true)
        and string.find(candidate, 'local function numericValue(container,key)', 1, true)
        and string.find(candidate, 'gameCurrent,gameMaximum=checkPair(container)', 1, true)
        and string.find(candidate, 'Humanoid HP %d/%d%s (game HP unknown)', 1, true)
        and string.find(candidate, 'function PlayerESP:_refreshObservedNameColor()', 1, true)
        and string.find(candidate, 'verticalTolerance=math.min(12', 1, true)
        and not string.find(candidate, 'HOLLOWED_ObserveWiderTerrain', 1, true)
        and not string.find(candidate, 'HOLLOWED_ObserveWiderDistance', 1, true)
        and not string.find(candidate, 'playerBox:AddLabel("Names, boxes', 1, true) then
        source=candidate
        break
    end
    lastError=downloaded and "Old/incomplete runtime returned" or tostring(candidate)
end
if not source then
    warn("[HOLLOWED] Refusing outdated spectate GUI. Could not fetch auto-refresh release: "..lastError)
    return
end
print("[HOLLOWED] Verified color-v1 color-name-hp-03: name-only green indicator and qualified HP fallback.")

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
