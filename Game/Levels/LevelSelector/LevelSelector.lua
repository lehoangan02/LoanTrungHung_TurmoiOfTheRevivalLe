local Level = require("Game.Levels.Level")
local LevelSelector = setmetatable({}, {__index = Level})
LevelSelector.__index = LevelSelector

local LevelEnum = require("Game.Levels.LevelEnum")
local LevelCard = require("Game.Levels.LevelSelector.LevelCard")
local UIGridLayout = require("Game.UI.UIGridLayout")
local DrawText = require("Game.Custom.DrawText")
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")

-- In play order. Entry i uses the i-th 64x48 cell of Level_Thumbnails.png
local LEVELS = {
    { level = LevelEnum.NgocHoi, title = "Ngọc Hồi, 1789" },
    { level = LevelEnum.SoldierDropBall, title = "Drop the Ball" },
    { level = LevelEnum.BallDrop, title = "Ball Drop" },
    { level = LevelEnum.SoldierLoadCannon, title = "Load the Cannon" },
    { level = LevelEnum.TowerBlastFort, title = "Blast the Fort" },
}

local COLS, ROWS = 3, 2
local TITLE_BAR = { x = 45, y = 192, width = 150, height = 22 }

local function loadImage(path)
    local image = love.graphics.newImage(path)
    image:setFilter("nearest", "nearest")
    return image
end

function LevelSelector:load()
    LevelSelector.nextLevel = nil

    LevelSelector.background = loadImage("Resources/Images/MenuScreen.png")
    LevelSelector.backgroundQuad = love.graphics.newQuad(0, 0, BASE_W, BASE_H, LevelSelector.background:getDimensions())

    local frame = loadImage("Resources/Images/Level_Selector.png")
    local thumbnails = loadImage("Resources/Images/Level_Thumbnails.png")

    -- 72px cells give 64px cards an 8px gap and a 16px margin on both sides.
    -- UIGridLayout needs every cell filled: the levels plus the back card fill 3x2.
    LevelSelector.grid = UIGridLayout:new(8, 40, 216, 128, ROWS, COLS)
    LevelSelector.cards = {}

    local function addCard(title, quad, level)
        local index = #LevelSelector.cards
        local card = LevelCard:new(title, frame, thumbnails, quad, function()
            LevelSelector.nextLevel = level
        end)
        table.insert(LevelSelector.cards, card)
        LevelSelector.grid:addUIElement(card, index % COLS + 1, math.floor(index / COLS) + 1)
    end

    for i, entry in ipairs(LEVELS) do
        local quad = love.graphics.newQuad((i - 1) * LevelCard.WIDTH, 0, LevelCard.WIDTH, LevelCard.HEIGHT, thumbnails:getDimensions())
        addCard(i .. ". " .. entry.title, quad, entry.level)
    end
    addCard("Main Menu", nil, LevelEnum.StartMenu)

    LevelSelector.cards[1]:setFocus(true)
end

function LevelSelector:update(dt)
    if LevelSelector.nextLevel == nil then
        LevelSelector.grid:update(dt)
    end
    return LevelSelector.nextLevel or LevelEnum.Nothing
end

local function drawTitleBar(card, scale, offsetX, offsetY)
    local bar = TITLE_BAR
    love.graphics.push()
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", bar.x - 2, bar.y - 2, bar.width + 4, bar.height + 4, 4, 4)
    love.graphics.setColor(0.9, 0.9, 0.9, 1)
    love.graphics.rectangle("fill", bar.x, bar.y, bar.width, bar.height, 3, 3)
    if card.progress > 0 then
        local fillWidth = bar.width * card.progress / 100
        local radius = math.min(3, fillWidth / 2)
        love.graphics.setColor(1, 200/255, 51/255, 1)
        love.graphics.rectangle("fill", bar.x, bar.y, fillWidth, bar.height, radius, radius)
    end
    love.graphics.pop()

    DrawText.print(card.text, bar.x + bar.width / 2, bar.y + bar.height / 2, scale, offsetX, offsetY, {
        fontSize = 16, align = "center", valign = "middle",
    })
end

function LevelSelector:draw(windowWidth, windowHeight)
    local scale, _, offsetX, offsetY = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)

    love.graphics.push()
    love.graphics.clear(1, 1, 1, 1)
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(LevelSelector.background, LevelSelector.backgroundQuad, 0, 0)
    -- Fade the menu artwork so the cards stand out
    love.graphics.setColor(1, 1, 1, 0.55)
    love.graphics.rectangle("fill", 0, 0, BASE_W, BASE_H)
    love.graphics.pop()

    DrawText.print("Select Level", BASE_W / 2, 6, scale, offsetX, offsetY, {
        fontName = "BirthstoneBounce", fontSize = 30, align = "center",
    })

    LevelSelector.grid:draw(scale, offsetX, offsetY)

    for _, card in ipairs(LevelSelector.cards) do
        if card.infocus then
            drawTitleBar(card, scale, offsetX, offsetY)
        end
    end
end

function LevelSelector:unload()
end

return LevelSelector
