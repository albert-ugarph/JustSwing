local addon, ns = ...
local frame = CreateFrame("Frame")
local debugEnabled = false
local swingTypes = Enum and Enum.PlayerSwingType or {}
local hands = {
    [swingTypes.MainHand or 0] = "main",
    [swingTypes.OffHand or 1] = "off",
    [swingTypes.Ranged or 2] = "ranged",
}

local function restricted(value)
    return issecretvalue and issecretvalue(value)
end

local function log(...)
    if debugEnabled then
        print("|cffe7b958JustSwing|r", string.format("%.3f", GetTime()), ...)
    end
end

local function updateSpeed(hand, speed, now)
    if restricted(speed) then
        log(hand, "speed restricted")
        return
    end
    if debugEnabled then log(hand, "speed", tostring(speed)) end
    ns.rescale(hand, speed, now)
end

local function speedChanged(event)
    local now = GetTime()
    if event == "UNIT_ATTACK_SPEED" and UnitAttackSpeed then
        local ok, main, off, ranged = pcall(UnitAttackSpeed, "player")
        if ok then
            updateSpeed("main", main, now)
            updateSpeed("off", off, now)
            updateSpeed("ranged", ranged, now)
        else
            log("UnitAttackSpeed unavailable")
        end
    elseif event == "UNIT_RANGEDDAMAGE" and UnitRangedDamage then
        local ok, ranged = pcall(UnitRangedDamage, "player")
        if ok then updateSpeed("ranged", ranged, now) else log("UnitRangedDamage unavailable") end
    end
end

local function onEvent(_, event, first, second)
    if event == "PLAYER_SWING" then
        if restricted(first) or restricted(second) then
            log(event, "restricted payload")
            return
        end
        local hand = hands[second]
        local accepted = ns.swing(hand, first, GetTime())
        if debugEnabled then
            log(event, hand or tostring(second), tostring(first), accepted and "started" or "ignored")
        end
    elseif event == "UNIT_ATTACK_SPEED" or event == "UNIT_RANGEDDAMAGE" then
        if not restricted(first) and first == "player" then speedChanged(event) end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        if restricted(first) then return end
        if first == 16 or first == 17 then
            log(event, first, "clearing melee")
            ns.clear("main")
            ns.clear("off")
        elseif first == 18 then
            log(event, first, "clearing ranged")
            ns.clear("ranged")
        end
        -- An idle swap may have no timer to clear. Reuse this guarded subscription.
        if not ns.combat and not ns.preview and not ns.db.hideOutside then ns.refreshBars() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.combat = InCombatLockdown() and true or false
        ns.clearAll()
        ns.refreshBars()
    elseif event == "PLAYER_DEAD" then
        log(event)
        ns.clearAll()
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        log(event)
        ns.combat = event == "PLAYER_REGEN_DISABLED"
        ns.refreshBars()
    end
end

local events = {
    "PLAYER_SWING", "UNIT_ATTACK_SPEED", "UNIT_RANGEDDAMAGE",
    "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
}
local unavailable = {}

local function command(message)
    local arg = message:lower():match("^%s*(.-)%s*$")
    if arg == "debug" then
        debugEnabled = not debugEnabled
        print("JustSwing debug " .. (debugEnabled and "on" or "off"))
        if debugEnabled then
            log("client", GetBuildInfo())
            for _, event in ipairs(unavailable) do log("Unavailable", event) end
        end
    else
        ns.toggleOptions()
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
    if name ~= addon then return end
    self:UnregisterEvent("ADDON_LOADED")
    ns.loadSettings(JustSwingDB)
    ns.combat = InCombatLockdown() and true or false
    ns.createBars()
    self:SetScript("OnEvent", onEvent)
    for _, event in ipairs(events) do
        local ok, result = pcall(self.RegisterEvent, self, event)
        if not ok or result == false then
            unavailable[#unavailable + 1] = event
            if event == "PLAYER_SWING" then
                print("JustSwing requires PLAYER_SWING. Only preview is available on this client.")
            end
        end
    end
    SLASH_JUSTSWING1, SLASH_JUSTSWING2 = "/justswing", "/js"
    SlashCmdList.JUSTSWING = command
end)
