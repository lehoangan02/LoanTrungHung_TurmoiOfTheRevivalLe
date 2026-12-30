-- The places where men start, and those they take to have room, are places a ring can catch them
local Map = require("Game.Levels.ThangLong.Map")
local Men = require("Game.Levels.ThangLong.Men")
local Reach = require("Tests.Reach")
local open, reachable = Reach.open, Reach.reachable
local out = io.stdout

return {
    { "no man starts out of reach, ambushers too", function()
        local level = open(30.9, 4.1)
        for number = 2, 5 do assert(level.barred[number]) end
        local bad = {}
        for _, man in ipairs(Men.places()) do
            local fort = man.section == #Map.sections
            level.x = fort and Map.fort.left * Map.UNIT + 300 or Map.width
            if not reachable(level, man.x, man.y) then
                bad[#bad + 1] = string.format("%s of section %d at %d, %d", man.kind, man.section, man.x, man.y)
            end
        end
        assert(#bad == 0, table.concat(bad, "; "))
    end },
    { "the places men call roomy are places a ring can catch them", function()
        local bad, all = {}, 0
        for number = 1, #Map.sections do
            local section = Map.sections[number]
            local level = open(section.west / Map.UNIT - 0.9 + 1.2, 4.1)
            if number == #Map.sections then level:shutFort(1) end
            local right = number < #Map.sections and Map.sections[number + 1].west - 14
                or Map.at(Map.fort.right - Map.fort.wall, 0)
            for x = section.west + 2, right, 7 do
                for y = 100, 580, 7 do
                    if Map.canStand(x, y) and level:room(x, y) >= Men.MARGIN then
                        all = all + 1
                        if not reachable(level, x, y) then bad[#bad + 1] = string.format("%d,%d", x, y) end
                    end
                end
            end
        end
        out:write(string.format("      %d of %d roomy places cannot be caught\n", #bad, all))
        assert(#bad <= all * 0.002, table.concat(bad, " ", 1, math.min(60, #bad)))
    end },
}
