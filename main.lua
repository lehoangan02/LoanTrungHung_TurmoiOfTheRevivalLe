local Main = {}

BASE_W = 240
BASE_H = 240

-- The Raspberry Pi drives a 240x240 screen. Desktops get a window three times that size.
local function windowScale()
    local model = io.open("/proc/device-tree/model", "r")
    if not model then return 3 end
    local name = model:read("*a")
    model:close()
    return name:find("Raspberry Pi") and 1 or 3
end

function love.load(args)
    love.window.setTitle("Turmoi of The Revival Le")
    local scale = windowScale()
    love.window.setMode(BASE_W * scale, BASE_H * scale, { highdpi = true, resizable = true })
    
    GameManager = require("Game.GameManager")

    GameManager.windowWidth, GameManager.windowHeight = love.graphics.getDimensions()

    
    Main.gameManager = GameManager.new()
    Main.gameManager:start()

    -- "love . play balldrop", "love . test": see Tests/README.md
    if args[1] then
        require("Tests.Commands").run(args)
    end

    if not args[1] or args[1] == "play" then
        require("Game.Debug.DebugMenu").install()
    end
end

function love.resize(w, h)
    GameManager.windowWidth = w
    GameManager.windowHeight = h
end

function love.update(dt)
    require("Game.Debug.DebugMenu").update()
    Main.gameManager:update(dt)
end

function love.draw()
    love.graphics.push()
    Main.gameManager:draw(GameManager.windowWidth, GameManager.windowHeight)
    love.graphics.pop()
end

function love.quit()
    local KY040 = require("Game.Input.KY040")
    if KY040.close then
        KY040:close()
    end
    require("Game.Input.AS5600"):close()
end

-- function love.load()
--     love.physics.setMeter(64)

--     gravityStrength = 5 * 64
--     world = love.physics.newWorld(0, gravityStrength, true)

--     left = love.physics.newBody(world, 300, 300, "kinematic")
--     leftShape = love.physics.newRectangleShape(20, 120)
--     love.physics.newFixture(left, leftShape)

--     right = love.physics.newBody(world, 360, 300, "dynamic")
--     rightShape = love.physics.newRectangleShape(120, 20)
--     love.physics.newFixture(right, rightShape, 2)

--     hinge = love.physics.newRevoluteJoint(
--         left,
--         right,
--         320,
--         300,
--         false
--     )

--     hinge:setMotorEnabled(true)
--     hinge:setMaxMotorTorque(20000)

--     springK = 30
--     damping = 4
-- end

-- function love.update(dt)
--     local speed = 300
--     local x, y = left:getPosition()

--     if love.keyboard.isDown("w") then y = y - speed * dt end
--     if love.keyboard.isDown("s") then y = y + speed * dt end

--     left:setPosition(x, y)

--     local angle = hinge:getJointAngle()
--     local angVel = hinge:getJointSpeed()

--     hinge:setMotorSpeed(-springK * angle - damping * angVel)

--     world:update(dt)
-- end

-- function love.keypressed(key)
--     if key == "1" then
--         world:setGravity(0, gravityStrength)
--     end

--     if key == "2" then
--         world:setGravity(0, -gravityStrength)
--     end

--     if key == "r" then
--         left:setTransform(300, 300, 0)
--         right:setTransform(360, 300, 0)
--         right:setLinearVelocity(0, 0)
--         right:setAngularVelocity(0)
--     end
-- end

-- function love.draw()
--     drawBody(left, leftShape)
--     drawBody(right, rightShape)

--     love.graphics.setColor(1, 0, 0)
--     love.graphics.circle("fill", 320, 300, 4)
--     love.graphics.setColor(1, 1, 1)

--     love.graphics.print(
--         "W / S : move left bar\n1 : gravity down\n2 : gravity up\nSpring hinge (strong)",
--         10,
--         10
--     )
-- end

-- function drawBody(body, shape)
--     love.graphics.polygon(
--         "line",
--         body:getWorldPoints(shape:getPoints())
--     )
-- end
