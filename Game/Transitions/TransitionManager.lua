local TransitionManager = {}

TransitionManager.isTransitioning = false
TransitionManager.state = "none" -- "out", "in"
TransitionManager.type = "grid" -- "slide_up", "fade", "grid"
TransitionManager.timer = 0
TransitionManager.duration = 1 -- duration for half transition (out or in)
TransitionManager.nextLevel = nil
TransitionManager.onOutComplete = nil

function TransitionManager:start(type, nextLevel, duration, onOutComplete)
    self.type = type or "grid"
    self.nextLevel = nextLevel
    self.duration = duration or 0.8
    self.onOutComplete = onOutComplete
    self.isTransitioning = true
    self.state = "out"
    self.timer = 0
end

local function easeOutCubic(t)
    t = t - 1
    return t * t * t + 1
end

function TransitionManager:update(dt)
    if not self.isTransitioning then return end
    
    self.timer = self.timer + dt
    if self.timer >= self.duration then
        if self.state == "out" then
            self.state = "in"
            self.timer = 0
            if self.onOutComplete then
                self.onOutComplete(self.nextLevel)
            end
        else
            self.isTransitioning = false
            self.state = "none"
        end
    end
end

-- The old scene slides up and away while its ball travels to become the new scene's ball.
-- ballFrom and ballTo come from the levels' getTransitionBall().
function TransitionManager:drawBallMorph(windowWidth, windowHeight)
    local from = self.ballFrom
    -- The new level is not loaded until half way, but Ball Drop drops its ball in from the top
    local to = self.ballTo or { x = 120, y = -15, radius = 7, background = { 176 / 255, 174 / 255, 167 / 255 } }
    local half = math.min(1, self.timer / self.duration)
    local whole = self.state == "out" and half / 2 or 0.5 + half / 2
    local t = whole * whole * (3 - 2 * whole)
    local function mix(a, b) return a + (b - a) * t end

    -- A sheet of the blended background colour covers the screen from below, then leaves at the top
    local y = self.state == "out" and windowHeight * (1 - easeOutCubic(half)) or -windowHeight * half * half
    love.graphics.setColor(mix(from.background[1], to.background[1]), mix(from.background[2], to.background[2]),
        mix(from.background[3], to.background[3]), 1)
    love.graphics.rectangle("fill", 0, y, windowWidth, windowHeight)

    local scale = math.min(windowWidth / BASE_W, windowHeight / BASE_H)
    local ox, oy = (windowWidth - BASE_W * scale) / 2, (windowHeight - BASE_H * scale) / 2
    local x, by, r = ox + mix(from.x, to.x) * scale, oy + mix(from.y, to.y) * scale, mix(from.radius, to.radius) * scale
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.circle("fill", x, by, r)
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.circle("fill", x - r * 0.35, by - r * 0.35, r * 0.2)
    love.graphics.setColor(1, 1, 1, 1)
end

function TransitionManager:draw(windowWidth, windowHeight)
    if not self.isTransitioning then return end
    
    local progress = self.timer / self.duration
    
    if self.type == "ball_morph" and self.ballFrom then
        self:drawBallMorph(windowWidth, windowHeight)

    elseif self.type == "slide_up" then
        love.graphics.setColor(0, 0, 0, 1)
        local y = 0
        local p = easeOutCubic(progress)
        if self.state == "out" then
            y = windowHeight - (windowHeight * p)
        else
            y = -(windowHeight * p)
        end
        love.graphics.rectangle("fill", 0, y, windowWidth, windowHeight)
        love.graphics.setColor(1, 1, 1, 1)
        
    elseif self.type == "fade" then
        local alpha = 0
        if self.state == "out" then
            alpha = progress
        else
            alpha = 1 - progress
        end
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.rectangle("fill", 0, 0, windowWidth, windowHeight)
        love.graphics.setColor(1, 1, 1, 1)
        
    elseif self.type == "grid" then
        love.graphics.setColor(0, 0, 0, 1)
        local rows = 12
        local cols = 12
        local cellW = math.ceil(windowWidth / cols)
        local cellH = math.ceil(windowHeight / rows)
        
        local maxDelay = 0.6
        local cellDuration = 0.4
        local maxDist = (rows - 1) + (cols - 1)
        
        for r = 1, rows do
            for c = 1, cols do
                local dist = (r - 1) + (c - 1)
                local baseDelay = (dist / maxDist) * (maxDelay * 0.7)
                
                -- Odd coordinates fade sooner, even fade later
                local isOdd = (r % 2 ~= 0) and (c % 2 ~= 0)
                local isEven = (r % 2 == 0) and (c % 2 == 0)
                
                if isOdd then
                    baseDelay = baseDelay - 0.1
                elseif isEven then
                    baseDelay = baseDelay + 0.1
                end
                
                local delay = math.max(0, math.min(maxDelay, baseDelay))
                
                local cellProgress = 0
                if progress > delay then
                    cellProgress = (progress - delay) / cellDuration
                    cellProgress = math.min(1, cellProgress)
                end
                
                local size = 0
                if self.state == "out" then
                    size = easeOutCubic(cellProgress)
                else
                    size = 1 - easeOutCubic(cellProgress)
                end
                
                if size > 0 then
                    local w = cellW * size
                    local h = cellH * size
                    local cx = (c - 1) * cellW + cellW / 2
                    local cy = (r - 1) * cellH + cellH / 2
                    
                    -- add 1 pixel buffer to prevent subpixel seams
                    love.graphics.rectangle("fill", cx - w/2 - 0.5, cy - h/2 - 0.5, w + 1, h + 1)
                end
            end
        end
        love.graphics.setColor(1, 1, 1, 1)
    end
end

return TransitionManager
