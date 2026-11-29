local output = {}
local timers = {}
local next_timer_id = 0
function hecho(text) output[#output + 1] = tostring(text or "") end
function tempTimer(seconds, callback)
    next_timer_id = next_timer_id + 1
    timers[next_timer_id] = {seconds=seconds, callback=callback}
    return next_timer_id
end
function killTimer(id) timers[id] = nil end
local triggers, gagged = {}, 0
function tempRegexTrigger(pattern, callback)
    triggers[#triggers+1] = {pattern=pattern, callback=callback}
    return #triggers
end
function deleteLine() gagged = gagged + 1 end
function tempAlias() return 1 end
function killTrigger() end
function killAlias() end
function getMudletHomeDir() return "/tmp" end

chimera_vip = {}
dofile("src/core/util.lua")
chimera_vip.magia={
    parse_duration=function(text)
        return text=="25 godzin" and 25*3600 or nil
    end,
    format=function(s) return s==25*3600 and "~25h" or "?" end,
    color=function() return "#EFD8A6" end,
}
dofile("src/features/weapon_info.lua")
local W = chimera_vip.weapon_info

local function flush_short_timers()
    local pending = timers
    timers = {}
    for _, timer in pairs(pending) do
        if timer.seconds < W.capture_timeout then timer.callback() end
    end
end

local function summary(condition, kind)
    output = {}
    W:start("testowy przedmiot")
    W:on_condition(condition)
    if kind == "weapon" then
        W:on_weapon_header("miecz", "jednoreczny")
        W:on_weapon_scores("dobre", 5, "dobra", 5)
    else
        W:on_armor("prawe ramie 15/15/15")
    end
    flush_short_timers()
    return table.concat(output)
end

for _, ending in ipairs({"lekko podniszczony", "lekko podniszczona", "lekko podniszczone"}) do
    assert(summary(ending, "armor"):find("4/5", 1, true), ending)
end
for _, ending in ipairs({
    "gotowy sie rozpasc w kazdej chwili",
    "gotowa sie rozpasc w kazdej chwili",
    "gotowe sie rozpasc w kazdej chwili",
}) do
    assert(summary(ending, "armor"):find("1/5", 1, true), ending)
end
assert(summary("w znakomitym stanie", "armor"):find("5/5", 1, true))
assert(summary("w znakomitym stanie", "weapon"):find("7/7", 1, true))
assert(summary("liczne walki wyryly swoje pietno", "weapon"):find("5/7", 1, true))
assert(summary("wymagaja natychmiastowej konserwacji", "weapon"):find("2/7", 1, true))

output = {}
W:start("wzmacniana drewniana tarcze")
W:on_condition("lekko podniszczona")
W:on_physical("wzmacniana drewniana tarcza", "3700", "gramow", "1500")
W:on_value("15 srebrnych i 10 miedzianych monet")
W:on_duration("dlugo")
W:on_shield_parry_text("zle")
W:on_armor("prawe ramie 15/15/15")
W:on_shield_parry("36")
flush_short_timers()
local shield = table.concat(output)
assert(shield:find("OCENA", 1, true) and shield:find("wzmacniana drewniana tarcza", 1, true))
assert(shield:find("stan: ", 1, true) and shield:find("4/5", 1, true))
assert(shield:find("15s", 1, true) and shield:find("10m", 1, true))
assert(shield:find("3.7 kg", 1, true) and shield:find("1500 ml", 1, true))
assert(shield:find("24-48h", 1, true))
assert(shield:find("PAROWANIE", 1, true))
assert(shield:find("WKLAD:", 1, true) and shield:find("36", 1, true))
assert(shield:find("OCENA:", 1, true) and shield:find("zle", 1, true))

output = {}
W:start("masywny wyszczerbiony tasak")
W:on_condition("w znakomitym stanie")
W:on_physical("masywny wyszczerbiony tasak", "1700", "gramow", "630")
W:on_value("3 zlotych, 10 srebrnych i 10 miedzianych monet")
W:on_duration("dlugo")
W:on_weapon_header("miecz", "jednoreczna")
W:on_damage("klute i ciete")
W:on_weapon_scores("srednio", "20", "bardzo skuteczne", "31")
assert(not table.concat(output):find("OCENA", 1, true), "podsumowanie nie powinno wyprzedzac linii o magii")
W:on_magic_expiry("25 godzin")
W:on_magic()
local magic_weapon = table.concat(output)
assert(magic_weapon:find("OCENA - masywny wyszczerbiony tasak  |  MAGIA", 1, true))
assert(magic_weapon:find("stan: ", 1, true) and magic_weapon:find("7/7", 1, true))
assert(magic_weapon:find("WYW: ", 1, true) and magic_weapon:find("20", 1, true))
assert(magic_weapon:find("trwalosc: ", 1, true) and magic_weapon:find("~25h", 1, true))
assert(select(2,magic_weapon:gsub("MAGIA",""))==1,"no duplicate MAGIC label")
assert(magic_weapon:find("SKUT: ", 1, true) and magic_weapon:find("31", 1, true))
flush_short_timers()
magic_weapon = table.concat(output)
assert(select(2, magic_weapon:gsub("OCENA %-", "")) == 1, "podsumowanie nie moze sie powielic")
local function fire(prefix, raw, ...)
    for _, trigger in ipairs(triggers) do
        if trigger.pattern:sub(1,#prefix) == prefix then
            matches = {raw, ...}
            trigger.callback()
            return
        end
    end
    error("trigger not found: " .. prefix)
end
output, gagged = {}, 0
fire("^Oceniasz starannie", "Oceniasz starannie mlot.", "mlot")
fire("^Oceniasz, ze", "Oceniasz, ze mlot wazy 7400 gramow, zas jego objetosc wynosi 2300 mililitrow.", "mlot","7400","gramow","2300")
fire("^Wydaje ci sie, ze jest wart", "Wydaje ci sie, ze jest wart 16 zlotych, 13 srebrnych i 4 miedzianych monet.", "16 zlotych, 13 srebrnych i 4 miedzianych monet")
fire("^Wyglada na to, ze mogl", "Wyglada na to, ze moglby ci jeszcze dlugo sluzyc.", "dlugo")
fire("^Typ broni:", "Typ broni: mlot Chwyt: jednoreczna", "mlot","jednoreczna")
fire("^Obrazenia:", "Obrazenia: obuchowe", "obuchowe")
fire("^Wywazenie:", "Wywazenie: kiepsko [13] Skutecznosc: niezwykle skuteczne [33]", "kiepsko","13","niezwykle skuteczne","33")
fire("^Ta bronia", "Ta bronia mozna zadawac obrazenia obuchowe, do jej wykonania uzyto takze stali i srebra.", "obuchowe","stali i srebra")
assert(gagged == 8)
flush_short_timers()
local compact = table.concat(output)
for _, expected in ipairs({"OCENA", "7.4 kg", "2300 ml", "16z", "13s", "4m", "24-48h", "stali i srebra", "46"}) do
    assert(compact:find(expected,1,true), expected)
end
assert(not compact:find("Oceniasz, ze",1,true))
assert(not compact:find("Ta bronia mozna",1,true))
output, gagged = {}, 0
fire("^Oceniasz starannie", "Oceniasz starannie buzdygan.", "buzdygan")
fire("^Wydaje ci sie, ze ta bron", "Wydaje ci sie, ze ta bron bedzie ci jeszcze troszke sluzyc.", "troszke")
fire("^Rozsypie sie", "Rozsypie sie w pyl za okolo 25 godzin.", "25 godzin")
fire("^Typ broni:", "Typ broni: maczuga Chwyt: jednoreczna", "maczuga","jednoreczna")
fire("^Wywazenie:", "Wywazenie: kiepsko [15] Skutecznosc: niezwykle skuteczne [35]", "kiepsko","15","niezwykle skuteczne","35")
fire("^Sadzac po", "Sadzac po delikatnym drzeniu, w tej broni zostala zakleta jakas magia.")
assert(gagged == 6)
assert(table.concat(output):find("MAGIA",1,true))
assert(table.concat(output):find("~25h",1,true))
assert(not table.concat(output):find("Rozsypie sie",1,true))
output, gagged = {}, 0
fire("^Oceniasz starannie", "Oceniasz starannie tarcze.", "tarcze")
fire("^Oceniasz, ze", "Oceniasz, ze tarcza wazy 500 gramow, zas jej objetosc wynosi 200 mililitrow.", "tarcza","500","gramow","200")
fire("^Klasa pancerza", "Klasa pancerza (klute/ciete/obuchowe): ramie 5/6/7.", "ramie 5/6/7")
assert(table.concat(output):find("Oceniasz, ze tarcza",1,true), "armor raw text restored")
flush_short_timers()
output, gagged = {}, 0
fire("^Oceniasz starannie", "Oceniasz starannie nieznany przedmiot.", "nieznany przedmiot")
W:reset_capture()
assert(table.concat(output):find("Oceniasz starannie nieznany przedmiot.",1,true))
print("Equipment tests: PASS")
