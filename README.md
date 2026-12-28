# Logs, an app for WoW Mobile

What you pressed in a boss fight, next to a player who did it better, and what to change. An app for
[WoW Mobile](https://github.com/boyaloxer/wow-mobile) in WoW Forever, and an addon of its own.

- **What to change:** each fight starts with advice in plain words: a buff that fell off, a cooldown used late or not again, an ability
  you forgot, a pause. A click shows you the moment.
- **The timeline:** the fight runs down the phone, your abilities on one side and theirs on the other.
- **Anyone:** look up other players, see how they do on each boss, and hold their fight against yours.

**It shows made-up sample raids for now.** Real ones will come from Warcraft Logs through the WoW Mobile Phone Charger, with your own key.

## For developers

`Data.lua` describes the file the charger will write, and works the advice out from it; `Logs.lua` is what you see.
`python3 tools/test.py [folder]` checks it in the phone's simulated game, with `wow-mobile` beside this folder.

Not made or endorsed by Warcraft Logs. GPL-2.0-only.
