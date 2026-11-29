-- ChimeraVIP / Blacksmith information
-- Replace only recognised server messages; never send crafting commands.
chimera_vip = chimera_vip or {}
chimera_overlay = chimera_overlay or chimera_vip
local C = chimera_vip
local U = C.util
C.blacksmith_info = C.blacksmith_info or {}
chimera_overlay.blacksmith_info = C.blacksmith_info
local B = C.blacksmith_info

local function duration(raw)
    local n, unit = U.trim(raw):match("^(%d+)%s+(%S+)$")
    if n then
        if unit:match("^sekund") then return n .. " s" end
        if unit:match("^minut") then return n .. " min" end
        if unit:match("^godzin") then return n .. " h" end
    end
    return U.trim(raw)
end

local function money(raw, P)
    -- Only abbreviate a fully understood price; never silently drop a fee.
    local parts, rest = {}, U.trim(raw)
    local suffix = {mithryl={"mt",P.lavender}, zlot={"z",P.yellow},
        srebr={"s",P.text}, miedz={"m",P.peach}}
    while rest ~= "" do
        local n, word, tail = rest:match("^(%d+)%s+(%a+)(.*)$")
        if not n then return P.text .. raw end
        local entry
        for prefix, value in pairs(suffix) do
            if word:sub(1,#prefix) == prefix then entry = value; break end
        end
        if not entry then return P.text .. raw end
        parts[#parts+1] = entry[2] .. n .. entry[1]
        rest = U.trim(tail)
        if rest:match("^monet%a*$") then rest = "" end
        rest = rest:gsub("^,%s*", ""):gsub("^i%s+", "")
    end
    return #parts > 0 and table.concat(parts, P.text_muted .. " ") or P.text .. raw
end

local function condition_color(n, P)
    n = tonumber(n)
    if n >= 90 then return P.mint end
    if n >= 60 then return P.yellow end
    if n >= 30 then return P.peach end
    return P.rose
end

local function row(label, value, color, P)
    return P.text_muted .. "  " .. label .. ": " .. color .. value
end

local function rewrite(renderer)
    local P = U.palette()
    local text = renderer(P, unpack(matches, 2))
    if type(text) ~= "string" or text == "" then return end
    if U.gag_line() then
        -- deleteLine() can leave the cursor at the end of the previous line.
        -- Start on a new line as well as ending on one, including consecutive replacements.
        hecho("\n" .. text .. "\n")
        if type(resetFormat) == "function" then resetFormat() end
    end
end

function B:install()
    U.clear_triggers(self)
    -- Clean up a capture left by the pre-0.204 implementation on hot reload.
    if self.timer then pcall(killTimer, self.timer) end
    self.timer, self.capture, self.series = nil, nil, nil

    local function add(pattern, renderer)
        self.trigger_ids[#self.trigger_ids+1] = tempRegexTrigger(pattern, function()
            rewrite(renderer)
        end)
    end

    add([[^(.+?) zostal(?:a|o|y)? (.+?) i oznaczon(?:y|a|e) (.+?) kowalska punca (.+?)\.\s*$]],
        function(P, item, description, stamp, maker)
            -- Keep the original description unless it is a known quality phrase.
            return P.text_muted .. "  " .. P.text .. item .. "\n"
                .. row("Wykonanie", description, P.lavender, P)
                .. P.text_muted .. "  |  Punca: " .. P.text .. maker
                .. P.text_muted .. " (" .. P.yellow .. stamp .. P.text_muted .. ")"
        end)

    add([[^Jako kowal oceniasz (?:jego|jej|ich) stan na (\d+)% pierwotnego\. (?:Jego|Jej|Ich) obrobka przekracza jednak twoje obecne umiejetnosci\.\s*$]],
        function(P, n)
            return row("Stan", n .. "%", condition_color(n,P), P)
                .. P.text_muted .. "  |  " .. P.rose .. "Obrobka niedostepna"
        end)

    add([[^Jako kowal oceniasz (?:jego|jej|ich) stan na (\d+)% pierwotnego\. (.+?) \(twoj pulap to (\d+)%\)\.\s*$]],
        function(P, n, message, ceiling)
            local text = row("Stan", n .. "%", condition_color(n,P), P)
                .. P.text_muted .. "  |  Pulap naprawy: " .. P.blue .. ceiling .. "%"
            if message:match("^Nie potrafisz obecnie poprawic .+ stanu$") then
                return text .. P.text_muted .. "  |  " .. P.rose .. "Naprawa niedostepna"
            end
            return text .. P.text_muted .. "  |  " .. P.text .. message
        end)

    add([[^Nosi kowalskie wzmocnienie \((.+?), punca (.+?), jeszcze okolo (.+?)\); (.+?)\.\s*$]],
        function(P, kind, stamp, remaining, refresh)
            return row("Wzmocnienie", kind, P.mint, P)
                .. P.text_muted .. "  |  Punca: " .. P.yellow .. stamp
                .. P.text_muted .. "  |  " .. P.peach .. "~" .. duration(remaining)
                .. "\n  " .. P.text_muted .. refresh
        end)

    local pieces = [[(?:kawalek|kawalki|kawalkow)]]
    local ingots = [[(?:sztabka|sztabke|sztabki|sztabek)]]
    add([[^Mozesz (?:go|ja|je) wzmocnic \((.+?)\): koszt (\d+) ]] .. pieces
        .. [[ metalu \(([+-]\d+), na (.+?)\) albo (\d+) ]] .. ingots
        .. [[ \(([+-]\d+), na (.+?)\), praca okolo (.+?)\.\s*$]],
        function(P, kinds, count, bonus, time, bars, bar_bonus, bar_time, work)
            return row("Wzmocnienie", kinds, P.text, P)
                .. "\n    " .. P.blue .. count .. P.text_muted .. " kaw. metalu  →  "
                .. P.mint .. bonus .. P.text_muted .. " / " .. P.peach .. duration(time)
                .. "\n    " .. P.lavender .. bars .. P.text_muted .. " szt.  →  "
                .. P.mint .. bar_bonus .. P.text_muted .. " / " .. P.peach .. duration(bar_time)
                .. "\n" .. row("Czas pracy", "~" .. duration(work), P.peach, P)
        end)

    add([[^Rozbiorka dalaby (\d+) ]] .. pieces .. [[ metalu i trwalaby okolo (.+?)\.\s*$]],
        function(P, n, time)
            return row("Rozbiorka", n .. " metalu", P.mint, P)
                .. P.text_muted .. "  |  " .. P.peach .. "~" .. duration(time)
        end)

    local function confirmation(P, item, amount, fee, per_item)
        -- A confirmation is a preview, not proof that work has begun.
        B.series = per_item and {expected=tonumber(amount), fee=fee, completed=0,
            recovered=0, metal=0, practice=0, valid=true} or nil
        local text = P.lavender .. "  ◆ Rozbiorka — " .. P.text .. item
            .. "\n  " .. row("Odzysk", "~" .. amount .. " metalu", P.mint, P)
            .. P.text_muted .. "  |  Koszt: " .. money(fee,P)
        if per_item then
            text = text .. P.text_muted .. " (" .. money(per_item,P)
                .. P.text_muted .. " / przedmiot; pobierany przy kazdym)"
        end
        return text .. "\n    " .. P.rose .. "Bezpowrotne zniszczenie."
            .. P.text_muted .. " Powtorz polecenie" .. (per_item and ", aby potwierdzic cala serie." or ", aby potwierdzic.")
    end

    add([[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk: (\d+) ]]
        .. pieces .. [[ metalu\. .+? wskazuje stanowisko i informuje cie, ze oplata za jego uzycie wynosi (.+?)\. Powtorz polecenie, aby potwierdzic\.\s*$]],
        function(P, item, n, fee) return confirmation(P,item,n,fee) end)

    add([[^Rozbiorka bezpowrotnie zniszczy (.+?)\. Przewidywany metalowy odzysk lacznie: (\d+) ]]
        .. pieces .. [[ metalu\. Oplata za stanowisko wynosi (.+?) za kazdy przedmiot, razem (.+?); pobierana przy kazdym\. Powtorz polecenie, aby potwierdzic cala serie\.\s*$]],
        function(P, item, n, per_item, total) return confirmation(P,item,n,total,per_item) end)

    add([[^Konczysz rozbiorke (.+?) i zbierasz metal nadajacy sie do dalszej pracy\.\s*$]],
        function(P, item)
            local s = B.series
            if s then
                if s.awaiting then s.valid = false end
                s.completed = s.completed + 1
                s.awaiting, s.last_recovered = true, false
            end
            return row("Koniec rozbiorki",item,P.text,P)
        end)

    add([[^Praca nad (?:nim|nia|nimi) moze cie jeszcze czegos nauczyc\.\s*$]],
        function(P) return row("Nauka", "Mozliwy wzrost wprawienia", P.lavender, P) end)

    add([[^Uzyskany metalowy odzysk: (\d+) ]] .. pieces .. [[ metalu\.\s*$]],
        function(P, n)
            local s = B.series
            if s then
                if s.awaiting then
                    s.recovered = s.recovered + 1
                    s.metal = s.metal + tonumber(n)
                    s.awaiting, s.last_recovered = false, true
                else
                    s.valid = false
                end
            end
            return row("Odzysk","+" .. n .. " metalu",P.mint,P)
        end)

    add([[^Czujesz, ze twoje kowalskie wprawienie nieco wzroslo\.\s*$]],
        function(P)
            local s = B.series
            if s and (s.awaiting or s.last_recovered) then s.practice = s.practice + 1 end
            return P.lavender .. "  ↑ Kowalskie wprawienie"
        end)

    add([[^Bierzesz sie za kolejny przedmiot: (.+?) \((\d+)/(\d+)\)\.\s*$]],
        function(P, item, current, total)
            local s = B.series
            if s then
                if s.awaiting or tonumber(current) ~= s.completed + 1
                    or (s.total and s.total ~= tonumber(total)) then s.valid = false end
                s.total, s.last_recovered = tonumber(total), false
            end
            return P.blue .. "  [" .. current .. "/" .. total .. "] " .. P.text .. item
        end)

    add([[^Seria rozbiorek zakonczona: rozebrano (\d+) z (\d+)\.\s*$]],
        function(P, completed, total)
            local s = B.series
            B.series = nil
            local text = P.lavender .. "  ◆ Seria rozbiorek zakonczona"
                .. "\n" .. row("Przedmioty", completed .. "/" .. total,
                    completed == total and P.mint or P.yellow, P)
            -- Only report aggregates when every server-confirmed item was observed.
            if s and s.valid and not s.awaiting and s.completed == tonumber(completed)
                and s.recovered == tonumber(completed) and (not s.total or s.total == tonumber(total))
                and s.completed > 0 then
                text = text .. "\n" .. row("Odzysk", "+" .. s.metal .. " metalu", P.mint, P)
                    .. P.text_muted .. "  |  Przewidywano: " .. P.text .. tostring(s.expected)
                    .. "\n" .. row("Wprawienie", "↑ " .. s.practice .. " razy", P.lavender, P)
                    .. "\n" .. row("Plan kosztu serii", money(s.fee,P), P.text, P)
            end
            return text
        end)

    add([[^Jako kowal widzisz, ze to przedmiot magiczny -- nie podejmiesz sie jego rozbiorki ani obrobki\.\s*$]],
        function(P)
            return P.lavender .. "  Magia" .. P.text_muted .. "  |  "
                .. P.rose .. "Rozbiorka i obrobka niedostepne"
        end)

    -- Exact standalone messages can be replaced; embedded event messages
    -- keep their original text, including any extra details.
    for _, event in ipairs({
        {"Perfekcyjne wykonanie!", "lavender"}, {"Wybitne wykonanie!", "lavender"},
        {"Krytyczna rozbiorka!", "mint"}, {"Zaoszczedzony material:", "yellow"},
    }) do
        local label, key = event[1], event[2]
        if label:sub(-1) == "!" then
            add("^" .. U.pcre_escape(label) .. [[\s*$]], function(P)
                return P[key] .. "  ◆ " .. label:sub(1,-2)
            end)
        end
        self.trigger_ids[#self.trigger_ids+1] = tempRegexTrigger("^.*" .. U.pcre_escape(label) .. ".*$", function()
            if U.trim(matches[1]) == label and label:sub(-1) == "!" then return end
            if type(selectString) ~= "function" then return end
            local pos = selectString(label, 1)
            if not pos or pos < 0 then return end
            local r,g,b = U.hex_to_rgb(U.palette()[key])
            if r and type(setFgColor) == "function" then setFgColor(r,g,b) end
            if type(setBold) == "function" then setBold(true) end
            if type(resetFormat) == "function" then resetFormat() end
        end)
    end
end

B:install()
return B
