# Logs, an app for WoW Mobile

How your raids went, on your phone in WoW Forever. An app for [WoW Mobile](https://github.com/boyaloxer/wow-mobile), and an addon of its own.

- **Your raids:** your best parse on every boss, whether you are getting better, and which boss to work on next.
- **A boss:** every kill, with your best, what you usually get and your fastest.
- **Raid nights:** evening by evening, with a link to the full report.

**It shows made-up sample raids for now.** Real ones will come from Warcraft Logs through the WoW Mobile Phone Charger: only your own
character, with your own key.

## For developers

`Data.lua` describes the file the charger will write and works everything out from it; `Logs.lua` is what you see.
`python3 tools/test.py [folder]` checks it in the phone's simulated game, with `wow-mobile` beside this folder.

Not made or endorsed by Warcraft Logs. GPL-2.0-only.
