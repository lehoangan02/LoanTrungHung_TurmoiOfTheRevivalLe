local Driver = require("Tests.Driver")

-- Keys to press from the first card, and the level that card should open
local cards = {
    { {}, "NgocHoi" },
    { { "right" }, "SoldierDropBall" },
    { { "right", "right" }, "BallDrop" },
    { { "down" }, "SoldierLoadCannon" },
    { { "down", "right" }, "TowerBlastFort" },
    { { "down", "right", "right" }, "StartMenu" },
}

local cases = {}
for i, card in ipairs(cards) do
    table.insert(cases, { "card " .. i .. " opens " .. card[2], function()
        Driver.openLevel("LevelSelector")
        for _, key in ipairs(card[1]) do Driver.tap(key) end
        Driver.confirm()
        Driver.waitForLevel(card[2])
    end })
end

table.insert(cases, { "a hold carried over from the menu does not pick a card", function()
    Driver.openLevel("StartMenu")
    Driver.tap("down")
    Driver.tap("down")
    Driver.hold("j")
    Driver.waitForLevel("LevelSelector")
    Driver.wait(3)
    assert(Driver.levelName() == "LevelSelector", "a card was picked without letting go of J")
end })

return cases
