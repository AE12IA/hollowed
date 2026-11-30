-- Legacy HOLLOWED JOIN-31 URL: forward to permanent current loader.
-- Do not run outdated pinned releases from this repository entrypoint.
local url="https://raw.githubusercontent.com/AE12IA/hollowed/main/loader.lua?from31="..game:GetService("HttpService"):GenerateGUID(false)
local ok,source=pcall(function() return game:HttpGet(url,true) end)
if not ok or type(source)~="string" or not source:find("local function fetchRuntime()",1,true) then
    warn("[HOLLOWED] Unable to fetch latest loader.lua; refusing stale JOIN-31")
    return
end
local fn,err=loadstring(source)
if not fn then warn("[HOLLOWED] Latest loader compile failure: "..tostring(err));return end
fn()
