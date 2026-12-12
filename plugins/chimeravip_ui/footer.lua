-- ChimeraVIP 5: footer module.
return function(ctx,S,T,gmcp,actions,generation,schedule)
local HEIGHT,EXITS,GAUGES,BUTTONS=T.HEIGHT,T.EXITS,T.GAUGES,T.BUTTONS
local clean,compass_html,style,alias=T.clean,T.compass_html,T.style,T.alias
local special_exit,room_action=actions.special_exit,actions.room_action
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
local function go(cmd)
    if S.active and not S.destroyed and ctx.settings.kompas and resolve_exits()[cmd] then
        ctx:send(cmd,true)
    end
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
        widget("exit"..i,command~="" and function() go(command) end or nil)
    end
    widget("exit_up",function() go("gora") end)
    widget("exit_down",function() go("dol") end)
    widget("more",function() toggle_popup("menu") end)
    for i=1,7 do
        local slot=i
        local show=i<=3 and function() toggle_popup(slot) end or nil
        -- Create back to front so every part of a resource can be clicked.
        for _,id in ipairs({"track","fill","gauge"}) do widget(id..i,show) end
        if show then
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
    for i=1,3 do
        local slot=i
        menu_widget("special"..i,function()
            if S.active and not S.destroyed and S.popup=="menu"
                and S.specials[slot] and S.specials[slot]==current_special_exits()[slot] then
                popup(nil)
                special_exit(slot)
            end
        end)
    end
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
-- Char.Vitals is percentage data. Exact values must be sourced
-- separately from team / group snapshots, never guessed.
local function exact(key,view)
    if key=="hp" and view and view.self then
        local me=view.self
        local now,max=tonumber(me.hp_now),tonumber(me.hp_max)
        if now and max and max>0 then return now,max end
    end
    local group=gmcp.group()
    local my_id=view and view.self and view.self.id
    if type(group)=="table" then
        for _,member in ipairs(group.members or {}) do
            if member.self==true or tonumber(member.self)==1
                or (my_id and tostring(member.id)==tostring(my_id)) then
                local field,maxfield=nil,nil
                if key=="hp" then field,maxfield="hp","maxhp"
                elseif key=="mana" then field,maxfield="mana","maxmana" end
                if field then
                    local now,max=tonumber(member[field]),tonumber(member[maxfield])
                    if now and max and max>0 then return now,max end
                end
            end
        end
    end
    return nil,nil
end
-- Shared by the bars and the details popup. Char.Vitals contains
-- percentages only, including fatigue (the inverse of available energy).
local function reading(i,raw,view)
    local pct=tonumber(raw)
    if i==3 and pct then pct=math.max(0,math.min(100,100-pct)) end
    local now,max=exact(GAUGES[i][1],view)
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
local function meter(track,fill,x,y,width,height,pct,tint)
    rectangle(track,x,y,width,height,"#354054")
    local amount=pct and math.floor(width*math.max(0,math.min(1,pct/100))) or 0
    if amount>0 then rectangle(fill,x,y,amount,height,tint) else fill:hide() end
