-- Men do not stay where a ring cannot catch them (see Tests/Reach.lua and thanglongroomplaces.lua)
local Driver = require("Tests.Driver")
local Map = require("Game.Levels.ThangLong.Map")
local Reach = require("Tests.Reach")
local open, far, reachable = Reach.open, Reach.far, Reach.reachable
local out = io.stdout

-- Coming after the horse, or queueing outside the fort
local function passing(level, enemy)
    return enemy.entering or enemy.section < level.section or level:waiting(enemy) or level:shutOut(enemy)
end

-- The horse rides after one man after another, standing a while at a distance from each
local function chase(level, t, dt)
    if not level.quarry or t > level.until_ then
        local list = {}
        for _, enemy in ipairs(level.enemies) do
            if enemy.section == level.section and not enemy.hiding and not level:shutOut(enemy) then
                table.insert(list, enemy)
            end
        end
        if #list == 0 then return end
        level.quarry, level.until_ = list[love.math.random(#list)], t + 6
        level.standOff = 30 + love.math.random() * 50
    end
    local q = level.quarry
    local d = far(q.x, q.y, level.x, level.y)
    if d > level.standOff then
        local x = level.x + (q.x - level.x) / d * 45 * dt
        local y = level.y + (q.y - level.y) / d * 45 * dt
        if Map.canRide(x, y, level.breakables) then level.x, level.y = x, y end
    end
end

-- Run a section for `seconds`. Returns the longest any awake man was out of reach, and the attacks started.
local function run(level, seconds, limit, label)
    local worst, streak, attacks, was = 0, {}, { spear = 0, gun = 0, pot = 0, horse = 0, captain = 0 }, {}
    local section = level.section
    for frame = 1, seconds * 60 do
        chase(level, frame / 60, 1 / 60)
        level.shots, level.clouds, level.pots = {}, {}, {}
        Driver.step()
        level.section = section
        for _, enemy in ipairs(level.enemies) do
            local now = (enemy.aiming or enemy.thrust or enemy.charge) and true or false
            if now and not was[enemy] then attacks[enemy.kind] = attacks[enemy.kind] + 1 end
            was[enemy] = now
        end
        if frame % 15 == 0 then
            for _, enemy in ipairs(level.enemies) do
                if enemy.awake and not enemy.hiding and enemy.stunned == 0 and enemy.section >= level.section
                    and not passing(level, enemy) and not reachable(level, enemy.x, enemy.y) then
                    streak[enemy] = (streak[enemy] or 0) + 0.25
                    if streak[enemy] > worst then worst = streak[enemy] end
                    if limit and streak[enemy] > limit then
                        error(string.format("%s: a %s out of reach for %.2f s at %d, %d", label, enemy.kind, streak[enemy],
                            enemy.x, enemy.y))
                    end
                else
                    streak[enemy] = 0
                end
            end
        end
    end
    return worst, attacks
end

-- Every section's men awake round a horse among them, and the fort with followers inside
local function everywhere(limit, seeds)
    local worst, total = 0, { spear = 0, gun = 0, pot = 0, horse = 0, captain = 0 }
    for seed = 1, seeds do
        for number = 1, #Map.sections do
            local section = Map.sections[number]
            local level = open(section.west / Map.UNIT - 0.9 + 1.2, 4.1, seed * 10 + number)
            if number == #Map.sections then
                level:shutFort(1)
                -- Some who were skipped, waiting at the gate
                for i = 1, 4 do
                    local x, y = Map.doors.west.x - 40 - 16 * i, Map.start[2]
                    table.insert(level.enemies, { x = x, y = y, kind = i < 3 and "spear" or "gun", section = 5,
                        home = { x, y }, reload = 1, stunned = 0 })
                end
            end
            assert(level.section == number, "wrong section")
            for _, enemy in ipairs(level.enemies) do
                if enemy.section <= number and not enemy.hiding then level:notice(enemy) end
            end
            local longest, attacks = run(level, 40, limit, "section " .. number .. " seed " .. seed)
            worst = math.max(worst, longest)
            for kind, count in pairs(attacks) do total[kind] = total[kind] + count end
        end
    end
    return worst, total
end

local NOW -- what `everywhere` found, shared by two checks
-- Attacks in the same runs before men were given a sense of room (the code of commit f08c86c). The men also start in
-- slightly other places now, which accounts for most of the difference.
local BEFORE = { spear = 697, gun = 170, pot = 99, horse = 18, captain = 0 }

-- A gunner put at (x, y) with the horse at (hx, hy): how long until a ring can hold him for good, and the most times he
-- turned back in any one second
local function backed(level, hx, hy, x, y)
    level.x, level.y = hx, hy
    local man = { x = x, y = y, kind = "gun", section = level.section, home = { x, y }, stunned = 0, reload = 1000,
        awake = true, sees = true }
    level.enemies = { man }
    local freed, turns, last, px, py = nil, {}, nil, x, y
    local fastest = 0
    for frame = 1, 360 do
        level.x, level.y = hx, hy
        Driver.step()
        fastest = math.max(fastest, far(man.x, man.y, px, py) * 60)
        px, py = man.x, man.y
        if frame % 6 == 0 then
            if reachable(level, man.x, man.y) then freed = freed or frame / 60 else freed = nil end
            local dx, dy = man.x - (last and last.x or x), man.y - (last and last.y or y)
            if last and dx * last.dx + dy * last.dy < -0.5 then turns[#turns + 1] = frame / 60 end
            last = { x = man.x, y = man.y, dx = dx, dy = dy }
        end
    end
    local most = 0
    for i, t in ipairs(turns) do
        local n = 0
        for k = i, #turns do n = n + (turns[k] - t < 1 and 1 or 0) end
        most = math.max(most, n)
    end
    return freed, most, fastest
end

return {
    { "no awake man stays out of a ring's reach for more than 4 s, in any section or the fort", function()
        local worst, attacks = everywhere(4, 3)
        NOW = attacks
        out:write(string.format("      longest out of reach: %.2f s\n", worst))
    end },
    { "attacks come about as often as before", function()
        local attacks = NOW or select(2, everywhere(nil, 3))
        out:write(string.format("      attacks: spear %d gun %d pot %d horse %d captain %d\n", attacks.spear, attacks.gun,
            attacks.pot, attacks.horse, attacks.captain))
        for kind, count in pairs(BEFORE) do
            assert(attacks[kind] >= count * 0.8, kind .. " attacks " .. attacks[kind] .. " against " .. count)
        end
    end },
    { "a gunner backed against a barred fence, a fort wall and a fort corner comes out, without dithering", function()
        local problems = {}
        local function try(name, level, hx, hy, x, y)
            local freed, turns, fastest = backed(level, hx, hy, x, y)
            out:write(string.format("      %s: in reach after %s s, %d turns back in a second, %.0f px/s\n", name,
                tostring(freed), turns, fastest))
            if not (freed and freed <= 3 and turns <= 2 and fastest <= 30) then problems[#problems + 1] = name end
        end
        local W = Map.sections[2].west
        local level = open(W / Map.UNIT - 0.9 + 1.2, 4.1)
        local _, y = Map.at(0, 4.1)
        try("barred fence", level, W + 55, y, W + 11, y)
        level = open(W / Map.UNIT - 0.9 + 1.2, 4.1)
        try("barred fence, horse beside", level, W + 40, y + 45, W + 11, y)
        level = open(30.9, 4.1)
        level:shutFort(1)
        local f = Map.fort
        local x, top = Map.at(f.left + f.wall, f.top - f.wall)
        try("fort wall", level, x + 150, top + 55, x + 150, top + 6)
        level = open(30.9, 4.1)
        level:shutFort(1)
        try("fort corner", level, x + 50, top + 45, x + 7, top + 7)
        assert(#problems == 0, "stuck or dithering: " .. table.concat(problems, ", "))
    end },
}
