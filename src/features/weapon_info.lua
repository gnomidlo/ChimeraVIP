-- ChimeraVIP / Equipment appraisal: replace recognised lines in place.
chimera_vip = chimera_vip or {}
chimera_overlay = chimera_overlay or chimera_vip
local C = chimera_vip
local U = C.util
C.weapon_info = C.weapon_info or {}
chimera_overlay.weapon_info = C.weapon_info
local W = C.weapon_info

-- Cancel timers from older versions on hot reload, recovering pending text.
if type(W.reset_capture) == "function" then pcall(W.reset_capture, W) end
if W.capture_timer then pcall(killTimer, W.capture_timer) end
if W.summary_timer then pcall(killTimer, W.summary_timer) end
W.capture, W.capture_timer, W.summary_timer = nil, nil, nil
for _, name in ipairs({"hide_line","restore_lines","touch_capture","ensure_capture",
    "reset_capture","finish_summary","schedule_summary","show_summary"}) do W[name] = nil end
W.trigger_ids = W.trigger_ids or {}
W.alias_ids = W.alias_ids or {}

local colors = U.palette
local trim = U.trim
local normalize = U.normalize

local CONDITION_LEVELS = {
    -- "w znakomitym stanie" jest wspolne dla skal 5- i 7-stopniowej;
    -- maksimum ustalamy dopiero, gdy linia KP/broni okresli rodzaj sprzetu.
    ["w znakomitym stanie"] = {maximum=true},

    -- Pozostaly sprzet, w tym tarcze: skala 1-5.
    ["lekko podniszczony"] = {current=4, maximum=5},
    ["lekko podniszczona"] = {current=4, maximum=5},
    ["lekko podniszczone"] = {current=4, maximum=5},
    ["w kiepskim stanie"] = {current=3, maximum=5},
    ["w oplakanym stanie"] = {current=2, maximum=5},
    ["gotowy sie rozpasc w kazdej chwili"] = {current=1, maximum=5},
    ["gotowa sie rozpasc w kazdej chwili"] = {current=1, maximum=5},
    ["gotowe sie rozpasc w kazdej chwili"] = {current=1, maximum=5},

    -- Bron: skala 1-7.
    ["w dobrym stanie"] = {current=6, maximum=7},
    ["liczne walki wyryly swoje pietno"] = {current=5, maximum=7},
    ["w zlym stanie"] = {current=4, maximum=7},
    ["w bardzo zlym stanie"] = {current=3, maximum=7},
    ["wymaga natychmiastowej konserwacji"] = {current=2, maximum=7},
    ["wymagaja natychmiastowej konserwacji"] = {current=2, maximum=7},
    ["moze peknac w kazdej chwili"] = {current=1, maximum=7},
}

local DURATION_RANGES = {
    ["bardzo dlugo"] = ">48h",
    ["dlugo"] = "24-48h",
    ["troche"] = "6-24h",
    ["troszke"] = "6-24h",
    ["krotko"] = "1-6h",
    ["bardzo krotko"] = "<1h",
}

local function parse_money(text)
    local raw = normalize(text)
    local value = {mt=0, z=0, s=0, m=0}
    value.mt = tonumber(raw:match("(%d+)%s+mithryl")) or 0
    value.z = tonumber(raw:match("(%d+)%s+zlot")) or 0
    value.s = tonumber(raw:match("(%d+)%s+srebr")) or 0
    value.m = tonumber(raw:match("(%d+)%s+miedz")) or 0
    if value.mt == 0 and value.z == 0 and value.s == 0 and value.m == 0 then
        value.m = tonumber(raw:match("(%d+)%s+miedziak")) or 0
    end
    return value
end

