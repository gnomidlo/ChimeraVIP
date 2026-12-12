-- ChimeraVIP 0.195 / Magia: czasy rozpadu z komendy "efekty".
-- Brak gagowania, brak wnioskowania o zniszczeniu na podstawie zegara.
chimera_vip=chimera_vip or {}
local C,U=chimera_vip,chimera_vip.util
C.magia=C.magia or {}
chimera_overlay=chimera_overlay or C
chimera_overlay.magia=C.magia
local M=C.magia
M.trigger_ids=M.trigger_ids or {}
M.alias_ids=M.alias_ids or {}
M.handlers=M.handlers or {}
M.data=M.data or {owners={},mode="compact",alarms=true}
M.path=(C.root_dir or getMudletHomeDir().."/ChimeraVIP").."/user/magia.lua"

local function now() return os.time() end
local function p() return U.palette() end
local function note(message,color)
    hecho("\n"..(color or p().lavender).."[Magia] "..p().text..tostring(message).."\n")
end

function M.parse_duration(text)
    local seconds,found=0,false
    for number,unit in U.normalize(text):gmatch("(%d+)%s+(%a+)") do
        local multiplier
        if unit:find("^godzin") then multiplier=3600
        elseif unit=="dzien" or unit=="dni" then multiplier=86400
        elseif unit:find("^minut") then multiplier=60
        elseif unit:find("^sekund") then multiplier=1 end
        if multiplier then seconds=seconds+tonumber(number)*multiplier;found=true end
    end
    return found and seconds or nil
end
function M.format(seconds)
    if not seconds then return "?" end
    if seconds<=0 then return "czas uplynal?" end
    local minutes=math.ceil(seconds/60)
    if minutes>=4320 then return "~"..math.floor(minutes/1440).."d "..math.floor(minutes%1440/60).."h" end
    if minutes>=60 then
        local hrs=math.floor(minutes/60)
        return "~"..hrs.."h"..(minutes%60>0 and " "..(minutes%60).."m" or "")
    end
    return "~"..minutes.."m"
end
-- "Lada chwila" nie jest terminem liczbowym. Wyroznijmy go osobno:
-- bez wymyslania godziny rozpadu i bez liczenia wstecz od zera.
function M:remaining(item)
    if item.imminent then return 0 end
    return (tonumber(item.expiry) or 0)-now()
end
function M:format_item(item)
    if item.imminent then return "lada chwila" end
    return self.format(self:remaining(item))
end
function M:color(seconds)
    if seconds<=0 then return p().lavender end
    if seconds<=900 then return "#F08080" end
    if seconds<=3600 then return p().rose end
    if seconds<=10800 then return p().peach end
    if seconds<=43200 then return p().yellow end
    return p().mint
end
function M:self_name()
    local value=gmcp and gmcp.Char and gmcp.Char.Name
    return U.trim(type(value)=="table" and (value.name or value.fullname) or "JA")
end
function M:retainers()
    local xp=C.xp_tracker
    if not xp or type(xp.get_present_retainers)~="function" then return {} end
    local ok,list=pcall(xp.get_present_retainers,xp)
    return ok and type(list)=="table" and list or {}
end
function M:present()
    local found={["@"]="JA"}
    for _,r in ipairs(self:retainers()) do
        found[tostring(r.id)]=U.trim(r.name)~="" and U.trim(r.name) or tostring(r.id)
    end
    return found
end
function M:load_data()
    local result={}
    if U.file_exists(self.path) and type(table.load)=="function" then
        local ok=pcall(table.load,self.path,result)
        if ok and type(result.owners)=="table" then self.data=result end
    end
    self.data.owners=type(self.data.owners)=="table" and self.data.owners or {}
    self.data.mode=self.data.mode=="full" and "full" or "compact"
    if self.data.alarms==nil then self.data.alarms=true end
end
function M:save()
    if type(table.save)~="function" then return end
    local folder=self.path:match("^(.*)/[^/]+$")
    if folder and U.ensure_dir(folder) then pcall(table.save,self.path,self.data) end
