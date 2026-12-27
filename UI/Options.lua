local addon, ns = ...
local panel
local controls = {}
local syncing = false

local function paintSwatch()
    local db = ns.db
    panel.swatch:SetColorTexture(db.red / 255, db.green / 255, db.blue / 255)
end

local function pickColor()
    local picker = ColorPickerFrame
    if not (picker and picker.SetupColorPickerAndShow and picker.GetColorRGB) then
        print("JustSwing could not find the native color picker.")
        return
    end
    if picker:IsShown() then return end
    local db = ns.db
    local r, g, b = db.red / 255, db.green / 255, db.blue / 255
    local function apply(red, green, blue)
        if db ~= ns.db then return end
        ns.setColor(db, red, green, blue)
        paintSwatch()
        ns.refreshBars()
    end
    picker:SetupColorPickerAndShow({
        r = r, g = g, b = b, hasOpacity = false,
        swatchFunc = function() apply(picker:GetColorRGB()) end,
        cancelFunc = function() apply(r, g, b) end,
    })
end

local function sync()
    syncing = true
    for key, control in pairs(controls) do
        if key == "preview" then
            control:SetChecked(ns.preview)
        elseif ns.limits[key] then
            control:SetValue(ns.db[key])
            control.value:SetText(ns.db[key])
        else
            control:SetChecked(ns.db[key])
        end
    end
    for _, choice in ipairs(panel.choices) do
        local selected = ns.db[choice.key] == choice.option
        choice.line:SetShown(selected)
        if selected then
            choice.bg:SetColorTexture(0.30, 0.23, 0.12)
            choice.caption:SetTextColor(1, 0.84, 0.46)
        else
            choice.bg:SetColorTexture(0.11, 0.13, 0.17)
            choice.caption:SetTextColor(0.83, 0.86, 0.91)
        end
    end
    paintSwatch()
    syncing = false
    ns.refreshBars()
end

local function text(parent, title, x, y, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    label:SetPoint("TOPLEFT", x, -y)
    label:SetText(title)
    return label
end

local function button(title, x, y, width, click)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetText(title)
    b:SetScript("OnClick", click)
    return b
end

local function slider(key, title, y)
    text(panel, title, 20, y)
    local s = CreateFrame("Slider", nil, panel)
    s:SetPoint("TOPLEFT", 112, -y)
    s:SetSize(200, 14)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(unpack(ns.limits[key]))
    s:SetValueStep(1)
    s:SetObeyStepOnDrag(true)
    local line = s:CreateTexture(nil, "BACKGROUND")
    line:SetPoint("LEFT")
    line:SetSize(200, 4)
    line:SetColorTexture(0.26, 0.30, 0.36)
    local thumb = s:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(9, 14)
    thumb:SetColorTexture(0.90, 0.74, 0.40)
    s:SetThumbTexture(thumb)
    s.value = text(panel, "", 327, y)
    s.value:SetWidth(37)
    s.value:SetJustifyH("RIGHT")
    s:SetScript("OnValueChanged", function(_, value)
        if syncing then return end
        ns.db[key] = math.floor(value + 0.5)
        s.value:SetText(ns.db[key])
        ns.refreshBars()
    end)
    controls[key] = s
end

local function toggle(key, title, x, y)
    local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    box:SetSize(26, 26)
    box:SetPoint("TOPLEFT", x, -y)
    text(box, title, 28, 6)
    box:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if key == "preview" then
            ns.preview = checked
        else
            ns.db[key] = checked
        end
        ns.refreshBars()
    end)
    controls[key] = box
end

local function choice(key, option, x, y, width)
    local b = CreateFrame("Button", nil, panel)
    b:SetSize(width, 28)
    b:SetPoint("TOPLEFT", x, -y)
    b.key, b.option = key, option
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetPoint("BOTTOM")
    b.line:SetSize(width, 2)
    b.line:SetColorTexture(0.94, 0.72, 0.31)
    b.caption = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.caption:SetPoint("CENTER")
    b.caption:SetText(option)
    b:SetScript("OnEnter", function() b.bg:SetAlpha(0.65) end)
    b:SetScript("OnLeave", function() b.bg:SetAlpha(1) end)
    b:SetScript("OnClick", function()
        if key == "preset" then
            ns.applyPreset(ns.db, option)
        else
            ns.db[key] = option
        end
        sync()
    end)
    table.insert(panel.choices, b)
