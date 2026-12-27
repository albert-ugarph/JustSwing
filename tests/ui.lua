-- Small frame doubles to check renderer output and control callbacks, not pixel layout.
local ns, frames, now = {}, {}, 10
local methods = {}
local function noop() end
for name in string.gmatch([[
    SetAllPoints
    SetShadowOffset SetShadowColor SetMovable SetClampedToScreen RegisterForDrag
    SetFrameStrata SetTextColor SetJustifyH
    SetOrientation SetValueStep SetObeyStepOnDrag SetThumbTexture
]], "%S+") do methods[name] = noop end

local regions = 0
local function widget()
    regions = regions + 1
    return setmetatable({ shown = true, scripts = {} }, { __index = methods })
end
function CreateFrame(kind)
    local f = widget()
    f.kind = kind
    frames[#frames + 1] = f
    return f
end
function GetTime() return now end
methods.CreateTexture = widget
function methods:CreateFontString()
    self.caption = widget()
    return self.caption
end
local failures, attempts = {}, {}
function methods:RegisterEvent(event)
    attempts[event] = (attempts[event] or 0) + 1
    if failures[event] == "throw" then error("unsupported event") end
    if failures[event] == "reject" then return false end
    self[event] = true
    return true
end
function methods:UnregisterEvent(event) self[event] = nil end
local missingArt = false
function methods:SetTexture(id) self.art = id return not missingArt end
function methods:SetTexCoord(...) self.uv = { ... } end
function methods:SetVertexColor(r, g, b) self.r, self.g, self.b = r, g, b end
function methods:SetAlpha(a) self.alpha = a end
function methods:SetSize(w, h)
    assert(w > 0 and h > 0)
    self.width, self.height = w, h
end
function methods:SetHeight(h) assert(h > 0) self.height = h end
function methods:SetColorTexture() self.art = nil end
function methods:GetChecked() return self.checked end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:SetWidth(value) self.width = value end
function methods:SetText(value) self.text = value end
function methods:SetFormattedText(fmt, value) self.text = string.format(fmt, value) end
function methods:SetChecked(value) self.checked = value end
function methods:SetShown(value)
    if self.shown == value then return end
    self.shown = value
    local handler = self.scripts[value and "OnShow" or "OnHide"]
    if handler then handler(self) end
end
function methods:IsShown() return self.shown end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:click() self.scripts.OnClick(self) end
function methods:EnableMouse(enabled) self.mouse = enabled end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetMinMaxValues(low, high) self.low, self.high = low, high end
function methods:SetValue(value)
    value = math.max(self.low, math.min(self.high, value))
    if value == self.current then return end
    self.current = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
UIParent = { GetCenter = function() return 800, 450 end }
function methods:ClearAllPoints() self.cx, self.top = nil, nil end
function methods:SetPoint(point, parent, relative, x, y)
    if point == "TOP" and parent == UIParent and relative == "CENTER" then
        local cx, cy = UIParent:GetCenter()
        self.cx, self.top = cx + x, cy + y
    end
end
function methods:GetCenter() return self.cx, self.top - self.height / 2 end
function methods:GetTop() return self.top end

for _, path in ipairs({ "UI/Presets", "Core/Settings", "Core/SwingTimer", "UI/SwingBar", "UI/Options" }) do
    assert(loadfile(path .. ".lua"))("JustSwing", ns)
end
local function fire(event, ...)
    for _, f in ipairs(frames) do
        if f[event] then f.scripts.OnEvent(f, event, ...) end
    end
end
JustSwingDB = nil
assert(loadfile("Core/Core.lua"))("JustSwing", ns)
fire("ADDON_LOADED", "JustSwing")
local anchor = frames[3]
local rows = { frames[4], frames[5], frames[6] }
assert(ns.db.progression == "Fill" and ns.db.preset == "Classic")
assert(not anchor.shown and not anchor.scripts.OnUpdate)
fire("PLAYER_REGEN_DISABLED")
for _, hand in ipairs(ns.hands) do ns.swing(hand, 4, now) end
for _, row in ipairs(rows) do assert(not row.fill.shown and not row.accent.shown) end
now = 11
local created = regions
anchor.scripts.OnUpdate()
assert(regions == created)
for _, row in ipairs(rows) do
    assert(row.fill.shown and row.fill.width == row.span / 4 and row.time.text == "3.0")
end

ns.toggleOptions()
local choices, swatch = {}
for _, f in ipairs(frames) do
    if f.option then choices[f.option] = f end
    if f.kind == "Button" and not f.option and not f.text then swatch = f end
end
choices.Drain:click()
for i, row in ipairs(rows) do
    assert(row.fill.width == row.span * 0.75 and row.time.text == "3.0")
    assert(ns.timers[ns.hands[i]].finish == 14)
end
now = 14
anchor.scripts.OnUpdate()
assert(not anchor.shown and not anchor.scripts.OnUpdate)

fire("PLAYER_REGEN_ENABLED")
assert(not anchor.shown)
ns.preview = true
ns.refreshBars()
assert(rows[3].time.text == "1.4")
missingArt = true
ns.refreshBars()
assert(not rows[1].fill.art and not rows[1].accent.shown)
missingArt = false
ns.refreshBars()
assert(rows[1].fill.art:find("Amber.tga") and rows[1].track.art:find("Walnut.tga"))
assert(#anchor.pieces == 9 and anchor.pieces[1].shown)
local widths = {}
for i, row in ipairs(rows) do widths[i] = row.fill.width end
choices.Fill:click()
for i, row in ipairs(rows) do
    assert(math.abs(row.fill.width + widths[i] - row.span) < 0.00001)
end
assert(not anchor.scripts.OnUpdate)
choices.Minimal:click()
assert(choices.Minimal.line.shown and not choices.Classic.line.shown)
for _, row in ipairs(rows) do
    assert(not row.left.shown and not row.name.shown and not row.time.shown)
    assert(row.accent.art:find("Point.tga"))
end
choices.Dark:click()
assert(rows[1].accent.shown and rows[1].time.shown and rows[1].name.shown)
choices.Modern:click()
assert(rows[1].accent.shown and ns.db.progression == "Fill")
assert(rows[1].accent.art:find("Pulse.tga") and rows[1].fill.art:find("Azure.tga"))

local r, g, b = ns.db.red, ns.db.green, ns.db.blue
ColorPickerFrame = widget()
ColorPickerFrame:Hide()
function ColorPickerFrame:SetupColorPickerAndShow(info) self.info = info end
function ColorPickerFrame:GetColorRGB() return 0.5, 0, 1 end
swatch:click()
ColorPickerFrame.info.swatchFunc()
assert(ns.db.red == 128 and ns.db.green == 0 and ns.db.blue == 255)
ColorPickerFrame.info.cancelFunc()
assert(ns.db.red == r and ns.db.green == g and ns.db.blue == b)
print("JustSwing mock renderer and controls passed.")

local function toggle(title, checked)
    for _, box in ipairs(frames) do
        if box.kind == "CheckButton" and box.caption.text == title then
            box:SetChecked(checked)
            box:click()
            return
        end
    end
    error("Missing checkbox " .. title)
end
local function expectIdle(off, ranged)
    assert(anchor.shown and not anchor.scripts.OnUpdate)
    assert(rows[1].shown and rows[2].shown == off and rows[3].shown == ranged)
    for _, row in ipairs(rows) do
        if row.shown then
            assert(not row.time.shown and not row.fill.shown and not row.accent.shown)
        end
    end
end
choices.Classic:click()
toggle("Preview", false)
assert(not anchor.shown)
toggle("Hide outside combat", false)
expectIdle(false, false)
local gear = { [17] = "INVTYPE_SHIELD", [18] = "INVTYPE_RELIC" }
function GetInventoryItemID(_, slot) return gear[slot] end
C_Item = { GetItemInfoInstant = function(id) return 1, nil, nil, id end }
fire("PLAYER_EQUIPMENT_CHANGED", 17)
expectIdle(false, false)
gear[17], gear[18] = "INVTYPE_WEAPON", "INVTYPE_RANGEDRIGHT"
fire("PLAYER_EQUIPMENT_CHANGED", 18)
expectIdle(true, true)
toggle("Off-hand", false)
expectIdle(false, true)
toggle("Ranged", false)
expectIdle(false, false)
toggle("Off-hand", true)
toggle("Ranged", true)
toggle("Hide outside combat", true)
assert(not anchor.shown and not anchor.scripts.OnUpdate)
toggle("Preview", true)
assert(anchor.shown and rows[1].time.shown and rows[1].fill.shown and not anchor.scripts.OnUpdate)
toggle("Hide outside combat", false)
assert(rows[1].time.shown)
fire("PLAYER_REGEN_DISABLED")
assert(not anchor.shown)
fire("PLAYER_SWING", 3, 0)
assert(anchor.scripts.OnUpdate and rows[1].time.shown and not rows[2].shown)
fire("PLAYER_REGEN_ENABLED")
assert(rows[2].shown and rows[1].fill.shown and not anchor.scripts.OnUpdate)
toggle("Preview", false)
expectIdle(true, true)
assert(ns.timers.main.finish == now + 3)
toggle("Hide outside combat", true)
assert(not anchor.shown)
toggle("Hide outside combat", false)
expectIdle(true, true)
fire("PLAYER_REGEN_DISABLED")
assert(anchor.scripts.OnUpdate)
now = now + 3
anchor.scripts.OnUpdate()
assert(not anchor.shown and not anchor.scripts.OnUpdate)
fire("PLAYER_REGEN_ENABLED")
expectIdle(true, true)
fire("PLAYER_ENTERING_WORLD")
expectIdle(true, true)
fire("PLAYER_REGEN_DISABLED")
fire("PLAYER_SWING", 2, 1)
assert(rows[2].shown and not rows[1].shown and anchor.scripts.OnUpdate)
fire("PLAYER_REGEN_ENABLED")
expectIdle(true, true)
now = now + 5
expectIdle(true, true)
toggle("Hide outside combat", true)
fire("PLAYER_REGEN_DISABLED")
fire("PLAYER_SWING", 2, 2)
assert(rows[3].shown and anchor.scripts.OnUpdate)
fire("PLAYER_REGEN_ENABLED")
assert(not anchor.shown and not anchor.scripts.OnUpdate)
print("JustSwing idle visibility and combat transitions passed.")

toggle("Preview", true)
assert(table.concat(ns.styles, ",") == "Classic,Modern,Minimal,Dark,Silver,Iron")
for _, width in ipairs({ 80, 170, 220, 500 }) do
    for _, height in ipairs({ 3, 16, 40 }) do
        for _, name in ipairs(ns.styles) do
            choices[name]:click()
            assert(ns.db.preset == name)
            for _, other in ipairs(ns.styles) do assert(choices[other].line.shown == (other == name)) end
            local style = ns.presets[name]
            ns.db.width, ns.db.height = width, height
            for count = 1, 3 do
                ns.db.off, ns.db.ranged = count >= 2, count == 3
                ns.refreshBars()
                assert(anchor.width == width and not anchor.scripts.OnUpdate)
                local h = math.max(height, style.labels and 13 or 0)
                assert(anchor.height == h * count + (count - 1) * style.gap + 2 * (style.padding or 0))
                for _, piece in ipairs(anchor.pieces) do
                    assert(piece.shown == (style.frame ~= nil))
                    if piece.shown then assert(piece.art:find(style.frame .. ".tga", 1, true)) end
                end
                if style.frame then
                    local pieces = anchor.pieces
                    assert(pieces[1].width + pieces[2].width + pieces[3].width == width)
                    assert(pieces[1].height + pieces[4].height + pieces[7].height == anchor.height)
                end
                for i, row in ipairs(rows) do
                    assert(row.shown == (i <= count))
                    if row.shown then
                        assert(row.span > 0 and row.fill.width <= row.span)
                        assert(row.width == width - 2 * (style.sidePadding or style.padding or 0))
                        if style.surface then
                            assert(row.fill.art:find(style.surface .. ".tga", 1, true))
                            assert(row.track.art:find(style.track .. ".tga", 1, true))
                        else
                            assert(not row.fill.art and not row.track.art)
                        end
                        assert(row.left.shown == (style.cap ~= nil) and row.right.shown == row.left.shown)
                        assert(row.accent.art:find(style.edge .. ".tga"))
                        assert(row.track.uv[1] == (style.cap and 0.1875 or 0))
                    end
                end
            end
        end
    end
end
print("JustSwing layout and style transitions passed.")

for _, name in ipairs({ "Silver", "Iron" }) do
    choices[name]:click()
    toggle("Preview", true)
    toggle("Hide outside combat", false)
    toggle("Remaining time", false)
    toggle("Weapon labels", false)
    ns.db.x, ns.db.y, ns.db.width, ns.db.height, ns.db.opacity = 31, -213, 170, 15, 63
    swatch:click()
    ColorPickerFrame.info.swatchFunc()
    choices.Drain:click()
    ns.loadSettings(JustSwingDB)
    ns.refreshBars()
    assert(ns.db.preset == name and ns.db.progression == "Drain")
    assert(ns.db.x == 31 and ns.db.y == -213 and ns.db.width == 170 and ns.db.height == 15)
    assert(anchor.alpha == 0.63 and not rows[1].name.shown and not rows[1].time.shown)
    assert(rows[1].fill.r == 128 / 255 and rows[1].fill.g == 0 and rows[1].fill.b == 1)
    toggle("Weapon labels", true)
    toggle("Remaining time", true)
    toggle("Preview", false)
    expectIdle(true, true)
    fire("PLAYER_REGEN_DISABLED")
    for hand = 0, 2 do fire("PLAYER_SWING", 4, hand) end
    local before = regions
    now = now + 1
    anchor.scripts.OnUpdate()
    for _, row in ipairs(rows) do
        assert(row.fill.width == row.span * 0.75 and row.time.text == "3.0")
    end
    choices.Fill:click()
    for _, row in ipairs(rows) do
        assert(row.fill.width == row.span * 0.25 and row.name.shown and row.time.shown)
    end
    assert(regions == before)
    fire("PLAYER_REGEN_ENABLED")
    expectIdle(true, true)
end
print("JustSwing Silver and Iron customization, persistence and combat passed.")

local sliders, buttons = {}, {}
for _, f in ipairs(frames) do
    if f.kind == "Slider" then sliders[f.high] = f end
    if f.kind == "Button" and f.text then buttons[f.text] = f end
end
toggle("Preview", true)
toggle("Hide outside combat", true)
sliders[500]:SetValue(183)
sliders[40]:SetValue(21)
sliders[100]:SetValue(71)
assert(anchor.width == 183 and rows[1].height == 21 and anchor.alpha == 0.71)
assert(not anchor.mouse)
anchor.scripts.OnDragStart(anchor)
assert(not anchor.moving)
toggle("Lock position", false)
assert(anchor.mouse)
anchor.scripts.OnDragStart(anchor)
assert(anchor.moving)
anchor.cx, anchor.top = 742, 603
anchor.scripts.OnDragStop(anchor)
assert(not anchor.moving and JustSwingDB.x == -58 and JustSwingDB.y == 153)
toggle("Lock position", true)
assert(not anchor.mouse)
buttons.Close:click()
assert(not ns.preview and not anchor.shown)
ns.loadSettings(JustSwingDB)
anchor:ClearAllPoints()
ns.resetPosition()
ns.toggleOptions()
assert(anchor.cx == 742 and anchor.top == 603 and not anchor.shown)
toggle("Preview", true)
buttons["Reset to defaults"]:click()
assert(anchor.cx == 800 and anchor.top == 310 and not anchor.mouse)
assert(anchor.width == 220 and rows[1].height == 16 and anchor.alpha == 1)
assert(sliders[500].current == 220 and sliders[40].current == 16 and sliders[100].current == 100)
assert(choices.Classic.line.shown and choices.Fill.line.shown and ns.db.hideOutside)
assert(rows[1].name.shown and rows[1].time.shown and rows[2].shown and rows[3].shown)
toggle("Preview", false)
print("JustSwing drag, lock, sliders, close and reset passed.")

fire("PLAYER_ENTERING_WORLD")
fire("PLAYER_REGEN_DISABLED")
now = 10
fire("PLAYER_SWING", 2.4, 0)
local finish = ns.timers.main.finish
for _, sample in ipairs({
    { 11.19999999, "1.3" }, { 11.2, "1.2" }, { 11.20000001, "1.2" },
    { finish - 2e-15, "0.1" },
}) do
    now = sample[1]
    anchor.scripts.OnUpdate()
    assert(rows[1].time.text == sample[2], rows[1].time.text)
    assert(ns.timers.main.finish == finish and ns.timers.main.duration == 2.4)
    assert(rows[1].fill.width == rows[1].span * (1 - (finish - now) / 2.4))
end
now = finish
anchor.scripts.OnUpdate()
assert(not anchor.shown and not anchor.scripts.OnUpdate)
fire("PLAYER_REGEN_ENABLED")
print("JustSwing countdown boundaries and expiration passed.")

local registered
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        assert(name == "JustSwing")
        return { canvas = frame }
    end,
    RegisterAddOnCategory = function(category) registered = category end,
}
SettingsPanel = widget()
function HideUIPanel(frame) frame:Hide() end
fire("PLAYER_LOGIN")
assert(registered.canvas == frames[1])
local launcher = frames[#frames]
assert(launcher.text == "Open JustSwing Settings")
local panel = frames[7]
ns.toggleOptions()
assert(not panel.shown)
launcher:click()
assert(not SettingsPanel.shown and panel.shown)
SettingsPanel:Show()
launcher:click()
assert(not SettingsPanel.shown and panel.shown)
SlashCmdList.JUSTSWING("")
assert(not panel.shown)
print("JustSwing native Settings launcher passed.")

-- Fresh addon instances ensure a failed startup cannot reuse earlier commands.
local function boot(event, mode)
    frames, attempts, failures = {}, {}, { [event] = mode }
    SlashCmdList, JustSwingDB, SLASH_JUSTSWING2 = {}, nil, nil
    local instance = {}
    for _, path in ipairs({ "UI/Presets", "Core/Settings", "Core/SwingTimer",
        "UI/SwingBar", "UI/Options", "Core/Core" }) do
        assert(loadfile(path .. ".lua"))("JustSwing", instance)
    end
    fire("ADDON_LOADED", "JustSwing")
    assert(attempts[event] == 1 and SLASH_JUSTSWING2 == "/js")
    SlashCmdList.JUSTSWING("")
    toggle("Preview", true)
    assert(instance.preview)
    return instance
end

local output, originalPrint = {}, print
local secret = setmetatable({}, { __tostring = function() error("formatted secret") end })
function issecretvalue(value) return value == secret end
function GetBuildInfo() return "1.60.1", "71619", "test", 16001 end
function print(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    output[#output + 1] = table.concat(parts, " ")
end
local function logged(message)
    return table.concat(output, "\n"):find(message, 1, true)
end
for _, mode in ipairs({ "throw", "reject" }) do
    output = {}
    local instance = boot("PLAYER_EQUIPMENT_CHANGED", mode)
    fire("PLAYER_REGEN_DISABLED")
    fire("PLAYER_SWING", 2, 0)
    assert(instance.timers.main.finish == now + 2 and #output == 0)
    SlashCmdList.JUSTSWING("debug")
    assert(logged("debug on") and logged("Unavailable PLAYER_EQUIPMENT_CHANGED"))
    fire("PLAYER_SWING", 3, 0)
    assert(logged("PLAYER_SWING main 3 started"))
    fire("PLAYER_SWING", secret, 0)
    fire("PLAYER_SWING", 9, secret)
    assert(logged("restricted payload") and instance.timers.main.finish == now + 3)
    SlashCmdList.JUSTSWING("debug")
    assert(logged("debug off"))
    output = {}
    fire("PLAYER_SWING", 4, 0)
    assert(#output == 0 and instance.timers.main.finish == now + 4)

    instance = boot("PLAYER_SWING", mode)
    assert(logged("JustSwing requires PLAYER_SWING"))
    SlashCmdList.JUSTSWING("debug")
    assert(logged("Unavailable PLAYER_SWING"))
    fire("PLAYER_SWING", 2, 0)
    assert(not instance.timers.main.finish)
end
print = originalPrint
print("JustSwing optional and primary registration failures and debug diagnostics passed.")
