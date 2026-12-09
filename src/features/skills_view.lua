-- ChimeraVIP / Skills View
-- Czytelne umiejetnosci, zdolnosci i staz z deltami snapshotow oraz przyrostami sesyjnymi.

chimera_vip = chimera_vip or {}
chimera_overlay = chimera_overlay or chimera_vip

local C = chimera_vip
local U = C.util
C.skills_view = C.skills_view or {}
chimera_overlay.skills_view = C.skills_view
local S = C.skills_view

S.trigger_ids = S.trigger_ids or {}
S.alias_ids = S.alias_ids or {}
S.skill_capture = nil
S.skill_timer = nil
S.job_capture = nil
S.job_timer = nil
S.previous_skills = S.previous_skills or {}
S.previous_abilities = S.previous_abilities or {}
S.previous_jobs = S.previous_jobs or {}
S.session_gains = S.session_gains or {}
S.capture_delay = 0.30

local trim = U.trim
local normalize = U.normalize
local pad = U.pad_right
local colors = U.palette
local gag_line = U.gag_line

local NAME_WIDTH = 22
local LEVEL_WIDTH = 22
local PERCENT_WIDTH = 7

local function value_color(value, P)
    value = tonumber(value) or 0
    if value < 20 then return P.rose end
    if value < 40 then return P.peach end
    if value < 60 then return P.yellow end
    if value < 80 then return P.mint end
    return P.lavender
end

