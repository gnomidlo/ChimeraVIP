local function copy(t) if type(t)~="table" then return t end local r={} for k,v in pairs(t) do r[k]=copy(v) end return r end
local current={id="abc",name="Jaskinia"}
local sent,walk
local function noop() end
hecho=noop; hechoLink=noop; deselect=noop; resetFormat=noop
tempAlias=function() return 1 end; tempRegexTrigger=tempAlias; tempTimer=tempAlias; killTimer=noop
send=function(s) sent=s end
expandAlias=function(s) walk=s end
getRoomIDbyHash=function(h) if h=="abc" then return 42 end end
getRoomHashByID=function(id) if id==42 then return "abc" end end
chimera_vip={util={deep_copy=copy,clear_aliases=noop,clear_triggers=noop,replace_handler=noop},
    settings={data={},save=function() return true end},
    runtime={room=function() return current end,combat=function() return {relations={}} end}}
local B=dofile("src/features/bestiary.lua")
local function reply()
    for _,s in ipairs({
        "Garbaty wielkouchy troll odmienia sie nastepujaco:",
        "  Mianownik: garbaty wielkouchy troll,",
        "Troll atakuje cie!",
        "Walka: trwa",
        " Dopelniacz: garbatego wielkouchego trolla,",
        "   Celownik: garbatemu wielkouchemu trollowi,",
        "    Biernik: garbatego wielkouchego trolla,",
        "  Narzednik: garbatym wielkouchym trollem,",
        "Miejscownik: garbatym wielkouchym trollu."}) do B:parse(s) end
end
assert(B:add("troll","III","uwaga")); assert(sent=="odmien troll"); reply()
local k="garbaty wielkouchy troll"
assert(B.data.entries[k].level=="III")
assert(B.data.entries[k].note=="uwaga")
assert(#B:spans("Garbaty wielkouchy troll i garbatego wielkouchego trolla.")==2)
assert(#B:spans("troll i supergarbaty wielkouchy troll")==0)
assert(B:travel(k) and walk=="/idz 42")
assert(B:add("troll")); reply(); assert(B.data.entries[k].note=="uwaga")
assert(B:add("troll")); B:parse("Inny potwor odmienia sie nastepujaco:"); assert(not B.pending)
B=dofile("src/features/bestiary.lua"); assert(B.data.entries[k].level=="III")
current.instance=2; assert(not B:travel(k))
current.instance=nil
B:relocate(k); assert(B.data.entries[k].location.hash=="abc")
chimera_vip.runtime.combat=function() return {primary="enemy"} end
assert(not B:travel(k))
chimera_vip.settings.save=function() return false end
assert(not B:difficulty(k,"IV")); assert(B.data.entries[k].level=="III")
print("Bestiary parser, persistence, full names and safe navigation: PASS")

chimera_vip.settings.save=function() return true end
assert(B:add("Sergio","II","druga notatka"))
for _,s in ipairs({"Sergio odmienia sie nastepujaco:","Mianownik: Sergio,","Dopelniacz: Sergia,","Celownik: Sergiowi,","Biernik: Sergia,","Narzednik: Sergiem,","Miejscownik: Sergiu."}) do B:parse(s) end
assert(B:merge("sergio",k))
assert(not B.data.entries[k])
assert(B.data.entries.sergio.level=="III")
assert(B.data.entries.sergio.note:find("uwaga",1,true))
assert(B.data.entries.sergio.note:find("druga notatka",1,true))
assert(B:resolve(k)=="sergio")
assert(#B:spans("Sergio atakuje garbatego wielkouchego trolla.")==2)
B=dofile("src/features/bestiary.lua")
assert(B:resolve(k)=="sergio")
assert(#B:spans("Sergia i garbatym wielkouchym trollem")==2)
assert(B:add("troll")); reply(); assert(not B.data.entries[k])
print("Bestiary merge, aliases, combat interleaving and reload: PASS")

-- Official name tags: use rendered text, leave uncertain tags unchanged.
local function npc_find(name)
    if name=="Sergio" then return {{name="Sergio",short="garbaty wielkouchy troll"}} end
    return {}
end
local tagged="Garbaty wielkouchy troll (Sergio) atakuje."
local spans=B:npc_spans(tagged,npc_find)
assert(#spans==1 and spans[1].form=="Garbaty wielkouchy troll (Sergio)")
B.data.npc_tags=false
spans=B:npc_spans(tagged,npc_find)
assert(#spans==1 and spans[1].form=="Garbaty wielkouchy troll")
B.data.npc_tags=true
spans=B:npc_spans("Garbaty wielkouchy troll (Sergio?)",npc_find)
assert(#spans==1 and spans[1].form=="Garbaty wielkouchy troll")
local spec=dofile("plugins/chimeravip_npc_priority/init.lua")
assert(spec.deps[1]=="npcs")
local callback,cleanup,seen
local ctx={use=function() return {find=npc_find} end,
    trigger=function(_,_,fn) callback=fn end,
    cleanup=function(_,fn) cleanup=fn end}
getCurrentLine=function() return tagged end
local old_highlight=B.highlight
B.highlight=function(_,s,find) seen=s; assert(find==npc_find) end
spec.setup(ctx)
B.data.enabled=true; B.data.priority=true; B.active=true
callback(); assert(seen==tagged)
seen=nil; B.data.priority=false; callback(); assert(seen==nil)
B.data.priority=true; cleanup(); callback(); assert(seen==nil and not chimera_vip_npc_priority)
B.highlight=old_highlight
print("NPC priority, rendered line and tag options: PASS")