end
-- Kopie jednakowo nazwanych rzeczy dopasowujemy ostroznie do poprzedniego
-- odczytu; nie zakladamy, ze indeks na liscie to stabilny ID przedmiotu.
function M:commit(owner,items)
    local id=tostring(owner.id)
    local old=self.data.owners[id]
    local used={}
    for _,entry in ipairs(items) do
        local best,diff
        for i,prev in ipairs(old and old.items or {}) do
            local delta=math.abs((entry.expiry or 0)-(prev.expiry or 0))
            if not used[i] and U.normalize(prev.name)==U.normalize(entry.name)
                and (prev.imminent==true)==(entry.imminent==true)
                and (not diff or delta<diff) then best,diff=i,delta end
        end
        entry.warned={}
        if best and diff<=7200 then
            entry.warned=U.deep_copy(old.items[best].warned or {})
            if not entry.imminent then
                local remaining=self:remaining(entry)
                for _,threshold in ipairs({5,15,30,60,180}) do
                    if remaining>threshold*60 then entry.warned[threshold]=nil end
                end
                if remaining>0 then entry.warned[-1]=nil end
            end
            used[best]=true
        end
    end
    self.data.owners[id]={name=owner.name,items=items,last_scan=now()}
    if self.failed_reads then self.failed_reads[id]=nil end
    self:save()
end
function M:clear_timeout()
    if self.response_timer then pcall(killTimer,self.response_timer) end
    self.response_timer=nil
end
-- Only familiar effect sections count as evidence that the game answered.
local effects_headers={
    ["specjalizacje:"]=true,["kamienie milowe:"]=true,
    ["zmienione cechy:"]=true,["zmienione umiejetnosci:"]=true,["kradziez zycia:"]=true,
}

function M:finish_capture()
    local c=self.capture
    if not c then return end
    self.capture=nil
    self:clear_timeout()
    if not c.invalidated and c.names==#c.items then
        self:commit(c.owner,c.items)
    else
        note("Niepelna lub zmieniona odpowiedz "..c.owner.name.." — zachowuje ostatni odczyt.",p().yellow)
    end
end

function M:close_block()
    local batch=self.batch
    local block=batch and batch.block
    if not block then return end
    batch.block=nil
    local c=block.magic
    if block.invalidated then return end
    if c and not c.invalidated and c.names==#c.items then
        batch.results[block.owner.id]=c.items
    elseif not c and block.saw_effect_line then
        batch.results[block.owner.id]={}
    end
end

