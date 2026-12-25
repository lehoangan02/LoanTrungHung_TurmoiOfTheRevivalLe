-- Points to the finish line from near the edge of the screen, on whichever side it is once the world has turned
local ExitArrow = {}
ExitArrow.__index = ExitArrow

ExitArrow.RADIUS = 92 -- from the middle of the 240x240 screen
ExitArrow.STOP_BEFORE = 12 -- how close it gets to the finish line itself
local BOB = 2

function ExitArrow.new(exitX, exitY)
    local image = love.graphics.newImage("Resources/Images/ExitArrow.png")
    image:setFilter("nearest", "nearest")
    return setmetatable({ exitX = exitX, exitY = exitY, image = image }, ExitArrow)
end

-- Position on the 240x240 screen and rotation. The picture points down, so straight down is 0.
function ExitArrow:place(cam)
    local dx, dy = self.exitX - cam.x, self.exitY - cam.y
    local angle = math.atan2(dy, dx) + cam.rot
    local distance = math.sqrt(dx * dx + dy * dy) * cam.scale
    local radius = math.max(0, math.min(ExitArrow.RADIUS, distance - ExitArrow.STOP_BEFORE))
    return BASE_W / 2 + math.cos(angle) * radius, BASE_H / 2 + math.sin(angle) * radius, angle - math.pi / 2
end

function ExitArrow:draw(cam, scale, offsetX, offsetY)
    local x, y, rotation = self:place(cam)
    local bob = math.sin(love.timer.getTime() * 5) * BOB
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        self.image,
        offsetX + (x - math.sin(rotation) * bob) * scale, offsetY + (y + math.cos(rotation) * bob) * scale,
        rotation, scale, scale,
        self.image:getWidth() / 2, self.image:getHeight() / 2
    )
end

return ExitArrow
