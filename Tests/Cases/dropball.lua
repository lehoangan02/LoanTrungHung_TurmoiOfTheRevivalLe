local Driver = require("Tests.Driver")

return {
    { "cranking drops the ball and leads to Ball Drop", function()
        Driver.openLevel("SoldierDropBall")
        Driver.hold("j")
        Driver.waitForLevel("BallDrop", 30)
    end },
    { "the soldier stays put without cranking", function()
        Driver.openLevel("SoldierDropBall")
        Driver.wait(3)
        assert(Driver.level("SoldierDropBall").soldier.crankValue == 0, "the crank moved by itself")
        assert(Driver.levelName() == "SoldierDropBall", "the level ended by itself")
    end },
    { "the ball carries across into Ball Drop with no loading screen", function()
        local TransitionManager = require("Game.Transitions.TransitionManager")
        Driver.openLevel("SoldierDropBall")
        Driver.hold("j")
        Driver.waitUntil("the transition", 30, function() return TransitionManager.isTransitioning end)
        assert(TransitionManager.type == "ball_morph" and TransitionManager.ballFrom, "not a ball morph")
        Driver.release("j")
        Driver.waitUntil("Ball Drop", 3, function() return Driver.levelName() == "BallDrop" end)
        Driver.waitUntil("the transition to end", 3, function() return not TransitionManager.isTransitioning end)
        assert(Driver.level("BallDrop").loadScreen:isDone(), "a loading screen still shows")
    end },
}
