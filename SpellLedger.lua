local ADDON, SL = ...

SL.VERSION = "0.2.2"

SL.DEFAULTS = {
    login = "window",
    seenLogin = "window",
    tooltip = true,
    minimap = true,
    minimapAngle = 220,
}

BINDING_HEADER_SPELLLEDGER = "Spell Ledger"
BINDING_NAME_SPELLLEDGER_TOGGLE = "Show the spell changes"

function SL.Print(text)
    print("|cffffd100Spell Ledger|r: " .. text)
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    SpellLedgerDB = SpellLedgerDB or {}
    SpellLedgerCharDB = SpellLedgerCharDB or {}
    SpellLedgerCharDB.shots = SpellLedgerCharDB.shots or {}
    SpellLedgerCharDB.seenChanges = SpellLedgerCharDB.seenChanges or {}
    for k, v in pairs(SL.DEFAULTS) do
        if SpellLedgerDB[k] == nil then
            SpellLedgerDB[k] = v
        end
    end
end)

-- the binding body in Bindings.xml needs a global
function SpellLedger_Toggle()
    SL.ToggleWindow()
end

SLASH_SPELLLEDGER1 = "/spellledger"
SLASH_SPELLLEDGER2 = "/sledger"
SlashCmdList.SPELLLEDGER = SpellLedger_Toggle
