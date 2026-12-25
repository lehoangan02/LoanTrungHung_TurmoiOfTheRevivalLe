local Level = require("Game.Levels.Level")
local LevelSelector = setmetatable({}, {__index = Level})
LevelSelector.__index = LevelSelector

local LevelEnum = require("Game.Levels.LevelEnum")
local LevelList = require("Game.Levels.LevelList")
local LevelCard = require("Game.Levels.LevelSelector.LevelCard")
local InputManager = require("Game.Input.InputManager")
local DrawText = require("Game.Custom.DrawText")
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")

local COLS, ROWS = 3, 2
local PER_PAGE = COLS * ROWS
local TITLE_BAR = { x = 45, y = 192, width = 150, height = 22 }

local function loadImage(path)
    local image = love.graphics.newImage(path)
    image:setFilter("nearest", "nearest")
    return image
end

-- Every level in LevelList, then a card back to the menu, six to a page
function LevelSelector:load()
    LevelSelector.nextLevel = nil

    LevelSelector.background = loadImage("Resources/Images/ui/MenuScreen.png")
    LevelSelector.backgroundQuad = love.graphics.newQuad(0, 0, BASE_W, BASE_H, LevelSelector.background:getDimensions())

    local frame = loadImage("Resources/Images/ui/Level_Selector.png")
    local thumbnails = loadImage("Resources/Images/ui/Level_Thumbnails.png")

    LevelSelector.cards = {}
    local function addCard(title, quad, level)
        local card = LevelCard:new(title, frame, thumbnails, quad, function()
            LevelSelector.nextLevel = level
        end)
        card.level = level
        local place = #LevelSelector.cards % PER_PAGE
        card:setPosition(16 + (place % COLS) * 72, 48 + math.floor(place / COLS) * 64)
        table.insert(LevelSelector.cards, card)
    end

    for i, entry in ipairs(LevelList) do
        local quad = love.graphics.newQuad((entry.thumbnail - 1) * LevelCard.WIDTH, 0, LevelCard.WIDTH, LevelCard.HEIGHT,
            thumbnails:getDimensions())
        addCard(i .. ". " .. entry.title, quad, entry.intro or entry.level)
    end
    addCard("Main Menu", nil, LevelEnum.StartMenu)

    LevelSelector:select(1)
    LevelSelector.outline = nil
end

function LevelSelector:select(index)
    if LevelSelector.selected then LevelSelector.cards[LevelSelector.selected]:setFocus(false) end
    LevelSelector.selected = math.max(1, math.min(#LevelSelector.cards, index))
    LevelSelector.cards[LevelSelector.selected]:setFocus(true)
end

local function page()
    return math.floor((LevelSelector.selected - 1) / PER_PAGE)
end

function LevelSelector:update(dt)
    if LevelSelector.nextLevel == nil then
        local step = 0
        if InputManager:isEventRightKeyPressed() or InputManager:isEventKY040RightTurned() then step = 1
        elseif InputManager:isEventLeftKeyPressed() or InputManager:isEventKY040LeftTurned() then step = -1
        elseif InputManager:isEventDownKeyPressed() then step = COLS
        elseif InputManager:isEventUpKeyPressed() then step = -COLS end
        if step ~= 0 then LevelSelector:select(LevelSelector.selected + step) end

        local first = page() * PER_PAGE + 1
        for i = first, math.min(first + PER_PAGE - 1, #LevelSelector.cards) do
            LevelSelector.cards[i]:update(dt)
        end
    end

    -- The frame glides to the selected card
    local card = LevelSelector.cards[LevelSelector.selected]
    local outline = LevelSelector.outline or { x = card.x, y = card.y }
    local t = math.min(1, dt * 18)
    outline.x, outline.y = outline.x + (card.x - outline.x) * t, outline.y + (card.y - outline.y) * t
    LevelSelector.outline = outline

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
    local outline = LevelSelector.outline
    if outline then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", outline.x - 4, outline.y - 4, LevelCard.WIDTH + 8, LevelCard.HEIGHT + 8, 5, 5)
        love.graphics.setColor(1, 200/255, 51/255, 1)
        love.graphics.rectangle("fill", outline.x - 3, outline.y - 3, LevelCard.WIDTH + 6, LevelCard.HEIGHT + 6, 4, 4)
    end
    -- One dot for each page
    local pages = math.ceil(#LevelSelector.cards / PER_PAGE)
    for i = 1, pages do
        love.graphics.setColor(0, 0, 0, i == page() + 1 and 1 or 0.35)
        love.graphics.circle("fill", BASE_W / 2 + (i - (pages + 1) / 2) * 10, 178, 3)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.pop()

    DrawText.print("Select Level", BASE_W / 2, 6, scale, offsetX, offsetY, {
        fontName = "BirthstoneBounce", fontSize = 30, align = "center",
    })

    local first = page() * PER_PAGE + 1
    for i = first, math.min(first + PER_PAGE - 1, #LevelSelector.cards) do
        LevelSelector.cards[i]:draw(scale, offsetX, offsetY)
    end
    drawTitleBar(LevelSelector.cards[LevelSelector.selected], scale, offsetX, offsetY)
end

function LevelSelector:unload()
end

return LevelSelector
