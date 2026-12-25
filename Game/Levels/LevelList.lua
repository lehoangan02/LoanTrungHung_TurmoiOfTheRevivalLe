-- Every level the player can open, in story order. The level selector shows them in this order,
-- New game starts at the first one, and finishing one leads on to the next.
-- thumbnail is the 64x48 cell to use in Level_Thumbnails.png.
-- bonus levels are only in the level selector, not in the story.
-- intro is a story screen that plays before the level, when coming to it (not on Retry).
local LevelEnum = require("Game.Levels.LevelEnum")

local LevelList = {
    { level = LevelEnum.ThangLong, title = "Thăng Long, 1592", thumbnail = 7 },
    { level = LevelEnum.PhucAnhEscape, title = "Hà Tiên, 1785", thumbnail = 8, intro = LevelEnum.HaTienStory },
    { level = LevelEnum.CourierRide, title = "Ride to Phú Xuân", thumbnail = 12 },
    { level = LevelEnum.Scouting, title = "Scout the Camps", thumbnail = 13 },
    { level = LevelEnum.ElephantCharge, title = "Elephant Charge", thumbnail = 6 },
    { level = LevelEnum.NgocHoi, title = "Ngọc Hồi, 1789", thumbnail = 1 },
    { level = LevelEnum.SoldierDropBall, title = "Drop the Ball", thumbnail = 2 },
    { level = LevelEnum.BallDrop, title = "Ball Drop", thumbnail = 3 },
    { level = LevelEnum.SoldierLoadCannon, title = "Load the Cannon", thumbnail = 4 },
    { level = LevelEnum.TowerBlastFort, title = "Blast the Fort", thumbnail = 5 },
    { level = LevelEnum.MusicGroove, title = "Drums of Đống Đa", thumbnail = 10 },
    { level = LevelEnum.ThiNai, title = "Thị Nại, 1801", thumbnail = 9 },
    { level = LevelEnum.Ending, title = "Gia Long, 1802", thumbnail = 11 },
    { level = LevelEnum.OctopusArm, title = "Octopus Arm", thumbnail = 14, bonus = true },
}

-- The story level after this one, or the start menu after the last one and after a bonus level
function LevelList.next(level)
    local found = false
    for _, entry in ipairs(LevelList) do
        if found and not entry.bonus then
            return entry.intro or entry.level
        end
        if entry.level == level or entry.intro == level then
            found = not entry.bonus
        end
    end
    return LevelEnum.StartMenu
end

return LevelList
