-- Adds menus to the Mac menu bar. LÖVE has no API for this, so it talks to AppKit through the Objective-C runtime.
-- A menu is a list of { title, items = {...} } for a submenu, or { title, choose = function } for something to pick.
-- Give a pick a checked = function to tick it while that returns true.
local ffi = require("ffi")

ffi.cdef [[
    void *objc_getClass(const char *name);
    void *sel_registerName(const char *name);
    void *objc_allocateClassPair(void *superclass, const char *name, size_t extraBytes);
    void objc_registerClassPair(void *cls);
    bool class_addMethod(void *cls, void *name, void *imp, const char *types);
    void objc_msgSend(void);
]]

local C = ffi.C
local MacMenu = {}

-- objc_msgSend has to be cast to the exact signature of each method. Each signature is made into a type once: LuaJIT
-- makes a new one every time it reads a signature and never frees it, so casting with the string runs out of room
-- ("table overflow") after some thousands of calls, and the windows call every frame.
local types = {}
local function send(signature, receiver, selector, ...)
    local type = types[signature]
    if not type then
        type = ffi.typeof(signature)
        types[signature] = type
    end
    return ffi.cast(type, C.objc_msgSend)(receiver, C.sel_registerName(selector), ...)
end

local function class(name) return C.objc_getClass(name) end
local function get(receiver, selector) return send("void *(*)(void *, void *)", receiver, selector) end
local function set(receiver, selector, value) send("void (*)(void *, void *, void *)", receiver, selector, value) end

local function text(value)
    return send("void *(*)(void *, void *, const char *)", class("NSString"), "stringWithUTF8String:", value)
end

local choices = {} -- menu item tag -> what picking it does
local picked      -- the last thing picked, waiting for MacMenu.update
local target, callback
local ticks = {}   -- menu items that show a tick, with what decides it

local function tick()
    for _, entry in ipairs(ticks) do
        send("void (*)(void *, void *, long)", entry.item, "setState:", entry.checked() and 1 or 0)
    end
end

local function makeTarget()
    local cls = C.objc_allocateClassPair(class("NSObject"), "LoveMenuTarget", 0)
    -- Only remember the choice here: this runs while macOS is still handling the click
    callback = ffi.cast("void (*)(void *, void *, void *)", function(_, _, item)
        picked = choices[tonumber(send("long (*)(void *, void *)", item, "tag"))]
    end)
    C.class_addMethod(cls, C.sel_registerName("pick:"), ffi.cast("void *", callback), "v@:@")
    C.objc_registerClassPair(cls)
    return get(get(cls, "alloc"), "init")
end

local function newItem(title, action)
    return send("void *(*)(void *, void *, void *, void *, void *)", get(class("NSMenuItem"), "alloc"),
        "initWithTitle:action:keyEquivalent:", text(title), action, text(""))
end

local function addTo(menu, entry, index)
    local item = newItem(entry.title, entry.choose and C.sel_registerName("pick:") or nil)
    if entry.items then
        local submenu = send("void *(*)(void *, void *, void *)", get(class("NSMenu"), "alloc"), "initWithTitle:",
            text(entry.title))
        for _, child in ipairs(entry.items) do addTo(submenu, child) end
        set(item, "setSubmenu:", submenu)
    else
        table.insert(choices, entry.choose)
        set(item, "setTarget:", target)
        send("void (*)(void *, void *, long)", item, "setTag:", #choices)
        if entry.checked then table.insert(ticks, { item = item, checked = entry.checked }) end
    end
    if index then
        send("void (*)(void *, void *, void *, long)", menu, "insertItem:atIndex:", item, index)
    else
        set(menu, "addItem:", item)
    end
end

-- For other debug code that talks to AppKit
MacMenu.send, MacMenu.class, MacMenu.get, MacMenu.set, MacMenu.text = send, class, get, set, text

-- Call once per menu, after the window is open. index is its place in the menu bar, 0 being the app menu.
function MacMenu.add(entry, index)
    target = target or makeTarget()
    addTo(get(get(class("NSApplication"), "sharedApplication"), "mainMenu"), entry, index)
    tick()
end

-- Call every frame: does whatever was picked
function MacMenu.update()
    local choose = picked
    picked = nil
    if choose then
        choose()
        tick()
    end
end

return MacMenu
