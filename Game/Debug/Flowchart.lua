-- Draws the whole game as a flowchart, top to bottom: menus, levels, their sub-levels and the cutscenes.
-- Level order and titles come from LevelList, sub-levels from Tests/Parts.lua, and the cutscenes still to
-- be made from Documents/Design/story.md. Only the scenes already in the code are listed here.
-- It is drawn as a PDF with the Mac's own drawing calls, so it stays sharp at any zoom.
local ffi = require("ffi")
local Mac = require("Game.Debug.MacMenu")
local LevelList = require("Game.Levels.LevelList")
local LevelEnum = require("Game.Levels.LevelEnum")
local Parts = require("Tests.Parts")

local send, class, get, set, text = Mac.send, Mac.class, Mac.get, Mac.set, Mac.text

ffi.cdef [[
    typedef struct { double x, y; } FlowPoint;
    typedef struct { double x, y, width, height; } FlowRect;
    void *CGDataConsumerCreateWithCFData(void *data);
    void *CGPDFContextCreate(void *consumer, const FlowRect *mediaBox, void *info);
    void CGPDFContextBeginPage(void *context, void *info);
    void CGPDFContextEndPage(void *context);
    void CGPDFContextClose(void *context);
    void CGContextRelease(void *context);
    void CGDataConsumerRelease(void *consumer);
    void CGContextTranslateCTM(void *context, double x, double y);
    void CGContextScaleCTM(void *context, double x, double y);
    void *CTFontManagerCreateFontDescriptorFromData(void *data);
    void *CTFontCreateWithFontDescriptor(void *descriptor, double size, void *matrix);
]]

local Flowchart = {}

local WIDTH, MARGIN = 820, 24
local MAIN = 390                 -- width of the boxes in the main column
local SIDE = MARGIN + MAIN + 28  -- where the sub-level boxes start
local SIDE_WIDTH = WIDTH - SIDE - MARGIN
local GAP, PAD = 22, 10

-- Steps a level goes through by itself or in order, which are not parts you can jump to
local STAGES = {
    NgocHoi = { "Title and camera drop", "Siege tower rolls, guns fire", "Enemy cannon balls wreck the top floors",
        "\"Out of ammo!\"" },
    SoldierDropBall = { "Walk to the ball", "Pick it up and carry it", "Drop it down the tower" },
    SoldierLoadCannon = { "Load the charge", "Fetch the ball", "Carry it back and load it" },
    TowerBlastFort = { "Tower rolls into place", "Aim and fire" },
    MusicGroove = { "Gongs", "The two generals", "Thọ Xương river", "Two dragons", "Stopped at the red X",
        "March to Tam Điệp", "Waiting for the fifth", "Charge (crank only)", "The knot (crank only)", "The mound" },
    Ending = { "Gia Long on his throne", "Who stood behind him", "The roulette", "The three colours",
        "The flag grows", "Into the yellow flag", "Gunboat", "Gunboat turning", "The map", "The door", "The shell",
        "The hit", "The door opens", "Full speed" },
}

-- Cutscenes and loading pictures the game really plays, around each level
local BEFORE = {
    SoldierDropBall = { "Loading painting: Hoàng Hổ" },
    TowerBlastFort = { "Loading painting: Hoàng Hổ" },
    PhucAnhEscape = { "The talk before Hà Tiên: maps, the Bangkok court and the walk (F next, hold F skip)" },
}
-- Ball Drop has a loading painting too, but the ball transition skips it
local AFTER = {
    NgocHoi = { "Zoom in on the man at the top of the tower, who drops a cannon ball" },
    SoldierDropBall = { "Transition: the ball carries over into Ball Drop" },
}

local STYLES = {
    screen = { fill = 0xececef, edge = 0x8e8e93, label = "Screen" },
    level = { fill = 0xdcecff, edge = 0x007aff, label = "Level" },
    scene = { fill = 0xf1e3f9, edge = 0xaf52de, label = "Cutscene in the game" },
    planned = { fill = 0xfff6e8, edge = 0xc93400, label = "Planned cutscene, not in the game", dashed = true },
}

