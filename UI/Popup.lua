local _, SL = ...

-- What changed since last time, shown at login in a window like a quest
-- giver's.

-- more than this is a whole patch, and the list is better for reading that
local MOST = 12
local frame, page

local function build()
    frame = SL.CreateWindow("SpellLedgerPopup", 370, 440)
    frame:SetPoint("LEFT", 40, 60)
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
        SL.MarkSeen()
    end)
end

function SL.ShowPopup(news, title)
    if not frame then
        build()
    end
    frame.first = news[1]
    frame.count:SetText(title)
    page:Clear()
    for i = 1, math.min(#news, MOST) do
        page:Text("QuestFont_Large", news[i].name, i == 1 and 2 or 14)
        page:Text("QuestFontNormalSmall", SL.Tag(news[i]) .. ", " .. SL.Day(news[i]), 2)
        page:Lines(news[i])
    end
    if #news > MOST then
        page:Text("QuestFont", ("And %d more under See all changes."):format(#news - MOST), 14)
    end
    page:Finish()
    frame:Show()
end
