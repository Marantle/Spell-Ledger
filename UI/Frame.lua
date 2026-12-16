local _, SL = ...

-- What the list window and the login one have in common.

-- ... is where it goes until the player drags it somewhere, and after that
-- the spot is kept by name
function SL.CreateWindow(name, width, height, ...)
    local frame = CreateFrame("Frame", name, UIParent, "ButtonFrameTemplate")
    frame:SetSize(width, height)
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relative, x, y = self:GetPoint()
        SpellLedgerDB.windows = SpellLedgerDB.windows or {}
        SpellLedgerDB.windows[name] = { point, relative, x, y }
    end)
    local spot = SpellLedgerDB.windows and SpellLedgerDB.windows[name]
    if spot then
        frame:SetPoint(spot[1], UIParent, spot[2], spot[3], spot[4])
    else
        frame:SetPoint(...)
    end
    frame:SetTitle("Spell Ledger")
    frame:Hide()
    table.insert(UISpecialFrames, name)
    return frame
end

function SL.CreateButton(parent, width, text, click)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 22)
    btn:SetText(text)
    btn:SetScript("OnClick", click)
    return btn
end
