-- Legacy HOLLOWED JOIN-24 entrypoint; always forward to permanent current loader.
-- A previously cached copy inside an executor cannot be altered from GitHub.
local url="https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?legacy24="..tostring(os.time()).."_"..tostring(math.random(10000,99999))
local ok,source=pcall(function() return game:HttpGet(url,true) end)
if not ok or type(source)~="string" or not source:find("local function fetchRuntime()",1,true) then
    warn("[HOLLOWED] Could not fetch permanent latest loader; refusing to start outdated JOIN-24")
    return
end
local fn,err=loadstring(source)
if not fn then warn("[HOLLOWED] Permanent loader compile failure: "..tostring(err));return end
fn()
