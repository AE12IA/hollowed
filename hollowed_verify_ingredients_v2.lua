-- HOLLOWED diagnostic launch: displays what really loads instead of silently reusing stale GUI.
-- Expected runtime: Ingredients-20261129-v2
local BUILD = "Ingredients-20261129-v2"
local REV = "783e46723fc395b2b3e64918bc60a3166ba11770"
local PLAYERS = game:GetService("Players")
local player = PLAYERS.LocalPlayer
if not player then warn("[HOLLOWED CHECK] No LocalPlayer") return end
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("HOLLOWED_LoadCheck_20261129")
if old then old:Destroy() end

local display = Instance.new("ScreenGui")
display.Name = "HOLLOWED_LoadCheck_20261129"
display.IgnoreGuiInset = true
display.ResetOnSpawn = false
display.DisplayOrder = 99999
local panel = Instance.new("TextLabel")
panel.Name = "LoadStatus"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 8)
panel.Size = UDim2.fromOffset(670, 68)
panel.BackgroundColor3 = Color3.fromRGB(25, 20, 38)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.TextColor3 = Color3.fromRGB(255, 255, 255)
panel.TextSize = 17
panel.TextWrapped = true
panel.Font = Enum.Font.Code
panel.Text = "HOLLOWED loader: checking runtime..."
panel.Parent = display
display.Parent = pg

local function report(message)
    panel.Text = "HOLLOWED " .. BUILD .. " | " .. message
    warn("[HOLLOWED CHECK] " .. message)
end
if not game:IsLoaded() then game.Loaded:Wait() end
if game.PlaceId ~= 77356854247251 then
    report("Wrong PlaceId: " .. tostring(game.PlaceId))
    return
end
local address = "https://raw.githubusercontent.com/AE12IA/hollowed/" .. REV .. "/standalone/hydroxide.lua"
local ok,source = pcall(function()
    return game:HttpGet(address .. "?verify=" .. tostring(os.time()) .. tostring(math.random(100000,999999)),true)
end)
if not ok or type(source) ~= "string" then
    report("DOWNLOAD FAILED: " .. tostring(source))
    return
end
report("Downloaded " .. tostring(#source) .. " chars; verifying...")
local expected = {
    'Build: Ingredients-20261129-v2',
    'addToggle(ingredientBox, "HealPlantESP"',
    'addToggle(ingredientBox, "GreyMushroomESP"',
}
for _,needle in ipairs(expected) do
    if not string.find(source,needle,1,true) then
        report("WRONG SCRIPT returned from network; missing " .. needle)
        return
    end
end
report("Verified four ingredient toggles. Compiling...")
local compiled,compileErr = loadstring(source)
if not compiled then
    report("COMPILE ERROR: " .. tostring(compileErr))
    return
end
local ran,runtimeErr = xpcall(compiled,function(err)
    return tostring(err) .. "\n" .. debug.traceback()
end)
if not ran then
    report("RUNTIME ERROR: " .. tostring(runtimeErr):sub(1,270))
    return
end
report("SUCCESS. Four ingredients should now be shown. If not, send this status.")
