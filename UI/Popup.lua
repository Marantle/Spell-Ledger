local _, SL = ...

-- What changed since last time, shown at login in a window like a quest
-- giver's.

-- more than this is a whole patch, and the list is better for reading that
local MOST = 12
local frame, page

local function build()
    frame = SL.CreateWindow("SpellLedgerPopup", 370, 440, "LEFT", 40, 60)
    frame:SetPortraitToClassIcon(select(2, UnitClass("player")))

    frame.count = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.count:SetPoint("TOPLEFT", 66, -36)
    frame.count:SetPoint("RIGHT", -12, 0)
    page = SL.CreatePage(frame.Inset, 360)

    local okay = SL.CreateButton(frame, 90, OKAY, function()
        frame:Hide()
    end)
    okay:SetPoint("BOTTOMRIGHT", -6, 4)
    local all = SL.CreateButton(frame, 120, "See all changes", function()
        -- first, since hiding this one marks the news as read
        SL.ShowWindow(frame.first)
        frame:Hide()
    end)
    all:SetPoint("BOTTOMLEFT", 6, 4)

    frame:SetScript("OnShow", function()
        PlaySound(SOUNDKIT.IG_QUEST_LIST_OPEN)
    end)
    frame:SetScript("OnHide", function()
        PlaySound(SOUNDKIT.IG_QUEST_LIST_CLOSE)
        -- with only tooltip changes on it the news stays as it was
        if frame.news then
            SL.MarkSeen()
        end
    end)
end

local function list(changes, gap)
    for i = 1, math.min(#changes, MOST) do
        page:Text("QuestFont_Large", changes[i].name, i == 1 and gap or 14)
        page:Text("QuestFontNormalSmall", SL.Tag(changes[i]) .. ", " .. SL.Day(changes[i]), 2)
        page:Lines(changes[i])
    end
    if #changes > MOST then
        page:Text("QuestFont", ("And %d more under See all changes."):format(#changes - MOST), 14)
    end
end

function SL.ShowPopup(news, found, title)
    if not frame then
        build()
    end
    frame.first = news[1] or found[1]
    frame.news = #news > 0
    frame.count:SetText(title)
    page:Clear()
    list(news, 2)
    if #found > 0 then
        page:Text("QuestTitleFont", "Seen in game", #news > 0 and 24 or 2)
        list(found, 8)
    end
    page:Finish()
    frame:Show()
end