function M:finish_batch()
    local batch=self.batch
    if not batch then return end
    self.batch=nil
    self:clear_timeout()
    local report={}
    self.failed_reads={}
    local all_markers=batch.markers==#batch.owners-1 and not batch.out_of_order
    for _,owner in ipairs(batch.owners) do
        local items=batch.results[owner.id]
        local label=owner.self and "JA" or owner.name
        if items and (owner.self or all_markers) then
            self:commit(owner,items)
            report[#report+1]=label..": "..#items.." szt."
        else
            self.failed_reads[owner.id]=label
            report[#report+1]=label..": brak pewnego odczytu"
        end
    end
    note("Skan zakonczony | "..table.concat(report," | "))
    self:report()
end

function M:scan()
    if self.batch then note("Skan juz trwa.",p().yellow);return false end
    if self.capture then self.capture=nil;self:clear_timeout() end
    local own={id="@",name=self:self_name(),self=true}
    local batch={owners={own},index={},markers=0,last_index=1,results={},block={owner=own}}
    local commands={"efekty"}
    local seen={}
    for _,r in ipairs(self:retainers()) do
        local id=tostring(r.id or "")
        local key=U.normalize(r.name)
        if id~="" and key~="" and not seen[id] and not batch.index[key] then
            seen[id]=true
            local owner={id=id,name=r.name}
            batch.owners[#batch.owners+1]=owner
            batch.index[key]=#batch.owners
            commands[#commands+1]="parozkaz "..id.." cechy"
            commands[#commands+1]="parozkaz "..id.." efekty"
        end
    end
    -- An empty final effects response may not have a usable Mudlet prompt.
    -- Repeat the first named marker after all effects as an explicit boundary.
    batch.tail=batch.owners[2]
    if batch.tail then commands[#commands+1]="parozkaz "..batch.tail.id.." cechy"
    else commands[#commands+1]="cechy" end
    self.batch=batch
    self.response_timer=tempTimer(12,function()
        if M.batch==batch then
            -- No boundary: preserve any unconfirmed snapshot.
            M:finish_batch()
        end
    end)
    note("Skanuje "..#batch.owners.." postaci.")
    U.action_links({{"Przerwij","/magia przerwij"}})
    for _,command in ipairs(commands) do send(command,false) end
    return true
end
-- Gra potwierdza zniszczenie, a nie tylko przewidywany termin.
-- Komunikat nie ma ID obiektu ani wlasciciela. Jesli rozpoznajemy
-- wiecej niz jednego wlasciciela tej nazwy, nie zgadujemy, u kogo
-- cos zniknelo. Identyczne kopie u jednej postaci dopasowujemy
-- do najkrotszej przewidywanej trwalosci.
function M:on_destroyed(name)
    name=U.trim(name)
    local wanted=U.normalize(name)
    if wanted=="" then return false end

    local matches,owners={},{}
    local present=self:present()
    for id,owner in pairs(self.data.owners or {}) do
        if present[id] and type(owner.items)=="table" then
            for index,item in ipairs(owner.items) do
                if U.normalize(item.name)==wanted then
                    matches[#matches+1]={
                        id=id,owner=owner,index=index,item=item,
                        remaining=self:remaining(item)
                    }
                    owners[id]=true
                end
            end
        end
    end
    if #matches==0 then return false end

    local owner_count=0
    for _ in pairs(owners) do owner_count=owner_count+1 end
    if owner_count>1 then
        -- Podobne przedmioty u wielu osob: rozpad jest pewny,
        -- ale jego przypisanie po samej nazwie byloby zgadywaniem.
        note("Rozpadl sie '"..name.."', ale nazwa wystepuje u kilku "..
            "czlonkow druzyny. Nie usuwam zadnego; /magia sprawdz.",
            p().yellow)
        return false
    end

    table.sort(matches,function(a,b)
        if a.remaining==b.remaining then return a.index<b.index end
        return a.remaining<b.remaining
    end)
    local selected=matches[1]
    if self.capture and tostring(self.capture.owner.id)==selected.id then
        -- Nie pozwol, by skan w toku przywrocil rozpadniety przedmiot.
        self.capture.invalidated=true
    end

    if self.batch then
        self.batch.results[selected.id]=nil
        local block=self.batch.block
        if block and block.owner.id==selected.id then block.invalidated=true end
    end
    table.remove(selected.owner.items,selected.index)
    selected.owner.last_change=now()
    self:save()
    local extra=#matches>1 and
        " (identyczne kopie: wybrano najkrotsza trwalosc; warto sprawdzic efekty)"
        or ""
    note("Rozpad potwierdzony: "..name.." ("..(selected.id=="@" and "JA"
        or selected.owner.name).."). Usunieto z monitoringu."..extra,p().rose)
    return true
end

local function consume_magic(self,c,s)
    local duration=s:match("^%s*Rozsypie sie w pyl za okolo (.+)%.%s*$")
    local imminent=s:match("^%s*Rozsypie sie w pyl lada chwila%.%s*$")~=nil
    if duration or imminent then
        local seconds=duration and self.parse_duration(duration) or nil
        if c.pending and (seconds or imminent) then
            c.pending.imminent=imminent
            c.pending.seconds=seconds
            c.pending.expiry=seconds and (now()+seconds) or nil
            c.pending.observed=now()
            c.items[#c.items+1]=c.pending
            c.pending=nil
        end
        return true
    end
    local indent,name=s:match("^(%s+)(%S.-)%s*$")
    if name and #indent<=3 and not name:match("^Dzialanie:")
        and not name:match("^Rozsypie sie") and not name:match(":$") then
        c.names=c.names+1
        c.pending={name=U.trim(name)}
        return true
    end
    return false
end

function M:on_batch_line(s,possessive,prompt)
    local batch=self.batch
    local block=batch.block
    -- Solo scan ends on the own cechy response. The stats module may
    -- already have reformatted its progress header before this trigger.
    if not batch.tail then
        local header=U.normalize(s)
        if header:match("^poczyni") or header:match("^nie poczyni")
            or header:match("^postepy:%s*") then
            self:close_block()
            self:finish_batch()
            return
        end
    end
    local label,traits=s:match("^%s*(.-) jest (.-)%.%s*$")
    -- Unlike combat chatter, the cechy reply has six descriptive traits
    -- (the final pair is joined by 'i'). Only expected names are accepted.
    local idx=label and traits:match("^[^,]+,[^,]+,[^,]+,[^,]+,[^,]+ i [^,]+$") and batch.index[U.normalize(label)]
    if idx then
        if batch.tail and idx==2 and batch.last_index==#batch.owners and
            batch.markers==#batch.owners-1 and not batch.out_of_order then
            self:close_block()
            self:finish_batch()
            return
        end
        if idx<=batch.last_index then return end
        if idx~=batch.last_index+1 then batch.out_of_order=true end
        self:close_block()
        batch.last_index=idx
        batch.markers=batch.markers+1
        batch.block={owner=batch.owners[idx]}
        return
    end
    if not block then return end
    local header=U.normalize(s)
    if prompt then
        -- Solo waits for the explicit cechy boundary (including empty magic).
        if not batch.tail then return end
        -- A prompt after the cechy reply alone is not an effects result.
        if block.magic or block.saw_effect_line then
            self:close_block()
            if not batch.tail and batch.last_index==#batch.owners then self:finish_batch() end
        end
        return
    end
    if possessive then
        if (possessive=="masz")~=(not not block.owner.self) or block.magic then return end
        block.magic={items={},names=0}
        block.in_magic=true
        return
    end
    if effects_headers[header] then
        if block.in_magic then
            self:close_block()
            if not batch.tail then self:finish_batch() end
        else
            block.in_effects=true
        end
        return
    end
    if block.in_magic then
        consume_magic(self,block.magic,s)
    elseif block.in_effects and s:match("^%s+%S") then
        block.saw_effect_line=true
    end
end

function M:on_line(raw,prompt)
    local s=tostring(raw or ""):gsub("\r$","")
    local destroyed=s:match("^%s*(.-)%s+rozpada sie w pyl!%s*$")
    if destroyed and destroyed~="" then self:on_destroyed(destroyed);return end
    local possessive=s:match("^%s*Magiczne przedmioty, ktore (%a+) na sobie:%s*$")
    if possessive~="masz" and possessive~="ma" then possessive=nil end
    if self.batch then self:on_batch_line(s,possessive,prompt);return end

    if possessive=="masz" then
        if self.capture then self:finish_capture() end
        self.capture={owner={id="@",name=self:self_name(),self=true},items={},names=0}
        local capture=self.capture
        self.response_timer=tempTimer(5,function()
            if M.capture==capture then
                if not capture.invalidated and #capture.items>0 and capture.names==#capture.items and not capture.pending then
                    M:finish_capture()
                else M.capture=nil;M.response_timer=nil end
            end
        end)
        return
    end
    local c=self.capture
    if not c then return end
    if prompt or effects_headers[U.normalize(s)] then
        self:finish_capture()
    else
        consume_magic(self,c,s)
    end
end
function M:rows()
    local rows,seen={},self:present()
    for id,owner in pairs(self.data.owners or {}) do
        if seen[id] then
            for _,item in ipairs(owner.items or {}) do
                rows[#rows+1]={id=id,owner=owner.name,item=item,seconds=self:remaining(item)}
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.seconds==b.seconds then
            if a.owner==b.owner then return a.item.name<b.item.name end
            return a.owner<b.owner
        end
        return a.seconds<b.seconds
    end)
    return rows
end
function M:shortest(id)
    local owner=self.data.owners[tostring(id or "@")]
    if not owner or not owner.items or #owner.items==0 then return nil end
    local shortest
    for _,item in ipairs(owner.items) do
        if not shortest or self:remaining(item)<self:remaining(shortest) then
            shortest=item
        end
    end
    return shortest and self:format_item(shortest) or nil
end
function M:alarms_tick()
    if self.data.alarms==false then return end
    local present=self:present()
    local modified=false
    for id,owner in pairs(self.data.owners) do
        if present[id] and now()-(owner.last_scan or 0)<12*3600 then
            for _,item in ipairs(owner.items or {}) do
                local sec=self:remaining(item)
                -- 0 = osobny alarm dla "lada chwila"; nie tworzymy
                -- fikcyjnego licznika do rozpadu.
                local threshold=item.imminent and 0 or (sec<=0 and -1 or nil)
                if not threshold then
                    for _,minutes in ipairs({5,15,30,60,180}) do
                        if sec<=minutes*60 and self.data["alarm_"..minutes]~=false then threshold=minutes;break end
                    end
                end
                if threshold~=nil then
                    item.warned=item.warned or {}
                    if not item.warned[threshold] then
                        item.warned[threshold]=true
                        if threshold>0 then for _,m in ipairs({5,15,30,60,180}) do if m>threshold then item.warned[m]=true end end end
                        if self.data.sound and (threshold==5 or threshold==0) and type(playSoundFile)=="function" and self.data.sound_file then pcall(playSoundFile,self.data.sound_file) end
                        modified=true
                        note(owner.name..": "..item.name.." — "..self:format_item(item)..
                            " (szacunek).",item.imminent and "#FF6666" or self:color(sec))
                    end
                end
            end
        end
    end
    if modified then self:save() end
end
local function pad(value,width)
    local n=0
    for _ in tostring(value):gmatch("[^\128-\191]") do n=n+1 end
    return value..string.rep(" ",math.max(0,width-n))
end
local function width(value)
    local n=0
    for _ in tostring(value):gmatch("[^\128-\191]") do n=n+1 end
    return n
end
function M:report(mode)
    local rows=self:rows()
    local limit=#rows
    if mode~="full" and mode~="owners" then
        limit=math.min(#rows,tonumber(self.data.limit) or 4)
        while limit<#rows and rows[limit+1].seconds<=10800 do limit=limit+1 end
    end
    if mode=="owners" then
        table.sort(rows,function(a,b)
            if a.id==b.id then return a.seconds<b.seconds end
            if a.id=="@" then return true end
            if b.id=="@" then return false end
            return a.owner<b.owner or (a.owner==b.owner and a.id<b.id)
        end)
    end
    local tw,ow=12,8
    for _,r in ipairs(rows) do
        tw=math.max(tw,width(self:format_item(r.item)))
        ow=math.max(ow,width(r.id=="@" and "JA" or r.owner))
    end
    hecho("\n"..p().lavender.."✦ MAGIA · "..#rows.." przedmiotow\n"..p().text_muted..string.rep("─",60).."\n")
    for i=1,limit do
        local r=rows[i]
        hecho("  "..(r.item.imminent and "#FF6666" or self:color(r.seconds))..
            pad(self:format_item(r.item),tw).."  "..p().text_muted..
            pad(r.id=="@" and "JA" or r.owner,ow).."  "..p().text..r.item.name.."\n")
    end
    if #rows==0 then
        local known=true
        for id in pairs(self:present()) do
            if not self.data.owners[id] or (self.failed_reads and self.failed_reads[id]) then known=false end
        end
        hecho(p().text_muted..(known and "  Brak magicznych przedmiotow.\n" or "  Brak potwierdzonych danych o przedmiotach.\n"))
    end
    if limit<#rows then hecho(p().text_muted.."  Pozostale: "..(#rows-limit).." przedmiotow\n") end
    local oldest,missing=nil,{}
    local present=self:present()
    for id,label in pairs(present) do
        local o=self.data.owners[id]
        if o and o.last_scan then oldest=math.min(oldest or o.last_scan,o.last_scan)
        else missing[#missing+1]=label end
    end
    hecho(p().text_muted.."  Najstarszy skan: "..(oldest and os.date("%d.%m %H:%M",oldest) or "brak").." | Czasy przyblizone\n")
    local stale={}
    for id,label in pairs(self.failed_reads or {}) do
        if present[id] and self.data.owners[id] then stale[#stale+1]=label end
    end
    table.sort(stale)
    if #stale>0 then hecho(p().yellow.."  Nieaktualny odczyt: "..table.concat(stale,", ").."\n") end
    table.sort(missing)
    if #missing>0 then hecho(p().yellow.."  Brak odczytu: "..table.concat(missing,", ").."\n") end
    U.action_links({{mode=="full" and "Skrocona" or "Pelna lista",mode=="full" and "/magia" or "/magia pelna"},
        {"Odswiez","/magia sprawdz"},{"Wg wlasciciela","/magia druzyna"},{"Ustawienia","/magia ustawienia"}})
end
function M:settings()
    hecho("\n"..p().lavender.."✦ MAGIA · USTAWIENIA\n")
    U.action_links({{"Alarmy: "..(self.data.alarms and "WLACZONE" or "WYLACZONE"),"/magia alarmy"}})
    local actions={}
    for _,m in ipairs({180,60,30,15,5}) do
        actions[#actions+1]={m.."m: "..(self.data["alarm_"..m]~=false and "ON" or "OFF"),"/magia prog "..m}
    end
    U.action_links(actions)
    hecho(p().text_muted.."  Liczba pozycji w skrocie: "..(self.data.limit or 4).."\n")
    U.action_links({{"2","/magia limit 2"},{"4","/magia limit 4"},{"6","/magia limit 6"},{"8","/magia limit 8"},{"Powrot","/magia"}})
end
function M:cancel()
    self:clear_timeout()
    self.capture=nil;self.batch=nil
    note("Skan przerwany. Zachowano ostatnie poprawne dane.",p().yellow)
end
function M:cleanup()
    if self.win then pcall(function() self.win:hide() end) end
    if type(hideWindow)=="function" then pcall(hideWindow,"ChimeraVIP_Magia") end
    if self._resize_timer then pcall(killTimer,self._resize_timer);self._resize_timer=nil end
    self.win=nil
    U.clear_triggers(self);U.clear_aliases(self)
    for _,id in pairs(self.handlers or {}) do pcall(killAnonymousEventHandler,id) end
    self.handlers={}
    if self.tick then pcall(killTimer,self.tick) end;self.tick=nil
    self:clear_timeout()
    self.capture=nil;self.batch=nil
end
M:cleanup()
if not M.loaded then M:load_data();M.loaded=true end
M.trigger_ids[1]=tempRegexTrigger("^.*$",function() M:on_line(line or matches[1] or "",type(isPrompt)=="function" and isPrompt()) end)
M.alias_ids[1]=tempAlias("^/magia(?:\\s+(.*))?\\s*$",function()
    local arg=U.normalize(matches[2] or "")
    if arg=="sprawdz" then M:scan()
    elseif arg=="pelna" or arg=="pelny" or arg=="full" then M:report("full")
    elseif arg=="druzyna" then M:report("owners")
    elseif arg=="przerwij" then M:cancel()
    elseif arg=="ustawienia" then M:settings()
    elseif arg:match("^prog %d+$") then
        local m=tonumber(arg:match("%d+"))
        if m==5 or m==15 or m==30 or m==60 or m==180 then local k="alarm_"..m; M.data[k]=M.data[k]==false;M:save() end
        M:settings()
    elseif arg:match("^limit %d+$") then
        local n=tonumber(arg:match("%d+")); if n==2 or n==4 or n==6 or n==8 then M.data.limit=n;M:save() end
        M:settings()
    elseif arg=="alarmy" then
        M.data.alarms=not M.data.alarms
        M:save();note("Alarmy "..(M.data.alarms and "wlaczone" or "wylaczone"))
    else M:report() end
end)
U.replace_handler(M,"disconnect","sysDisconnectionEvent",function()
    M:clear_timeout();M.capture=nil;M.batch=nil
end)
U.replace_handler(M,"exit","sysExitEvent",function()
    M:save()

end)
M.tick=tempTimer(30,function() M:alarms_tick() end,true)
if C.help and type(C.help.register)=="function" then
    C.help:register("magia",{
        title="MAGIA — WYPOSAZENIE",
        description={"Monitoring przyblizonego czasu magicznych przedmiotow.",
            "Skan kolejno sprawdza efekty postaci i obecnych pacholkow po ID.",
            "Licznik uzywa czasu zegarowego; zachowanie offline nie jest potwierdzone."},
        commands={{"/magia","raport"},{" /magia sprawdz","skan druzyny"},
            {"/magia pelna","pelna lista"},{"/magia druzyna","wg wlasciciela"},
            {"/magia przerwij","przerwij skan"},{"/magia ustawienia","ustawienia"}},
    })
end
return M
