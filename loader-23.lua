-- Legacy HOLLOWED loader entrypoint. Always delegate to permanent latest loader.lua.
-- This file intentionally does not pin JOIN-23.
local url="https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?from=legacy23_"..tostring(os.time()).."_"..tostring(math.random(10000,99999))
local ok,source=pcall(function() return game:HttpGet(url,true) end)
if not ok or type(source)~="string" or not source:find("local function fetchRuntime()",1,true) then
    warn("[HOLLOWED] Legacy loader could not fetch latest loader.lua; not starting stale JOIN-23")
    return
end
local fn,err=loadstring(source)
if not fn then warn("[HOLLOWED] Latest loader compile failed: "..tostring(err));return end
fn()
