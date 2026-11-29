--!strict
-- SERVER-AUTHORIZED test-experience experiment. Install as a Script in
-- ServerScriptService in an experience you control. No client-created parts.
-- Studio is enabled for local testing. Live users require explicit UserId allowlisting.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ALLOW_STUDIO = true
local ALLOWED_USER_IDS = {
    -- [123456789] = true, -- add explicit authorized tester UserIds
}
local REMOTE_NAME = "HOLLOWED_GroundedFlyAuthorization"
local PLATFORM_NAME = "HOLLOWED_ServerGroundedPlatform"
local THICKNESS = 1
local WIDTH = 9
local MIN_OFFSET, MAX_OFFSET = -1.5, 1.5
local MIN_SPEED, MAX_SPEED = 0, 60
local MAX_DISTANCE = 14 -- stop if the player leaves the server-owned support
local UPDATE_LIMIT = 0.075 -- client input minimum interval
local SESSIONS = {}

local function authorized(player)
    return (ALLOW_STUDIO and RunService:IsStudio()) or ALLOWED_USER_IDS[player.UserId] == true
end

local remotes = Instance.new("Folder")
remotes.Name = REMOTE_NAME
remotes.Parent = ReplicatedStorage
local request = Instance.new("RemoteFunction")
request.Name = "Request"
request.Parent = remotes
local input = Instance.new("RemoteEvent")
input.Name = "Input"
input.Parent = remotes
local status = Instance.new("RemoteEvent")
status.Name = "Status"
status.Parent = remotes
remotes:SetAttribute("ServerAuthorized", true)

local function finish(player, reason)
    local session = SESSIONS[player]
    if not session then return end
    SESSIONS[player] = nil
    if session.platform then session.platform:Destroy() end
    if player.Parent == Players then
        status:FireClient(player, "Stopped", reason or "disabled")
    end
end

local function getRig(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 or not character.Parent then
        return nil
    end
    return character, root, humanoid
end

local function expectedHeight(root, humanoid)
    return root.Size.Y / 2 + humanoid.HipHeight + THICKNESS / 2
end

local function start(player, offset, speed)
    if not authorized(player) then return false, "Tester not authorized by server" end
    if type(offset) ~= "number" or offset ~= offset or offset < MIN_OFFSET or offset > MAX_OFFSET then
        return false, "Invalid offset"
    end
    if type(speed) ~= "number" or speed ~= speed or speed < MIN_SPEED or speed > MAX_SPEED then
        return false, "Invalid speed"
    end
    local character, root, humanoid = getRig(player)
    if not character then return false, "Character not ready" end
    finish(player, "restarting")
    local platform = Instance.new("Part")
    platform.Name = PLATFORM_NAME
    platform.Size = Vector3.new(WIDTH, THICKNESS, WIDTH)
    platform.Anchored = true
    platform.Transparency = 1
    platform.CanCollide = true
    platform.CanTouch = false
    platform.CanQuery = true
    platform.CastShadow = false
    platform.CFrame = CFrame.new(root.Position.X, root.Position.Y - expectedHeight(root, humanoid) + offset, root.Position.Z)
    platform.Parent = workspace

    SESSIONS[player] = {
        character = character, root = root, humanoid = humanoid, platform = platform,
        offset = offset, speed = speed, vertical = 0, lastInput = 0,
        baseY = platform.Position.Y, elapsed = 0,
    }
    status:FireClient(player, "Started", "server support created")
    return true, "authorized"
end

request.OnServerInvoke = function(player, action, offset, speed)
    if action == "Stop" then
        finish(player, "disabled")
        return true, "stopped"
    end
    if action == "Start" then
        return start(player, offset, speed)
    end
    return false, "Unknown operation"
end

input.OnServerEvent:Connect(function(player, vertical, offset, speed)
    local s = SESSIONS[player]
    if not s or not authorized(player) then return end
    local now = os.clock()
    if now - s.lastInput < UPDATE_LIMIT then return end
    if type(vertical) ~= "number" or (vertical ~= -1 and vertical ~= 0 and vertical ~= 1) then return end
    if type(offset) ~= "number" or offset ~= offset
        or offset < MIN_OFFSET or offset > MAX_OFFSET then return end
    if type(speed) ~= "number" or speed ~= speed
        or speed < MIN_SPEED or speed > MAX_SPEED then return end
    s.lastInput = now
    s.vertical = vertical
    s.offset = offset
    s.speed = speed
end)

RunService.Heartbeat:Connect(function(dt)
    local step = math.min(math.max(dt, 0), 0.1)
    for player, s in pairs(SESSIONS) do
        if not authorized(player) or player.Character ~= s.character or not s.root.Parent
            or s.humanoid.Health <= 0 or not s.platform.Parent then
            finish(player, "character changed")
        else
            local rootPosition = s.root.Position
            local desiredFloor = rootPosition.Y - expectedHeight(s.root, s.humanoid)
            -- This surface is never a fake collision claim: the actual anchored part
            -- is created and moved by the server, and the Roblox solver decides contact.
            -- It only follows while the player stays in proximity.
            if (rootPosition.Y - s.platform.Position.Y) > MAX_DISTANCE then
                finish(player, "support lost")
            else
                if s.vertical ~= 0 then
                    s.baseY += s.vertical * s.speed * step
                else
                    -- Small correction permits ordinary walking on slopes and landing.
                    s.baseY = math.clamp(desiredFloor + s.offset,
                        s.baseY - 5 * step, s.baseY + 5 * step)
                end
                -- Bound support movement around the current character feet.
                -- A server-owned moving surface may push the character through
                -- physical contact, but this is explicitly an unverified prototype.
                local cappedY = math.clamp(s.baseY, desiredFloor - 3, desiredFloor + s.offset + 0.5)
                s.platform.CFrame = CFrame.new(rootPosition.X, cappedY, rootPosition.Z)
                s.elapsed += step
                if s.elapsed >= 0.5 then
                    s.elapsed = 0
                    status:FireClient(player, "Sample", rootPosition,
                        s.humanoid.FloorMaterial.Name, s.humanoid:GetState().Name,
                        s.platform.Position)
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(function(player)
    finish(player, "player left")
end)
Players.PlayerAdded:Connect(function(player)
    player.CharacterRemoving:Connect(function()
        finish(player, "respawn")
    end)
end)
for _, player in Players:GetPlayers() do
    player.CharacterRemoving:Connect(function()
        finish(player, "respawn")
    end)
end

script.Destroying:Connect(function()
    for player in pairs(SESSIONS) do finish(player, "server stopping") end
    remotes:Destroy()
end)
