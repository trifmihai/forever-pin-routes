local _, addon = ...

function addon.CreateDirectionsPanel(refresh)
    local width, height = 370, 280
    local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:SetSize(width, height)
    panel:SetPoint("RIGHT", UIParent, "RIGHT", -35, 40)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    panel:SetBackdropColor(0.07, 0.09, 0.12, 0.98)
    panel:SetBackdropBorderColor(0.34, 0.40, 0.49, 1)

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() panel:Hide() end)

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 17, -16)
    title:SetText("Forever Pin Routes")

    local eta = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    eta:SetPoint("TOPLEFT", 17, -45)
    eta:SetJustifyH("LEFT")

    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(116, 22)
    button:SetPoint("BOTTOMLEFT", 16, 13)
    button:SetText("Refresh route")
    button:SetScript("OnClick", refresh)

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 17, -72)
    scroll:SetPoint("BOTTOMRIGHT", -30, 48)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width - 47, 1)
    scroll:SetScrollChild(content)

    local text = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT")
    text:SetPoint("TOPRIGHT")
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetWordWrap(true)

    local function render(state, mapNote)
        local estimate, directions = addon.DescribeRouteState(state)
        eta:SetText(estimate or "")
        text:SetText(mapNote and (directions .. "\n\n" .. mapNote) or directions)
        content:SetHeight(math.max(1, text:GetStringHeight() + 4))
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(0)
        button:SetEnabled(state.kind ~= "idle")
    end

    render({ kind = "idle" })
    panel:Hide()
    return { frame = panel, Render = render }
end
