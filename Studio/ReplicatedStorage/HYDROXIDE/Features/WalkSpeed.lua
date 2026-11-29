--!strict
-- Client-side WalkSpeed adjustment with normal Humanoid property semantics.
-- Upstream HYDROXIDE uses a Rogue Lineage-specific Boosts/SpeedBoost IntValue;
-- this controller intentionally does not forge that game's boost state.
local Players = game:GetService("Players")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

local WalkSpeed = {}
WalkSpeed.__index = WalkSpeed

function WalkSpeed.new()
    return setmetatable({
        _active = false,
        _maid = Maid.new(),
        _humanoid = nil,
        _previousSpeed = nil,
        _speed = Config.WalkSpeedDefault or 16,
    }, WalkSpeed)
end

function WalkSpeed:Init() end

function WalkSpeed:GetSpeed()
    return self._speed
end

function WalkSpeed:_restore()
    local humanoid = self._humanoid
    if humanoid and humanoid.Parent and self._previousSpeed ~= nil then
        humanoid.WalkSpeed = self._previousSpeed
    end
    self._humanoid = nil
    self._previousSpeed = nil
end

function WalkSpeed:_adopt(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid == self._humanoid then return end
    self:_restore()
    if humanoid and humanoid.Health > 0 then
        self._humanoid = humanoid
        self._previousSpeed = humanoid.WalkSpeed
        humanoid.WalkSpeed = self._speed
    end
end

function WalkSpeed:SetSpeed(speed)
    assert(type(speed) == "number" and speed == speed, "Invalid WalkSpeed")
    self._speed = math.clamp(speed, Config.WalkSpeedMin or 0, Config.WalkSpeedMax or 100)
    if self._active and self._humanoid and self._humanoid.Parent then
        self._humanoid.WalkSpeed = self._speed
    end
end

function WalkSpeed:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "WalkSpeed requires LocalPlayer")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function(character)
        self:_adopt(character)
        if not self._humanoid then
            local humanoid = character:WaitForChild("Humanoid", 5)
            if self._active and humanoid and player.Character == character then
                self:_adopt(character)
            end
        end
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function(character)
        if self._humanoid and self._humanoid.Parent == character then
            self:_restore()
        end
    end))
    self:_adopt(player.Character)
end

function WalkSpeed:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_restore()
end

function WalkSpeed:Cleanup()
    self:Disable()
end

return WalkSpeed
