-- Scrolling macOS windows for pictures: the flowchart behind Debug > View Flow, and View > Level Map.
-- LÖVE has only one window of its own, so these are made through AppKit, like the menu in MacMenu.lua.
-- Drag to move around. Zoom by scrolling, pinching or with the + and - keys; 0 resets. Zooming out stops when the
-- whole picture is in view, and a picture smaller than the window one way is kept in the middle.
local ffi = require("ffi")
local Mac = require("Game.Debug.MacMenu")
local Flowchart = require("Game.Debug.Flowchart")

local send, class, get, set, text = Mac.send, Mac.class, Mac.get, Mac.set, Mac.text

local FlowWindow = {}

local function new(name) return get(class(name), "alloc") end
local function setBool(receiver, selector, value)
    send("void (*)(void *, void *, bool)", receiver, selector, value)
end

local function number(receiver, selector) return send("double (*)(void *, void *)", receiver, selector) end
local function yes(receiver, selector) return send("bool (*)(void *, void *)", receiver, selector) end

-- title -> { window, scroll, view, the picture's width and height, frameWidth and frameHeight of the view,
--   seenWidth and seenHeight of the window's inside, whole: all of the picture is in view }
local windows = {}
local function entryOf(view)
    for _, entry in pairs(windows) do
        if entry.view == view then return entry end
    end
end

local function pointOf(view, event)
    local inWindow = send("FlowPoint (*)(void *, void *)", event, "locationInWindow")
    return send("FlowPoint (*)(void *, void *, FlowPoint, void *)", view, "convertPoint:fromView:", inWindow, nil)
end

local function visibleRect(view)
    local value = send("void *(*)(void *, void *, void *)", view, "valueForKey:", text("visibleRect"))
    local rect = ffi.new("FlowRect")
    send("void (*)(void *, void *, void *)", value, "getValue:", rect)
    return rect
end

local function middleOf(view)
    local seen = visibleRect(view)
    return ffi.new("FlowPoint", seen.x + seen.width / 2, seen.y + seen.height / 2)
end

local function contentSize(scroll) return send("FlowPoint (*)(void *, void *)", scroll, "contentSize") end

local function scrollTo(view, x, y)
    send("void (*)(void *, void *, FlowPoint)", view, "scrollPoint:", ffi.new("FlowPoint", x, y))
end

-- Sets the zoom so that the spot under `point` (in the view) stays where it is on the screen. The view is as
-- large as the picture, or as the window where that is larger, with the picture in its middle.
local function zoomTo(entry, scale, point)
    local view, scroll = entry.view, entry.scroll
    local seen, size = visibleRect(view), contentSize(scroll)
    entry.seenWidth, entry.seenHeight = size.x, size.y
    local whole = math.min(size.x / entry.width, size.y / entry.height, 1)
    scale = math.max(whole, math.min(4, scale))
    entry.whole = scale <= whole * 1.001
    -- Where the point is in the window, from 0 to 1, and how far from the middle of the picture
    local across, up = (point.x - seen.x) / seen.width, (point.y - seen.y) / seen.height
    local x, y = point.x - entry.frameWidth / 2, point.y - entry.frameHeight / 2
    entry.frameWidth = math.max(entry.width, size.x / scale)
    entry.frameHeight = math.max(entry.height, size.y / scale)

    send("void (*)(void *, void *, double)", scroll, "setMinMagnification:", whole)
    send("void (*)(void *, void *, double)", scroll, "setMagnification:", scale)
    send("void (*)(void *, void *, FlowPoint)", view, "setFrameSize:",
        ffi.new("FlowPoint", entry.frameWidth, entry.frameHeight))
    scrollTo(view, x + entry.frameWidth / 2 - across * size.x / scale, y + entry.frameHeight / 2 - up * size.y / scale)
end

local function zoom(view, factor, point)
    local entry = entryOf(view)
    zoomTo(entry, number(entry.scroll, "magnification") * factor, point)
end

local function cursor(name) return get(class("NSCursor"), name) end

local function drag(view, event)
    local seen, scale = visibleRect(view), number(entryOf(view).scroll, "magnification")
    scrollTo(view, seen.x - number(event, "deltaX") / scale, seen.y + number(event, "deltaY") / scale)
end

-- Any scroll zooms about the pointer. A mouse wheel moves in notches, a smooth mouse or trackpad in points.
local function wheel(view, event)
    local step = yes(event, "hasPreciseScrollingDeltas") and 0.01 or 0.1
    zoom(view, math.exp(number(event, "scrollingDeltaY") * step), pointOf(view, event))
end

local function pinch(view, event)
    zoom(view, math.max(0.2, 1 + number(event, "magnification")), pointOf(view, event))
end

local function key(view, event)
    local typed = ffi.string(send("const char *(*)(void *, void *)", get(event, "charactersIgnoringModifiers"),
        "UTF8String"))
    if typed == "=" or typed == "+" then zoom(view, 1.25, middleOf(view))
    elseif typed == "-" then zoom(view, 0.8, middleOf(view))
    elseif typed == "0" then zoomTo(entryOf(view), 1, middleOf(view))
    else return false end
    return true
end

-- An NSImageView that can be dragged and zoomed. The callbacks are kept here so they are not collected.
local callbacks = {}
local function chartViewClass()
    local name = "LoveFlowImageView"
    local found = class(name)
    if found ~= nil then return found end
    local C = ffi.C
    local cls = C.objc_allocateClassPair(class("NSImageView"), name, 0)
    local function method(selector, signature, types, run)
        local callback = ffi.cast(signature, run)
        table.insert(callbacks, callback)
        C.class_addMethod(cls, C.sel_registerName(selector), ffi.cast("void *", callback), types)
    end
    local onEvent = "void (*)(void *, void *, void *)"
    method("mouseDown:", onEvent, "v@:@", function() get(cursor("closedHandCursor"), "push") end)
    method("mouseUp:", onEvent, "v@:@", function() get(class("NSCursor"), "pop") end)
    method("mouseDragged:", onEvent, "v@:@", function(view, _, event) drag(view, event) end)
    method("scrollWheel:", onEvent, "v@:@", function(view, _, event) wheel(view, event) end)
    method("magnifyWithEvent:", onEvent, "v@:@", function(view, _, event) pinch(view, event) end)
    method("keyDown:", onEvent, "v@:@", function(view, _, event) key(view, event) end)
    -- With Command held, keys arrive here instead
    method("performKeyEquivalent:", "bool (*)(void *, void *, void *)", "B@:@",
        function(view, _, event) return key(view, event) end)
    method("acceptsFirstResponder", "bool (*)(void *, void *)", "B@:", function() return true end)
    C.objc_registerClassPair(cls)
    return cls
end

local function makeWindow(title, width, height)
    -- Titled, closable, miniaturizable, resizable
    local window = send("void *(*)(void *, void *, FlowRect, unsigned long, unsigned long, bool)", new("NSWindow"),
        "initWithContentRect:styleMask:backing:defer:", ffi.new("FlowRect", 0, 0, width, height), 15, 2, false)
    set(window, "setTitle:", text(title))
    setBool(window, "setReleasedWhenClosed:", false) -- closing only hides it, so it can be opened again
    get(window, "center")

    local scroll = send("void *(*)(void *, void *, FlowRect)", new("NSScrollView"), "initWithFrame:",
        ffi.new("FlowRect", 0, 0, width, height))
    setBool(scroll, "setHasVerticalScroller:", true)
    setBool(scroll, "setHasHorizontalScroller:", true)
    setBool(scroll, "setAllowsMagnification:", true)
    send("void (*)(void *, void *, double)", scroll, "setMaxMagnification:", 4)
    set(scroll, "setDocumentCursor:", cursor("openHandCursor"))
    set(window, "setContentView:", scroll)
    return window, scroll
end

-- A picture (NSData holding a PDF or PNG) as an NSImageView, width by height points
local function makeImageView(data, width, height)
    local image = send("void *(*)(void *, void *, void *)", new("NSImage"), "initWithData:", data)
    send("void (*)(void *, void *, FlowPoint)", image, "setSize:", ffi.new("FlowPoint", width, height))
    -- Draw from the PDF every time, never from a saved bitmap, so zooming stays sharp
    send("void (*)(void *, void *, long)", image, "setCacheMode:", 3)

    local view = send("void *(*)(void *, void *, FlowRect)", get(chartViewClass(), "alloc"), "initWithFrame:",
        ffi.new("FlowRect", 0, 0, width, height))
    set(view, "setImage:", image)
    get(image, "release")
    return view
end

-- Opening a title again puts the new picture in the same window. whole: start with all of it in view, and not at
-- its normal size from the top.
local function show(title, data, width, height, windowWidth, windowHeight, whole, background)
    local view = makeImageView(data, width, height)
    local entry = windows[title]
    if not entry then
        entry = {}
        entry.window, entry.scroll = makeWindow(title, windowWidth, windowHeight)
        windows[title] = entry
    end
    if background then
        set(entry.scroll, "setBackgroundColor:", send("void *(*)(void *, void *, double, double, double, double)",
            class("NSColor"), "colorWithSRGBRed:green:blue:alpha:", background[1], background[2], background[3], 1))
    end
    entry.view, entry.width, entry.height, entry.frameWidth, entry.frameHeight = view, width, height, width, height
    set(entry.scroll, "setDocumentView:", view)
    get(view, "release")
    set(entry.window, "makeKeyAndOrderFront:", nil)
    set(entry.window, "makeFirstResponder:", view) -- for the keys
    zoomTo(entry, whole and 0 or 1, middleOf(view))
    -- AppKit counts up from the bottom, so the top is at the highest point
    if not whole then scrollTo(view, 0, entry.frameHeight) end
end

-- Call every frame: fits the picture again after the window changes size
function FlowWindow.update()
    for _, entry in pairs(windows) do
        local size = contentSize(entry.scroll)
        if size.x > 0 and size.y > 0 and (size.x ~= entry.seenWidth or size.y ~= entry.seenHeight) then
            zoomTo(entry, entry.whole and 0 or number(entry.scroll, "magnification"), middleOf(entry.view))
        end
    end
end

function FlowWindow.open()
    local data, width, height = Flowchart.render()
    show("Game Flow", data, width, height, width + 16, 760) -- 16 for the scrollbar
end

-- picture: love ImageData, shown width by height points, so it can hold more pixels than that and stay sharp.
-- background: { r, g, b } round it
function FlowWindow.openPicture(title, picture, width, height, background)
    local png = picture:encode("png")
    local data = send("void *(*)(void *, void *, const char *, unsigned long)", class("NSData"),
        "dataWithBytes:length:", png:getString(), png:getSize())
    show(title, data, width, height, 1200, 460, true, background)
end

return FlowWindow
