local Level = require "Game.Levels.Level"
local MenuLevel = setmetatable({}, {__index = Level})
MenuLevel.__index = MenuLevel

local Color = require("Game.UI.Color")
local HoldTextButton = require("Game.UI.Button.HoldTextButton")
local UIGridLayout = require("Game.UI.UIGridLayout")
local ResizeWindowTransform = require("Game.Custom.ResizeWindowTransform")

function MenuLevel:load()
    MenuLevel.nextLevel = nil
    MenuLevel.background = love.graphics.newImage("Resources/Images/ui/MenuScreen.png")
    MenuLevel.background:setFilter("nearest", "nearest")
    
    MenuLevel.backgroundQuads = {}
    local bgWidth, bgHeight = MenuLevel.background:getDimensions()
    local frameWidth = 240
    local frameHeight = 240
    for i = 0, 11 do
        table.insert(MenuLevel.backgroundQuads, love.graphics.newQuad(i * frameWidth, 0, frameWidth, frameHeight, bgWidth, bgHeight))
    end
    MenuLevel.currentBgFrame = 1
    MenuLevel.bgAnimTimer = 0
    MenuLevel.bgFrameDuration = 0.1 -- Tweak this value to change animation speed
    MenuLevel.isTransitioning = false
    MenuLevel.targetLevel = nil
    
    MenuLevel.showStar = false
    MenuLevel.starAnimTimer = 0
    MenuLevel.starDuration = 0.8
    MenuLevel.starX = 140 -- Tweak this value to change the star's X position
    MenuLevel.starY = 78 -- Tweak this value to change the star's Y position

    MenuLevel.showFlash = false
    MenuLevel.flashAnimTimer = 0
    MenuLevel.flashDuration = 0.4

    local musicManager = require("Game.Music.MusicManager")
    local MusicEnum = require("Game.Music.MusicEnum")
    -- musicManager:playBackgroundMusic(MusicEnum.Test)
    print("Menu Level loaded")
    MenuLevel.startButton = HoldTextButton:new(70, 200, 100, 20, function()
        print("Start Button Completed")
        MenuLevel.isTransitioning = true
        -- A new game starts the story over
        require("Game.Progress").reset()
        MenuLevel.targetLevel = require("Game.Levels.LevelList")[1].level
    end, Color:new(200/255, 200/255, 200/255, 1), "START")
    MenuLevel.continueButton = HoldTextButton:new(70, 250, 100, 20, function()
        -- The furthest level reached; does nothing before the first new game
        MenuLevel.nextLevel = require("Game.Progress").latest()
    end, Color:new(200/255, 200/255, 200/255, 1), "CONTINUE")
    MenuLevel.levelsButton = HoldTextButton:new(70, 300, 100, 20, function()
        MenuLevel.nextLevel = require("Game.Levels.LevelEnum").LevelSelector
    end, Color:new(200/255, 200/255, 200/255, 1), "LEVELS")
    MenuLevel.buttonGrid = UIGridLayout:new(70, 145, 100, 87, 3, 1)
    MenuLevel.buttonGrid:addUIElement(MenuLevel.startButton, 1, 1)
    MenuLevel.buttonGrid:addUIElement(MenuLevel.continueButton, 1, 2)
    MenuLevel.buttonGrid:addUIElement(MenuLevel.levelsButton, 1, 3)
end
function MenuLevel:update(dt) 
    local LevelEnum = require("Game.Levels.LevelEnum")
    
    if MenuLevel.isTransitioning then
        if not MenuLevel.showStar then
            MenuLevel.bgAnimTimer = MenuLevel.bgAnimTimer + dt
            if MenuLevel.currentBgFrame < 12 then
                if MenuLevel.bgAnimTimer >= MenuLevel.bgFrameDuration then
                    MenuLevel.bgAnimTimer = MenuLevel.bgAnimTimer - MenuLevel.bgFrameDuration
                    MenuLevel.currentBgFrame = MenuLevel.currentBgFrame + 1
                    if MenuLevel.currentBgFrame == 12 then
                        MenuLevel.bgAnimTimer = 0 -- Reset timer for the transition delay
                    end
                end
            else
                if MenuLevel.bgAnimTimer >= 0.5 then
                    MenuLevel.showStar = true
                end
            end
        else
            if not MenuLevel.showFlash then
                MenuLevel.starAnimTimer = MenuLevel.starAnimTimer + dt
                if MenuLevel.starAnimTimer >= MenuLevel.starDuration then
                    MenuLevel.showFlash = true
                end
            else
                MenuLevel.flashAnimTimer = MenuLevel.flashAnimTimer + dt
                if MenuLevel.flashAnimTimer >= MenuLevel.flashDuration then
                    MenuLevel.nextLevel = MenuLevel.targetLevel
                end
            end
        end
    else
        MenuLevel.buttonGrid:update(dt)
    end

    if (MenuLevel.nextLevel ~= nil) then
        return MenuLevel.nextLevel
    end
    return LevelEnum.Nothing