local function nameOf(level)
    for name, value in pairs(LevelEnum) do
        if value == level then return name end
    end
end

-- story.md as { before = { [place] = blocks }, after = { [place] = blocks } }, place being the number in LevelList
local function readStory()
    local story = { before = {}, after = {} }
    local waiting = {} -- cards between chapters, shown before the next level
    local place, block

    local function add(side, at, title, lines)
        story[side][at] = story[side][at] or {}
        table.insert(story[side][at], { title = title, lines = lines })
        return lines
    end
    local function placeOf(title)
        for i, entry in ipairs(LevelList) do
            if entry.title == title then return i end
        end
    end
    local bonus
    for i, entry in ipairs(LevelList) do
        if entry.bonus then bonus = i end
    end

    local section
    for line in love.filesystem.lines("Documents/Design/story.md") do
        local heading = line:match("^## (.+)")
        if heading then
            section, block = heading, nil
            place = tonumber(heading:match("^(%d+)%. "))
            if heading:find("^Bonus") then place = bonus end
            if place then
                for _, cards in ipairs(waiting) do add("before", place, cards.title, cards.lines) end
                waiting = {}
            end
        elseif line:find("^%*%*") then
            local label = line:match("^%*%*(.-)%*%*")
            block = nil
            if label == "Cards" then
                block = {}
                table.insert(waiting, { title = section, lines = block })
            elseif place and (label == "Before" or label == "With the flag pages") then
                block = add("before", place, label, {})
            elseif place and (label == "After" or label == "After the gunboat pages" or label == "Last card") then
                block = add("after", place, label, {})
            end
        elseif line:find("^|") then
            -- The table of the four short levels: | **Title** | card before | card after |
            local title, before, after = line:match("^| %*%*(.-)%*%* | (.-) | (.-) |")
            local at = title and placeOf(title)
            if at then
                for _, cards in ipairs(waiting) do add("before", at, cards.title, cards.lines) end
                waiting = {}
                add("before", at, "Before", { before })
                add("after", at, "After", { after })
            end
        elseif block then
            local card = line:match("^%d+%. (.+)")
            if card then
                table.insert(block, card)
            elseif line ~= "" then
                block = nil
            end
        end
    end
    return story
end

local FONT = "Resources/Fonts/Itim/Itim-Regular.ttf"

