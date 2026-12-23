-- What to show. Every element follows Total RP 3's own tooltip setting until
-- it is switched here (/prettyrp <element>).
local _, ns = ...

-- trp: the Total RP 3 setting an element follows; without one it starts on.
ns.ELEMENTS = {
    { key = "name", label = "Roleplay name in PrettyTooltip's header" },
    { key = "icon", label = "Profile icon", trp = "tooltip_char_icons" },
    { key = "title", label = "Short title", trp = "tooltip_char_title" },
    { key = "fulltitle", label = "Full title", trp = "tooltip_char_ft" },
    { key = "raceclass", label = "Custom race and class", trp = "tooltip_char_rc" },
    { key = "guild", label = "Custom guild", trp = "tooltip_char_guild" },
    { key = "relation", label = "Your relation with them", trp = "tooltip_char_relation_line" },
    { key = "currently", label = "Currently", trp = "tooltip_char_current" },
    { key = "ooc", label = "Other information (OOC)", trp = "tooltip_char_ooc" },
    { key = "pronouns", label = "Pronouns", trp = "tooltip_char_pronouns" },
    { key = "voice", label = "Voice reference", trp = "tooltip_char_voice_reference" },
    { key = "zone", label = "Zone, when not yours", trp = "tooltip_char_zone" },
    { key = "notes", label = "Unread, notes and walk-up icons", trp = "tooltip_char_notif" },
    { key = "client", label = "Roleplay addon and version", trp = "tooltip_char_client" },
    { key = "pets", label = "Pet and companion profiles" },
    { key = "mounts", label = "Mount profiles, on their rider" },
}

local byKey = {}
for _, element in ipairs(ns.ELEMENTS) do byKey[element.key] = element end

-- Total RP 3's saved value. Its configuration API refuses tooltip settings
-- while its tooltip module is off, which is how PrettyRP is meant to run.
function ns.trpValue(key, default)
    local saved = type(TRP3_Configuration) == "table" and TRP3_Configuration[key]
    if saved == nil or type(TRP3_Configuration) ~= "table" then return default end
    return saved
end

local RELATION_HIDDEN = 1
local GUILD_ORIGINAL_ONLY = 2

local function trpShows(element)
    local value = ns.trpValue(element.trp, true)
    if element.key == "relation" then return value ~= RELATION_HIDDEN end
    -- PrettyTooltip shows the game's guild itself; only the custom one is ours.
    if element.key == "guild" then return value ~= false and value ~= GUILD_ORIGINAL_ONLY end
    return value ~= false
end

function ns.shows(key)
    local own = PrettyRPDB and PrettyRPDB[key]
    if own ~= nil then return own end
    local element = byKey[key]
    return not element.trp or trpShows(element)
end

function ns.toggle(key)
    if not byKey[key] then return end
    PrettyRPDB[key] = not ns.shows(key)
    return true
end

-- Whether PrettyTooltip draws units, rather than leaving them to the game.
function ns.prettyDrawsUnits()
    local db = PrettyTooltipDB
    if type(db) ~= "table" then return true end
    return db.layout ~= "blizzard" and db.unitPanels ~= false
end
