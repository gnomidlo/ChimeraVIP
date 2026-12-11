chimera_vip = chimera_vip or {}
chimera_overlay = chimera_overlay or chimera_vip

local C = chimera_vip
local U = C.util
C.settings = C.settings or {}
local S = C.settings

S.data_dir = getMudletHomeDir() .. "/ChimeraVIP-data"
S.data_file = S.data_dir .. "/settings.lua"
S.data = S.data or {}
S.module_defs = {}
S.setting_defs = {}
S.defaults = {ui={states_font_size=10},modules={combat_colors=true}}
S.section_order = {interface=10, combat=20, xp=40, automation=60, system=90}

local merge_defaults = U.merge_defaults
local trim = U.trim
local pad = U.pad_right
local text_width = U.text_width

local function restore_previous(path)
    local backup = path .. ".replace-backup"
    if not U.file_exists(path) and U.file_exists(backup) then
        return os.rename(backup, path)
    end
    return true
end

local function replace_file(path, pending, preserve_original)
    local backup = path .. ".replace-backup"
    if preserve_original and U.file_exists(path) then
        local archive = path .. ".invalid"
        backup = archive
        local index = 0
        while U.file_exists(backup) do
            index = index + 1
            backup = archive .. "." .. index
        end
    else
        local moved, err = os.rename(pending, path)
        if moved or not U.file_exists(path) then return moved, err end

        -- Windows does not replace an existing destination with os.rename.
        if U.file_exists(backup) then
            local removed, remove_err = os.remove(backup)
            if not removed then return false, remove_err end
        end
    end

    local saved, backup_err = os.rename(path, backup)
    if not saved then return false, backup_err end
    local moved, err = os.rename(pending, path)
    if not moved then
        local restored, restore_err = os.rename(backup, path)
        if not restored then
            return false, tostring(err) .. ". Poprzedni plik: " .. backup .. " (" .. tostring(restore_err) .. ")"
        end
        return false, err
    end
    if not preserve_original then os.remove(backup) end
    return true
end

local function save_failed(err)
    cecho("\n<red>[ChimeraVIP]<reset> Nie udalo sie zapisac ustawien: " .. tostring(err) .. "\n")
    return false
end

local function load_saved_settings(path, loaded)
    if type(table.unpickle) ~= "function" then return table.load(path, loaded) end

    -- Mudlet's table.load ignores a chunk returning nil or false. Check the
    -- serialized structure before using the same decoder, without running it twice.
    local tables = dofile(path)
    if type(tables) ~= "table" or type(tables[1]) ~= "table" then
        return false, "nieprawidlowy format pliku"
    end
    table.unpickle(tables[1], tables, loaded)
end

local function persist_setting(settings, parts, value)
    local parent, index = settings.data, 1
    while index < #parts and type(parent[parts[index]]) == "table" do
        parent = parent[parts[index]]
        index = index + 1
    end

    -- Retain the first replaced node, including an ancestor that was missing
    -- or had a different type, so a failed save can restore it unchanged.
    for i = #parts, index + 1, -1 do value = {[parts[i]] = value} end
    local key = parts[index]
    local previous = parent[key]
    parent[key] = value
    if settings:save() then return true end
    parent[key] = previous
    return false
end

local function normalize_module_id(id)
    id=trim(id):lower():gsub("%-","_"):gsub("%s+","_")
    local aliases={kolory="combat_colors",walka="combat_colors",combat="combat_colors",combatcolors="combat_colors",kolory_walki="combat_colors"}
    return aliases[id] or id
end

function S:register_setting(id, definition)
    id = trim(id):lower():gsub("%s+", "_")
    if id == "" or type(definition) ~= "table" then return false end
    local def = {}
    for key, value in pairs(definition) do def[key] = value end
    def.id = id
    def.type = tostring(def.type or "toggle")
    def.section = tostring(def.section or "system")
    def.title = tostring(def.title or id)
    def.description = tostring(def.description or "")
    def.order = tonumber(def.order) or 100
    self.setting_defs[id] = def
    return true
end

function S:get_setting_value(id)
    local def = self.setting_defs[tostring(id or "")]
    if not def then return nil end
    if type(def.getter) == "function" then
        local ok, value = pcall(def.getter)
        if ok then return value end
        return def.default
    end
    if def.path then return self:get(def.path, def.default) end
    return def.default
end

function S:set_setting_value(id, value)
    local def = self.setting_defs[tostring(id or "")]
    if not def then return false end
    if def.type == "toggle" then value = value == true end
    if def.type == "choice" and type(def.options) == "table" then
        local valid = false
        for _, option in ipairs(def.options) do
            local option_value = type(option) == "table" and option.value or option
            if tostring(option_value) == tostring(value) then value = option_value; valid = true; break end
        end
        if not valid then return false end
    end
    if type(def.setter) == "function" then
        local ok, result = pcall(def.setter, value)
        if not ok or result == false then return false end
        raiseEvent("chimeraVipSettingsChanged", def.path or def.id, value)
        return true
    end
    if def.path then return self:set(def.path, value) end
    return false
