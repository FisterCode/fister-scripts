# fister-guard

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

A staff panel for catching cheats and exploits. It doesn't ban anyone on its own: it records what happens in your city and puts the players worth a look at the top of a review queue, with the reasons.

- **Item trail:** every item made, bought, crafted or moved between players, stashes and drops, with where it came from.
- **Copied weapons:** two weapons with the same serial number are flagged.
- **Rare items:** items that should only come from your store or staff, turning up from anywhere else.
- **Money:** every cash and bank change with its reason. Payouts far above what that reason normally pays are flagged. The normal amount is learned from your own city.
- **Combat:** each player's headshot rate and kills per hour compared with everyone else on your server over 30 days.
- **Linked accounts:** accounts on the same PC (hardware tokens, Rockstar account) or the same internet, and new accounts on a banned player's PC.
- **Anti-cheat flags:** detections from your anti-cheat are added to the player's record. Flags while a player is still loading in count for much less.
- **Staff actions:** clear, watch, notes, ban and unban, all logged.

## Requirements
- oxmysql
- Any framework, or none. Detected automatically:

| | Characters | Money tracked automatically | Items tracked automatically |
|---|---|---|---|
| Qbox / QBCore | yes | yes | with ox_inventory (full trail) or qb-inventory (copied-weapon scan) |
| ESX, ox_core, ND | yes | use the Money export | with ox_inventory |
| No framework | FiveM name only | use the Money export | with ox_inventory |

## Install
1. Drop `fister-guard` into your resources and `ensure fister-guard` after oxmysql (and after your framework and inventory).
2. Permissions in `server.cfg`:
   ```
   add_ace group.moderator fister-guard.view allow
   add_ace group.admin fister-guard.act allow
   add_ace group.admin fister-guard.staff allow
   ```
   `view` opens the panel, `act` can clear, watch, note and ban, `staff` is never scored (still recorded).
3. Tables are created on first start.

## Commands
| Command | What it does |
|---|---|
| `/guard` | Opens the panel at the review queue |
| `/itemhistory <id or name>` | Opens a player |
| `/moneyhistory [id]` | The city's money, or one player's |
| `/whohas <item or serial>` | Who holds an item, and where every copy came from |

Names can be changed in `config.lua`.

## Bans
The Ban button uses, in this order:
1. `Config.Ban` if you set one (your own ban system).
2. RTX Anticheat, if it's running.
3. Its own ban list: the player's license, Rockstar account, Discord, FiveM account and hardware tokens (never their IP). Banned players are refused when they connect, new accounts on the same PC included. Offline players can be banned, and the panel has an Unban button.

## Store items (optional)
List items that should only come from your store or staff in `Config.Rare`, and the resources allowed to give them in `Config.RareOk`. Anything else that hands one out is flagged.

## ox_inventory: naming the script that made each item (optional)
Without this, items made by a script show as "staff". With it, the panel names the script.
```
# secrets.cfg
set fister_guard_key "a long random password"
# ox.cfg
set ox:logger "loki"
set loki:endpoint "http://127.0.0.1:30120/fister-guard"
set loki:user "guard"
set loki:password "the same long random password"
```
Only requests from the server itself, with the password, are accepted.

## Exports
Server:
```lua
-- your anti-cheat reports a detection (action: 'ban', 'kick', 'alert' or 'log')
exports['fister-guard']:Flag(source, 'noclip', 'kick', 'optional details')

-- money on frameworks that don't announce it (action: 'add' or 'remove')
exports['fister-guard']:Money(source, 'bank', 2500, 'add', 'delivery job')

-- an item made, on inventories other than ox_inventory
exports['fister-guard']:Item(source, 'WEAPON_PISTOL', 1, 'SERIAL123', 'my_shop')
```

## Privacy
IP addresses are never stored, only a scrambled form that can be compared. Change the salt with `set fister_guard_salt "something random"`. Old records are deleted after `Config.KeepDays` (90 days).
