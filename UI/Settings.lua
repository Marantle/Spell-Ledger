local _, SL = ...

local category, layout = Settings.RegisterVerticalLayoutCategory("Spell Ledger")

local function register(key, kind, name, apply)
    return Settings.RegisterProxySetting(
        category,
        "SPELLLEDGER_" .. key:upper(),
        kind,
        name,
        SL.DEFAULTS[key],
        function()
            return SpellLedgerDB[key]
        end,
        function(value)
            SpellLedgerDB[key] = value
            if apply then
                apply()
            end
        end
    )
end

local function loginOptions()
    local options = Settings.CreateControlTextContainer()
    options:Add("window", "Show a window")
    options:Add("chat", "Print a line in chat")
    options:Add("off", "Say nothing")
    return options:GetData()
end

Settings.CreateDropdown(
    category,
    register("login", Settings.VarType.String, "At login"),
    loginOptions,
    "How the addon tells you about new changes for your class. On a day with none it stays quiet."
)

Settings.CreateDropdown(
    category,
    register("seenLogin", Settings.VarType.String, "Changes seen in game"),
    loginOptions,
    "How the addon tells you a spell's tooltip changed since your last login. These can show up before the list has them."
)

Settings.CreateCheckbox(
    category,
    register("tooltip", Settings.VarType.Boolean, "Changes on spell tooltips"),
    "Adds the latest change to the tooltip of a spell or talent."
)

Settings.CreateCheckbox(
    category,
    register("minimap", Settings.VarType.Boolean, "Show the minimap button", function()
        SL.ShowMinimap()
    end),
    "Opens the list. Drag it around the minimap."
)

Settings.RegisterAddOnCategory(category)

-- The game's own key binding row, so a key set here shows in Key Bindings
-- too. It goes in once the bindings file has been read.
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local index = C_KeyBindings.GetBindingIndex("SPELLLEDGER_TOGGLE")
    if index then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Key"))
        layout:AddInitializer(CreateKeybindingEntryInitializer(index, true))
    end
end)

function SL.OpenSettings()
    -- the game blocks its settings panel for addons in combat
    if InCombatLockdown() then
        SL.Print("The settings open after combat.")
        return
    end
    Settings.OpenToCategory(category:GetID())
end
