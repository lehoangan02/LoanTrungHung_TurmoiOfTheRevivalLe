-- Hoàng Đình Ái's beard: a short chain of points that hangs from his chin, trails behind him when he rides
-- and swings on when he stops. The points live in map coordinates, so his own movement is what drags it.
local Beard = {}
Beard.__index = Beard

local LINKS, LINK = 6, 3 -- links in the chain, and the length of each in pixels
local GRAVITY, KEEP = 260, 0.03 -- pull downwards, and the share of speed left after a second
local STEP = 1 / 60

function Beard.new(x, y)
    local self = setmetatable({ left = 0 }, Beard)
    for i = 0, LINKS do self[i] = { x = x, y = y + i * LINK, px = x, py = y + i * LINK } end
    return self
end

function Beard:update(dt, x, y)
    -- He was put somewhere else, not ridden there: hang straight again
    if (x - self[0].x) ^ 2 + (y - self[0].y) ^ 2 > 60 ^ 2 then
        for i, p in pairs(Beard.new(x, y)) do self[i] = p end
    end
    self.left = math.min(self.left + dt, 0.1)
    local fromX, fromY = self[0].x, self[0].y
    local steps = math.floor(self.left / STEP + 0.001)
    self.left = math.max(0, self.left - steps * STEP)
    local keep = KEEP ^ STEP
    for step = 1, steps do
        self[0].x, self[0].y = fromX + (x - fromX) * step / steps, fromY + (y - fromY) * step / steps
        for i = 1, LINKS do
            local p = self[i]
            local vx, vy = (p.x - p.px) * keep, (p.y - p.py) * keep
            p.px, p.py = p.x, p.y
            p.x, p.y = p.x + vx, p.y + vy + GRAVITY * STEP * STEP
        end
        for _ = 1, 4 do
            for i = 1, LINKS do
                local a, b = self[i - 1], self[i]
                local dx, dy = b.x - a.x, b.y - a.y
                local far = math.max(0.001, math.sqrt(dx * dx + dy * dy))
                local off = (far - LINK) / far
                if i == 1 then
                    b.x, b.y = b.x - dx * off, b.y - dy * off
                else
                    a.x, a.y = a.x + dx * off / 2, a.y + dy * off / 2
                    b.x, b.y = b.x - dx * off / 2, b.y - dy * off / 2
                end
            end
        end
    end
end

function Beard:draw(set)
    -- Outline first, then the hair, thinner towards the tip
    for _, pass in ipairs({ { 0x000000, 2 }, { 0xf4f1e6, 0 } }) do
        set(pass[1])
        for i = 1, LINKS do
            local a, b = self[i - 1], self[i]
            local width = 5 * (1 - (i - 1) / LINKS) + 1 + pass[2]
            love.graphics.setLineWidth(width)
            love.graphics.line(a.x, a.y, b.x, b.y)
            love.graphics.circle("fill", b.x, b.y, width / 2)
        end
    end
    love.graphics.setLineWidth(1)
end

return Beard
