local Driver = require("Tests.Driver")

-- Open the level and let it run a little, so there is something to wind back to
local function open(seconds)
    Driver.openLevel("BallDrop")
    local level = Driver.level("BallDrop")
    Driver.wait(seconds or 1)
    return level
end

local function die(level)
    level.ball:explode()
    Driver.waitUntil("rewinding to start", 3, function() return level.rewind.active end)
end

local function near(a, b, what, tolerance)
    assert(math.abs(a - b) <= (tolerance or 0.01), string.format("%s: expected %.3f, got %.3f", what, b, a))
end

local function countStars(level)
    return #level.gameMap.layers["Stars"].objects
end

return {
    { "the ball falls and the world turns with the crank", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        level.ball.ballCollider:setPosition(120, 200)
        level.ball.ballCollider:setLinearVelocity(0, 0)
        Driver.wait(0.5)
        assert(level.ball.ballY > 200, "the ball did not fall")
        Driver.hold("k")
        Driver.wait(0.5)
        assert(level.worldRotation > 0, "the world did not turn")
    end },
    { "the arrow points to the exit, whichever way the world is turned", function()
        local level = open(1)
        local cam = level.cam
        for _, turn in ipairs({ 0, math.pi / 2, math.pi, -math.pi / 2 }) do
            cam:rotateTo(turn)
            local x, y, rotation = level.exitArrow:place(cam)
            -- Where the exit really is on screen, as seen from the middle
            local ex, ey = cam:cameraCoords(120, level.successY)
            ex, ey = ex - love.graphics.getWidth() / 2, ey - love.graphics.getHeight() / 2
            local far = math.sqrt(ex * ex + ey * ey)
            near(x - 120, ex / far * 92, "arrow x", 0.1)
            near(y - 120, ey / far * 92, "arrow y", 0.1)
            near(-math.sin(rotation), ex / far, "arrow direction x")
            near(math.cos(rotation), ey / far, "arrow direction y")
        end
        -- Once the exit is on screen, the arrow stops just before it
        cam:rotateTo(0)
        cam:lookAt(120, level.successY - 50)
        local x, y = level.exitArrow:place(cam)
        near(x, 120, "arrow x at the exit", 0.1)
        near(y, 120 + 50 * cam.scale - 12, "arrow y at the exit", 0.1)
    end },
    { "reaching the bottom leads to loading the cannon", function()
        Driver.openLevel("BallDrop")
        local ball = Driver.level("BallDrop").ball
        ball.ballCollider:setPosition(196, 1735)
        Driver.waitForLevel("SoldierLoadCannon", 15)
    end },
    { "hitting an enemy loses, and Retry starts again", function()
        Driver.openLevel("BallDrop")
        local level = Driver.level("BallDrop")
        local x, y = level.enemies[1]:getPosition()
        level.ball.ballCollider:setPosition(x, y)
        Driver.waitUntil("rewinding to start", 5, function() return level.rewind.active end)
        Driver.tap("down")
        assert(level.isLost, "Down did not open the lost banner")
        Driver.wait(1)
        Driver.confirm()
        Driver.waitUntil("the level to restart", 5, function() return not level.isLost end)
        Driver.waitForLevel("BallDrop")
        assert(not level.ball.exploded, "the ball is still exploded after Retry")
    end },
    { "after dying, the crank winds everything back and F carries on", function()
        local level = open(1)
        Driver.hold("k")
        Driver.wait(0.3)
        Driver.release("k")
        local seen = {}
        for _ = 1, 120 do
            Driver.step()
            local body = level.ball.ballCollider.body
            local vx, vy = body:getLinearVelocity()
            table.insert(seen, {
                clock = level.rewind.clock, x = body:getX(), y = body:getY(), vx = vx, vy = vy,
                spike = level.spikeBlockCollider.body:getY(), hinge = level.hinge1.leafCollider.body:getAngle(),
                rotation = level.worldRotation,
            })
        end
        die(level)
        local stoppedAt = level.spikeBlockCollider.body:getY()
        Driver.wait(0.5)
        near(level.spikeBlockCollider.body:getY(), stoppedAt, "the spike block while stopped")

        Driver.holdUntil("j", "a second to be wound back", 3, function() return level.rewind.seconds >= 1 end)
        assert(not level.ball.exploded, "the ball did not come back")
        local shown = level.rewind.moments[level.rewind.current].time
        local before
        for _, moment in ipairs(seen) do
            if math.abs(moment.clock - shown) < 0.001 then before = moment end
        end
        assert(before, "the moment shown was never played")
        local body = level.ball.ballCollider.body
        local vx, vy = body:getLinearVelocity()
        near(body:getX(), before.x, "ball x")
        near(body:getY(), before.y, "ball y")
        near(vx, before.vx, "ball speed x", 0.1)
        near(vy, before.vy, "ball speed y", 0.1)
        near(level.worldRotation, before.rotation, "world rotation")
        near(level.spikeBlockCollider.body:getY(), before.spike, "spike block")
        near(level.hinge1.leafCollider.body:getAngle(), before.hinge, "hinge")

        Driver.tap("f")
        assert(not level.rewind.active and not level.ball.exploded, "F did not carry on")
        local clock = level.rewind.clock
        Driver.wait(0.5)
        assert(level.rewind.clock > clock, "the level is not running again")
    end },
    { "F always carries on, from at least half a second back", function()
        for _, taps in ipairs({ 0, 1, 2 }) do
            local level = open(2)
            local diedAt = level.rewind.clock
            die(level)
            for _ = 1, taps do Driver.tap("j") end
            Driver.hold("f")
            Driver.step()
            Driver.release("f")
            assert(not level.rewind.active, "F did nothing after " .. taps .. " taps of J")
            near(diedAt - level.rewind.clock, 0.5, "seconds back after " .. taps .. " taps of J", 0.02)
            Driver.wait(0.3)
            assert(not level.ball.exploded, "the ball exploded again")
        end
    end },
    { "rewinding stops at five seconds back and at the moment of death", function()
        local level = open(7)
        die(level)
        Driver.hold("j")
        Driver.wait(5)
        Driver.release("j")
        near(level.rewind.seconds, 5, "furthest back")
        Driver.holdUntil("k", "going forward again", 5, function() return level.rewind.seconds == 0 end)
        assert(level.rewind.active, "going forward carried on by itself")
    end },
    { "dying again after a rewind can still go back five seconds", function()
        local level = open(12)
        for _ = 1, 2 do
            die(level)
            Driver.holdUntil("j", "five seconds back", 5, function() return level.rewind.seconds == 5 end)
            Driver.tap("f")
            assert(not level.rewind.active, "F did not carry on")
        end
    end },
    { "rewinding gives stars back, and they can be collected again", function()
        local level = open(1)
        local function hitStar()
            local star = level.gameMap.layers["Stars"].objects[1]
            level.ball.ballCollider:setPosition(star.x + star.width / 2, star.y + star.height / 2)
            Driver.wait(0.1)
        end
        hitStar()
        assert(level.starsCollected == 1 and countStars(level) == 4, "the star was not collected")
        die(level)
        Driver.holdUntil("j", "the star to come back", 3, function() return level.starsCollected == 0 end)
        assert(countStars(level) == 5, "the star was not put back")
        Driver.holdUntil("k", "going forward again", 3, function() return level.rewind.seconds == 0 end)
        assert(level.starsCollected == 1 and countStars(level) == 4, "going forward did not take the star again")
        Driver.holdUntil("j", "a safe moment", 3, function() return level.rewind.seconds >= 0.6 end)
        Driver.tap("f")
        hitStar()
        assert(level.starsCollected == 1 and countStars(level) == 4, "the star could not be collected again")
    end },
    { "rewinding repairs the cut wire", function()
        local level = open(1)
        local blocker = level.blocker
        blocker:cutWire(blocker.wireAnchorX + 40, blocker.wireAnchorY)
        Driver.wait(1)
        local cutX = blocker.blocker.body:getX()
        die(level)
        Driver.holdUntil("j", "the wire to be whole", 3, function() return not blocker.isWireCut end)
        assert(blocker.wireJoint, "the wire does not hold the blocker")
        Driver.holdUntil("k", "going forward again", 3, function() return level.rewind.seconds == 0 end)
        assert(blocker.isWireCut and not blocker.wireJoint, "going forward did not cut the wire again")
        near(blocker.blocker.body:getX(), cutX, "blocker", 1)
        Driver.holdUntil("j", "the wire to be whole", 3, function() return not blocker.isWireCut end)
        Driver.tap("f")
        Driver.wait(1)
        near(blocker.blocker.body:getX(), blocker.blockerStartPosition.x, "blocker held by the wire", 2)
    end },
    { "every knob click counts when rewinding", function()
        local KY040 = require("Game.Input.KY040")
        local realUdp = KY040.udp
        local waiting = {}
        KY040.udp = { receive = function() return table.remove(waiting) end }
        local ok, message = pcall(function()
            local level = open(3)
            die(level)
            waiting = { "ENCODER_LEFT", "ENCODER_LEFT", "ENCODER_LEFT", "ENCODER_LEFT" }
            KY040:update()
            Driver.step()
            KY040:update()
            near(level.rewind.seconds, 0.6, "four clicks in one frame")
            waiting = { "ENCODER_BUTTON" }
            KY040:update()
            Driver.step()
            KY040:update()
            assert(not level.rewind.active, "pushing the knob did not carry on")
        end)
        KY040.udp = realUdp
        assert(ok, message)
    end },
    { "the ball stays in the middle of the screen while it falls and the world turns", function()
        local level = open(0.5)
        Driver.hold("k")
        for _ = 1, 90 do
            Driver.step()
            if level.ball.exploded then break end
            near(level.cam.x, level.ball.ballX, "camera x")
            near(level.cam.y, level.ball.ballY, "camera y")
        end
    end },
    { "each knob click turns the world 9 degrees, and every click counts", function()
        local KY040 = require("Game.Input.KY040")
        local realUdp = KY040.udp
        local waiting = {}
        KY040.udp = { receive = function() return table.remove(waiting) end }
        local ok, message = pcall(function()
            local level = open(0.5)
            for _, case in ipairs({ { "ENCODER_RIGHT", 1, 9 }, { "ENCODER_RIGHT", 3, 27 }, { "ENCODER_LEFT", 2, -18 } }) do
                local event, clicks, degrees = unpack(case)
                local before = level.worldRotation
                for i = 1, clicks do waiting[i] = event end
                KY040:update()
                Driver.step()
                KY040:update()
                near(math.deg(level.worldRotation - before), degrees, clicks .. " x " .. event)
            end
        end)
        KY040.udp = realUdp
        assert(ok, message)
    end },
    { "holding K turns the world a quarter turn a second", function()
        local level = open(0.5)
        Driver.hold("k")
        for _ = 1, 30 do Driver.step() end
        near(math.deg(level.worldRotation), 45, "degrees after half a second", 0.1)
    end },
    { "there are five stars to collect", function()
        assert(countStars(open(0.2)) == 5, "not five stars")
    end },
    { "turning the world over swings the heavy bar up, and it falls back slowly", function()
        local level = open(0.5)
        local bar = level.course.bar
        local function angle() return math.deg(bar.body:getAngle()) end
        assert(math.abs(angle()) < 3, "the bar is not resting flat: " .. angle())
        level.ball.ballCollider:setPosition(190, 200) -- out of the way, somewhere safe
        level.worldRotation = math.pi
        Driver.waitUntil("the bar to swing up", 4, function() return angle() < -70 end)
        level.worldRotation = 0
        Driver.wait(0.5)
        assert(angle() < -30, "the heavy bar fell too fast: " .. angle())
        Driver.waitUntil("the bar to close", 5, function() return angle() > -3 end)
    end },
    { "the minecart takes one hit for the ball", function()
        local level = open(0.5)
        local ball = level.ball.ballCollider
        ball:setPosition(192, 780)
        Driver.wait(0.1)
        assert(level.course.armored, "touching the cart did not put the ball in it")
        local x, y = level.enemies[1]:getPosition()
        ball:setPosition(x, y - 12)
        ball:setLinearVelocity(0, 100)
        Driver.waitUntil("the cart to blow up", 2, function() return not level.course.armored end)
        assert(not level.ball.exploded, "the ball exploded with the cart")
        Driver.wait(1.2)
        ball:setPosition(x, y - 12)
        ball:setLinearVelocity(0, 100)
        Driver.waitUntil("the ball to explode", 2, function() return level.ball.exploded end)
    end },
    { "the trapdoor gives way, and rewinding mends it", function()
        local level = open(1)
        level.ball.ballCollider:setPosition(122, 1606)
        level.ball.ballCollider:setLinearVelocity(0, 0)
        Driver.waitUntil("the trapdoor to open", 3, function() return not level.course.trapdoor.body:isActive() end)
        Driver.waitUntil("the spikes", 3, function() return level.rewind.active end)
        Driver.holdUntil("j", "the trapdoor to close", 6, function() return level.course.trapdoor.body:isActive() end)
    end },
}
