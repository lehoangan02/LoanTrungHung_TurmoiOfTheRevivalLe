local Driver = require("Tests.Driver")

return {
    { "a button that stays held runs its action once", function()
        Driver.openLevel("ThangLong") -- any level, for working controls
        for _, path in ipairs({ "Game.UI.Button.HoldTextButton", "Game.UI.Button.TransparentHoldTextButton" }) do
            local count = 0
            local button = require(path):new(0, 0, 80, 20, function() count = count + 1 end, { r = 1, g = 1, b = 1, a = 1 }, "x")
            button:setFocus(true)
            local function run(seconds)
                for _ = 1, math.ceil(seconds * 60) do
                    Driver.step()
                    button:update(1 / 60)
                end
            end
            run(0.1)
            Driver.hold("j")
            run(2)
            assert(count == 1, path .. " ran " .. count .. " times in one press")
            Driver.release("j")
            run(0.2)
            Driver.hold("j")
            run(2)
            assert(count == 2, path .. " did not run again on the next press")
            Driver.release("j")
        end
    end },
}
