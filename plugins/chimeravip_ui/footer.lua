-- ChimeraVIP 5: footer module.
return function(ctx,S,T,gmcp,actions,generation,schedule)
local HEIGHT,EXITS,GAUGES,BUTTONS=T.HEIGHT,T.EXITS,T.GAUGES,T.BUTTONS
local clean,compass_html,style,alias=T.clean,T.compass_html,T.style,T.alias
local room_action=actions.room_action
local current_special_exits,combined_actions=actions.current_special_exits,actions.combined_actions
local html_escape=T.html_escape
local resolve_exits
local function available()
    return type(Geyser)=="table" and type(Geyser.Container)=="table"
        and type(Geyser.Label)=="table" and type(getMainWindowSize)=="function"
        and type(setBorderBottom)=="function" and type(openUserWindow)=="function"
        and type(clearWindow)=="function" and type(echo)=="function"
        and type(setFgColor)=="function"
end
-- All popups share the action panel's z-order and lifetime. Never show a
-- clickable action through an open menu, or keep it across HUD switches.
local function popup(which)
    if S.destroyed or not S.active then return end
    S.popup=which
    S.exit_page=1
    schedule()
end
local function toggle_popup(which)
    if S.popup==which then popup(nil) else popup(which) end
end
local function menu_state()
    local states={kompas=ctx.settings.kompas==true,akcje=ctx.settings.akcje==true}
    local sb=ctx:use("status_bar")
    if sb and type(sb.model)=="function" then
        local ok,model=pcall(sb.model)
        if ok and type(model)=="table" then
            states.mode=model.mode
            for _,toggle in ipairs(model.toggles or {}) do
                if toggle.command=="/autowsparcie" then states[2]=toggle.on
                elseif toggle.command=="/autopogon" then states[3]=toggle.on end
            end
            if model.collect then states[4]=model.collect.on end
        end
    end
    local lamp=ctx:use("lamp")
    if lamp and type(lamp.state)=="function" then
        local ok,state=pcall(lamp.state)
        if ok and type(state)=="table" then states[5]=state.lit end
    end
    local vip=rawget(_G,"chimera_vip")
    local settings=vip and vip.settings
    if settings and type(settings.is_module_enabled)=="function" then
        local ok,value=pcall(settings.is_module_enabled,settings,"combat_colors",true)
        if ok then states[6]=value end
    end
    return states
end
local function option(id)
    if S.destroyed or not S.active or S.popup~="menu" then return end
    if id=="kompas" or id=="akcje" then
        ctx:set(id,not ctx.settings[id])
    else
        local command=BUTTONS[id].command
        if id==6 then
            local vip=rawget(_G,"chimera_vip")
            if vip and vip.settings and vip.settings.toggle_module then
                vip.settings:toggle_module("combat_colors")
            end
        elseif id==4 then
            -- Bare /zbieranie opens the upstream configuration. Only invert
            -- a confirmed boolean, and fall back to that screen if unknown.
            local on=menu_state()[4]
            if type(on)=="boolean" then alias(command..(on and " nie" or " tak"))
            else popup(nil); alias(command) end
        else
            if id>=7 then popup(nil) end
            alias(command)
        end
    end
    schedule()
end
-- Clicks may arrive between a GMCP room change and the deferred repaint.
-- Validate the actual command, never dispatch a different exit by slot.
local function go(cmd,direction)
    if S.destroyed or not S.active or not cmd or (direction and not ctx.settings.kompas) then return end
    local exits,key=resolve_exits()
    if key~=S.exit_room or not exits[cmd] or not S.exits[cmd] then return end
    if S.popup then popup(nil) end
    ctx:send(cmd,true)
