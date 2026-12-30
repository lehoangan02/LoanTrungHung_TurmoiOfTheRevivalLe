-- Shared by the thanglongroom tests. "Catchable" is asked of the real rings here, not of Room.lua.
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Ring = require("Game.Levels.ThangLong.Ring")
local Jump = require("Game.Levels.ThangLong.Jump")

local function far(x1, y1, x2, y2) return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) end

local function open(ux, uy, seed)
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    love.math.setRandomSeed(seed or 1)
    level.safeFor = 1e6
    if ux then level:startAt(ux, uy) end
    level.shots = {}
    return level
end

-- Rings are built round a lattice of middles, each once for each state of the obstacles
local LATTICE = 3
local rings, known = {}, {}

local function stateOf(level)
    local state = tostring(#level.breakables) .. (level.shut and "s" or "")
    for number in ipairs(Map.sections) do state = state .. (level.barred[number] and "1" or "0") end
    return state
end

-- The path round (cx, cy) as { path = }, or false if a ring there could never be closed
local function ring(level, state, cx, cy)
    local key = state .. ":" .. cx .. ":" .. cy
    local found = rings[key]
    if found ~= nil then return found end
    found = false
    if Ring.inMap(cx, cy) then
        local path = level:pathAt(cx, cy)
        local clear = false
        for i = 0, 62 do
            local px, py = Ring.point(cx, cy, path, i * 0.1)
            if Map.canRide(px, py, level.breakables) then
                clear = true
                break
            end
        end
        local stretches = clear and Jump.stretches(cx, cy, level.breakables, path, level:hard(cx, cy))
        local cost = 0
        for _, stretch in ipairs(stretches or {}) do cost = cost + stretch.cost end
        local good = stretches and cost <= 2 -- he has two jumps
        for _, stretch in ipairs(good and stretches or {}) do
            local fence = level:barredFence(stretch)
            if not stretch.can or fence and not (stretch.x1 > fence and stretch.x2 > fence) then good = false end
        end
        if good then found = { path = path } end
    end
    rings[key] = found
    return found
end

-- Whether some ring that closes catches a man at (x, y), its middle on the horse's side of a barred fence
local function reachable(level, x, y)
    local state = stateOf(level)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    local key = state .. ":" .. x .. ":" .. y
    if known[key] == nil then
        known[key] = false
        local west = -math.huge
        for number, section in ipairs(Map.sections) do
            if level.barred[number] and x > section.west then west = math.max(west, section.west) end
        end
        local middles = {}
        for i = math.ceil((x - 36) / LATTICE), math.floor((x + 36) / LATTICE) do
            for k = math.ceil((y - 36) / LATTICE), math.floor((y + 36) / LATTICE) do
                local cx, cy = i * LATTICE, k * LATTICE
                local d = far(x, y, cx, cy)
                if d < level.RADIUS - 2 and cx > west then middles[#middles + 1] = { cx, cy, d } end
            end
        end
        table.sort(middles, function(a, b) return a[3] < b[3] end)
        for _, m in ipairs(middles) do
            local r = ring(level, state, m[1], m[2])
            if r and m[3] < level.RADIUS - 2 - level.pulled(r.path, m[1], m[2], x, y) then
                known[key] = true
                break
            end
        end
    end
    return known[key]
end

return { open = open, far = far, reachable = reachable }
