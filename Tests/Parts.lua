-- Named places in the game that the play, shot and test commands can jump to.
-- `level` is a name from LevelEnum. `setup` (optional) gets from the level's start to the exact spot.
local Driver = require("Tests.Driver")

-- Drop the ball somewhere else in the BallDrop level, with the camera on it
local function moveBall(x, y)
    local level = Driver.level("BallDrop")
    level.ball.ballCollider:setPosition(x, y)
    level.ball.ballCollider:setLinearVelocity(0, 0)
    level.ball.ballX, level.ball.ballY = x, y
end

local function aimAtFort()
    Driver.waitUntil("the tower to roll into place", 10, function()
        return Driver.level("TowerBlastFort").controlBooleans.displayTrajectoryVisualization
    end)
end

-- Thăng Long with the ring centred on the set of kegs or pots at (ux, uy) and the horse on clear ground just west of it.
-- The men near enough to reach or notice him in the first few seconds are taken away.
local function besideSet(ux, uy)
    local Map = require("Game.Levels.ThangLong.Map")
    local level = Driver.level("ThangLong")
    level:startAt(ux - level.RADIUS / Map.UNIT, uy)
    for i = #level.enemies, 1, -1 do
        -- A man drifts up to about 60 px from his patch, so these stay more than 100 px off and none can notice him
        local home = level.enemies[i].home
        if (home[1] - level.x) ^ 2 + (home[2] - level.y) ^ 2 < 170 ^ 2 then table.remove(level.enemies, i) end
    end
    Driver.wait(1)
end

