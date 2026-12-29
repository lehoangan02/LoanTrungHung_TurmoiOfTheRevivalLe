-- Kegs and pots. Each keg and each pot is its own thing: hit, lit and broken by itself. The four of a set go off one
-- after another. A blast throws the kegs left in its set outward, and they blow where they land.
local Kit = require("Game.Levels.Kit")
local Sfx = require("Game.Audio.Sfx")
local Map = require("Game.Levels.ThangLong.Map")
local Strike = require("Game.Levels.ThangLong.Strike")
local Men = require("Game.Levels.ThangLong.Men")

local Kegs = {}

Kegs.FUSE, Kegs.BLAST = 1, 22
-- One pot's cloud, and how far out from the middle of its set it lies. The four overlap, and together cover about what
-- a single cloud of radius 48 would.
Kegs.CLOUD, Kegs.CLOUD_OUT, Kegs.CLOUD_TIME = 28, 18, 4
Kegs.FLIGHT, Kegs.GAP, Kegs.GAP_MOST = 0.55, 0.1, 0.35
local THROW_NEAR, THROW_FAR = 20, 45

local function middle(r) return r.x + r.w / 2, r.y + r.h / 2 end
local function gap() return Kegs.GAP + love.math.random() * (Kegs.GAP_MOST - Kegs.GAP) end

local function shuffle(list)
    for i = #list, 2, -1 do
        local j = love.math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

-- fresh: called as a set is used up, to order a new one if the level wants it
function Kegs.install(Level, fresh)
    -- The others of its set still standing
    function Level:mates(thing)
        local mates = {}
        for _, other in ipairs(self.breakables) do
            if other ~= thing and other.set and other.set == thing.set then table.insert(mates, other) end
        end
        return mates
    end

    -- Light each in turn, in any order, the first after `first` seconds
    function Level:light(list, first)
        local after = first
        for _, thing in ipairs(shuffle(list)) do
            if not thing.fuse then
                thing.fuse = after
                after = after + gap()
            end
        end
    end

    local function take(level, thing)
        for i, other in ipairs(level.breakables) do
            if other == thing then
                table.remove(level.breakables, i)
                break
            end
        end
        level.changes = level.changes + 1
    end

    local function usedUp(level, thing)
        if not thing.set then return end
        for _, list in ipairs({ level.breakables, level.flying }) do
            for _, other in ipairs(list) do
                if other.set == thing.set then return end
            end
        end
        fresh(level, thing)
    end

    -- Where a keg thrown off that way comes down: on open ground, never in a wall
    local function landing(level, x, y, away)
        for i = 0, 15 do
            local a = away + (love.math.random() - 0.5) * 1.2 + i * 0.8
            local far = THROW_NEAR + love.math.random() * (THROW_FAR - THROW_NEAR)
            local lx, ly = x + math.cos(a) * far, y + math.sin(a) * far
            local r = Map.hit(level.breakables, lx, ly, 8)
            if Map.dry(lx, ly) and not Map.hit(Map.solids, lx, ly, 8)
                and not (r and (r.kind == "door" or r.kind == "bar" or r.kind == "crate")) then
                return lx, ly
            end
        end
        return x, y
    end

    -- A keg going up at a point. It throws whatever is left of its set, and lights any other keg in its reach.
    function Level:explode(x, y, set)
        local victims, saved = self:kill(x, y, Kegs.BLAST, set)
        table.insert(self.strikes, Strike.blast(x, y, Kegs.BLAST, victims))
        if saved then self:crack(saved, set) end
        Sfx.play("boom")
        self:shake(4)
        if Kit.distance(x, y, self.x, self.y) < Kegs.BLAST then self:hurt("Blown up!") end
        self:alert(x, y, Men.BLAST_HEARD)

        local mates, reached = {}, {}
        for _, thing in ipairs(self.breakables) do
            if thing.kind == "kegs" then
                local tx, ty = middle(thing)
                if thing.set and thing.set == set then
                    table.insert(mates, thing)
                elseif Kit.distance(x, y, tx, ty) < Kegs.BLAST then
                    table.insert(reached, thing)
                end
            end
        end
        for _, thing in ipairs(reached) do thing.fuse = math.min(thing.fuse or math.huge, gap()) end
        local after = Kegs.FLIGHT
        for _, keg in ipairs(shuffle(mates)) do
            take(self, keg)
            local kx, ky = middle(keg)
            local lx, ly = landing(self, kx, ky, math.atan2(ky - keg.cy, kx - keg.cx))
            table.insert(self.flying, { x1 = kx, y1 = ky, x2 = lx, y2 = ly, age = 0, time = after, set = set,
                kind = "kegs", cx = keg.cx, cy = keg.cy })
            after = after + gap()
        end
    end

    -- Break a crate or one pot, or set off one keg
    function Level:smash(thing)
        take(self, thing)
        local x, y = middle(thing)
        if thing.kind == "kegs" then
            self:explode(x, y, thing.set)
        elseif thing.kind == "pots" then
            local dx, dy = 0, 0
            if thing.cx then dx, dy = x > thing.cx and 1 or -1, y > thing.cy and 1 or -1 end
            table.insert(self.clouds, { x = (thing.cx or x) + dx * Kegs.CLOUD_OUT, y = (thing.cy or y) + dy * Kegs.CLOUD_OUT,
                age = 0, set = thing.set })
            Sfx.play("crack")
        end
        usedUp(self, thing)
    end

    -- A shot: the one it hits goes off at once, and the rest of its set follow
    function Level:setOff(thing)
        local mates = thing.kind == "pots" and self:mates(thing)
        self:smash(thing)
        if mates then self:light(mates, gap()) end
    end

    function Level:flyKegs(dt)
        for i = #self.flying, 1, -1 do
            local keg = self.flying[i]
            keg.age = keg.age + dt
        end
        local i = 1
        while i <= #self.flying do
            local keg = self.flying[i]
            if keg.age >= keg.time then
                table.remove(self.flying, i)
                self:explode(keg.x2, keg.y2, keg.set)
                usedUp(self, keg)
            else
                i = i + 1
            end
        end
    end
end

return Kegs
