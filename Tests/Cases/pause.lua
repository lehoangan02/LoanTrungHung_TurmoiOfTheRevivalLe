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
}
