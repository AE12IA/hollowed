--!strict
-- Classic RenderStepped comparison controller. Client-side movement only.
-- Reproduces original HYDROXIDE's RenderStepped/direct-velocity approach for
-- controlled comparison. Server-side movement validation is not modified.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

local Classic = {}
Classic.__index = Classic

function Classic.new()
    return setmetatable({
        _active = false,
        _speed = Config.FlyDefaultSpeed,
        _maid = Maid.new(),
        _root = nil,
        _character = nil,
        _priorAnchored = false,
        _priorAutoRotate = true,
    }, Classic)
end

function Classic:Init()
    -- Uses only standard client-side Roblox APIs.
end

function Classic:GetSpeed()
    return self._speed
end

function Classic:SetSpeed(speed)
    assert(type(speed) == "number" and speed == speed, "Invalid speed")
    self._speed = math.clamp(speed, Config.FlyMinSpeed, Config.FlyMaxSpeed)
end

function Classic:_releaseRoot()
    local root = self._root
    if root and root.Parent then
        root.Anchored = self._priorAnchored
        root.AssemblyLinearVelocity = Vector3.zero
    end
    local character = self._character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.AutoRotate = self._priorAutoRotate
    end
    self._root = nil
    self._character = nil
end

function Classic:_adoptCharacter(character)
    self:_releaseRoot()
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
        self._character = character
        self._root = root
        self._priorAnchored = root.Anchored
        self._priorAutoRotate = humanoid.AutoRotate
        humanoid.AutoRotate = false
    end
end

function Classic:_frame()
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = self._root
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if character ~= self._character or not root or not root.Parent
        or (not self._character and character and humanoid) then
        self:_adoptCharacter(character)
        root = self._root
    end
    if not root then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    if UserInputService:GetFocusedTextBox() then
        root.AssemblyLinearVelocity = Vector3.zero
        return
    end
    local cf = camera.CFrame
    local forward = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if forward.Magnitude < 0.01 then
        forward = Vector3.new(0, 0, -1)
    else
        forward = forward.Unit
    end
    local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
    if right.Magnitude < 0.01 then
        right = Vector3.new(-forward.Z, 0, forward.X)
    else
        right = right.Unit
    end
    local direction = Vector3.zero
    local function held(key)
        return UserInputService:IsKeyDown(key)
    end
    if held(Enum.KeyCode.W) then direction += forward end
    if held(Enum.KeyCode.S) then direction -= forward end
    if held(Enum.KeyCode.D) then direction += right end
    if held(Enum.KeyCode.A) then direction -= right end
    if held(Enum.KeyCode.Space) then direction += cf.UpVector end
    if held(Enum.KeyCode.LeftShift) then direction -= cf.UpVector end

    if direction.Magnitude > 0.001 and self._speed > 0 then
        root.Anchored = false
        root.AssemblyLinearVelocity = direction.Unit * self._speed
    else
        root.AssemblyLinearVelocity = Vector3.zero
        root.Anchored = true
    end
end

function Classic:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "Classic Fly requires a local player")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function(character)
        self:_adoptCharacter(character)
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function(character)
        if self._character == character then self:_releaseRoot() end
    end))
    self:_adoptCharacter(player.Character)
    self._maid:Give(RunService.RenderStepped:Connect(function()
        self:_frame()
    end))
end

function Classic:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_releaseRoot()
end

function Classic:Cleanup()
    self:Disable()
end

return Classic
