-- Thăng Long, 1592. Hoàng Đình Ái can only ride in circles, like the hero of CatchaDiablos.
-- Button up: the horse stands still and the crank swings the ring around it.
-- Button held: the ring stays put and the crank rides the horse along it, leaving a trail. Cranking back
-- unwinds the trail. A whole lap cuts down everyone inside the ring (see Strike.lua).
-- Aiming swings the ring 1.5 times as far as the crank turns (AIM_PER_CRANK), and a lap takes two crank turns. The
-- camera holds still while riding and glides back to the horse on letting go.
-- The button is F (or W A S D, a gamepad button, or the knob pushed in).
--
-- The level is several screens long and tall (see Map.lua). The middle of the ring stays on dry ground, but the horse can
-- ride through the mud and shallow water at the edge. Riding into a wooden fence, it jumps it (see Jump.lua). Yellow on
-- the ring shows where it will jump, broken red where it will stop.
--
-- The Mạc army is running for the river, and a rear guard holds each section of the road (Map.sections). The men drift
-- about their own patches (see Men.lua). Each notices the horse for himself, when he sees it close by, hears a circle
-- or a blast, or is run into, and forgets it when it has been far off for a while. Men ahead of the horse's section
-- notice nothing; some hide in bushes. Crossed stakes bar the way back. The way on is always open, and whoever is left
-- alive comes after him. Every section is one-way for them: they can come in from behind, never go back. Only the fort
-- has to be cleared: its west gate shuts behind him, the men he skipped come in a few at a time, the east gate opens
-- when the last of them is dead, and riding out to the river wins.
--
-- A lap round a crate breaks it, round kegs lights them, and round pots lets out clouds. A gunner's shot sets off the
-- keg or pot it hits (see Kegs.lua). Clouds and caltrops slow the horse and stun men; the iron spikes wound him.
--
-- Men on foot warn, attack and rest. Spearmen close in and lunge, gunners and throwers keep their distance, and
-- horsemen charge. Riding into a man who has noticed him hurts.
-- The captain's armor turns the blade until three sets of kegs or pots have each broken a plate.
local Kit = require("Game.Levels.Kit")
local LevelEnum = require("Game.Levels.LevelEnum")
local InputManager = require("Game.Input.InputManager")
local Sfx = require("Game.Audio.Sfx")
local Map = require("Game.Levels.ThangLong.Map")
local Art = require("Game.Levels.ThangLong.Art")
local Beard = require("Game.Levels.ThangLong.Beard")
local Strike = require("Game.Levels.ThangLong.Strike")
local Jump = require("Game.Levels.ThangLong.Jump")
local Ring = require("Game.Levels.ThangLong.Ring")
local Men = require("Game.Levels.ThangLong.Men")
local Kegs = require("Game.Levels.ThangLong.Kegs")

local Level = Kit.new(LevelEnum.ThangLong, "Thăng Long, 1592",
    "Ride down the fleeing Mạc. Crank to aim, hold F and crank to ride. Close the circle to strike.")

Level.RADIUS = Ring.RADIUS
Level.CRANK_PER_LAP = 2
Level.AIM_PER_CRANK = 1.5 -- radians the ring swings, button up, for each radian of the crank (J and K included)
Level.CRANK_WHEN_SLOWED = 3.5
local KEY_LAP = 1.3 -- seconds for a lap with J or K held
Level.FUSE, Level.BLAST = Kegs.FUSE, Kegs.BLAST
Level.CLOUD, Level.CLOUD_TIME = Kegs.CLOUD, Kegs.CLOUD_TIME
-- The horse jumps wooden fences by itself. Jumps used come back one at a time.
local JUMPS, JUMP_BACK, LEAP_SPEED = 2, 5, 170
-- How high a jump goes: a fence, and a jump with bamboo in it. A longer one lasts longer, up to LEAP_LONGEST seconds.
local LEAP_HEIGHT, LEAP_TALL, LEAP_LONGEST = 18, 56, 0.7
local PRICKED = 2 -- how long caltrops stop a man, once for each scatter
local SHOT_SPEED, AIM_TIME, SHOT_RANGE = 65, 0.9, 150
local FOLLOW_SPEED, HORSE_FOLLOW = 34, 60
-- How many followers are let into the shut fort at a time, and how fast they come when he has nobody left to fight
local FORT_GUESTS, HURRY = 4, 90
-- How they fight. A man locks his aim a moment before he attacks, so a horse that keeps moving is missed.
local WALK, BACK_OFF, STROLL = 24, 20, 12
-- How fast a man who has lost sight of the horse still makes his way after it from a section left behind
local STRAGGLE, HORSE_STRAGGLE = 24, 40
local AMBUSH_NEAR, RUSTLE = 95, 0.9
local SPEAR_NEAR, SPEAR_WARN, SPEAR_LOCK, SPEAR_REST = 40, 0.87, 0.2, 1.2
local LUNGE, LUNGE_TIME, SPEAR_LONG = 14, 0.15, 14
local GUN_LOCK, GUN_REST, GUN_NEAR = 0.25, 0.5, 70
local SPEARS_AT_ONCE, THROWERS_AT_ONCE = 2, 1
-- A thrower lobs a pot over anything at where the horse is standing. Its cloud is smaller than one from the four pots.
local THROW_WINDUP, THROW_TIME, THROW_NEAR, THROW_FAR, THROW_CLOUD = 0.8, 0.9, 45, 145, 32
-- A horseman rears, then charges. He turns slowly, so he comes in a wide arc and can be led onto stakes and
-- caltrops. After a charge he has to rest, and that is the time to ride round him.
local CHARGE_WINDUP, CHARGE_SPEED, CHARGE_TURN, CHARGE_TIME, CHARGE_RANGE = 0.9, 95, 1.5, 2.4, 170
local REST, CRASHED, HORSE_PRICKED = 1.8, 2.5, 3
local FORT = #Map.sections
local GUNS_AT_ONCE = 2 -- gunners take turns, since men from the last section may join in
-- The captain walks from set to set of kegs and pots in the courtyard (Men.BEAT). He turns slowly and fires a wide
-- spread, which can set them off too. A set that is used up is replaced while he still has armor, so there is always a
-- way to break it.
local BEAT = Men.BEAT
local CAPTAIN_ARMOR, CAPTAIN_WALK, CAPTAIN_PAUSE, CAPTAIN_TURN = 3, 24, 1.5, 0.9
local CAPTAIN_AIM, CAPTAIN_RANGE, CAPTAIN_SPREAD, CAPTAIN_PELLETS = 1.3, 150, 0.42, 5
local SHAKEN, FRESH = 2.5, 8
-- Where Retry starts once the horse has got there
local RESTARTS = { road = { 14.5, 4.6 }, fort = { 27.6, 4.1 } }
local ROAD_SECTION = 4
local INSIDE = Map.doors.west.x + Map.doors.west.w + 24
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

Men.install(Level, hidden)
-- A used set in the shut courtyard is replaced
Kegs.install(Level, function(level, thing)
    if level.shut and thing.cx and thing.cx > INSIDE then
        table.insert(level.fresh, { kind = thing.kind, cx = thing.cx, cy = thing.cy, wait = FRESH })
    end
end)

