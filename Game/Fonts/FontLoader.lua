local FontLoader = {}
FontLoader.__index = FontLoader

-- Set to "Geo" to draw all the game's text in the old pixel font (View > Font in the Mac menu bar)
FontLoader.choice = nil
-- The game's title has its own lettering, which stays whatever is picked
local SPECIAL = { BirthstoneBounce = true }

local function load(name, size)
    local fontPath = "Resources/Fonts/" .. name .. "/" .. name .. "-Regular.ttf"
    return love.graphics.newFont(fontPath, size, "mono")
end

local instance = nil
function FontLoader:getInstance()
    if instance == nil then
        instance = setmetatable({}, FontLoader)
    end
    return instance
end

function FontLoader:loadFont(name, fontSize)
    local fontSize = fontSize or 16
    if type(fontSize) ~= "number" or fontSize ~= fontSize then fontSize = 16 end
    fontSize = math.max(2, math.floor(fontSize))
    if not SPECIAL[name] then name = FontLoader.choice or name end
    local font = load(name, fontSize)
    -- Geo has no Vietnamese letters, so those come from Itim
    if name == "Geo" then font:setFallbacks(load("Itim", fontSize)) end
    -- font:setFilter("nearest", "nearest")
    return font
end

return FontLoader