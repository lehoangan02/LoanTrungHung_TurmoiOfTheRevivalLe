local Driver = require("Tests.Driver")

return {
    { "the ball falls and the world turns with the crank", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        level.ball.ballCollider:setPosition(120, 1450)
        level.ball.ballCollider:setLinearVelocity(0, 0)
        Driver.wait(0.5)
        assert(level.ball.ballY > 1450, "the ball did not fall")
        Driver.hold("k")
        Driver.wait(0.5)
        assert(level.worldRotation > 0, "the world did not turn")
    end },
    { "reaching the bottom leads to loading the cannon", function()
        Driver.openLevel("BallDrop")
        local ball = Driver.level("BallDrop").ball
        ball.ballCollider:setPosition(120, 1450)
        Driver.waitForLevel("SoldierLoadCannon", 15)
    end },
    { "hitting an enemy loses, and Retry starts again", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        local x, y = level.enemies[1]:getPosition()
        level.ball.ballCollider:setPosition(x, y)
        Driver.waitUntil("the lost banner", 5, function() return level.isLost end)
        Driver.wait(1)
        Driver.confirm()
        Driver.waitUntil("the level to restart", 5, function() return not level.isLost end)
        Driver.waitForLevel("BallDrop")
        assert(not level.ball.exploded, "the ball is still exploded after Retry")
    end },
}
