local Driver = require("Tests.Driver")

return {
    { "the battle plays out and leads to the soldier dropping the ball", function()
        Driver.openLevel("NgocHoi")
        Driver.waitForLevel("SoldierDropBall", 60)
    end },
}
