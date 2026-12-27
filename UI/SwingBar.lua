local _, ns = ...
local anchor, rows
local labels = { main = "MH", off = "OH", ranged = "R" }
local samples = { main = 0.73, off = 0.41, ranged = 0.56 }
local white = { 1, 1, 1 }
local media = "Interface\\AddOns\\JustSwing\\Media\\"

local function paint(region, asset, r, g, b, fallback)
    if asset and region:SetTexture(media .. asset .. ".tga") then
        region:SetVertexColor(r, g, b)
    else
        region:SetVertexColor(1, 1, 1)
        if fallback then r, g, b = unpack(fallback) end
        region:SetColorTexture(r, g, b)
    end
end

-- Keep the corner metalwork at a fixed scale while the rails and backing stretch.
local function frameStack(style, width, height)
    if anchor.skin == style and anchor.skinWidth == width and anchor.skinHeight == height then return end
    anchor.skin, anchor.skinWidth, anchor.skinHeight = style, width, height
    if not style.frame then
        for _, piece in ipairs(anchor.pieces) do piece:Hide() end
        return
    end
    local corner = math.min(8, (height - 1) / 2)
    local side = style.cornerWidth or 8
    local xs, ys = { 0, side, width - side, width }, { 0, corner, height - corner, height }
    local uv = { 0, 0.25, 0.75, 1 }
    for y = 1, 3 do
        for x = 1, 3 do
            local piece = anchor.pieces[(y - 1) * 3 + x]
            piece:SetPoint("TOPLEFT", xs[x], -ys[y])
            piece:SetSize(xs[x + 1] - xs[x], ys[y + 1] - ys[y])
            paint(piece, style.frame, 1, 1, 1, style.background)
            piece:SetTexCoord(uv[x], uv[x + 1], uv[y], uv[y + 1])
            piece:Show()
        end
    end
end

-- Idle secondary bars require a weapon, not just an occupied inventory slot.
local function idleWeapon(hand)
    if hand == "main" then return true end -- Includes unarmed melee.
    if not (GetInventoryItemID and C_Item and C_Item.GetItemInfoInstant) then return false end
    local ok, id = pcall(GetInventoryItemID, "player", hand == "off" and 17 or 18)
    if not ok or (issecretvalue and issecretvalue(id)) or not id then return false end
    local readable, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, id)
    if not readable or (issecretvalue and issecretvalue(loc)) then return false end
    if hand == "off" then
        return loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND"
    end
    return loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN"
end

local function label(parent, point, offset)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint(point, offset, 0)
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 1)
    return text
end

local function createRow(hand)
    local row = CreateFrame("Frame", nil, anchor)
    row.track = row:CreateTexture(nil, "BORDER")
    row.left = row:CreateTexture(nil, "BORDER")
    row.right = row:CreateTexture(nil, "BORDER")
    row.left:SetPoint("TOPLEFT")
    row.right:SetPoint("TOPRIGHT")
    row.fill = row:CreateTexture(nil, "ARTWORK")
    row.accent = row:CreateTexture(nil, "ARTWORK", nil, 1)
    row.name = label(row, "LEFT", 5)
    row.name:SetText(labels[hand])
    row.time = label(row, "RIGHT", -5)
    return row
end

-- Three-slice housings preserve end details even on narrow bars.
local function styleRow(row, style, width, db)
    local height = db.height
    local scale = math.min(1, height / style.height)
    local cap = (style.cap or 0) * scale
    local ends = (style.ends or 0) * scale
    local inset = (style.inset or 0) * scale
    row:SetSize(width, height)
    row.left:SetShown(cap > 0)
    row.right:SetShown(cap > 0)
    row.track:SetPoint("TOPLEFT", cap, 0)
    row.track:SetSize(width - 2 * cap, height)
    paint(row.track, style.track, 1, 1, 1, style.background)
    if cap > 0 then
        row.left:SetSize(cap, height)
        row.right:SetSize(cap, height)
        paint(row.left, style.track, 1, 1, 1, style.background)
        paint(row.right, style.track, 1, 1, 1, style.background)
        row.left:SetTexCoord(0, 0.1875, 0, 1)
        row.track:SetTexCoord(0.1875, 0.8125, 0, 1)
        row.right:SetTexCoord(0.8125, 1, 0, 1)
    else
        row.track:SetTexCoord(0, 1, 0, 1)
    end
    row.span = width - 2 * ends
    row.fill:SetPoint("TOPLEFT", ends, -inset)
    row.fill:SetHeight(height - inset * 2)
    paint(row.fill, style.surface, db.red / 255, db.green / 255, db.blue / 255)
    row.hasFill = nil
    row.accent:Hide()
    row.hasAccent = row.accent:SetTexture(media .. style.edge .. ".tga")
    row.accent:SetSize(style.edgeWidth, height - inset * 2 + 2 * (style.overhang or 0))
    row.accent:SetPoint("CENTER", row.fill, "RIGHT", style.edgeOffset or 0, 0)
    row.name:SetPoint("LEFT", ends + 4, 0)
    row.time:SetPoint("RIGHT", -ends - 4, 0)
    row.time:SetTextColor(unpack(style.text or white))
    row.name:SetTextColor(unpack(style.text or white))
