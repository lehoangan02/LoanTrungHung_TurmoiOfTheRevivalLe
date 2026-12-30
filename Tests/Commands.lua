-- Command line for jumping to and testing parts of the game. See Tests/README.md.
local Commands = {}

local Driver = require("Tests.Driver")
local parts = require("Tests.Parts")

local realPrint = print

local function findPart(name)
    for _, part in ipairs(parts) do
        if part.name == name then return part end
    end
end

local function usage(problem)
    if problem then realPrint(problem .. "\n") end
    realPrint("love . play <part>            play from that part")
    realPrint("love . test [part ...]        run the automatic tests (all of them, or just these)")
    realPrint("love . shot <part> [seconds]  save a picture of that part, optionally some seconds in")
    realPrint("love . review-story             save every line of the talk as the player sees it on the Mac")
    realPrint("\nParts:")
    for _, part in ipairs(parts) do
        realPrint(string.format("  %-16s %s", part.name, part.about))
    end
end

local function openPart(part, ask)
    Driver.takeControls()
    Driver.openPart(part, ask)
end

-- Every line of the talk, saved at the size and sharpness of the Mac window, each after its picture has played
local function reviewStory()
    love.window.setMode(BASE_W * 3, BASE_H * 3, { highdpi = true, vsync = 0 })
    love.resize(BASE_W * 3, BASE_H * 3)
    Driver.takeControls()
    Driver.openLevel("HaTienStory")
    love.filesystem.createDirectory("review-story")
    local level, lines = Driver.level("HaTienStory"), require("Game.Levels.HaTienStory.Lines")
    for number, line in ipairs(lines) do
        level.line, level.lineTime = number, 1000
        local ends = love.timer.getTime() + (line.loop and 4 or 3.5)
        while love.timer.getTime() < ends do -- videos run on the real clock
            Driver.wait(1 / 30)
            love.timer.sleep(1 / 60)
        end
        love.graphics.captureScreenshot(function(image)
            image:encode("png", string.format("review-story/%02d.png", number))
        end)
        Driver.draw()
        realPrint("line " .. number .. " of " .. #lines)
    end
    realPrint("Saved in " .. love.filesystem.getSaveDirectory() .. "/review-story")
    love.event.quit(0)
end

local function play(part)
    openPart(part, true)
    Driver.releaseControls()
    love.timer.step() -- do not count the skipped time as one long frame
end

local function shot(part, seconds)
    love.window.setMode(480, 480, { vsync = 0 })
    love.resize(480, 480)
    openPart(part)
    Driver.wait(seconds)
    local file = part.name .. ".png"
    love.graphics.captureScreenshot(function(image)
        image:encode("png", file)
        realPrint("Saved " .. love.filesystem.getSaveDirectory() .. "/" .. file)
        love.event.quit(0)
    end)
end

-- Test files are Tests/Cases/<name>.lua and return { { "what it checks", function }, ... }
local function test(names)
    if #names == 0 then
        for _, file in ipairs(love.filesystem.getDirectoryItems("Tests/Cases")) do
            local name = file:match("^(.+)%.lua$")
            if name then table.insert(names, name) end
        end
    end

    love.window.setMode(BASE_W, BASE_H, { vsync = 0 })
    love.resize(BASE_W, BASE_H)
    Driver.takeControls()
    -- Nor over the player's chosen mode
    local Modes = require("Game.Levels.Modes")
    Modes.file = "mode-test.txt"
    love.filesystem.remove(Modes.file)

    local passed, failed = 0, 0
    for _, name in ipairs(names) do
        for _, case in ipairs(require("Tests.Cases." .. name)) do
            local description, run = case[1], case[2]
            local log = {}
            print = function(...)
                local line = {}
                for i = 1, select("#", ...) do line[i] = tostring((select(i, ...))) end
                table.insert(log, table.concat(line, "\t"))
            end
            math.randomseed(1)
            love.math.setRandomSeed(1)
            local ok, message = xpcall(run, debug.traceback)
            print = realPrint

            if ok then
                passed = passed + 1
                realPrint("PASS  " .. name .. ": " .. description)
            else
                failed = failed + 1
                realPrint("FAIL  " .. name .. ": " .. description)
                realPrint(message)
                realPrint("Last game output:")
                for i = math.max(1, #log - 9), #log do realPrint("  " .. log[i]) end
            end
        end
    end
    realPrint(string.format("\n%d passed, %d failed", passed, failed))
    love.event.quit(failed == 0 and 0 or 1)
end

function Commands.run(args)
    io.stdout:setvbuf("line")
    -- Only "play" makes sound. The others run many times faster than real time, so their explosions come out of
    -- nowhere; "--sound" at the end turns it on for work on the sound itself.
    local loud = args[#args] == "--sound"
    if loud then table.remove(args) end
    local command, name = args[1], args[2]
    if command ~= "play" and not loud then love.audio.setVolume(0) end

    if command == "test" then
        local names = { unpack(args, 2) }
        for _, testName in ipairs(names) do
            if not love.filesystem.getInfo("Tests/Cases/" .. testName .. ".lua") then
                realPrint("No tests called '" .. testName .. "'. Test files are in Tests/Cases.")
                love.event.quit(1)
                return
            end
        end
        test(names)
        return
    end

    if command == "review-story" then
        reviewStory()
        return
    end

    if command ~= "play" and command ~= "shot" then
        usage(command ~= "help" and "Unknown command '" .. command .. "'")
        love.event.quit(command == "help" and 0 or 1)
        return
    end

    local part = name and findPart(name)
    if not part then
        usage(name and "Unknown part '" .. name .. "'" or "Which part?")
        love.event.quit(1)
    elseif command == "play" then
        play(part)
    else
        shot(part, tonumber(args[3]) or 0)
    end
end

return Commands
