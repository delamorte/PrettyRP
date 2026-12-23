-- Adds the profile to the game's unit tooltip before PrettyTooltip reads it.
-- PrettyTooltip draws lines other addons add in a section of their own, and
-- takes the header's name from the tooltip's data.
local addonName, ns = ...

local TRP3_TOOLTIPS = "trp3_tooltips" -- Total RP 3's module that draws its own tooltip
local OTHER_PLUGIN = "TRP3DaylightTooltip"
local PREFIX = "|cffc9a0ffPrettyRP|r: "
local REFRESH_DELAY = .1

local ready = false
local failed = false

function ns.say(text) print(PREFIX .. text) end

-- Values the game hides from addons, as in some fights and arenas.
function ns.isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) or false
end

-- Reported once; the tooltip carries on without the profile.
local function guarded(func, ...)
    local ok, result = pcall(func, ...)
    if ok then return result end
    if not failed then
        failed = true
        geterrorhandler()(result)
    end
end

local function unitOf(tooltip, data)
    local _, unit = tooltip:GetUnit()
    if ns.isSecret(unit) then return end
    if not unit and data and not ns.isSecret(data.guid) and data.guid then
        unit = UnitTokenFromGUID(data.guid)
        if ns.isSecret(unit) then return end
    end
    if type(unit) ~= "string" then return end
    if C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret then
        local hidden = C_Secrets.ShouldUnitIdentityBeSecret(unit)
        if ns.isSecret(hidden) or hidden then return end
    end
    return unit
end

-- Total RP 3's settings for when its tooltip should stay away.
local function hiddenNow()
    return ns.trpValue("tooltip_char_combat", false) and InCombatLockdown()
        or ns.trpValue("tooltip_hide_in_instance", false) and TRP3_API.utils.IsInCombatInstance()
        or ns.trpValue("tooltip_in_character_only", false) and not TRP3_API.dashboard.isPlayerIC()
end

-- PrettyTooltip has no public way to change its header. It reads the name from
-- the first line of the data the game hands to every tooltip callback, made
-- anew for each fill, so the name is written there. The game has already drawn
-- its own lines by then and keeps the real name.
local function setHeader(data, name)
    if ns.isSecret(data) or type(data) ~= "table" or ns.isSecret(data.lines) or type(data.lines) ~= "table" then
        return false
    end
    local line = data.lines[1]
    if ns.isSecret(line) or type(line) ~= "table" or ns.isSecret(line.leftText)
        or type(line.leftText) ~= "string" then
        return false
    end
    line.leftText = name
    return true
end

local WHITE = { 1, 1, 1 }
local function addRow(tooltip, row)
    local left, right = row[1], row[2]
    local color = row.color or WHITE
    if not left then
        tooltip:AddLine(" ")
    elseif right then
        local rightColor = row.rightColor or color
        tooltip:AddDoubleLine(left, right, color[1], color[2], color[3], rightColor[1], rightColor[2], rightColor[3])
    else
        tooltip:AddLine(left, color[1], color[2], color[3], true)
    end
end

local function fill(tooltip, data)
    if hiddenNow() then return end
    local unit = unitOf(tooltip, data)
    local view = unit and ns.viewFor(unit)
    if not view then return end
    local inHeader = view.name and ns.shows("name") and ns.prettyDrawsUnits() and setHeader(data, view.name)
    if (not view.name or inHeader) and #view.rows == 0 then return end
    tooltip:AddLine(" ")
    if view.name and not inHeader then tooltip:AddLine(view.name, 1, 1, 1) end
    for _, row in ipairs(view.rows) do addRow(tooltip, row) end
end

-- Registered while loading, ahead of PrettyTooltip's (see PrettyRP.toc).
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data)
    if ready and tooltip == GameTooltip then guarded(fill, tooltip, data) end
end)

-- A profile often arrives a moment after the mouse does: fill the tooltip again.
local waiting

local function refresh()
    local ids = waiting
    waiting = nil
    if InCombatLockdown() or not GameTooltip:IsShown() then return end
    local unit = unitOf(GameTooltip, nil)
    local id = unit and TRP3_API.register.getUnitID(unit)
    if ns.isSecret(id) or not id then return end
    local owner = TRP3_API.utils.str.companionIDToInfo(id)
    if ids.all or ids[id] or ids[owner] then GameTooltip:RefreshData() end
end

local function profileChanged(_, id)
    if not waiting then
        waiting = {}
        C_Timer.After(REFRESH_DELAY, function() guarded(refresh) end)
    end
    waiting[id or "all"] = true
end

-- Total RP 3 saves this the same way on its Modules page, and its modules
-- start switched on.
function ns.trp3TooltipOn()
    local modules = ns.trpValue("MODULE_ACTIVATION", nil)
    return not modules or modules[TRP3_TOOLTIPS] ~= false
end

function ns.setTRP3Tooltip(on)
    if InCombatLockdown() then
        ns.say("the interface can't reload in combat. Try again afterwards.")
        return
    end
    TRP3_Configuration.MODULE_ACTIVATION = TRP3_Configuration.MODULE_ACTIVATION or {}
    TRP3_Configuration.MODULE_ACTIVATION[TRP3_TOOLTIPS] = on
    ReloadUI()
end

local function start()
    if not C_AddOns.IsAddOnLoaded("PrettyTooltip") then
        ns.say("PrettyTooltip isn't loaded, so there is nothing to add profiles to.")
        return
    end
    if C_AddOns.IsAddOnLoaded(OTHER_PLUGIN) then
        ns.say("staying off, because \"TRP3 Tooltip (DaylightUI Plugin)\" already adds profiles. "
            .. "Disable it in the addon list to use PrettyRP.")
        return
    end
    if TRP3_API.module.isModuleLoaded(TRP3_TOOLTIPS) then
        ns.say("Total RP 3 is showing its own tooltip, which replaces PrettyTooltip's. "
            .. "Type |cffffffff/prettyrp trp3 off|r to turn it off (reloads the interface).")
        return
    end
    TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.REGISTER_DATA_UPDATED, profileChanged)
    ready = true
end

TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.WORKFLOW_ON_FINISH, function() guarded(start) end)

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    PrettyRPDB = PrettyRPDB or {}
    guarded(ns.registerOptions)
end)

local function list()
    ns.say("type |cffffffff/prettyrp <element>|r to switch one on or off:")
    for _, element in ipairs(ns.ELEMENTS) do
        print(("  |cffffffff%s|r %s - %s"):format(element.key,
            ns.shows(element.key) and "|cff40ff40on|r" or "|cffff4040off|r", element.label))
    end
    print("  |cffffffffreset|r - follow Total RP 3's settings again")
    print("  |cfffffffftrp3 on|r / |cffffffffoff|r - Total RP 3's own tooltip (reloads the interface)")
end

SLASH_PRETTYRP1 = "/prettyrp"
SlashCmdList.PRETTYRP = function(message)
    local command, argument = strtrim(message or ""):lower():match("^(%S*)%s*(.-)$")
    if command == "" then
        if not ns.openOptions() then list() end
    elseif command == "trp3" and (argument == "on" or argument == "off") then
        ns.setTRP3Tooltip(argument == "on")
    elseif command == "reset" then
        PrettyRPDB = {}
        ns.refreshOptions()
        ns.say("every element follows Total RP 3's settings again.")
    elseif ns.toggle(command) then
        ns.refreshOptions()
        ns.say(command .. " is now " .. (ns.shows(command) and "on" or "off") .. ".")
    else
        list()
    end
end
