--!strict
-- The only public interface through which UI code changes feature state.
local FeatureManager = {}
FeatureManager.__index = FeatureManager

function FeatureManager.new()
    return setmetatable({
        _features = {},
        _states = {},
        _closed = false,
        _stateEvent = Instance.new("BindableEvent"),
    }, FeatureManager)
end

function FeatureManager:RegisterFeature(id, controller)
    assert(not self._closed, "FeatureManager is closed")
    assert(type(id) == "string" and id ~= "", "Feature ID required")
    assert(not self._features[id], "Duplicate feature: " .. id)
    assert(type(controller) == "table" and type(controller.Enable) == "function"
        and type(controller.Disable) == "function", "Invalid feature controller")
    if type(controller.Init) == "function" then
        controller:Init()
    end
    self._features[id] = controller
    self._states[id] = false
end

function FeatureManager:GetFeatureSpeed(id)
    local feature = self._features[id]
    if feature and type(feature.GetSpeed) == "function" then
        return feature:GetSpeed()
    end
    return nil
end

function FeatureManager:SetFeatureSpeed(id, speed)
    if self._closed then
        return false, "Feature manager is closed"
    end
    local feature = self._features[id]
    if not feature or type(feature.SetSpeed) ~= "function" then
        return false, "Feature does not support speed: " .. tostring(id)
    end
    local ok, err = pcall(function() feature:SetSpeed(speed) end)
    return ok, ok and nil or tostring(err)
end

-- Optional controller parameter for server-authorized experiments.
function FeatureManager:GetFeatureDebugInfo(id)
    local feature = self._features[id]
    if feature and type(feature.GetDebugInfo) == "function" then
        local ok, info = pcall(function() return feature:GetDebugInfo() end)
        if ok then return info end
    end
    return nil
end

function FeatureManager:GetFeatureTelemetry(id)
    local feature = self._features[id]
    if feature and type(feature.GetTelemetry) == "function" then
        return feature:GetTelemetry()
    end
    return nil, nil
end

function FeatureManager:GetFeatureOffset(id)
    local feature = self._features[id]
    if feature and type(feature.GetOffset) == "function" then
        return feature:GetOffset()
    end
    return nil
end

function FeatureManager:SetFeatureOffset(id, offset)
    if self._closed then return false, "Feature manager is closed" end
    local feature = self._features[id]
    if not feature or type(feature.SetOffset) ~= "function" then
        return false, "Feature does not support offset: " .. tostring(id)
    end
    local ok, err = pcall(function() feature:SetOffset(offset) end)
    return ok, ok and nil or tostring(err)
end

function FeatureManager:HasFeature(id)
    return self._features[id] ~= nil
end

function FeatureManager:GetFeatureState(id)
    return self._states[id] == true
end

function FeatureManager:OnStateChanged(callback)
    return self._stateEvent.Event:Connect(callback)
end

function FeatureManager:SetFeatureState(id, enabled)
    if self._closed then
        return false, "Feature manager is closed"
    end
    local controller = self._features[id]
    if not controller then
        return false, "Unknown feature: " .. tostring(id)
    end
    enabled = enabled == true
    if self._states[id] == enabled then
        return true
    end
    local ok, err = pcall(function()
        if enabled then
            controller:Enable()
        else
            controller:Disable()
        end
    end)
    if not ok then
        if enabled then
            -- A partially initialized feature must not stay alive after an error.
            pcall(function() controller:Disable() end)
        end
        return false, tostring(err)
    end
    self._states[id] = enabled
    self._stateEvent:Fire(id, enabled)
    return true
end

function FeatureManager:EnableFeature(id)
    return self:SetFeatureState(id, true)
end

function FeatureManager:DisableFeature(id)
    return self:SetFeatureState(id, false)
end

function FeatureManager:Cleanup()
    if self._closed then
        return
    end
    for id, controller in pairs(self._features) do
        pcall(function() controller:Disable() end)
        if self._states[id] then
            self._states[id] = false
            self._stateEvent:Fire(id, false)
        end
        if type(controller.Cleanup) == "function" then
            pcall(function() controller:Cleanup() end)
        end
    end
    self._closed = true
    self._stateEvent:Destroy()
    table.clear(self._features)
    table.clear(self._states)
end

return FeatureManager
