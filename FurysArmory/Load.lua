-- Fury's Armory: loading a variation, one step after the other.
--   1. Skills, morphs and both bars. If any bought skill differs, the game's free respec starts
--      (its short cast), the skills are filled in and saved. Bars alone need no respec.
--   2. Attributes, with the game's attribute respec, only when they differ.
--   3. Champion bar: only stars you already own, so it costs nothing.
--   4. Gear from your bag, a few pieces a second.
--   Before anything changes, what you had on is kept as "Before last load" (Undo).
--   At the end one chat line says what was loaded and what could not be.
local A = FurysArmory
local EVENTS = A.name .. "Load"
-- 2026.12.15.19: champion bar first (free, instant), then skills, then gear while the game's respec
-- cooldown runs, then attributes once it is over
local STEPS = { "champion", "skills", "gear", "attributes" }
local job
local RESPEC_GAP_MS = 10000   -- the game's respec cooldown (Albert: "on cooldown, last respec 3 seconds ago")
local COOLDOWN_TRIES = 3     -- 2026.12.15.21: a respec turned down for cooldown is tried again this many times
local DoSkills

local function Clean(text) return zo_strformat("<<1>>", text or "") end
local function Note(text)
    job.notes[#job.notes + 1] = text
    local step = STEPS[job.step] or "skills"
    job.stepNotes[step] = job.stepNotes[step] or {}
    table.insert(job.stepNotes[step], text)
end

-- A wait the checklist shows on the running step (or, without the checklist, the pop-up).
local function Waiting(title, why, ms)
    job.waitText, job.waitUntil = why, GetGameTimeMilliseconds() + ms
    if A.ChecklistShowing and A.ChecklistShowing(job.id) then A.RefreshChecklist(true) else A.WaitShow(title, why, ms) end
end

local function WaitOver()
    if job then job.waitText, job.waitUntil = nil, nil end
    A.WaitHide()
end

-- What the checklist needs to show a running load.
function A.LoadState()
    if not job then return nil end
    return { id = job.id, step = STEPS[job.step], notes = job.stepNotes, waitText = job.waitText, waitUntil = job.waitUntil }
end

local Next

local function Unlisten(event) EVENT_MANAGER:UnregisterForEvent(EVENTS, event) end
local function Listen(event, fn) EVENT_MANAGER:RegisterForEvent(EVENTS, event, fn) end

-- Respec cooldown measuring (alpha): the time since the last respec that went through.
local function SinceLast()
    local last = A.SV().lastRespecMs
    if not last then return "" end
    local secs = zo_round((GetGameTimeMilliseconds() - last) / 1000)
    -- 2026.12.15.21 (Albert: "off by over 1000 seconds"): only respecs this addon saw are timed,
    -- so an old number says nothing; it shows only when it is recent
    if secs < 0 or secs > 120 then return "" end
    return zo_strformat(" (last respec <<1>> seconds ago)", secs)
end

-- The game's own words for a result, or its number when it has none.
local function ResultText(prefix, result)
    local text = GetString(prefix, result)
    if text == nil or text == "" then text = "result " .. tostring(result) end
    return Clean(text)
end
local function RespecFailText(result) return ResultText("SI_RESPECRESULT", result) end

------------------------------------------------------------------------------
-- Step 1: skills, morphs, bars
------------------------------------------------------------------------------
local function AssignBars(target)
    local missing = {}
    for _, cat in ipairs(A.BARS) do
        local hotbar = ACTION_BAR_ASSIGNMENT_MANAGER:GetHotbar(cat)
        local saved = (target.bars or {})[cat]
        -- 2026.12.15.22 (Albert: "now the WW skill bar gets emptied"): a respec takes every skill
        -- off every bar, so a variation with no werewolf bar of its own gets back the one you had
        if not saved and cat == HOTBAR_CATEGORY_WEREWOLF and job and job.before then
            saved = (job.before.bars or {})[cat]
        end
        for _, e in ipairs(A.BarUsable(cat) and saved or {}) do
            if e.keep then
                -- a slot the armory build holds but this addon can't read (left as it is)
            elseif e.l then
                local skill = A.SkillData(e.l, e.i)
                if skill then
                    hotbar:AssignSkillToSlot(e.s, skill)
                else
                    missing[#missing + 1] = e.n or "?"
                end
            elseif cat ~= HOTBAR_CATEGORY_WEREWOLF and not hotbar:GetSlotData(e.s):IsEmpty() then
                -- 2026.12.15.22 (Albert: "now the WW skill bar gets emptied"): werewolf slots
                -- saved empty are left as they are, never emptied
                hotbar:ClearSlot(e.s)
            end
        end
    end
    return missing
end

-- Buys one saved skill entry (rank or morph as saved). True when it is bought as saved.
local function BuyEntry(e)
    local skill = A.SkillData(e.l, e.i)
    if not skill then return false end
    local alloc = skill:GetPointAllocator()
    if not alloc:IsPurchased() then alloc:Purchase() end
    if not alloc:IsPurchased() then return false end
    if skill:IsCraftedAbility() then return true end
    if skill:IsPassive() then
        while alloc:GetSkillProgressionKey() < (e.k or 0) and alloc:IncreaseRank() do end
        return alloc:GetSkillProgressionKey() >= (e.k or 0)
    end
    if (e.k or 0) ~= MORPH_SLOT_BASE and alloc:GetSkillProgressionKey() ~= e.k then return alloc:Morph(e.k) end
    return true
end

-- 2026.12.15.07 (Albert: "A hotbar ability has not been purchased"): the game won't save a bar
-- with a skill on it that isn't bought. Any such slot is emptied and named, so the rest saves.
local function ClearUnbought()
    local names = {}
    for _, cat in ipairs(A.BARS) do
        local hotbar = ACTION_BAR_ASSIGNMENT_MANAGER:GetHotbar(cat)
        for slot = A.FIRST_SLOT, A.BarUsable(cat) and A.LAST_SLOT or 0 do
            local skill = hotbar:GetSlotData(slot):GetPlayerSkillData()
            if skill and not skill:GetPointAllocator():IsPurchased() then
                local data = skill:GetCurrentProgressionData()
                names[#names + 1] = data and Clean(data:GetName()) or "?"
                hotbar:ClearSlot(slot)
            end
        end
    end
    return names
end

local function Apply()
    SKILLS_AND_ACTION_BAR_MANAGER:ApplyChanges()
end

-- 2026.12.15.08 (Albert: Pure Class would not load from a subclassed build): the variation's
-- class skill lines are put back first (the same swap the Skills window offers in a respec), so
-- their skills can be bought. Lines you never trained can't be used and are named.
local function ClassLines()
    local list = {}
    local typeData = SKILLS_DATA_MANAGER:GetSkillTypeData(SKILL_TYPE_CLASS)
    if not typeData then return list end
    for _, line in typeData:SkillLineIterator() do
        if line.IsClassSkillLine and line:IsClassSkillLine() then list[#list + 1] = line end
    end
    return list
end

local function SetClassLines(want)
    if not next(want) then return end
    local missing = {}
    -- out first, so there is room for the lines that come in
    for _, line in ipairs(ClassLines()) do
        if line:IsActive() and not want[line:GetId()] and line.CanDeactivateForRespec and line:CanDeactivateForRespec() then
            line:DeactivateForRespec(true)
        end
    end
    for id in pairs(want) do
        local line = SKILLS_DATA_MANAGER:GetSkillLineDataById(id)
        if line and not line:IsActive() then
            if line.CanActivateForRespec and line:CanActivateForRespec() then
                line:ActivateForRespec(true)
            end
            if not line:IsActive() then missing[#missing + 1] = Clean(line:GetName()) end
        end
    end
    if #missing > 0 then Note("Class skill lines not available (train them first): " .. table.concat(missing, ", ") .. ".") end
end

-- Which class lines a variation needs. A full variation saved them; one made from an armory build
-- only knows its bar skills: the lines those come from, plus your other lines as far as room goes.
local function WantedLines(target)
    local want = {}
    if not target.partial then
        for _, id in ipairs(target.lines or {}) do want[id] = true end
        return want
    end
    local active, count = {}, 0
    for _, line in ipairs(ClassLines()) do
        if line:IsActive() then active[#active + 1] = line:GetId() end
    end
    for _, e in ipairs(target.skills or {}) do
        local line = SKILLS_DATA_MANAGER:GetSkillLineDataById(e.l)
        if line and line.IsClassSkillLine and line:IsClassSkillLine() and not want[e.l] then
            want[e.l], count = true, count + 1
        end
    end
    for _, id in ipairs(active) do
        if count < #active and not want[id] then want[id], count = true, count + 1 end
    end
    return want
end

-- Runs once the game's respec has started: everything is cleared and bought again as saved.
local function FillSkills()
    if not job or job.wait ~= "fill" then return end
    job.wait = "skillResult"
    local target = job.target
    local short = {}
    -- everything is cleared first, so the points are free to buy the saved skills
    SKILL_POINT_ALLOCATION_MANAGER:ClearPointsOnAllSkillLines()
    SetClassLines(WantedLines(target))
    -- the variation's skills first (with their morphs), then everything else you had bought
    -- again, as far as the points go: a variation made from an armory build only knows its bar
    -- skills (2026.12.15.07), and skills you bought ahead stay bought (2026.12.15.19)
    for _, e in ipairs(target.skills or {}) do
        if not BuyEntry(e) then short[#short + 1] = e.n or "?" end
    end
    local live, mine = job.before or A.Capture(), {}
    for _, e in ipairs(target.skills or {}) do mine[e.l .. ":" .. e.i] = true end
    local rest = {}
    for _, e in ipairs(live.skills or {}) do
        local line = SKILLS_DATA_MANAGER:GetSkillLineDataById(e.l)
        if not mine[e.l .. ":" .. e.i] and line and line:IsActive() then rest[#rest + 1] = e end
    end
    table.sort(rest, function(a, b) return (a.p and 0 or 1) < (b.p and 0 or 1) end)   -- passives first
    local lost = {}
    for _, e in ipairs(rest) do
        if not BuyEntry(e) then lost[#lost + 1] = e.n or "?" end
    end
    -- 2026.12.15.33 (Albert): say how to get the points back first, so the 2-line row shows it;
    -- the list follows (whole text on hover).
    if #lost > 0 then
        Note(zo_strformat("Out of skill points: <<1>> you had <<2>> kept. To get your points back, load your base at the armory again (it clears your skills), then load this variation. Not kept: <<3>>.",
            #lost == 1 and "1 skill" or (#lost .. " skills"), #lost == 1 and "wasn't" or "weren't", table.concat(lost, ", ")))
    end
    local barMissing = AssignBars(target)
    for _, n in ipairs(barMissing) do short[#short + 1] = n end
    local emptied = ClearUnbought()
    -- named only if they still can't be bought after the second pass (class mastery passives
    -- can only be bought once the pure class lines are saved)
    job.unbought = short
    job.emptied = emptied

    -- 2026.12.15.07 (Albert: "the addon should do that when respecing"): saved right away, no
    -- Confirm in the Skills window. Only a respec that costs gold asks first, with the price.
    local mode = SKILLS_AND_ACTION_BAR_MANAGER:GetSkillPointAllocationMode()
    local cost = SKILLS_AND_ACTION_BAR_MANAGER:DoPendingChangesIncurCost() and GetSkillRespecCost(mode) or 0
    if cost > 0 then
        job.short = true
        A.Theme.Confirm("Skill respec", zo_strformat("This respec costs <<1>> gold. Pay it?", ZO_CommaDelimitNumber(cost)), "Pay", Apply, function()
            if SCENE_MANAGER:IsShowing("skills") then SCENE_MANAGER:Hide("skills") end
        end)
    else
        Apply()
    end
end

-- 2026.12.15.09 (Albert: "you have to buy the Class mastery points after all the classes have
-- been changed to pure"): after the respec is saved, whatever the variation still lacks is bought
-- the normal way (the Skills window's own purchase, saved at once, no respec), then the bars again.
local function SecondPass()
    if not job then return end
    local failed = {}
    if (job.unbought and #job.unbought > 0) or (job.emptied and #job.emptied > 0) then
        local have = {}
        for _, e in ipairs(A.Capture().skills) do have[e.l .. ":" .. e.i] = e.k or 0 end
        for _, e in ipairs(job.target.skills or {}) do
            local now = have[e.l .. ":" .. e.i]
            if now == nil or now ~= (e.k or 0) then
                if not BuyEntry(e) then failed[#failed + 1] = e.n or "?" end
            end
        end
        local barMissing = AssignBars(job.target)
        for _, n in ipairs(barMissing) do failed[#failed + 1] = n end
        if SKILLS_AND_ACTION_BAR_MANAGER:HasAnyPendingChanges() then Apply() end
        if #failed > 0 then Note("Could not be bought: " .. table.concat(failed, ", ") .. ".") end
    end
    job.unbought, job.emptied = nil, nil
    zo_callLater(Next, 800)
end

local function OnSkillRespecStart()
    Unlisten(EVENT_START_SKILL_RESPEC)
    if not job or job.wait ~= "start" then return end
    job.wait = "fill"
    -- the game sets its respec mode and opens the Skills window first
    zo_callLater(FillSkills, 300)
end

local function OnSkillRespecResult(_, result)
    if not job or (job.wait ~= "start" and job.wait ~= "fill" and job.wait ~= "skillResult") then return end
    Unlisten(EVENT_START_SKILL_RESPEC)
    Unlisten(EVENT_SKILL_RESPEC_RESULT)
    if result == RESPEC_RESULT_SUCCESS then
        A.SV().lastRespecMs = GetGameTimeMilliseconds()
        job.wait = nil
        job.did[#job.did + 1] = "skills"
        zo_callLater(function()
            if SCENE_MANAGER:IsShowing("skills") then SCENE_MANAGER:Hide("skills") end
            zo_callLater(SecondPass, 1000)
        end, 300)
    elseif result == RESPEC_RESULT_ON_COOLDOWN_SKILLS and (job.skillTries or 0) < COOLDOWN_TRIES then
        -- 2026.12.15.21 (Albert: armory load, then this was refused with no countdown): the game's
        -- cooldown wasn't over (an armory load counts as a respec), so wait it out and try again
        job.wait = nil
        job.skillTries = (job.skillTries or 0) + 1
        if SCENE_MANAGER:IsShowing("skills") then SCENE_MANAGER:Hide("skills") end
        Waiting("Please wait", "The game's respec cooldown isn't over yet (loading an armory build counts as a respec). This tries again by itself.", RESPEC_GAP_MS)
        zo_callLater(function()
            if job then
                job.skillWaited = true
                DoSkills()
            end
        end, RESPEC_GAP_MS)
    else
        job.wait = nil
        Note("Skills not changed: " .. RespecFailText(result) .. SinceLast())
        -- the bars still get every skill you have bought (2026.12.15.21)
        AssignBars(job.target)
        local unbought = ClearUnbought()
        if #unbought > 0 then Note("Left off your bars (not bought): " .. table.concat(unbought, ", ")) end
        zo_callLater(Next, 500)
    end
end

-- The Skills window was closed while the filled-in skills waited for Confirm.
local function WatchSkillsScene()
    if A.skillsWatch then return end
    A.skillsWatch = true
    local scene = SCENE_MANAGER:GetScene("skills")
    if not scene then return end
    scene:RegisterCallback("StateChange", function(_, newState)
        if newState == SCENE_HIDDEN and job and job.wait == "skillResult" and job.short then
            job.wait = nil
            Unlisten(EVENT_SKILL_RESPEC_RESULT)
            Note("Skills not changed: the Skills window was closed without Confirm.")
            Next()
        end
    end)
end


-- ms left of the respec cooldown (0 when none)
local function CooldownLeft()
    local last = A.SV().lastRespecMs
    if not last then return 0 end
    local since = GetGameTimeMilliseconds() - last
    if since < 0 then return 0 end   -- the game was restarted since: its clock began again
    return zo_max(0, RESPEC_GAP_MS - since)
end

DoSkills = function()
    local target, live = job.target, A.Capture()
    local needRespec = A.NeedsRespec(target, live)
    if target.partial and needRespec then
        job.notes[#job.notes + 1] = "Made from an armory build: your passives and other skills are bought again after its bar skills."
    end
    if needRespec and not job.skillWaited and CooldownLeft() > 0 then
        -- 2026.12.15.17 (Albert: "you need to put a cooldown check between build swaps")
        job.skillWaited = true
        local wait = CooldownLeft()
        Waiting("Please wait", "Your last build change was a few seconds ago. The game allows one respec every few seconds, so this one starts by itself when the wait is over.", wait)
        zo_callLater(function() if job then DoSkills() end end, wait)
        return
    end
    if needRespec then
        WatchSkillsScene()
        job.wait = "start"
        Listen(EVENT_START_SKILL_RESPEC, OnSkillRespecStart)
        Listen(EVENT_SKILL_RESPEC_RESULT, OnSkillRespecResult)
        StartSkillRespecFromUI()
        -- if the respec never starts (no answer at all), go on without it
        zo_callLater(function()
            if job and job.wait == "start" then
                Unlisten(EVENT_START_SKILL_RESPEC)
                Unlisten(EVENT_SKILL_RESPEC_RESULT)
                job.wait = nil
                Note("Skills not changed: the respec did not start" .. SinceLast() .. ".")
                Next()
            end
        end, 15000)
    elseif not A.BarsMatch(target, live) then
        -- bars alone: the game saves each slot as it changes, no respec
        local missing = AssignBars(target)
        if #missing > 0 then Note("Not on your bars (skill not found): " .. table.concat(missing, ", ")) end
        job.did[#job.did + 1] = "bars"
        zo_callLater(Next, 500)
    else
        Next()
    end
end

------------------------------------------------------------------------------
-- Step 2: attributes
------------------------------------------------------------------------------
local function Deltas(target)
    local d, any = {}, false
    for i, attr in ipairs(A.ATTRS) do
        d[i] = ((target.attr or {})[i] or 0) - GetAttributeSpentPoints(attr)
        if d[i] ~= 0 then any = true end
    end
    return d, any
end

-- 2026.12.15.12 (Albert: "Discard changes" pop-up after loading Healer): when an attribute respec
-- doesn't go through, the Character window stayed in respec mode, so closing it asked to discard.
-- It is put back to normal first, the way the game does it after a respec that worked.
local function EndAttributeRespec()
    if STATS and STATS.SetAttributePointAllocationMode then
        STATS.resetAddedPoints = true
        STATS:SetAttributePointAllocationMode(ATTRIBUTE_POINT_ALLOCATION_MODE_PURCHASE_ONLY)
        if STATS.UpdateSpendablePoints then STATS:UpdateSpendablePoints() end
    end
    if SCENE_MANAGER:IsShowing("stats") then SCENE_MANAGER:Hide("stats") end
end

local DoAttributes

local function OnAttributeRespecStart(_, _, paymentType)
    Unlisten(EVENT_START_ATTRIBUTE_RESPEC)
    if not job or job.wait ~= "attrStart" then return end
    job.wait = "attrResult"
    zo_callLater(function()
        local d = Deltas(job.target)
        local function Send() SendAttributePointAllocationRequest(paymentType, d[1], d[2], d[3]) end
        local cost = GetAttributeRespecGoldCost()
        if paymentType == RESPEC_PAYMENT_TYPE_GOLD and cost > 0 then
            A.Theme.Confirm("Change attributes", zo_strformat("The game asks <<1>> gold to move your attribute points.", ZO_CommaDelimitNumber(cost)),
                "Pay", Send, function()
                    Unlisten(EVENT_ATTRIBUTE_RESPEC_RESULT)
                    job.wait = nil
                    Note("Attributes not changed: you kept your gold.")
                    EndAttributeRespec()
                    Next()
                end)
        else
            Send()
        end
    end, 300)
end

local function OnAttributeRespecResult(_, result)
    if not job or (job.wait ~= "attrStart" and job.wait ~= "attrResult") then return end
    Unlisten(EVENT_START_ATTRIBUTE_RESPEC)
    Unlisten(EVENT_ATTRIBUTE_RESPEC_RESULT)
    job.wait = nil
    if result == RESPEC_RESULT_SUCCESS then
        A.SV().lastRespecMs = GetGameTimeMilliseconds()
        job.did[#job.did + 1] = "attributes"
    elseif (job.attrTries or 0) < (result == RESPEC_RESULT_ON_COOLDOWN_ATTRIBUTES and COOLDOWN_TRIES or 1) then
        -- again after a wait: a cooldown refusal up to three times, anything else once
        job.attrTries = (job.attrTries or 0) + 1
        EndAttributeRespec()
        Waiting("Please wait", "The game turned down the attribute change (" .. RespecFailText(result) .. "). This tries again by itself.", RESPEC_GAP_MS)
        zo_callLater(function() if job then DoAttributes() end end, RESPEC_GAP_MS)
        return
    else
        Note("Attributes not changed: " .. RespecFailText(result) .. SinceLast())
    end
    zo_callLater(function()
        EndAttributeRespec()
        Next()
    end, 300)
end


DoAttributes = function()
    local target = job.target
    local _, any = Deltas(target)
    if not any then Next() return end
    -- 2026.12.15.13: right after the skill respec the game refuses an attribute respec for a few
    -- seconds, so the load waits out the gap first
    local wait = CooldownLeft()
    if wait > 0 and not job.attrWaited then
        job.attrWaited = true
        Waiting("Please wait", "Attributes come next. The game allows one respec every few seconds, so they wait until the skill change has cooled down.", wait)
        zo_callLater(function() if job then DoAttributes() end end, wait)
        return
    end
    local want = 0
    for i = 1, 3 do want = want + ((target.attr or {})[i] or 0) end
    local have = GetAttributeUnspentPoints()
    for _, attr in ipairs(A.ATTRS) do have = have + GetAttributeSpentPoints(attr) end
    if want > have then
        Note(zo_strformat("Attributes not changed: this variation has <<1>> points, you have <<2>>.", want, have))
        Next()
        return
    end
    job.wait = "attrStart"
    Listen(EVENT_START_ATTRIBUTE_RESPEC, OnAttributeRespecStart)
    Listen(EVENT_ATTRIBUTE_RESPEC_RESULT, OnAttributeRespecResult)
    StartAttributeRespecFromUI()
    zo_callLater(function()
        if job and job.wait == "attrStart" then
            Unlisten(EVENT_START_ATTRIBUTE_RESPEC)
            Unlisten(EVENT_ATTRIBUTE_RESPEC_RESULT)
            job.wait = nil
            Note("Attributes not changed: the respec did not start" .. SinceLast() .. ".")
            EndAttributeRespec()
            Next()
        end
    end, 15000)
end

------------------------------------------------------------------------------
-- Step 3: champion bar (stars you own only: swapping them is free)
------------------------------------------------------------------------------
function A.OwnsStar(id)
    return CanChampionSkillTypeBeSlotted(GetChampionSkillType(id))
       and WouldChampionSkillNodeBeUnlocked(id, GetNumPointsSpentOnChampionSkill(id))
end

-- Champion points (2026.12.15.27, Albert's idea): a load spends unspent points on what the
-- variation needs, for free: every point it had spent (saved star by star since this version),
-- then any bar star still locked plus the stars on the path that open it. Points are never taken
-- off (that costs gold); a tree without enough unspent points is left as it is, with a note.
local function UnlockPoints(id)
    for p = 1, GetChampionSkillMaxPoints(id) do
        if WouldChampionSkillNodeBeUnlocked(id, p) then return p end
    end
    return GetChampionSkillMaxPoints(id)
end

local function PointsOn(id, pending) return pending[id] or GetNumPointsSpentOnChampionSkill(id) end
local function OpenWith(id, pending) return WouldChampionSkillNodeBeUnlocked(id, PointsOn(id, pending)) end

-- The stars from an open (or root) star to this one, each brought to the points that open it.
local function OpenPath(id, pending)
    local towardTarget, queue, seen, i = {}, { id }, { [id] = true }, 1
    local start, startIncluded
    while queue[i] do
        local n = queue[i]
        i = i + 1
        if n ~= id and OpenWith(n, pending) then start, startIncluded = n, false break end
        if IsChampionSkillRootNode(n) then start, startIncluded = n, true break end
        for _, link in ipairs({ GetChampionSkillLinkIds(n) }) do
            if not seen[link] then
                seen[link] = true
                towardTarget[link] = n
                queue[#queue + 1] = link
            end
        end
    end
    if not start then return false end
    local n = startIncluded and start or towardTarget[start]
    while n do
        local want = UnlockPoints(n)
        if PointsOn(n, pending) < want then pending[n] = want end
        if n == id then break end
        n = towardTarget[n]
    end
    return true
end

local function DoChampion()
    local target = job.target
    local pending = {}
    if IsChampionSystemUnlocked() then
        for _, e in ipairs(target.cpSpent or {}) do
            if GetNumPointsSpentOnChampionSkill(e.id) < e.p then pending[e.id] = e.p end
        end
        for _, c in ipairs(target.cp or {}) do
            if c.id ~= 0 and CanChampionSkillTypeBeSlotted(GetChampionSkillType(c.id)) and not OpenWith(c.id, pending) then
                OpenPath(c.id, pending)
            end
        end
        -- each tree only as far as its unspent points go
        local byTree = {}
        for id, p in pairs(pending) do
            local tree = A.StarTree(id) or 0
            byTree[tree] = byTree[tree] or { add = 0, ids = {} }
            byTree[tree].add = byTree[tree].add + p - GetNumPointsSpentOnChampionSkill(id)
            table.insert(byTree[tree].ids, id)
        end
        for tree, t in pairs(byTree) do
            local free = GetNumUnspentChampionPoints(tree)
            if t.add > free then
                for _, id in ipairs(t.ids) do pending[id] = nil end
                Note(zo_strformat("<<1>> needs <<2>> unspent champion points, you have <<3>>: load your base at the armory first to get your points back (free), then load this variation again.",
                    zo_strformat("<<1>>", GetChampionDisciplineName(tree)), t.add, free))
            end
        end
    end
    local changes, missing = {}, {}
    for _, c in ipairs(target.cp or {}) do
        local now = GetSlotBoundId(c.s, HOTBAR_CATEGORY_CHAMPION) or 0
        if now ~= c.id then
            if c.id == 0 or (CanChampionSkillTypeBeSlotted(GetChampionSkillType(c.id)) and OpenWith(c.id, pending)) then
                changes[#changes + 1] = c
            else
                missing[#missing + 1] = Clean(GetChampionSkillName(c.id))
                changes[#changes + 1] = { s = c.s, id = 0 }   -- left empty, named below
            end
        end
    end
    if #missing > 0 then Note("Stars missing (slot left empty): " .. table.concat(missing, ", ") .. ".") end
    local bought = next(pending) ~= nil
    if #changes == 0 and not bought then Next() return end
    local function Send(withPoints)
        PrepareChampionPurchaseRequest(false)
        if withPoints then
            for id, p in pairs(pending) do AddSkillToChampionPurchaseRequest(id, p) end
        end
        for _, c in ipairs(changes) do
            local slotOk = c.id == 0 or withPoints or A.OwnsStar(c.id)
            AddHotbarSlotToChampionPurchaseRequest(c.s, slotOk and c.id or 0)
        end
        return GetExpectedResultForChampionPurchaseRequest()
    end
    local result = Send(bought)
    if result ~= CHAMPION_PURCHASE_SUCCESS and bought then
        Note("Champion points not bought: " .. ResultText("SI_CHAMPIONPURCHASERESULT", result) .. ". Stars you own still go on the bar.")
        bought = false
        result = Send(false)
    end
    if result == CHAMPION_PURCHASE_SUCCESS then
        SendChampionPurchaseRequest()
        job.did[#job.did + 1] = bought and "champion points" or "champion bar"
    else
        Note("Champion bar not changed: " .. ResultText("SI_CHAMPIONPURCHASERESULT", result))
    end
    zo_callLater(Next, 500)
end

------------------------------------------------------------------------------
-- Step 4: gear from your bag
------------------------------------------------------------------------------
local function ItemKey(link)
    return GetItemLinkItemId(link) .. ":" .. (GetItemLinkTraitInfo(link) or 0)
end

-- 2026.12.15.16 (Albert: "is it because it just took it off the last build?" Yes): a piece you
-- wear in another slot (the sword on your front bar that Healer wants on the back bar) is not in
-- the bag yet. It goes to the bag when the new piece takes its slot, so a second pass a moment
-- later picks it up from there.
local function GearPass(second)
    local byId, byKey = {}, {}
    for slot = 0, GetBagSize(BAG_BACKPACK) - 1 do
        local link = GetItemLink(BAG_BACKPACK, slot)
        if link ~= "" then
            byId[Id64ToString(GetItemUniqueId(BAG_BACKPACK, slot))] = slot
            local key = ItemKey(link)
            byKey[key] = byKey[key] or {}
            table.insert(byKey[key], slot)
        end
    end
    local wornIds = {}
    for _, e in ipairs(A.GEAR) do wornIds[Id64ToString(GetItemUniqueId(BAG_WORN, e))] = e end
    local moves, missing, later, used = {}, {}, 0, {}
    for _, g in ipairs(job.target.gear or {}) do
        local worn = Id64ToString(GetItemUniqueId(BAG_WORN, g.e))
        if worn ~= g.u then
            local slot = byId[g.u]
            if not slot then
                -- the same piece upgraded or changed: same item and trait
                for _, s in ipairs(byKey[ItemKey(g.link)] or {}) do
                    if not used[s] then slot = s break end
                end
            end
            if slot and not used[slot] then
                used[slot] = true
                moves[#moves + 1] = { bag = slot, e = g.e }
            elseif wornIds[g.u] and not second then
                later = later + 1   -- worn in another slot now: next pass
            else
                missing[#missing + 1] = Clean(GetItemLinkName(g.link))
            end
        end
    end
    return moves, missing, later
end

local function DoGear()
    local moves, missing, later = GearPass(false)
    local function SecondPass2()
        local moves2, missing2 = GearPass(true)
        if #missing2 > 0 then Note("Gear not in your bag: " .. table.concat(missing2, ", ")) end
        if #moves2 == 0 then WaitOver() Next() return end
        Waiting("Changing gear", zo_strformat("Please wait while <<1>> more <<2>> go on.", #moves2, #moves2 == 1 and "piece" or "pieces"), #moves2 * 250 + 600)
        A.Theme.Paced(moves2, function(m) RequestEquipItem(BAG_BACKPACK, m.bag, BAG_WORN, m.e) end, 250, function()
            zo_callLater(function() WaitOver() Next() end, 300)
        end)
    end
    if later == 0 and #missing > 0 then Note("Gear not in your bag: " .. table.concat(missing, ", ")) end
    if #moves == 0 then
        if later > 0 then SecondPass2() else Next() end
        return
    end
    job.did[#job.did + 1] = "gear"
    Waiting("Changing gear", zo_strformat("Please wait while <<1>> <<2>> go on. The game takes them one at a time.", #moves + later, #moves + later == 1 and "piece" or "pieces"), (#moves + later) * 250 + 1200)
    A.Theme.Paced(moves, function(m) RequestEquipItem(BAG_BACKPACK, m.bag, BAG_WORN, m.e) end, 250, function()
        if later > 0 then
            -- the pieces that came off are in the bag a moment later
            zo_callLater(SecondPass2, 700)
        else
            zo_callLater(function() WaitOver() Next() end, 300)
        end
    end)
end

------------------------------------------------------------------------------
-- Running the steps
------------------------------------------------------------------------------
local DO = { skills = DoSkills, attributes = DoAttributes, champion = DoChampion, gear = DoGear }

local function Finish()
    local j = job
    job = nil
    WaitOver()
    local live = A.Capture()
    local c = A.Char()
    c.current, c.loadedAt = j.id, os.time()
    -- 2026.12.15.23 (Albert changed his werewolf skills and the load didn't put them back): a
    -- Werewolf variation saved before werewolf bars were kept has none, so say how to add it
    if j.id and j.target.curse == CURSE_TYPE_WEREWOLF and not (j.target.bars or {})[HOTBAR_CATEGORY_WEREWOLF] and A.WerewolfOn() then
        local text = "No werewolf bar saved in this variation yet: set your werewolf bar, then press Update."
        j.notes[#j.notes + 1] = text
        j.stepNotes.skills = j.stepNotes.skills or {}
        table.insert(j.stepNotes.skills, text)
    end
    local text = "Loaded " .. j.name .. "."
    if #j.did == 0 and #j.notes == 0 then text = j.name .. " is already on." end
    if not A.SameBase(j.target, live) then
        j.notes[#j.notes + 1] = "Base: this variation was saved on " .. A.BaseText(j.target) .. "; you are on " .. A.BaseText(live) .. ". " .. A.BaseHint(j.target)
    end
    if #j.notes > 0 then text = text .. " " .. table.concat(j.notes, " ") end
    A.Msg(text)
    local first = (#j.did == 0 and #j.notes == 0) and (j.name .. " is already on.") or ("Loaded " .. j.name .. ".")
    if A.ChecklistShowing(j.id) then
        A.ChecklistFinished(j)
    else
        A.DoneShow(#j.did == 0 and #j.notes == 0 and "Already on" or "Done", first .. (#j.notes > 0 and ("\n\n" .. table.concat(j.notes, "\n")) or ""))
    end
    A.RefreshWindow()
    A.RefreshChecklist()
end

Next = function()
    if not job then return end
    job.step = job.step + 1
    local name = STEPS[job.step]
    if not name then Finish() return end
    DO[name]()
end

function A.IsLoading() return job ~= nil end

-- Loads a saved variation (or the "Before last load" copy when id is "undo").
function A.Load(id)
    -- a load that stopped half way (an error, a closed window) is let go after a minute
    if job and GetFrameTimeSeconds() - (job.started or 0) > 60 then job = nil end
    if job then A.Msg("Still loading " .. job.name .. ".") return end
    if IsUnitInCombat("player") then A.Msg("Load after the fight.") return end
    local c = A.Char()
    local target, name
    if id == "undo" then
        if not c.undo then A.Msg("Nothing to undo yet.") return end
        target, name = c.undo.snap, "Before last load"
    else
        local var = c.vars[id]
        if not var then return end
        target, name = var.snap, var.name
    end
    c.undo = { snap = A.Capture(), at = os.time(), from = c.current }
    job = { stepNotes = {}, before = c.undo.snap, id = id ~= "undo" and id or nil, name = name, target = target, step = 0, notes = {}, did = {}, started = GetFrameTimeSeconds() }
    Next()
end

-- Load with a check of the base first: a variation saved on another base opens the switch
-- checklist (2026.12.15.01), which walks you through the base and then loads the rest.
-- 2026.12.15.19 (Albert: "you choose your variation and a check list pops up with the steps"):
-- every load opens the checklist. With the right base it runs at once; otherwise it starts by
-- itself as soon as the base ticks.
function A.TryLoad(id)
    local var = A.Char().vars[id]
    if not var then return end
    if job then A.Msg("Still loading " .. job.name .. ".") return end
    A.ShowChecklist(id)
end

function A.Undo()
    local c = A.Char()
    if not c.undo then A.Msg("Nothing to undo yet.") return end
    A.Theme.Confirm("Undo", "Put back what you had on before the last load (" .. A.Theme.Ago(c.undo.at) .. ")?", "Undo", function() A.Load("undo") end)
end
