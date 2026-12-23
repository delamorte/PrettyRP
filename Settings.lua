-- What to show. Every element follows Total RP 3's own tooltip setting until
-- it is switched here, on the settings page (Options.lua) or by /prettyrp.
local _, ns = ...

-- trp: the Total RP 3 setting an element follows; without one it starts on.
-- section: starts a new group on the settings page.
ns.ELEMENTS = {
    { key = "name", section = "Header", label = "Roleplay name",
        tip = "Replaces the character's name at the top of the tooltip. When off, the roleplay name is the first line below." },
    { key = "icon", label = "Profile icon", trp = "tooltip_char_icons",
        tip = "Shows the profile's icon before the roleplay name." },
    { key = "title", label = "Short title", trp = "tooltip_char_title",
        tip = "Shows the profile's short title before the roleplay name." },
    { key = "fulltitle", section = "Profile", label = "Full title", trp = "tooltip_char_ft",
        tip = "Shows the profile's full title." },
    { key = "raceclass", label = "Custom race and class", trp = "tooltip_char_rc",
        tip = "Shows the profile's race and class when they differ from the character's." },
    { key = "guild", label = "Custom guild", trp = "tooltip_char_guild",
        tip = "Shows the profile's guild and rank. PrettyTooltip shows the character's real guild itself." },
    { key = "relation", label = "Relation", trp = "tooltip_char_relation_line",
        tip = "Shows the relation you set with them in Total RP 3." },
    { key = "pronouns", label = "Pronouns", trp = "tooltip_char_pronouns",
        tip = "Shows the profile's pronouns." },
    { key = "voice", label = "Voice reference", trp = "tooltip_char_voice_reference",
        tip = "Shows the profile's voice reference." },
    { key = "zone", label = "Zone", trp = "tooltip_char_zone",
        tip = "Shows where they are when they aren't in your zone." },
    { key = "glances", label = "At first glance",
        tip = "Shows the icons and titles of the profile's \"At first glance\" items, on players and pets." },
    { key = "currently", label = "Currently", trp = "tooltip_char_current",
        tip = "Shows what the character is currently doing." },
    { key = "ooc", label = "Other information (OOC)", trp = "tooltip_char_ooc",
        tip = "Shows the player's out-of-character information." },
    { key = "notes", label = "Status icons", trp = "tooltip_char_notif",
        tip = "Shows icons for an unread description, your own notes and players who welcome walk-ups." },
    { key = "client", label = "Roleplay addon and version", trp = "tooltip_char_client",
        tip = "Shows which roleplay addon they use." },
    { key = "pets", section = "Companions", label = "Pets",
        tip = "Shows the profiles of pets and companions when you hover over them." },
    { key = "mounts", label = "Mounts",
        tip = "Shows a mount's profile when you hover over its rider." },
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

-- What an element does until it is switched here.
function ns.default(key)
    local element = byKey[key]
    return not element.trp or trpShows(element)
end

function ns.shows(key)
    local own = PrettyRPDB and PrettyRPDB[key]
    if own ~= nil then return own end
    return ns.default(key)
end

-- Only a choice that differs is kept, so an element set back to its default
-- follows Total RP 3 again.
function ns.set(key, shown)
    if shown == ns.default(key) then shown = nil end
    PrettyRPDB[key] = shown
end

function ns.toggle(key)
    if not byKey[key] then return end
    ns.set(key, not ns.shows(key))
    return true
end

-- Whether PrettyTooltip draws units, rather than leaving them to the game.
function ns.prettyDrawsUnits()
    local db = PrettyTooltipDB
    if type(db) ~= "table" then return true end
    return db.layout ~= "blizzard" and db.unitPanels ~= false
end