local function nsData(bytes)
    return send("void *(*)(void *, void *, const void *, unsigned long)", class("NSData"),
        "dataWithBytes:length:", bytes, #bytes)
end

-- LÖVE's copy of the font measures the text, AppKit's draws it
local fonts, inks, descriptor = {}, {}, nil
local function font(size)
    fonts[size] = fonts[size] or love.graphics.newFont(FONT, size)
    return fonts[size]
end

local function ink(size)
    if not inks[size] then
        descriptor = descriptor
            or ffi.C.CTFontManagerCreateFontDescriptorFromData(nsData(love.filesystem.read(FONT)))
        inks[size] = ffi.C.CTFontCreateWithFontDescriptor(descriptor, size, nil) -- also an NSFont
    end
    return inks[size]
end

local function colour(hex)
    return send("void *(*)(void *, void *, double, double, double, double)", class("NSColor"),
        "colorWithSRGBRed:green:blue:alpha:",
        math.floor(hex / 65536) / 255, math.floor(hex / 256) % 256 / 255, hex % 256 / 255, 1)
end

local function rounded(x, y, width, height, radius)
    return send("void *(*)(void *, void *, FlowRect, double, double)", class("NSBezierPath"),
        "bezierPathWithRoundedRect:xRadius:yRadius:", ffi.new("FlowRect", x, y, width, height), radius, radius)
end

local function fill(path, hex)
    get(colour(hex), "setFill")
    get(path, "fill")
end

local function stroke(path, hex, dashed)
    get(colour(hex), "setStroke")
    send("void (*)(void *, void *, double)", path, "setLineWidth:", 1.5)
    if dashed then
        send("void (*)(void *, void *, const double *, long, double)", path, "setLineDash:count:phase:",
            ffi.new("double[2]", 5, 4), 2, 0)
    end
    get(path, "stroke")
end

-- A path through the points given as x, y, x, y, ...
local function through(...)
    local path, points = get(class("NSBezierPath"), "bezierPath"), { ... }
    for i = 1, #points, 2 do
        send("void (*)(void *, void *, FlowPoint)", path, i == 1 and "moveToPoint:" or "lineToPoint:",
            ffi.new("FlowPoint", points[i], points[i + 1]))
    end
    return path
end

local function words(value, x, y, size, hex)
    local look = get(class("NSMutableDictionary"), "dictionary")
    send("void (*)(void *, void *, void *, void *)", look, "setObject:forKey:", ink(size), text("NSFont"))
    send("void (*)(void *, void *, void *, void *)", look, "setObject:forKey:", colour(hex), text("NSColor"))
    send("void (*)(void *, void *, FlowPoint, void *)", text(value), "drawAtPoint:withAttributes:",
        ffi.new("FlowPoint", x, y), look)
end

-- A box is { style, title, lines }. Its height depends on how the text wraps.
local function measure(box, width)
    local height = PAD * 2
    local function count(value, size)
        local _, wrapped = font(size):getWrap(value, width - PAD * 2)
        return #wrapped * font(size):getHeight()
    end
    height = height + count(box.title, 14)
    for _, line in ipairs(box.lines or {}) do height = height + count(line, 12) end
    return height
end

local function drawBox(box, x, y, width)
    local style, height = STYLES[box.style], measure(box, width)
    local shape = rounded(x, y, width, height, 8)
    fill(shape, style.fill)
    stroke(shape, style.edge, style.dashed)

    local at = y + PAD
    local function write(value, size, tint)
        local _, wrapped = font(size):getWrap(value, width - PAD * 2)
        for _, line in ipairs(wrapped) do
            words(line, x + PAD, at, size, tint)
            at = at + font(size):getHeight()
        end
    end
    write(box.title, 14, 0x1d1d1f)
    for _, line in ipairs(box.lines or {}) do write(line, 12, 0x55555a) end
end

local function arrow(x, from, to)
    stroke(through(x, from, x, to - 6), 0x8e8e93)
    fill(through(x - 4, to - 7, x + 4, to - 7, x, to), 0x8e8e93)
end

-- The chart as a list of rows: a box in the main column, and maybe boxes beside it
local function rows()
    local story = readStory()
    local list = {}
    local function row(style, title, lines, sides, apart)
        table.insert(list, { box = { style = style, title = title, lines = lines }, sides = sides or {}, apart = apart })
    end
    local function planned(side, place)
        for _, block in ipairs(story[side][place] or {}) do
            row("planned", "Planned: " .. block.title, block.lines)
        end
    end
    local function scenes(table_, name)
        for _, title in ipairs(table_[name] or {}) do row("scene", title) end
    end
    local function partsOf(level)
        local about = {}
        for _, part in ipairs(Parts) do
            if LevelEnum[part.level] == level then table.insert(about, part.about) end
        end
        return about
    end
    local function level(place, entry, apart)
        local name = nameOf(entry.level)
        local sides = {}
        local parts = partsOf(entry.level)
        if #parts > 1 then table.insert(sides, { style = "level", title = "Sub-levels", lines = parts }) end
        if STAGES[name] then
            local lines = {}
            for i, stage in ipairs(STAGES[name]) do lines[i] = i .. ". " .. stage end
            local title = name == "Ending" and "Pages (a cutscene, F turns them)" or "Stages, in order"
            table.insert(sides, { style = name == "Ending" and "scene" or "level", title = title, lines = lines })
        end
        local title = (entry.bonus and "Bonus: " or place .. ". ") .. entry.title
        row("level", title, { name }, sides, apart)
    end

    row("screen", "Start menu", { "New game: starts the story over at level 1",
        "Continue: the furthest level reached", "Levels: the level selector" },
        { { style = "screen", title = "Level selector", lines = { "Opens any level, including the bonus" } } })
    row("scene", "New game opening: the menu picture animates, a star, a flash")
    for place, entry in ipairs(LevelList) do
        if not entry.bonus then
            local name = nameOf(entry.level)
            planned("before", place)
            scenes(BEFORE, name)
            level(place, entry)
            scenes(AFTER, name)
            planned("after", place)
        end
    end
    row("screen", "Back to the start menu")
    for place, entry in ipairs(LevelList) do
        if entry.bonus then
            row("screen", "Level selector", { "Bonus levels are outside the story" }, nil, true)
            planned("before", place)
            level(place, entry)
            row("screen", "Back to the start menu")
        end
    end
    return list
end

local TOP = 96 -- room for the legend

local function heightOf(row)
    local side = 0
    for _, box in ipairs(row.sides) do side = side + measure(box, SIDE_WIDTH) + 8 end
    return math.max(measure(row.box, MAIN), side - 8)
end

local function draw(list, height)
    fill(rounded(0, 0, WIDTH, height, 0), 0xffffff)
    words("Game flow", MARGIN, 14, 20, 0x1d1d1f)

    local x = MARGIN
    for _, key in ipairs({ "screen", "level", "scene", "planned" }) do
        local style = STYLES[key]
        local swatch = rounded(x, 46, 14, 14, 3)
        fill(swatch, style.fill)
        stroke(swatch, style.edge)
        words(style.label, x + 20, 45, 12, 0x1d1d1f)
        x = x + 34 + font(12):getWidth(style.label)
    end
    words("Winning a level goes down the chart. Losing retries it. Pause can restart or return to the menu.",
        MARGIN, 68, 12, 0x6e6e73)

    local y, bottom = TOP, nil -- bottom: where the box above ends
    for index, row in ipairs(list) do
        if index > 1 and not row.apart then arrow(MARGIN + MAIN / 2, bottom, y) end
        drawBox(row.box, MARGIN, y, MAIN)
        bottom = y + measure(row.box, MAIN)
        local at = y
        for i, box in ipairs(row.sides) do
            if i == 1 then stroke(through(MARGIN + MAIN, at + 18, SIDE, at + 18), 0x8e8e93) end
            drawBox(box, SIDE, at, SIDE_WIDTH)
            at = at + measure(box, SIDE_WIDTH) + 8
        end
        y = y + heightOf(row) + GAP
    end
end

-- Returns the chart as a PDF in an NSData, and its width and height in points
function Flowchart.render()
    local list = rows()
    local height = TOP + MARGIN
    for _, row in ipairs(list) do height = height + heightOf(row) + GAP end
    height = math.ceil(height - GAP)

    local C = ffi.C
    local data = get(class("NSMutableData"), "data")
    local consumer = C.CGDataConsumerCreateWithCFData(data)
    local page = C.CGPDFContextCreate(consumer, ffi.new("FlowRect", 0, 0, WIDTH, height), nil)
    C.CGPDFContextBeginPage(page, nil)
    -- Count down from the top, as LÖVE does
    C.CGContextTranslateCTM(page, 0, height)
    C.CGContextScaleCTM(page, 1, -1)
    get(class("NSGraphicsContext"), "saveGraphicsState")
    set(class("NSGraphicsContext"), "setCurrentContext:", send("void *(*)(void *, void *, void *, bool)",
        class("NSGraphicsContext"), "graphicsContextWithCGContext:flipped:", page, true))
    draw(list, height)
    get(class("NSGraphicsContext"), "restoreGraphicsState")
    C.CGPDFContextEndPage(page)
    C.CGPDFContextClose(page)
    C.CGContextRelease(page)
    C.CGDataConsumerRelease(consumer)
    return data, WIDTH, height
end

return Flowchart
