-- Global on purpose: BallDropLevel and BlastFortLevel read it
LevelEnum = require("Game.Levels.LevelEnum")

local MODULES = {
    [LevelEnum.StartMenu] = "Game.Levels.Menu.MenuLevel",
    [LevelEnum.LevelSelector] = "Game.Levels.LevelSelector.LevelSelector",
    [LevelEnum.PlayGround] = "Game.Levels.Playground.Playground",
    [LevelEnum.NgocHoi] = "Game.Levels.NgocHoi.NgocHoi",
    [LevelEnum.SoldierDropBall] = "Game.Levels.SoldierDropBall.SoldierDropBallLevel",
    [LevelEnum.BallDrop] = "Game.Levels.BallDrop.BallDropLevel",
    [LevelEnum.SoldierLoadCannon] = "Game.Levels.LoadCannon.LoadCannonLevel",
    [LevelEnum.TowerBlastFort] = "Game.Levels.BlastFort.BlastFortLevel",
    [LevelEnum.ElephantCharge] = "Game.Levels.ElephantCharge.ElephantChargeLevel",
    [LevelEnum.ThangLong] = "Game.Levels.ThangLong.ThangLongLevel",
    [LevelEnum.PhucAnhEscape] = "Game.Levels.PhucAnhEscape.PhucAnhEscapeLevel",
    [LevelEnum.ThiNai] = "Game.Levels.ThiNai.ThiNaiLevel",
    [LevelEnum.MusicGroove] = "Game.Levels.MusicGroove.MusicGrooveLevel",
    [LevelEnum.Ending] = "Game.Levels.Ending.EndingLevel",
    [LevelEnum.CourierRide] = "Game.Levels.CourierRide.CourierRideLevel",
    [LevelEnum.Scouting] = "Game.Levels.Scouting.ScoutingLevel",
    [LevelEnum.OctopusArm] = "Game.Levels.OctopusArm.OctopusArmLevel",
    [LevelEnum.HaTienStory] = "Game.Levels.HaTienStory.HaTienStoryLevel",
}

local LevelLoader = { modules = MODULES }

function LevelLoader:loadLevel(level)
    local path = MODULES[level]
    if not path then
        error("Unknown level: " .. tostring(level))
    end
    local module = require(path)
    module:load()
    return module
end

return LevelLoader
