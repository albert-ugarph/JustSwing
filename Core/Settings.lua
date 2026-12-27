local _, ns = ...

local defaults = {
    schema = 2, preset = "Classic", width = 220, height = 16,
    progression = "Fill", showLabels = true,
    opacity = 100, showTime = true, off = true, ranged = true,
    hideOutside = true, locked = true, x = 0, y = -140,
}

ns.limits = {
    width = { 80, 500 }, height = { 3, 40 }, opacity = { 10, 100 },
    x = { -10000, 10000 }, y = { -10000, 10000 },
    red = { 0, 255 }, green = { 0, 255 }, blue = { 0, 255 },
}

function ns.setColor(db, r, g, b)
    db.red, db.green, db.blue = r, g, b
    for _, key in ipairs({ "red", "green", "blue" }) do
        db[key] = math.max(0, math.min(255, math.floor(db[key] * 255 + 0.5)))
    end
end

function ns.applyPreset(db, name)
    local style = ns.presets[name]
    db.preset, db.height = name, style.height
    db.showLabels, db.showTime = style.labels, style.time
    ns.setColor(db, unpack(style.fill))
end

function ns.loadSettings(saved)
    if type(saved) ~= "table" then saved = {} end
    local db = {}
    for key, value in pairs(defaults) do db[key] = value end
    ns.applyPreset(db, ns.presets[saved.preset] and saved.preset or defaults.preset)
    -- Keep the original direction on upgrade. Reset and fresh installs use Fill.
    if saved.progression == "Drain" or (saved.schema == 1 and saved.progression == nil) then
        db.progression = "Drain"
    end
    for key, default in pairs(db) do
        local value = saved[key]
        local limits = ns.limits[key]
        if limits and type(value) == "number" and value == value then
            db[key] = math.max(limits[1], math.min(limits[2], math.floor(value + 0.5)))
        elseif type(default) == "boolean" and type(value) == "boolean" then
            db[key] = value
        end
    end
    JustSwingDB, ns.db = db, db
end