end
local function draw_primary(i,x,y,width,height,raw,view)
    local pct,label,now,max=reading(i,raw,view)
    local track=S.widgets["track"..i]
    local fill=S.widgets["fill"..i]
    local title=S.widgets["gauge"..i]
    local value=S.widgets["value"..i]
    local points=S.widgets["points"..i]
    local name=GAUGES[i][2]
    local large=ctx.settings.rozmiar=="m" or ctx.settings.rozmiar=="xl"
    if large then
        rectangle(track,x,y,width,height,"#181E2B")
        local xl=ctx.settings.rozmiar=="xl"
        local rail_y=xl and y or y+height/2
        local rail_h=xl and height or height/2
        local amount=pct and math.floor(width*math.max(0,math.min(1,pct/100))) or 0
        if amount>0 then
            fill:move(math.floor(x),math.floor(rail_y))
            fill:resize(amount,math.floor(rail_h))
            -- Dark fills keep pale overlay text readable at every percentage.
            local tint=primary_tint(i,pct)
            if xl then
                local health=pct and pct<40 and "#773E49" or pct and pct<70 and "#77633D" or "#345F50"
                tint=({health,"#345779","#6C5C35"})[i]
            end
            fill:setStyleSheet("QLabel {background-color:"..tint..";border:0;border-radius:3px;}")
            fill:show()
        else fill:hide() end
        local font=xl and (width<136 and 12 or 16) or (width<136 and 8 or 11)
        local title_h=xl and 26 or 18
        local value_y=xl and y+27 or y+1
        local value_h=xl and 26 or 18
        local point_y=xl and y+55 or y+19
        local point_h=xl and 22 or 13
        local point_font=xl and (width<136 and 8 or 12) or 8
        local title_width=xl and width-12 or width*0.45-6
        place(title,x+6,y+(xl and 0 or 1),title_width,title_h,T.upper(name),"text")
        place(value,x+(xl and 6 or width*0.45),value_y,
            xl and width-12 or width*0.55-6,value_h,label,"text")
        place(points,x+6,point_y,width-12,point_h,
            i~=3 and now and max and string.format("%d / %d",now,max) or "PKT: —","text")
        for _,w in ipairs({title,value,points}) do
            w:setStyleSheet("QLabel {background:transparent;border:0;color:#F1F3F8;"
                .."font-family:'DejaVu Sans Mono';font-size:"..(w==points and point_font or font).."pt;}")
        end
        return
    end
    local tint=primary_tint(i,pct)
    local tiny=width<100
    local title_w=tiny and 23 or 44
    local value_w=math.min(width-title_w,width<150 and 51 or 67)
    if tiny then name=({"HP","MP","Sił"})[i] end
    place(title,x,y,title_w,24,name,"text")
    text_style(title,"#C5CFDF",tiny and 10 or 13)
    place(value,x+width-value_w,y,value_w,24,label,"text")
    text_style(value,tint,tiny and 11 or width<150 and 15 or 18,true)
    local detail=now and max and string.format("%d/%d",now,max)
    local space=width-title_w-value_w
    if detail and space>=#detail*8 then
        place(points,x+title_w,y,space,24,detail,"text")
        text_style(points,"#96A4BA",12)
    else points:hide() end
    meter(track,fill,x,y+26,width,7,pct,tint)
end
local function draw_need(i,x,y,width,raw,large)
    local pct=tonumber(raw)
    local warning=pct and ((i==6 and pct>=90) or (i==7 and pct>=50))
    local tight=width<(large and 108 or 98)
    local name=tight and ({"Wod.","Syt.","Cięż.","Pan."})[i-3] or GAUGES[i][2]
    local label,value=S.widgets["gauge"..i],S.widgets["need_value"..i]
    local track,fill=S.widgets["track"..i],S.widgets["fill"..i]
    local label_w=tight and 30 or (large and 57 or 53)
    local value_w=tight and 31 or (large and 48 or 39)
    local bar_w=math.min(30,width-label_w-value_w-8)
    local used=label_w+value_w+((bar_w>=16) and bar_w+8 or 0)
    if width<used then
        name=({"W","S","C","P"})[i-3]
        label_w=math.max(10,width-value_w)
        used=label_w+value_w
    end
    -- First/last readings align with the edges of the resource row.
    x=x+math.floor((width-used)*(i-4)/3)
    place(label,x,y,label_w,17,name,"text")
    place(value,x+used-value_w,y,value_w,17,pct and math.floor(pct+0.5).."%" or "--","text")
    local px=tight and 10 or large and 12 or 11
    text_style(label,warning and "#ED8998" or "#A4B2C7",px)
    text_style(value,warning and "#ED8998" or "#DAE3EF",px,warning)
    if bar_w>=16 then
        meter(track,fill,x+label_w+4,y+7,bar_w,3,pct,warning and "#ED8998" or "#7386A3")
    else track:hide(); fill:hide() end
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
resolve_exits=function()
    local room=gmcp.room()
    local exits=type(room)=="table" and room.exits
    if type(exits)~="table" or next(exits)==nil then
        local raw=rawget(_G,"gmcp")
        local fallback=type(raw)=="table" and raw.Room and raw.Room.Info
        exits=type(fallback)=="table" and fallback.exits or exits
    end
    local found={}
    if type(exits)=="table" then
        for key,value in pairs(exits) do
            -- Normalize keyed Room.Info.exits AND older array forms.
            local command=type(key)=="string" and key or
                (type(value)=="string" and value or
                 (type(value)=="table" and (value.command or value.direction)))
            if type(command)=="string" and command~="" then
                found[command:lower()]=true
            end
        end
    end
    return found
