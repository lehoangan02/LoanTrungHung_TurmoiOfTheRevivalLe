-- The window behind Debug > View Flow: the flowchart from Flowchart.lua in a scrolling macOS window.
-- LÖVE has only one window of its own, so this one is made through AppKit, like the menu in MacMenu.lua.
-- Drag to move around. Zoom by scrolling, pinching or with the + and - keys; 0 resets.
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

local window, scroll

-- Zooms so that the spot under `point` (in the chart) stays where it is
local function zoom(factor, point)
    local to = math.max(0.1, math.min(4, number(scroll, "magnification") * factor))
    send("void (*)(void *, void *, double, FlowPoint)", scroll, "setMagnification:centeredAtPoint:", to, point)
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

local function cursor(name) return get(class("NSCursor"), name) end

local function drag(view, event)
    local seen, scale = visibleRect(view), number(scroll, "magnification")
    send("void (*)(void *, void *, FlowPoint)", view, "scrollPoint:", ffi.new("FlowPoint",
        seen.x - number(event, "deltaX") / scale, seen.y + number(event, "deltaY") / scale))
end

-- Any scroll zooms about the pointer. A mouse wheel moves in notches, a smooth mouse or trackpad in points.
local function wheel(view, event)
    local step = yes(event, "hasPreciseScrollingDeltas") and 0.01 or 0.1
    zoom(math.exp(number(event, "scrollingDeltaY") * step), pointOf(view, event))
end

local function key(view, event)
    local typed = ffi.string(send("const char *(*)(void *, void *)", get(event, "charactersIgnoringModifiers"),
        "UTF8String"))
    local seen = visibleRect(view)
    local middle = ffi.new("FlowPoint", seen.x + seen.width / 2, seen.y + seen.height / 2)
    if typed == "=" or typed == "+" then zoom(1.25, middle)
    elseif typed == "-" then zoom(0.8, middle)
    elseif typed == "0" then zoom(1 / number(scroll, "magnification"), middle)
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
    method("keyDown:", onEvent, "v@:@", function(view, _, event) key(view, event) end)
    -- With Command held, keys arrive here instead
    method("performKeyEquivalent:", "bool (*)(void *, void *, void *)", "B@:@",
        function(view, _, event) return key(view, event) end)
    method("acceptsFirstResponder", "bool (*)(void *, void *)", "B@:", function() return true end)
    C.objc_registerClassPair(cls)
    return cls
end

local function makeWindow(width, height)
    -- Titled, closable, miniaturizable, resizable
    local window = send("void *(*)(void *, void *, FlowRect, unsigned long, unsigned long, bool)", new("NSWindow"),
        "initWithContentRect:styleMask:backing:defer:", ffi.new("FlowRect", 0, 0, width, height), 15, 2, false)
    set(window, "setTitle:", text("Game Flow"))
    setBool(window, "setReleasedWhenClosed:", false) -- closing only hides it, so it can be opened again
    get(window, "center")

    local scroll = send("void *(*)(void *, void *, FlowRect)", new("NSScrollView"), "initWithFrame:",
        ffi.new("FlowRect", 0, 0, width, height))
    setBool(scroll, "setHasVerticalScroller:", true)
    setBool(scroll, "setHasHorizontalScroller:", true)
    setBool(scroll, "setAllowsMagnification:", true) -- pinch to zoom
    send("void (*)(void *, void *, double)", scroll, "setMinMagnification:", 0.1)
    send("void (*)(void *, void *, double)", scroll, "setMaxMagnification:", 4)
    set(scroll, "setDocumentCursor:", cursor("openHandCursor"))
    set(window, "setContentView:", scroll)
    return window, scroll
end

-- The chart as an NSImageView at its size in points
local function makeImageView()
    local data, width, height = Flowchart.render()
    local image = send("void *(*)(void *, void *, void *)", new("NSImage"), "initWithData:", data)
    -- Draw from the PDF every time, never from a saved bitmap, so zooming stays sharp
    send("void (*)(void *, void *, long)", image, "setCacheMode:", 3)

    local view = send("void *(*)(void *, void *, FlowRect)", get(chartViewClass(), "alloc"), "initWithFrame:",
        ffi.new("FlowRect", 0, 0, width, height))
    set(view, "setImage:", image)
    get(image, "release")
    return view, width, height
end

function FlowWindow.open()
    local view, width, height = makeImageView()
    if not window then window, scroll = makeWindow(width + 16, 760) -- 16 for the scrollbar
    end
    set(scroll, "setDocumentView:", view)
    get(view, "release")
    -- AppKit counts up from the bottom, so the start of the game is at the highest point
    send("void (*)(void *, void *, FlowPoint)", view, "scrollPoint:", ffi.new("FlowPoint", 0, height))
    set(window, "makeKeyAndOrderFront:", nil)
    set(window, "makeFirstResponder:", view) -- for the keys
end

return FlowWindow
