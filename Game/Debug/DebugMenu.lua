-- The Playtest menu in the Mac menu bar: jump to any level, or to a spot inside one, and God Mode, which keeps hearts.
-- Its spots are the parts in Tests/Parts.lua, the same ones "love . play <part>" opens.
-- Also adds View > Font, which is remembered from one run to the next, View > Level Map, and View > View Flow, the
-- chart of how the levels connect.
local FontLoader = require("Game.Fonts.FontLoader")
local GodMode = require("Game.Debug.GodMode")

local DebugMenu = {}

local FONT_FILE = "font.txt" -- holds "Geo" when the old font is picked

local function useFont(choice)
    FontLoader.choice = choice
    love.filesystem.write(FONT_FILE, choice or "")
end

local function fontItem(title, choice)
    return { title = title, choose = function() useFont(choice) end,
        checked = function() return FontLoader.choice == choice end }
end

-- The whole map of the level being played, as it stands now. From a level without one, Thăng Long's.
local function viewMap()
    local level = GameManager.currentLevel
    if not (level and level.overview) then level = require("Game.Levels.ThangLong.ThangLongLevel") end
    local picture, width, height = level:overview()
    require("Game.Debug.FlowWindow").openPicture("Map: " .. level.title, picture, width, height,
        { 0x3f / 255, 0x5f / 255, 0x60 / 255 }) -- the color of the water
    love.timer.step() -- do not count the drawing as one long frame
end

local function open(part)
    local Driver = require("Tests.Driver")
    local level = GameManager.currentLevel
    if level and level.unload then level:unload() end
    love.audio.stop()
    GameManager.pausedSounds = nil

    -- Like "love . play", this leaves the player's saved progress alone for the rest of the run
    Driver.takeControls()
    local ok, message = pcall(function()
        Driver.openLevel(part.level, not part.setup)
        if part.setup then part.setup() end
    end)
    Driver.releaseControls()
    if not ok then print("Playtest menu could not open " .. part.name .. ": " .. message) end
    love.timer.step() -- do not count the skipped time as one long frame
end

function DebugMenu.install()
    if love.system.getOS() ~= "OS X" or love.filesystem.isFused() then return end

    local LevelList = require("Game.Levels.LevelList")
    local LevelEnum = require("Game.Levels.LevelEnum")
    local parts = require("Tests.Parts")

    local levels, sublevels = {}, {}
    for _, entry in ipairs(LevelList) do
        local spots, start = {}, nil
        for _, part in ipairs(parts) do
            if LevelEnum[part.level] == entry.level or LevelEnum[part.level] == entry.intro then
                start = start or part
                table.insert(spots, { title = part.about, choose = function() open(part) end })
            end
        end
        if start then
            table.insert(levels, { title = entry.title, choose = function() open(start) end })
            table.insert(sublevels, { title = entry.title, items = spots })
        end
    end

    if love.filesystem.read(FONT_FILE) == "Geo" then FontLoader.choice = "Geo" end

    DebugMenu.menu = require("Game.Debug.MacMenu")
    DebugMenu.menu.add({ title = "View", items = {
        { title = "Font", items = {
            fontItem("Itim (Smooth)", nil),
            fontItem("Geo (Old Pixel Font)", "Geo"),
        } },
        { title = "Level Map", choose = viewMap },
        { title = "View Flow", choose = function() require("Game.Debug.FlowWindow").open() end },
    } }, 1)
    DebugMenu.menu.add({ title = "Playtest", items = {
        { title = "Pick a Level", items = levels },
        { title = "Pick a Sublevel", items = sublevels },
        { title = "God Mode", choose = function() GodMode.on = not GodMode.on end,
            checked = function() return GodMode.on end },
    } })
end

function DebugMenu.update()
    if DebugMenu.menu then DebugMenu.menu.update() end
    local windows = package.loaded["Game.Debug.FlowWindow"]
    if windows then windows.update() end
end

return DebugMenu
