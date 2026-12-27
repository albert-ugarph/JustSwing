local _, ns = ...

ns.styles = { "Classic", "Modern", "Minimal", "Dark", "Silver", "Iron" }
ns.presets = {
    Classic = {
        height = 16, labels = true, time = true, fill = { 0.98, 0.69, 0.23 },
        frame = "Crown", padding = 6, gap = 2,
        track = "Walnut", surface = "Amber", background = { 0.20, 0.11, 0.06 },
        text = { 1, 0.95, 0.79 }, edge = "Flare", edgeWidth = 6,
    },
    Modern = {
        height = 14, labels = true, time = true, fill = { 0.20, 0.65, 1 },
        track = "Glass", cap = 6, ends = 3, inset = 1, gap = 4,
        surface = "Azure", background = { 0.05, 0.11, 0.17 },
        edge = "Pulse", edgeWidth = 4, edgeOffset = -2,
    },
    Minimal = {
        height = 3, labels = false, time = false, fill = { 0.94, 0.94, 0.92 },
        background = { 0.13, 0.14, 0.15 }, gap = 3,
        edge = "Point", edgeWidth = 2, overhang = 1,
    },
    Dark = {
        height = 18, labels = true, time = true, fill = { 0.76, 0.81, 0.86 },
        track = "Housing", cap = 12, ends = 10, inset = 3, gap = 2,
        surface = "Steel", background = { 0.06, 0.065, 0.075 },
        edge = "Cut", edgeWidth = 2,
    },
    Silver = {
        height = 16, labels = true, time = true, fill = { 0.42, 0.77, 1 },
        frame = "Argent", cornerWidth = 16, sidePadding = 12, padding = 6, gap = 2,
        track = "Frost", surface = "Sapphire", background = { 0.06, 0.10, 0.16 },
        text = { 0.95, 0.98, 1 }, edge = "Gleam", edgeWidth = 6,
    },
    Iron = {
        height = 18, labels = true, time = true, fill = { 0.85, 0.14, 0.19 },
        frame = "Bastion", cornerWidth = 16, sidePadding = 12, padding = 7, gap = 2,
        track = "Cinder", surface = "Crimson", background = { 0.12, 0.08, 0.06 },
        text = { 1, 0.97, 0.91 }, edge = "Ember", edgeWidth = 6,
    },
}
