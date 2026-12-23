-- PrettyRP's page in the game's options, under AddOns, made of the game's own
-- checkboxes. Its Defaults button makes every element follow Total RP 3 again.
local addonName, ns = ...

local VARIABLE = "PrettyRP_"
local category

function ns.registerOptions()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
    local page = Settings.RegisterVerticalLayoutCategory("PrettyRP")

    for _, element in ipairs(ns.ELEMENTS) do
        local key = element.key
        if element.section then
            Settings.RegisterInitializer(page, CreateSettingsListSectionHeaderInitializer(element.section))
        end
        -- The default must be a plain value. The game accepts a function too, but
        -- calls it unprotected while storing the setting, which taints its list
        -- of settings. Action buttons search that list on every mouse click, and
        -- the game then blocks the click.
        local setting = Settings.RegisterProxySetting(page, VARIABLE .. key, Settings.VarType.Boolean,
            element.label, ns.default(key),
            function() return ns.shows(key) end,
            function(shown) ns.set(key, shown) end)
        Settings.CreateCheckbox(page, setting, element.tip)
    end

    local isOn = ns.trp3TooltipOn()
    Settings.RegisterInitializer(page, CreateSettingsListSectionHeaderInitializer("Total RP 3"))
    -- The last argument keeps the button out of the options' search, which
    -- search words added from here would taint.
    Settings.RegisterInitializer(page, CreateSettingsButtonInitializer("Total RP 3's own tooltip",
        isOn and "Turn off" or "Turn on",
        function() ns.setTRP3Tooltip(not isOn) end,
        "PrettyRP only works while Total RP 3's own tooltip is off. This reloads the interface.", false))

    Settings.RegisterAddOnCategory(page)
    category = page

    -- The Defaults button uses the defaults from login and skips boxes that
    -- already match, so every choice is dropped here to follow Total RP 3 now.
    local function followTRP3()
        PrettyRPDB = {}
        ns.refreshOptions()
    end
    EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, defaulted)
        if defaulted and defaulted:GetID() == page:GetID() then followTRP3() end
    end, addonName)
    EventRegistry:RegisterCallback("Settings.Defaulted", followTRP3, addonName)
end

-- Shows changes made by a command on a page that is already open.
function ns.refreshOptions()
    if not category then return end
    for _, element in ipairs(ns.ELEMENTS) do Settings.NotifyUpdate(VARIABLE .. element.key) end
end

-- The game doesn't open its options in combat. False when there is no page.
function ns.openOptions()
    if not category then return false end
    if InCombatLockdown() then
        ns.say("the options can't open in combat. Try again afterwards.")
    else
        Settings.OpenToCategory(category:GetID())
    end
    return true
end
