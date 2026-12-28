-- Thăng Long, 1592. Hoàng Đình Ái can only ride in circles, like the hero of CatchaDiablos.
-- Button up: the horse stands still and the crank swings the ring around it.
-- Button held: the ring stays put and the crank rides the horse along it, leaving a trail. Cranking back
-- unwinds the trail. A whole lap cuts down everyone inside the ring (see Strike.lua).
-- Aiming turns with the crank one for one, but a lap takes three crank turns, measured from video of the
-- real game. The camera holds still while riding and glides back to the horse on letting go.
-- The button is F (or W A S D, a gamepad button, or the knob pushed in).
--
-- The level is several screens long and tall (see Map.lua). The middle of the ring stays on dry ground, but the horse can
-- ride through the mud and shallow water at the edge. The Mạc hold in groups and fall back to the next group, at last
-- into the fort. Its west gate shuts behind the horse. When everyone inside is dead the east gate opens, and riding out to
-- the river wins.
--
-- A lap round a crate breaks it, round kegs lights a fuse, and round pots lets out a cloud. A gunner's shot sets off kegs
-- and pots at once. Clouds and caltrops slow the horse and stun men; the iron spikes wound him.
--
-- Spearmen hurt him if he touches them, gunners shoot, throwers lob pots and horsemen charge.
-- The captain's armor turns the blade until two blasts or clouds have broken it.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")
local Map = require("Game.Levels.ThangLong.Map")
local Art = require("Game.Levels.ThangLong.Art")
local Beard = require("Game.Levels.ThangLong.Beard")
local Strike = require("Game.Levels.ThangLong.Strike")

local Level = Kit.new(LevelEnum.ThangLong, "Thăng Long, 1592",
    "Ride down the fleeing Mạc. Crank to aim, hold F and crank to ride. Close the circle to strike.")

Level.RADIUS = 38
Level.CRANK_PER_LAP = 3
Level.CRANK_WHEN_SLOWED = 5
-- The blast is smaller than the ring, so a lap with the kegs in the middle is safe. The cloud is larger, so it
-- catches the men a lap just missed.
Level.FUSE, Level.BLAST = 1, 32
Level.CLOUD, Level.CLOUD_TIME = 48, 4
local PRICKED = 2 -- how long caltrops stop a man, once for each scatter
local SHOT_SPEED, AIM_TIME, SHOT_RANGE = 65, 0.9, 150
local FLEE_SPEED, STARTLE_TIME = 34, 0.8
-- A thrower lobs a pot over anything at where the horse is standing. Its cloud is smaller than one from the four pots.
local THROW_WINDUP, THROW_TIME, THROW_NEAR, THROW_FAR, THROW_CLOUD = 0.8, 0.9, 45, 145, 32
-- A horseman rears, then charges. He turns slowly, so he comes in a wide arc and can be led onto stakes and
-- caltrops. After a charge he has to rest, and that is the time to ride round him.
local CHARGE_WINDUP, CHARGE_SPEED, CHARGE_TURN, CHARGE_TIME, CHARGE_RANGE = 0.9, 95, 1.5, 2.4, 170
local REST, CRASHED, HORSE_PRICKED, HORSE_FLEE = 1.8, 2.5, 3, 60
-- Where each group makes its stand, in the map's units, and who is in it
local STANDS = { { 5.2, 4.9, "spear", "spear", "gun" }, { 7.6, 4.1, "spear", "spear", "spear", "gun" },
    { 10.3, 3.7, "spear", "spear", "gun" }, { 12.7, 4.1, "spear", "spear", "pot", "gun" },
    { 15.7, 4.2, "spear", "spear", "pot", "gun" }, { 22.0, 4.1, "spear", "spear", "gun" },
    { 30.9, 4.1, "spear", "spear", "spear", "pot", "gun" } }