end
function MenuLevel:draw(windowWidth, windowHeight)
    love.graphics.push()
    love.graphics.clear(1, 1, 1, 1)
    local scale, fontScale, offsetX, offsetY, offsetXCameraMode, offsetYCameraMode = ResizeWindowTransform.getTransform(windowWidth, windowHeight, BASE_W, BASE_H)
    love.graphics.translate(offsetX, offsetY)
    love.graphics.scale(scale, scale)

    love.graphics.draw(MenuLevel.background, MenuLevel.backgroundQuads[MenuLevel.currentBgFrame], 0, 0)
    
    if MenuLevel.showStar then
        local starProgress = math.min(1, MenuLevel.starAnimTimer / MenuLevel.starDuration)
        local alpha = math.sin(starProgress * math.pi)
        local mainRadius = 30 * math.sin(starProgress * math.pi)
        
        love.graphics.push()
        love.graphics.translate(MenuLevel.starX, MenuLevel.starY)
        love.graphics.rotate(starProgress * math.pi) -- Rotate clockwise
        local function drawAstroid(cx, cy, r)
            local points = {}
            local numSegments = 32
            for i = 1, numSegments do
                local t = ((i - 1) / numSegments) * math.pi * 2
                local c, s = math.cos(t), math.sin(t)
                table.insert(points, cx + r * c * c * c)
                table.insert(points, cy + r * s * s * s)
            end
            
            -- Draw white fill
            love.graphics.setColor(1, 1, 1, alpha)
            for i = 1, numSegments do
                local nx = (i % numSegments) + 1
                local p1x = points[(i - 1) * 2 + 1]
                local p1y = points[(i - 1) * 2 + 2]
                local p2x = points[(nx - 1) * 2 + 1]
                local p2y = points[(nx - 1) * 2 + 2]
                love.graphics.polygon("fill", cx, cy, p1x, p1y, p2x, p2y)
            end
            
            -- Draw black outline
            local prevLineWidth = love.graphics.getLineWidth()
            love.graphics.setColor(0, 0, 0, alpha)
            love.graphics.setLineWidth(2)
            love.graphics.polygon("line", points)
            love.graphics.setLineWidth(prevLineWidth)
        end
        
        -- Main large star
        drawAstroid(0, 0, mainRadius)
        
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.pop()
    end
    
    if MenuLevel.showFlash then
        local flashProgress = MenuLevel.flashAnimTimer / MenuLevel.flashDuration
        -- Accelerate outwards
        local expandY = (flashProgress * flashProgress) * 240 
        
        local topY = MenuLevel.starY - expandY
        local bottomY = MenuLevel.starY + expandY
        
        -- Draw white block (extra wide to cover any screen aspect ratio)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.rectangle("fill", -1000, topY, 2000, bottomY - topY)
        
        -- Draw black horizontal lines
        local originalLineWidth = love.graphics.getLineWidth()
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.setLineWidth(2)
        love.graphics.line(-1000, topY, 1000, topY)
        love.graphics.line(-1000, bottomY, 1000, bottomY)
        love.graphics.setLineWidth(originalLineWidth)
        love.graphics.setColor(1, 1, 1, 1) -- Reset color so the background isn't tinted black next frame
    end
    
    love.graphics.pop()
    if not MenuLevel.isTransitioning then
        MenuLevel.buttonGrid:draw(scale, offsetX, offsetY)
        love.graphics.push()
        local FontLoader = require("Game.Fonts.FontLoader")
        local fontLoader = FontLoader:getInstance()
        local defaultFont = love.graphics.getFont()
        local fontSize = 30 * scale
        if fontSize < 1 then fontSize = 1 end
        local font = fontLoader:loadFont("BirthstoneBounce", fontSize)
        love.graphics.setFont(font)
        love.graphics.setColor(0, 0, 0, 1)
        
        local text = "Loạn Trung Hưng"
        local textWidth = font:getWidth(text)
        love.graphics.print(text, math.floor(windowWidth / 2 - textWidth / 2), math.floor(offsetY + 6 * scale))
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(defaultFont)

        love.graphics.pop()
    end
end
function MenuLevel:unload()
end

return MenuLevel