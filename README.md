# WoW Mobile: Logs

Warcraft Logs on your phone, for World of Warcraft: Forever. An app for [WoW Mobile](https://github.com/boyaloxer/wow-mobile).

- **Rankings**: damage, healing and speed for every boss. This is the first page, with the search on top.
- **Search** for any player or guild.
- **Guilds**: where they stand, their logs, and every pull of a boss.
- **Players**: best and median on each boss, All Stars, and every parse they had.
- **Fights**: everybody who was there, with their parse, damage, healing and damage taken.
- **One player in a fight**: damage by ability, buffs and casts.
- **The timeline**: every cast, what it left running, the buffs and what the boss did, from left to right. Drag it, zoom in,
  point at a cast to read it, or press **Wide** to see the whole fight on the phone turned sideways.

The data is by [Warcraft Logs](https://www.warcraftlogs.com). An addon can't go online, so the
[WoW Mobile Phone Charger](https://github.com/boyaloxer/wow-mobile-market/tree/main/charger) brings it, with your own free API key. Your own
page and the rankings come by themselves. For anything else press **Get it**, then **Check**: that reloads the screen, the charger gets
it, and a few seconds later it is on your phone.

## Install

Put the folder `WoWMobile_Logs` in `Interface/AddOns`, beside `WoWMobile` (3.0.0-alpha14 or newer).

## For developers

`Data.lua` says what is in the file the app reads (`WoWMobile_LogsData`). `tools/sampler` gets one of everything from the API with your key,
and `tools/convert.py` turns that into the file. `tools/test.py` runs the checks in the phone's simulated WoW.

GPL-2.0-only. Not affiliated with Warcraft Logs or Blizzard Entertainment.
