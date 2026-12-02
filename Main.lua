local _, addon = ...
local controller
local loadingPin, loadingRetries, lastState = nil, 0, nil

local function refreshRoute()
    loadingRetries = 0
    controller.Update(true)
end

local maps = addon.CreateRouteMaps(refreshRoute)
local panel = addon.CreateDirectionsPanel(refreshRoute)

controller = addon.CreateRouteController({
    readPin = addon.ReadPin,
    plan = addon.PlanRoute,
    publish = function(state)
        lastState = state
        local mapNote = maps.Render(state)
        panel.Render(state, mapNote)
        if state.kind == "idle" then panel.frame:Hide() end

        if not rawequal(loadingPin, state.pin) then
            loadingPin, loadingRetries = state.pin, 0
        end
        if state.kind == "loading" and loadingRetries < 4 then
            loadingRetries = loadingRetries + 1
            C_Timer.After(loadingRetries, function()
                if lastState == state then controller.Retry("loading") end
            end)
        end
    end,
})

local function observePin()
    local changed = controller.Update()
    if changed and lastState.kind ~= "idle" then panel.frame:Show() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("USER_WAYPOINT_UPDATED")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_MAP_CHANGED")

events:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" or event == "USER_WAYPOINT_UPDATED" then
        observePin()
    elseif event == "ADDON_LOADED" and name == "ShortestPathForever" and lastState then
        if lastState.kind == "missing" or lastState.kind == "loading" then
            controller.Retry(lastState.kind)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        controller.Retry("combat")
    elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_MAP_CHANGED" then
        controller.Retry("unavailable")
    end
end)

SLASH_FOREVERPINROUTES1 = "/pinroutes"
SlashCmdList.FOREVERPINROUTES = function()
    panel.frame:SetShown(not panel.frame:IsShown())
end