end

function S:list_settings()
    local list = {}
    for _, def in pairs(self.setting_defs) do list[#list + 1] = def end
    table.sort(list, function(a, b)
        local sa = self.section_order[a.section] or 1000
        local sb = self.section_order[b.section] or 1000
        if sa ~= sb then return sa < sb end
        if a.order ~= b.order then return a.order < b.order end
        return a.title:lower() < b.title:lower()
    end)
    return list
end

function S:register_module(id,definition)
    id=normalize_module_id(id); if id=="" then return false end; definition=definition or {}
    self.module_defs[id]={id=id,title=tostring(definition.title or id),description=tostring(definition.description or ""),default=definition.default~=false}
    self.defaults.modules=self.defaults.modules or {}; if self.defaults.modules[id]==nil then self.defaults.modules[id]=self.module_defs[id].default end
    self:register_setting("module_" .. id, {
        type="toggle", section=definition.section or "system", order=definition.order or 100,
        title=self.module_defs[id].title, description=self.module_defs[id].description,
        default=self.module_defs[id].default,
        getter=function() return S:is_module_enabled(id, self.module_defs[id].default) end,
        setter=function(value) return S:set_module_enabled(id, value == true) end,
    })
    return true
end
function S:load()
    U.ensure_dir(self.data_dir)
    local loaded = {}
    local restored, restore_err = restore_previous(self.data_file)
    local source = restored and self.data_file or self.data_file .. ".replace-backup"
    if not restored then
        cecho("\n<orange>[ChimeraVIP]<reset> Nie udalo sie przywrocic pliku ustawien: "
            .. tostring(restore_err) .. ". Wczytuje kopie " .. source .. ".\n")
    end

    local problem
    if U.file_exists(source) then
        local ok, result, err = pcall(load_saved_settings, source, loaded)
        if not ok or result == false or (result == nil and err ~= nil) then
            problem = (not ok and result) or err or "nieprawidlowy plik"
            loaded = {}
        end
    end
    for _, section in ipairs({"ui", "modules"}) do
        if loaded[section] ~= nil and type(loaded[section]) ~= "table" then
            problem = "nieprawidlowy format sekcji " .. section
            loaded[section] = nil
        end
    end
    if problem then
        cecho("\n<orange>[ChimeraVIP]<reset> Nie udalo sie wczytac ustawien: " .. tostring(problem)
            .. ". Zachowano plik " .. source .. ".\n")
    end
    self.preserve_original = problem ~= nil

    loaded.ui = loaded.ui or {}
    if loaded.ui.states_font_size == nil then loaded.ui.states_font_size = loaded.ui.condition_font_size end
    loaded.ui.condition_font_size = nil
    loaded.ui.condition_font_family = nil
    merge_defaults(loaded, self.defaults)
    local size = tonumber(loaded.ui.states_font_size) or 10
    loaded.ui.states_font_size = math.max(7, math.min(14, math.floor(size + 0.5)))
    loaded.modules.combat_colors = loaded.modules.combat_colors ~= false
    self.data = loaded
end
function S:save()
    if not U.ensure_dir(self.data_dir) then return save_failed(self.data_dir) end
    local path = self.data_file
    local restored, restore_err = restore_previous(path)
    if not restored then return save_failed(restore_err) end

    local pending = path .. ".tmp"
    local ok, result, err = pcall(table.save, pending, self.data)
    if not ok or result ~= true then
        os.remove(pending)
        return save_failed((not ok and result) or err or "table.save")
    end
    local moved, move_err = replace_file(path, pending, self.preserve_original)
    if not moved then
        os.remove(pending)
        return save_failed(move_err)
    end
    self.preserve_original = false
    return true
end
function S:get(path,fallback)
    local node=self.data; for part in tostring(path or ""):gmatch("[^%.]+") do if type(node)~="table" then return fallback end; node=node[part]; if node==nil then return fallback end end; return node
end
function S:set(path,value)
    local parts={}; for part in tostring(path or ""):gmatch("[^%.]+") do parts[#parts+1]=part end; if #parts==0 then return false end
    if not persist_setting(self, parts, value) then return false end
    raiseEvent("chimeraVipSettingsChanged",path,value)
    return true
end
function S:set_states_font_size(size)
    size=tonumber(size); if not size then return false end; size=math.floor(size+0.5)
    if size<7 or size>14 then cecho("\n<yellow>[ChimeraVIP]<reset> Rozmiar czcionki musi byc w zakresie 7-14.\n"); return false end
    if not self:set("ui.states_font_size",size) then return false end
    cecho("\n<aquamarine>[ChimeraVIP]<reset> Rozmiar tekstu okna stanow: "..tostring(size)..".\n"); return true
end
S.set_condition_font_size=S.set_states_font_size
function S:is_module_enabled(id,fallback)
    id=normalize_module_id(id); local value=self.data.modules and self.data.modules[id]
    if value==nil then if fallback~=nil then return fallback==true end; local definition=self.module_defs[id]; if definition then return definition.default~=false end; local default=self.defaults.modules and self.defaults.modules[id]; return default~=false end
    return value==true
end
function S:set_module_enabled(id,enabled)
    id=normalize_module_id(id); if id=="" or not self.module_defs[id] then return false end
    enabled = enabled == true
    if not persist_setting(self, {"modules", id}, enabled) then return false end
    raiseEvent("chimeraVipModuleChanged",id,enabled)
    return true
end
function S:toggle_module(id)
    id=normalize_module_id(id); if not self.module_defs[id] then return nil end
    local next_value = not self:is_module_enabled(id)
    if not self:set_module_enabled(id,next_value) then return nil end
    return next_value
end
function S:show_modules()
    hecho("\n\n#C7B9E8CHIMERAVIP — MODULY\n#2B303C------------------------------------------")
    local ids={}; for id in pairs(self.module_defs) do ids[#ids+1]=id end
    table.sort(ids,function(a,b) return self.module_defs[a].title:lower()<self.module_defs[b].title:lower() end)
    local title_width=0; for _,id in ipairs(ids) do title_width=math.max(title_width,text_width(self.module_defs[id].title)) end; title_width=title_width+2
    for _,id in ipairs(ids) do
        local definition=self.module_defs[id]; local enabled=self:is_module_enabled(id)
        hecho("\n#AEB6C5"..pad(definition.title,title_width)..(enabled and "#A8DCC2ON" or "#F0A8B8OFF"))
        if definition.description~="" then hecho("\n  #AEB6C5"..definition.description) end
    end
    hecho("\n")
end
function S:show()
    if C.settings_panel and type(C.settings_panel.open)=="function" then C.settings_panel:open(); return end
    hecho("\n\n#C7B9E8CHIMERAVIP — USTAWIENIA\n#2B303C--------------------------------------------------")
    for _, def in ipairs(self:list_settings()) do
        hecho("\n#AEB6C5" .. pad(def.title, 30) .. "#D8DCE6" .. tostring(self:get_setting_value(def.id)))
    end
    hecho("\n")
end
function S:command(argument)
    local raw=trim(argument); local lower=raw:lower(); if lower=="" then self:show(); return true end
    if lower=="moduly" or lower=="modules" then self:show_modules(); return true end
    local size=lower:match("^rozmiar%s+(%d+)$") or lower:match("^size%s+(%d+)$"); if size then self:set_states_font_size(size); return true end
    local module_id,state=lower:match("^modul%s+(%S+)%s+(%S+)$")
    if module_id and state then
        module_id=normalize_module_id(module_id); local definition=self.module_defs[module_id]
        if not definition then cecho("\n<yellow>[ChimeraVIP]<reset> Nie znam modulu '"..tostring(module_id).."'. Uzyj /cvip moduly.\n"); return true end
        local enabled
        if state=="on" or state=="wlacz" or state=="włącz" or state=="1" then enabled=true
        elseif state=="off" or state=="wylacz" or state=="wyłącz" or state=="0" then enabled=false
        elseif state=="toggle" or state=="przelacz" or state=="przełącz" then enabled=self:toggle_module(module_id)
        else cecho("\n<yellow>[ChimeraVIP]<reset> Uzyj on, off albo toggle.\n"); return true end
        if enabled == nil then return true end
        if state~="toggle" and state~="przelacz" and state~="przełącz"
            and not self:set_module_enabled(module_id,enabled) then return true end
        cecho("\n<aquamarine>[ChimeraVIP]<reset> "..definition.title..": "..(enabled and "ON" or "OFF")..".\n"); return true
    end
    cecho("\n<yellow>[ChimeraVIP]<reset> Nieznane ustawienie. Uzyj /cvip ustawienia.\n"); return false
end

S:load()
S:register_setting("ui_states_font_size", {
    type="choice", section="interface", order=10,
    title="Rozmiar tekstu stanow", description="Oficjalne okna stanow druzyny, wrogow i innych.",
    path="ui.states_font_size", default=10,
    options={7,8,9,10,11,12,13,14},
})
S:register_module("combat_colors",{title="Kolory walki",description="Pastelowe prefiksy obrazen zamiast oficjalnego gags.",default=true,section="combat",order=10})
return S