end
local PAGE_SIZE=8
local function exit_page(delta)
    if S.popup~="exits" or not S.active or S.destroyed then return end
    S.exit_page=math.max(1,math.min(S.exit_page+delta,math.ceil(#S.specials/PAGE_SIZE)))
    schedule()
end
local function widget(id,onClick)
    local w=Geyser.Label:new({name="chimeravip2_"..generation.."_"..id,
        x=0,y=0,width=20,height=20},S.root)
    w:setStyleSheet(style("text"))
    if onClick then w:setClickCallback(onClick) end
    S.widgets[id]=w
    return w
end
local function place(w,x,y,width,height,text,tint,preserve_case)
    if not preserve_case and ctx.settings.rozmiar=="m" then text=T.upper(text) end
    w:move(math.floor(x),math.floor(y))
    w:resize(math.max(1,math.floor(width)),math.max(1,math.floor(height)))
    w:setStyleSheet(style(tint))
    w:echo("<center>"..clean(text):gsub("\n","").."</center>")
    w:show()
end
local function build()
    if S.built then return end
    S.root=Geyser.Container:new({name="chimeravip2_footer_"..generation,
        x=0,y=-HEIGHT,width="100%",height=HEIGHT})
    -- Backdrops must be created first (Qt/Geyser stacking order).
    for _,name in ipairs({"hud_background","exp_track","exp_over_track"}) do widget(name) end
    for i,exit in ipairs(EXITS) do
        local command=exit[1]
        widget("exit"..i,command~="" and function() go(command,true) end or nil)
    end
    widget("exit_up",function() go("gora",true) end)
    widget("exit_down",function() go("dol",true) end)
    widget("passage_left")
    widget("passage_right")
    widget("needs_line")
    for i=1,3 do
        local slot=i
        widget("passage"..i,function()
            if slot==3 and #S.specials>3 then toggle_popup("exits")
            else go(S.passages and S.passages[slot]) end
        end)
    end
    widget("more",function() toggle_popup("menu") end)
    for i=1,7 do
        local slot=i
        local show=i<=3 and function() toggle_popup(slot) end or nil
        -- Create back to front so every part of a resource can be clicked.
        widget("gauge"..i,show)
        if show then
            widget("track"..i,show)
            widget("fill"..i,show)
            widget("value"..i,show)
            widget("points"..i,show)
        else widget("need_value"..i) end
    end
    for _,name in ipairs({"exp_base","exp_extra","exp_label","exp_percent"}) do widget(name) end
    -- Sibling avoids clipping popups to the border reserved for the footer.
    S.floating=Geyser.Container:new({name="chimeravip2_floating_"..generation,
        x=0,y=-HEIGHT-280,width="100%",height=280})
    S.menu_widgets={}
    local function floating_widget(pool,id,callback)
        local w=Geyser.Label:new({name="chimeravip2_"..generation.."_"..id,
            x=0,y=0,width=20,height=18},S.floating)
        if callback then w:setClickCallback(callback) end
        pool[id]=w
    end
    floating_widget(S.floating_widgets,"action_bg")
    floating_widget(S.floating_widgets,"action_title")
    for _,prefix in ipairs({"action","badge"}) do
        for i=1,12 do
            local slot=i
            floating_widget(S.floating_widgets,prefix..i,function()
                if S.active and not S.destroyed and not S.popup and ctx.settings.akcje then room_action(slot) end
            end)
        end
    end
    local function menu_widget(id,callback) floating_widget(S.menu_widgets,id,callback) end
    menu_widget("menu_bg")
    menu_widget("menu_title")
    menu_widget("menu_close",function() popup(nil) end)
    menu_widget("detail")
    menu_widget("kompas",function() option("kompas") end)
    menu_widget("akcje",function() option("akcje") end)
    for i=1,#BUTTONS do
        local slot=i
        menu_widget("control"..i,function() option(slot) end)
    end
    for i=1,PAGE_SIZE do
        local slot=i
        menu_widget("special"..i,function()
            -- Ignore a second click while the next page is still queued.
            if S.popup~=S.drawn_popup or S.exit_page~=S.drawn_exit_page then return end
            if S.popup=="exits" then
                go(S.specials[(S.exit_page-1)*PAGE_SIZE+slot])
            elseif S.popup=="menu" and slot<=3 then
                if #S.specials>3 then
                    if slot==1 then popup("exits") end
                else go(S.specials[slot]) end
            end
        end)
    end
    menu_widget("prev_exits",function() exit_page(-1) end)
    menu_widget("next_exits",function() exit_page(1) end)
    S.floating:hide()
    S.footer_signature=nil
    S.built=true
end
-- Use the official GMCP cache, the latest event payload, and only
-- then raw Mudlet GMCP. A plugin reload need not replay Char.Vitals.
local function current_vitals()
    local values=gmcp.vitals()
    if type(values)=="table" and next(values) then
        S.cached_vitals=values
        return values
    end
    if type(S.cached_vitals)=="table" then return S.cached_vitals end
    local raw=rawget(_G,"gmcp")
    local incoming=type(raw)=="table" and raw.Char and raw.Char.Vitals
    if type(incoming)=="table" and next(incoming) then
        S.cached_vitals=incoming
        return incoming
    end
    -- The official status bar uses precisely these GMCP key names.
    local api=ctx:use("status_bar")
    if api and type(api.model)=="function" then
        local model=api.model()
        local out={}
        for _,reading in ipairs(model and model.gauges or {}) do
            out[reading.key]=reading.value
        end
        if next(out) then return out end
    end
    return {}
end
-- Group.State supplies points. Never reconstruct them from percentages.
local function self_member(view)
    local group=gmcp.group()
    if type(group)~="table" or type(group.members)~="table" then
        local raw=rawget(_G,"gmcp")
        local chimera=type(raw)=="table" and raw.Chimera
        group=chimera and chimera.Group and chimera.Group.State
    end
    local id=view and view.self and view.self.id
    for _,member in ipairs(group and group.members or {}) do
        if member.self==true or tonumber(member.self)==1 or (id and tostring(member.id)==tostring(id)) then
            return member
        end
    end
end
local POINTS={"hp","mana","stamina"}
local function reading(i,raw,view,member)
    local pct=tonumber(raw)
    if pct then pct=math.max(0,math.min(100,i==3 and 100-pct or pct)) end
    local field=POINTS[i]
    local now,max
    if member then now,max=tonumber(member[field]),tonumber(member["max"..field]) end
    if i==1 and (not now or not max or max<=0) and view and view.self then
        now,max=tonumber(view.self.hp_now),tonumber(view.self.hp_max)
    end
    if not now or now<0 or not max or max<=0 then now,max=nil,nil end
    return pct,pct and (math.floor(pct+0.5).."%") or "--",now,max
end
local function primary_tint(i,pct)
    if not pct then return "#96A4BA" end
    if i==2 then return "#8EBDF5" end
    if i==3 then return "#E7BC78" end
    if pct>=70 then return "#83DBB6" end
    if pct>=40 then return "#E7BC78" end
    return "#ED8998"
end
local function text_style(w,tint,px,bold)
    w:setStyleSheet("QLabel {background:transparent;border:0;color:"..tint..
        ";font-family:'DejaVu Sans';font-size:"..px.."px;font-weight:"..(bold and "bold" or "normal")..";}")
end
local function rectangle(w,x,y,width,height,fill)
    w:move(math.floor(x),math.floor(y))
    w:resize(math.max(1,math.floor(width)),height)
    w:setStyleSheet("QLabel {background-color:"..fill..";border:0;border-radius:2px;}")
    w:show()
end
-- 02A: the points label covers the whole rail, never just the filled part.
-- This keeps both the text and the percentage column fixed as HP changes.
local function draw_primary(i,x,y,width,profile,raw,view,member)
    local pct,label,now,max=reading(i,raw,view,member)
    local height=profile.bar
    local px=math.min(profile.px,width<275 and 11 or width<370 and 14 or 19)
    local side=math.floor(px*3.9)
    local left=x+side+6
    local span=width-2*(side+6)
    local tint=primary_tint(i,pct)
    local bg=i==2 and "#34577B" or i==3 and "#705B38"
        or pct and pct<40 and "#773F50" or pct and pct<70 and "#746039" or "#315E51"
    local title,value=S.widgets["gauge"..i],S.widgets["value"..i]
    local track,fill,points=S.widgets["track"..i],S.widgets["fill"..i],S.widgets["points"..i]
    place(title,x,y,side,height,GAUGES[i][2],"text")
    text_style(title,"#B9C7DC",px)
    rectangle(track,left,y,span,height,"#2C3546")
    local amount=pct and math.floor(span*pct/100) or 0
    if amount>0 then rectangle(fill,left,y,amount,height,bg) else fill:hide() end
    place(value,x+width-side,y,side,height,label,"text")
    text_style(value,tint,px+1,true)
    if now and max then
        local text=string.format("%d / %d",now,max)
        local font=math.min(px,math.floor((span-4)/(#text*0.62)))
        if font>=9 then
            place(points,left,y,span,height,text,"text",true)
            points:setStyleSheet("QLabel {background:transparent;border:0;color:#F1F5FB;"..
                "font-family:'Consolas','DejaVu Sans Mono',monospace;font-size:"..font.."px;font-weight:bold;}")
            return
        end
    end
    points:hide()
end
local function draw_need(i,x,y,width,height,raw,px)
    local pct=tonumber(raw)
    local warning=pct and ((i==6 and pct>=90) or (i==7 and pct>=50))
    local value_w=math.floor(px*3.4)
    local name=width-value_w<px*3.5 and ({"Wod.","Syt.","Cięż.","Pan."})[i-3] or GAUGES[i][2]
    local title,value=S.widgets["gauge"..i],S.widgets["need_value"..i]
    place(title,x,y,width-value_w,height,name,"text",true)
    place(value,x+width-value_w,y,value_w,height,pct and math.floor(pct+0.5).."%" or "—","text")
    text_style(title,warning and "#ED8998" or "#A8B7CE",px)
    text_style(value,warning and "#ED8998" or "#D7E1EF",px,true)
end
local function float_actions(width)
    local items=ctx.settings.akcje and combined_actions() or {}
    local count=math.min(#items,12)
    if count==0 then
        S.floating:hide()
        S.action_count=0
        return
    end
    local panel_w=math.min(265,math.max(185,math.floor(width*0.23)))
    local left=math.max(0,width-panel_w-9)
    local height=23+count*20
    local top=280-height
    S.floating:show()
    local bg=S.floating_widgets.action_bg
    bg:move(left,top)
    bg:resize(panel_w,height)
    bg:setStyleSheet("QLabel {background-color:rgba(29,35,48,198);"
        .."border:1px solid rgba(140,154,177,85);border-radius:6px;}")
    bg:show()
    local title=S.floating_widgets.action_title
    title:move(left+9,top+3)
    title:resize(panel_w-18,15)
    title:echo("AKCJE LOKACJI")
    title:setStyleSheet("QLabel {background:transparent;color:#8995A9;"
        .."border:0;font-family:'Bitstream Vera Sans Mono';font-size:7pt;}")
    title:show()
    for i=1,12 do
        local row=S.floating_widgets["action"..i]
        local badge=S.floating_widgets["badge"..i]
        local entry=items[i]
        if i<=count and entry then
            local description=tostring(entry.title)
            local short=#description>36 and description:sub(1,33).."..." or description
            local y=top+18+(i-1)*20
            row:move(left+6,y)
            row:resize(panel_w-12,20)
            row:echo(string.rep("&nbsp;",7)..html_escape(ctx.settings.rozmiar=="m" and T.upper(short) or short))
            row:setStyleSheet("QLabel {background-color:rgba(37,44,59,55);"
                .."color:#D4DAE5;border:0;border-bottom:1px solid rgba(160,175,195,25);"
                .."font-family:'Bitstream Vera Sans Mono';font-size:7pt;}"
                .."QLabel:hover {background-color:rgba(77,90,115,155);color:#F2F2F5;}")
            if type(row.setToolTip)=="function" then
                row:setToolTip((entry.source=="vip" and "Wlasna: " or "Chimera: ")
                    ..description)
            end
            row:show()
            badge:move(left+11,y+2)
            badge:resize(21,16)
            badge:echo("<center><font color='#D9C5FF'><b>"..i.."</b></font></center>")
            badge:setStyleSheet("QLabel {background-color:#373449;"
                .."border:1px solid #71658C;border-radius:4px;}"
                .."QLabel:hover {background-color:#554967;border-color:#B5A0D5;}")
            badge:show()
        else
            row:hide()
            badge:hide()
        end
    end
    S.action_count=count
end
-- A single bottom ribbon, outside all four top panels.
-- The main lavender cycle occupies four pixels; optional overcap
-- uses two distinct amber pixels underneath only with real data.
local function draw_experience(width,vitals)
    local background=S.widgets.exp_track
    local over_bg=S.widgets.exp_over_track
    local base=S.widgets.exp_base
    local extra=S.widgets.exp_extra
    local title=S.widgets.exp_label
    local number=S.widgets.exp_percent
    local value=tonumber(vitals.progress) or S.exp_progress
    local p=value and math.max(0,value) or nil
    local capped=p and math.min(100,p) or 0
    local overflow=p and math.max(0,p-100) or 0
    local rail_x=46
    local rail_w=math.max(30,math.floor(width-150))
    background:move(rail_x,HEIGHT-11)
    background:resize(rail_w,7)
    background:setStyleSheet("QLabel {background-color:#343C4D;border:0;border-radius:2px;}")
    background:show()
    if capped>0 then
        base:move(rail_x,HEIGHT-11)
        base:resize(math.max(1,math.floor(rail_w*capped/100)),4)
        base:setStyleSheet("QLabel {background-color:#AC97D4;border:0;border-radius:2px;}")
        base:show()
    else base:hide() end
    if overflow>0 then
        local tier=math.floor((overflow-1)/100)
        local part=((overflow-1)%100+1)/100
        local shades={"#DFB779","#E6B56E","#EDB05C","#F3BC51"}
        over_bg:move(rail_x,HEIGHT-6)
        over_bg:resize(rail_w,2)
        over_bg:setStyleSheet("QLabel {background-color:#343C4D;border:0;}")
        over_bg:show()
        extra:move(rail_x,HEIGHT-6)
        extra:resize(math.max(1,math.floor(rail_w*part)),2)
        extra:setStyleSheet("QLabel {background-color:"..shades[math.min(tier+1,#shades)]
            ..";border:0;}")
        extra:show()
    else
        over_bg:hide()
        extra:hide()
    end
    place(title,7,HEIGHT-14,33,11,"EXP","lavender")
    title:setStyleSheet("QLabel {background:transparent;border:0;color:#C7B9E8;"
        .."font-family:'DejaVu Sans Mono';font-size:7pt;}")
    local display=not p and "--" or (p>100 and
        ("100% +"..math.floor(p-100+0.5).."%") or math.floor(p+0.5).."%")
    place(number,width-97,HEIGHT-14,87,11,display,"lavender")
    number:setStyleSheet("QLabel {background:transparent;border:0;color:#D5C3E7;"
        .."font-family:'DejaVu Sans Mono';font-size:7pt;}")
end
local function room_key(room)
    if type(room)~="table" or not room.id then return end
    local instance=tonumber(room.instance) or 0
    return tostring(room.id):lower()..(instance>0 and "#"..instance or "")
end
local function collect_exits(found,exits)
    if type(exits)~="table" then return end
    for key,value in pairs(exits) do
        -- A keyed exit with a false target still exists.
        local cmd=type(key)=="string" and key or (type(value)=="string" and value or
            (type(value)=="table" and (value.command or value.direction)))
        if type(cmd)=="string" and cmd~="" and not cmd:find("[\r\n]") then
            found[cmd:lower()]=true
        end
    end
end
resolve_exits=function()
    local room=gmcp.room()
    local raw=rawget(_G,"gmcp")
    local info=type(raw)=="table" and raw.Room and raw.Room.Info
    local key,raw_key=room_key(room),room_key(info)
    local found={}
    collect_exits(found,type(room)=="table" and room.exits)
    -- Supplement partial direction lists only within the same room/instance.
    if type(info)=="table" and ((key and key==raw_key) or (not key and not next(found))) then
        collect_exits(found,info.exits)
    end
    return found,key or raw_key
end
local function dungeon(cmd)
    return cmd=="wejscie" or cmd=="wejście"
end
local function shorten(text,n)
    local result={}
    for c in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if #result==n then result[n]="…"; break end
        result[#result+1]=c
    end
    return table.concat(result)
end
-- Locally rendered arch. The amber background and text remain meaningful
-- even on Qt builds without SVG support.
local door_svg='<svg xmlns="http://www.w3.org/2000/svg" width="13" height="13" viewBox="0 0 24 24">'..
    '<path d="M4 21V10a8 8 0 0 1 16 0v11M2 21h20M8 21V10a4 4 0 0 1 8 0v11M13 14h1" '..
    'fill="none" stroke="#F8C56D" stroke-width="2" stroke-linecap="round"/></svg>'
local door_icon="<img style='vertical-align:middle;' src='data:image/svg+xml,"..
    door_svg:gsub("[^%w%-%.]",function(c) return string.format("%%%02X",c:byte()) end).."'>"
local function draw_passages(x,top)
    local all=S.specials
    local slots={all[1],all[2],all[3]}
    if #all>3 then
        slots[3]=nil
        -- The display may promote a portal, but the three public binds
        -- always use the complete alphabetically sorted list.
        for _,cmd in ipairs(all) do
            if dungeon(cmd) and not dungeon(slots[1]) then slots[2]=cmd; break end
        end
    end
    S.passages=slots
    rectangle(S.widgets.passage_left,x,top,1,52,"#354054")
    rectangle(S.widgets.passage_right,x+109,top,1,52,"#354054")
    local count=math.min(3,#all)
    local step=count==3 and 17 or 23
    local y=top+math.floor((52-count*step)/2)
    for i=1,3 do
        local w=S.widgets["passage"..i]
        if i<=count then
            local cmd=slots[i]
            local portal=dungeon(cmd)
            local title=cmd and shorten(cmd,11) or "+"..(#all-2).." pozostałe"
            local hint=portal and "Wejście do mini-dungeonu · "..cmd or cmd or "Wszystkie przejścia"
            local fg=portal and "#FFDA90" or "#BDCBE0"
            local prefix=portal and door_icon or cmd and "↳" or ""
            w:move(x+6,y+(i-1)*step)
            w:resize(98,step-1)
            w:setStyleSheet("QLabel {background:"..(portal and "#453725" or "transparent")..
                ";border:"..(portal and "1px solid #80613A" or "0")..";border-radius:4px;"..
                "font-family:'Segoe UI';font-size:"..(count==3 and 10 or 11).."px;}"..
                "QLabel:hover {background:"..(portal and "#5E492C" or "#35445D")..";}")
            w:echo("<center><font color='"..fg.."'>"..prefix.." "..html_escape(title).."</font></center>")
            if w.setToolTip then w:setToolTip(html_escape(hint)) end
            w:show()
        else w:hide() end
    end
end
-- Popups reuse the floating action area. Hide inactive children explicitly:
-- showing a Geyser parent can also bring back children from its previous view.
local function draw_popup(width,vitals,view,states,member)
    local pool=S.menu_widgets
    local is_menu=S.popup=="menu"
    local list=S.popup=="exits"
    local total=#S.specials
    local pages=math.max(1,math.ceil(total/PAGE_SIZE))
    local start=list and (S.exit_page-1)*PAGE_SIZE or 0
    local count=list and math.min(PAGE_SIZE,total-start) or (total>3 and 1 or total)
    local w=math.min(324,width-16)
    local h=list and (38+24*count+(pages>1 and 27 or 0)) or is_menu and (194+24*count) or 65
    local x,y=list and 8 or width-w-8,280-h
    local pad=9
    local inner=w-2*pad
    S.floating:show()
    for _,widget in pairs(S.floating_widgets) do widget:hide() end
    for _,widget in pairs(pool) do widget:hide() end
    S.action_count=0
    rectangle(pool.menu_bg,x,y,w,h-3,"#222B3B")
    local function cell(id,left,top,span,label,fg,hint)
        local item=pool[id]
        place(item,x+pad+left,y+top,span,22,label,"text",true)
        item:setStyleSheet("QLabel {background-color:"..(hint and "#2C374A" or "#222B3B")..
            ";color:"..fg..";border:0;border-radius:4px;font-family:'DejaVu Sans';font-size:12px;}"..
            (hint and "QLabel:hover {background-color:#40506A;}" or ""))
        if hint and type(item.setToolTip)=="function" then item:setToolTip(hint) end
    end
    cell("menu_close",inner-24,5,24,"×","#DCE3EE","Zamknij")
    local function passage(slot,top)
        local idx=start+slot
        local cmd=S.specials[idx]
        local prefix=idx<=3 and idx.." · " or ""
        cell("special"..slot,0,top,inner,prefix..shorten(cmd,31),dungeon(cmd) and "#FFDA90" or "#CBD9EA",cmd)
    end
    if list then
        cell("menu_title",0,5,inner-28,"Przejścia · "..S.exit_page.." / "..pages,"#DCE3EE")
        for i=1,count do passage(i,31+(i-1)*24) end
        if pages>1 then
            local half=math.floor((inner-4)/2)
            if S.exit_page>1 then cell("prev_exits",0,33+count*24,half,"‹ Wstecz","#C3A9E8","Poprzednia strona") end
            if S.exit_page<pages then cell("next_exits",half+4,33+count*24,half,"Dalej ›","#C3A9E8","Następna strona") end
        end
        return
    end
    if not is_menu then
        local i=S.popup
        local raw=vitals[GAUGES[i][1]]
        local _,label,now,max=reading(i,raw,view,member)
        local detail=now and max and string.format("%d / %d · brakuje %d pkt",now,max,math.max(0,max-now)) or "Punkty  —"
        local title=GAUGES[i][2].."   "..label
        if i==3 then title=title.." · Zmęczenie "..(tonumber(raw) and math.floor(tonumber(raw)+0.5).."%" or "—") end
        cell("menu_title",0,5,inner-28,title,"#DCE3EE")
        cell("detail",0,31,inner,detail,"#BFCBE1")
        return
    end
    cell("menu_title",0,5,inner-28,"ChimeraVIP  ·  Opcje","#DCE3EE")
    local function toggle(id,left,top,span,label,on)
        local state=on==true and "włączone" or on==false and "wyłączone" or "stan nieznany"
        local mark=on==true and "● " or on==false and "○ " or "? "
        cell(id,left,top,span,mark..label,on==true and "#83DBB6" or "#ADB9CD",label..": "..state)
    end
    toggle("kompas",0,31,inner,"Kompas na belce",states.kompas)
    local mode=states.mode or "—"
    cell("control1",0,57,inner,"Tryb ataku  ·  "..mode,"#E7BC78","Tryb ataku: "..mode)
    local half=math.floor((inner-4)/2)
    for i=2,6 do
        toggle("control"..i,((i-2)%2)*(half+4),83+math.floor((i-2)/2)*26,
            half,BUTTONS[i].label,states[i])
    end
    toggle("akcje",half+4,135,half,"Akcje lokacji",states.akcje)
    local third=math.floor((inner-8)/3)
    for i=7,9 do
        cell("control"..i,(i-7)*(third+4),163,third,BUTTONS[i].label,
            i==9 and "#C3A9E8" or "#C3CCDD",BUTTONS[i].command)
    end
    if total>3 then
        cell("special1",0,189,inner,"Wszystkie przejścia ("..total..")","#E7BC78","Pokaż wszystkie przejścia")
    else
        for i=1,count do passage(i,189+(i-1)*24) end
    end
end
local function draw_compass(left,top,exits)
    local function direction(id,cmd,symbol,x,y,w,h,px)
        local item=S.widgets[id]
        if not ctx.settings.kompas then item:hide(); return end
        local lit=cmd=="" or exits[cmd]==true
        place(item,x,y,w,h,symbol,"text")
        text_style(item,lit and "#86E7BC" or "#4A5363",px,lit)
        item:echo(compass_html(symbol,lit))
        if cmd~="" and type(item.setToolTip)=="function" then
            item:setToolTip(cmd..(lit and " (dostępne)" or " (brak wyjścia)"))
        end
    end
    for i,e in ipairs(EXITS) do
        direction("exit"..i,e[1],e[2],left+((i-1)%3)*21,top+math.floor((i-1)/3)*17,20,16,11)
    end
    direction("exit_up","gora","↑",left+68,top+2,22,22,15)
    direction("exit_down","dol","↓",left+68,top+26,22,22,15)
end
-- Build a deterministic frame key before touching Qt widgets. The
-- 1.5s official-status fallback still checks state, but no longer repaints
-- the entire Geyser footer on every tick when nothing visible changed.
local function stable_key(value,depth,seen)
    local kind=type(value)
    if kind~="table" then
        if kind=="function" or kind=="userdata" or kind=="thread" then return "-" end
        return kind..":"..tostring(value)
    end
    if depth==0 or seen[value] then return "*" end
    seen[value]=true
    local keys={}
    for k,v in pairs(value) do
        local t=type(v)
        if t~="function" and t~="userdata" and t~="thread" then
            keys[#keys+1]=k
        end
    end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    local out={}
    for _,key in ipairs(keys) do
        out[#out+1]=tostring(key).."="..stable_key(value[key],depth-1,seen)
    end
    seen[value]=nil
    return "{"..table.concat(out,",").."}"
end
local function frame_signature(width,view,exits,vitals,states,member,key)
    local snapshot={
        width=width,height=HEIGHT,size=ctx.settings.rozmiar,
        actions_visible=ctx.settings.akcje,compass=ctx.settings.kompas,popup=S.popup,
        room=key,member=member,view=view,exit_page=S.popup=="exits" and S.exit_page,
        exits=exits,vitals=vitals,progress=S.exp_progress,
        actions=ctx.settings.akcje and combined_actions() or {},
        options=states,
    }
    return stable_key(snapshot,7,{})
end
local function draw_footer(view)
    if not S.built then return end
    local profile=T.profile(ctx.settings)
    local width=math.max(320,tonumber((getMainWindowSize())) or 1200)
    local stacked=width<550
    local below=width<680
    local needs_rows=(not below or width<360) and 2 or 1
    local nav_extra=stacked and 56 or 0
    local need_extra=below and needs_rows*21 or 0
    HEIGHT=profile.height+nav_extra+need_extra
    local exits,key=resolve_exits()
    local member=self_member(view)
    local vitals=current_vitals()
    if S.popup=="exits" and S.exit_room~=key then S.popup=nil end
    local states=S.popup=="menu" and menu_state() or nil
    local signature=frame_signature(width,view,exits,vitals,states,member,key)
    if S.footer_signature==signature then return end
    S.footer_signature=signature
    S.exits,S.exit_room=exits,key
    S.specials=current_special_exits(exits)
    if S.popup=="exits" then
        if #S.specials<=3 then S.popup=nil
        else S.exit_page=math.min(S.exit_page,math.ceil(#S.specials/PAGE_SIZE)) end
    end
    if S.footer_height~=HEIGHT or S.footer_width~=width then
        S.root:move(0,-HEIGHT)
        S.root:resize("100%",HEIGHT)
        S.floating:move(0,-HEIGHT-280)
        if S.footer_height~=HEIGHT then setBorderBottom(HEIGHT) end
        S.footer_height,S.footer_width=HEIGHT,width
    end
    local edge=width>=850 and 11 or 7
    local gap=width>=850 and 13 or 8
    local body=profile.height-14
    local nav_y=stacked and 3 or math.floor((body-52)/2)
    local passage_x=edge+(ctx.settings.kompas and 90+gap or 0)
    local more_x=width-edge-32
    local bg=S.widgets.hud_background
    rectangle(bg,0,0,width,HEIGHT,"#1C2330")
    bg:setStyleSheet("QLabel {background-color:#1C2330;border:0;border-top:1px solid #3C465B;}")
    draw_compass(edge,nav_y,exits)
    draw_passages(passage_x,nav_y)
    local more=S.widgets.more
    place(more,more_x,nav_y+6,32,40,"•••","text")
    more:setStyleSheet("QLabel {background-color:"..(S.popup=="menu" and "#333B50" or "#1C2330")..
        ";border:0;border-radius:4px;color:#BECAE0;font-size:15px;}"..
        "QLabel:hover {background-color:#354156;color:#C3A9E8;}")
    if type(more.setToolTip)=="function" then more:setToolTip("ChimeraVIP · Opcje i przejścia") end

    -- The 110 px passage column is reserved even if the room has no special exits.
    local left=stacked and edge or passage_x+110+gap
    local right=stacked and width-edge or more_x-gap
    local need_px=width<850 and 10 or math.min(profile.px,14)
    local needs_w=below and math.min(right-left,needs_rows==1 and 368 or 204) or need_px*17
    local need_x,need_y
    if below then
        S.widgets.needs_line:hide()
        need_x=left+math.floor((right-left-needs_w)/2)
        need_y=nav_extra+body
    else
        need_x=right-needs_w
        need_y=math.floor((body-46)/2)
        rectangle(S.widgets.needs_line,need_x,need_y+2,1,42,"#354054")
        right=need_x-gap
        need_x=need_x+gap
        needs_w=needs_w-gap
    end
    local columns=4/needs_rows
    local cell=math.floor(needs_w/columns)
    for i=4,7 do
        local x=need_x+((i-4)%columns)*cell
        local y=need_y+math.floor((i-4)/columns)*(below and 21 or 24)
        draw_need(i,x,y,cell-4,20,vitals[GAUGES[i][1]],need_px)
    end
    local block=math.min(right-left,460)
    local x=left+math.floor((right-left-block)/2)
    local step=profile.bar+math.floor((body-profile.bar*3)/4)
    local top=nav_extra+math.floor((body-2*step-profile.bar)/2)
    for i=1,3 do
        draw_primary(i,x,top+(i-1)*step,block,profile,vitals[GAUGES[i][1]],view,member)
    end
    draw_experience(width,vitals)
    S.drawn_popup,S.drawn_exit_page=S.popup,S.exit_page
    if S.popup then
        draw_popup(width,vitals,view,states,member)
    else
        float_actions(width)
        for _,item in pairs(S.menu_widgets) do item:hide() end
    end
end

return {available=available, build=build, draw=draw_footer, resolve_exits=resolve_exits}
end
