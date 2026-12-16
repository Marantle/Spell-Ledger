local _, SL = ...

-- What's new for this character. SpellLedgerCharDB.seen is the number of the
-- last change it has read.

local CHANGES = SL.CHANGES

-- the classes in Forever, by the game's class ID
SL.CLASSES = { 1, 2, 3, 4, 5, 7, 8, 9, 11 }

local function classBit(id)
    return 2 ^ (id - 1)
end

function SL.MyClass()
    return (select(3, UnitClass("player")))
end

function SL.IsFor(change, class)
    return bit.band(change.class, classBit(class)) > 0
end

local function isGone(change)
    return change.kind == "gone" or change.kind == "gone talent"
end

-- Spell ID to its changes, the newest first. Forever gives the ID of a removed
-- talent to a new one, so only the changes under the newest name count.
local bySpell = {}
for i = #CHANGES, 1, -1 do
    local change = CHANGES[i]
    for _, id in ipairs(change.ids) do
        local list = bySpell[id]
        local newest = list and list[1]
        if not newest or isGone(newest) and newest.build == change.build and newest.name ~= change.name then
            bySpell[id] = { change }
        elseif newest.name == change.name then
            table.insert(list, change)
        end
    end
end

function SL.ChangesOf(spell)
    return bySpell[spell]
end

-- A lower rank has lines of its own when its numbers are other ones. With no
-- spell it's the highest.
function SL.Lines(change, spell)
    return change.ranks and change.ranks[spell] or change.lines
end

function SL.Day(change)
    return (date("%b %d, %Y", change.day):gsub(" 0", " "))
end

-- One word for a change and its color. A line that doesn't say which way is
-- better leaves it at Changed.
function SL.Tag(change, spell)
    if isGone(change) then
        return "Removed", RED_FONT_COLOR
    elseif change.kind ~= "changed" then
        return "New", GREEN_FONT_COLOR
    end
    local up, down, unsure
    for _, line in ipairs(SL.Lines(change, spell)) do
        if line[1] == 1 then
            up = true
        elseif line[1] == -1 then
            down = true
        else
            unsure = true
        end
    end
    if up and down then
        return "Mixed", NORMAL_FONT_COLOR
    elseif unsure then
        return "Changed", GRAY_FONT_COLOR
    elseif up then
        return "Buff", GREEN_FONT_COLOR
    end
    return "Nerf", RED_FONT_COLOR
end

local function known(change)
    for _, id in ipairs(change.ids) do
        if C_SpellBook.IsSpellKnown(id) then
            return true
        end
    end
    return false
end

-- A character the addon hasn't met starts with the last day that changed
-- something for its class, not with all of them.
local function firstSeen()
    local class, day = SL.MyClass(), nil
    for i = #CHANGES, 1, -1 do
        if SL.IsFor(CHANGES[i], class) then
            day = day or CHANGES[i].day
        end
        if day and CHANGES[i].day ~= day then
            return CHANGES[i].n
        end
    end
    return day and 0 or CHANGES[#CHANGES].n
end

function SL.Seen()
    return SpellLedgerCharDB.seen or firstSeen()
end

function SL.MarkSeen()
    SpellLedgerCharDB.seen = CHANGES[#CHANGES].n
end

-- The changes for the player's class after that one, the player's own spells
-- first, then the newest.
local function newsAfter(seen)
    local out, mine, class = {}, {}, SL.MyClass()
    for _, change in ipairs(CHANGES) do
        if change.n > seen and SL.IsFor(change, class) then
            table.insert(out, change)
            mine[change] = known(change)
        end
    end
    table.sort(out, function(a, b)
        if mine[a] ~= mine[b] then
            return mine[a]
        end
        if a.day ~= b.day then
            return a.day > b.day
        end
        return a.n < b.n
    end)
    return out
end

-- the login window again, also when it's all been read
function SL.ShowLatest()
    SL.ShowPopup(newsAfter(firstSeen()), SL.LatestSeen(), ("The latest %s changes"):format((UnitClass("player"))))
end

local function newsTitle(n)
    return ("%d %s %s since you last played"):format(n, UnitClass("player"), n == 1 and "change" or "changes")
end

local function seenTitle(n)
    return ("%d of your spells changed in game since you last played"):format(n)
end

-- a line in chat for "chat", and what goes in the window
local function announce(list, how, title)
    if #list > 0 and how == "chat" then
        SL.Print(title(#list) .. ". Type /spellledger to see them.")
    end
    return how == "window" and list or {}
end

-- found is what the spellbook showed changed at this login. With "off" the
-- news stays unread for the list.
local function tell(found)
    local news = newsAfter(SL.Seen())
    if #news == 0 or SpellLedgerDB.login == "chat" then
        SL.MarkSeen()
    end
    news = announce(news, SpellLedgerDB.login, newsTitle)
    found = announce(found, SpellLedgerDB.seenLogin, seenTitle)
    if #news > 0 or #found > 0 then
        SL.ShowPopup(news, found, #news > 0 and newsTitle(#news) or seenTitle(#found))
    end
end

local found
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_REGEN_ENABLED" then
        tell(found)
        return
    end
    -- the spellbook isn't in yet at login
    C_Timer.After(4, function()
        SL.ScanBook(function(list)
            found = list
            if InCombatLockdown() then
                self:RegisterEvent("PLAYER_REGEN_ENABLED")
            else
                tell(found)
            end
        end)
    end)
end)