local function colored_money(value, P)
    if type(value) ~= "table" then return P.text_muted .. "-" end
    local parts = {}
    if (value.mt or 0) > 0 then parts[#parts + 1] = P.lavender .. tostring(value.mt) .. "mt" end
    if (value.z or 0) > 0 then parts[#parts + 1] = P.yellow .. tostring(value.z) .. "z" end
    if (value.s or 0) > 0 then parts[#parts + 1] = P.text .. tostring(value.s) .. "s" end
    if (value.m or 0) > 0 or #parts == 0 then parts[#parts + 1] = P.peach .. tostring(value.m or 0) .. "m" end
    return table.concat(parts, P.text_muted .. " ")
end

local function format_weight(grams)
    grams = tonumber(grams)
    if not grams then return "-" end
    if grams >= 1000 then
        local kg = grams / 1000
        if kg == math.floor(kg) then return tostring(math.floor(kg)) .. " kg" end
        return string.format("%.3f", kg):gsub("0+$", ""):gsub("%.$", "") .. " kg"
    end
    return tostring(math.floor(grams)) .. " g"
end

local function condition_level(text)
    local key = normalize(text)
    return CONDITION_LEVELS[key]
end

local function condition_color(current, maximum, P)
    if not current or not maximum then return P.text end
    if current == maximum then return P.lavender end
    if maximum == 7 and current == 6 then return P.mint end
    if current >= 4 then return P.yellow end
    if current == 3 then return P.peach end
    if current <= 2 then return P.rose end
    return P.text
end

local function duration_range(text)
    local key = normalize(text)
    return DURATION_RANGES[key] or trim(text)
end

local function armor_damage_line(rows, key, label, color, P)
    local parts = {}
    for _, row in ipairs(rows or {}) do
        parts[#parts + 1] = P.text_muted .. row.location .. ": " .. P.text .. tostring(row[key])
    end
    return "\n    " .. color .. string.format("%-10s", label .. ":") .. table.concat(parts, P.text_muted .. " | ")
end


-- Context is only used to disambiguate shared condition phrases and magic
-- expiry lines. Nothing is buffered for later rendering; no timers are used.
local function line_number()
    if type(getLineNumber) ~= "function" then return nil end
    local ok, n = pcall(getLineNumber)
    return ok and tonumber(n) or nil
end

local function near(marker, max_lines)
    if not marker or os.time() - marker.time > 4 then return false end
    local n = line_number()
    return not n or not marker.line or (n >= marker.line and n - marker.line <= max_lines)
end

local function touch(c)
    c.time, c.line = os.time(), line_number()
    return c
end

function W:context()
    if near(self.context_state, 16) then return self.context_state end
    self.context_state = nil
end

function W:start()
    local kind = near(self.armor_hint, 4) and "armor" or nil
    self.armor_hint = nil
    self.context_state = touch({kind=kind, named=true})
    return self.context_state
end

function W:ensure()
    local c = self:context()
    if not c then c = self:start(); c.named = false end
    return touch(c)
end

local function field(P, label, value, color)
    return P.text_muted .. label .. ": " .. (color or P.text) .. tostring(value)
end

local function row(P, label, value, color)
    return "  " .. field(P,label,value,color)
end

local function sep(P)
    return P.text_muted .. "  |  "
end

local function condition(P, description, current, maximum)
    local c = W:context()
    if not c then return end
    touch(c)
    local mapped = condition_level(description)
    local n, max = tonumber(current), tonumber(maximum)
    if mapped and not n then
        if mapped.maximum == true then
            if c.kind then
                max = c.kind == "weapon" and 7 or 5
                n = max
            else
                -- At this point the server may not yet have identified the
                -- item as weapon or armor. Do not invent the scale.
                return row(P,"Stan","znakomity (maks.)",P.lavender)
            end
        else n, max = mapped.current, mapped.maximum end
    end
    if n and max then
        return row(P,"Stan",n .. "/" .. max,condition_color(n,max,P))
    end
end

local function money_text(raw, P)
    local rest = normalize(raw):gsub("%d+%s+mithryl%a*", ""):gsub("%d+%s+zlot%a*", "")
        :gsub("%d+%s+srebr%a*", ""):gsub("%d+%s+miedz%a*", "")
        :gsub("monet%a*", ""):gsub("%f[%a]i%f[%A]", ""):gsub("[%s,]", "")
    if rest ~= "" or not raw:match("%d") then return nil end
    return colored_money(parse_money(raw), P)
end

function W:parse_armor(text)
    local rows = {}
    for chunk in tostring(text or ""):gmatch("[^,]+") do
        local loc, a,b,c = trim(chunk):match("^(.-)%s+(%d+)/(%d+)/(%d+)$")
        if not loc or loc == "" then return nil end
        rows[#rows+1] = {location=trim(loc),pierce=tonumber(a),slash=tonumber(b),blunt=tonumber(c)}
    end
    if #rows == 0 then return nil end
    return rows
end

function W:show_help()
    local P = colors()
    hecho("\n" .. P.lavender .. "SPRZET - OCENA"
        .. "\n" .. P.text_muted .. "Rozpoznane linie broni i pancerza sa zastepowane w miejscu, bez dodatkowej karty."
        .. "\n" .. P.text_muted .. "Stan: 1-5 dla pancerza, 1-7 dla broni; jesli rodzaj nie jest jeszcze znany, maks. bez zgadywania skali."
        .. "\n" .. P.text_muted .. "KP: klute / ciete / obuchowe; SUMA = WYW + SKUT."
        .. "\n" .. P.mint .. "/bron pomoc" .. P.text_muted .. "  ta pomoc\n")
end

function W:install()
    U.clear_triggers(self)
    U.clear_aliases(self)
    self.context_state, self.armor_hint = nil, nil

    local function add(pattern, renderer)
        self.trigger_ids[#self.trigger_ids+1] = tempRegexTrigger(pattern, function()
            local text = renderer(colors(), unpack(matches,2))
            if type(text) == "string" and text ~= "" then U.replace_color_line(text) end
        end)
    end

    add([[^Oceniasz starannie (.+)\.\s*$]], function(P,item)
        W:start()
        return P.lavender .. "OCENA" .. P.text_muted .. " - " .. P.text .. trim(item)
    end)
    add([[^Wyglada na to, ze jest (.+?)\.\s*\[(\d+)/(\d+)\]\s*$]],condition)
    add([[^Wyglada na to, ze jest (w (?:znakomitym|dobrym|kiepskim|oplakanym|zlym|bardzo zlym) stanie|lekko podniszczon(?:y|a|e)|gotow(?:y|a|e) sie rozpasc w kazdej chwili)\.\s*$]],condition)
    add([[^Wyglada na to, ze liczne walki wyryly na (?:nim|niej) swoje pietno\.\s*$]],
        function(P) return condition(P,"liczne walki wyryly swoje pietno") end)
    add([[^Wyglada na to, ze (wymag(?:a|aja) natychmiastowej konserwacji|moze peknac w kazdej chwili)(?: i moze peknac w kazdej chwili)?\.\s*$]],condition)

    add([[^Oceniasz, ze (.+?) wazy (\d+) (gramow|kilogramow), zas (?:jego|jej|ich) objetosc wynosi (\d+) mililitrow\.\s*$]],
        function(P,item,amount,unit,ml)
            local c = W:context()
            if not c or c.physical_seen then
                c = W:start()
                c.named = false
            end
            touch(c)
            c.physical_seen = true
            local grams = tonumber(amount) * (unit == "kilogramow" and 1000 or 1)
            local prefix = ""
            if not c.named then
                prefix = P.lavender .. "OCENA" .. P.text_muted .. " - " .. P.text .. item .. "\n"
                c.named = true
            end
            return prefix .. row(P,"Waga",format_weight(grams)) .. sep(P) .. field(P,"Objetosc",ml .. " ml")
        end)

    add([[^Wydaje ci sie, ze jest wart(?:a|e)? (.+?)\.\s*$]],function(P,raw)
        local c = W:context()
        if not c then return end
        touch(c)
        local value = money_text(raw,P)
        if value then return row(P,"Wartosc",value) end
    end)

    local function life(P,raw)
        local c = W:context()
        if not c then return end
        touch(c)
        return row(P,"Czas",duration_range(raw),P.peach)
    end
    add([[^Wyglada na to, ze mogl(?:by|aby|oby) ci jeszcze (.+?) sluzyc\.\s*$]],life)
    add([[^Wydaje ci sie, ze ta bron bedzie ci jeszcze (.+?) sluzyc\.\s*$]],life)

    add([[^Rozsypie sie w pyl za okolo (.+)\.\s*$]],function(P,raw)
        local c = W:context()
        if not c or not c.named then return end
        touch(c)
        local magic = C.magia
        local seconds = magic and magic.parse_duration(raw)
        local value = seconds and magic.format(seconds) or raw
        local color = seconds and magic:color(seconds) or P.lavender
        return row(P,"Trwalosc magii",value,color)
    end)

    add([[^Sadzac po .*zostala zakleta jakas magia\.\s*$]],function(P)
        local c = W:context()
        if not c then return end
        touch(c)
        return row(P,"Magia","zakleta",P.lavender)
    end)

    add([[^Typ broni:\s*(.+?)\s+Chwyt:\s*(.+?)\s*$]],function(P,kind,grip)
        local c = W:ensure(); c.kind = "weapon"; W.armor_hint = nil
        return row(P,"Typ",kind) .. sep(P) .. field(P,"Chwyt",grip)
    end)
    add([[^Obrazenia:\s*(.+?)\s*$]],function(P,damage)
        local c = W:context()
        if not c or c.kind ~= "weapon" then return end
        touch(c); c.damage = normalize(damage)
        return row(P,"Obrazenia",damage)
    end)
    add([[^Wywazenie:\s*(.*?)\s*\[(\d+)\]\s+Skutecznosc:\s*(.*?)\s*\[(\d+)\]\s*$]],function(P,bt,b,et,e)
        local c = W:ensure(); c.kind = "weapon"; W.armor_hint = nil
        return row(P,"WYW",b,P.blue) .. sep(P) .. field(P,"SKUT",e,P.mint)
            .. sep(P) .. field(P,"SUMA",tonumber(b)+tonumber(e),P.lavender)
    end)
    add([[^Ta bronia mozna zadawac obrazenia (.+?), do jej wykonania uzyto takze (.+?)\.\s*$]],function(P,damage,materials)
        local c = W:context()
        if not c or c.kind ~= "weapon" then return end
        touch(c)
        local result = row(P,"Materialy",materials)
        if c.damage ~= normalize(damage) then result = result .. sep(P) .. field(P,"Obrazenia",damage) end
        return result
    end)

    add([[^Klasa pancerza \(klute/ciete/obuchowe\):\s*(.+?)\.\s*$]],function(P,raw)
        local rows = W:parse_armor(raw)
        if not rows then return end
        local c = W:ensure(); c.kind = "armor"
        W.armor_hint = touch({})
        return P.text_muted .. "  KP:"
            .. armor_damage_line(rows,"pierce","KLUTE",P.blue,P)
            .. armor_damage_line(rows,"slash","CIETE",P.mint,P)
            .. armor_damage_line(rows,"blunt","OBUCHOWE",P.peach,P)
    end)
    add([[^(.*?)Ponadto paruje ciosy (.+?)\.\s*$]],function(P,prefix,description)
        local c = W:ensure(); c.kind = "armor"; W.armor_hint = touch({})
        local lead = trim(prefix)
        return (lead ~= "" and P.text .. lead .. "\n" or "") .. row(P,"Parowanie",description,P.mint)
    end)
    add([[^Efektywny wklad tarczy do parowania dla ciebie:\s*(\d+)\.\s*$]],function(P,n)
        local c = W:ensure(); c.kind = "armor"
        return row(P,"Parowanie (wklad)",n,P.blue)
    end)
    self.alias_ids[#self.alias_ids+1] = tempAlias([[^/bron (?:pomoc|help)$]],function() W:show_help() end)
end

if C.help and type(C.help.register) == "function" then
    C.help:register("weapon", {
        title="SPRZET - OCENA",
        description={"Zastepuje rozpoznane linie broni i pancerza w miejscu. Nieznany tekst pozostaje widoczny."},
        commands={{"/bron pomoc","ta pomoc"}},
    })
end

W:install()
return W
