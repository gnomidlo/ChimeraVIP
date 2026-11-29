local output, triggers, replaced = {}, {}, 0
function hreplaceLine(s) output[#output+1] = s; replaced = replaced + 1 end
function hecho() error('unexpected echo') end
function tempRegexTrigger(pattern, cb)
    triggers[#triggers+1] = {pattern=pattern, cb=cb}
    return #triggers
end
function killTrigger() end
function deleteLine() error('unexpected gag') end
function resetFormat() end

chimera_vip = {}
assert(dofile("src/core/util.lua"))
local B = dofile("src/features/blacksmith_info.lua")

local function check(prefix, captures, expected)
    local selected
    for _, t in ipairs(triggers) do
        if t.pattern:sub(1,#prefix) == prefix then selected = t; break end
    end
    assert(selected, prefix)
    output = {}
    matches = {"original"}
    for _, capture in ipairs(captures) do matches[#matches+1] = capture end
    local before = replaced
    selected.cb()
    assert(replaced == before+1, "one in-place replacement per message")
    local rendered = table.concat(output):gsub("#%x%x%x%x%x%x", "")
    for _, value in ipairs(expected) do
        assert(rendered:find(value,1,true), value .. ": " .. rendered)
    end
    assert(rendered:sub(1,1) ~= "\n", "no artificial leading newline")
    assert(rendered:sub(-1) ~= "\n", "no artificial trailing newline")
    assert(not rendered:find("KOWAL -",1,true))
end

check("^Jako kowal", {"100"}, {"Stan: 100%", "Obrobka niedostepna"})
-- The second condition pattern is distinct from the no-ceiling variant.
local prefix = [[^Jako kowal oceniasz (?:jego|jej|ich) stan na (\d+)% pierwotnego\. (.+?)]]
check(prefix, {"100","Nie potrafisz obecnie poprawic jego stanu","1"},
    {"Stan: 100%", "Pulap naprawy: 1%", "Naprawa niedostepna"})
check(prefix, {"60","Mozesz poprawic jego stan","75"},
    {"Stan: 60%", "75%", "Mozesz poprawic jego stan"})
check("^Rozbiorka dalaby", {"5","42 sekund"}, {"5 metalu", "~42 s"})
check("^Mozesz", {"wywazenie, skutecznosc","3","+1","1 godzine","3","+1","2 godziny","57 sekund"},
    {"wywazenie, skutecznosc","3 kaw. metalu","3 szt.","+1 / 1 h","+1 / 2 h","~57 s"})
check("^Nosi kowalskie", {"skutecznosc","wyrazna","5 godzin","odswiezenie pozniej"},
    {"skutecznosc","wyrazna","~5 h","odswiezenie pozniej"})
check("^(.+?) zostal", {"mlot","po mistrzowsku","wyrazna","Xev"},
    {"mlot","po mistrzowsku","Xev","wyrazna"})
check([[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk:]],
    {"kamienny ciezki topor","4","1 srebrna i 8 miedzianych monet"},
    {"~4 metalu","1s 8m","Bezpowrotne zniszczenie","Powtorz polecenie"})
check([[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk lacznie:]],
    {"wiele kamiennych ciezkich toporow","40","1 srebrna i 8 miedzianych monet","16 srebrnych i 8 miedzianych monet"},
    {"~40 metalu","16s 8m","1s 8m / przedmiot","pobierany przy kazdym","cala serie"})
check([[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk:]],
    {"topor","1","nieznana oplata"}, {"nieznana oplata"})
check("^Konczysz rozbiorke", {"kamiennego ciezkiego topora"}, {"Koniec rozbiorki: kamiennego ciezkiego topora"})
check([[^Praca nad (?:nim|nia|nimi)]], {}, {"Nauka: Mozliwy wzrost wprawienia"})
check("^Uzyskany metalowy odzysk", {"4"}, {"Odzysk: +4 metalu"})
check("^Czujesz, ze twoje kowalskie", {}, {"↑ Kowalskie wprawienie"})
check("^Bierzesz sie za kolejny", {"kamienny ciezki topor","2","10"}, {"[2/10] kamienny ciezki topor"})
check("^Krytyczna rozbiorka", {}, {"◆ Krytyczna rozbiorka"})
for _, t in ipairs(triggers) do
    if t.pattern:find("metalu",1,true) and t.pattern:find("\\d+",1,true) then
        assert(t.pattern:find("kawalkow",1,true),t.pattern)
    end
end
check("^Seria rozbiorek zakonczona", {"11","11"}, {"Seria rozbiorek zakonczona", "Przedmioty: 11/11"})
check("^Jako kowal widzisz, ze to przedmiot magiczny", {}, {"Magia", "Rozbiorka i obrobka niedostepne"})
check("^Jako kowal widzisz, ze ten przedmiot", {}, {"Kowalstwo: Brak metalowych czesci do obrobki"})
local series_prefix = [[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk lacznie:]]
check(series_prefix, {"wiele toporow","8","1 srebrna","2 srebrne"}, {"~8 metalu"})
check("^Konczysz rozbiorke", {"topora"}, {"Koniec rozbiorki"})
check("^Uzyskany metalowy odzysk", {"4"}, {"+4 metalu"})
check("^Czujesz, ze twoje kowalskie", {}, {"↑ Kowalskie wprawienie"})
check("^Bierzesz sie za kolejny", {"topor","2","2"}, {"[2/2]"})
check("^Konczysz rozbiorke", {"topora"}, {"Koniec rozbiorki"})
check("^Uzyskany metalowy odzysk", {"6"}, {"+6 metalu"})
check("^Seria rozbiorek zakonczona", {"2","2"}, {"Przedmioty: 2/2", "Odzysk: +10 metalu", "Przewidywano: 8", "↑ 1 razy", "Plan kosztu serii: 2s"})
assert(B.series == nil)
check(series_prefix, {"wiele toporow","8","1 srebrna","2 srebrne"}, {"~8 metalu"})
check("^Konczysz rozbiorke", {"topora"}, {"Koniec rozbiorki"})
check("^Seria rozbiorek zakonczona", {"2","2"}, {"Przedmioty: 2/2"})
assert(not table.concat(output):find("Odzysk",1,true), "incomplete series must not claim a total")
assert(B.series == nil)
assert(B.capture == nil and B.timer == nil)
print("Blacksmith compact display tests: PASS")
