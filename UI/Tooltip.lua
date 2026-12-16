local _, SL = ...

-- A talent with a rank to go comes through twice, for this rank and the next.
local done = {}

local function addChange(tooltip, data)
    if not SpellLedgerDB.tooltip or tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then
        return
    end
    local id = data.id
    -- an enemy's aura hides its ID in combat
    if not id or issecretvalue(id) then
        return
    end
    if done[tooltip] == id then
        return
    end
    local changes, seen = SL.ChangesOf(id), SL.SeenOf(id)
    if not changes and not seen then
        return
    end
    done[tooltip] = id
    tooltip:AddLine(" ")
    if seen then
        GameTooltip_AddColoredLine(tooltip, SL.Tag(seen) .. ", seen in game " .. SL.Day(seen), NORMAL_FONT_COLOR)
    end
    if not changes then
        return
    end
    local change = changes[1]
    local tag, tagColor = SL.Tag(change, id)
    GameTooltip_AddColoredDoubleLine(tooltip, "Changed " .. SL.Day(change), tag, NORMAL_FONT_COLOR, tagColor, false)
    for _, line in ipairs(SL.Lines(change, id)) do
        local way, text = line[1], line[2]
        -- the new words are the tooltip itself
        if way ~= 3 then
            local color = way == 1 and GREEN_FONT_COLOR or way == -1 and RED_FONT_COLOR or HIGHLIGHT_FONT_COLOR
            if way == 2 or way == 4 then
                text, color = (way == 2 and "Removed: " or "Before: ") .. text, GRAY_FONT_COLOR
            end
            GameTooltip_AddColoredLine(tooltip, text, color)
        end
    end
    if #changes > 1 then
        tooltip:AddLine(("%d older in /spellledger"):format(#changes - 1), GRAY_FONT_COLOR:GetRGB())
    end
end

for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
    tooltip:HookScript("OnTooltipCleared", function()
        done[tooltip] = nil
    end)
end
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, addChange)
