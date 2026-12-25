-- What the game remembers between runs: the furthest story level reached and the stars won in Ball Drop.
local LevelList = require("Game.Levels.LevelList")

local Progress = {
    file = "progress.txt",
    stars = 0,
    reached = nil, -- place in the story (index into LevelList) of the furthest level opened
}

local function place(level)
    for index, entry in ipairs(LevelList) do
        if (entry.level == level or entry.intro == level) and not entry.bonus then return index end
    end
end

function Progress.save()
    love.filesystem.write(Progress.file, (Progress.reached or 0) .. " " .. Progress.stars)
end

function Progress.load()
    local text = love.filesystem.getInfo(Progress.file) and love.filesystem.read(Progress.file)
    local reached, stars = (text or ""):match("^(%d+) (%d+)")
    reached = tonumber(reached)
    Progress.reached = reached and reached > 0 and reached or nil
    Progress.stars = tonumber(stars) or 0
end

-- Call when a level opens. Menus and bonus levels are not part of the story.
function Progress.reach(level)
    local index = place(level)
    if index and index > (Progress.reached or 0) then
        Progress.reached = index
        Progress.save()
    end
end

-- The level Continue opens, or nil if the story has not been started
function Progress.latest()
    local entry = Progress.reached and LevelList[Progress.reached]
    return entry and entry.level
end

function Progress.setStars(count)
    Progress.stars = count
    Progress.save()
end

function Progress.reset()
    Progress.reached, Progress.stars = nil, 0
    Progress.save()
end

return Progress
