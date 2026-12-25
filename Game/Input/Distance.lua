-- How far the player's face is, from the VL53L0X distance sensor (Game/Services/VL53L0X.py).
-- Distance.read() is millimetres, or nil without a sensor or when its last message is old.
local socket = require("socket")

local Distance = {}

Distance.udp = socket.udp()
Distance.udp:settimeout(0)
Distance.udp:setsockname("127.0.0.1", 5007)

function Distance.read()
    while true do
        local message = Distance.udp:receive()
        if not message then break end
        local millimetres = tonumber(message:match("^DIST (%d+)$"))
        if millimetres then
            Distance.value, Distance.at = millimetres, love.timer.getTime()
        end
    end
    if Distance.at and love.timer.getTime() - Distance.at < 0.5 then
        return Distance.value
    end
end

return Distance
