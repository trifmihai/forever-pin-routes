local _, addon = ...

local function layerFor(layer, parent)
    if layer and layer.parent == parent then return layer end
    if layer then layer.frame:Hide() end

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:SetFrameLevel(parent:GetFrameLevel() + 1)
    frame:EnableMouse(false)
    return { frame = frame, parent = parent, lines = {} }
end

local function paint(layer, segments, project, clip, anchor, width, height, thickness)
    local count = 0
    for _, segment in ipairs(segments) do
        local x1, y1 = project(segment.first, segment.firstWorld)
        local x2, y2 = project(segment.last, segment.lastWorld)
        if x1 and x2 then
            x1, y1, x2, y2 = clip(x1, y1, x2, y2)
            if x1 then
                count = count + 1
                local line = layer.lines[count]
                if not line then
                    line = layer.frame:CreateLine(nil, "ARTWORK")
                    line:SetColorTexture(0.15, 0.94, 1, 0.98)
                    layer.lines[count] = line
                end
                line:SetThickness(thickness)
                line:SetStartPoint(anchor, layer.frame, x1 * width, y1 * height)
                line:SetEndPoint(anchor, layer.frame, x2 * width, y2 * height)
                line:Show()
            end
        end
    end
    for index = count + 1, #layer.lines do layer.lines[index]:Hide() end
    layer.frame:SetShown(count > 0)
end

local function clipWorld(x1, y1, x2, y2)
    return addon.ClipRouteRect(x1, y1, x2, y2, 0, 1)
end

local function clipSquare(x1, y1, x2, y2)
    return addon.ClipRouteRect(x1, y1, x2, y2, -1, 1)
end

local function drawableSize(frame)
    local width, height = frame:GetSize()
    if addon.IsReadableNumber(width) and addon.IsReadableNumber(height) and width > 0 and height > 0 then
        return width, height
    end
end

local function moved(first, last)
    if first.continent ~= last.continent then return true end
    local dx, dy = first.x - last.x, first.y - last.y
    return dx * dx + dy * dy >= 35 * 35
end

function addon.CreateRouteMaps(replan)
    local ticker = CreateFrame("Frame")
    local activePin, origin, world, mini, worldView, miniView
    local segments, ready = {}, false
    local nextPaint, sinceRequest = 0, 0

    local function drawWorld()
        local map = WorldMapFrame
        local canvas = map and map.GetCanvas and map:IsVisible() and map:GetCanvas()
        local mapID = canvas and map:GetMapID()
        local width, height
        if canvas then width, height = drawableSize(canvas) end
        if not (addon.IsReadableNumber(mapID) and width and #segments > 0) then
            if world then world.frame:Hide() end
            worldView = nil
            return
        end

        local scale = map.GetCanvasScale and map:GetCanvasScale()
        if not addon.IsReadableNumber(scale) or scale <= 0 then scale = 1 end
        if worldView and world.parent == canvas and worldView.map == mapID
            and worldView.width == width and worldView.height == height and worldView.scale == scale then
            return
        end
        world = layerFor(world, canvas)
        worldView = { map = mapID, width = width, height = height, scale = scale }
        local project = addon.CreateMapProjection(mapID, addon.MapPointToWorld)
        paint(world, segments, project, clipWorld, "TOPLEFT", width, -height, 3 / scale)
    end

    local function drawMinimap(position)
        local map = Minimap
        local facing, radius, width, height
        if position and map and map:IsVisible() and C_Minimap and C_Minimap.GetViewRadius and #segments > 0 then
            radius = C_Minimap.GetViewRadius()
            width, height = drawableSize(map)
            if GetCVar and GetCVar("rotateMinimap") == "1" then
                facing = GetPlayerFacing and GetPlayerFacing()
            else
                facing = 0
            end
        end
        if not width or not addon.IsReadableNumber(radius) or radius <= 0 or not addon.IsReadableNumber(facing) then
            if mini then mini.frame:Hide() end
            miniView = nil
            return
        end

        local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
        if miniView and mini.parent == map and miniView.radius == radius and miniView.facing == facing
            and miniView.width == width and miniView.height == height and miniView.square == square
            and miniView.x == position.x and miniView.y == position.y and miniView.continent == position.continent then
            return
        end
        mini = layerFor(mini, map)
        miniView = {
            radius = radius, facing = facing, width = width, height = height, square = square,
            x = position.x, y = position.y, continent = position.continent,
        }
        local cosine, sine = math.cos(facing), math.sin(facing)
        local function project(_, point)
            return addon.MinimapRoutePoint(position, point, radius, cosine, sine)
        end
        paint(mini, segments, project, square and clipSquare or addon.ClipRouteCircle,
            "CENTER", width / 2, height / 2, 3)
    end

    local function update(_, elapsed)
        sinceRequest = sinceRequest + elapsed
        nextPaint = nextPaint - elapsed
        if nextPaint > 0 then return end
        nextPaint = 0.15

        local position = addon.ReadPlayerWorldPosition()
        drawWorld()
        drawMinimap(position)

        if ready and position then
            origin = origin or position
            if sinceRequest >= 5 and moved(origin, position) and not (InCombatLockdown and InCombatLockdown()) then
                replan()
            end
        end
    end

    return {
        Render = function(state)
            local keep = state.kind == "pending" and rawequal(activePin, state.pin) and #segments > 0
            local hasGaps
            activePin = state.pin
            ready = state.kind == "ready"
            if state.kind == "pending" then
                origin = addon.ReadPlayerWorldPosition()
                sinceRequest = 0
            end
            if ready then
                segments, hasGaps = addon.RouteSegments(state.route, addon.MapPointToWorld)
            elseif not keep then
                segments = {}
            end
            if not keep then worldView, miniView = nil, nil end

            nextPaint = 0
            update(nil, 0)
            ticker:SetScript("OnUpdate", (ready or keep) and update or nil)
            if ready and #segments == 0 then
                return "This route has no mapped walking line."
            elseif hasGaps then
                return "The maps show walking sections with terrain data. Follow the directions for the gaps."
            end
        end,
    }
end
