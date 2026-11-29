--!strict
-- Central registry for place-specific feature bundles.
-- Future games can be added here without editing the interface or bootstrap.
local Config = require(script.Parent.Parent.Config)
local FeatureManager = require(script.Parent.Parent.FeatureManager)
local RunService = game:GetService("RunService")

local GameLoader = {}

local PLACE_FEATURES = {
    [77356854247251] = function(manager)
        -- Only require game-specific features after the PlaceId is validated.
        local ChestESP = require(script.Parent.Parent.Features.ChestESP)
        manager:RegisterFeature("ChestESP", ChestESP.new())
        local Fly = require(script.Parent.Parent.Features.Fly)
        manager:RegisterFeature("Fly", Fly.new())
        local FlyClassicStudio = require(script.Parent.Parent.Features.FlyClassicStudio)
        manager:RegisterFeature("FlyClassicStudio", FlyClassicStudio.new())
        -- Only expose the experimental mode if an actual server-side authorization
        -- service has been installed in this experience.
        local GroundedFlyExperimental = require(script.Parent.Parent.Features.GroundedFlyExperimental)
        if GroundedFlyExperimental.IsAvailable() then
            local grounded = GroundedFlyExperimental.new()
            grounded:SetOnServerStopped(function()
                manager:SetFeatureState("GroundedFlyExperimental", false)
            end)
            manager:RegisterFeature("GroundedFlyExperimental", grounded)
        end
    end,
}

function GameLoader.IsSupported(placeId)
    return placeId == Config.TargetPlaceId or RunService:IsStudio()
        or table.find(Config.AdditionalTestPlaceIds or {}, placeId) ~= nil
end

function GameLoader.Load(placeId, reportProgress)
    if not GameLoader.IsSupported(placeId) then
        error(string.format(
            "Unsupported place: expected %d, received %d",
            Config.TargetPlaceId, placeId
        ))
    end

    local manager = FeatureManager.new()
    local ok, err = pcall(function()
        if reportProgress then
            reportProgress("Registering game features...")
        end
        PLACE_FEATURES[Config.TargetPlaceId](manager)
    end)
    if not ok then
        manager:Cleanup()
        error("Unable to initialize place features: " .. tostring(err))
    end
    return manager
end

return GameLoader
