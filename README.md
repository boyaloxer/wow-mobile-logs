# WoW Mobile: Logs

Warcraft Logs, in the game. An app for [WoW Mobile](https://github.com/boyaloxer/wow-mobile), in World of Warcraft: Forever.

![Logs: the rankings of a boss, and one fight](docs/logs.jpg)

- **You and your guild.** Best and median on every boss, All Stars, and how your guild's members rank.
- **Rankings.** Damage, healing and speed for every boss.
- **Search.** Any player or guild.
- **Fights.** Everybody who was there: parses, damage, healing and damage taken.
- **The timeline.** Every cast, buff and boss ability of a fight, from left to right.

## Install

1. Install [WoW Mobile](https://github.com/boyaloxer/wow-mobile).
2. Press **Code**, then **Download ZIP**. Put the folder from it in `World of Warcraft/_forever_/Interface/AddOns` and rename it to `WoWMobile_Logs`.
3. Get the [Charging Dock (WoW Mobile Companion App)](https://github.com/boyaloxer/wow-mobile-charging-dock), a small program for Windows and Mac. An
   addon can't go online, so the dock brings the logs. **[Download the latest release](https://github.com/boyaloxer/wow-mobile-charging-dock/releases/latest)** (the dock runs on a Mac, but Logs has not been tried there yet).
4. Give it your Warcraft Logs key, as below, then restart the game.

Your own page, your guild and the rankings come by themselves. For anything else press **Get it**, then **Check**. **Update**, at the top of a page, gets its newest logs.

## Your Warcraft Logs key

It's free, and takes a minute.

1. Sign in and open **[forever.warcraftlogs.com/api/clients](https://forever.warcraftlogs.com/api/clients)**.
2. Press **Create Client**. Any name works, the redirect URL can be `http://localhost`, and "Public Client" stays unchecked.
3. Copy the **client secret** right away. **It is only shown this once.** Lost it? Create a new client.
4. Copy the **client ID** too, the long code with dashes. It isn't the client's name.
5. In the Charging Dock open **Logs**, press **Allow**, then **Add API key**, and paste both.

The "V1 client key" in your Warcraft Logs profile is an older kind and doesn't work here. Your key stays on your computer: don't post it or send it to anybody.

## For developers

`python3 tools/test.py` runs the app in a simulated game. It needs [wow-mobile](https://github.com/boyaloxer/wow-mobile) in the folder beside this one.
`Data.lua` describes the file the app reads.

## License

Copyright (C) 2026 boyaloxer. Free software under the [GPL-2.0-only](LICENSE).

Forks are welcome. The license asks you to keep the copyright notices, say what you changed, and share your version's source under the same license.
Please also link back here and give your version a name and an icon of its own, so nobody mistakes it for this one.

Data by [Warcraft Logs](https://www.warcraftlogs.com). Not affiliated with Warcraft Logs or Blizzard Entertainment.
