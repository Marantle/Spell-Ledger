local _, SL = ...

-- Changes the game's own tooltips show before the data here has them. Each
-- login reads the spellbook and holds it against what it said last time.
-- Tooltips count spell power and gear in, so numbers are only compared when
-- the character looks the same as it did then, otherwise just the words.

-- snapshots kept, one per look, and seen changes kept
local KEEP, MOST = 3, 50

local function talents()
    local configID = C_ClassTalents.GetActiveConfigID()
    local config = configID and C_Traits.GetConfigInfo(configID)
    if not config then
        return ""
    end
    local out = {}
    for _, tree in ipairs(config.treeIDs) do
        for _, nodeID in ipairs(C_Traits.GetTreeNodes(tree)) do
            local node = C_Traits.GetNodeInfo(configID, nodeID)
            if node and node.activeEntry and node.currentRank > 0 then
                out[#out + 1] = node.activeEntry.entryID .. ":" .. node.currentRank
            end
        end
    end
    return table.concat(out, ",")
end

-- level and talents decide which spells there are
local function who()
    return UnitLevel("player") .. "/" .. talents()
end

-- and these the numbers in them
local function stats()
    local base, up, down = UnitAttackPower("player")
    local rbase, rup, rdown = UnitRangedAttackPower("player")
    local out = { GetSpellBonusHealing(), base + up + down, rbase + rup + rdown }
    for school = 2, 7 do
        out[#out + 1] = GetSpellBonusDamage(school)
    end
    for slot = 1, 19 do
        out[#out + 1] = GetInventoryItemID("player", slot) or 0
    end
    return table.concat(out, ",")
end

-- name to spell ID, the highest rank of each. The book lists ranks low to
-- high so the last one wins.
local function book()
    local out = {}
    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
        if line and not line.shouldHide then
            for j = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local item = C_SpellBook.GetSpellBookItemInfo(j, Enum.SpellBookSpellBank.Player)
                if item and item.itemType == Enum.SpellBookItemType.Spell then
                    out[item.name] = item.spellID
                end
            end
        end
    end
    return out
end

local function keepBook(spells)
    SpellLedgerCharDB.book = { who = who(), day = time(), spells = spells }
end

local function masked(text)
    return (text:gsub("%d[%d%.,]*", "#"))
end

-- The data here already has a change of this spell from after that time.
-- Its days start at midnight, hence a day of slack.
local function known(id, since)
    local changes = SL.ChangesOf(id)
    return changes ~= nil and changes[1].day >= since - 86400
end

local bySpell = {}

-- since is when the spell last looked the old way
local function add(found, name, id, kind, lines, since)
    local list = SpellLedgerCharDB.seenChanges
    local change = {
        seen = true,
        day = time(),
        since = since,
        name = name,
        rank = "",
        ids = { id },
        kind = kind,
        lines = lines,
    }
    table.insert(list, change)
    if #list > MOST then
        local old = table.remove(list, 1)
        if bySpell[old.ids[1]] == old then
            bySpell[old.ids[1]] = nil
        end
    end
    bySpell[id] = change
    table.insert(found, change)
end

-- the snapshot to hold the spells against: the same look if there is one,
-- else the newest with the same level and talents
local function pick(shots, me, look)
    local near
    for _, shot in ipairs(shots) do
        if shot.who == me then
            if shot.stats == look then
                return shot, true
            end
            near = near or shot
        end
    end
    return near, false
end

-- spells in one book and not the other
local function missing(found, from, other, kind, texts, since)
    for name, id in pairs(from) do
        if not other[name] and not known(id, since) then
            local lines = kind == "new" and { { 0, texts[id] or "" } } or { { -1, "It's gone from your spellbook." } }
            add(found, name, id, kind, lines, since)
        end
    end
end

local function compare(spells, texts, me, shot, same)
    local found, last = {}, SpellLedgerCharDB.book
    if last and last.who == me then
        missing(found, spells, last.spells, "new", texts, last.day)
        missing(found, last.spells, spells, "gone", texts, last.day)
    end
    if shot then
        for name, id in pairs(spells) do
            local was, now = shot.texts[id], texts[id]
            if was and now and was ~= now and (same or masked(was) ~= masked(now)) and not known(id, shot.day) then
                add(found, name, id, "changed", { { 4, was, now } }, shot.day)
                -- the other looks still hold the old numbers, which would
                -- show this change again
                for _, other in ipairs(SpellLedgerCharDB.shots) do
                    other.texts[id] = nil
                end
            end
        end
    end
    table.sort(found, function(a, b)
        return a.name < b.name
    end)
    return found
end

local function save(spells, texts, me, look, shot, same)
    local shots = SpellLedgerCharDB.shots
    if same then
        tDeleteItem(shots, shot)
    else
        shot = { who = me, stats = look, texts = {} }
    end
    -- the newest first, which pick counts on
    table.insert(shots, 1, shot)
    if #shots > KEEP then
        table.remove(shots)
    end
    -- a text that didn't load this time keeps the old one
    local old = shot.texts
    shot.day, shot.texts = time(), {}
    for _, id in pairs(spells) do
        shot.texts[id] = texts[id] or old[id]
    end
    keepBook(spells)
end

-- Reads the book, tells done the changes found and keeps the book for next
-- time. Some texts come in only after the game loads them.
function SL.ScanBook(done)
    local spells, texts, waiting = book(), {}, 0
    local function finish()
        local me, look = who(), stats()
        local shot, same = pick(SpellLedgerCharDB.shots, me, look)
        local found = compare(spells, texts, me, shot, same)
        save(spells, texts, me, look, shot, same)
        done(found)
    end
    for _, id in pairs(spells) do
        local text = C_Spell.GetSpellDescription(id)
        if text and text ~= "" then
            texts[id] = text
        else
            waiting = waiting + 1
            Spell:CreateFromSpellID(id):ContinueOnSpellLoad(function()
                local loaded = C_Spell.GetSpellDescription(id)
                texts[id] = loaded ~= "" and loaded or nil
                waiting = waiting - 1
                if waiting == 0 then
                    finish()
                end
            end)
        end
    end
    if waiting == 0 then
        finish()
    end
end

-- Once the data has a change too, that one tells it beter.
local function covered(change)
    return known(change.ids[1], change.since)
end

-- the oldest first, like SL.CHANGES
function SL.SeenChanges()
    local out = {}
    for _, change in ipairs(SpellLedgerCharDB.seenChanges) do
        if not covered(change) then
            table.insert(out, change)
        end
    end
    return out
end

-- the ones from the last day anything was seen
function SL.LatestSeen()
    local seen, out = SL.SeenChanges(), {}
    local last = seen[#seen] and SL.Day(seen[#seen])
    for _, change in ipairs(seen) do
        if SL.Day(change) == last then
            table.insert(out, change)
        end
    end
    return out
end

function SL.SeenOf(id)
    local change = bySpell[id]
    if change and not covered(change) then
        return change
    end
end

-- Spells learned during play would look new at the next login, so the book
-- is kept again on the way out. Its texts wait for the next login.
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        for _, change in ipairs(SpellLedgerCharDB.seenChanges) do
            bySpell[change.ids[1]] = change
        end
    elseif SpellLedgerCharDB.book then
        keepBook(book())
    end
end)
