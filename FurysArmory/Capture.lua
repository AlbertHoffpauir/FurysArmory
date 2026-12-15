-- Fury's Armory: reading what you have on now (a "snapshot") and comparing two snapshots.
--   A snapshot holds: curse, mundus, every skill you bought (line, skill, rank or morph), both
--   bars, attribute points, worn gear (by the item's own id, with its link) and the champion bar.
local A = FurysArmory

-- 2026.12.15.20 (Albert: "is there support for the 3rd werewolf skill bar?"): the werewolf bar is
-- saved when it has skills on it, and loaded only while you have the Werewolf skill line.
A.BARS = { HOTBAR_CATEGORY_PRIMARY, HOTBAR_CATEGORY_BACKUP, HOTBAR_CATEGORY_WEREWOLF }
A.BAR_NAMES = { [HOTBAR_CATEGORY_PRIMARY] = "Front bar", [HOTBAR_CATEGORY_BACKUP] = "Back bar", [HOTBAR_CATEGORY_WEREWOLF] = "Werewolf bar" }

-- The game only saves werewolf bar changes while the Werewolf skill line is yours.
function A.WerewolfOn()
    local line = SKILLS_DATA_MANAGER:GetWerewolfSkillLineData()
    return line and line:IsAvailable() or false
end

-- Can this bar be read or changed now?
function A.BarUsable(cat)
    return cat ~= HOTBAR_CATEGORY_WEREWOLF or A.WerewolfOn()
end

-- Has a saved werewolf bar any skill on it? The ultimate slot doesn't count: the game puts
-- Werewolf Transformation there by itself (2026.12.15.22).
function A.BarHasAny(bar)
    local ult = A.LAST_SLOT - A.FIRST_SLOT + 1
    for i, e in ipairs(bar or {}) do
        local isUlt = (e.s or (A.FIRST_SLOT + i - 1)) == A.LAST_SLOT or (not e.s and i == ult)
        if not isUlt and (e.l or (e.id and e.id ~= 0) or e.keep) then return true end
    end
    return false
end
A.FIRST_SLOT = ACTION_BAR_FIRST_NORMAL_SLOT_INDEX + 1
A.LAST_SLOT = ACTION_BAR_ULTIMATE_SLOT_INDEX + 1
A.ATTRS = { ATTRIBUTE_HEALTH, ATTRIBUTE_MAGICKA, ATTRIBUTE_STAMINA }
-- weapons first, so a two-handed weapon goes on before the off-hand slot is looked at
A.GEAR = {
    EQUIP_SLOT_MAIN_HAND, EQUIP_SLOT_OFF_HAND, EQUIP_SLOT_BACKUP_MAIN, EQUIP_SLOT_BACKUP_OFF,
    EQUIP_SLOT_HEAD, EQUIP_SLOT_SHOULDERS, EQUIP_SLOT_CHEST, EQUIP_SLOT_HAND, EQUIP_SLOT_WAIST,
    EQUIP_SLOT_LEGS, EQUIP_SLOT_FEET, EQUIP_SLOT_NECK, EQUIP_SLOT_RING1, EQUIP_SLOT_RING2,
}

local function Clean(text) return zo_strformat("<<1>>", text or "") end

local STONES = {
    MUNDUS_STONE_APPRENTICE, MUNDUS_STONE_ATRONACH, MUNDUS_STONE_LADY, MUNDUS_STONE_LORD, MUNDUS_STONE_LOVER,
    MUNDUS_STONE_MAGE, MUNDUS_STONE_RITUAL, MUNDUS_STONE_SERPENT, MUNDUS_STONE_SHADOW, MUNDUS_STONE_STEED,
    MUNDUS_STONE_THIEF, MUNDUS_STONE_TOWER, MUNDUS_STONE_WARRIOR,
}

-- The game's name of a mundus stone ("The Thief"), the same words the armory uses.
function A.StoneName(stone) return Clean(GetString("SI_MUNDUSSTONE", stone)) end

-- The mundus stones you have on now (one, or two with the Twice-Born Star), by the stone's name, so
-- they compare with what the armory lists. A boon whose stone isn't found keeps its own name.
function A.LiveMundus()
    local names = {}
    for _, index in ipairs({ GetUnitActiveMundusStoneBuffIndices("player") }) do
        local name = GetUnitBuffInfo("player", index)
        if name and name ~= "" then
            name = Clean(name)
            local low = zo_strlower(name)
            for _, stone in ipairs(STONES) do
                local stoneName = A.StoneName(stone)
                if stoneName ~= "" and zo_plainstrfind(low, zo_strlower(stoneName)) then name = stoneName break end
            end
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names
end

function A.SkillData(lineId, index)
    local line = SKILLS_DATA_MANAGER:GetSkillLineDataById(lineId)
    return line and line:GetSkillDataByIndex(index) or nil
end

local function SkillName(skillData)
    local progression = skillData:GetCurrentProgressionData()
    return progression and Clean(progression:GetName()) or "?"
end

function A.Capture()
    local s = { at = os.time(), curse = GetPlayerCurseType(), mundus = A.LiveMundus(),
                skills = {}, lines = {}, bars = {}, attr = {}, gear = {}, cp = {} }
    for _, typeData in SKILLS_DATA_MANAGER:SkillTypeIterator() do
        for _, line in typeData:SkillLineIterator() do
            if line:IsAvailable() then
                local lineId = line:GetId()
                if line:IsClassSkillLine() and line:IsActive() then s.lines[#s.lines + 1] = lineId end
                for _, skill in line:SkillIterator() do
                    if skill:IsPurchased() then
                        s.skills[#s.skills + 1] = {
                            l = lineId, i = skill:GetSkillIndex(),
                            k = skill:GetCurrentSkillProgressionKey() or 0,   -- scribed skills have no key
                            p = skill:IsPassive() or nil,
                            n = SkillName(skill),
                        }
                    end
                end
            end
        end
    end
    table.sort(s.lines)
    for _, cat in ipairs(A.BARS) do
        if A.BarUsable(cat) then
            local hotbar = ACTION_BAR_ASSIGNMENT_MANAGER:GetHotbar(cat)
            local bar = {}
            for slot = A.FIRST_SLOT, A.LAST_SLOT do
                local skill = hotbar:GetSlotData(slot):GetPlayerSkillData()
                if skill then
                    bar[#bar + 1] = { s = slot, l = skill:GetSkillLineData():GetId(), i = skill:GetSkillIndex(), n = SkillName(skill) }
                else
                    bar[#bar + 1] = { s = slot }
                end
            end
            if cat ~= HOTBAR_CATEGORY_WEREWOLF or A.BarHasAny(bar) then s.bars[cat] = bar end
        end
    end
    for i, attr in ipairs(A.ATTRS) do s.attr[i] = GetAttributeSpentPoints(attr) end
    for _, slot in ipairs(A.GEAR) do
        local link = GetItemLink(BAG_WORN, slot)
        if link ~= "" then
            s.gear[#s.gear + 1] = { e = slot, u = Id64ToString(GetItemUniqueId(BAG_WORN, slot)), link = link }
        end
    end
    local first, last = GetAssignableChampionBarStartAndEndSlots()
    for slot = first, last do
        s.cp[#s.cp + 1] = { s = slot, id = GetSlotBoundId(slot, HOTBAR_CATEGORY_CHAMPION) or 0 }
    end
    -- 2026.12.15.27 (Albert: P4 "I thought that was a given"): every champion point spent, star by
    -- star, so a load can buy them again from unspent points (free) after the base is loaded
    s.cpSpent = {}
    if IsChampionSystemUnlocked() then
        for d = 1, GetNumChampionDisciplines() do
            for k = 1, GetNumChampionDisciplineSkills(d) do
                local id = GetChampionSkillId(d, k)
                local p = GetNumPointsSpentOnChampionSkill(id)
                if p > 0 then s.cpSpent[#s.cpSpent + 1] = { id = id, p = p } end
            end
        end
    end
    return s
end

------------------------------------------------------------------------------
-- Comparing
------------------------------------------------------------------------------
function A.SkillsKey(s)
    local parts = {}
    for _, e in ipairs(s.skills or {}) do parts[#parts + 1] = e.l .. ":" .. e.i .. ":" .. tostring(e.k or 0) end
    table.sort(parts)
    return table.concat(parts, ",")
end

function A.BarsKey(s)
    local parts = {}
    for _, cat in ipairs(A.BARS) do
        for _, e in ipairs((s.bars or {})[cat] or {}) do
            if not e.keep then parts[#parts + 1] = cat .. ":" .. e.s .. ":" .. (e.l and (e.l .. "." .. e.i) or "-") end
        end
    end
    return table.concat(parts, ",")
end

function A.AttrKey(s) return table.concat(s.attr or {}, ",") end

function A.GearKey(s)
    local parts = {}
    for _, g in ipairs(s.gear or {}) do parts[#parts + 1] = g.e .. ":" .. g.u end
    table.sort(parts)
    return table.concat(parts, ",")
end

-- Has every star the variation spent points on at least that many now? (Points you have on
-- top don't count against it: removing points costs gold, so a load never does.)
function A.CpSpentOk(target)
    for _, e in ipairs(target.cpSpent or {}) do
        if GetNumPointsSpentOnChampionSkill(e.id) < e.p then return false end
    end
    return true
end

local function CpSpentKey(s)
    local parts = {}
    for _, e in ipairs(s.cpSpent or {}) do parts[#parts + 1] = e.id .. ":" .. e.p end
    table.sort(parts)
    return table.concat(parts, ",")
end

function A.CpKey(s)
    local parts = {}
    for _, c in ipairs(s.cp or {}) do parts[#parts + 1] = c.s .. ":" .. c.id end
    return table.concat(parts, ",")
end

-- A variation made from an armory build (partial) only knows the skills on its bars: those must be
-- bought with the same morph; everything else you have bought doesn't count.
local function HasBarSkills(partial, full)
    local have = {}
    for _, e in ipairs(full.skills or {}) do have[e.l .. ":" .. e.i] = e.k or 0 end
    for _, e in ipairs(partial.skills or {}) do
        if have[e.l .. ":" .. e.i] ~= (e.k or 0) then return false end
    end
    return true
end
A.HasBarSkills = HasBarSkills

-- Does what you have on (live) match a saved variation (target), part by part? Slots the
-- variation leaves as they are (keep) and gear slots it has nothing in don't count.
-- 2026.12.15.19 (Albert: "if they prepurchase skills ... it should be super fast"): you have all a
-- variation needs when every skill it uses is bought with the same morph and every passive is at
-- its rank or higher. Extra skills you bought since don't count against it, so no respec for them.
function A.HasAllSkills(target, live)
    local have = {}
    for _, e in ipairs(live.skills or {}) do have[e.l .. ":" .. e.i] = e end
    for _, e in ipairs(target.skills or {}) do
        local h = have[e.l .. ":" .. e.i]
        if not h then return false end
        if e.p then
            if (h.k or 0) < (e.k or 0) then return false end
        elseif (h.k or 0) ~= (e.k or 0) then
            return false
        end
    end
    return true
end

-- A skill respec is needed only when the variation uses something you haven't bought.
function A.NeedsRespec(target, live)
    if target.partial then return not HasBarSkills(target, live) end
    return not A.HasAllSkills(target, live)
end

function A.SkillsMatch(target, live)
    if target.partial then return HasBarSkills(target, live) end
    if live.partial then return HasBarSkills(live, target) end
    return A.HasAllSkills(target, live)
end

function A.BarsMatch(target, live)
    for _, cat in ipairs(A.BARS) do
        -- a werewolf bar counts only when the variation has one and you can change yours
        local want = A.BarUsable(cat) and (target.bars or {})[cat] or {}
        local have = {}
        for _, e in ipairs((live.bars or {})[cat] or {}) do have[e.s] = e end
        for _, e in ipairs(want) do
            local h = have[e.s]
            -- an empty werewolf slot in a variation means "leave it" (2026.12.15.22)
            local skip = cat == HOTBAR_CATEGORY_WEREWOLF and not e.l
            if not skip and not e.keep and not (h and h.keep) then
                local want = e.l and (e.l .. "." .. e.i) or "-"
                local got = h and h.l and (h.l .. "." .. h.i) or "-"
                if want ~= got then return false end
            end
        end
    end
    return true
end

function A.GearMatch(target, live)
    local worn = {}
    for _, g in ipairs(live.gear or {}) do worn[g.e] = g.u end
    for _, g in ipairs(target.gear or {}) do
        if worn[g.e] ~= g.u then return false end
    end
    return true
end

function A.Same(a, b)
    return A.SkillsMatch(a, b) and A.BarsMatch(a, b) and A.AttrKey(a) == A.AttrKey(b)
       and A.GearMatch(a, b) and A.CpKey(a) == A.CpKey(b)
end

------------------------------------------------------------------------------
-- What changed between a saved variation (old) and what you have on (new), in short lines, for
-- Update (2026.12.15.03, Albert: "as people get skill points/CP/levels they will make small
-- changes to their builds").
------------------------------------------------------------------------------
local function SkillMap(s)
    local m = {}
    for _, e in ipairs(s.skills or {}) do m[e.l .. ":" .. e.i] = e end
    return m
end

function A.Changes(old, new)
    local out = {}
    local function Add(text) out[#out + 1] = text end
    if not A.SameBase(old, new) then Add("Base: " .. A.BaseText(old) .. " -> " .. A.BaseText(new)) end
    if not old.partial then
        local o, n = SkillMap(old), SkillMap(new)
        local bought, ranked, dropped = {}, {}, {}
        for key, e in pairs(n) do
            local was = o[key]
            if not was then bought[#bought + 1] = e.n or "?"
            elseif (was.k or 0) ~= (e.k or 0) then ranked[#ranked + 1] = e.n or "?" end
        end
        for key, e in pairs(o) do if not n[key] then dropped[#dropped + 1] = e.n or "?" end end
        for _, list in ipairs({ bought, ranked, dropped }) do table.sort(list) end
        if #bought > 0 then Add("New skills: " .. table.concat(bought, ", ")) end
        if #ranked > 0 then Add("Rank or morph: " .. table.concat(ranked, ", ")) end
        if #dropped > 0 then Add("Skills no longer bought: " .. table.concat(dropped, ", ")) end
    else
        Add("Made from an armory build: it now keeps all your skills and passives too.")
    end
    -- 2026.12.15.24 (Albert: Update said "already matches" with a werewolf bar on): compared both
    -- ways, so a bar the old copy doesn't have yet counts as a change
    local oldWolf, newWolf = (old.bars or {})[HOTBAR_CATEGORY_WEREWOLF], (new.bars or {})[HOTBAR_CATEGORY_WEREWOLF]
    if newWolf and not oldWolf then
        Add("Werewolf bar added")
        if not A.BarsMatch(old, new) then Add("Bars changed") end
    elseif not A.BarsMatch(old, new) or not A.BarsMatch(new, old) then
        Add("Bars changed")
    end
    if A.AttrKey(old) ~= A.AttrKey(new) then
        local names = { "Health", "Magicka", "Stamina" }
        local parts = {}
        for i, n in ipairs(names) do
            local a, b = (old.attr or {})[i] or 0, (new.attr or {})[i] or 0
            if a ~= b then parts[#parts + 1] = zo_strformat("<<1>> <<2>> -> <<3>>", n, a, b) end
        end
        Add("Attributes: " .. table.concat(parts, ", "))
    end
    if A.CpKey(old) ~= A.CpKey(new) then Add("Champion bar changed") end
    if not old.cpSpent and new.cpSpent and #new.cpSpent > 0 then
        Add("Champion points saved star by star (new)")
    elseif CpSpentKey(old) ~= CpSpentKey(new) then
        Add("Champion points changed")
    end
    if not A.GearMatch(old, new) then
        local worn, parts = {}, {}
        for _, g in ipairs(old.gear or {}) do worn[g.e] = g.u end
        for _, g in ipairs(new.gear or {}) do
            if worn[g.e] ~= g.u then parts[#parts + 1] = Clean(GetString("SI_EQUIPSLOT", g.e)) end
        end
        Add("Gear: " .. (#parts > 0 and table.concat(parts, ", ") or "a slot is empty now"))
    end
    return out
end

-- Skills bought or passives ranked up in new that old didn't have: these come from new skill
-- points, so the other variations can take them too.
function A.NewPoints(old, new)
    if old.partial then return {} end
    local o, list = SkillMap(old), {}
    for key, e in pairs(SkillMap(new)) do
        local was = o[key]
        if not was or (e.p and (was.k or 0) < (e.k or 0)) then list[#list + 1] = e end
    end
    return list
end

------------------------------------------------------------------------------
-- Words
------------------------------------------------------------------------------
function A.CurseName(curse)
    if curse == CURSE_TYPE_VAMPIRE then return "Vampire" end
    if curse == CURSE_TYPE_WEREWOLF then return "Werewolf" end
    return "Clean"
end

function A.MundusText(list)
    if not list or #list == 0 then return "no mundus" end
    return table.concat(list, " + ")
end

-- "Vampire, Boon: The Thief": the base a snapshot was saved on.
function A.BaseText(s)
    return A.CurseName(s.curse) .. ", " .. A.MundusText(s.mundus)
end

function A.SameBase(a, b)
    return a.curse == b.curse and A.MundusText(a.mundus) == A.MundusText(b.mundus)
end

local ATTR_NAMES = { "Health", "Magicka", "Stamina" }

-- A plain text summary of a snapshot, for the window's side panel.
function A.Describe(s)
    local lines = { "Base: " .. A.BaseText(s), "" }
    for _, cat in ipairs(A.BARS) do
        local bar = (s.bars or {})[cat]
        if cat ~= HOTBAR_CATEGORY_WEREWOLF or A.BarHasAny(bar) then
            lines[#lines + 1] = A.BAR_NAMES[cat] .. ":"
            for _, e in ipairs(bar or {}) do lines[#lines + 1] = "   " .. (e.n or "(empty)") end
        end
    end
    lines[#lines + 1] = ""
    local attr = {}
    for i, n in ipairs(ATTR_NAMES) do attr[i] = n .. " " .. ((s.attr or {})[i] or 0) end
    lines[#lines + 1] = "Attributes: " .. table.concat(attr, ", ")
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Champion bar:"
    for _, c in ipairs(s.cp or {}) do
        lines[#lines + 1] = "   " .. (c.id ~= 0 and Clean(GetChampionSkillName(c.id)) or "(empty)")
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Gear:"
    for _, g in ipairs(s.gear or {}) do
        lines[#lines + 1] = "   " .. Clean(GetString("SI_EQUIPSLOT", g.e)) .. ": " .. Clean(GetItemLinkName(g.link))
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = zo_strformat("Skills bought: <<1>>", #(s.skills or {}))
    return table.concat(lines, "\n")
end