end

local function section(title, y)
    text(panel, title, 20, y, "GameFontNormalSmall")
    local rule = panel:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", 112, -y - 5)
    rule:SetSize(252, 1)
    rule:SetColorTexture(0.22, 0.24, 0.28)
end

local function createPanel()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:SetSize(384, 488)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 130)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.045, 0.055, 0.075, 0.98)
    text(panel, "JustSwing", 20, 16, "GameFontNormalLarge")
    toggle("preview", "Preview", 190, 12)
    button("Close", 292, 12, 72, function() panel:Hide() end)
    section("PRESET", 54)
    panel.choices = {}
    for i, name in ipairs(ns.styles) do
        local column, row = (i - 1) % 3, math.floor((i - 1) / 3)
        choice("preset", name, 20 + column * 117, 74 + row * 32, 110)
    end
    text(panel, "Progression", 20, 155)
    choice("progression", "Fill", 112, 148, 72)
    choice("progression", "Drain", 188, 148, 72)
    text(panel, "Color", 276, 155)
    local swatch = CreateFrame("Button", nil, panel)
    swatch:SetPoint("TOPRIGHT", -20, -150)
    swatch:SetSize(40, 24)
    local rim = swatch:CreateTexture(nil, "BACKGROUND")
    rim:SetAllPoints()
    rim:SetColorTexture(0.65, 0.67, 0.70)
    panel.swatch = swatch:CreateTexture(nil, "ARTWORK")
    panel.swatch:SetPoint("TOPLEFT", 2, -2)
    panel.swatch:SetPoint("BOTTOMRIGHT", -2, 2)
    swatch:SetScript("OnClick", pickColor)
    section("BAR SIZE", 195)
    slider("width", "Width", 218)
    slider("height", "Height", 246)
    slider("opacity", "Opacity %", 274)
    section("DISPLAY", 309)
    toggle("showTime", "Remaining time", 16, 329)
    toggle("showLabels", "Weapon labels", 190, 329)
    toggle("off", "Off-hand", 16, 357)
    toggle("ranged", "Ranged", 190, 357)
    toggle("locked", "Lock position", 16, 385)
    toggle("hideOutside", "Hide outside combat", 190, 385)
    text(panel, "Unlock and drag the preview outside combat.", 20, 418, "GameFontHighlightSmall")
    button("Reset to defaults", 20, 446, 153, function()
        ns.loadSettings()
        ns.resetPosition()
        sync()
    end)
    panel:SetScript("OnHide", function()
        ns.preview = false
        ns.refreshBars()
    end)
end

local function showOptions()
    if not panel then createPanel() end
    sync()
    panel:Show()
end

function ns.toggleOptions()
    if panel and panel:IsShown() then
        panel:Hide()
    else
        showOptions()
    end
end

local function openFromSettings()
    if SettingsPanel and SettingsPanel:IsShown() then
        if InCombatLockdown() then
            print("JustSwing: Close the game settings and use /js during combat.")
            return
        end
        if SettingsPanel.HasUnappliedSettings and SettingsPanel:HasUnappliedSettings() then
            print("JustSwing: Apply or undo pending game settings first.")
            return
        end
        HideUIPanel(SettingsPanel)
    end
    showOptions()
end

-- Register once after the game has initialized its Settings categories.
local entry = CreateFrame("Frame")
entry:Hide()
entry:RegisterEvent("PLAYER_LOGIN")
entry:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory
        and HideUIPanel) then return end
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addon, "Version")
    text(self, addon .. "  |cffc3b598v" .. (version or "0.5.1") .. "|r", 20, 20, "GameFontNormalLarge")
    text(self, "Track your main-hand, off-hand and ranged swings.", 20, 56)
    local open = CreateFrame("Button", nil, self, "UIPanelButtonTemplate")
    open:SetSize(216, 28)
    open:SetPoint("TOPLEFT", 20, -94)
    open:SetText("Open JustSwing Settings")
    open:SetScript("OnClick", openFromSettings)
    text(self, "You can also type |cffffd26a/js|r in chat.", 20, 138, "GameFontHighlightSmall")
    local category = Settings.RegisterCanvasLayoutCategory(self, addon)
    Settings.RegisterAddOnCategory(category)
end)
