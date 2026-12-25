-- The AS5600 magnetic angle sensor on the crank, read by Game/Services/AS5600.py
local socket = require("socket")

local AS5600 = {}

-- UDP setup. A port of its own, because KY040.lua takes everything that arrives on 5005
AS5600.udp = socket.udp()
AS5600.udp:settimeout(0)  -- non-blocking
AS5600.udp:setsockname("127.0.0.1", 5006)

local RADIANS_PER_COUNT = 2 * math.pi / 4096

-- Radians the crank has turned since the last call, clockwise positive. 0 without a sensor.
function AS5600:takeTurn()
    local counts = 0
    while self.udp do
        local message = self.udp:receive()
        if not message then break end

        -- Each message holds the total since the service started, so a lost one loses no turn
        local run, total = message:match("^AS5600 (%d+) (%-?%d+)$")
        if run then
            total = tonumber(total)
            -- A restarted service counts from zero again, which is not a turn
            if run == self.run then counts = counts + total - self.total end
            self.run, self.total = run, total
        end
    end
    return counts * RADIANS_PER_COUNT
end

function AS5600:close()
    if self.udp then
        self.udp:close()
        self.udp = nil
    end
end

return AS5600
