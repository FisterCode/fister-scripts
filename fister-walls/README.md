# fister-walls

Invisible walls and blocked-off zones for FiveM, placed in game with a green box creator. Works on any server: QBCore, Qbox, ESX, ox_core or no framework at all. No other resources needed.

## Install
1. Drop the `fister-walls` folder into your resources.
2. In `server.cfg`:
   ```
   ensure fister-walls
   add_ace group.admin fister-walls.admin allow
   # optional: staff who can walk through walls but not edit them
   add_ace group.moderator fister-walls.bypass allow
   ```
3. Walls are saved to `fister-walls/zones.json` (created automatically) and load on every restart.

## Commands (admin)
| Command | What it does |
|---|---|
| `/wallcreate [label]` | Opens the green box creator |
| `/walldelete [id]` | Deletes that wall, or the nearest one within 10m if no id |
| `/walllist` | Lists all walls with ids |
| `/walls` | Shows or hides red outlines of existing walls |
| `/wallbypass` | Walk/drive through walls yourself (for testing / staff) |

Command names can be changed in `config.lua`.

## Creator controls
- **Aim** with the camera: the box follows where you look
- **Scroll** rotate · **Alt + Scroll** raise/lower
- **Up/Down** length · **Left/Right** width · **PgUp/PgDn** height
- **Q** thin-wall mode (snaps width to 0.4m for a single wall)
- **G** lock the box in place so you can walk around and check it
- **Shift** fine adjustment
- **Enter** save · **Backspace** cancel

A big box = nobody can get into that area. A thin box = a plain wall.

## Notifications
Messages use the chat box by default. To use your own notifications, set `Config.Notify` in `config.lua`, for example:
```lua
Config.Notify = function(msg) exports['ox_lib']:notify({ title = 'Walls', description = msg }) end
```

## Languages
Text lives in `locales/`. Copy `en.lua`, translate it, and set `Config.Locale`.

## Exports
Server:
```lua
local id = exports['fister-walls']:AddWall({ x = 100.0, y = 200.0, minZ = 29.0, maxZ = 35.0, length = 10.0, width = 0.4, heading = 90.0, label = 'Event fence' })
exports['fister-walls']:RemoveWall(id)
local walls = exports['fister-walls']:GetWalls()
```
Client:
```lua
local inside, id = exports['fister-walls']:IsInsideWall(GetEntityCoords(PlayerPedId()))
```

## How it works / limits
Each player's own game keeps their character (and the vehicle they drive) out of every box, pushing them back and stopping their speed into the wall, with extra checks so fast cars can't skip through. Because it's not a physical object:
- Bullets, thrown items and NPCs pass through.
- It's enforced on each player's game, so a modded client could ignore it.