end

local function position()
    anchor:ClearAllPoints()
    anchor:SetPoint("TOP", UIParent, "CENTER", ns.db.x, ns.db.y)
end

local function stopDrag()
    if not anchor.dragging then return end
    anchor:StopMovingOrSizing()
    anchor.dragging = false
    local x, y = UIParent:GetCenter()
    ns.db.x = anchor:GetCenter() - x
    ns.db.y = anchor:GetTop() - y
    position()
end

local function draw(row, remainingFraction, seconds, now)
    local fraction = ns.db.progression == "Fill" and 1 - remainingFraction or remainingFraction
    -- A zero-width texture can revert to its intrinsic size.
    if row.hasFill ~= (fraction > 0) then
        row.hasFill = fraction > 0
        row.fill:SetShown(row.hasFill)
        if row.hasAccent then row.accent:SetShown(row.hasFill) end
    end
    if fraction > 0 then row.fill:SetWidth(row.span * fraction) end
    if ns.db.showTime then
        -- Deadline subtraction inherits the clock's precision. Allow a few
        -- floating-point rounding units, then keep any live interval above zero.
        local tolerance = 4.44e-16 * math.max(now or 0, seconds)
        local tenths = math.max(1, math.ceil((seconds - tolerance) * 10))
        if row.tenths ~= tenths then
            row.tenths = tenths
            row.time:SetFormattedText("%.1f", tenths / 10)
        end
    end
end

local function animate()
    local now = GetTime()
    for _, hand in ipairs(ns.hands) do
        local row = rows[hand]
        if row:IsShown() then
            local timer = ns.timers[hand]
            local left = ns.remaining(timer, now)
            if left == 0 then
                ns.refreshBars()
                return
            end
            draw(row, left / timer.duration, left, now)
        end
    end
end

function ns.refreshBars()
    local db, now = ns.db, GetTime()
    local preview = ns.preview and not ns.combat
    local idle = not ns.combat and not preview and not db.hideOutside
    local style = ns.presets[db.preset]
    local padding = style.padding or 0
    local sidePadding = style.sidePadding or padding
    local count = 0
    local lineHeight = math.max(db.height, (db.showTime or db.showLabels) and 13 or 0)
    local stride = lineHeight + style.gap
    for _, hand in ipairs(ns.hands) do
        local row, timer = rows[hand], ns.timers[hand]
        local left = ns.remaining(timer, now)
        local enabled = hand == "main" or db[hand]
        if enabled and (preview or (ns.combat and left > 0) or (idle and idleWeapon(hand))) then
            styleRow(row, style, db.width - 2 * sidePadding, db)
            row:SetPoint("TOPLEFT", anchor, "TOPLEFT", sidePadding,
                -padding - count * stride - (lineHeight - db.height) / 2)
            row.time:SetShown(db.showTime and not idle)
            row.name:SetShown(db.showLabels)
            row:Show()
            if idle then
                row.fill:Hide()
            elseif preview then
                draw(row, samples[hand], samples[hand] * 2.5)
            else
                draw(row, left / timer.duration, left, now)
            end
            count = count + 1
        else
            row:Hide()
        end
    end
    if db.locked or count == 0 or ns.combat then stopDrag() end
    anchor:EnableMouse(not db.locked and not ns.combat)
    local height = math.max(1, count * stride - style.gap + 2 * padding)
    anchor:SetSize(db.width, height)
    if count > 0 then frameStack(style, db.width, height) end
    anchor:SetAlpha(db.opacity / 100)
    anchor:SetShown(count > 0)
    anchor:SetScript("OnUpdate", ns.combat and count > 0 and animate or nil)
end

function ns.resetPosition()
    if anchor.dragging then
        anchor:StopMovingOrSizing()
        anchor.dragging = false
    end
    position()
end

function ns.createBars()
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function()
        if ns.db.locked or ns.combat then return end
        anchor.dragging = true
        anchor:StartMoving()
    end)
    anchor:SetScript("OnDragStop", stopDrag)
    anchor.pieces = {}
    for i = 1, 9 do anchor.pieces[i] = anchor:CreateTexture(nil, "BACKGROUND") end
    rows = {}
    for _, hand in ipairs(ns.hands) do rows[hand] = createRow(hand) end
    position()
    ns.onTimerChanged = ns.refreshBars
    ns.refreshBars()
end
