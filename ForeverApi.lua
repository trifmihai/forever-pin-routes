local addonName, addon = ...

local function isSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

function addon.IsReadableNumber(value)
    return not isSecret(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

local function isCoordinate(value)
    return addon.IsReadableNumber(value) and value >= 0 and value <= 1
end

function addon.ReadPin()
    if not C_Map or type(C_Map.GetUserWaypoint) ~= "function" then
        return nil, "unsupported"
    end

    local point = C_Map.GetUserWaypoint()
    if isSecret(point) then return nil, "invalid" end
    if not point then return nil end

    local map, position = point.uiMapID, point.position
    if isSecret(map) or type(map) ~= "number" or map <= 0 or map % 1 ~= 0
        or isSecret(position) or not position or type(position.GetXY) ~= "function" then
        return nil, "invalid"
    end
    local x, y = position:GetXY()
    if not isCoordinate(x) or not isCoordinate(y) then return nil, "invalid" end

    return { map = map, x = x, y = y }
end

function addon.PlanRoute(pin, callback)
    local engine = ShortestPathForever
    if not engine then return nil, "missing" end

    local api = engine.API
    if not api then return nil, "loading" end
    if api.version ~= 2 or type(api.minor) ~= "number" or api.minor < 15
        or type(api.PlanRoute) ~= "function" then
        return nil, "incompatible"
    end
    if InCombatLockdown and InCombatLockdown() then return nil, "combat" end

    return api.PlanRoute(addonName, "player", pin, callback)
end

function addon.MapPointToWorld(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local continent, point = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if not addon.IsReadableNumber(continent) or isSecret(point) or not point then return nil end
    local worldX, worldY = point:GetXY()
    if addon.IsReadableNumber(worldX) and addon.IsReadableNumber(worldY) then
        return { continent = continent, x = worldX, y = worldY }
    end
end

function addon.ReadPlayerWorldPosition()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local map = C_Map.GetBestMapForUnit("player")
    if not addon.IsReadableNumber(map) or map <= 0 then return nil end
    local position = C_Map.GetPlayerMapPosition(map, "player")
    if isSecret(position) or not position then return nil end
    local x, y = position:GetXY()
    if isCoordinate(x) and isCoordinate(y) then return addon.MapPointToWorld(map, x, y) end
end
