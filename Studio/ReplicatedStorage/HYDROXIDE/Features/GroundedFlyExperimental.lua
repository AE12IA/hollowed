--!strict
-- Experimental client controller. A server-owned support platform is mandatory.
-- This module NEVER creates a local platform or modifies normal character physics.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

local Grounded = {}
Grounded.__index = Grounded
local REMOTE_NAME = "HOLLOWED_GroundedFlyAuthorization"
local MIN_OFFSET, MAX_OFFSET = -1.5, 1.5
local MAX_SERVER_SPEED = 60

function Grounded.IsAvailable()
    local folder = ReplicatedStorage:FindFirstChild(REMOTE_NAME)
    return folder ~= nil and folder:GetAttribute("ServerAuthorized") == true
        and folder:FindFirstChild("Request") ~= nil
        and folder:FindFirstChild("Input") ~= nil
        and folder:FindFirstChild("Status") ~= nil
end

function Grounded.new()
    return setmetatable({
        _active = false,
        _maid = Maid.new(),
        _speed = math.min(Config.FlyDefaultSpeed, MAX_SERVER_SPEED),
        _offset = 0,
        _statusCallback = nil,
        _serverGap = nil,
        _serverState = "No server sample",
    }, Grounded)
end

function Grounded:Init() end

function Grounded:SetOnServerStopped(callback)
    self._statusCallback = callback
end

function Grounded:GetSpeed()
    return self._speed
end

function Grounded:SetSpeed(speed)
    assert(type(speed) == "number" and speed == speed, "Invalid speed")
    self._speed = math.clamp(speed, Config.FlyMinSpeed, MAX_SERVER_SPEED)
end

function Grounded:GetTelemetry()
    return self._serverGap, self._serverState
end

function Grounded:GetOffset()
    return self._offset
end

function Grounded:SetOffset(offset)
    assert(type(offset) == "number" and offset == offset, "Invalid offset")
    self._offset = math.clamp(offset, MIN_OFFSET, MAX_OFFSET)
end

function Grounded:Enable()
    if self._active then return end
    assert(Grounded.IsAvailable(), "Server-authorized support system not installed")
    local folder = ReplicatedStorage:FindFirstChild(REMOTE_NAME)
    local request = folder:FindFirstChild("Request")
    local input = folder:FindFirstChild("Input")
    local status = folder:FindFirstChild("Status")
    local ok, accepted, reason = pcall(function()
        return request:InvokeServer("Start", self._offset, self._speed)
    end)
    assert(ok and accepted == true, tostring(reason or accepted or "Server declined support"))
    self._active = true
    self._serverGap = nil
    self._serverState = "Waiting for sample"

    self._maid:Give(status.OnClientEvent:Connect(function(state, message, floor, humanoidState, supportPosition)
        if state == "Sample" and typeof(message) == "Vector3" then
            local player = Players.LocalPlayer
            local character = player and player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root then
                -- Unsynchronized comparison: arrival latency affects this estimate.
                self._serverGap = (root.Position - message).Magnitude
                self._serverState = tostring(floor) .. " / " .. tostring(humanoidState)
                print(string.format("[HOLLOWED grounded] client-server snapshot gap %.1f studs (not time-synchronized); serverFloor=%s; serverState=%s; support=%s",
                    self._serverGap, tostring(floor), tostring(humanoidState), tostring(supportPosition)))
            end
        end
        if state == "Stopped" and self._active then
            warn("[HOLLOWED grounded experiment] Server ended support:", message)
            if self._statusCallback then self._statusCallback() else self:Disable() end
        end
    end))
    local sendElapsed = 0
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        if not self._active then return end
        sendElapsed += dt
        if sendElapsed < 0.11 then return end
        sendElapsed = 0
        local vertical = 0
        if not UserInputService:GetFocusedTextBox() then
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then vertical -= 1 end
        end
        input:FireServer(vertical, self._offset, self._speed)
    end))
    local player = Players.LocalPlayer
    self._maid:Give(player.CharacterRemoving:Connect(function()
        if self._statusCallback then self._statusCallback() else self:Disable() end
    end))
end

function Grounded:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    local folder = ReplicatedStorage:FindFirstChild(REMOTE_NAME)
    local request = folder and folder:FindFirstChild("Request")
    if request then
        local ok, err = pcall(function()
            request:InvokeServer("Stop")
        end)
        if not ok then warn("[HOLLOWED grounded experiment] Stop failed:", err) end
    end
end

function Grounded:Cleanup()
    self:Disable()
end

return Grounded
