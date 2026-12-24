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
}
