-- Turns a Total RP 3 profile into what the tooltip shows:
--   { name = "header text" or nil, rows = { { left, right, color, rightColor }, ... } }
-- A row with only a left side is a line of its own; {} is a gap.
local _, ns = ...

local RED = { 1, .3, .3 }
local OOC_ICON = "|TInterface\\COMMON\\Indicator-Red:15:15|t"
local RESOURCES = "|TInterface\\AddOns\\totalRP3\\Resources\\UI\\"
local UNREAD_ICON = RESOURCES .. "ui-icon-unread:18:18|t"
local NOTES_ICON = RESOURCES .. "ui-icon-note:18:18|t"
local WALKUP_ICON = RESOURCES .. "ui-icon-walkup:18:18|t"
local HEADER_ICON_SIZE = 18
local GLANCE_ICON_SIZE = 16
local GLANCE_SLOTS = 5
local GLANCE_LENGTH = 60
local RELATION_FULL = 3

local function filled(text)
    if type(text) ~= "string" then return end
    text = strtrim(text)
    return text ~= "" and text or nil
end

local function crop(text, length)
    return TRP3_API.utils.str.crop(text, length)
end

local function rgb(color)
    if not color then return end
    local r, g, b = color:GetRGB()
    return { r, g, b }
end

local function configColor(key, default)
    return rgb(TRP3_API.CreateColorFromHexString(ns.trpValue(key, default)))
end

local function readable(hex)
    if not filled(hex) then return end
    return TRP3_API.GenerateReadableColor(TRP3_API.CreateColorFromHexString(hex), TRP3_API.Colors.Black)
end

-- Cut as Total RP 3's tooltip cuts it: by length and by number of lines.
local function limited(text)
    local stop
    for _ = 0, ns.trpValue("tooltip_char_current_lines", 4) do
        stop = text:find("\n", (stop or 0) + 1, true)
        if not stop then break end
    end
    if stop then text = text:sub(1, stop - 1) end
    return crop(text, ns.trpValue("tooltip_char_current_size", 140))
end