end
-- Popups reuse the floating action area. Hide inactive children explicitly:
-- showing a Geyser parent can also bring back children from its previous view.
local function draw_popup(width,vitals,view,states)
    local pool=S.menu_widgets
    local is_menu=S.popup=="menu"
    local count=is_menu and math.min(3,#S.specials) or 0
    local w=math.min(324,width-16)
    local h=is_menu and (194+24*count) or 65
    local x,y=width-w-8,280-h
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
    if not is_menu then
        local i=S.popup
        local raw=vitals[GAUGES[i][1]]
        local _,label,now,max=reading(i,raw,view)
        local detail=now and max and string.format("Punkty  %d / %d",now,max) or "Punkty  —"
        if i==3 then detail="Zmęczenie  "..(tonumber(raw) and math.floor(tonumber(raw)+0.5).."%" or "—") end
        cell("menu_title",0,5,inner-28,GAUGES[i][2].."   "..label,"#DCE3EE")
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
    for i=1,count do
        local cmd=S.specials[i]
        cell("special"..i,0,189+(i-1)*24,inner,"↳ "..cmd,"#E7BC78",cmd)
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
local function frame_signature(width,view,exits,vitals,states)
    local snapshot={
        width=width,height=HEIGHT,size=ctx.settings.rozmiar,
        actions_visible=ctx.settings.akcje,compass=ctx.settings.kompas,popup=S.popup,
        room=gmcp.room(),group=gmcp.group(),view=view,
        exits=exits,vitals=vitals,progress=S.exp_progress,
        actions=ctx.settings.akcje and combined_actions() or {},
        options=states,
    }
    return stable_key(snapshot,7,{})
end
local function draw_footer(view)
    if not S.built then return end
    local profile=T.profile(ctx.settings)
    HEIGHT=profile.height
    local width=math.max(320,tonumber((getMainWindowSize())) or 1200)
    local exits=resolve_exits()
    local vitals=current_vitals()
    local states=S.popup=="menu" and menu_state() or nil
    local signature=frame_signature(width,view,exits,vitals,states)
    if S.footer_signature==signature then return end
    S.footer_signature=signature
    if S.footer_height~=HEIGHT or S.footer_width~=width then
        S.root:move(0,-HEIGHT)
        S.root:resize("100%",HEIGHT)
        S.floating:move(0,-HEIGHT-280)
        if S.footer_height~=HEIGHT then setBorderBottom(HEIGHT) end
        S.footer_height,S.footer_width=HEIGHT,width
    end
    local large=ctx.settings.rozmiar=="m" or ctx.settings.rozmiar=="xl"
    local edge=width>=640 and 12 or 6
    local gap=width>=760 and 22 or width>=550 and 14 or 6
    local lower_y=large and profile.bar+14 or 6
    local left=edge+(ctx.settings.kompas and 90+gap or 0)
    local right=width-edge-32-gap
    local space=right-left
    local bg=S.widgets.hud_background
    rectangle(bg,0,0,width,HEIGHT,"#1C2330")
    bg:setStyleSheet("QLabel {background-color:#1C2330;border:0;border-top:1px solid #3C465B;}")
    draw_compass(edge,lower_y,exits)
    local more=S.widgets.more
    place(more,width-edge-32,lower_y+5,32,40,"•••","text")
    more:setStyleSheet("QLabel {background-color:"..(S.popup=="menu" and "#333B50" or "#1C2330")..
        ";border:0;border-radius:4px;color:#BECAE0;font-size:15px;}"..
        "QLabel:hover {background-color:#354156;color:#C3A9E8;}")
    if type(more.setToolTip)=="function" then more:setToolTip("ChimeraVIP · Opcje i przejścia") end
    -- S keeps its 76 px border. M and XL retain full-width bars and large type.
    local start=large and edge or left
    local span=large and width-edge*2 or space
    local cell=math.floor((span-2*gap)/3)
    for i=1,3 do
        draw_primary(i,start+(i-1)*(cell+gap),6,cell,profile.bar,vitals[GAUGES[i][1]],view)
    end
    for i=4,7 do
        draw_need(i,left+math.floor((i-4)*space/4),lower_y+(large and 16 or 36),
            math.floor(space/4),vitals[GAUGES[i][1]],large)
    end
    draw_experience(width,vitals)
    if S.popup then
        S.specials=current_special_exits()
        draw_popup(width,vitals,view,states)
    else
        float_actions(width)
        for _,item in pairs(S.menu_widgets) do item:hide() end
    end
end

return {available=available, build=build, draw=draw_footer, resolve_exits=resolve_exits}
end