-- Horsemen: the group they belong to and where they wait. They hold on until the horse is well past.
local HORSEMEN = { { 6, 20.45, 5.2 }, { 6, 20.45, 2.95 }, { 7, 33.6, 4.1 } }
local HORSEMAN_HOLDS = 200
local GUNS_AT_ONCE = 2 -- the men who fell back crowd the courtyard, so their gunners take turns
-- The captain walks from set to set of kegs and pots in the courtyard, close enough for each to reach him. He turns slowly
-- and fires a wide spread, which can set them off too. A set that is used up is replaced while he still has armor, so
-- there is always a way to break it.
local BEAT = { { 29.6, 4.9 }, { 32.2, 4.9 }, { 32.2, 3.3 }, { 29.6, 3.3 } }
local CAPTAIN_ARMOR, CAPTAIN_WALK, CAPTAIN_PAUSE, CAPTAIN_TURN = 2, 24, 1.5, 0.9
local CAPTAIN_AIM, CAPTAIN_RANGE, CAPTAIN_SPREAD, CAPTAIN_PELLETS = 1.3, 150, 0.42, 5
local SHAKEN, FRESH = 2.5, 8
-- Where Retry starts once the horse has got there: the place, and the first group still standing
local RESTARTS = { road = { 14.5, 4.6, 5 }, fort = { 27.6, 4.1, #STANDS } }
local ROAD, INSIDE = Map.at(14.4, 0), Map.doors.west.x + Map.doors.west.w + 24
local RIVER = Map.exit[1] - 30

local function isHeld()
    if InputManager:isKnobButtonHeld() or love.keyboard.isDown("f", "w", "a", "s", "d") then return true end
    local pad = love.joystick.getJoysticks()[1]
    return pad ~= nil and pad:isGamepad() and pad:isGamepadDown("a", "b", "x", "y")
end

-- Whether something stands between two points
-- (lowToo = false: low stakes do not count)
local function hidden(breakables, x1, y1, x2, y2, lowToo)
    local steps = math.max(1, math.ceil(Kit.distance(x1, y1, x2, y2) / 4))
    for i = 0, steps do
        local x, y = x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps
        local solid = Map.hit(Map.solids, x, y, 0)
        if solid and (lowToo ~= false or solid.kind ~= "cuma") then return true end
        if lowToo ~= false and Map.hit(breakables, x, y, 0) then return true end
    end
    return false
end

-- The `number`th free spot round the middle of a stand, spiralling out so nobody shares one
local function spot(x, y, number)
    local found = 0
    for i = 0, 400 do
        local a, r = i * 2.4, 13 * math.sqrt(i)
        local sx, sy = x + math.cos(a) * r, y + math.sin(a) * r
        if Map.canStand(sx, sy) then
            found = found + 1
            if found == number then return sx, sy end
        end
    end
    return x, y
end

function Level:reset()
    self.hearts = 3
    if not self.retrying then self.reached = nil end
    local restart = RESTARTS[self.reached]
    local first = restart and restart[3] or 1
    self.x, self.y = Map.start[1], Map.start[2]
    if restart then self.x, self.y = Map.at(restart[1], restart[2]) end
    self.aim = 0 -- the direction from the horse to the middle of the ring
    self.riding = false
    self.lap = 0 -- radians ridden from where the trail starts
    self.way = 1 -- which way round the horse last rode
    self.facing = 1
    self.killed, self.fled = 0, 0
    self.enemies, self.shots, self.strikes, self.clouds, self.pots = {}, {}, {}, {}, {}
    self.breakables = Map.newBreakables()
    self.fresh = {} -- kegs and pots on their way to replace used ones
    self.shut, self.open = false, false -- the west gate behind him, and the east gate to the river
    self.eastGate = self:door("east", 1)
    self.stands = {}
    for group, stand in ipairs(STANDS) do
        local x, y = Map.at(stand[1], stand[2])
        self.stands[group] = { x = x, y = y }
        for i = 1, group < first and 0 or #stand - 2 do
            local ex, ey = spot(x, y, i)
            table.insert(self.enemies, { x = ex, y = ey, group = group, kind = stand[i + 2],
                reload = 2 + love.math.random() * 3, stunned = 0,
                patch = Map.patchAt(ex, ey) }) -- they know the caltrops they stand among
        end
    end
    for _, one in ipairs(HORSEMEN) do
        local x, y = Map.at(one[2], one[3])
        if one[1] >= first then
            table.insert(self.enemies, { x = x, y = y, group = one[1], kind = "horse", facing = -1, stunned = 0, rest = 0,
                reload = 0.5 + love.math.random(), patch = Map.patchAt(x, y) })
        end
    end
    local cx, cy = Map.at(BEAT[2][1], BEAT[2][2])
    table.insert(self.enemies, { x = cx, y = cy, group = #STANDS, kind = "captain", facing = -1, heading = math.pi, stunned = 0,
        reload = 1.5, armor = CAPTAIN_ARMOR, beat = 3, pause = CAPTAIN_PAUSE })
    for _, stand in ipairs(self.stands) do stand.way = Map.wayTo(stand.x, stand.y) end
    self.beard = Beard.new(Art.chin(self.x, self.y, self.facing))
    self.blade = -math.pi / 2 -- where the long đao points
    self.camera = nil
    self:follow(1)
    if self.reached == "fort" then self:shutFort(1) end
end

-- Hang one of the fort's gates. shut: 1 closed, 0 still open and about to swing shut
function Level:door(side, shut)
    local at = Map.doors[side]
    local door = { kind = "door", x = at.x, y = at.y, w = at.w, h = at.h, shut = shut }
    table.insert(self.breakables, door)
    return door
end

-- The west gate shuts behind the horse. Whoever is still outside gives up the fight and runs off.
function Level:shutFort(shut)
    self.shut, self.reached = true, "fort"
    local door = self:door("west", shut)
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if enemy.x < door.x then
            if self:onScreen(enemy.x, enemy.y) then
                enemy.lost, enemy.aiming, enemy.charge = true, nil, nil
            else
                table.remove(self.enemies, i)
                self.fled = self.fled + 1
            end
        end
    end
end

-- How many men are still in the fight
function Level:left()
    local count = 0
    for _, enemy in ipairs(self.enemies) do
        if not enemy.lost then count = count + 1 end
    end
    return count
end

-- A blast or a cloud breaks one of the captain's two plates and shakes him
function Level:crack(captain)
    captain.armor = captain.armor - 1
    captain.stunned = math.max(captain.stunned, SHAKEN)
    Sfx.play("crack")
    self:say(captain.armor > 0 and "His armor is cracking. Once more!" or "His armor is broken. Close the circle!", 2.5)
end

function Level:center()
    return self.x + math.cos(self.aim) * Level.RADIUS, self.y + math.sin(self.aim) * Level.RADIUS
end

-- Whether the middle of the ring would leave the dry ground
function Level:blocked(aim)
    return not Map.dry(self.x + math.cos(aim) * Level.RADIUS, self.y + math.sin(aim) * Level.RADIUS)
end

-- Swing the ring `turn` radians round the horse. It stops at the banks.
function Level:swing(turn)
    local steps = math.ceil(math.abs(turn) / 0.05)
    for _ = 1, steps do
        local aim = self.aim + turn / steps
        if self:blocked(aim) then return end
        self.aim = aim
    end
end

-- Take everyone within `radius` of a point off the field. Returns them, and the captain if his armor saved him.
function Level:kill(x, y, radius)
    local victims, saved = {}, nil
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if Kit.distance(enemy.x, enemy.y, x, y) < radius then
            if (enemy.armor or 0) > 0 then
                saved = enemy
            else
                table.insert(victims, table.remove(self.enemies, i))
            end
        end
    end
    self.killed = self.killed + #victims
    return victims, saved
end

local function middle(r) return r.x + r.w / 2, r.y + r.h / 2 end

-- Break a crate or pots, or set off kegs
function Level:smash(thing)
    for i, other in ipairs(self.breakables) do
        if other == thing then table.remove(self.breakables, i) end
    end
    local x, y = middle(thing)
    if self.shut and thing.kind ~= "crate" and x > INSIDE then
        table.insert(self.fresh, { kind = thing.kind, x = thing.x, y = thing.y, w = thing.w, h = thing.h, wait = FRESH, drop = 1 })
    end
    if thing.kind == "kegs" then
        local victims, saved = self:kill(x, y, Level.BLAST)
        table.insert(self.strikes, Strike.blast(x, y, Level.BLAST, victims))
        if saved then self:crack(saved) end
        Sfx.play("boom")
        self:shake(4)
        if Kit.distance(x, y, self.x, self.y) < Level.BLAST then self:hurt("Blown up!") end
    elseif thing.kind == "pots" then
        table.insert(self.clouds, { x = x, y = y, age = 0 })
        Sfx.play("crack")
    end
end

function Level:inCloud(x, y)
    for _, cloud in ipairs(self.clouds) do
        if Kit.distance(x, y, cloud.x, cloud.y) < (cloud.radius or Level.CLOUD) then return true end
    end
    return false
end

function Level:slowed()
    return self:inCloud(self.x, self.y) or Map.patchAt(self.x, self.y) ~= nil
end

function Level:strike()
    local cx, cy = self:center()
    local victims, saved = self:kill(cx, cy, Level.RADIUS - 2)
    if saved then
        Sfx.play("click")
        self:say("His armor turns the blade. Use the kegs and pots.", 2.5)
    end
    for i = #self.breakables, 1, -1 do
        local thing = self.breakables[i]
        local x, y = middle(thing)
        if thing.kind ~= "door" and Kit.distance(x, y, cx, cy) < Level.RADIUS - 2 then
            if thing.kind == "kegs" then
                thing.fuse = thing.fuse or Level.FUSE
            else
                self:smash(thing)
            end
        end
    end
    table.insert(self.strikes, Strike.new(cx, cy, Level.RADIUS, self.aim + math.pi, self.way, victims))
    Sfx.play("slash")
end

-- Ride `turn` radians round the ring. Water, walls, fences and crates stop the horse, and iron spikes wound him.
-- He rides through kegs and pots.
function Level:ride(turn)
    local cx, cy = self:center()
    -- In small steps, so a fast turn cannot cut through a fence
    local steps = math.ceil(math.abs(turn) / 0.1)
    for _ = 1, steps do
        local aim = self.aim + turn / steps
        local x, y = cx - math.cos(aim) * Level.RADIUS, cy - math.sin(aim) * Level.RADIUS
        if not Map.canRide(x, y, self.breakables) then
            if Map.spiked(x, y) then self:hurt("Onto the spikes!") end
            return
        end
        if math.abs(x - self.x) > 0.3 then self.facing = x > self.x and 1 or -1 end
        self.x, self.y, self.aim = x, y, aim
        self.way = turn > 0 and 1 or -1
        self.lap = self.lap + turn / steps
        if math.abs(self.lap) >= 2 * math.pi then
            self.lap = self.lap - (self.lap > 0 and 2 or -2) * math.pi
            self:strike()
        end
    end
end

function Level:follow(amount)
    -- More of the screen lies ahead of the horse than behind it
    local x = math.max(0, math.min(Map.width - 240, self.x - 90))
    local y = math.max(0, math.min(Map.height - 240, self.y - 125))
    self.camera = self.camera or { x = x, y = y }
    self.camera.x = self.camera.x + (x - self.camera.x) * amount
    self.camera.y = self.camera.y + (y - self.camera.y) * amount
end

function Level:onScreen(x, y)
    local sx, sy = x - self.camera.x, y - self.camera.y
    return sx > 0 and sx < 240 and sy > 0 and sy < 240
end

-- How far into the wind-up before a strike, from 0 to 1, over the last quarter of a lap
function Level:windUp()
    return math.max(0, math.abs(self.lap) / (2 * math.pi) - 0.75) * 4
end

-- Point the long đao: up at rest, over the ring while riding, drawn back as the circle is about to close, and
-- all the way round in a strike
function Level:pointBlade(dt)
    for _, strike in ipairs(self.strikes) do
        if strike:swinging() then
            self.blade = strike:angle()
            return
        end
    end
    local to = self.riding and self.aim - self.way * (0.9 + 1.5 * self:windUp()) or -math.pi / 2
    local off = (to - self.blade + math.pi) % (2 * math.pi) - math.pi
    self.blade = self.blade + off * math.min(1, dt * 12)
end

function Level:step(dt)
    for i = #self.strikes, 1, -1 do
        local strike = self.strikes[i]
        local hit = strike:update(dt)
        if hit > 0 then
            Sfx.play("thud")
            self:shake(2)
        end
        if strike:finished() then table.remove(self.strikes, i) end
    end
    self:pointBlade(dt)
    local last = self.strikes[#self.strikes]
    if last and last:holding() then return end -- the moment of stillness before the blade lands

    local riding = isHeld()
    if riding ~= self.riding then
        self.riding = riding
        self.lap = 0 -- letting go rubs the trail out; holding starts a new one here
    end

    local turn = InputManager.crankTurn
    if riding then
        -- J and K stand in for a fast crank, so they are not geared down
        local keys = (love.keyboard.isDown("k") and 1 or 0) - (love.keyboard.isDown("j") and 1 or 0)
        local keyTurn = keys * math.pi * dt
        local gear = self:slowed() and Level.CRANK_WHEN_SLOWED or Level.CRANK_PER_LAP
        self:ride((turn - keyTurn) / gear + keyTurn * Level.CRANK_PER_LAP / gear)
    else
        self:swing(turn)
        self:follow(math.min(1, dt * 10))
    end
    self.beard:update(dt, Art.chin(self.x, self.y, self.facing))

    for i = #self.clouds, 1, -1 do
        local cloud = self.clouds[i]
        cloud.age = cloud.age + dt
        for _, enemy in ipairs(self.enemies) do -- each cloud breaks one plate
            if (enemy.armor or 0) > 0 and not cloud.cracked
                and Kit.distance(enemy.x, enemy.y, cloud.x, cloud.y) < (cloud.radius or Level.CLOUD) then
                cloud.cracked = true
                self:crack(enemy)
            end
        end
        if cloud.age > Level.CLOUD_TIME then table.remove(self.clouds, i) end
    end
    for i = #self.pots, 1, -1 do
        local pot = self.pots[i]
        pot.age = pot.age + dt
        if pot.age >= THROW_TIME then
            table.remove(self.pots, i)
            table.insert(self.clouds, { x = pot.x2, y = pot.y2, age = 0, radius = THROW_CLOUD })
            Sfx.play("crack")
        end
    end
    for i = #self.breakables, 1, -1 do
        local thing = self.breakables[i]
        if thing.fuse then
            thing.fuse = thing.fuse - dt
            if thing.fuse <= 0 then self:smash(thing) end
        end
    end

    self:runFort(dt)

    for group = 1, self.shut and 0 or #STANDS - 1 do self:startle(group) end
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        self:moveSoldier(enemy, dt)
        if enemy.gone then
            table.remove(self.enemies, i)
            self.fled = self.fled + 1
        end
    end

    for i = #self.shots, 1, -1 do
        local shot = self.shots[i]
        shot.x, shot.y = shot.x + shot.vx * dt, shot.y + shot.vy * dt
        local thing = Map.hit(self.breakables, shot.x, shot.y, 0)
        if Kit.distance(shot.x, shot.y, self.x, self.y) < 7 and self:hurt("Unhorsed!") then
            table.remove(self.shots, i)
        elseif not Map.dry(shot.x, shot.y, 80) or Map.hit(Map.solids, shot.x, shot.y, 0)
            or thing then
            table.remove(self.shots, i)
            if thing and thing.kind ~= "crate" and thing.kind ~= "door" then self:smash(thing) end
        end
    end

    if self.open and self.x > RIVER then self:win("You reached the river!") end
end

-- The restart points, the fort's gates, and fresh kegs and pots in the courtyard
function Level:runFort(dt)
    if not self.reached and self.x > ROAD then
        self.reached = "road"
        self:say("The stone road. If you fall, you start again from here.", 2.5)
    end
    local f = Map.fort
    local _, top = Map.at(0, f.top)
    local _, bottom = Map.at(0, f.bottom)
    if not self.shut and self.x > INSIDE and self.x < Map.doors.east.x and self.y > top and self.y < bottom then
        self:shutFort(0)
        Sfx.play("thud")
        self:say("The gate shuts behind you. Cut them all down.", 2.5)
    end
    if self.shut and not self.open and self:left() == 0 then
        self.open = true
        Sfx.play("gong")
        self:say("The east gate is open. Ride for the river!", 3)
    end
    for i = #self.breakables, 1, -1 do
        local thing = self.breakables[i]
        if thing.kind == "door" then
            local opening = thing == self.eastGate and self.open
            thing.shut = math.max(0, math.min(1, thing.shut + (opening and -1.5 or 3) * dt))
            if opening and thing.shut == 0 then table.remove(self.breakables, i) end
        elseif thing.drop then
            thing.drop = thing.drop > 0 and math.max(0, thing.drop - dt * 2.5) or nil
        end
    end
    local armored = false
    for _, enemy in ipairs(self.enemies) do armored = armored or (enemy.armor or 0) > 0 end
    for i = #self.fresh, 1, -1 do
        local thing = self.fresh[i]
        thing.wait = thing.wait - dt
        if thing.wait <= 0 then
            table.remove(self.fresh, i)
            if armored then table.insert(self.breakables, thing) end
        end
    end
end

-- A group breaks when the horse gets past it or comes close, and falls back to the next stand
function Level:startle(group)
    local past = self.x - self.stands[group].x
    local near = past > 40
    for _, enemy in ipairs(self.enemies) do
        if enemy.group == group and not enemy.to and enemy.kind ~= "horse" and Kit.distance(enemy.x, enemy.y, self.x, self.y) < 50 then
            near = true
        end
    end
    if not near then return end
    local stand = self.stands[group + 1]
    local count = 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.group == group + 1 then count = count + 1 end
    end
    for _, enemy in ipairs(self.enemies) do
        local holds = enemy.kind == "horse" and (past < HORSEMAN_HOLDS or enemy.charge or enemy.aiming)
        if enemy.group == group and not enemy.to and not holds then
            count = count + 1
            enemy.group = group + 1
            enemy.way = stand.way
            enemy.to = { spot(stand.x, stand.y, count) }
            enemy.startled, enemy.aiming, enemy.there = STARTLE_TIME, nil, nil
        end
    end
end

-- Whether another horseman is already coming, so that they take turns
function Level:underCharge()
    for _, enemy in ipairs(self.enemies) do
        if enemy.kind == "horse" and (enemy.charge or enemy.aiming) then return true end
    end
    return false
end

function Level:moveHorseman(enemy, dt)
    local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    local toHorse = math.atan2(self.y - enemy.y, self.x - enemy.x)
    if enemy.charge then
        enemy.charge = enemy.charge - dt
        if far > 30 then -- too close to turn any more: he goes on past
            local off = (toHorse - enemy.heading + math.pi) % (2 * math.pi) - math.pi
            enemy.heading = enemy.heading + math.max(-CHARGE_TURN * dt, math.min(CHARGE_TURN * dt, off))
        end
        local x = enemy.x + math.cos(enemy.heading) * CHARGE_SPEED * dt
        local y = enemy.y + math.sin(enemy.heading) * CHARGE_SPEED * dt
        enemy.facing = math.cos(enemy.heading) > 0 and 1 or -1
        if Map.canRide(x, y, self.breakables) then
            enemy.x, enemy.y = x, y
            if not Map.patchAt(x, y) then enemy.patch = nil end -- caltrops catch him every time
        else
            enemy.charge = nil
            enemy.rest = REST
            if Map.dry(x, y, Map.EDGE) then -- into a fence, a wall or the stakes, not just to the water
                enemy.stunned = CRASHED
                Sfx.play("thud")
            end
            return
        end
        local hit = far < 12 and self:hurt("Ridden down!")
        if hit or enemy.charge <= 0 then enemy.charge, enemy.rest = nil, REST end
    elseif enemy.rest > 0 then
        enemy.rest = enemy.rest - dt
    elseif enemy.aiming then
        enemy.aiming = enemy.aiming - dt
        enemy.heading = toHorse
        enemy.facing = self.x > enemy.x and 1 or -1
        if enemy.aiming <= 0 then enemy.aiming, enemy.charge = nil, CHARGE_TIME end
    else
        enemy.reload = enemy.reload - dt
        if enemy.reload <= 0 and far < CHARGE_RANGE and self:onScreen(enemy.x, enemy.y) and not self:underCharge()
            and not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y, false) then
            enemy.aiming, enemy.heading = CHARGE_WINDUP, toHorse
            enemy.reload = 1 + love.math.random() * 1.5
        end
    end
end

-- He walks his beat, turning slowly to face the horse, and stops to fire a wide spread where he faces
function Level:moveCaptain(enemy, dt)
    local toHorse = math.atan2(self.y - enemy.y, self.x - enemy.x)
    if enemy.aiming then
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming <= 0 then
            enemy.aiming, enemy.reload = nil, 3 + love.math.random()
            for i = 0, CAPTAIN_PELLETS - 1 do
                local at = enemy.heading + CAPTAIN_SPREAD * (2 * i / (CAPTAIN_PELLETS - 1) - 1)
                table.insert(self.shots, { x = enemy.x, y = enemy.y, vx = math.cos(at) * SHOT_SPEED, vy = math.sin(at) * SHOT_SPEED })
            end
            Sfx.play("boom")
        end
        return
    end
    local off = (toHorse - enemy.heading + math.pi) % (2 * math.pi) - math.pi
    enemy.heading = enemy.heading + math.max(-CAPTAIN_TURN * dt, math.min(CAPTAIN_TURN * dt, off))
    enemy.reload = enemy.reload - dt
    -- Kegs and pots in the way do not stop him, so he can be led into blowing them up beside himself
    if enemy.reload <= 0 and math.abs(off) < CAPTAIN_SPREAD and self:onScreen(enemy.x, enemy.y)
        and Kit.distance(enemy.x, enemy.y, self.x, self.y) < CAPTAIN_RANGE
        and not hidden({}, enemy.x, enemy.y, self.x, self.y) then
        enemy.aiming = CAPTAIN_AIM
    elseif enemy.pause > 0 then
        enemy.pause = enemy.pause - dt
    else
        local x, y = Map.at(BEAT[enemy.beat][1], BEAT[enemy.beat][2])
        local far, step = Kit.distance(enemy.x, enemy.y, x, y), CAPTAIN_WALK * dt
        if far > step then
            enemy.x, enemy.y = enemy.x + (x - enemy.x) / far * step, enemy.y + (y - enemy.y) / far * step
        else
            enemy.x, enemy.y = x, y
            enemy.beat, enemy.pause = enemy.beat % #BEAT + 1, CAPTAIN_PAUSE
        end
    end
end

function Level:gunsAiming()
    local count = 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.kind == "gun" and enemy.aiming then count = count + 1 end
    end
    return count
end

function Level:moveSoldier(enemy, dt)
    if enemy.lost then
        enemy.x, enemy.facing = enemy.x - 1.5 * FLEE_SPEED * dt, -1
        enemy.gone = not self:onScreen(enemy.x, enemy.y)
        return
    end
    -- Caltrops stop him once, on the way in. Otherwise he could never walk out again.
    local patch = Map.patchAt(enemy.x, enemy.y)
    enemy.stunned = math.max(0, (enemy.stunned or 0) - dt)
    if patch and patch ~= enemy.patch then
        enemy.patch, enemy.stunned = patch, enemy.kind == "horse" and HORSE_PRICKED or PRICKED
    end
    if self:inCloud(enemy.x, enemy.y) then enemy.stunned = math.max(enemy.stunned, 0.3) end
    if enemy.stunned > 0 then -- he cannot walk, shoot or use his spear
        enemy.aiming = nil
        if enemy.charge then enemy.charge, enemy.rest = nil, REST end
        return
    end
    if enemy.to then
        enemy.startled = enemy.startled - dt
        if enemy.startled > 0 then return end
        local far = Kit.distance(enemy.x, enemy.y, enemy.to[1], enemy.to[2])
        local x, y = enemy.to[1], enemy.to[2]
        -- Follow the way round the fences until his own place is in plain sight, or he is in the middle of the stand
        if not enemy.there and (far > 60 or hidden(self.breakables, enemy.x, enemy.y, x, y)) then
            local nx, ny = Map.nextStep(enemy.way, enemy.x, enemy.y)
            if nx then x, y = nx, ny else enemy.there = true end
            far = Kit.distance(enemy.x, enemy.y, x, y)
        end
        local step = (enemy.kind == "horse" and HORSE_FLEE or FLEE_SPEED) * dt
        if math.abs(x - enemy.x) > 1 then enemy.facing = x > enemy.x and 1 or -1 end
        if far > step then
            enemy.x, enemy.y = enemy.x + (x - enemy.x) / far * step, enemy.y + (y - enemy.y) / far * step
        else
            enemy.x, enemy.y = x, y
            if x == enemy.to[1] and y == enemy.to[2] then enemy.to = nil end
        end
    elseif enemy.kind == "horse" then
        self:moveHorseman(enemy, dt)
        return
    elseif enemy.kind == "captain" then
        self:moveCaptain(enemy, dt)
    elseif enemy.kind == "pot" then
        local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
        if enemy.aiming then
            enemy.aiming = enemy.aiming - dt
            if enemy.aiming <= 0 then
                enemy.aiming, enemy.reload = nil, 4 + love.math.random() * 2
                table.insert(self.pots, { x1 = enemy.x, y1 = enemy.y, x2 = self.x, y2 = self.y, age = 0 })
            end
        else
            enemy.reload = enemy.reload - dt
            if enemy.reload <= 0 and far > THROW_NEAR and far < THROW_FAR and self:onScreen(enemy.x, enemy.y) then
                enemy.aiming = THROW_WINDUP
            end
        end
    elseif enemy.aiming then
        -- A gunner fires at where the horse was when they took aim
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming <= 0 then
            local heading = enemy.heading
            table.insert(self.shots, { x = enemy.x, y = enemy.y,
                vx = math.cos(heading) * SHOT_SPEED, vy = math.sin(heading) * SHOT_SPEED })
            Sfx.play("thud")
            enemy.aiming, enemy.reload = nil, 4 + love.math.random() * 3
        end
    elseif enemy.kind == "gun" then
        enemy.reload = enemy.reload - dt
        -- Only from where the player can see them
        if enemy.reload <= 0 and self:onScreen(enemy.x, enemy.y) and self:gunsAiming() < GUNS_AT_ONCE
            and Kit.distance(enemy.x, enemy.y, self.x, self.y) < SHOT_RANGE
            and not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y) then
            enemy.aiming = AIM_TIME
            enemy.heading = math.atan2(self.y - enemy.y, self.x - enemy.x)
        end
    end
    -- Their spears hurt the horse
    if Kit.distance(enemy.x, enemy.y, self.x, self.y) < 8 then self:hurt("Unhorsed!") end
end

function Level:ring()
    local cx, cy = self:center()
    love.graphics.setLineWidth(1)
    if not self.riding then
        Kit.set(0x000000, 0.6)
        love.graphics.circle("line", cx, cy, Level.RADIUS, 64)
        return
    end
    Kit.set(0x655545, 0.3)
    love.graphics.circle("fill", cx, cy, Level.RADIUS, 64)
    Kit.set(0x000000, 0.6)
    love.graphics.circle("line", cx, cy, 3)

    -- The trail, from where the button went down to the horse
    local at = self.aim + math.pi
    local from = at - self.lap
    local sx, sy = cx + math.cos(from) * Level.RADIUS, cy + math.sin(from) * Level.RADIUS
    if math.abs(self.lap) > 0.05 then
        -- The trail turns green while something slows the horse
        Kit.set(self:slowed() and 0x7d9447 or self:windUp() > 0 and 0xffffff or 0xfdf6e3)
        love.graphics.setLineWidth(4 + 2 * self:windUp())
        love.graphics.arc("line", "open", cx, cy, Level.RADIUS, math.min(from, at), math.max(from, at), 48)
        love.graphics.setLineWidth(1)
    end
    Kit.set(0xf0c656)
    love.graphics.polygon("fill", sx, sy - 5, sx + 2, sy, sx, sy + 5, sx - 2, sy)
    love.graphics.polygon("fill", sx - 5, sy, sx, sy - 2, sx + 5, sy, sx, sy + 2)
end

-- When nobody is in view, an arrow at the edge of the screen points to the nearest man left, or at last to the river
function Level:arrow()
    local nearest, best
    if self.open and not self:onScreen(Map.exit[1], Map.exit[2]) then nearest = { x = Map.exit[1], y = Map.exit[2] } end
    for _, enemy in ipairs(self.enemies) do
        if not enemy.lost then
            if self:onScreen(enemy.x, enemy.y) then return end
            local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
            if not best or far < best then nearest, best = enemy, far end
        end
    end
    if not nearest or math.floor(self.time * 2) % 2 == 1 then return end
    local dx, dy = nearest.x - self.camera.x - 120, nearest.y - self.camera.y - 125
    local reach = math.min(108 / math.max(1, math.abs(dx)), 95 / math.max(1, math.abs(dy)))
    love.graphics.push()
    love.graphics.translate(120 + dx * reach, 125 + dy * reach)
    love.graphics.rotate(math.atan2(dy, dx))
    Kit.set(0xfdf6e3)
    love.graphics.polygon("fill", -8, -11, 9, 0, -8, 11)
    Kit.set(0x000000)
    love.graphics.polygon("fill", -6, -8, 6, 0, -6, 8)
    love.graphics.pop()
end

-- The field and everyone on it, with cx, cy at the top left of the screen
function Level:field(cx, cy)
    love.graphics.push()
    love.graphics.translate(-cx, -cy)

    Art.map(cx, cy, self.time)
    for _, strike in ipairs(self.strikes) do strike:drawBodies(Art.soldier, Kit.set) end
    for _, thing in ipairs(self.breakables) do
        if thing.fuse then
            local x, y = middle(thing)
            Art.reach(x, y, Level.BLAST, thing.fuse / Level.FUSE)
        end
    end
    for _, enemy in ipairs(self.enemies) do
        if enemy.kind == "captain" and enemy.aiming then
            Art.spread(enemy, CAPTAIN_SPREAD, CAPTAIN_RANGE, 1 - enemy.aiming / CAPTAIN_AIM)
        end
    end
    self:ring()

    -- Everything upright, from the back of the screen to the front
    local people = { self }
    for _, enemy in ipairs(self.enemies) do table.insert(people, enemy) end
    local standing = Art.standing(cx, cy, self.breakables, people)
    for _, enemy in ipairs(self.enemies) do
        if self:onScreen(enemy.x, enemy.y) then
            table.insert(standing, { base = enemy.y + 1, draw = function()
                local dazed = (enemy.stunned or 0) > 0
                Art.soldier(enemy.x, enemy.y, enemy, dazed and math.sin(self.time * 7) * 0.25 or 0, 1)
            end })
        end
    end
    -- He blinks after a wound, but not while a test keeps him safe for longer
    if self.safeFor <= 0 or self.safeFor > 2 or math.floor(self.time * 10) % 2 == 0 then
        table.insert(standing, { base = self.y + 2, draw = function()
            local gallop = self.riding and math.sin(self.aim * 8) * 2 or 0
            Art.rider(self.x, self.y, self.facing, gallop, not Map.dry(self.x, self.y, Map.MUD), self.beard,
                self.blade, self.way)
        end })
    end
    Art.drawSorted(standing)

    -- Warnings stay on top, so nothing hides them
    for _, enemy in ipairs(self.enemies) do
        if self:onScreen(enemy.x, enemy.y) then
            local up = enemy.kind == "horse" and 11 or enemy.kind == "captain" and 13 or 0
            if (enemy.armor or 0) > 0 then Art.plates(enemy.x, enemy.y - 37, enemy.armor) end
            if (enemy.stunned or 0) > 0 then Art.daze(enemy.x, enemy.y - up, self.time) end
            if enemy.aiming then
                Kit.text("!", enemy.x, enemy.y - (enemy.kind == "pot" and 38 or enemy.kind == "captain" and 58 or 27 + up), { size = 13, width = 20, color = Kit.color(0x9d4e3d) })
            end
        end
    end
    for _, thing in ipairs(self.breakables) do
        if thing.fuse then
            local x, y = middle(thing)
            Art.spark(x, y, thing.fuse / Level.FUSE, self.time)
        end
    end

    for _, strike in ipairs(self.strikes) do strike:drawCut(Kit.set) end

    for _, shot in ipairs(self.shots) do
        Kit.set(0x000000, 0.4)
        love.graphics.line(shot.x - shot.vx * 0.12, shot.y - 6 - shot.vy * 0.12, shot.x, shot.y - 6)
        Kit.set(0x000000)
        love.graphics.circle("fill", shot.x, shot.y - 6, 3)
    end

    for _, pot in ipairs(self.pots) do Art.thrown(pot, THROW_CLOUD, pot.age / THROW_TIME) end
    for _, cloud in ipairs(self.clouds) do
        Art.cloud(cloud.x, cloud.y, cloud.radius or Level.CLOUD, cloud.age, Level.CLOUD_TIME)
    end
    love.graphics.pop()
end

-- The whole map as it is now, for View > Level Map: ImageData, and its width and height in game pixels
function Level:overview()
    if not self.enemies then -- never opened yet
        self.time, self.safeFor = 0, 0
        self:reset()
    end
    local SHARP, TILE, MARGIN = 2, 200, 20 -- the margin keeps men on the seams whole
    local canvas = love.graphics.newCanvas(240, 240, { dpiscale = SHARP })
    local picture = love.image.newImageData(Map.width * SHARP, Map.height * SHARP)
    local camera = self.camera
    for x = 0, Map.width - 1, TILE do
        for y = 0, Map.height - 1, TILE do
            self.camera = { x = x - MARGIN, y = y - MARGIN }
            love.graphics.push("all")
            love.graphics.reset()
            love.graphics.setCanvas({ canvas, stencil = true })
            love.graphics.clear(0, 0, 0, 1)
            self:field(x - MARGIN, y - MARGIN)
            love.graphics.translate(MARGIN - x, MARGIN - y)
            for number, place in ipairs(Map.places) do
                local px = Map.at(place[2], 0)
                Kit.set(0xfdf6e3)
                love.graphics.rectangle("fill", px - 75, 6, 150, 20, 5, 5)
                Kit.text(number .. ". " .. place[1], px, 7, { size = 13, width = 150 })
            end
            love.graphics.pop()
            picture:paste(canvas:newImageData(), x * SHARP, y * SHARP, MARGIN * SHARP, MARGIN * SHARP,
                math.min(TILE, Map.width - x) * SHARP, math.min(TILE, Map.height - y) * SHARP)
        end
    end
    self.camera = camera
    return picture, Map.width, Map.height
end

function Level:paint()
    self:field(math.floor(self.camera.x), math.floor(self.camera.y))
    self:arrow()
    Kit.set(0xfdf6e3, 0.85)
    love.graphics.rectangle("fill", 4, 2, 66, 16, 4, 4)
    love.graphics.rectangle("fill", 192, 2, 46, 18, 4, 4)
    Kit.text("Mạc left " .. self:left(), 8, 2, { align = "left", width = 110, size = 11 })
end

return Level
