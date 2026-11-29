--!strict
-- Local cosmetic wings only. Never impersonates the Skywalker ability, changes
-- character physics, writes class values, or calls any game-specific remotes.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Maid = require(script.Parent.Parent.Shared.Maid)

local ClassicWingsVisuals = {}
ClassicWingsVisuals.__index = ClassicWingsVisuals

function ClassicWingsVisuals.new(manager)
    return setmetatable({
        _manager = manager,
        _active = false,
        _maid = Maid.new(),
        _visualMaid = Maid.new(),
        _watch = Maid.new(),
        _visual = nil,
    }, ClassicWingsVisuals)
end

function ClassicWingsVisuals:Init()
    -- The feature is independently registered, but only allowed while Classic Fly
    -- is actually running. Disable via FeatureManager so the GUI remains truthful.
    self._watch:Give(self._manager:OnStateChanged(function(id, enabled)
        if id == "FlyClassicStudio" and not enabled
            and self._manager:GetFeatureState("ClassicWingsVisuals") then
            self._manager:SetFeatureState("ClassicWingsVisuals", false)
        end
    end))
end

function ClassicWingsVisuals:_remove()
    self._visualMaid:Clean()
    if self._visual then
        self._visual:Destroy()
        self._visual = nil
    end
end

function ClassicWingsVisuals:_attach()
    self:_remove()
    if not self._active or not self._manager:GetFeatureState("FlyClassicStudio") then
        return
    end
    local player = Players.LocalPlayer
    local character = player and player.Character
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    local torso = character and (character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("HumanoidRootPart"))
    if not torso or not torso:IsA("BasePart") or not playerGui then return end

    local gui = Instance.new("BillboardGui")
    gui.Name = "HOLLOWED_ClassicCosmeticWings"
    gui.Adornee = torso
    gui.Size = UDim2.fromOffset(320, 150)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 0.6, 0)
    gui.MaxDistance = 250
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.ResetOnSpawn = false

    -- Stylized feather silhouette using UI objects; no welded parts, collisions,
    -- external asset IDs, animation tracks, or gameplay state changes.
    local colors = {
        Color3.fromRGB(180, 246, 255),
        Color3.fromRGB(85, 205, 235),
        Color3.fromRGB(35, 122, 171),
    }
    for side = -1, 1, 2 do
        for i = 1, 7 do
            local feather = Instance.new("Frame")
            feather.Name = (side == -1 and "Left" or "Right") .. "Feather" .. i
            feather.AnchorPoint = Vector2.new(0.5, 0.15)
            feather.Position = UDim2.fromOffset(160 + side * (19 + i * 14), 63 + i * 3)
            feather.Size = UDim2.fromOffset(13 + i * 2, 80 - i * 6)
            feather.Rotation = side * (-45 + i * 7)
            feather.BackgroundColor3 = colors[1 + (i % #colors)]
            feather.BackgroundTransparency = 0.14
            feather.BorderSizePixel = 0
            feather.ZIndex = 2
            feather.Parent = gui
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = feather
            local pulse = TweenService:Create(feather,
                TweenInfo.new(0.9 + i * 0.11, Enum.EasingStyle.Sine,
                    Enum.EasingDirection.InOut, -1, true),
                { BackgroundTransparency = 0.42 })
            pulse:Play()
            -- Tween is owned so it can be canceled on disable/respawn.
            self._visualMaid:Give(function() pulse:Cancel() end)
        end
    end
    gui.Parent = playerGui
    self._visual = gui
end

function ClassicWingsVisuals:Enable()
    if self._active then return end
    assert(self._manager:GetFeatureState("FlyClassicStudio"),
        "Enable Classic Fly before Wings Visuals")
    self._active = true
    local player = Players.LocalPlayer
    assert(player, "LocalPlayer missing")
    self._maid:Give(player.CharacterAdded:Connect(function()
        -- Character parts may arrive after CharacterAdded; retry briefly.
        task.defer(function()
            if not self._active then return end
            local character = player.Character
            local torso = character and (character:FindFirstChild("UpperTorso")
                or character:FindFirstChild("Torso")
                or character:WaitForChild("HumanoidRootPart", 2))
            if torso and self._active then self:_attach() end
        end)
    end))
    self._maid:Give(player.CharacterRemoving:Connect(function()
        self:_remove()
    end))
    self:_attach()
end

function ClassicWingsVisuals:Disable()
    if not self._active then return end
    self._active = false
    self._maid:Clean()
    self:_remove()
end

function ClassicWingsVisuals:Cleanup()
    self:Disable()
    self._watch:Clean()
end

return ClassicWingsVisuals
