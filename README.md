# PrettyRP

A World of Warcraft: Forever addon that shows [Total RP 3](https://github.com/Total-RP/Total-RP-3) profiles inside [PrettyTooltip](https://github.com/FallenShard/PrettyTooltip)'s tooltips.

I found only one existing plugin doing the same, TRP3 Tooltip, and it depended on DaylightUI which I'm not using.

## What it shows

- **Header:** roleplay name in the profile's color, with its icon, short title and an [OOC] tag
- **Profile:** full title, custom race, class and guild, relation, pronouns, voice reference, zone, "At first glance" items, Currently and OOC text
- **Status:** unread description, notes and walk-up icons, and the player's roleplay addon and version
- **Pets and companions:** profile name, icon, title, owner and "At first glance" items
- **Mounts:** the mount's profile, on its rider's tooltip

Ignored characters and profiles caught by Total RP 3's mature filter stay hidden.

## Requirements

- PrettyTooltip, with its Players and NPCs panels on
- Total RP 3, with its own tooltip off (`/prettyrp trp3 off`)

PrettyRP stays off while "TRP3 Tooltip (DaylightUI Plugin)" is loaded, as both would add the same profile.

## Installation

Put the files in a folder named `PrettyRP` in `World of Warcraft/_forever_/Interface/AddOns/`, then restart the game. If you download the repository as a ZIP, rename the extracted `PrettyRP-main` folder to `PrettyRP`.

## Settings

Type `/prettyrp`, or open Options > AddOns > PrettyRP, to choose what to show. Changes apply the next time a tooltip opens.

Elements follow Total RP 3's own tooltip settings where it has one, until you change them here. The page's Defaults button makes them follow Total RP 3 again.

## Commands

| Command | What it does |
| --- | --- |
| `/prettyrp` | Opens the settings page |
| `/prettyrp list` | Lists every element and whether it is on |
| `/prettyrp <element>` | Switches an element on or off, such as `/prettyrp guild` |
| `/prettyrp reset` | Follows Total RP 3's settings again |
| `/prettyrp trp3 on` or `off` | Switches Total RP 3's own tooltip and reloads the interface |

Elements: `name`, `icon`, `title`, `fulltitle`, `raceclass`, `guild`, `relation`, `glances`, `currently`, `ooc`, `pronouns`, `voice`, `zone`, `notes`, `client`, `pets`, `mounts`.

## Known limits

- PrettyTooltip has no public way to change its header, so PrettyRP writes the roleplay name into the tooltip data PrettyTooltip reads. If a PrettyTooltip update breaks this, `/prettyrp name` moves the name into the lines below.
- If another addon makes PrettyTooltip load before PrettyRP, profile lines can appear one frame late.
- A player's target is shown with its game name, not its roleplay name.

## Credits

PrettyRP builds on two addons:

- **[Total RP 3](https://github.com/Total-RP/Total-RP-3)**, created by Telkostrasz and Ellypse, and developed by Solanya, Meorawr, Sælorable, Raenore and [other contributors](https://github.com/Total-RP/Total-RP-3/graphs/contributors)
- **[PrettyTooltip](https://github.com/FallenShard/PrettyTooltip)**, created by [FallenShard](https://github.com/FallenShard)

PrettyRP was written with [Claude](https://claude.com/claude-code), Anthropic's AI assistant.

## License

[MIT](LICENSE). PrettyRP is not affiliated with PrettyTooltip or Total RP 3 and includes no code or art from either.
