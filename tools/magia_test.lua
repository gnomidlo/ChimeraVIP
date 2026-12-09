-- Off-game regression tests for ChimeraVIP Magia.
local printed,sent,timers={},{},{}
local next_id=0
function hecho(s) printed[#printed+1]=tostring(s or "") end
function getMudletHomeDir() return "/tmp" end
function tempTimer(sec,fn,repeat_flag)
    next_id=next_id+1
    timers[next_id]={seconds=sec,callback=fn,repeating=repeat_flag}
    return next_id
end
function killTimer(id) timers[id]=nil end
function tempRegexTrigger() return 1 end
function killTrigger() end
local run_alias
function tempAlias(_, callback) run_alias=callback;return 1 end
function killAlias() end
local events={}
function registerAnonymousEventHandler(name,callback)
    events[name]=callback
    return 1
end
function killAnonymousEventHandler() end
function send(s) sent[#sent+1]=s end
local background_calls={}
function setBackgroundColor(name,r,g,b,a)
    background_calls[#background_calls+1]={name=name,r=r,g=g,b=b,a=a}
end

chimera_vip={root_dir="/tmp/cvip-magia-test"}
dofile("src/core/util.lua")
local U=chimera_vip.util
U.file_exists=function() return false end
U.ensure_dir=function() return false end
chimera_vip.magia={}
local M=chimera_vip.magia
M.show_window=function() return true end
M.render=function() end
chimera_vip.xp_tracker={get_present_retainers=function()
    return {{id="npc-1",name="Zathrica"},{id="npc-2",name="Uzzarnia"}}
end}
gmcp={Char={Name={name="Veesa"}}}
dofile("src/features/magia.lua")

assert(M.parse_duration("25 godzin")==25*3600)
assert(M.parse_duration("1 godzine")==3600)
assert(M.parse_duration("2 godziny")==7200)
assert(M.parse_duration("1 dzien i 3 godziny")==27*3600)
assert(M.parse_duration("15 minut")==900)
assert(M.parse_duration("bez terminu")==nil)
assert(M.format(25*3600)=="~25h")

matches={[2]="sprawdz"}
run_alias()
assert(M.batch)
assert(sent[1]=="efekty","start from own effects")
assert(table.concat(sent,";")=="efekty;parozkaz npc-1 cechy;parozkaz npc-1 efekty;parozkaz npc-2 cechy;parozkaz npc-2 efekty;parozkaz npc-1 cechy",
    "all commands must be sent before the first reply")
local function parse_lines(lines)
    for _,s in ipairs(lines) do M:on_line(s) end
end
parse_lines({
    "Kamienie Milowe:",
    "Magiczne przedmioty, ktore masz na sobie:",
    "  kamienny olbrzymi miecz",
    "   Dzialanie: nie potrafisz rozpoznac mocy.",
    "   Rozsypie sie w pyl za okolo 25 godzin.",
    "  zakorkowana szklana buteleczka",
    "   Dzialanie: nie potrafisz rozpoznac mocy.",
    "   Rozsypie sie w pyl za okolo 1 godzine.",
    "Kradziez zycia:",
})
assert(#M.batch.results["@"]==2)
parse_lines({
    "Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Magiczne przedmioty, ktore ma na sobie:",
    "  dlugi zaostrzony kord",
    "   Dzialanie: nie potrafisz rozpoznac mocy.",
    "   Rozsypie sie w pyl za okolo 2 godziny.",
    "  matowy pierscien",
    "   Dzialanie: dlugi opis pierscienia z Neverwinter.",
    "   Rozsypie sie w pyl za okolo 14 godzin.",
    "  matowy pierscien",
    "   Dzialanie: ten sam opis, lecz drugi przedmiot.",
    "   Rozsypie sie w pyl za okolo 16 godzin.",
    "Kradziez zycia:",
})
assert(#M.batch.results["npc-1"]==3,"do not collapse duplicate rings")
assert(M.batch.results["npc-1"][2].expiry~=M.batch.results["npc-1"][3].expiry)
parse_lines({
    "Uzzarnia jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Magiczne przedmioty, ktore ma na sobie:",
    "  okragla poswiecona tarcza",
    "   Rozsypie sie w pyl za okolo 35 godzin.",
    "Kradziez zycia:",
})
M:on_line("Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.")
assert(#M.data.owners["npc-2"].items==1)
assert(M.batch==nil)
assert(#M:rows()==6)
-- Partial response does not erase complete snapshot.
assert(M:scan())
parse_lines({
    "Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Uzzarnia jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Magiczne przedmioty, ktore ma na sobie:",
    "  okragla poswiecona tarcza",
    "  matowy pierscien",
    "   Rozsypie sie w pyl za okolo 15 godzin.",
    "Kradziez zycia:",
})
M:on_line("Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.")
assert(#M.data.owners["npc-2"].items==1,"incomplete data must not replace prior results")
assert(M:shortest("@")~=nil)
-- New compact view must include JA despite several urgent retainer items.
M.data.mode="compact"
local display
-- Test manual self 'efekty' header that is indented by the client.
M:on_line("   Magiczne przedmioty, ktore masz na sobie:")
M:on_line("  kamienny olbrzymi miecz")
M:on_line("   Rozsypie sie w pyl za okolo 25 godzin.")
M:on_line("Kradziez zycia:")
assert(#M.data.owners["@"].items==1,"own manual effects should update JA")
-- Regression from a real three-character response: "lada chwila" is not
-- numeric, but MUST be stored, shown as critical and count as a valid item.
-- Two otherwise identical rings with different times remain separate.
local previous_output=#printed
assert(M:scan())
parse_lines({
    "Kamienie Milowe:",
    "Magiczne przedmioty, ktore masz na sobie:",
    "  runiczna rycerska zbroja plytowa",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl za okolo 7 godzin.",
    "  runiczna dziobata przylbica",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl lada chwila.",
    "  kamienny olbrzymi miecz",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl za okolo 24 godziny.",
    "  zakorkowana szklana buteleczka",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl lada chwila.",
    "Kradziez zycia:",
})
assert(#M.batch.results["@"]==4,"all 4 own items including two imminent")
assert(M.batch.results["@"][2].imminent)
assert(M.batch.results["@"][4].imminent)
assert(M:format_item(M.batch.results["@"][2])=="lada chwila")
assert(M:remaining(M.batch.results["@"][2])==0)
parse_lines({
    "Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Specjalizacje:",
    "Magiczne przedmioty, ktore ma na sobie:",
    "  dlugi zaostrzony kord",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl za okolo 1 godzine.",
    "  blekitny kunsztowny sejmitar",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl lada chwila.",
    "  matowy pierscien",
    "    Dzialanie: Wiedza jaka posiadasz odkrywa czesc tajemnic tego pierscienia.",
    "    Rozsypie sie w pyl za okolo 13 godzin.",
    "  matowy pierscien",
    "    Dzialanie: Wiedza jaka posiadasz odkrywa czesc tajemnic tego pierscienia.",
    "    Rozsypie sie w pyl za okolo 15 godzin.",
    "Kradziez zycia:",
})
assert(#M.batch.results["npc-1"]==4)
parse_lines({
    "Uzzarnia jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.",
    "Magiczne przedmioty, ktore ma na sobie:",
    "  runiczna dziobata przylbica",
    "    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl za okolo 12 godzin.",
    "  runiczna rycerska zbroja plytowa",
    "    Rozsypie sie w pyl za okolo 12 godzin.",
    "  okragla poswiecona tarcza",
    "    Rozsypie sie w pyl za okolo 34 godziny.",
    "  blekitny kunsztowny sejmitar",
    "    Rozsypie sie w pyl za okolo 25 godzin.",
    "  matowy pierscien",
    "    Dzialanie: Wiedza jaka posiadasz odkrywa czesc tajemnic tego pierscienia. Stworzyl go mlody elf.",
    "    Rozsypie sie w pyl za okolo 14 godzin.",
    "  matowy pierscien",
    "    Dzialanie: Wiedza jaka posiadasz odkrywa czesc tajemnic tego pierscienia. Stworzyl go mlody elf.",
    "    Rozsypie sie w pyl za okolo 29 godzin.",
    "Kradziez zycia:",
})
M:on_line("Zathrica jest silna, sprawna, wytrzymala, inteligentna, wyksztalcona i zdecydowana.")
assert(#M.data.owners["npc-2"].items==6,"all six with duplicate rings")
assert(#M:rows()==14,"4+4+6 should be retained after complete scan")
assert(M.batch==nil)
for i=previous_output+1,#printed do
    assert(not printed[i]:find("Niepelna odpowiedz",1,true),
        "complete results with imminent items must not be treated as incomplete")
end
local report=table.concat(printed)
assert(report:find("JA: 4 szt.",1,true))
assert(report:find("Zathrica: 4 szt.",1,true))
assert(report:find("Uzzarnia: 6 szt.",1,true))
M:alarms_tick()
local one_warning=table.concat(printed)
assert(one_warning:find("lada chwila",1,true),"imminent alarm should name urgency")

-- Console-only reports and links.
local links={}
function echoLink(label) links[#links+1]=label end
M:report()
assert(links[1]=="[Pelna lista]")
assert(table.concat(printed):find("Pozostale:",1,true))
M:report("full")
assert(table.concat(printed):find("runiczna rycerska zbroja plytowa",1,true))
-- Server-confirmed disintegration (capitalized nominative) must immediately
-- remove a UNIQUE tracked item, save/update widgets, and leave others intact.
local before_death=#M:rows()
assert(before_death==14)
M:on_line("Zakorkowana szklana buteleczka rozpada sie w pyl!")
assert(#M.data.owners["@"].items==3,"unique shattered object removed from self")
assert(#M:rows()==before_death-1)
for _,item in ipairs(M.data.owners["@"].items) do
    assert(U.normalize(item.name)~="zakorkowana szklana buteleczka")
end
M:on_line("Zakorkowana szklana buteleczka rozpada sie w pyl!")
assert(#M:rows()==before_death-1,"duplicate disappearance must not delete other items")
assert(table.concat(printed):find("Rozpad potwierdzony:",1,true))

-- The same ring can exist on several retainers, and the text lacks an ID.
-- Refuse to attribute such an event to the wrong teammate.
local before_one=#M.data.owners["npc-1"].items
local before_two=#M.data.owners["npc-2"].items
M:on_line("Matowy pierscien rozpada sie w pyl!")
assert(#M.data.owners["npc-1"].items==before_one)
assert(#M.data.owners["npc-2"].items==before_two)
assert(table.concat(printed):find("nazwa wystepuje u kilku",1,true))

-- Two copies carried by just one member: decrement one copy, preferring the
-- shortest estimate, without deleting its second ring.
local other_owner=M.data.owners["npc-2"].items
M.data.owners["npc-2"].items={
    other_owner[1],other_owner[2],other_owner[3],other_owner[4]
}
M:on_line("Matowy pierscien rozpada sie w pyl!")
assert(#M.data.owners["npc-1"].items==before_one-1)
local remaining_ring
for _,item in ipairs(M.data.owners["npc-1"].items) do
    if item.name=="matowy pierscien" then remaining_ring=item end
end
assert(remaining_ring and remaining_ring.seconds==15*3600,
    "heuristic must remove the earliest-expiring duplicate")

-- The parser must not restore an item from a stale effects snapshot that
-- was being captured when the server confirmed its disintegration.
M.capture={
    owner={id="@",name="Veesa"},
    names=1,items={{name="kamienny olbrzymi miecz",expiry=os.time()+24*3600}},
}
M:on_line("Kamienny olbrzymi miecz rozpada sie w pyl!")
assert(M.capture.invalidated,"destroyed during capture must invalidate snapshot")
M:finish_capture()
for _,item in ipairs(M.data.owners["@"].items) do
    assert(U.normalize(item.name)~="kamienny olbrzymi miecz",
        "stale snapshot cannot re-add destroyed object")
end

-- Reproduce live case of 10 detected items, including long owner names.
-- The scanned database works; both UI modes must render visible content.
local stamp=os.time()
M.data.owners={
    ["@"]={name="Xochitl",last_scan=stamp,items={
        {name="kosciana zakrwawiona wlocznia",expiry=stamp+43*3600}}},
    ["npc-1"]={name="Zathrika",last_scan=stamp,items={
        {name="matowy pierscien",expiry=stamp+10*3600},
        {name="matowy pierscien",expiry=stamp+24*3600},
        {name="blyszczacy runiczny scimitar",expiry=stamp+29*3600},
        {name="lsniacy runiczny scimitar",expiry=stamp+29*3600}}},
    ["npc-2"]={name="Uzzarna",last_scan=stamp,items={
        {name="matowy pierscien",expiry=stamp+3*3600},
        {name="azurowy koscistobialy amulet",expiry=stamp+15*3600},
        {name="runiczna dziobata przylbica",expiry=stamp+22*3600},
        {name="okragla poswiecona tarcza",expiry=stamp+29*3600},
        {name="runiczna rycerska zbroja plytowa",expiry=stamp+29*3600}}},
}
assert(#M:rows()==10)
M:report()
M:report("full")
assert(M:scan())
local deadline=M.response_timer
M:on_line("Magiczne przedmioty, ktore masz na sobie:")
M:on_line("  niedokonczony przedmiot")
assert(M.response_timer==deadline,"hard deadline must not be extended")
timers[deadline].callback()
assert(M.batch==nil,"hard deadline closes the entire batch")
M:cancel()
assert(not M.batch and not M.capture)
-- Real output shape: Xochitl and Isskana answer with no magic section.
local isskana="Isskana jest silna, sprawna, wytrzymala, ograniczona, niewyksztalcona i zdecydowana."
local chasstana="Chasstana jest slaba, sprawna, dobrze zbudowana, inteligentna, wyksztalcona i zdecydowana."
chimera_vip.xp_tracker={get_present_retainers=function()
    return {{id="npc-1",name="Isskana"},{id="npc-2",name="Chasstana"}}
end}
assert(M:scan())
local batch_timer=M.response_timer
parse_lines({"Specjalizacje:","  Strateg: doktryna.","Kamienie Milowe:","  Niezlomny Umysl (IV): odpornosc.",isskana})
M:on_line(">",true) -- prompt for cechy cannot mean zero
assert(M.batch.block.owner.name=="Isskana" and not M.batch.results["npc-1"])
parse_lines({"Specjalizacje:","  specjalizacja: porzadek.","Zmienione umiejetnosci:","  maczugi wyraznie wiecej",chasstana,
    "Specjalizacje:","  specjalizacja: opieka.","Zmienione umiejetnosci:","  maczugi troche wiecej",
    "Magiczne przedmioty, ktore ma na sobie:","  matowy pierscien","    Dzialanie: nie potrafisz rozpoznac mocy.",
    "    Rozsypie sie w pyl za okolo 3 godziny.","Kradziez zycia:"})
M:on_line(isskana) -- closing marker for the first retainer
assert(M.batch==nil and not timers[batch_timer],"finish without waiting for deadline")
assert(#M.data.owners["@"].items==0 and #M.data.owners["npc-1"].items==0)
assert(#M.data.owners["npc-2"].items==1 and M.data.owners["npc-2"].items[1].seconds==10800)

-- A response with no magic and a prompt positively completes the last slot.
assert(M:scan())
parse_lines({isskana,chasstana,"Specjalizacje:","  specjalizacja: opieka."})
M:on_line(">",true)
M:on_line(isskana)
assert(not M.batch and #M.data.owners["npc-2"].items==0)

-- If a marker is lost, never replace either saved retainer snapshot.
M.data.owners["npc-1"].items={{name="stary wpis"}}
M.data.owners["npc-2"].items={{name="drugi stary wpis"}}
assert(M:scan())
parse_lines({isskana,"Specjalizacje:","  specjalizacja: opieka.","Magiczne przedmioty, ktore ma na sobie:",
    "  nowy pierscien","    Rozsypie sie w pyl za okolo 3 godziny.","Kradziez zycia:"})
timers[M.response_timer].callback()
assert(M.data.owners["npc-1"].items[1].name=="stary wpis")
assert(M.data.owners["npc-2"].items[1].name=="drugi stary wpis")

-- No heading or body after the marker is not a verified empty response.
assert(M:scan())
parse_lines({isskana,chasstana})
M:on_line(">",true)
timers[M.response_timer].callback()
assert(M.data.owners["npc-1"].items[1].name=="stary wpis")
assert(M.data.owners["npc-2"].items[1].name=="drugi stary wpis")
assert(M:scan())
M:cancel()
assert(not M.batch and not M.response_timer)
-- Live regression: alphabetic crew order, last retainer has no magic and
-- the live transcript supplies no prompt event at that boundary.
chimera_vip.xp_tracker={get_present_retainers=function()
    return {{id="npc-1",name="Chasstana"},{id="npc-2",name="Isskana"}}
end}
M.data.owners["npc-2"]=nil
local before=#printed
M:report()
assert(table.concat(printed,"",before+1):find("Brak odczytu: Isskana",1,true))
assert(M:scan())
local deadline=M.response_timer
local live=[==[
Specjalizacje:
  Strateg: doktryna.
Kamienie Milowe:
  Niezlomny Umysl (IV): odpornosc.
Chasstana jest slaba, sprawna, dobrze zbudowana, inteligentna, wyksztalcona i zdecydowana.
Specjalizacje:
  specjalizacja: opieka.
Zmienione umiejetnosci:
  maczugi wyraznie wiecej
Magiczne przedmioty, ktore ma na sobie:
  matowy pierscien
    Dzialanie: nie potrafisz rozpoznac mocy.
    Rozsypie sie w pyl za okolo 3 godziny.
Kradziez zycia:
  Matowy pierscien 3% zadanych obrazen
Isskana jest silna, sprawna, wytrzymala, ograniczona, niewyksztalcona i zdecydowana.
Specjalizacje:
  specjalizacja: porzadek.
Zmienione umiejetnosci:
  tarczownictwo wyraznie wiecej
]==]
for line in live:gmatch("[^\n]+") do M:on_line(line) end
assert(M.batch and M.response_timer==deadline,"no prompt or closing marker yet")
assert(M.data.owners["npc-2"]==nil,"provisional empty response is not a committed scan")
M:on_line(chasstana)
assert(not M.batch and not timers[deadline],"explicit marker closes without prompt or watchdog")
assert(#M.data.owners["@"].items==0 and #M.data.owners["npc-2"].items==0)
assert(#M.data.owners["npc-1"].items==1 and M.data.owners["npc-1"].items[1].seconds==10800)
assert(table.concat(printed,"",before+1):find("Isskana: 0 szt.",1,true))
-- A tail marker cannot turn a missing last response into an empty snapshot.
assert(M:scan())
M.data.owners["npc-2"].items={{name="stary wpis"}}
parse_lines({chasstana,isskana,chasstana})
assert(not M.batch and M.data.owners["npc-2"].items[1].name=="stary wpis")
-- Solo live reply ends immediately after the final duration, no prompt.
chimera_vip.xp_tracker={get_present_retainers=function() return {} end}
M.data.owners["@"]={name="Veesa",last_scan=os.time()-86400,items={
    {name="ciezkie zelazne kajdany",expiry=os.time()-60,warned={[-1]=true,[5]=true}}
}}
assert(M:scan())
assert(sent[#sent-1]=="efekty" and sent[#sent]=="cechy")
parse_lines({
    "Specjalizacje:", "  Strateg: doktryna.",
    "Kamienie Milowe:", "  Niezlomny Umysl (IV): odpornosc.",
    "Zmienione cechy:", "  madrosc          114   (bazowo 102)",
    "Zmienione umiejetnosci:", "  parowanie +10",
    "Magiczne przedmioty, ktore masz na sobie:",
    "  ciezkie zelazne kajdany",
    "    Dzialanie: To Zerwane Kajdany.",
    "    Rozsypie sie w pyl za okolo 47 godzin.",
    "  okopcony gorniczy helm",
    "    Rozsypie sie w pyl za okolo 47 godzin.",
    "  kosciany zielonkawy amulet",
    "    Rozsypie sie w pyl za okolo 47 godzin.",
    "  osmalona okuta wlocznia",
    "    Rozsypie sie w pyl za okolo 47 godzin."
})
M:on_line("Poczyniles nieduze postepy, od ostatniego awansu.")
assert(not M.batch and #M.data.owners["@"].items==4)
for _,item in ipairs(M.data.owners["@"].items) do
    assert(item.seconds==47*3600 and M:remaining(item)>46*3600)
end
assert(not next(M.data.owners["@"].items[1].warned))
assert(M:scan())
parse_lines({"Magiczne przedmioty, ktore masz na sobie:","  ciezkie zelazne kajdany",
    "    Rozsypie sie w pyl za okolo 1 godzine.","  niedokonczony przedmiot"})
timers[M.response_timer].callback()
assert(#M.data.owners["@"].items==4 and M.failed_reads["@"])
-- No response cannot clear previous equipment.
assert(M:scan())
timers[M.response_timer].callback()
assert(#M.data.owners["@"].items==4)
-- Manual effects with no prompt.
parse_lines({"Magiczne przedmioty, ktore masz na sobie:","  ciezkie zelazne kajdany",
    "    Rozsypie sie w pyl za okolo 48 godzin."})
timers[M.response_timer].callback()
assert(#M.data.owners["@"].items==1 and M.data.owners["@"].items[1].seconds==48*3600)
assert(not M.failed_reads["@"])
-- Explicit solo boundary: empty effects clear the previous inventory.
assert(M:scan())
parse_lines({"Specjalizacje:","  Strateg: doktryna.","Zmienione cechy:",
    "  madrosc 114 (bazowo 102)"})
M:on_line(">",true)
assert(M.batch,"solo prompt must not end the scan prematurely")
M:on_line("Nie poczyniles zadnych postepow.")
assert(not M.batch and #M.data.owners["@"].items==0 and not M.failed_reads["@"])
-- A cechy header alone is not evidence that efekty answered.
M.data.owners["@"].items={{name="stary wpis",expiry=os.time()+3600}}
assert(M:scan())
M:on_line("Postepy: Poczyniles nieduze postepy")
assert(not M.batch and #M.data.owners["@"].items==1 and M.failed_reads["@"])
-- Incomplete magic section is not a valid empty result either.
assert(M:scan())
parse_lines({"Magiczne przedmioty, ktore masz na sobie:","  niedokonczony przedmiot"})
M:on_line("Poczyniles nieduze postepy.")
assert(not M.batch and #M.data.owners["@"].items==1 and M.failed_reads["@"])
print("Magia tests: PASS")
