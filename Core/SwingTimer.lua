local _, ns = ...

ns.hands = { "main", "off", "ranged" }
local timers = { main = {}, off = {}, ranged = {} }
ns.timers = timers

local function valid(seconds)
    return type(seconds) == "number" and seconds > 0 and seconds < math.huge
end

function ns.remaining(timer, now)
    if not timer.finish then return 0 end
    return math.max(0, math.min(timer.duration, timer.finish - now))
end

-- A single subscriber receives changes. Expired deadlines stay inert until replaced.
local function set(hand, duration, finish)
    local timer = timers[hand]
    timer.duration, timer.finish = duration, finish
    if ns.onTimerChanged then ns.onTimerChanged(hand) end
end

function ns.swing(hand, duration, now)
    if not timers[hand] or not valid(duration) then return false end
    set(hand, duration, now + duration)
    return true
end

function ns.rescale(hand, duration, now)
    local timer = timers[hand]
    if not timer or not valid(duration) or timer.duration == duration then return end
    local left = ns.remaining(timer, now)
    if left > 0 then
        set(hand, duration, now + duration * (left / timer.duration))
    end
end

function ns.clear(hand)
    if timers[hand].finish then set(hand, nil, nil) end
end

function ns.clearAll()
    for _, hand in ipairs(ns.hands) do ns.clear(hand) end
end
