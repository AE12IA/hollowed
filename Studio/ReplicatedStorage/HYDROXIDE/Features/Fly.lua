--!strict
-- HYDROXIDE Fly: local, camera-relative client flight.
-- Game creator should implement server validation/permission policy for multiplayer.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

local Fly = {}
Fly.__index = Fly

local UP = Vector3.new(0, 1, 0)
local EPSILON = 0.0001

function Fly.new()
    return setmetatable({
        _enabled = false,
        _destroyed = false,
        _speed = Config.FlyDefaultSpeed,
        _lifetime = Maid.new(),
        _characterMaid = Maid.new(),
        _rigMaid = Maid.new(),
        _character = nil,
        _root = nil,
        _humanoid = nil,
        _attachment = nil,
        _velocity = nil,
        _orientation = nil,
        _beforePlatformStand = nil,
        _beforeAutoRotate = nil,
        _smoothedVelocity = Vector3.zero,
    }, Fly)
end

function Fly:Init()
    -- Feature state starts OFF. Registration performs no movement.
end

function Fly:GetSpeed()
    return self._speed
end

function Fly:SetSpeed(value)
    assert(type(value) == "number" and value == value, "Invalid fly speed")
    self._speed = math.clamp(value, Config.FlyMinSpeed, Config.FlyMaxSpeed)
end

function Fly:_detach()
    self._rigMaid:Clean()
    self._rigMaid = Maid.new()
    if self._orientation then
        self._orientation:Destroy()
        self._orientation = nil
    end
    if self._velocity then
        self._velocity:Destroy()
        self._velocity = nil
    end
    if self._root and self._root.Parent then
        -- Do not carry controlled flight momentum into normal character movement.
        self._root.AssemblyLinearVelocity = Vector3.zero
    end
    if self._attachment then
        self._attachment:Destroy()
        self._attachment = nil
    end
    if self._humanoid and self._humanoid.Parent then
        self._humanoid.PlatformStand = self._beforePlatformStand == true
        self._humanoid.AutoRotate = self._beforeAutoRotate ~= false
        if not self._humanoid.PlatformStand and self._humanoid.Health > 0 then
            self._humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end
    self._root = nil
    self._humanoid = nil
    self._beforePlatformStand = nil
    self._beforeAutoRotate = nil
    self._smoothedVelocity = Vector3.zero
end

function Fly:_attach()
    if not self._enabled then
        return
    end
    local character = self._character
    if not character then
        self:_detach()
        return
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart")
        or not humanoid or humanoid.Health <= 0 then
        self:_detach()
        return
    end
    if self._root == root and self._humanoid == humanoid and self._velocity then
        return
    end

    self:_detach()
    self._root = root
    self._humanoid = humanoid
    self._beforePlatformStand = humanoid.PlatformStand
    self._beforeAutoRotate = humanoid.AutoRotate

    local attachment = Instance.new("Attachment")
    attachment.Name = "HydroxideFlyAttachment"
    attachment.Parent = root

    local velocity = Instance.new("LinearVelocity")
    velocity.Name = "HydroxideFlyLinearVelocity"
    velocity.Attachment0 = attachment
    velocity.RelativeTo = Enum.ActuatorRelativeTo.World
    velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    velocity.VectorVelocity = Vector3.zero
    velocity.MaxForce = math.huge
    velocity.ForceLimitsEnabled = false
    velocity.Parent = root

    -- LinearVelocity does not constrain pitch/roll/yaw. A dedicated orientation
    -- controller keeps the rig upright while PlatformStand disables humanoid rotation.
    local orientation = Instance.new("AlignOrientation")
    orientation.Name = "HydroxideFlyOrientation"
    orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    orientation.Attachment0 = attachment
    orientation.MaxTorque = math.huge
    orientation.Responsiveness = 20
    orientation.RigidityEnabled = false
    orientation.ReactionTorqueEnabled = false
    orientation.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1), UP)
    orientation.Parent = root

    self._attachment = attachment
    self._velocity = velocity
    self._orientation = orientation
    humanoid.AutoRotate = false
    humanoid.PlatformStand = true

    self._rigMaid:Give(humanoid.Died:Connect(function()
        if self._humanoid == humanoid then
            self:_detach()
        end
    end))
