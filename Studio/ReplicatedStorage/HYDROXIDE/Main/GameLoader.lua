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
        local DiggingESP = require(script.Parent.Parent.Features.DiggingESP)
        manager:RegisterFeature("DiggingESP", DiggingESP.new())
        local ShipwreckESP = require(script.Parent.Parent.Features.ShipwreckESP)
        manager:RegisterFeature("ShipwreckESP", ShipwreckESP.new())
        local WalkSpeed = require(script.Parent.Parent.Features.WalkSpeed)
        manager:RegisterFeature("WalkSpeed", WalkSpeed.new())
        local FlyClassicStudio = require(script.Parent.Parent.Features.FlyClassicStudio)
        manager:RegisterFeature("FlyClassicStudio", FlyClassicStudio.new())
        local ClassicWingsVisuals = require(script.Parent.Parent.Features.ClassicWingsVisuals)
        manager:RegisterFeature("ClassicWingsVisuals", ClassicWingsVisuals.new(manager))
        -- Local-only support contact diagnostic: never asks the server for authority.
        -- The separate server-backed module remains available for owned test places.
        local GroundedFlyClient = require(script.Parent.Parent.Features.GroundedFlyClient)
        manager:RegisterFeature("GroundedFlyExperimental", GroundedFlyClient.new())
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
