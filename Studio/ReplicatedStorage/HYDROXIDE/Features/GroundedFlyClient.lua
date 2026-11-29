--!strict
-- Client-only grounded-contact experiment. Not server-owned, not authoritative.
-- Observe local Humanoid floor/state while a transparent collidable part follows
-- the local character. This does NOT verify accepted movement on the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Parent.Config)
local Maid = require(script.Parent.Parent.Shared.Maid)

local GroundedClient = {}
GroundedClient.__index = GroundedClient

local PART_NAME = "HOLLOWED_LocalSupport_Experimental"
local WIDTH = 7
local THICKNESS = 0.8
local MIN_OFFSET, MAX_OFFSET = -1.5, 1.5

function GroundedClient.new()
    return setmetatable({
        _active = false,
        _maid = Maid.new(),
        _character = nil,
        _root = nil,
        _humanoid = nil,
        _platform = nil,
        _speed = Config.FlyDefaultSpeed,
        _offset = 0,
        _lastFloor = nil,
        _lastState = nil,
        _localContact = false,
    }, GroundedClient)
end

function GroundedClient:Init() end

function GroundedClient:GetSpeed()
    return self._speed
end

function GroundedClient:SetSpeed(value)
    assert(type(value) == "number" and value == value, "Invalid follow speed")
    self._speed = math.clamp(value, Config.FlyMinSpeed, Config.FlyMaxSpeed)
end

function GroundedClient:GetOffset()
    return self._offset
end

function GroundedClient:SetOffset(value)
    assert(type(value) == "number" and value == value, "Invalid support offset")
    self._offset = math.clamp(value, MIN_OFFSET, MAX_OFFSET)
end

function GroundedClient:GetTelemetry()
    local state = self._lastFloor or "Unknown"
    return nil, string.format("LOCAL ONLY: %s / contact %s", state,
        self._localContact and "Y" or "N")
end

-- Read-only inspection for the in-GUI debug panel. All readings are LOCAL.
function GroundedClient:GetDebugInfo()
    local part = self._platform
    local root = self._root
    local humanoid = self._humanoid
    local exists = part ~= nil and part.Parent ~= nil
    local feetDistance = nil
    if exists and root and root.Parent and humanoid then
        local feetY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
        feetDistance = feetY - (part.Position.Y + part.Size.Y / 2)
    end
    return {
        Enabled = self._active,
        PlatformExists = exists,
        PlatformPosition = exists and part.Position or nil,
        VerticalOffset = self._offset,
        LocalContactCandidate = self._localContact,
        FeetToPlatform = feetDistance,
        FloorMaterial = humanoid and humanoid.FloorMaterial.Name or "Unknown",
        HumanoidState = humanoid and humanoid:GetState().Name or "Unknown",
        Authority = "Client only - server contact unknown",
    }
end

function GroundedClient:_removePlatform()
    if self._platform then
        self._platform:Destroy()
        self._platform = nil
    end
    self._character = nil
    self._root = nil
    self._humanoid = nil
    self._lastFloor = nil
    self._lastState = nil
    self._localContact = false
end

function GroundedClient:_attach()
    if not self._active then return end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 or not character.Parent then
        self:_removePlatform()
        return
    end
    if self._character == character and self._root == root
        and self._humanoid == humanoid and self._platform then
        return
    end
    self:_removePlatform()
    self._character, self._root, self._humanoid = character, root, humanoid

    local part = Instance.new("Part")
    part.Name = PART_NAME
    part.Size = Vector3.new(WIDTH, THICKNESS, WIDTH)
    part.Anchored = true
    part.Transparency = 1
    part.CanCollide = true
    part.CanTouch = false
    part.CanQuery = true
    part.CastShadow = false
    part.CFrame = CFrame.new(root.Position.X,
        root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 - THICKNESS / 2
            + self._offset, root.Position.Z)
    part.Parent = workspace
    self._platform = part
end

function GroundedClient:_sample(dt)
    if not self._active then return end
    local player = Players.LocalPlayer
    if player and (player.Character ~= self._character
        or not self._root or not self._root.Parent
        or not self._platform or not self._platform.Parent
        or not self._humanoid or self._humanoid.Health <= 0) then
        self:_attach()
    end
    local root, humanoid, part = self._root, self._humanoid, self._platform
    if not root or not humanoid or not part then return end

    local feetY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
    local wantedY = feetY - THICKNESS / 2 + self._offset
    local currentY = part.Position.Y
    local step = math.max(0, math.min(dt, 0.1))
    local nextY = currentY + math.clamp(wantedY - currentY,
        -self._speed * step, self._speed * step)
    -- Only the local part is moved, never the character or HumanoidRootPart.
    part.CFrame = CFrame.new(root.Position.X, nextY, root.Position.Z)

    local floor = humanoid.FloorMaterial.Name
    local state = humanoid:GetState().Name
    local top = part.Position.Y + THICKNESS / 2
    -- Geometric proximity is not a verified contact manifold or server claim.
    local distance = feetY - top
    self._localContact = distance >= -0.5 and distance <= 1.5
        and math.abs(root.Position.X - part.Position.X) < WIDTH / 2
        and math.abs(root.Position.Z - part.Position.Z) < WIDTH / 2
    if floor ~= self._lastFloor or state ~= self._lastState then
        print(string.format(
            "[HOLLOWED local support] state=%s floor=%s candidateContact=%s feetToSupport=%.2f anchoredPart=%s (CLIENT ONLY)",
            state, floor, tostring(self._localContact), distance,
            tostring(part.Anchored)))
        self._lastFloor = floor
        self._lastState = state
    end
end

function GroundedClient:Enable()
    if self._active then return end
    local player = Players.LocalPlayer
    assert(player, "Local grounded experiment requires LocalPlayer")
    self._active = true
    self._maid:Give(player.CharacterAdded:Connect(function()
        self:_removePlatform()
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function()
        self:_removePlatform()
    end))
    self:_attach()
    self._maid:Give(RunService.Heartbeat:Connect(function(dt)
        self:_sample(dt)
    end))
end

function GroundedClient:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_removePlatform()
end

function GroundedClient:Cleanup()
    self:Disable()
end

return GroundedClient
