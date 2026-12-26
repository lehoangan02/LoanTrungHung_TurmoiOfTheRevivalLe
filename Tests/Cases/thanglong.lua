local Driver = require("Tests.Driver")

local function open()
    Driver.openLevel("ThangLong")
    local level = Driver.level("ThangLong")
    level.enemies, level.shots = {}, {}
    level.enemies[1] = { x = 800, y = 60 } -- someone far off, so the level is not already won
    return level
end

local function still(x, y)
    return { x = x, y = y }
end

-- Turn the crank with the button up until the ring points at `aim`
local function aimAt(level, aim)
    local function off() return (aim - level.aim + math.pi) % (2 * math.pi) - math.pi end
    local key = off() > 0 and "k" or "j"
    Driver.holdUntil(key, "aiming", 5, function() return math.abs(off()) < 0.06 end)
end

-- Hold the button and crank until the condition is true
local function ride(description, condition)
    Driver.hold("f")
    Driver.holdUntil("k", description, 5, condition)
    Driver.release("f")
    Driver.wait(0.05)
end

return {
    { "with the button up the crank only swings the ring round the horse", function()
        local level = open()
        local x, y, aim = level.x, level.y, level.aim
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        assert(level.x == x and level.y == y, "the horse moved")
        assert(level.aim - aim > 1, "the ring did not swing")
    end },
    { "with the button held the horse rides the ring, and stays put when let go", function()
        local level = open()
        local x, y = level.x, level.y
        local cx, cy = level:center()
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        assert(math.abs(level.y - y) > 10 or math.abs(level.x - x) > 10, "the horse stood still")
        local cx2, cy2 = level:center()
        assert(math.abs(cx - cx2) < 0.01 and math.abs(cy - cy2) < 0.01, "the ring moved")
        x, y = level.x, level.y
        Driver.release("f")
        Driver.wait(0.2)
        assert(level.x == x and level.y == y, "the horse moved after letting go")
        assert(level.lap == 0, "the trail stayed")
    end },
    { "a lap takes three crank turns, but aiming takes one", function()
        local level = open()
        local InputManager = require("Game.Input.InputManager")
        local function crankOnce()
            InputManager.sensorTurn = 2 * math.pi / 60
            for _ = 1, 60 do Driver.step() end
            InputManager.sensorTurn = 0
        end
        local aim = level.aim
        crankOnce()
        assert(math.abs(level.aim - aim - 2 * math.pi) < 0.01, "aimed " .. (level.aim - aim))
        Driver.hold("f")
        crankOnce()
        Driver.release("f")
        assert(math.abs(level.caught) == 0 and #level.flashes == 0, "lapped in one turn")
        assert(math.abs(level.aim - aim - 2 * math.pi - 2 * math.pi / 3) < 0.01, "rode " .. level.aim)
    end },
    { "the camera holds still while riding and returns to the horse after", function()
        local level = open()
        Driver.wait(1)
        local x, y = level.camera.x, level.camera.y
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.7)
        assert(level.camera.x == x and level.camera.y == y, "the camera moved")
        Driver.release("k")
        Driver.release("f")
        Driver.wait(1)
        assert(math.abs(level.camera.x - math.max(0, level.x - 90)) < 1, "the camera did not come back")
    end },
    { "cranking back unwinds the trail", function()
        local level = open()
        local x, y = level.x, level.y
        Driver.hold("f")
        Driver.hold("k")
        Driver.wait(0.5)
        Driver.release("k")
        local lap = level.lap
        Driver.hold("j")
        Driver.wait(0.5)
        Driver.release("j")
        Driver.release("f")
        assert(lap > 1 and math.abs(level.lap) < 0.2, "lap " .. lap)
        assert(math.abs(level.x - x) < 4 and math.abs(level.y - y) < 4, "not back at the start")
    end },
    { "a full lap catches the soldiers inside the ring, and only those", function()
        local level = open()
        local inside, outside = still(level:center()), still(800, 70)
        level.enemies = { inside, outside }
        ride("a lap", function() return level.caught == 1 end)
        assert(#level.enemies == 1 and level.enemies[1] == outside, "caught the wrong one")
    end },
    { "two half laps with the button let go between do not catch", function()
        local level = open()
        level.enemies[2] = still(level:center())
        for _ = 1, 2 do
            ride("half a lap", function() return level.lap > math.pi * 1.1 end)
        end
        assert(level.caught == 0, "caught without a closed ring")
    end },
    { "the middle of the ring stays between the bushes, but the horse rides into them", function()
        local level = open()
        level.x, level.y, level.aim = 100, 90, 0
        Driver.hold("j") -- swing up, towards the top row
        Driver.wait(2)
        Driver.release("j")
        local _, cy = level:center()
        assert(cy >= 70 and cy < 73, "middle of the ring at " .. cy)
        Driver.hold("f")
        Driver.holdUntil("j", "into the bushes", 5, function() return level.y < 60 end)
        Driver.release("f")
    end },
    { "the barricades at the edges stop the horse", function()
        local level = open()
        level.x, level.y = 100, 72
        level.aim = 0 -- the ring now reaches far above the top of the map
        Driver.hold("f")
        Driver.hold("j")
        Driver.wait(3)
        Driver.release("j")
        Driver.release("f")
        assert(level.y >= 52, "through the barricade at " .. level.y)
    end },
    { "a lap breaks the crates inside the ring", function()
        local level = open()
        local crates = #level.crates
        level.x, level.y, level.aim = 134, 138, 0 -- the first two crates are at (172, 130) and (172, 146)
        ride("a lap", function() return #level.crates == crates - 2 end)
    end },
    { "riding past a stack of crates makes its group fall back", function()
        Driver.openLevel("ThangLong")
        local level = Driver.level("ThangLong")
        level.safeFor = 1000
        level.x, level.y, level.aim = 230, 100, 0
        ride("past the crates", function() return level.x > 270 end)
        for _, enemy in ipairs(level.enemies) do assert(enemy.group ~= 1, "the first group held on") end
    end },
    { "a gunner takes aim, then the shot hurts", function()
        local level = open()
        local gunner = still(level.x + 60, level.y)
        gunner.gun, gunner.reload = true, 0
        level.enemies = { gunner }
        Driver.waitUntil("the warning", 1, function() return gunner.aiming end)
        Driver.waitUntil("the hit", 4, function() return level.hearts == 2 end)
    end },
    { "the Mạc fall back from barricade to barricade and out of the far end", function()
        Driver.openLevel("ThangLong")
        local level = Driver.level("ThangLong")
        level.safeFor = 1000
        local total = #level.enemies
        for _, x in ipairs({ 270, 470, 670 }) do
            level.x, level.safeFor = x, 1000
            Driver.wait(3)
        end
        Driver.waitUntil("everyone gone", 40, function() return level.isWon end)
        assert(level.fled == total, level.fled .. " of " .. total .. " fled")
        Driver.wait(2.5)
        Driver.confirm()
        Driver.waitForLevel("HaTienStory")
    end },
    { "three spear wounds lose, and Retry starts again", function()
        local level = open()
        for _ = 1, 3 do
            level.enemies = { still(level.x, level.y), still(800, 60) }
            Driver.wait(1.6)
        end
        assert(level.isLost, "still alive with " .. level.hearts)
        level.enemies = {}
        Driver.wait(2)
        Driver.confirm()
        Driver.waitUntil("a fresh start", 5, function() return level.hearts == 3 end)
    end },
}
