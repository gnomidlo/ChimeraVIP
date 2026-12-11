-- Offline persistence fixtures, including Windows rename semantics.
local path = "/test/profile/ChimeraVIP-data/settings.lua"
local files, events, messages
local save_error, publish_error, restore_error, windows
local attempted, original

function getMudletHomeDir() return "/test/profile" end
function cecho(message) messages[#messages + 1] = message end
function registerAnonymousEventHandler() return 1 end
function raiseEvent(name, ...)
    events[#events + 1] = {name, ...}
    assert(files[path] == attempted, "event ran before the new file was in place")
end
function table.load(filename, destination)
    local data = files[filename]
    if type(data) ~= "table" then error("nieprawidlowy plik") end
    for key, value in pairs(chimera_vip.util.deep_copy(data)) do destination[key] = value end
    -- Mudlet does not return a result on successful table.load.
end
function table.save(filename, data)
    if save_error then
        files[filename] = "partial write"
        if save_error == "throw" then error("blad serializacji") end
        return nil, "brak miejsca"
    end
    attempted = chimera_vip.util.deep_copy(data)
    files[filename] = attempted
    return true
end
function os.remove(filename)
    if files[filename] == nil then return nil, "file not found" end
    files[filename] = nil
    return true
end
function os.rename(from, to)
    local data = files[from]
    if data == nil then return nil, "file not found" end
    if windows and files[to] ~= nil then return nil, "file already exists" end
    if data == attempted and to == path and publish_error then return nil, "publication failed" end
    if data == original and to == path and restore_error then return nil, "rollback failed" end
    files[from], files[to] = nil, data
    return true
end

local function restart()
    chimera_vip = {}
    chimera_overlay = nil
    local util = dofile("src/core/util.lua")
    util.ensure_dir = function() return true end
    util.file_exists = function(filename) return files[filename] ~= nil end
    return dofile("src/core/settings.lua")
end

local function start(on_disk)
    original, attempted = on_disk, nil
    files, events, messages = {[path] = original}, {}, {}
    save_error, publish_error, restore_error, windows = false, false, false, false
    return restart()
end

local function contains_message(fragment)
    return table.concat(messages):find(fragment, 1, true) ~= nil
end

local function has_archive(data)
    for name, value in pairs(files) do
        if name ~= path and value == data then return true end
    end
    return false
end

local settings = start({ui = {condition_font_size = "11"}, modules = {combat_colors = false}, extra = {"keep"}})
assert(settings:get("ui.states_font_size") == 11, "legacy font size was lost")
assert(settings:get("ui.condition_font_size") == nil, "old key was not migrated")
assert(not settings:is_module_enabled("combat_colors"), "false setting was lost")
settings:register_module("test", {default = false})
assert(not settings:is_module_enabled("test"), "registered default is unavailable")
assert(files[path] == original, "load/registration rewrote settings")
assert(settings:set_setting_value("ui_states_font_size", 12), "settings panel failed to save")
assert(#events == 1 and events[1][1] == "chimeraVipSettingsChanged")
assert(files[path].ui.states_font_size == 12 and settings:get("ui.states_font_size") == 12)
assert(files[path].extra[1] == "keep", "an unrelated setting was lost")

settings = start({ui = {states_font_size = 10}, modules = {combat_colors = true}})
save_error = true
assert(not settings:set_states_font_size(13), "serialization failure reported success")
assert(not settings:set("parent.child.leaf", 1), "generic setter hid a write failure")
assert(settings:get("parent") == nil, "failed nested setter mutated settings")
assert(not settings:set_setting_value("module_combat_colors", false))
assert(settings:toggle_module("combat_colors") == nil, "failed toggle advertised a new state")
assert(settings:command("modul combat_colors off"), "valid command was not handled")
dofile("src/ui/module_controls.lua"):toggle()
assert(settings:is_module_enabled("combat_colors") and settings:get("ui.states_font_size") == 10)
assert(files[path] == original and #events == 0, "write failure changed disk or emitted event")
assert(not has_archive("partial write"), "failed temporary write was left behind")
assert(contains_message("brak miejsca") and not contains_message("Kolory walki: OFF"))
save_error = "throw"
assert(not settings:set("ui.states_font_size", 12))
assert(files[path] == original and #events == 0 and contains_message("blad serializacji"))

settings = start({ui = {states_font_size = 10}, modules = {combat_colors = true}})
windows = true
assert(settings:toggle_module("combat_colors") == false, "working Windows swap failed")
assert(files[path].modules.combat_colors == false and #events == 1)

settings = start({ui = {states_font_size = 10}})
windows, publish_error = true, true
assert(not settings:set("ui.states_font_size", 12), "Windows publication failure reported success")
assert(files[path] == original and settings:get("ui.states_font_size") == 10 and #events == 0)
assert(not has_archive(attempted), "failed publication left temporary settings")

settings = start({ui = {states_font_size = 10}})
windows, publish_error, restore_error = true, true, true
assert(not settings:set("ui.states_font_size", 12))
assert(files[path] == nil and has_archive(original), "failed rollback lost the backup")
restore_error = false
settings = restart()
assert(files[path] == original and settings:get("ui.states_font_size") == 10, "restart did not recover the backup")

settings = start("return incomplete")
assert(files[path] == original and settings:get("ui.states_font_size") == 10)
assert(contains_message("Nie udalo sie wczytac ustawien"))
assert(settings:set("ui.states_font_size", 12), "settings could not recover from malformed file")
assert(files[path].ui.states_font_size == 12 and has_archive(original), "repair lost the malformed original")

settings = start({ui = "bad", modules = {combat_colors = false}, extra = {"keep"}})
assert(settings:get("ui.states_font_size") == 10 and not settings:is_module_enabled("combat_colors"))
assert(files[path] == original and settings.data.extra[1] == "keep")
assert(settings:set("ui.states_font_size", 14))
assert(files[path].ui.states_font_size == 14 and has_archive(original), "invalid section lost its original file")

local real_dofile = dofile
local compile = loadstring or load
local reads = 0
function dofile(filename)
    if filename ~= path then return real_dofile(filename) end
    reads = reads + 1
    return assert(compile(files[filename]))()
end
function table.unpickle(root, _, destination)
    for key, value in pairs(root) do destination[key] = value end
end
for _, malformed in ipairs({"", "return nil", "return false", "return {}", "return {1}"}) do
    reads = 0
    settings = start(malformed)
    assert(reads == 1 and contains_message("nieprawidlowy format pliku"))
    assert(settings:set("ui.states_font_size", 12))
    assert(has_archive(malformed), "repair lost the malformed original")
end
settings = start("return {{}}")
assert(settings:get("ui.states_font_size") == 10 and not contains_message("Nie udalo sie wczytac ustawien"))

print("PASS settings migration, write failures, Windows rollback and malformed-file recovery")
