local Driver = require("Tests.Driver")

return {
    { "P freezes the level and P again resumes it", function()
        Driver.openLevel("BallDrop")
        local ball = Driver.level("BallDrop").ball
        Driver.tap("p")
        local pausedY = ball.ballY
        Driver.wait(1)
        assert(ball.ballY == pausedY, "the ball kept falling while paused")
        Driver.tap("p")
        Driver.wait(0.5)
        assert(ball.ballY ~= pausedY, "the ball did not move after resuming")
    end },
    { "the pause menu restarts the level or goes to the main menu", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        Driver.wait(1)
        Driver.tap("p")
        Driver.tap("down")
        Driver.tap("f")
        Driver.wait(1.5)
        Driver.waitForLevel("BallDrop")
        assert(level.ball.ballY < 420, "the level did not restart")
        Driver.tap("p")
        Driver.tap("down")
        Driver.tap("down")
        Driver.tap("f")
        Driver.waitForLevel("StartMenu")
    end },
}
