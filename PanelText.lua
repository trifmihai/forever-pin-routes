local _, addon = ...

local messages = {
    idle = "Place a pin on the world map to see directions from your current location.",
    pending = "Calculating route…",
    missing = "Install and enable Shortest Path Forever, then reload the game UI.",
    incompatible = "Update Shortest Path Forever to a compatible Forever release.",
    loading = "Waiting for Shortest Path Forever. You can refresh if this persists.",
    combat = "Routing will resume when you leave combat.",
    unavailable = "Your current position is unavailable. Try again on a supported map.",
    unsupported = "This client does not expose the native waypoint API.",
    invalid = "The game could not read this map pin. Try placing it on a supported map.",
    unreachable = "Shortest Path Forever could not find a route to this pin.",
    error = "The routing engine could not return directions. Try refreshing the route.",
}

local function describeTime(seconds)
    if seconds < 60 then return "Less than 1 min" end
    local minutes = math.floor(seconds / 60 + 0.5)
    if minutes < 60 then return string.format("%d min", minutes) end
    local hours = math.floor(minutes / 60)
    local remainder = minutes % 60
    if remainder == 0 then return string.format("%d hr", hours) end
    return string.format("%d hr %d min", hours, remainder)
end

function addon.DescribeRouteState(state)
    if state.kind ~= "ready" then return nil, messages[state.kind] or messages.error end

    local directions = {}
    for _, leg in ipairs(state.route.legs) do
        if type(leg) == "table" and type(leg.text) == "string" and leg.text ~= "" then
            directions[#directions + 1] = string.format("%d. %s", #directions + 1, leg.text)
        end
    end
    local steps = #directions > 0 and table.concat(directions, "\n\n") or "No travel steps were supplied."
    return "Estimated travel time: " .. describeTime(state.route.seconds), steps
end
