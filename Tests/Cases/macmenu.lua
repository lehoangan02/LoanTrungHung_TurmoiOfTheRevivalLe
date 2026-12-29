-- The calls into AppKit behind the Mac menus and the flow and map windows, which are made every frame
if love.system.getOS() ~= "OS X" then
    io.stdout:write("SKIP  macmenu: not macOS\n")
    return {}
end

return {
    { "a method can be called far more often than LuaJIT has room for new C types", function()
        local Mac = require("Game.Debug.MacMenu")
        local string = Mac.class("NSString")
        -- Asks a class for itself: opens nothing and allocates nothing. Parsing the signature on every call failed
        -- with "table overflow" after about 16,000 of them.
        for _ = 1, 200000 do Mac.get(string, "class") end
        assert(Mac.get(string, "class") == string, "wrong answer")
    end },
}