function Level:reset()
    self.hearts = 3
    if not self.retrying then self.reached = nil end
    self.x, self.y = Map.start[1], Map.start[2]
    self.aim = 0 -- the direction from the horse to the middle of the ring
    self.riding = false
    self.lap = 0 -- radians ridden from where the trail starts
    self.way = 1 -- which way round the horse last rode
    self.facing = 1
    self.killed = 0
    self.changes, self.ringCache = 0, nil -- counts what alters the obstacles
    self.geo, self.fitted = nil, nil
    self:freshJumps()
    self.enemies, self.shots, self.strikes, self.clouds, self.pots = {}, {}, {}, {}, {}
    self.flying, self.sets = {}, Map.sets
    self.breakables = Map.newBreakables()
    self.fresh = {} -- kegs and pots on their way to replace used ones
    self.shut, self.open = false, false -- the west gate behind him, and the east gate to the river
    self.eastGate = self:door("east", 1)
    self.section, self.barred = 0, {}
    self.hides = {} -- the bushes men wait in
    self.seekIn, self.places, self.hurry = 0, {}, false
    for _, man in ipairs(Men.places()) do
        local x, y = man.x, man.y
        local enemy = { x = x, y = y, section = man.section, kind = man.kind, home = { x, y }, stunned = 0, reload = 1,
            patch = Map.patchAt(x, y), phase = love.math.random() * 6 }
        if man.ambush then
            table.insert(self.hides, { x = x, y = y })
            enemy.hiding, enemy.reload = self.hides[#self.hides], 0
        elseif man.kind == "horse" then
            enemy.facing, enemy.rest = -1, 0
        elseif man.kind == "captain" then
            enemy.facing, enemy.heading, enemy.reload = -1, math.pi, 1.5
            enemy.armor, enemy.beat, enemy.pause, enemy.broke = CAPTAIN_ARMOR, 3, CAPTAIN_PAUSE, {}
        end
        table.insert(self.enemies, enemy)
    end
    self.ways = {}
    for number, section in ipairs(Map.sections) do self.ways[number] = Map.wayTo(section.entry[1], section.entry[2]) end
    self.beard = Beard.new(Art.chin(self.x, self.y, self.facing))
    self.blade = -math.pi / 2 -- where the long đao points
    self.camera = nil
    self:follow(1)
    local restart = RESTARTS[self.reached]
    if restart then self:startAt(restart[1], restart[2]) end
    if self.reached == "fort" then self:shutFort(1) end
end

-- Put the horse further along the road, as if the sections behind had been cleared
function Level:startAt(ux, uy)
    self.x, self.y = Map.at(ux, uy)
    self:freshJumps()
    self:enterSections(true)
    for i = #self.enemies, 1, -1 do
        if self.enemies[i].section < self.section then table.remove(self.enemies, i) end
    end
    self.beard = Beard.new(Art.chin(self.x, self.y, self.facing))
    self:follow(1)
end

-- Note which section the horse has reached, and bar the gaps behind him
function Level:enterSections(atOnce)
    while self.section < FORT and self.x > Map.sections[self.section + 1].west + 24 do self.section = self.section + 1 end
    for number = 2, self.section do
        local bar, past = Map.sections[number].bar, self.x - Map.sections[number].west
        -- Not in the middle of a circle, unless he is well clear
        if bar and not self.barred[number] and not self.leap and past > 24 and (not self.riding or past > 90) then
            self.barred[number] = true
            self.changes = self.changes + 1
            table.insert(self.breakables, { kind = "bar", x = bar.x, y = bar.y, w = bar.w, h = bar.h, drop = not atOnce and 1 or nil })
            if number == 2 and not atOnce then
                Sfx.play("thud")
                self:say("They bar the gap behind you. There is no way back.", 2.5)
            end
        end
    end
end

-- Hang one of the fort's gates. shut: 1 closed, 0 still open and about to swing shut
function Level:door(side, shut)
    local at = Map.doors[side]
    local door = { kind = "door", x = at.x, y = at.y, w = at.w, h = at.h, shut = shut }
    table.insert(self.breakables, door)
    self.changes = self.changes + 1
    return door
end

-- The west gate shuts behind the horse. It stops him and the shots, but the men he skipped still come in through it.
function Level:shutFort(shut)
    self.shut, self.reached = true, "fort"
    self:door("west", shut)
    for _, enemy in ipairs(self.enemies) do -- those already in count as let in
        if enemy.section and enemy.section < FORT and not self:shutOut(enemy) then enemy.admitted = true end
    end
end

-- Outside the shut west gate, where the horse cannot reach
function Level:shutOut(enemy)
    return self.shut and enemy.x < Map.sections[FORT].west
end

-- A follower who has not been let into the fort yet
function Level:waiting(enemy)
    return self.shut and enemy.section ~= nil and enemy.section < FORT and not enemy.admitted
end

-- The `number`th place to wait outside the west gate
function Level:place(number)
    if not self.places[number] then
        local door = Map.doors.west
        self.places[number] = { spot(door.x - 90, door.y + door.h / 2, number) }
    end
    return self.places[number][1], self.places[number][2]
end

-- Let followers in as places come free, the nearest first, and give the others somewhere to stand
function Level:admit()
    local guests, inside, queue, taken = 0, 0, {}, {}
    for _, enemy in ipairs(self.enemies) do
        if enemy.admitted then guests = guests + 1 end
        if not self:shutOut(enemy) then inside = inside + 1 end
        if self:waiting(enemy) then table.insert(queue, enemy) end
    end
    table.sort(queue, function(a, b) return a.x > b.x end)
    for i, enemy in ipairs(queue) do
        if i <= FORT_GUESTS - guests then
            enemy.admitted, enemy.place = true, nil
        elseif enemy.place then
            taken[enemy.place] = true
        end
    end
    local free = 1
    for _, enemy in ipairs(queue) do
        if not enemy.admitted and not enemy.place then
            while taken[free] do free = free + 1 end
            enemy.place, taken[free] = free, true
        end
    end
    -- With nobody left to fight, the next ones hurry, and those far off out of sight turn up at the gate
    self.hurry = inside == 0
    if not self.hurry then return end
    local number = 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.admitted and enemy.x < Map.doors.west.x - 250 and not self:onScreen(enemy.x, enemy.y) then
            number = number + 1
            local x, y = self:place(number)
            if not self:onScreen(x, y) then enemy.x, enemy.y = x, y end
        end
    end
end

-- How many men are still alive, inside the fort or out
function Level:left()
    return #self.enemies
end

-- A blast or a cloud breaks one of the captain's plates and shakes him. A set of kegs or pots breaks only one.
function Level:crack(captain, set)
    captain.broke = captain.broke or {}
    if set then
        if captain.broke[set] then return end
        captain.broke[set] = true
    end
    captain.armor = captain.armor - 1
    captain.stunned = math.max(captain.stunned, SHAKEN)
    Sfx.play("crack")
    self:say(captain.armor > 1 and "His armor is cracking. Twice more!" or captain.armor == 1
        and "His armor is cracking. Once more!" or "His armor is broken. Close the circle!", 2.5)
end

-- What the path bends away from round (cx, cy): the fort's walls and shut gates, and, for a ring whose middle is east
-- of a fence barred behind him, that fence, its thickets and the stakes in its gap. Water and the map's ends are in
-- Map.canRide already.
function Level:hard(cx, cy)
    local reach = Level.RADIUS + 10
    local barred = {}
    for number, section in ipairs(Map.sections) do
        if self.barred[number] and cx > section.west then barred[section.west] = true end
    end
    local solids, breakables = {}, {}
    for _, r in ipairs(Map.solids) do
        if (r.kind == "wall" or r.fence and barred[r.fence]) and r.x < cx + reach and r.x + r.w > cx - reach
            and r.y < cy + reach and r.y + r.h > cy - reach then
            solids[#solids + 1] = r
        end
    end
    for _, r in ipairs(self.breakables) do
        if (r.kind == "door" or r.kind == "bar" and cx > r.x + r.w / 2) and r.x < cx + reach and r.x + r.w > cx - reach
            and r.y < cy + reach and r.y + r.h > cy - reach then
            breakables[#breakables + 1] = r
        end
    end
    return solids, breakables
end

-- The path round (cx, cy): nil for the whole circle (see Ring.lua)
function Level:pathAt(cx, cy)
    return Ring.path(cx, cy, self:hard(cx, cy))
end

-- The ring for the horse standing where he is with his aim at `aim`. Its middle lies `rho` from him that way, where rho
-- is the path's radius there, so that he is on his own path. Returns the middle, rho and the path.
function Level:fit(aim)
    local f = self.fitted
    if f and f.aim == aim and f.x == self.x and f.y == self.y and f.changes == self.changes and f.list == self.breakables then
        return f.cx, f.cy, f.rho, f.path
    end
    local ax, ay = math.cos(aim), math.sin(aim)
    local function short(rho) -- whether the path round that middle passes inside the horse
        local cx, cy = self.x + ax * rho, self.y + ay * rho
        local solids, breakables = self:hard(cx, cy)
        return Ring.radius(cx, cy, solids, breakables, aim) < rho - 0.01
    end
    local rho = Level.RADIUS
    if short(rho) then
        -- Bisect, keeping the side where the path is no closer in than rho
        local low, high = Ring.LEAST, Level.RADIUS
        for _ = 1, 8 do
            local middle = (low + high) / 2
            if short(middle) then high = middle else low = middle end
        end
        rho = low
    end
    local cx, cy = self.x + ax * rho, self.y + ay * rho
    local path = Ring.pin(self:pathAt(cx, cy), aim, rho)
    self.fitted = { aim = aim, x = self.x, y = self.y, changes = self.changes, list = self.breakables,
        cx = cx, cy = cy, rho = rho, path = path }
    return cx, cy, rho, path
end

-- Where the ring is now: { cx, cy, rho, path }. It stays put while he rides it and after he lets go.
function Level:geometry()
    local g = self.geo
    local same = g and g.x == self.x and g.y == self.y and g.aim == self.aim
    if same and g.changes == self.changes and g.list == self.breakables then return g end
    local cx, cy, rho, path
    if same then -- something has changed: keep the middle if the horse can still be on the path round it
        cx, cy, rho = g.cx, g.cy, g.rho
        path = self:pathAt(cx, cy)
        if Ring.at(path, self.aim) < rho - 0.05 then same = false else path = Ring.pin(path, self.aim, rho) end
    end
    if not same then cx, cy, rho, path = self:fit(self.aim) end
    self.geo = { cx = cx, cy = cy, rho = rho, path = path, x = self.x, y = self.y, aim = self.aim, changes = self.changes,
        list = self.breakables }
    return self.geo
end

function Level:center()
    local g = self:geometry()
    return g.cx, g.cy
end

-- The middle and path of the ring he is on: in mid-jump the one he leapt from
function Level:ringNow()
    local g = self.leap or self:geometry()
    return g.cx, g.cy, g.path
end

-- Whether the ring cannot be swung to `aim`, because it would lie out in the water with no bend that could save it
function Level:blocked(aim)
    local cx, cy = self:fit(aim)
    return not Ring.inMap(cx, cy)
end

-- Swing the ring `turn` radians round the horse. It stops where there is no ring to be had.
function Level:swing(turn)
    if turn == 0 then return end
    local steps = math.ceil(math.abs(turn) / 0.08)
    for _ = 1, steps do
        local aim = self.aim + turn / steps
        -- Should the ring be out there already, he can always swing it back
        if self:blocked(aim) and not self:blocked(self.aim) then return end
        self.aim = aim
    end
end

-- Take everyone within `radius` of a point off the field. Returns them, and the captain if his armor saved him. set:
-- the kegs the blast is from; one that has broken a plate of his does not also kill him.
function Level:kill(x, y, radius, set, path)
    local victims, saved = {}, nil
    for i = #self.enemies, 1, -1 do
        local enemy = self.enemies[i]
        if Kit.distance(enemy.x, enemy.y, x, y) < radius - Level.pulled(path, x, y, enemy.x, enemy.y) then
            if (enemy.armor or 0) > 0 then
                saved = enemy
            elseif not (set and enemy.broke and enemy.broke[set]) then
                table.insert(victims, table.remove(self.enemies, i))
            end
        end
    end
    self.killed = self.killed + #victims
    return victims, saved
end

local function middle(r) return r.x + r.w / 2, r.y + r.h / 2 end

-- How far a bent path lies inside the full circle in the direction of a point
function Level.pulled(path, cx, cy, x, y)
    if not path then return 0 end
    return Level.RADIUS - Ring.at(path, math.atan2(cy - y, cx - x))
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
    local cx, cy, path = self:ringNow()
    local victims, saved = self:kill(cx, cy, Level.RADIUS - 2, nil, path)
    if saved then
        Sfx.play("click")
        self:say("His armor turns the blade. Use the kegs and pots.", 2.5)
    end
    local kegs, pots, crates = {}, {}, {}
    for _, thing in ipairs(self.breakables) do
        local x, y = middle(thing)
        if Kit.distance(x, y, cx, cy) < Level.RADIUS - 2 - Level.pulled(path, cx, cy, x, y) then
            local list = thing.kind == "kegs" and kegs or thing.kind == "pots" and pots or thing.kind == "crate" and crates
            if list then table.insert(list, thing) end
        end
    end
    for _, thing in ipairs(crates) do self:smash(thing) end
    -- The kegs inside are lit, and the pots inside break one after another, the first at once
    self:light(kegs, Level.FUSE)
    if #pots > 0 then
        local first = table.remove(pots, love.math.random(#pots))
        self:light(pots, Kegs.GAP + love.math.random() * (Kegs.GAP_MOST - Kegs.GAP))
        self:smash(first)
    end
    for _, enemy in ipairs(self.enemies) do
        if Kit.distance(enemy.x, enemy.y, cx, cy)
            <= Level.RADIUS + Men.RING_HEARD - Level.pulled(path, cx, cy, enemy.x, enemy.y) then
            self:notice(enemy)
        end
    end
    local strike = Strike.new(cx, cy, Level.RADIUS, self.aim + math.pi, self.way, victims)
    strike.path = path
    table.insert(self.strikes, strike)
    Sfx.play("slash")
end

-- The blocked stretches of the ring round (cx, cy). Worked out again only when the ring or the obstacles change.
function Level:stretches(cx, cy, path)
    local c = self.ringCache
    if not c or math.abs(c.cx - cx) > 0.05 or math.abs(c.cy - cy) > 0.05 or c.path ~= path or c.list ~= self.breakables
        or c.count ~= #self.breakables or c.changes ~= self.changes then
        c = { cx = cx, cy = cy, path = path, list = self.breakables, count = #self.breakables, changes = self.changes,
            stretches = Jump.stretches(cx, cy, self.breakables, path or self:pathAt(cx, cy), (self:hard(cx, cy))) }
        self.ringCache = c
    end
    if self.leap then return c.stretches end
    return Jump.split(c.stretches, self.aim, cx, cy, path or self:pathAt(cx, cy))
end

-- Move the horse `turn` radians round the ring with its middle at (cx, cy)
function Level:advance(cx, cy, path, turn)
    local aim = self.aim + turn
    local x, y = Ring.point(cx, cy, path, aim)
    if math.abs(x - self.x) > 0.3 then self.facing = x > self.x and 1 or -1 end
    self.x, self.y, self.aim = x, y, aim
    -- The middle stays where it is
    self.geo = { cx = cx, cy = cy, rho = Ring.at(path, aim), path = path, x = x, y = y, aim = aim,
        changes = self.changes, list = self.breakables }
    self.way = turn > 0 and 1 or -1
    if not self.riding then return end -- a jump finishing after he let go
    self.lap = self.lap + turn
    if math.abs(self.lap) >= 2 * math.pi then
        self.lap = self.lap - (self.lap > 0 and 2 or -2) * math.pi
        self:strike()
    end
end

-- The fence barred behind him that a stretch touches the west of while he, or the rest of it, is east of it, if any
function Level:barredFence(stretch)
    for number, section in ipairs(Map.sections) do
        if self.barred[number] and math.min(stretch.x1, stretch.x2) < section.west
            and math.max(stretch.x1, stretch.x2, self.x) > section.west then
            return section.west
        end
    end
end

-- Whether he can jump a stretch met going `way`. Once the stakes are down behind him, no jump takes him back west of
-- its fence: not over it, and not from a gap between it and its bamboo.
function Level:canLeap(stretch, way)
    if not stretch.wood then return false end
    local fence = self:barredFence(stretch)
    return not fence or (way > 0 and stretch.x2 or stretch.x1) > fence
end

-- Ride `turn` radians round the ring. Crates, stone and stakes stop the horse, and iron spikes wound him. Water, walls,
-- shut gates and a barred fence the path bends away from. A wooden fence, with the thickets and bamboo at its ends, he
-- jumps, if he has a jump left (but not back over one barred behind him). He rides through kegs and pots.
function Level:ride(turn)
    if turn == 0 then return end
    local cx, cy, path = self:ringNow()
    local way = turn > 0 and 1 or -1
    local stretch, off = Jump.ahead(self:stretches(cx, cy, path), self.aim, way)
    local met = stretch and off < math.abs(turn)
    local go = met and off or math.abs(turn)
    local steps = math.ceil(go / 0.1) -- in small steps, so the lap closes where it should
    for _ = 1, steps do
        local x, y = Ring.point(cx, cy, path, self.aim + way * go / steps)
        if not Map.canRide(x, y, self.breakables) then return end
        self:advance(cx, cy, path, way * go / steps)
    end
    if not met then return end
    if self.jumps > 0 and self:canLeap(stretch, way) then
        self.jumps = self.jumps - 1
        local exit = way > 0 and stretch.from + stretch.len or stretch.from
        local arc = ((exit - self.aim) * way) % (2 * math.pi)
        local length, px, py = 0, self.x, self.y
        for i = 1, 16 do
            local x, y = Ring.point(cx, cy, path, self.aim + way * arc * i / 16)
            length, px, py = length + Kit.distance(px, py, x, y), x, y
        end
        self.leap = { cx = cx, cy = cy, path = path, way = way, arc = arc, done = 0, age = 0, tall = stretch.tall,
            time = math.max(0.25, math.min(LEAP_LONGEST, length / LEAP_SPEED)) }
        Sfx.play("step")
    else
        if Map.spiked(Ring.point(cx, cy, path, self.aim + way * Jump.STEP * 1.5)) then
            self:hurt("Onto the spikes!")
        end
    end
end

-- A jump carries itself to the other side, whatever the crank and the button do
function Level:fly(dt)
    local leap = self.leap
    leap.age = leap.age + dt
    local t = math.min(1, leap.age / leap.time)
    local turn = leap.arc * t - leap.done
    leap.done = leap.arc * t
    -- Bamboo is tall, so he is up quickly and stays up
    self.height = math.sin(math.pi * t) ^ (leap.tall and 0.5 or 1) * (leap.tall and LEAP_TALL or LEAP_HEIGHT)
    if t >= 1 then self.leap, self.height, self.landed = nil, 0, { x = 0, y = 0, age = 0 } end
    if turn > 0 then self:advance(leap.cx, leap.cy, leap.path, leap.way * turn) end
    if t >= 1 then self.landed.x, self.landed.y = self.x, self.y end
end

-- Jumps come back one after the other
function Level:mend(dt)
    if self.landed then
        self.landed.age = self.landed.age + dt
        if self.landed.age > 0.3 then self.landed = nil end
    end
    if self.jumps >= JUMPS then
        self.mending = 0
        return
    end
    self.mending = self.mending + dt
    if self.mending >= JUMP_BACK then self.jumps, self.mending = self.jumps + 1, self.mending - JUMP_BACK end
end

function Level:freshJumps()
    self.jumps, self.mending, self.height, self.leap, self.landed = JUMPS, 0, 0, nil, nil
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
    self:mend(dt)
    if self.leap then
        self:fly(dt)
        if not riding then self:follow(math.min(1, dt * 10)) end
    elseif riding then
        -- J and K stand in for a fast crank, so they are not geared down
        local keys = (love.keyboard.isDown("k") and 1 or 0) - (love.keyboard.isDown("j") and 1 or 0)
        local keyTurn = keys * math.pi * dt
        local gear = self:slowed() and Level.CRANK_WHEN_SLOWED or Level.CRANK_PER_LAP
        local keyLap = keys * 2 * math.pi / KEY_LAP * dt
        self:ride((turn - keyTurn) / gear + keyLap * Level.CRANK_PER_LAP / gear)
    else
        self:swing(turn * Level.AIM_PER_CRANK)
        self:follow(math.min(1, dt * 10))
    end
    self.beard:update(dt, Art.chin(self.x, self.y - self.height, self.facing))

    for i = #self.clouds, 1, -1 do
        local cloud = self.clouds[i]
        cloud.age = cloud.age + dt
        for _, enemy in ipairs(self.enemies) do -- the clouds of one set break one plate between them
            if (enemy.armor or 0) > 0 and Kit.distance(enemy.x, enemy.y, cloud.x, cloud.y) < (cloud.radius or Level.CLOUD) then
                self:crack(enemy, cloud.set or cloud)
            end
        end
        if cloud.age > Level.CLOUD_TIME then table.remove(self.clouds, i) end
    end
    for i = #self.pots, 1, -1 do
        local pot = self.pots[i]
        pot.age = pot.age + dt
        if pot.age >= THROW_TIME then
            table.remove(self.pots, i)
            table.insert(self.clouds, { x = pot.x2, y = pot.y2, age = 0, radius = THROW_CLOUD, set = pot })
            Sfx.play("crack")
        end
    end
    for i = #self.breakables, 1, -1 do
        local thing = self.breakables[i]
        if thing.fuse then
            thing.fuse = thing.fuse - dt
            if thing.fuse <= 0 then
                self:smash(thing)
                break -- smashing changes the list; the next is due another frame
            end
        end
    end
    self:flyKegs(dt)

    self:enterSections()
    self:runFort(dt)
    self:seek(dt)
    self:spread(dt)
    for i = #self.enemies, 1, -1 do self:moveSoldier(self.enemies[i], dt) end

    for i = #self.shots, 1, -1 do
        local shot = self.shots[i]
        shot.x, shot.y = shot.x + shot.vx * dt, shot.y + shot.vy * dt
        local thing = Map.hit(self.breakables, shot.x, shot.y, 1) -- 1, so a shot cannot slip between the kegs of a set
        if Kit.distance(shot.x, shot.y, self.x, self.y) < 7 and self:hurt("Unhorsed!") then
            table.remove(self.shots, i)
        elseif not Map.dry(shot.x, shot.y, 80) or Map.hit(Map.solids, shot.x, shot.y, 0)
            or thing then
            table.remove(self.shots, i)
            if thing and thing.kind ~= "crate" and thing.kind ~= "door" and thing.kind ~= "bar" then self:setOff(thing) end
        end
    end

    if self.open and self.x > RIVER then self:win("You reached the river!") end
end

-- The restart points, the fort's gates, and fresh kegs and pots in the courtyard
function Level:runFort(dt)
    if not self.reached and self.section >= ROAD_SECTION then
        self.reached = "road"
        self:say("The stone road. If you fall, you start again from here.", 2.5)
    end
    local f = Map.fort
    local _, top = Map.at(0, f.top)
    local _, bottom = Map.at(0, f.bottom)
    local inside = self.x > INSIDE and self.x < Map.doors.east.x and self.y > top and self.y < bottom
    if inside and not self.shut then
        self:shutFort(0)
        Sfx.play("thud")
        self:say("The gate shuts behind you. Cut them all down.", 2.5)
    end
    if self.shut then self:admit() end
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
            if opening and thing.shut == 0 then
                table.remove(self.breakables, i)
                self.changes = self.changes + 1
            end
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
            if armored then
                self.sets = self.sets + 1
                local first = #self.breakables + 1
                Map.set(self.breakables, thing.kind, thing.cx, thing.cy, self.sets)
                for k = first, #self.breakables do self.breakables[k].drop = 1 end
                self.changes = self.changes + 1
            end
        end
    end
end

-- Who can see the horse, looked up a few times a second, and the way to him for those who cannot
function Level:seek(dt)
    self.seekIn = self.seekIn - dt
    if self.seekIn > 0 then return end
    self.seekIn = 0.3
    local lost = false
    for _, enemy in ipairs(self.enemies) do
        if enemy.section and enemy.awake then
            enemy.sees = not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y)
            lost = lost or not enemy.sees
        end
    end
    if lost then
        local top, bottom = Map.banks(self.x)
        local y = self.x < Map.glacis.x and math.max(top + 8, math.min(bottom - 8, self.y)) or self.y
        self.chase = Map.wayTo(self.x, y, 32)
    end
end

-- Men on foot do not stand on top of each other
function Level:spread(dt)
    local APART, PUSH = 13, 15 * dt
    local function foot(man) return man.kind ~= "horse" and man.kind ~= "captain" and not man.hiding end
    for i, a in ipairs(self.enemies) do
        for k = i + 1, foot(a) and #self.enemies or 0 do
            local b = self.enemies[k]
            local dx, dy = b.x - a.x, b.y - a.y
            if math.abs(dx) < APART and math.abs(dy) < APART and foot(b) then
                local far = math.sqrt(dx * dx + dy * dy)
                if far < 0.1 then dx, dy, far = 1, 0, 1 end
                for side, one in pairs({ [-1] = a, [1] = b }) do
                    local x, y = one.x + side * dx / far * PUSH, one.y + side * dy / far * PUSH
                    if far < APART and Map.canStand(x, y) and not self:goesBack(one, x) and not self:crowds(one, x, y) then
                        one.x, one.y = x, y
                    end
                end
            end
        end
    end
end

-- Every section is one-way: nobody goes back west over its start, walking, lunging, charging or pushed
function Level:goesBack(enemy, x)
    if not enemy.section or x >= enemy.x then return false end
    for _, section in ipairs(Map.sections) do
        if enemy.x >= section.west and x <= section.west + 10 then return true end
    end
    return false
end

-- Walk towards a point, sliding along whatever is in the way. He does not go back out of a section or walk into the
-- horse by himself, nor where he has no room unless `anywhere`. Returns whether he moved.
function Level:walk(enemy, x, y, speed, dt, anywhere)
    local far, step = Kit.distance(enemy.x, enemy.y, x, y), speed * dt
    if far < step then return false end
    local dx, dy = (x - enemy.x) / far * step, (y - enemy.y) / far * step
    local stuck = not Map.canStand(enemy.x, enemy.y)
    local now = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    for _, try in ipairs({ { dx, dy }, { dx, 0 }, { 0, dy } }) do
        local nx, ny = enemy.x + try[1], enemy.y + try[2]
        local toHorse = Kit.distance(nx, ny, self.x, self.y)
        if (stuck or Map.canStand(nx, ny)) and not self:goesBack(enemy, nx)
            and (toHorse > 22 or toHorse >= now) and math.abs(try[1]) + math.abs(try[2]) > step * 0.2
            and (anywhere or not self:crowds(enemy, nx, ny)) then
            enemy.x, enemy.y = nx, ny
            if math.abs(try[1]) > 0.05 then enemy.facing = try[1] > 0 and 1 or -1 end
            return true
        end
    end
    return false
end

-- Close in on the horse, not quite straight and with short stops
function Level:approach(enemy, dt)
    enemy.think = (enemy.think or 0) - dt
    if enemy.think <= 0 then
        enemy.think = 0.9 + love.math.random() * 0.7
        enemy.stop = love.math.random() * 0.4
        local a = love.math.random() * 2 * math.pi
        enemy.off = { math.cos(a) * 18, math.sin(a) * 18 }
    end
    if enemy.think < enemy.stop then return end
    if enemy.sees then
        local x, y = self.x + enemy.off[1], self.y + enemy.off[2]
        -- A place with no room may lie between: he goes on through it, unless the horse is in such a place itself
        if not self:walk(enemy, x, y, WALK, dt) and self:room(self.x, self.y) >= Men.MARGIN then
            self:walk(enemy, x, y, WALK, dt, true)
        end
    elseif self.chase then
        local x, y = Map.nextStep(self.chase, enemy.x, enemy.y)
        if x then self:walk(enemy, x, y, WALK, dt, true) end -- only passing through
    end
end

-- Stroll about near where he is
function Level:wander(enemy, dt)
    enemy.stroll = (enemy.stroll or 0) - dt -- not approach's timer, which comes with a stop of its own
    if enemy.stroll <= 0 then
        enemy.stroll = 1 + love.math.random() * 1.5
        local a = love.math.random() * 2 * math.pi
        local x, y = enemy.x + math.cos(a) * 30, enemy.y + math.sin(a) * 30
        enemy.goal = not Map.patchAt(x, y) and not self:crowds(enemy, x, y) and { x, y } or nil
    end
    if enemy.goal and enemy.stroll > 0.7 then self:walk(enemy, enemy.goal[1], enemy.goal[2], STROLL, dt) end
end

local FLEE_HOLD = 0.6 -- the least time between two changes of mind while backing off

-- Which way to back off: away from the horse, but towards room, so along a boundary or round the horse rather than into
-- it. It holds to the way it chose, so that he does not dither. nil: nowhere better than where he stands.
function Level:fleeWay(enemy)
    local x, y = enemy.x, enemy.y
    local now = Kit.distance(x, y, self.x, self.y)
    local away = math.atan2(y - self.y, x - self.x)
    local best, angle = -math.huge, nil
    for i = 0, 15 do
        local a = away + i * math.pi / 8
        local dx, dy = math.cos(a), math.sin(a)
        local nx, ny = x + dx * 6, y + dy * 6
        local near = Kit.distance(nx, ny, self.x, self.y)
        if Map.canStand(nx, ny) and not self:goesBack(enemy, nx) and not self:crowds(enemy, nx, ny)
            and (near > 22 or near >= now) then
            local fx, fy = x + dx * 40, y + dy * 40
            local room = self:room(fx, fy)
            local score = Kit.distance(fx, fy, self.x, self.y) - now + room
            if room < 0 or not Map.canStand(fx, fy) then score = score - 40 end
            if not self:onScreen(fx, fy) then score = score - 20 end -- he wants the horse in sight
            if enemy.flee then score = score + 12 * math.cos(a - enemy.flee) end
            if score > best then best, angle = score, a end
        end
    end
    return angle
end

function Level:backOff(enemy, dt)
    if self:passing(enemy) then
        self:walk(enemy, enemy.x * 2 - self.x, enemy.y * 2 - self.y, BACK_OFF, dt)
        return
    end
    enemy.fleeFor = (enemy.fleeFor or 0) - dt
    if enemy.fleeFor <= 0 then
        enemy.flee, enemy.fleeFor = self:fleeWay(enemy), FLEE_HOLD
    end
    if enemy.flee and not self:walk(enemy, enemy.x + math.cos(enemy.flee) * 30, enemy.y + math.sin(enemy.flee) * 30,
        BACK_OFF, dt) then
        enemy.fleeFor = math.min(enemy.fleeFor, 0.2)
    end
end

-- For those who fight from afar: back off when the horse is near, come closer when he is far or out of sight
function Level:keepAway(enemy, near, far, dt)
    local gap = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    if gap < near then
        self:backOff(enemy, dt)
    elseif gap > far or not enemy.sees then
        self:approach(enemy, dt)
    else
        self:wander(enemy, dt)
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
        if Map.canRide(x, y, self.breakables) and not self:goesBack(enemy, x) then
            enemy.x, enemy.y = x, y
            if not Map.patchAt(x, y) then enemy.patch = nil end -- caltrops catch him every time
        else
            enemy.charge = nil
            enemy.rest = REST
            enemy.recoil = 0.25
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
    else
        self:walkBeat(enemy, dt)
    end
end

function Level:walkBeat(enemy, dt)
    if (enemy.pause or 0) > 0 then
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

-- How many of a kind are about to attack
function Level:aiming(kind)
    local count = 0
    for _, enemy in ipairs(self.enemies) do
        if enemy.kind == kind and (enemy.aiming or enemy.thrust) then count = count + 1 end
    end
    return count
end

-- He levels his spear and keeps walking, locks his aim, then lunges. If the horse has got away he gives up.
function Level:moveSpearman(enemy, dt)
    local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    local toHorse = math.atan2(self.y - enemy.y, self.x - enemy.x)
    if enemy.thrust then
        enemy.thrust = enemy.thrust - dt
        local dx, dy = math.cos(enemy.heading), math.sin(enemy.heading)
        local x, y = enemy.x + dx * LUNGE / LUNGE_TIME * dt, enemy.y + dy * LUNGE / LUNGE_TIME * dt
        if Map.canStand(x, y) and not self:goesBack(enemy, x) and Kit.distance(x, y, self.x, self.y) > 12
            and not self:crowds(enemy, x, y) then
            enemy.x, enemy.y = x, y
        end
        -- The nearest point of the spear to the horse
        local along = math.max(0, math.min(SPEAR_LONG, (self.x - enemy.x) * dx + (self.y - enemy.y) * dy))
        if Kit.distance(enemy.x + dx * along, enemy.y + dy * along, self.x, self.y) < 9 then self:hurt("Unhorsed!") end
        if enemy.thrust <= 0 then enemy.thrust, enemy.rest = nil, SPEAR_REST end
    elseif enemy.aiming then
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming > SPEAR_LOCK then
            enemy.heading = toHorse
            if enemy.section then self:walk(enemy, self.x, self.y, WALK, dt) end
        end
        if enemy.aiming <= 0 then
            enemy.aiming, enemy.reload = nil, 0.3 + love.math.random() * 0.5
            if far < SPEAR_NEAR then
                enemy.thrust = LUNGE_TIME
                Sfx.play("step")
            end
        end
    elseif (enemy.rest or 0) > 0 then
        enemy.rest = enemy.rest - dt
    else
        enemy.reload = enemy.reload - dt
        if enemy.reload <= 0 and far < SPEAR_NEAR and self:aiming("spear") < SPEARS_AT_ONCE
            and not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y) then
            enemy.aiming, enemy.heading = SPEAR_WARN, toHorse
        elseif enemy.section then
            self:approach(enemy, dt)
        end
    end
end

function Level:moveThrower(enemy, dt)
    local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    if enemy.aiming then
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming <= 0 then
            enemy.aiming, enemy.reload = nil, 4 + love.math.random() * 2
            table.insert(self.pots, { x1 = enemy.x, y1 = enemy.y, x2 = self.x, y2 = self.y, age = 0 })
        end
        return
    end
    enemy.reload = enemy.reload - dt
    if enemy.reload <= 0 and far > THROW_NEAR and far < THROW_FAR and self:onScreen(enemy.x, enemy.y)
        and self:aiming("pot") < THROWERS_AT_ONCE then
        enemy.aiming = THROW_WINDUP
    elseif enemy.section then
        self:keepAway(enemy, THROW_NEAR + 15, THROW_FAR - 20, dt)
    end
end

-- The gun swings to the horse, locks, and fires where it points. He stands still for all of it.
function Level:moveGunner(enemy, dt)
    local far = Kit.distance(enemy.x, enemy.y, self.x, self.y)
    local rest = -math.pi / 4
    enemy.barrel = enemy.barrel or rest
    local function swing(to)
        local off = (to - enemy.barrel + math.pi) % (2 * math.pi) - math.pi
        enemy.barrel = enemy.barrel + math.max(-9 * dt, math.min(9 * dt, off))
    end
    if enemy.aiming then
        enemy.aiming = enemy.aiming - dt
        if enemy.aiming > GUN_LOCK then swing(math.atan2(self.y - enemy.y, self.x - enemy.x)) end
        if enemy.aiming <= 0 then
            local dx, dy = math.cos(enemy.barrel), math.sin(enemy.barrel)
            table.insert(self.shots, { x = enemy.x + dx * 6, y = enemy.y + dy * 6, vx = dx * SHOT_SPEED, vy = dy * SHOT_SPEED })
            Sfx.play("thud")
            enemy.aiming, enemy.rest, enemy.reload = nil, GUN_REST, 4 + love.math.random() * 3
        end
        return
    end
    if (enemy.rest or 0) > 0 then
        enemy.rest = enemy.rest - dt
        return
    end
    swing(rest)
    enemy.reload = enemy.reload - dt
    -- Only from where the player can see them
    if enemy.reload <= 0 and self:onScreen(enemy.x, enemy.y) and self:aiming("gun") < GUNS_AT_ONCE and far < SHOT_RANGE
        and not hidden(self.breakables, enemy.x, enemy.y, self.x, self.y) then
        enemy.aiming = AIM_TIME
    elseif enemy.section then
        self:keepAway(enemy, GUN_NEAR, SHOT_RANGE - 20, dt)
    end
end

-- One step along the way into the horse's section
function Level:followWay(enemy, dt)
    local x, y = Map.nextStep(self.ways[self.section], enemy.x, enemy.y)
    if not x then x, y = enemy.x, Map.start[2] end -- off the paths, on the bank
    local speed = enemy.kind == "horse" and (enemy.awake and HORSE_FOLLOW or HORSE_STRAGGLE)
        or enemy.awake and FOLLOW_SPEED or STRAGGLE
    if self.hurry and self:shutOut(enemy) then speed = HURRY end
    local far, step = Kit.distance(enemy.x, enemy.y, x, y), speed * dt
    if far > 0 then
        step = math.min(step, far)
        enemy.x, enemy.y = enemy.x + (x - enemy.x) / far * step, enemy.y + (y - enemy.y) / far * step
        if math.abs(x - enemy.x) > 1 then enemy.facing = x > enemy.x and 1 or -1 end
        enemy.moving = 0.2
    end
end

-- Left behind alive, or on the wrong side of the start of the horse's section, he comes in after the horse
function Level:comeAfter(enemy, dt)
    enemy.aiming, enemy.thrust, enemy.charge = nil, nil, nil
    if enemy.x > Map.sections[self.section].west + 16 then
        if self.section == FORT and enemy.section < FORT then enemy.admitted = true end
        enemy.section, enemy.entering = self.section, nil
        -- His new patch lies a little further in, away from the fence
        local x, y = enemy.x + 30 + love.math.random() * 40, enemy.y + love.math.random() * 60 - 30
        enemy.home = Map.canStand(x, y) and self:room(x, y) >= Men.MARGIN and { x, y } or { enemy.x, enemy.y }
        return
    end
    self:followWay(enemy, dt)
end

-- The fort is full: he stands outside the west gate until there is room
function Level:waitOutside(enemy, dt)
    enemy.aiming, enemy.thrust, enemy.charge = nil, nil, nil
    if enemy.x < Map.doors.west.x - 220 then
        self:followWay(enemy, dt)
    elseif enemy.place then
        enemy.moving = 0.2
        local x, y = self:place(enemy.place)
        self:walk(enemy, x, y, WALK, dt)
    end
end

-- Thrown back by what he charged into, far enough that a ring can still catch him
local function recoil(level, enemy, dt)
    enemy.recoil = enemy.recoil > dt and enemy.recoil - dt or nil
    local x, y = enemy.x - math.cos(enemy.heading) * 60 * dt, enemy.y - math.sin(enemy.heading) * 60 * dt
    if level:room(enemy.x, enemy.y) < Men.MARGIN and Map.canStand(x, y) and not level:goesBack(enemy, x) then
        enemy.x, enemy.y = x, y
    end
end

local MOVES = { spear = "moveSpearman", gun = "moveGunner", pot = "moveThrower", captain = "moveCaptain", horse = "moveHorseman" }
function Level:moveSoldier(enemy, dt)
    enemy.moving = enemy.moving and math.max(0, enemy.moving - dt)
    if enemy.hiding then
        -- The bush shakes, and then he springs out
        if enemy.rustle then
            enemy.rustle = enemy.rustle - dt
            enemy.hiding.shake = 1 - enemy.rustle / RUSTLE
            if enemy.rustle <= 0 then
                enemy.hiding.shake, enemy.hiding.empty = 0, true
                -- A hop towards the horse, clear of the bush
                local far = math.max(1, Kit.distance(enemy.x, enemy.y, self.x, self.y))
                local x, y = enemy.x + (self.x - enemy.x) / far * 18, enemy.y + (self.y - enemy.y) / far * 18
                if Map.canStand(x, y) and not self:goesBack(enemy, x) then enemy.x, enemy.y = x, y end
                enemy.patch = Map.patchAt(enemy.x, enemy.y) -- he chose the spot, so he knows the caltrops by it
                enemy.home = { enemy.x, enemy.y }
                enemy.hiding, enemy.awake, enemy.sees = nil, true, true
            end
        elseif enemy.section < self.section or enemy.section == self.section
            and Kit.distance(enemy.x, enemy.y, self.x, self.y) < AMBUSH_NEAR then
            enemy.rustle = RUSTLE
            Sfx.play("step")
        end
        return
    end
    self:senses(enemy, dt)
    if enemy.recoil then recoil(self, enemy, dt) end
    -- Caltrops stop him once, on the way in. Otherwise he could never walk out again.
    local patch = Map.patchAt(enemy.x, enemy.y)
    enemy.stunned = math.max(0, (enemy.stunned or 0) - dt)
    if patch and patch ~= enemy.patch then
        enemy.patch, enemy.stunned = patch, enemy.kind == "horse" and HORSE_PRICKED or PRICKED
    end
    if self:inCloud(enemy.x, enemy.y) then enemy.stunned = math.max(enemy.stunned, 0.3) end
    if enemy.stunned > 0 then -- he cannot walk, shoot or use his spear
        enemy.aiming, enemy.thrust = nil, nil
        if enemy.charge then enemy.charge, enemy.rest = nil, REST end
        return
    end
    -- However he got outside the horse's section, he comes back in
    if enemy.section and enemy.section <= self.section and self.section > 0
        and enemy.x < Map.sections[self.section].west then
        enemy.entering = true
    end
    if self:waiting(enemy) then
        self:waitOutside(enemy, dt)
        return
    elseif enemy.entering or enemy.section and enemy.section < self.section then
        if not enemy.lost then self:comeAfter(enemy, dt) end
    elseif self:comeOut(enemy, enemy.kind == "horse" and HORSE_FOLLOW or WALK, dt) then
        -- He is making his way back to where there is room
    elseif enemy.lost then
        -- He stands and wonders where the horse has got to
    elseif self:noticed(enemy) then
        if enemy.kind then self[MOVES[enemy.kind]](self, enemy, dt) end
    elseif enemy.kind == "captain" then
        self:walkBeat(enemy, dt)
    else
        self:drift(enemy, dt)
    end
    if self:touchHurts(enemy) and Kit.distance(enemy.x, enemy.y, self.x, self.y) < 8 then
        self:hurt("Unhorsed!")
    end
end

-- Whether touching this man hurts the horse right now. Only a man who has noticed him can, and not in the first
-- moment. The hurt and the knife he holds both ask this, so they cannot disagree.
function Level:touchHurts(enemy)
    if enemy.kind == "horse" or enemy.hiding or (enemy.stunned or 0) > 0 or self:waiting(enemy) then return false end
    return self:noticed(enemy) and (enemy.grace or 0) <= 0
end

-- How far a man's knife has slid out, from 0 to 1, or nil while touching him does not hurt. Only drawing asks this.
local KNIFE_TIME = 0.15
function Level:knifeAmount(enemy)
    self.knives = self.knives or setmetatable({}, { __mode = "k" })
    if not self:touchHurts(enemy) then
        self.knives[enemy] = nil
        return nil
    end
    self.knives[enemy] = self.knives[enemy] or self.time
    return math.min(1, (self.time - self.knives[enemy]) / KNIFE_TIME)
end

-- Which parts of the ring to colour: { from, len, jump }. Yellow (jump) as far as his jumps go, counted in the way he
-- is riding, or from the nearest while he has not set off. Red (not jump) where he will be stopped. It asks canLeap and
-- barredFence, as the ride does.
function Level:marks()
    local cx, cy, path = self:ringNow()
    local underway = self.riding and math.abs(self.lap) > 0.01
    local ahead = 2 * math.pi
    if underway and self.lap * self.way > 0 then ahead = ahead - math.abs(self.lap) end
    local order = {}
    for _, stretch in ipairs(self:stretches(cx, cy, path)) do
        local far = Jump.distance(stretch, self.aim, self.way)
        if not underway then far = math.min(Jump.distance(stretch, self.aim, 1), Jump.distance(stretch, self.aim, -1)) end
        if far <= ahead then table.insert(order, { stretch = stretch, far = far }) end
    end
    table.sort(order, function(a, b) return a.far < b.far end)
    local jumps, marks, crossed = self.jumps, {}, {}
    for _, one in ipairs(order) do
        local can
        if underway then
            can = self:canLeap(one.stretch, self.way)
        else
            -- Which way he will go is not known. From east of a barred fence he can only meet it going west; from west
            -- of it he can jump it once, and not back.
            local fence = self:barredFence(one.stretch)
            can = one.stretch.wood and not (fence and (self.x > fence or crossed[fence]))
            if can and fence and jumps > 0 then crossed[fence] = true end
        end
        local jump = can and jumps > 0
        if jump then jumps = jumps - 1 end
        table.insert(marks, { from = one.stretch.from, len = one.stretch.len, jump = jump })
        -- While riding, only what stops him is red; what lies beyond it he will not reach, so it is left unmarked
        if underway and not jump then break end
    end
    return marks
end

-- Points along the path from angle `from` to `to`, about `apart` radians from each other
local function along(cx, cy, path, from, to, apart)
    local points = {}
    local count = math.max(1, math.ceil(math.abs(to - from) / apart))
    for i = 0, count do
        local x, y = Ring.point(cx, cy, path, from + (to - from) * i / count)
        points[#points + 1], points[#points + 2] = x, y
    end
    return points
end

local function line(width, points)
    love.graphics.setLineWidth(width)
    love.graphics.line(points)
end

function Level:drawMarks()
    local cx, cy, path = self:ringNow()
    local function arc(width, from, to) line(width, along(cx, cy, path, from, to, 0.08)) end
    for _, mark in ipairs(self:marks()) do
        local from = mark.from
        if mark.jump then
            Kit.set(0x000000)
            arc(6, from, from + mark.len)
            Kit.set(0xffd23f)
            arc(3, from, from + mark.len)
        else -- broken into dashes, so it differs by shape too
            local count = math.max(2, math.floor(mark.len / 0.2 + 0.5))
            local piece = mark.len / (count * 2 - 1)
            for i = 0, count - 1 do
                Kit.set(0x000000)
                arc(7, from + 2 * i * piece, from + (2 * i + 1) * piece)
                Kit.set(0xd8392b)
                arc(4, from + 2 * i * piece, from + (2 * i + 1) * piece)
            end
        end
    end
    love.graphics.setLineWidth(1)
end

function Level:ring()
    local cx, cy, path = self:ringNow()
    local round = along(cx, cy, path, 0, 2 * math.pi, 0.1)
    love.graphics.setLineWidth(1)
    if not self.riding then
        Kit.set(0x000000, 0.6)
        love.graphics.line(round)
        return
    end
    Kit.set(0x655545, 0.3)
    for i = 1, #round - 3, 2 do -- a fan, since a bent ring need not be convex
        love.graphics.polygon("fill", cx, cy, round[i], round[i + 1], round[i + 2], round[i + 3])
    end
    Kit.set(0x000000, 0.6)
    love.graphics.line(round)
    love.graphics.circle("line", cx, cy, 3)

    -- The trail, from where the button went down to the horse
    local from = self.aim - self.lap
    local sx, sy = Ring.point(cx, cy, path, from)
    if math.abs(self.lap) > 0.05 then
        -- The trail turns green while something slows the horse
        Kit.set(self:slowed() and 0x7d9447 or self:windUp() > 0 and 0xffffff or 0xfdf6e3)
        line(4 + 2 * self:windUp(), along(cx, cy, path, from, self.aim, 0.08))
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
        if not enemy.hiding and not self:shutOut(enemy) then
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
        if thing.fuse and thing.kind == "kegs" then
            local x, y = middle(thing)
            Art.reach(x, y, Level.BLAST, math.min(1, thing.fuse / Level.FUSE))
        end
    end
    for _, keg in ipairs(self.flying) do -- where a thrown keg will blow
        local left = keg.time - keg.age
        if left < 0.6 then Art.reach(keg.x2, keg.y2, Level.BLAST, left / 0.6) end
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
    for _, hide in ipairs(self.hides) do
        -- An empty bush is drawn behind the man who sprang from it
        if self:onScreen(hide.x, hide.y) then
            table.insert(standing, { base = hide.y + (hide.empty and -20 or 2), draw = function() Art.hide(hide.x, hide.y, hide.shake or 0, self.time) end })
        end
    end
    for _, enemy in ipairs(self.enemies) do
        if self:onScreen(enemy.x, enemy.y) and not enemy.hiding then
            local knife = self:knifeAmount(enemy)
            table.insert(standing, { base = enemy.y + 1, draw = function()
                local dazed = (enemy.stunned or 0) > 0
                -- A small bob as he walks, and a hop of surprise as he notices
                local up = (enemy.moving or 0) > 0 and math.abs(math.sin(self.time * 9 + (enemy.phase or 0))) * 2 or 0
                if (enemy.hop or 0) > 0 then up = math.sin(math.pi * enemy.hop / Men.HOP) * 8 end
                Art.soldier(enemy.x, enemy.y - up, enemy, dazed and math.sin(self.time * 7) * 0.25 or 0, 1, knife)
            end })
        end
    end
    -- He blinks after a wound, but not while a test keeps him safe for longer
    if self.safeFor <= 0 or self.safeFor > 2 or math.floor(self.time * 10) % 2 == 0 then
        -- In the air he is over the fence, so in front of it, and over bamboo in front of everything near
        table.insert(standing, { base = self.y + (self.leap and (self.leap.tall and 200 or 45) or 2), draw = function()
            local gallop = self.riding and not self.leap and math.sin(self.aim * 8) * 2 or 0
            Art.rider(self.x, self.y, self.facing, gallop, not self.leap and not Map.dry(self.x, self.y, Map.MUD),
                self.beard, self.blade, self.way, self.height)
        end })
    end
    Art.drawSorted(standing)
    self:drawMarks() -- over the fences, which would hide them
    if self.landed then Art.dust(self.landed.x, self.landed.y, self.landed.age / 0.3) end

    -- Warnings stay on top, so nothing hides them
    for _, enemy in ipairs(self.enemies) do
        if self:onScreen(enemy.x, enemy.y) then
            local up = enemy.kind == "horse" and 11 or enemy.kind == "captain" and 13 or 0
            if (enemy.armor or 0) > 0 then Art.plates(enemy.x, enemy.y - 37, enemy.armor) end
            if (enemy.stunned or 0) > 0 then Art.daze(enemy.x, enemy.y - up, self.time) end
            if enemy.lost then
                -- In a bubble, so it reads over pale ground
                local high = enemy.y - (enemy.kind == "captain" and 50 or 21 + up)
                Kit.set(0x000000)
                love.graphics.circle("fill", enemy.x, high, 9)
                Kit.set(0xfdf6e3)
                love.graphics.circle("fill", enemy.x, high, 7.5)
                Kit.text("?", enemy.x, high - 9, { size = 14, width = 20, color = Kit.color(0x000000) })
            end
            if enemy.aiming then
                Kit.text("!", enemy.x, enemy.y - (enemy.kind == "pot" and 38 or enemy.kind == "captain" and 58 or 27 + up), { size = 13, width = 20, color = Kit.color(0x9d4e3d) })
            end
        end
    end
    for _, keg in ipairs(self.flying) do Art.flying(keg, math.min(1, keg.age / keg.time)) end
    for _, thing in ipairs(self.breakables) do
        if thing.fuse and thing.kind == "kegs" then
            local x, y = middle(thing)
            Art.spark(x, y, math.min(1, thing.fuse / Level.FUSE), self.time)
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

-- The ring of each kind of man on the Level Map, and the letter that tells it apart without color
local KINDS = {
    spear = { "S", 0xffe14a, "spearman" }, gun = { "G", 0xff7a52, "gunner" }, pot = { "T", 0x7dff6a, "thrower" },
    horse = { "H", 0x4fd8ff, "horseman" }, captain = { "C", 0xff86e0, "captain" },
}

local function mark(x, y, kind, hidden)
    local letter, color = KINDS[kind][1], KINDS[kind][2]
    Kit.set(0x000000, hidden and 0.35 or 0.75)
    love.graphics.circle("fill", x, y, 18, 32)
    local pieces = hidden and 8 or 1 -- a dashed ring for a man in a bush
    for i = 0, pieces - 1 do
        local from = i * 2 * math.pi / pieces
        local len = 2 * math.pi / pieces * (hidden and 0.6 or 1)
        for _, layer in ipairs({ { 0x000000, 9 }, { color, 5 } }) do
            Kit.set(layer[1])
            love.graphics.setLineWidth(layer[2])
            love.graphics.arc("line", "open", x, y, 20, from, from + len, 24)
        end
    end
    love.graphics.setLineWidth(1)
    Kit.text(letter, x + 1, y - 16, { size = 27, width = 40, color = Kit.color(0x000000) })
    Kit.text(letter, x, y - 17, { size = 27, width = 40, color = Kit.color(color) })
end

-- How many men are at each of the places now. Each place is a section; the first takes in the breach before it.
function Level:counts()
    local counts = {}
    for i = 1, #Map.places do counts[i] = 0 end
    for _, enemy in ipairs(self.enemies) do
        local at = 1
        for number = 2, FORT do
            if enemy.x >= Map.sections[number].west then at = number end
        end
        counts[at] = counts[at] + 1
    end
    return counts
end

-- Everything written over the picture of the map, in map pixels
function Level:legend()
    for _, enemy in ipairs(self.enemies) do mark(enemy.x, enemy.y - 5, enemy.kind or "spear", enemy.hiding) end
    local counts = self:counts()
    for number, place in ipairs(Map.places) do
        local px, y = Map.at(place[2], 0), number % 2 == 1 and 6 or 48
        Kit.set(0xfdf6e3)
        love.graphics.rectangle("fill", px - 170, y, 340, 38, 8, 8)
        Kit.text(number .. ". " .. place[1] .. ": " .. counts[number], px, y + 1, { size = 27, width = 340 })
    end
    -- The key, on the water under the field
    local x, y = 90, Map.height - 50
    Kit.set(0xfdf6e3)
    love.graphics.rectangle("fill", x, y - 4, 1560, 46, 8, 8)
    x = x + 30
    for _, kind in ipairs({ "spear", "gun", "pot", "horse", "captain" }) do
        mark(x, y + 19, kind)
        Kit.text(KINDS[kind][3], x + 28, y + 2, { align = "left", width = 200, size = 27 })
        x = x + 220
    end
    mark(x, y + 19, "spear", true)
    Kit.text("in a bush", x + 28, y + 2, { align = "left", width = 200, size = 27 })
    Kit.text("Mạc left: " .. self:left(), x + 210, y + 2, { align = "left", width = 220, size = 27 })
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
            self:legend()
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
    love.graphics.rectangle("fill", 192, 2, 46, 34, 4, 4) -- the hearts, and under them the jumps
    for i = 1, JUMPS do
        local filled = i <= self.jumps and 1 or i == self.jumps + 1 and self.mending / JUMP_BACK or nil
        Art.horseshoe(BASE_W - 2 - 15 * (JUMPS - i + 1) + 7, 27, filled)
    end
    Kit.text("Mạc left " .. self:left(), 8, 2, { align = "left", width = 110, size = 11 })
end

return Level
