-- HOLLOWED legacy entry point. Delegate to current main/loader.lua.
-- If an executor has cached the old source, repository changes cannot invalidate that cache.
local url="https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?legacy27="..tostring(os.time()).."_"..tostring(math.random(100000,999999))
local ok,source=pcall(function() return game:HttpGet(url,true) end)
if not ok or type(source)~="string" or not source:find("local function fetchRuntime()",1,true) then
    warn("[HOLLOWED] Could not fetch latest loader.lua; refusing to run old JOIN-27")
    return
end
local fn,err=loadstring(source)
if not fn then warn("[HOLLOWED] Could not compile latest loader: "..tostring(err));return end
fn()
