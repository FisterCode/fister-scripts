# fister-headunit

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

Touchscreen head units that are fitted to cars as an item.

- **Music and video:** YouTube music and video with one shared queue for everyone in the car. People outside hear it too, louder with the doors or windows open.
- **Playlists:** each player keeps their own.
- **Autopilot:** an add-on module. The car drives itself to a spot picked on the map, the map waypoint, or the nearest fuel. Steer, brake or accelerate to take back control.
- **Car info and controls:** fuel and range, lights, doors and windows, and lap and 0-60 timers with a best for each car.
- **Automations:** for example "when it gets dark, lights on" or "when fuel is low, route to a pump".
- **Fitting:** mechanics fit and remove units. Players can fit their own when no mechanic is on duty, and autopilot needs a mechanic.
- **Stealing:** thieves can pry the stereo out of parked cars. Every unit has a serial, and stolen ones are flagged when refitted.
- **Admin panel (`/headunitadmin`):** sellers placed in game, prices, rules, factory-fitted models and every fitted car.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)

**Supported scripts:**

| | Supported |
|---|---|
| Framework | Qbox, QBCore, ESX, ox_core, ND_Core, or none |
| Inventory | ox_inventory, qb-inventory, ps-inventory, qs-inventory, ESX's own |
| Target | ox_target, qb-target, or an [E] prompt when neither runs |
| Placing sellers | object_gizmo if you run it, otherwise place by looking |

## Install

1. Put `fister-headunit` in your resources folder and add `ensure fister-headunit` after ox_lib and oxmysql. The database tables are made on first start.
2. Add the two items from `install/items.lua` to your inventory.
3. Give admins the panel: `add_ace group.admin admin allow` (or change `Config.AdminAce`).
4. Place a seller in `/headunitadmin`.

## Config

`shared/config.lua` (most of it can also be changed in `/headunitadmin`):

- **Mechanics:** on Qbox and QBCore any job with `type = 'mechanic'` counts. On ESX and others, list the jobs in `Config.MechanicJobs`.
- **Police calls:** set `Config.PoliceAlert = function(src, coords, street, plate) ... end` to send the break-in call to your dispatch. Without it, police on duty get a notice and a map blip.
- **The map:** with [fister-map](../fister-map) running, the map is a satellite picture (`Config.Map.tiles = 'auto'`, the default). Or set `Config.Map.tiles` to any GTA map tile set with `{z}`, `{x}` and `{y}`. Without tiles, the map shows a coordinate grid, and the waypoint and fuel buttons work the same.
- **The radio button** on the screen opens [fister-radio](fister-radio.md) if you run it.

## Commands

| Command | Who | What |
|---|---|---|
| F6 / `/headunit` | in a car with a unit | open the screen |
| `/headunitadmin` | admins | the admin panel |
| `/fitheadunit [autopilot]` | admins | fit one to the car you're in |
| `/removeheadunit` | admins | take it out |

## Credits

- [Leaflet](https://leafletjs.com) (BSD 2-Clause): the map. Licence text is in `licenses`.