-- With its Player Titles option off, PrettyTooltip looks for the character's
-- game name in the header and drops everything around it, which would cut
-- "Brother Viktor Stone" to "Viktor". An invisible color code inside the name
-- keeps it from matching.
local function shielded(text, gameName, code)
    if not gameName or gameName == "" then return text end
    local out, from = "", 1
    while true do
        local first, last = text:find(gameName, from, true)
        if not first then return out .. text:sub(from) end
        local letter = gameName:match("^[%z\1-\127\194-\244][\128-\191]*") or gameName:sub(1, 1)
        out = out .. text:sub(from, first - 1) .. letter .. code .. gameName:sub(#letter + 1)
        from = last + 1
    end
end

local function headerName(text, color, icon, gameName, prefix)
    local code = color and ("|cff" .. color:GenerateHexColorOpaque():sub(-6)) or "|r"
    text = shielded(text, gameName, code)
    if color then text = code .. text .. "|r" end
    text = (prefix or "") .. text
    if icon and ns.shows("icon") and TRP3_IconUtil.IsValidIcon(icon) then
        text = TRP3_MarkupUtil.GenerateIconMarkup(icon, { size = HEADER_ICON_SIZE }) .. " " .. text
    end
    return text
end

local function hasProfile(id)
    local register = TRP3_API.register
    if id == TRP3_API.globals.player_id then return true end
    return register.isUnitIDKnown(id) and register.profileExists(id) and true or false
end

local function usesCustomColors()
    return ns.trpValue("tooltip_char_color", true)
end

local function ignoredRows(id)
    local rows = { { TRP3_API.loc.REG_TT_IGNORED, color = RED } }
    local reason = filled(TRP3_API.register.getIgnoreReason(id))
    if reason then rows[2] = { "\"" .. reason .. "\"" } end
    return rows
end

local function clientText(id)
    if id == TRP3_API.globals.player_id then
        return "Total RP 3 v" .. tostring(TRP3_API.globals.version_display):gsub("^v", "")
    end
    local character = TRP3_API.register.getUnitIDCharacter(id)
    if not filled(character.client) then return end
    return character.client .. " v" .. tostring(character.clientVersion or "?")
end

local function titleRow(title)
    title = crop(title:gsub("%s+", " "), TRP3_TooltipCroppingConstants.Title)
    return { "< " .. title .. " >", color = configColor("tooltip_title_color", "ff8000") }
end

-- The profile's active "At first glance" slots, one line each: the icon and
-- the title, or the start of the text when there is no title.
local function addGlances(rows, glances, main, secondary)
    if not glances or not ns.shows("glances") then return end
    local labeled
    for slot = 1, GLANCE_SLOTS do
        local glance = glances[tostring(slot)]
        if glance and glance.AC then
            if not labeled then
                labeled = true
                if #rows > 0 then rows[#rows + 1] = {} end
                rows[#rows + 1] = { TRP3_API.loc.REG_PLAYER_GLANCE, color = main }
            end
            local icon = TRP3_IconUtil.IsValidIcon(glance.IC) and glance.IC or TRP3_InterfaceIconIDs.Default
            local text = (filled(glance.TI) or filled(glance.TX) or "..."):gsub("%s+", " ")
            rows[#rows + 1] = { TRP3_MarkupUtil.GenerateIconMarkup(icon, { size = GLANCE_ICON_SIZE })
                .. " " .. crop(text, GLANCE_LENGTH), color = secondary }
        end
    end
end

-- Total RP 3 keeps separate tooltip settings for pets and mounts.
local function companionShows(setting)
    return ns.trpValue("tooltip_pets_" .. setting, true)
end

local function companionName(data)
    local name = filled(data.NA)
    return name and headerName(crop(name, TRP3_TooltipCroppingConstants.Name), readable(data.NH),
        companionShows("icons") and data.IC or nil)
end

-- The profile of the mount a player is riding, then the mount's game name.
local function mountProfile(id, unit)
    local companions = TRP3_API.companions
    if id == TRP3_API.globals.player_id then
        local profile = companions.player.getCurrentMountProfile()
        if not profile then return end
        return profile, companions.getCompanionNameFromSpellID(companions.player.getCurrentMountSpellID())
    end
    local fullID, _, spellID = companions.register.getUnitMount(id, unit)
    if not fullID then return end
    return companions.register.getCompanionProfile(fullID), companions.getCompanionNameFromSpellID(spellID)
end

local function addMount(rows, id, unit, main)
    -- Other players' mounts are found among their auras, which the game can
    -- hide; their own profile still shows then.
    local ok, profile, gameName = pcall(mountProfile, id, unit)
    local data = ok and profile and profile.data
    if not data then return end
    local label, name = TRP3_API.loc.PR_CO_MOUNT, companionName(data)
    if not name then
        name = gameName
    elseif companionShows("info") and gameName and gameName ~= strtrim(data.NA) then
        label = label .. " (" .. gameName .. ")"
    end
    if not name then return end
    if companionShows("notif") and id ~= TRP3_API.globals.player_id and data.read == false then
        name = name .. " " .. UNREAD_ICON
    end
    rows[#rows + 1] = {}
    rows[#rows + 1] = { label, name, color = main, rightColor = { 1, 1, 1 } }
    if companionShows("title") and filled(data.TI) then rows[#rows + 1] = titleRow(data.TI) end
end

local function characterView(id, unit)
    local loc, register = TRP3_API.loc, TRP3_API.register
    if register.isIDIgnored(id) then return { rows = ignoredRows(id) } end
    if not hasProfile(id) then return end
    if register.unitIDIsFilteredForMatureContent(id) then
        return { rows = { { loc.MATURE_FILTER_TOOLTIP_WARNING, color = { 1, .75, .86 } } } }
    end

    local isSelf = id == TRP3_API.globals.player_id
    local player = AddOn_TotalRP3.Player.CreateFromCharacterID(id)
    local profile = player:GetProfile()
    if not profile then return end
    local traits, status = profile.characteristics or {}, profile.character or {}

    local main = configColor("tooltip_main_color", "ffffff")
    local secondary = configColor("tooltip_secondary_color", "ffc000")
    local view = { rows = {} }
    local rows = view.rows
    local function pair(label, value, color)
        rows[#rows + 1] = { label, value, color = main, rightColor = color or secondary }
    end
    local function paragraph(label, text)
        rows[#rows + 1] = {}
        rows[#rows + 1] = { label, color = main }
        rows[#rows + 1] = { limited(text), color = secondary }
    end

    -- Name
    local custom = usesCustomColors() and player:GetCustomColorForDisplay() or nil
    local name = register.getCompleteName(traits, TRP3_NameUtil.GetDisplayName(unit), true)
    name = TRP3_NameUtil.CropNameWithTitle(name, ns.shows("title") and traits.TI or nil,
        TRP3_TooltipCroppingConstants.Name, ns.trpValue("tooltip_char_crop_title_first", true))
    local prefix
    if status.RP and status.RP ~= AddOn_TotalRP3.Enums.ROLEPLAY_STATUS.IN_CHARACTER then
        prefix = ns.trpValue("tooltip_prefere_ooc_icon", "TEXT") == "ICON" and (OOC_ICON .. " ")
            or ("|cffff4040[" .. loc.CM_OOC .. "]|r ")
    end
    view.name = headerName(name, custom, traits.IC, (UnitName(unit)), prefix)

    if ns.shows("fulltitle") and filled(traits.FT) then
        rows[#rows + 1] = titleRow(traits.FT)
    end

    -- PrettyTooltip shows the game's race, class and guild; these are the profile's.
    if ns.shows("raceclass") then
        local race, class = filled(traits.RA), filled(traits.CL)
        if race and race ~= UnitRace(unit) then
            pair(loc.REG_PLAYER_RACE, crop(race, TRP3_TooltipCroppingConstants.Race))
        end
        if class and class ~= UnitClass(unit) then
            pair(loc.REG_PLAYER_CLASS, crop(class, TRP3_TooltipCroppingConstants.Class), rgb(custom))
        end
    end
    if ns.shows("guild") then
        local guild = player:GetCustomGuildMembership()
        local guildName, rank = filled(guild.name), filled(guild.rank)
        if guildName then
            guildName = crop(guildName, TRP3_TooltipCroppingConstants.GuildName)
            rank = crop(rank or loc.DEFAULT_GUILD_RANK, TRP3_TooltipCroppingConstants.GuildRank)
            pair(GUILD, loc.REG_TT_GUILD:format(rank, guildName))
        end
    end
    local profileID = player:GetProfileID()
    if ns.shows("relation") and not isSelf and profileID then
        local relations = register.relation
        local relation = relations.getRelation(profileID)
        if relation and relation.id ~= "NONE" then
            local color = rgb(relations.getColor(relation)) or secondary
            if ns.trpValue("tooltip_char_relation_line", 2) == RELATION_FULL then
                rows[#rows + 1] = { relations.getRelationTooltipText(profileID, profile), color = color }
            else
                pair(loc.REG_RELATION, relations.getRelationText(profileID), color)
            end
        end
    end
    if ns.shows("pronouns") then
        local pronouns = filled(player:GetCustomPronouns())
        if pronouns then
            pair(loc.REG_PLAYER_MISC_PRESET_PRONOUNS, crop(pronouns, TRP3_TooltipCroppingConstants.Pronouns))
        end
    end
    if ns.shows("voice") then
        local voice = filled(player:GetCustomVoiceReference())
        if voice then
            pair(loc.REG_PLAYER_MISC_PRESET_VOICE_REFERENCE,
                crop(voice, TRP3_TooltipCroppingConstants.VoiceReference))
        end
    end
    if ns.shows("zone") and not isSelf then
        local map = C_Map.GetBestMapForUnit(unit)
        if map and not ns.isSecret(map) and map ~= C_Map.GetBestMapForUnit("player") then
            local info = C_Map.GetMapInfo(map)
            if info then pair(loc.REG_TT_ZONE, info.name) end
        end
    end

    addGlances(rows, profile.misc and profile.misc.PE, main, secondary)

    local currently, ooc = filled(status.CU), filled(status.CO)
    if currently and ns.shows("currently") then paragraph(loc.DB_STATUS_CURRENTLY, currently) end
    if ooc and ns.shows("ooc") then paragraph(loc.DB_STATUS_CURRENTLY_OOC, ooc) end

    if ns.shows("mounts") then addMount(rows, id, unit, main) end

    local icons = {}
    if ns.shows("notes") then
        if not isSelf and register.ui.shouldShowUnreadAboutIcon(profile) then icons[#icons + 1] = UNREAD_ICON end
        if player:GetCharacterSpecificNotes() or player:GetAccountWideNotes() then icons[#icons + 1] = NOTES_ICON end
        if player:IsWalkupFriendly() then icons[#icons + 1] = WALKUP_ICON end
    end
    local client = ns.shows("client") and clientText(id) or nil
    if #icons > 0 or client then
        rows[#rows + 1] = {}
        rows[#rows + 1] = { #icons > 0 and table.concat(icons, " ") or " ", client, color = main, rightColor = main }
    end
    return view
end

local function companionView(fullID)
    local loc = TRP3_API.loc
    local ownerID, companionID = TRP3_API.utils.str.companionIDToInfo(fullID)
    if not companionID then return end
    if TRP3_API.register.isIDIgnored(ownerID) then return end
    local isMine = ownerID == TRP3_API.globals.player_id
    local profile
    if isMine then
        profile = TRP3_API.companions.player.getCompanionProfile(companionID)
    else
        profile = TRP3_API.companions.register.getCompanionProfile(fullID)
    end
    local data = profile and profile.data
    if not data then return end

    local view = { name = companionName(data), rows = {} }
    if companionShows("title") and filled(data.TI) then view.rows[1] = titleRow(data.TI) end
    if companionShows("owner") and hasProfile(ownerID)
        and not TRP3_API.register.unitIDIsFilteredForMatureContent(ownerID) then
        local owner = AddOn_TotalRP3.Player.CreateFromCharacterID(ownerID)
        local color = usesCustomColors() and owner:GetCustomColorForDisplay()
        local ownerName = crop(owner:GetRoleplayingName(), TRP3_TooltipCroppingConstants.Name)
        if color then ownerName = color:WrapTextInColorCode(ownerName) end
        view.rows[#view.rows + 1] = { loc.REG_COMPANION_TF_OWNER:format(ownerName),
            color = configColor("tooltip_main_color", "ffffff") }
    end
    addGlances(view.rows, profile.PE, configColor("tooltip_main_color", "ffffff"),
        configColor("tooltip_secondary_color", "ffc000"))
    if not isMine and data.read == false and companionShows("notif") then
        view.rows[#view.rows + 1] = { UNREAD_ICON }
    end
    return view
end

-- Nil when there is nothing to show for the unit.
function ns.viewFor(unit)
    local id, kind = TRP3_API.register.getUnitID(unit)
    if ns.isSecret(id) or not id then return end
    local types = AddOn_TotalRP3.Enums.UNIT_TYPE
    if kind == types.CHARACTER then
        return characterView(id, unit)
    elseif (kind == types.PET or kind == types.BATTLE_PET) and ns.shows("pets") then
        return companionView(id)
    end
end
