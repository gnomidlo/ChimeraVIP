local output, triggers = {}, {}
local line_no = 0
function hreplaceLine(s) output[#output+1] = s end
function hecho() error("unexpected echo from appraisal") end
function deleteLine() error("unexpected gag from appraisal") end
function tempTimer() error("unexpected appraisal timer") end
function getLineNumber() return line_no end
function tempRegexTrigger(pattern, cb)
    triggers[#triggers+1] = {pattern=pattern,cb=cb}
    return #triggers
end
function tempAlias() return 1 end
function killTrigger() end
function killAlias() end
function resetFormat() end
chimera_vip = {}
dofile("src/core/util.lua")
chimera_vip.magia = {
    parse_duration=function(raw) return tonumber(raw:match("^(%d+) godzin$")) and tonumber(raw:match("^(%d+) godzin$"))*3600 end,
    format=function(s) return "~" .. tostring(s / 3600) .. "h" end,
    color=function() return "#EFD8A6" end,
}
local W = dofile("src/features/weapon_info.lua")
local function fire(prefix, raw, ...)
    line_no = line_no + 1
    local before = #output
    for _, t in ipairs(triggers) do
        if t.pattern:sub(1,#prefix) == prefix then
            matches = {raw,...}
            t.cb()
            if #output == before then return nil end
            assert(#output == before+1,"one in-place replacement")
            local result = output[#output]:gsub("#%x%x%x%x%x%x","")
            assert(result:sub(1,1) ~= "\n" and result:sub(-1) ~= "\n","no synthetic line breaks at edges")
            return result
        end
    end
    error("missing trigger: "..prefix)
end
local function has(text,...)
    assert(text,"missing replacement")
    for _, v in ipairs({...}) do assert(text:find(v,1,true),v..": "..text) end
end
local armor = [[^Klasa pancerza]]
local start = "^Oceniasz starannie"
local condition = [[^Wyglada na to, ze jest (w]]
local explicit = [[^Wyglada na to, ze jest (.+?)]]
local physical = "^Oceniasz, ze"
local value = "^Wydaje ci sie, ze jest wart"
local expiry = "^Rozsypie sie"
local typ = "^Typ broni:"
local score = "^Wywazenie:"
-- Actual order from the reported magical plate armor: KP precedes the title.
has(fire(armor,"KP","tulow 45/46/45, nogi 39/40/39, prawe ramie 38/42/38, lewe ramie 38/42/38, prawa dlon 37/39/37, lewa dlon 37/39/37"),
    "KP:","KLUTE:","CIETE:","OBUCHOWE:","tulow: 45","tulow: 46","lewa dlon: 39")
has(fire(start,"Oceniasz starannie runiczna rycerska zbroje plytowa.","runiczna rycerska zbroje plytowa"),"OCENA - runiczna rycerska zbroje plytowa")
has(fire(condition,"stan","w znakomitym stanie"),"Stan: 5/5")
has(fire(physical,"waga","runiczna rycerska zbroja plytowa","18","kilogramow","5500"),"Waga: 18 kg","Objetosc: 5500 ml")
has(fire(value,"wartosc","36 zlotych, 13 srebrnych i 4 miedzianych monet"),"36z 13s 4m")
has(fire(expiry,"magia","27 godzin"),"Trwalosc magii: ~27h")
assert(#output == 6,"no appended second card")
-- Next appraisal starts fresh, not with the previous armor kind.
has(fire(start,"ocena","mlot"),"OCENA")
has(fire(condition,"stan","w znakomitym stanie"),"znakomity (maks.)")
has(fire(physical,"waga","mlot","7400","gramow","2300"),"7.4 kg","2300 ml")
has(fire(value,"wartosc","16 zlotych, 13 srebrnych i 4 miedzianych monet"),"16z 13s 4m")
has(fire("^Wyglada na to, ze mogl","czas","dlugo"),"24-48h")
has(fire(typ,"typ","mlot","jednoreczna"),"Typ: mlot","Chwyt: jednoreczna")
has(fire(condition,"stan","w znakomitym stanie"),"7/7")
has(fire("^Obrazenia:","obrazenia","obuchowe"),"Obrazenia: obuchowe")
has(fire(score,"wyniki","kiepsko","13","niezwykle skuteczne","33"),"WYW: 13","SKUT: 33","SUMA: 46")
local materials = fire("^Ta bronia","materialy","obuchowe","stali i srebra")
has(materials,"Materialy: stali i srebra")
assert(not materials:find("Obrazenia",1,true))
has(fire("^Ta bronia","materialy","klute","drewna"),"Materialy: drewna","Obrazenia: klute")
has(fire("^Wydaje ci sie, ze ta bron","czas","troszke"),"6-24h")
has(fire(expiry,"magia","30 godzin"),"~30h")
has(fire("^Sadzac po","magia"),"Magia: zakleta")
has(fire(explicit,"stan","nieznany","4","7"),"4/7")
-- Armor and shield variants; preserve unknown chunks and all non-parry prefix.
has(fire(start,"ocena","tarcze"),"OCENA")
for _, description in ipairs({"lekko podniszczony","lekko podniszczona","lekko podniszczone"}) do
    has(fire(condition,"stan",description),"4/5")
end
for _, description in ipairs({"gotowy sie rozpasc w kazdej chwili","gotowa sie rozpasc w kazdej chwili","gotowe sie rozpasc w kazdej chwili"}) do
    has(fire(condition,"stan",description),"1/5")
end
assert(fire(armor,"KP","tulow 5/6/7, nieznany wpis") == nil)
has(fire([[^(.*?)Ponadto]],"parowanie","Inny opis. ","zle"),"Inny opis.","Parowanie: zle")
has(fire("^Efektywny wklad","wklad","36"),"Parowanie (wklad): 36")
assert(fire(value,"wartosc","12 nieznanych monet") == nil)
-- An effects report outside an appraisal must retain its original expiry text.
line_no = line_no + 30
assert(fire(expiry,"magia","25 godzin") == nil)
-- Physical-only appraisal remains usable, without delayed card.
has(fire(physical,"waga","topor","1234","gramow","700"),"OCENA - topor","1.234 kg")
assert(W.capture_timer == nil and W.summary_timer == nil)
local api = hreplaceLine
hreplaceLine = nil
assert(fire(start,"ocena","mlot") == nil)
hreplaceLine = api
print("Equipment in-place replacement tests: PASS")
