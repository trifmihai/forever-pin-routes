local _, addon = ...

local failureStates = {
    missing = true, incompatible = true, loading = true, combat = true,
    unavailable = true, invalid = true, unreachable = true, unsupported = true,
}

local function samePin(first, second)
    return first and second and first.map == second.map and first.x == second.x and first.y == second.y
end

local function usableRoute(route)
    return type(route) == "table" and type(route.legs) == "table"
        and type(route.seconds) == "number" and route.seconds >= 0 and route.seconds < math.huge
end

function addon.CreateRouteController(environment)
    local currentPin, pinIssue, cancelRequest
    local revision, currentState = 0, "idle"

    local function display(kind, route)
        currentState = kind
        environment.publish({ kind = kind, pin = currentPin, route = route })
    end

    local function displayFailure(reason)
        display(failureStates[reason] and reason or "error")
    end

    local function update(force)
        local pin, issue = environment.readPin()
        local unchanged = samePin(pin, currentPin) or (not pin and not currentPin and pinIssue == issue)
        if unchanged and not force then return false end

        revision = revision + 1
        local requestId = revision
        if cancelRequest then
            cancelRequest()
            cancelRequest = nil
        end
        if not unchanged then currentPin, pinIssue = pin, issue end

        if not currentPin then
            if issue then displayFailure(issue) else display("idle") end
            return not unchanged
        end

        display("pending")
        local cancel, reason = environment.plan(currentPin, function(route, failure)
            if requestId ~= revision then return end
            cancelRequest = nil
            if usableRoute(route) then
                display("ready", route)
            else
                displayFailure(failure)
            end
        end)

        if type(cancel) == "function" then
            cancelRequest = cancel
        else
            displayFailure(reason)
        end
        return not unchanged
    end

    return {
        Update = update,
        Retry = function(reason)
            if currentState == reason then update(true) end
        end,
    }
end
