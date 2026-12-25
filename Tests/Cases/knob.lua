local Driver = require("Tests.Driver")
local InputManager = require("Game.Input.InputManager")

-- Run `body` with the AS5600's messages coming from a list instead of port 5006
local function withSensor(body)
    local AS5600 = require("Game.Input.AS5600")
    local real = AS5600.udp
    local waiting = {}
    AS5600.udp = { receive = function() return table.remove(waiting, 1) end }
    AS5600.run = nil
    local function send(...)
        for _, message in ipairs({ ... }) do table.insert(waiting, message) end
    end
    local ok, problem = pcall(body, AS5600, send)
    AS5600.udp, AS5600.run = real, nil
    InputManager.sensorTurn = 0
    assert(ok, problem)
end

return {
    { "the AS5600 turns the crank by what changed since the last message", function()
        withSensor(function(sensor, send)
            send("AS5600 7 100")
            assert(sensor:takeTurn() == 0, "the first message is where counting starts")
            send("AS5600 7 612", "AS5600 7 1124")
            assert(math.abs(sensor:takeTurn() - math.pi / 2) < 1e-6, "1024 counts are a quarter turn")
            send("AS5600 7 612")
            assert(math.abs(sensor:takeTurn() + math.pi / 4) < 1e-6, "turning back is negative")
            send("AS5600 8 0", "not a message")
            assert(sensor:takeTurn() == 0, "a restarted service is not a turn")
        end)
    end },
    { "a turn of the AS5600 reaches the game", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        withSensor(function(sensor, send)
            -- The real controls are swapped out while testing, so read the sensor as they would
            local peripherals = InputManager.HandlePeripherals
            InputManager.HandlePeripherals = function() InputManager.sensorTurn = sensor:takeTurn() end
            send("AS5600 1 0")
            Driver.step()
            send("AS5600 1 1024")
            local before = level.worldRotation
            Driver.step()
            InputManager.HandlePeripherals = peripherals
            assert(math.abs(level.worldRotation - before - math.pi / 4) < 1e-6, "a quarter turn of the crank")
        end)
    end },
}