end

function Fly:_setCharacter(character)
    self:_detach()
    self._characterMaid:Clean()
    self._characterMaid = Maid.new()
    self._character = character
    if character then
        self._characterMaid:Give(character.ChildAdded:Connect(function(child)
            if child.Name == "HumanoidRootPart" or child:IsA("Humanoid") then
                self:_attach()
            end
        end))
        self._characterMaid:Give(character.ChildRemoved:Connect(function(child)
            if child == self._root or child == self._humanoid then
                self:_attach()
            end
        end))
        self:_attach()
    end
end

local function held(code)
    return UserInputService:IsKeyDown(code)
end

function Fly:_update(dt)
    if not self._enabled then
        return
    end
    if not self._velocity or not self._velocity.Parent then
        self:_attach()
        if not self._velocity then
            return
        end
    end
    local root = self._root
    local humanoid = self._humanoid
    if not root or not root.Parent or not humanoid or humanoid.Health <= 0 then
        self:_detach()
        return
    end

    local camera = Workspace.CurrentCamera
    -- Hold a level upright pose; only horizontal camera heading changes yaw.
    -- When the camera points straight up/down, retain the previous yaw.
    if camera and self._orientation then
        local flatHeading = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
        if flatHeading.Magnitude > EPSILON then
            self._orientation.CFrame = CFrame.lookAt(Vector3.zero, flatHeading.Unit, UP)
        end
    end
    local desired = Vector3.zero
    if camera and not UserInputService:GetFocusedTextBox() then
        local cf = camera.CFrame
        local forward = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        if forward.Magnitude <= EPSILON then
            forward = Vector3.new(0, 0, -1)
        else
            forward = forward.Unit
        end
        local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
        if right.Magnitude <= EPSILON then
            right = Vector3.new(-forward.Z, 0, forward.X)
        else
            right = right.Unit
        end

        if held(Enum.KeyCode.W) then desired += forward end
        if held(Enum.KeyCode.S) then desired -= forward end
        if held(Enum.KeyCode.D) then desired += right end
        if held(Enum.KeyCode.A) then desired -= right end
        if held(Enum.KeyCode.Space) then desired += UP end
        if held(Enum.KeyCode.LeftControl) then desired -= UP end
    end
    if desired.Magnitude > EPSILON then
        desired = desired.Unit * self._speed
    end

    -- Exponential smoothing gives consistent acceleration on varying frame rates.
    local blend = 1 - math.exp(-math.clamp(dt, 0, 0.25) * 14)
    self._smoothedVelocity = self._smoothedVelocity:Lerp(desired, blend)
    if desired.Magnitude < EPSILON and self._smoothedVelocity.Magnitude < 0.08 then
        self._smoothedVelocity = Vector3.zero
    end
    self._velocity.VectorVelocity = self._smoothedVelocity
end

function Fly:Enable()
    if self._destroyed or self._enabled then
        return
    end
    self._enabled = true
    local player = Players.LocalPlayer
    assert(player, "Fly requires LocalPlayer")

    self._lifetime:Give(player.CharacterAdded:Connect(function(character)
        self:_setCharacter(character)
    end))
    self._lifetime:Give(player.CharacterRemoving:Connect(function(character)
        if self._character == character then
            self:_setCharacter(nil)
        end
    end))
    self:_setCharacter(player.Character)
    self._lifetime:Give(RunService.Heartbeat:Connect(function(dt)
        self:_update(dt)
    end))
end

function Fly:Disable()
    if not self._enabled then
        return
    end
    self._enabled = false
    self._lifetime:Clean()
    self:_detach()
    self._characterMaid:Clean()
    self._character = nil
end

function Fly:Cleanup()
    self:Disable()
    self._destroyed = true
end

return Fly
