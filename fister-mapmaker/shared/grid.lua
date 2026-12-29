-- The grid of camera spots for an area. Pure maths, tested outside the game.
GRID = {}

-- ground size one photo covers (metres): vertical FOV, height above ground, screen aspect
function GRID.footprint(alt, fov, aspect)
    local h = 2.0 * alt * math.tan(math.rad(fov) / 2.0)
    return h * aspect, h
end

-- rows of spots, north (top) to south, west to east; each spot { r, c, x, y }
-- w, h = metres one photo covers on the ground (measured in game); maxAspect caps the used width (ultrawide)
function GRID.spots(area, w, h, useFraction, maxAspect)
    local stepY = h * useFraction
    local stepX = math.min(w, h * (maxAspect or 16 / 9)) * useFraction
    local cols = math.ceil((area.maxX - area.minX) / stepX) + 1
    local rows = math.ceil((area.maxY - area.minY) / stepY) + 1
    local out = {}
    for r = 1, rows do
        local y = area.maxY - (r - 1) * stepY
        for c = 1, cols do
            local x = area.minX + (c - 1) * stepX
            out[#out + 1] = { r = r, c = c, x = x, y = y }
        end
    end
    return out, { rows = rows, cols = cols, stepX = stepX, stepY = stepY, w = w, h = h }
end

function GRID.key(s) return ('r%03d_c%03d'):format(s.r, s.c) end
