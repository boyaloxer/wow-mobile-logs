# WoW Mobile: Logs

Warcraft Logs on your phone, for World of Warcraft: Forever. An app for [WoW Mobile](https://github.com/boyaloxer/wow-mobile).

- **Rankings**: damage, healing and speed for every boss. This is the first page, with the search on top.
- **Search** for any player or guild.
- **Guilds**: how the members rank on each boss, where the guild stands, its logs, and every pull of a boss.
- **Players**: best and median on each boss, All Stars, and every parse they had.
- **Fights**: everybody who was there, with their parse, damage, healing and damage taken.
- **One player in a fight**: damage by ability, buffs and casts.
- **The timeline**: every cast, what it left running, the buffs and what the boss did, from left to right. Drag it, zoom in,
  point at a cast to read it, or press **Wide** to see the whole fight on the phone turned sideways.

The data is by [Warcraft Logs](https://www.warcraftlogs.com). An addon can't go online, so the
[Charging Dock (WoW Mobile Companion App)](https://github.com/boyaloxer/wow-mobile-market/tree/main/dock) brings it, with your own free API key. Your own
page and the rankings come by themselves. For anything else press **Get it**, then **Check**: that reloads the screen, the dock gets
it, and a few seconds later it is on your phone.

## Getting your Warcraft Logs key

A Warcraft Logs account is free, and so is the key. It is a **V2 client**, which has two parts: a client ID and a client secret.

1. Sign in and open **[forever.warcraftlogs.com/api/clients](https://forever.warcraftlogs.com/api/clients)**.
2. Press **Create Client**. Any name works. The redirect URL can be `http://localhost`. Leave "Public Client" unchecked.
3. Copy the **client secret** right away. **It is only shown this once.**
4. Copy the **client ID**, the long code with dashes. It stays visible on that page.
5. In the Charging Dock open **Logs**, press **Allow**, then **Add API key**, and paste both.

Good to know:

- Already have a client, but not its secret? The site can't show it again. Create a new client.
- The "V1 client name" and "V1 client key" in your profile are an older kind of key. They don't work here.
- The client's name isn't its ID.
- The key is yours alone. Don't post it or send it to anybody. The dock keeps it on your computer.

## Install

Put the folder `WoWMobile_Logs` in `Interface/AddOns`, beside `WoWMobile` (3.0.0-alpha15 or newer).

## For developers

`Data.lua` says what is in the file the app reads (`WoWMobile_LogsData`). `tools/sampler` gets one of everything from the API with your key,
and `tools/convert.py` turns that into the file. `tools/test.py` runs the checks in the phone's simulated WoW.

GPL-2.0-only. Not affiliated with Warcraft Logs or Blizzard Entertainment.
