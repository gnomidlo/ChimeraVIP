-- Run from the repository root after changing loader.lua or src/core/hash.lua.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local data = assert(file:read("*a"))
    assert(file:close())
    return data
end

local function update(path, current, expected)
    if current == expected then return end
    if arg[1] == "--check" then error(path .. " is stale. Run lua tools/sync_loader.lua.") end
    local file = assert(io.open(path, "wb"))
    assert(file:write(expected))
    assert(file:close())
end

local hash = read("src/core/hash.lua"):gsub("\r\n", "\n")
local body, exports = hash:gsub("\nchimera_vip%.hash=H\nreturn H%s*$", "\nreturn H\n")
assert(exports == 1, "hash.lua needs a final chimera_vip.hash assignment and return")
local loader_path = "loader.lua"
local original = read(loader_path)
local loader, markers = original:gsub("\r\n", "\n"):gsub("%-%- BEGIN GENERATED GIT BLOB HASH\n.-%-%- END GENERATED GIT BLOB HASH", function()
    return "-- BEGIN GENERATED GIT BLOB HASH\nlocal hash = (function()\n" .. body .. "end)()\n-- END GENERATED GIT BLOB HASH"
end)
assert(markers == 1, "loader.lua must contain one generated hash block")
assert(not loader:find("]]>", 1, true), "loader.lua must fit in a CDATA block")
local package_path = "packages/ChimeraVIP.xml"
local original_package = read(package_path)
local package_xml, blocks = original_package:gsub("\r\n", "\n"):gsub("<!%[CDATA%[.-%]%]>", function()
    return "<![CDATA[\n" .. loader .. "]]>"
end)
assert(blocks == 1, "ChimeraVIP.xml must contain one script CDATA block")
update(loader_path, original, loader)
update(package_path, original_package, package_xml)
