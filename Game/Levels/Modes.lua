-- How hard a ride: the modes a level can offer, and the one chosen last. A level that offers them has a table
-- `modes`, keyed as below, each entry { hearts, armor, returns }: `returns` is how many plates of armor can come back
-- in one ride (nil: as many as are lost). The hearts and armor themselves are in Kit.lua, the screen that asks is in
-- Game/UI/ModeScreenUI.lua. The choice has its own file, so that a new game does not forget it.
local Modes = {
    list = { { key = "easy", name = "Easy" }, { key = "medium", name = "Medium" }, { key = "hard", name = "Hard" } },
    default = "medium",
    file = "mode.txt",
    force = nil, -- a key: open levels on it without asking (tests and practice starts)
}

local function find(key)
    for index, mode in ipairs(Modes.list) do
        if mode.key == key then return index, mode end
    end
end

function Modes.index(key)
    return find(key) or find(Modes.default)
end

function Modes.name(key)
    return Modes.list[Modes.index(key)].name
end

-- The mode chosen last, or the default if none was, or the file cannot be made sense of
function Modes.load()
    local text = love.filesystem.getInfo(Modes.file, "file") and love.filesystem.read(Modes.file)
    local key = type(text) == "string" and text:match("^(%a+)%s*$")
    return find(key) and key or Modes.default
end

function Modes.save(key)
    if find(key) then love.filesystem.write(Modes.file, key) end
end

return Modes
