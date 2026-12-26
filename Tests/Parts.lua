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
    { name = "thanglong-crates", about = "Thang Long, at the first crates", level = "ThangLong",
        setup = function()
            local level = Driver.level("ThangLong")
            level.x, level.y, level.safeFor = 222, 100, 1000
            Driver.wait(4)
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
