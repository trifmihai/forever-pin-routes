local _, addon = ...

local function validPoint(point)
    return type(point) == "table" and type(point.map) == "number" and point.map > 0
        and type(point.x) == "number" and point.x >= 0 and point.x <= 1
        and type(point.y) == "number" and point.y >= 0 and point.y <= 1
end

function addon.RouteSegments(route, toWorld)
    local segments, hasGaps = {}, false
    for _, leg in ipairs(route.legs) do
        if type(leg) ~= "table" or leg.mode ~= "walk" or type(leg.waypoints) ~= "table" or #leg.waypoints < 2 then
            hasGaps = true
        else
            local previous, previousWorld
            for _, point in ipairs(leg.waypoints) do
                if validPoint(point) then
                    local world = toWorld(point.map, point.x, point.y)
                    if previous and (previous.map ~= point.map or previous.x ~= point.x or previous.y ~= point.y) then
                        if previous.map == point.map or
                            (previousWorld and world and previousWorld.continent == world.continent) then
                            segments[#segments + 1] = {
                                first = previous, last = point, firstWorld = previousWorld, lastWorld = world,
                            }
                        else
                            hasGaps = true
                        end
                    end
                    previous, previousWorld = point, world
                else
                    hasGaps = true
                    previous, previousWorld = nil, nil
                end
            end
        end
    end
    return segments, hasGaps
end

local function clipAxis(value, delta, low, high, first, last)
    if delta == 0 then
        if value >= low and value <= high then return first, last end
        return nil
    end
    local a, b = (low - value) / delta, (high - value) / delta
    return math.max(first, math.min(a, b)), math.min(last, math.max(a, b))
end

function addon.ClipRouteRect(x1, y1, x2, y2, low, high)
    local dx, dy = x2 - x1, y2 - y1
    local first, last = clipAxis(x1, dx, low, high, 0, 1)
    if not first or first >= last then return nil end
    first, last = clipAxis(y1, dy, low, high, first, last)
    if not first or first >= last then return nil end
    return x1 + first * dx, y1 + first * dy, x1 + last * dx, y1 + last * dy
end

function addon.ClipRouteCircle(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local lengthSquared = dx * dx + dy * dy
    if lengthSquared == 0 then return nil end
    local along = x1 * dx + y1 * dy
    local discriminant = along * along - lengthSquared * (x1 * x1 + y1 * y1 - 1)
    if discriminant <= 0 then return nil end
    local root = math.sqrt(discriminant)
    local first = math.max(0, (-along - root) / lengthSquared)
    local last = math.min(1, (-along + root) / lengthSquared)
    if first >= last then return nil end
    return x1 + first * dx, y1 + first * dy, x1 + last * dx, y1 + last * dy
end

function addon.MinimapRoutePoint(origin, point, radius, cosine, sine)
    if not point or point.continent ~= origin.continent then return nil end
    local east, north = origin.y - point.y, point.x - origin.x
    return (east * cosine + north * sine) / radius, (north * cosine - east * sine) / radius
end

function addon.CreateMapProjection(map, toWorld)
    local origin = toWorld(map, 0, 0)
    local right = toWorld(map, 1, 0)
    local bottom = toWorld(map, 0, 1)
    local convert
    if origin and right and bottom and origin.continent == right.continent and origin.continent == bottom.continent then
        local rx, ry = right.x - origin.x, right.y - origin.y
        local bx, by = bottom.x - origin.x, bottom.y - origin.y
        local determinant = rx * by - ry * bx
        if math.abs(determinant) > 0.000001 then
            convert = function(world)
                local dx, dy = world.x - origin.x, world.y - origin.y
                return (dx * by - dy * bx) / determinant, (rx * dy - ry * dx) / determinant
            end
        end
    end
    return function(point, world)
        if point.map == map then return point.x, point.y end
        if convert and world and world.continent == origin.continent then return convert(world) end
    end
end
