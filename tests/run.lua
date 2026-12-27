-- Run from the addon directory with Lua 5.1+.
unpack = unpack or table.unpack
local ns = {}
local function loadModule(path)
    assert(loadfile(path))("JustSwing", ns)
end
loadModule("UI/Presets.lua")
loadModule("Core/Settings.lua")
loadModule("Core/SwingTimer.lua")
assert(loadfile("UI/SwingBar.lua"))
assert(loadfile("UI/Options.lua"))

local function near(actual, expected)
    assert(math.abs(actual - expected) < 0.000001, tostring(actual) .. " expected " .. expected)
end

local notifications = 0
ns.onTimerChanged = function() notifications = notifications + 1 end
local main, off, ranged = ns.timers.main, ns.timers.off, ns.timers.ranged
near(ns.remaining(main, 0), 0)
assert(ns.swing("main", 2.4, 10))
assert(ns.swing("off", 1.5, 10.1))
assert(ns.swing("ranged", 3, 10.2))
near(ns.remaining(main, 9), 2.4)
near(ns.remaining(main, 11.2), 1.2)
near(ns.remaining(off, 11.2), 0.4)
near(ns.remaining(ranged, 11.2), 2)
for _, bad in ipairs({ 0, -1, 0/0, math.huge, "2", false }) do
    assert(not ns.swing("main", bad, 11))
    ns.rescale("main", bad, 11)
end
assert(not ns.swing("unknown", 1, 11))
assert(not ns.swing(nil, nil, 11))
assert(notifications == 3)
ns.rescale("main", 1.2, 11.2)
near(main.finish, 11.8)
ns.rescale("main", 2.4, 11.5)
near(main.finish, 12.1)
near(off.finish, 11.6)
ns.rescale("off", 3, 12)
near(ns.remaining(off, 12), 0)
assert(notifications == 5)
ns.swing("main", 2, 12)
near(main.finish, 14)
ns.clearAll()
assert(not main.finish and not off.finish and not ranged.finish)

ns.loadSettings({ preset = "Minimal", opacity = 300, width = 0, locked = false, red = -1 })
assert(ns.db.height == 3 and ns.db.opacity == 100 and ns.db.width == 80)
assert(not ns.db.locked and ns.db.red == 0)
assert(not ns.db.showTime and not ns.db.showLabels)
ns.loadSettings({ schema = 2, preset = "Minimal", height = 4, hideOutside = false, red = 123 })
assert(ns.db.height == 4 and not ns.db.hideOutside and ns.db.red == 123)
ns.loadSettings({ schema = 1, preset = "Minimal", showTime = true, width = 283,
    red = 45, green = 75, blue = 99, x = 81, y = -71, locked = false })
assert(ns.db.schema == 2 and ns.db.progression == "Drain")
assert(ns.db.showTime and not ns.db.showLabels and ns.db.width == 283)
assert(ns.db.red == 45 and ns.db.green == 75 and ns.db.blue == 99)
assert(ns.db.x == 81 and ns.db.y == -71 and not ns.db.locked)
ns.db.showLabels = true
ns.loadSettings(JustSwingDB)
assert(ns.db.showLabels and ns.db.progression == "Drain")
ns.loadSettings({ progression = "unknown" })
assert(ns.db.progression == "Fill")
ns.loadSettings({ preset = "missing", height = "12", x = 0/0 })
assert(ns.db.preset == "Classic" and ns.db.height == 16 and ns.db.x == 0)

-- Exercise dispatch without simulating any actual combat mechanics or rendering.
local frame, now = {}, 100
function frame:RegisterEvent(event) self[event] = true end
function frame:UnregisterEvent(event) self[event] = nil end
function frame:SetScript(key, fn) self[key] = fn end
function CreateFrame() return frame end
function GetTime() return now end
function InCombatLockdown() return false end
function issecretvalue(value) return value == "secret" end
function UnitAttackSpeed() return 1, "secret" end
function UnitRangedDamage() return 2 end
SlashCmdList = {}
ns.createBars = function() end
ns.refreshBars = function() end
loadModule("Core/Core.lua")
frame:OnEvent("ADDON_LOADED", "Other")
assert(not frame.PLAYER_SWING)
frame:OnEvent("ADDON_LOADED", "JustSwing")
assert(frame.PLAYER_SWING and not frame.ADDON_LOADED)
frame:OnEvent("PLAYER_SWING", 2, 0)
frame:OnEvent("PLAYER_SWING", 3, 1)
frame:OnEvent("PLAYER_SWING", 4, 2)
frame:OnEvent("PLAYER_REGEN_DISABLED")
assert(ns.combat)
now = 101
frame:OnEvent("PLAYER_SWING", 9, 3)
frame:OnEvent("PLAYER_SWING", "secret", 0)
frame:OnEvent("PLAYER_SWING", 9, "secret")
frame:OnEvent("UNIT_ATTACK_SPEED", "target")
frame:OnEvent("PLAYER_EQUIPMENT_CHANGED", 1)
near(main.finish, 102)
frame:OnEvent("UNIT_ATTACK_SPEED", "player")
near(main.finish, 101.5)
near(off.finish, 103)
frame:OnEvent("UNIT_RANGEDDAMAGE", "player")
near(ranged.finish, 102.5)
frame:OnEvent("PLAYER_EQUIPMENT_CHANGED", 17)
assert(not main.finish and not off.finish and ranged.finish)
frame:OnEvent("PLAYER_EQUIPMENT_CHANGED", 18)
assert(not ranged.finish)
frame:OnEvent("PLAYER_REGEN_ENABLED")
assert(not ns.combat)
frame:OnEvent("PLAYER_SWING", 2, 0)
frame:OnEvent("PLAYER_DEAD")
assert(not main.finish)
print("JustSwing timing, settings and simulated event tests passed.")
dofile("tests/ui.lua")
