-- HOLLOWED clean spectator 250-stud release.
-- Distinct URL intentionally avoids older loader caches and pinned builds.
local EXPECTED_PLACE_ID=77356854247251
local RUNTIME_URL="https://raw.githubusercontent.com/AE12IA/hollowed/8c6f51d2adeeb257e3a6bbae57dceb048648cc5c/standalone/hydroxide.lua"
if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId~=EXPECTED_PLACE_ID then warn("[HOLLOWED] Wrong place ID");return end
local ok,source=pcall(function()
    return game:HttpGet(RUNTIME_URL.."?clean_spectator_250="..tostring(os.time()).."_"..tostring(math.random(10000,99999)),true)
end)
if not ok or type(source)~="string" then warn("[HOLLOWED] Clean runtime download failed: "..tostring(source));return end
if not string.find(source,'WiderStreamDistance=250',1,true)
    or not string.find(source,'observeController:TryWiderStreamAroundObserved()',1,true)
    or string.find(source,'HOLLOWED_ObserveWiderDistance',1,true)
    or string.find(source,'playerBox:AddLabel("Names, boxes',1,true) then
    warn("[HOLLOWED] Refusing incorrect or stale runtime")
    return
end
print("[HOLLOWED] Verified clean spectator build: fixed 250 studs; no slider or explanatory text.")
local run,err=loadstring(source)
if not run then warn("[HOLLOWED] Compile error: "..tostring(err));return end
local started,failure=xpcall(run,function(e)return tostring(e).."\n"..debug.traceback() end)
if not started then warn("[HOLLOWED] Runtime error: "..tostring(failure)) end
