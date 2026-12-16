local _, SL = ...

-- The list of changes for a class, laid out like the quest log: builds with a
-- plus or minus on the left, the picked spell on parchment on the right.

local ROW = 18
local frame, page, class
local picked
local closed, search = {}, ""

local function title(change)
    local spell = change.name
    if change.rank ~= "" then
        spell = spell .. " (" .. change.rank .. ")"
    end
    return spell
end

local function showChange(change)
    page:Clear()
    if not change then
        page:Text("QuestFont", "Nothing changed for this class yet.", 4)
        page:Finish()
        return
    end
    page:Text("QuestTitleFont", title(change), 4)
    if #change.ids > 1 then
        page:Text(
            "QuestFontNormalSmall",
            ("%d ranks changed. The numbers are for the highest one."):format(#change.ids),
            4
        )
    end
    -- every change of this spell, the newest first
    local list = change.seen and SL.SeenChanges() or SL.CHANGES
    for i = #list, 1, -1 do
        local c = list[i]
        if c.name == change.name and (c.seen or SL.IsFor(c, class)) then
            local from = c.seen and "Seen in game" or (c.hotfix and "Hotfix on build " or "Build ") .. c.build
            page:Text("QuestFont_Large", SL.Day(c), 14)
            page:Text("QuestFontNormalSmall", from, 2)
            page:Lines(c)
        end
    end
    page:Finish()
end

local function matches(change)
    return search == "" or change.name:lower():find(search, 1, true)
end

local function refresh()
    local rows, groups, byKey = CreateDataProvider(), {}, {}
    local first
    for i = #SL.CHANGES, 1, -1 do
        local change = SL.CHANGES[i]
        if SL.IsFor(change, class) and matches(change) then
            local key = change.day .. change.build .. (change.hotfix and "h" or "")
            local group = byKey[key]
            if not group then
                group = {
                    key = key,
                    change = change,
                    label = SL.Day(change) .. (change.hotfix and ", hotfix" or ""),
                    spells = {},
                }
                byKey[key] = group
                table.insert(groups, group)
            end
            -- by name, as the data has them
            table.insert(group.spells, 1, change)
        end
    end
    table.sort(groups, function(a, b)
        if a.change.day ~= b.change.day then
            return a.change.day > b.change.day
        end
        return a.change.n > b.change.n
    end)
    -- what this character's own tooltips showed goes on top
    if class == SL.MyClass() then
        local seen = SL.SeenChanges()
        local group = { key = "seen", label = "Seen in game", spells = {} }
        for i = #seen, 1, -1 do
            if matches(seen[i]) then
                table.insert(group.spells, seen[i])
            end
        end
        if #group.spells > 0 then
            table.insert(groups, 1, group)
        end
    end
    for _, group in ipairs(groups) do
        rows:Insert({ header = group })
        -- a search opens everything
        if not closed[group.key] or search ~= "" then
            for _, change in ipairs(group.spells) do
                first = first or change
                rows:Insert({ change = change })
            end
        end
    end
    if not picked or not matches(picked) then
        picked = first
    end
    frame.list:SetDataProvider(rows, ScrollBoxConstants.RetainScrollPosition)
    showChange(picked)
end

local function clickRow(row)
    local data = row:GetElementData()
    if data.header then
        closed[data.header.key] = not closed[data.header.key] or nil
    else
        picked = data.change
    end
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    refresh()
end

local function enterRow(row)
    local data = row:GetElementData()
    if data.change then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(data.change.ids[1])
        GameTooltip:Show()
    end
end

local function makeRow(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.tag = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    row.tag:SetPoint("RIGHT", -4, 0)
    row.mark = row:CreateTexture(nil, "ARTWORK")
    row.mark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
    row.mark:SetSize(14, 14)
    row.mark:SetPoint("RIGHT", row.tag, "LEFT", -2, 0)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.name:SetPoint("RIGHT", row.mark, "LEFT", -2, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight", "ADD")
    row.picked = row:CreateTexture(nil, "BACKGROUND")
    row.picked:SetAllPoints()
    row.picked:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
    row.picked:SetBlendMode("ADD")
    row.picked:SetVertexColor(0.9, 0.75, 0.2)
    row:SetScript("OnClick", clickRow)
    row:SetScript("OnEnter", enterRow)
    row:SetScript("OnLeave", GameTooltip_Hide)
end

local function fillRow(row, data)
    if not row.icon then
        makeRow(row)
    end
    local change = data.change
    row.picked:SetShown(change ~= nil and change == picked)
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", change and 18 or 2, 0)
    row.mark:SetShown(change ~= nil and not change.seen and change.n > frame.seen and SL.IsFor(change, SL.MyClass()))
    if change then
        local tag, color = SL.Tag(change)
        row.icon:SetTexture(C_Spell.GetSpellTexture(change.ids[1]) or "Interface\\Icons\\INV_Misc_QuestionMark")
        row.name:SetFontObject("GameFontHighlight")
        row.name:SetText(title(change))
        row.tag:SetText(tag)
        row.tag:SetTextColor(color:GetRGB())
    else
        local group = data.header
        row.icon:SetTexture("Interface\\Buttons\\UI-" .. (closed[group.key] and "Plus" or "Minus") .. "Button-Up")
        row.name:SetFontObject("GameFontNormal")
        row.name:SetText(group.label)
        row.tag:SetText(#group.spells)
        row.tag:SetTextColor(GRAY_FONT_COLOR:GetRGB())
    end
end

local function showClass(id, change)
    class, picked = id, change
    frame:SetPortraitToClassIcon(select(2, GetClassInfo(id)))
    refresh()
end

local function build()
    frame = SL.CreateWindow("SpellLedgerFrame", 660, 496, "CENTER")

    local classes = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    frame.classes = classes
    classes:SetPoint("TOPLEFT", 66, -31)
    classes:SetWidth(150)
    classes:SetupMenu(function(_, root)
        for _, id in ipairs(SL.CLASSES) do
            local name, token = GetClassInfo(id)
            root:CreateRadio(RAID_CLASS_COLORS[token]:WrapTextInColorCode(name), function(i)
                return i == class
            end, function(i)
                showClass(i)
            end, id)
        end
    end)

    local box = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
    frame.box = box
    box:SetSize(160, 20)
    box:SetPoint("TOPRIGHT", -16, -33)
    box:HookScript("OnTextChanged", function(self)
        local text = strtrim(self:GetText()):lower()
        if text ~= search then
            search = text
            refresh()
        end
    end)

    -- the template's inset holds the list and a second one the parchment
    frame.Inset:ClearAllPoints()
    frame.Inset:SetPoint("TOPLEFT", 4, -60)
    frame.Inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 316, 26)
    local right = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    right:SetPoint("TOPLEFT", frame.Inset, "TOPRIGHT", 2, 0)
    right:SetPoint("BOTTOMRIGHT", -6, 26)
    page = SL.CreatePage(right, 336)

    frame.list = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
    frame.list:SetPoint("TOPLEFT", frame.Inset, 6, -6)
    frame.list:SetPoint("BOTTOMRIGHT", frame.Inset, -22, 6)
    local bar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", frame.list, "TOPRIGHT", 5, -2)
    bar:SetPoint("BOTTOMLEFT", frame.list, "BOTTOMRIGHT", 5, 2)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW)
    view:SetElementInitializer("Button", fillRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(frame.list, bar, view)

    local close = SL.CreateButton(frame, 90, CLOSE, function()
        frame:Hide()
    end)
    close:SetPoint("BOTTOMRIGHT", -6, 4)
    local settings = SL.CreateButton(frame, 90, SETTINGS, function()
        SL.OpenSettings()
    end)
    settings:SetPoint("BOTTOMLEFT", 6, 4)
    local latest = SL.CreateButton(frame, 140, "Show latest news", function()
        frame:Hide()
        SL.ShowLatest()
    end)
    latest:SetPoint("LEFT", settings, "RIGHT", 4, 0)

    frame:SetScript("OnShow", function()
        PlaySound(SOUNDKIT.IG_QUEST_LOG_OPEN)
    end)
    frame:SetScript("OnHide", function()
        PlaySound(SOUNDKIT.IG_QUEST_LOG_CLOSE)
        SL.MarkSeen()
    end)
end

-- change is the one to open on, or nil for the newest of the player's class
function SL.ShowWindow(change)
    if not frame then
        build()
    end
    frame.seen = SL.Seen()
    if change then
        search = ""
        frame.box:SetText("")
    end
    showClass(SL.MyClass(), change)
    frame.classes:GenerateMenu()
    frame:Show()
end

function SL.ToggleWindow()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        SL.ShowWindow()
    end
end
