-- Legacy HOLLOWED loader entrypoint. JOIN-26 is superseded.
-- Only this remote file can be updated; cached executor copies remain outside GitHub control.
local url="https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?latest="..tostring(os.time()).."_"..tostring(math.random(10000,99999))
local ok,source=pcall(function() return game:HttpGet(url,true) end)
if not ok or type(source)~="string" or not source:find("local function fetchRuntime()",1,true) then
    warn("[HOLLOWED] Could not fetch latest loader.lua; not starting JOIN-26")
    return
end
local fn,err=loadstring(source)
if not fn then warn("[HOLLOWED] Latest loader did not compile: "..tostring(err));return end
fn()