return {
    { name = "menu", about = "Start menu", level = "StartMenu" },
    { name = "levels", about = "Level selector", level = "LevelSelector" },
    { name = "ngochoi", about = "Ngoc Hoi battle", level = "NgocHoi" },
    { name = "ngochoi-cannons", about = "Ngoc Hoi, just before the enemy cannons fire", level = "NgocHoi",
        setup = function() Driver.wait(8) end },
    { name = "hatien-story", about = "The talk before Ha Tien", level = "HaTienStory" },
    { name = "dropball", about = "Soldier drops the ball", level = "SoldierDropBall" },
    { name = "balldrop", about = "Ball drop, from the top", level = "BallDrop" },
    { name = "balldrop-lever", about = "Ball drop, above the lever and spike block", level = "BallDrop",
        setup = function() moveBall(40, 1215) end },
    { name = "balldrop-rewind", about = "Ball drop, just exploded and ready to rewind", level = "BallDrop",
        setup = function()
            local level = Driver.level("BallDrop")
            Driver.wait(3)
            level.ball:explode()
            Driver.waitUntil("rewinding to start", 3, function() return level.rewind.active end)
        end },
    { name = "balldrop-bar", about = "Ball drop, above the heavy bar", level = "BallDrop",
        setup = function() moveBall(70, 1390) end },
    { name = "balldrop-traps", about = "Ball drop, the hard last part", level = "BallDrop",
        setup = function() moveBall(150, 1470) end },
    { name = "balldrop-end", about = "Ball drop, falling to the finish", level = "BallDrop",
        setup = function() moveBall(196, 1735) end },
    { name = "loadcannon", about = "Soldier loads the cannon", level = "SoldierLoadCannon" },
    { name = "loadcannon-ball", about = "Charge loaded, walking back for the ball", level = "SoldierLoadCannon",
        setup = function()
            local soldier = Driver.level("SoldierLoadCannon").soldier
            -- Let the bullet pass before crossing the window
            Driver.holdUntil("j", "the soldier to reach the cannon", 30, function() return soldier.crankValue < -5 end)
            Driver.waitUntil("the bullet", 10, function() return soldier.bulletAnimFired end)
            Driver.holdUntil("j", "the charge to be loaded", 30, function() return soldier.crankValue < -8 end)
        end },
    { name = "blastfort", about = "Aiming at the fort", level = "TowerBlastFort", setup = aimAtFort },
    { name = "blastfort-win", about = "Win banner", level = "TowerBlastFort",
        setup = function()
            aimAtFort()
            Driver.level("TowerBlastFort").isWon = true
            Driver.wait(2)
        end },
    { name = "blastfort-lost", about = "Lost banner", level = "TowerBlastFort",
        setup = function()
            aimAtFort()
            local level = Driver.level("TowerBlastFort")
            level.isLost = true
            level.lostScreen:trigger("You Missed!", "Retry")
            Driver.wait(1)
        end },
    { name = "thanglong", about = "Thang Long cavalry, 1592", level = "ThangLong" },
    { name = "thanglong-strike", about = "Thang Long, one lap from a kill", level = "ThangLong",
        setup = function()
            local level = Driver.level("ThangLong")
            Driver.wait(4)
            local cx, cy = level:center()
            level.enemies[1].x, level.enemies[1].y = cx - 12, cy - 8
            level.enemies[2].x, level.enemies[2].y = cx + 14, cy + 6
            level.enemies[3].x, level.enemies[3].y = cx - 2, cy + 18
            level.safeFor = 1000
        end },
    { name = "thanglong-jump", about = "Thang Long, one lap over the end of a fence", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            level:startAt(6.25 - 58 / 70, 4.85)
            level.aim = 0 -- the ring crosses the end of the second fence, by its gap
            level.enemies = { { x = level.x + level.RADIUS, y = level.y }, { x = 2000, y = 336 } }
            level.safeFor = 5
            Driver.wait(4)
        end },
    { name = "thanglong-kegs", about = "Thang Long, one lap from lighting kegs", level = "ThangLong",
        setup = function() besideSet(7.45, 5.55) end },
    { name = "thanglong-pots", about = "Thang Long, one lap from breaking pots", level = "ThangLong",
        setup = function() besideSet(12.45, 5.65) end },
    { name = "thanglong-cuma", about = "Thang Long, the crossed stakes", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            level:startAt(17.6, 4.1)
            level.safeFor = 1000
            Driver.wait(4)
        end },
    { name = "thanglong-thrower", about = "Thang Long, facing a pot thrower", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            Driver.wait(4)
            level:startAt(11.7, 3.7)
            -- One thrower already watching him, wherever the men have drifted to
            for _, man in ipairs(level.enemies) do
                if man.kind == "pot" and man.section == level.section then
                    man.x, man.y, man.awake, man.sees = level.x + 100, level.y, true, true
                    break
                end
            end
            level.safeFor = 2
        end },
    { name = "thanglong-horseman", about = "Thang Long, facing the horsemen", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            Driver.wait(4)
            level:startAt(18.7, 4.1)
            level.safeFor = 2
        end },
    { name = "thanglong-fort", about = "Thang Long, the fort gate", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            level:startAt(25.3, 4.1)
            level.safeFor = 1000
            Driver.wait(4)
        end },
    { name = "thanglong-courtyard", about = "Thang Long, the courtyard", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            level:startAt(28.0, 4.1)
            level.safeFor = 1000
            Driver.wait(4)
        end },
    { name = "thanglong-captain", about = "Thang Long, shut in the fort with the captain and his men", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            Driver.wait(4)
            level:startAt(27.6, 4.1)
            level.safeFor = 2
        end },
    { name = "thanglong-river", about = "Thang Long, one lap from opening the east gate", level = "ThangLong",
        setup = function()
            local Map = require("Game.Levels.ThangLong.Map")
            local level = Driver.level("ThangLong")
            Driver.wait(4)
            level:startAt(31.0, 4.1)
            Driver.wait(0.5)
            local captain
            for _, enemy in ipairs(level.enemies) do captain = enemy.kind == "captain" and enemy or captain end
            level.enemies, level.shots, level.pots = { captain }, {}, {}
            captain.x, captain.y = level:center()
            captain.armor, captain.reload, captain.pause = 0, 5, 5
            level.safeFor = 1000
        end },
    { name = "phucanhescape", about = "Nguyen Anh's escape, 1785", level = "PhucAnhEscape" },
    { name = "courierride", about = "Ride to Phu Xuan, 1788", level = "CourierRide" },
    { name = "scouting", about = "Scouting the Qing camps", level = "Scouting" },
    { name = "elephantcharge", about = "Elephant charge, 1789", level = "ElephantCharge" },
    { name = "musicgroove", about = "Rhythm level", level = "MusicGroove" },
    { name = "thinai", about = "Thi Nai naval battle, 1801", level = "ThiNai" },
    { name = "ending", about = "Ending animation", level = "Ending" },
    { name = "octopusarm", about = "Octopus arm bonus level", level = "OctopusArm" },
    { name = "playground", about = "Scratch level for trying things", level = "PlayGround" },
}