-- Only the skill level uses this scale; theory remains a neutral reference.
-- Interpolate softly from rose through peach/yellow to mint.
function S:skill_color(skill)
    local maximum = tonumber(skill.theory)
    if maximum and maximum <= 0 then return colors().text_muted, nil end
    maximum = maximum or 100
    local percent = math.max(0, math.min(100, (tonumber(skill.value) or 0) / maximum * 100))
    local stops = {"F0A8B8", "F2C4A0", "EFD8A6", "A8DCC2"}
    local position = percent / 100 * (#stops - 1)
    local index = math.min(math.floor(position) + 1, #stops - 1)
    local fraction = position - (index - 1)
    local rgb = {}
    for offset = 1, 5, 2 do
        local a = tonumber(stops[index]:sub(offset, offset + 1), 16)
        local b = tonumber(stops[index + 1]:sub(offset, offset + 1), 16)
        rgb[#rgb + 1] = math.floor(a + (b - a) * fraction + 0.5)
    end
    return string.format("#%02X%02X%02X", unpack(rgb)), percent
end

local function delta_text(delta, suffix, P)
    delta = tonumber(delta) or 0
    suffix = suffix or ""
    if delta > 0 then return P.mint .. "+" .. tostring(delta) .. suffix end
    if delta < 0 then return P.rose .. tostring(delta) .. suffix end
    return ""
end

local function format_percent(value)
    value = tonumber(value) or 0
    if math.abs(value - math.floor(value + 0.5)) < 0.000001 then
        return string.format("%d%%", math.floor(value + 0.5))
    end
    if math.abs(value) < 1 then return string.format("%.2f%%", value) end
    return string.format("%.1f%%", value)
end

local function delta_percent(delta, P)
    delta = tonumber(delta) or 0
    if math.abs(delta) < 0.000001 then return "" end
    local sign = delta > 0 and "+" or ""
    local color = delta > 0 and P.mint or P.rose
    return color .. sign .. format_percent(delta)
end

function S:start_skills()
    if self.skill_timer then pcall(killTimer, self.skill_timer) end
    self.skill_capture = {skills={}, order={}, abilities={}, ability_order={}}
    self.skill_timer = nil
end

function S:touch_skill_timer()
    if self.skill_timer then pcall(killTimer, self.skill_timer) end
    self.skill_timer = tempTimer(self.capture_delay, function()
        S.skill_timer = nil
        S:finish_skills()
    end)
end

function S:add_skill(name, level, value)
    if not self.skill_capture then return end
    name, level, value = trim(name), trim(level), tonumber(value)
    if name == "" or level == "" or not value then return end
    local key = normalize(name)
    if not self.skill_capture.skills[key] then self.skill_capture.order[#self.skill_capture.order + 1] = key end
    self.skill_capture.skills[key] = {name=name, level=level, value=value}
end

function S:add_ability(name, level, value, maximum, kind)
    if not self.skill_capture then return end
    name, level = trim(name), trim(level)
    value, maximum = tonumber(value), tonumber(maximum)
    if name == "" or level == "" or not value or not maximum or maximum <= 0 then return end
    local key = normalize(name)
    if not self.skill_capture.abilities[key] then self.skill_capture.ability_order[#self.skill_capture.ability_order + 1] = key end
    self.skill_capture.abilities[key] = {
        name=name, level=level, value=value, maximum=maximum,
        percent=(value / maximum) * 100, kind=kind,
    }
end

function S:parse_remaining_skill_line(line)
    if not self.skill_capture then return false end
    local name, value, maximum = trim(line):match("^(.-):%s*(%d+)/(%d+)%s*$")
    if not name or tonumber(maximum) <= 0 then return false end
    self:add_ability(name, "Postep", value, maximum, "remaining")
    return true
end

-- The server may add a "Razem" column between Premia and Cwiczenia.
-- Remember the header so one unsigned trailing number is assigned to the
-- correct column (old: Premia; new: Razem).
function S:parse_practice_table_header(line)
    if not self.skill_capture then return false end
    local header = trim(line):gsub("%s+", " ")
    if header == "Umiejetnosc Praktyka Teoria Premia Cwiczenia" then
        self.skill_capture.has_total_column = false
    elseif header == "Umiejetnosc Praktyka Teoria Premia Razem Cwiczenia" then
        self.skill_capture.has_total_column = true
    else
        return false
    end
    return true
end

function S:parse_practice_table_line(line)
    if not self.skill_capture then return false end
    local name, practice, capped, theory, rest = trim(line):match("^(.-)%s+(%d+)(%^?)%s+(%d+)%s*(.*)$")
    if not name or trim(name) == "" then return false end
    rest = trim(rest)

    -- Parse the optional exercise fraction from the right, then consume up
    -- to two numeric columns (Premia and Razem). Reject unknown trailing
    -- data before touching the current snapshot.
    local bonus, total, exercises, required
    local prefix, done, needed = rest:match("^(.-)%s*(%d+)/(%d+)$")
    if done then
        if tonumber(needed) <= 0 then return false end
        exercises, required, rest = tonumber(done), tonumber(needed), trim(prefix)
    end
    local values = {}
    for token in rest:gmatch("%S+") do
        if not token:match("^[+-]?%d+$") then return false end
        values[#values+1] = token
        if #values > 2 then return false end
    end
    if #values == 2 then
        bonus, total = tonumber(values[1]), tonumber(values[2])
        if total < 0 then return false end
    elseif #values == 1 then
        if values[1]:match("^[+-]") or not self.skill_capture.has_total_column then
            bonus = tonumber(values[1])
        else
            total = tonumber(values[1])
        end
    end

    self:add_skill(name, "Poziom: " .. practice, practice)
    local skill = self.skill_capture.skills[normalize(name)]
    skill.numeric = true
    skill.capped = capped == "^"
    skill.theory = tonumber(theory)
    skill.theory_level = "Teoria: " .. theory
    skill.bonus = bonus
    skill.total = total
    skill.exercises = exercises
    skill.required = required
    return true
end

function S:parse_trainable_skill_line(line)
    if not self.skill_capture then return false end
    local name = trim(line):match("^(.-)%s+%-%-%s+%-%-%s+%(do wytrenowania%)%s*$")
    name = trim(name)
    if name == "" then return false end
    local key = normalize(name)
    if not self.skill_capture.skills[key] then self.skill_capture.order[#self.skill_capture.order + 1] = key end
    self.skill_capture.skills[key] = {
        name=name, level="Do wytrenowania", value=0, numeric=true, untrained=true,
    }
    return true
end

function S:parse_ability_line(line)
    if not self.skill_capture then return false end
    line = trim(line)
    local name, level, value, maximum = line:match("^(.-):%s+(.+)%s+%[(%d+)/(%d+)%]%s*$")
    if not name then return false end
    self:add_ability(name, level, value, maximum)
    return true
end

function S:parse_skill_line(line)
    if not self.skill_capture then return false end
    line = trim(line)

    -- Parse complete numeric rows before committing either column.
    if line:match("^[^:]+:%s*%d+") then
        local pending, rest = {}, line
        while rest ~= "" do
            local name, value, capped, tail = rest:match("^([^:]+):%s*(%d+)(%^?)(.*)$")
            if not name or trim(name) == "" then return false end
            local skill = {name=trim(name), value=tonumber(value), numeric=true, capped=capped == "^"}
            tail = trim(tail)
            if tail:sub(1, 1) == "(" then
                local detail, remaining = tail:match("^%(([^()]*)%)%s*(.*)$")
                if not detail then return false end
                local base, modifier = detail:match("^%s*(%d+)%s+([+-]%d+)%s*$")
                if base then
                    base, modifier = tonumber(base), tonumber(modifier)
                    if base + modifier ~= skill.value then return false end
                    skill.total, skill.value, skill.bonus = skill.value, base, modifier
                else
                local recognized = 0
                for part in detail:gmatch("[^;]+") do
                    part = trim(part)
                    local theory = part:match("^teoria%s+(%d+)$")
                    local bonus = part:match("^premia%s+([+-]%d+)$") or part:match("^([+-]%d+)$")
                    local exercises, required = part:match("^cwiczenia%s+(%d+)/(%d+)$")
                    if theory then
                        skill.theory = tonumber(theory)
                        skill.theory_level = "Teoria: " .. theory
                    elseif bonus then
                        skill.bonus = tonumber(bonus)
                    elseif exercises then
                        if tonumber(required) <= 0 then return false end
                        skill.exercises, skill.required = tonumber(exercises), tonumber(required)
                    else
                        return false
                    end
                    recognized = recognized + 1
                end
                if recognized == 0 then return false end
                end
                tail = remaining
            end
            pending[#pending+1] = skill
            if #pending > 2 then return false end
            rest = trim(tail)
        end
        for _, skill in ipairs(pending) do
            self:add_skill(skill.name, "Poziom: " .. skill.value, skill.value)
            local saved = self.skill_capture.skills[normalize(skill.name)]
            for key, value in pairs(skill) do saved[key] = value end
        end
        return true
    end

    local name, practice, theory, value, limit, exercises, required = line:match(
        "^(.-):%s+(.+)%s+%(teoria:%s*(.-)%)%s+%[(%d+)%s+z%s+(%d+);%s*cwiczenia%s+(%d+)/(%d+)%]%s*$"
    )
    if name then
        if tonumber(required) <= 0 then return false end
        self:add_skill(name, practice, value)
        local skill = self.skill_capture.skills[normalize(name)]
        skill.theory, skill.theory_level = tonumber(limit), theory
        skill.exercises, skill.required = tonumber(exercises), tonumber(required)
        return true
    end

    local name1, level1, value1, name2, level2, value2 = line:match(
        "^(.-):%s+(%S+)%s+%[(%d+)%]%s+(.-):%s+(%S+)%s+%[(%d+)%]%s*$"
    )
    if name1 then
        self:add_skill(name1, level1, value1)
        self:add_skill(name2, level2, value2)
        return true
    end

    local name, level, value = line:match("^(.-):%s+(.+)%s+%[(%d+)%]%s*$")
    if name then
        self:add_skill(name, level, value)
        return true
    end
    return false
end

-- Accumulate the footnote independent of server line wrapping.
-- Only indented, nonempty continuation lines are eligible; a section
-- heading or a normal skill row ends an incomplete note without gagging it.
function S:parse_cap_note(line)
    local capture = self.skill_capture
    if not capture then return false end
    local raw = line
    line = trim(line)
    if line:match("^%^%s+ograniczone obecnym maksimum") then
        capture.cap_note = line
    elseif capture.cap_note then
        if line == "" or not raw:match("^%s") or
            line:match("^[^:]+:%s*%d") or line:match("^[^:]+:$") and not line:match("prawo:$") then
            capture.cap_note = nil
            return false
        end
        capture.cap_note = capture.cap_note .. " " .. line
    else
        return false
    end
    local body = capture.cap_note:match("prawo:%s*(.-)%.%s*$")
    if body then
        local pending = {}
        for entry in body:gmatch("[^,]+") do
            local name, saved = trim(entry):match("^(.-)%s+(%d+)$")
            local skill = name and capture.skills[normalize(name)]
            if not skill or tonumber(saved) < skill.value then
                capture.cap_note = nil
                return false
            end
            pending[#pending+1] = {skill=skill, saved=tonumber(saved)}
        end
        for _, entry in ipairs(pending) do
            entry.skill.capped = true
            entry.skill.saved_value = entry.saved
        end
        capture.cap_note = nil
    end
    return true
end

local function skill_delta(skill, previous)
    if not previous or skill.untrained or previous.untrained then return 0 end
    if (skill.capped and not skill.saved_value) or
        (previous.capped and not previous.saved_value) then return 0 end
    return (skill.saved_value or skill.value) - (previous.saved_value or previous.value)
end

function S:print_skill(skill, previous, has_total_column)
    local P = colors()
    local delta = math.max(0, skill_delta(skill, previous))
    do
        hecho(P.text .. pad(skill.name, self.name_width or NAME_WIDTH))
        local function cell(text, hint, color)
            if type(hechoLink) == "function" then
                hechoLink(color .. text, "", hint, true)
            else
                hecho(color .. text)
            end
        end
        local value = skill.untrained and "--"
            or ((skill.theory or skill.numeric) and tostring(skill.value) or format_percent(skill.value))
        local color, percent = skill.untrained and P.text_muted or self:skill_color(skill)
        local hint = skill.level
        if skill.bonus then hint = hint .. string.format("; premia %+d (wedlug gry)", skill.bonus) end
        if skill.theory then
            hint = hint .. (percent and ("; praktyka / teoria: " .. format_percent(percent))
                or "; brak dodatniej wartosci teorii")
        end
        if skill.capped then
            local suffix = skill.saved_value and ("/" .. skill.saved_value) or "^"
            hint = hint .. "; ograniczone przez specjalizacje lub fach"
            if skill.saved_value then hint = hint .. "; zapisane wyszkolenie: " .. skill.saved_value end
            cell(string.rep(" ", math.max(0, 10 - #value - #suffix)) .. value, hint, color)
            cell(suffix, hint, P.peach)
        else
            cell(string.format("%10s", value), hint, color)
        end
        cell(string.format("%8s", skill.theory or "--"), skill.theory_level or "Nie dotyczy", P.blue)
        local exercises, exercise_hint, exercise_color = "--", "Brak danych o cwiczeniach", P.text_muted
        if skill.exercises ~= nil and skill.required and skill.required > 0 then
            local progress = skill.exercises / skill.required * 100
            exercises = format_percent(progress)
            exercise_hint = string.format("Cwiczenia: %d/%d (%.2f%%)", skill.exercises, skill.required, progress)
            exercise_color = value_color(progress, P)
        end
        local bonus = skill.bonus and string.format("%+d", skill.bonus) or "--"
        local total = skill.total and tostring(skill.total) or "--"
        hecho(P.lavender .. string.format("%8s", bonus)
            .. (has_total_column and (P.mint .. string.format("%8s", total)) or ""))
        cell(string.format("%12s", exercises), exercise_hint, exercise_color)
        hecho((skill.untrained and (P.yellow .. "  do wytrenowania") or "")
            .. "  " .. delta_text(delta, (skill.theory or skill.numeric) and "" or "%", P))
        return
    end
end

function S:print_ability(ability, previous)
    local P = colors()
    local delta = previous and (ability.percent - previous.percent) or 0
    local status = ability.value >= ability.maximum and "LEKCJA" or ""
    hecho(P.text .. pad(ability.name, NAME_WIDTH)
        .. P.text_muted .. pad(ability.level, LEVEL_WIDTH)
        .. P.blue .. string.format("%12s", tostring(ability.value) .. "/" .. tostring(ability.maximum))
        .. value_color(ability.percent, P) .. string.format("%10s", format_percent(ability.percent))
        .. P.yellow .. string.format("%10s", status)
        .. "  " .. delta_percent(delta, P))
end

function S:print_remaining_skill(ability, previous)
    local P = colors()
    local delta = previous and (ability.percent - previous.percent) or 0
    local status = ability.value >= ability.maximum and "LEKCJA" or ""
    hecho(P.text .. pad(ability.name, NAME_WIDTH)
        .. P.blue .. string.format("%12s", tostring(ability.value) .. "/" .. tostring(ability.maximum))
        .. value_color(ability.percent, P) .. string.format("%10s", format_percent(ability.percent))
        .. P.yellow .. string.format("%10s", status)
        .. "  " .. delta_percent(delta, P))
end

function S:show_session_gains()
    local gains = {}
    for name, amount in pairs(self.session_gains) do gains[#gains + 1] = {name=name, amount=amount} end
    if #gains == 0 then return end
    table.sort(gains, function(a,b) return a.name < b.name end)

    local P = colors()
    hecho("\n" .. P.lavender .. "PRZYROSTY - SESJA"
        .. "\n" .. P.separator .. "-------------------------------------------------------\n\n")
    for _, gain in ipairs(gains) do
        hecho(P.text .. pad(gain.name, 30) .. P.mint .. tostring(gain.amount) .. "\n")
    end
end

function S:record_snapshot_gains(capture)
    for key, skill in pairs(capture.skills or {}) do
        local previous = self.previous_skills[key]
        local delta = skill_delta(skill, previous)
        if delta > 0 then
            self.session_gains[skill.name] = (self.session_gains[skill.name] or 0) + delta
        end
    end
    for key, ability in pairs(capture.abilities or {}) do
        local previous = self.previous_abilities[key]
        local delta = previous and (tonumber(ability.value) or 0) - (tonumber(previous.value) or 0) or 0
        if delta > 0 then
            self.session_gains[ability.name] = (self.session_gains[ability.name] or 0) + delta
        end
    end
end

function S:finish_skills()
    local capture = self.skill_capture
    if not capture then return end
    self.skill_capture = nil
    if #capture.order == 0 and #capture.ability_order == 0 then return end

    local P = colors()
    if #capture.order > 0 then
        self.name_width = NAME_WIDTH
        for _, key in ipairs(capture.order) do
            local skill = capture.skills[key]
            self.name_width = math.max(self.name_width, U.text_width(skill.name) + 2)
        end
        hecho("\n\n" .. P.lavender .. "UMIEJETNOSCI"
            .. "\n" .. P.separator .. string.rep("-", self.name_width + 38
                + (capture.has_total_column and 8 or 0)) .. "\n")
        local columns = capture.has_total_column
            and string.format("%10s%8s%8s%8s%12s", "praktyka", "teoria", "premia", "razem", "cwiczenia")
            or string.format("%10s%8s%8s%12s", "praktyka", "teoria", "premia", "cwiczenia")
        hecho(P.text_muted .. pad("", self.name_width) .. columns .. "\n")
        for _, key in ipairs(capture.order) do
            self:print_skill(capture.skills[key], self.previous_skills[key], capture.has_total_column)
            hecho("\n")
        end
    end

    local abilities, remaining = {}, {}
    for _, key in ipairs(capture.ability_order) do
        if capture.abilities[key].kind == "remaining" then remaining[#remaining + 1] = key
        else abilities[#abilities + 1] = key end
    end
    if #abilities > 0 then
        hecho("\n" .. P.lavender .. "ZDOLNOSCI"
            .. "\n" .. P.separator .. "--------------------------------------------------------------------------\n")
        hecho(P.text_muted .. pad("", NAME_WIDTH) .. pad("opis", LEVEL_WIDTH)
            .. string.format("%12s%10s%10s", "postep", "procent", "status") .. "\n")
        for _, key in ipairs(abilities) do
            self:print_ability(capture.abilities[key], self.previous_abilities[key])
            hecho("\n")
        end
    end
    if #remaining > 0 then
        hecho("\n" .. P.lavender .. "POZOSTALE UMIEJETNOSCI"
            .. "\n" .. P.separator .. "-------------------------------------------------------\n")
        hecho(P.text_muted .. pad("", NAME_WIDTH) .. string.format("%12s%10s%10s", "postep", "procent", "status") .. "\n")
        for _, key in ipairs(remaining) do
            self:print_remaining_skill(capture.abilities[key], self.previous_abilities[key])
            hecho("\n")
        end
    end

    self:record_snapshot_gains(capture)
    self:show_session_gains()
    hecho("\n")

    self.previous_skills = {}
    for key, skill in pairs(capture.skills) do
        self.previous_skills[key] = {name=skill.name, level=skill.level, value=skill.value, untrained=skill.untrained, capped=skill.capped, saved_value=skill.saved_value}
    end

    self.previous_abilities = {}
    for key, ability in pairs(capture.abilities) do
        self.previous_abilities[key] = {
            name=ability.name, level=ability.level, value=ability.value,
            maximum=ability.maximum, percent=ability.percent,
        }
    end
end

function S:start_jobs()
    if self.job_timer then pcall(killTimer, self.job_timer) end
    self.job_capture = {jobs={}, order={}}
    self.job_timer = nil
end

function S:touch_job_timer()
    if self.job_timer then pcall(killTimer, self.job_timer) end
    self.job_timer = tempTimer(self.capture_delay, function()
        S.job_timer = nil
        S:finish_jobs()
    end)
end

function S:add_job(name, level, percent)
    if not self.job_capture then return end
    name, level, percent = trim(name), trim(level), tonumber(percent)
    if name == "" or level == "" or not percent then return end
    local key = normalize(name)
    if not self.job_capture.jobs[key] then self.job_capture.order[#self.job_capture.order + 1] = key end
    self.job_capture.jobs[key] = {name=name, level=level, value=percent}
end

function S:parse_job_line(line)
    if not self.job_capture then return false end
    line = trim(line)
    local name, level, percent = line:match("^(.-):%s+(.+)%s+%[(%d+)%%%]%.%s*$")
    if not name then return false end
    self:add_job(name, level, percent)
    return true
end

function S:print_job(job, previous)
    local P = colors()
    local delta = previous and (job.value - previous.value) or 0
    hecho(P.text .. pad(job.name, 20)
        .. P.text_muted .. pad(job.level, 18)
        .. value_color(job.value, P) .. string.format("%3d%%", job.value)
        .. "  " .. delta_text(delta, "%", P))
end

function S:finish_jobs()
    local capture = self.job_capture
    if not capture then return end
    self.job_capture = nil
    if #capture.order == 0 then return end

    local P = colors()
    hecho("\n\n" .. P.lavender .. "STAZ W ZAWODACH"
        .. "\n" .. P.separator .. "-------------------------------------------------------\n\n")
    for _, key in ipairs(capture.order) do
        self:print_job(capture.jobs[key], self.previous_jobs[key])
        hecho("\n")
    end
    hecho("\n")

    self.previous_jobs = {}
    for key, job in pairs(capture.jobs) do
        self.previous_jobs[key] = {name=job.name, level=job.level, value=job.value}
    end
end

function S:parse_magic_growth(line)
    line = trim(line)
    local school, value = line:match("^Czujesz, ze twoja bieglosc (.-) wzrasta do (%d+)%.%s*$")
    if not school then return nil end
    school = trim(school)
    if school == "" then return nil end
    return school, tonumber(value)
end

function S:highlight_growth(phrase)
    phrase = trim(phrase)
    if phrase == "" or type(selectString) ~= "function" then return false end
    local found = selectString(phrase, 1)
    if not found or found < 0 then return false end
    local r, g, b = U.hex_to_rgb(colors().mint)
    if r and type(setFgColor) == "function" then pcall(setFgColor, r, g, b) end
    if type(setBold) == "function" then pcall(setBold, true) end
    if type(setUnderline) == "function" then pcall(setUnderline, true) end
    if type(resetFormat) == "function" then pcall(resetFormat) end
    return true
end

function S:install()
    U.clear_triggers(self)
    U.clear_aliases(self)

    self.alias_ids[#self.alias_ids + 1] = tempAlias([[^(?:um|umiejetnosci)$]], function()
        S:start_skills()
        send(matches[1], false)
    end)

    self.alias_ids[#self.alias_ids + 1] = tempAlias([[^staz$]], function()
        S:start_jobs()
        send("staz", false)
    end)

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?:\s+.+\(teoria:.*\)\s+\[\d+\s+z\s+\d+;\s*cwiczenia\s+\d+/\d+\]\s*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_skill_line(getCurrentLine()) then
                gag_line()
                S:touch_skill_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*[^:]+:\s*\d+.*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_skill_line(getCurrentLine()) then
                gag_line()
                S:touch_skill_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*(?:Umiejetnosci z teoria i praktyka:|Pozostale umiejetnosci:|Umiejetnosc\s+Praktyka\s+Teoria\s+Premia\s+(?:Razem\s+)?Cwiczenia)\s*$]],
        function()
            if not S.skill_capture then return end
            local current = getCurrentLine()
            if current:match("^%s*Umiejetnosc%s+") then
                if not S:parse_practice_table_header(current) then return end
            end
            gag_line()
            S:touch_skill_timer()
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?\s+\d+\^?\s+\d+(?:\s+[+-]?\d+){0,2}(?:\s+\d+/\d+)?\s*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_practice_table_line(getCurrentLine()) then gag_line(); S:touch_skill_timer() end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^(?:\s*\^\s+ograniczone obecnym maksimum.*|\s+\S.*|\s*)$]],
        function()
            if not S.skill_capture then return end
            if S:parse_cap_note(getCurrentLine()) then gag_line(); S:touch_skill_timer() end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?\s+--\s+--\s+\(do wytrenowania\)\s*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_trainable_skill_line(getCurrentLine()) then gag_line(); S:touch_skill_timer() end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?:\s*\d+/\d+\s*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_remaining_skill_line(getCurrentLine()) then gag_line(); S:touch_skill_timer() end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*(?:Zdolnosci:|Znasz nastepujace zdolnosci:)\s*$]],
        function()
            if S.skill_capture then
                gag_line()
                S:touch_skill_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?:\s+.+\[\d+/\d+\]\s*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_ability_line(getCurrentLine()) then
                gag_line()
                S:touch_skill_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?:\s+.+\[\d+\].*$]],
        function()
            if not S.skill_capture then return end
            if S:parse_skill_line(getCurrentLine()) then
                gag_line()
                S:touch_skill_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*Staz w zawodach:\s*$]],
        function()
            if S.job_capture then gag_line() end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^\s*.+?:\s+.+\[\d+%\]\.\s*$]],
        function()
            if not S.job_capture then return end
            if S:parse_job_line(getCurrentLine()) then
                gag_line()
                S:touch_job_timer()
            end
        end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^Czujesz, ze twoja bieglosc w (.+?) wzrosla\.\s*$]],
        function() S:highlight_growth(matches[2]) end
    )

    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^Czujesz, ze twoja bieglosc (.+?) wzrasta do (\d+)\.\s*$]],
        function()
            local school = S:parse_magic_growth(getCurrentLine())
            if school then S:highlight_growth(school) end
        end
    )


    self.trigger_ids[#self.trigger_ids + 1] = tempRegexTrigger(
        [[^Czujesz, ze twoja technika sie poprawila\.\s*$]],
        function() S:highlight_growth("technika") end
    )
end

S:install()
return S
