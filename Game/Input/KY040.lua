local socket = require("socket")

local KY040 = {}

-- UDP setup
KY040.udp = socket.udp()
KY040.udp:settimeout(0)  -- non-blocking
KY040.udp:setsockname("127.0.0.1", 5005)

-- State of encoder/buttons
KY040.state = {}
-- How many times each event arrived this frame. Fast turns send several clicks at once.
KY040.counts = {}

-- Update state from incoming UDP events
function KY040:update()
    -- Reset all state keys each frame
    for k,_ in pairs(self.state) do
        self.state[k] = false
    end
    self.counts = {}

    while true do
        local data, err = self.udp:receive()
        if not data then break end

        -- Dynamically set the event to true
        self.state[data] = true
        self.counts[data] = (self.counts[data] or 0) + 1
    end
end

-- Check if a specific event is pressed
function KY040:isEventPressed(eventName)
    return self.state[eventName] or false
end

function KY040:getCount(eventName)
    return self.counts[eventName] or 0
end

function KY040:close()
    if self.udp then
        self.udp:close()
    end
end

return KY040
