local Driver = require("Tests.Driver")
local LevelList = require("Game.Levels.LevelList")
local LevelEnum = require("Game.Levels.LevelEnum")

local function nameOf(level)
    for name, value in pairs(LevelEnum) do
        if value == level then return name end
    end
end

-- Move right until the card for this level is picked
local function goTo(name)
    local selector = Driver.level("LevelSelector")
    for _ = 1, #selector.cards do
        if nameOf(selector.cards[selector.selected].level) == name then return end
        Driver.tap("right")
    end
    error("no card for " .. name)
end

local cases = {}
local names = {}
for _, entry in ipairs(LevelList) do table.insert(names, nameOf(entry.intro or entry.level)) end
table.insert(names, "StartMenu")

for _, name in ipairs(names) do
    table.insert(cases, { "the card for " .. name .. " opens it", function()
        Driver.openLevel("LevelSelector")
        goTo(name)
        Driver.confirm()
        Driver.waitForLevel(name)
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
