# fister-firerescue

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

An open fire & rescue job. Anyone can walk into a fire station, clock on, take a rig and get paid for each fire they help put out. No framework job is needed.

- **Fires spread:** they spread flame by flame, and reignite if they aren't soaked properly.
- **Fire types:** bin, vehicle, electrical, fuel, structure, indoor and grass fires, plus a **daily wildfire**.
- **Equipment:**
  - A 40 m hose with stream, fog and foam (foam on engines only)
  - Hydrants that refill the rig
  - The `firetruk` roof cannon
  - Air cylinders for breathing apparatus
  - Extinguishers
- **Pager:** respond (sets the GPS) or ignore. Casualties in structure fires can be brought out for EMS.
- **When nobody is on duty:**
  - Fires are rare and small.
  - An NPC crew turns up and deals with them, or they burn themselves out.
  - With firefighters on duty, calls come more often, and bigger fire types unlock with 3+ on duty.
- **Pay that can't be farmed:**
  - Pay is split by how much water each person put on the fire, and under 10% is unpaid.
  - Each flame counts once, so letting a fire grow doesn't pay more.
  - There's an hourly cap.
  - Player-started fires never pay, and police get a "possible arson" alert.
  - Going AFK clocks you off.
- **In-game setup panel (`/firesetup`):** stations, bays, return point, air refill, vehicles, uniforms, fire spots, a fire map with wildfire zones, frequency, pay rates, live fires and the road scan.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)

**Optional**

| What | With it |
|---|---|
| Qbox, QBCore, ESX, ox_core, ND_Core | deposit and pay go to the bank (without one: the ox_inventory money item) |
| ox_target or qb-target | target options (without either: an [E] prompt) |
| ox_inventory | the extinguisher is an inventory item (without it: given to the ped) |
| object_gizmo | fine placement in `/firesetup` (without it: place by looking) |
| [fister-weather](fister-weather.md) | heatwaves raise the call rate, rain lowers it, storm power cuts can start electrical fires, wildfire warnings on the Weather app |
| [fister-access](../fister-access) | "tap instead of hold" for the hose and cannon, and text size / colour settings in the job's screens |

## Install

1. Put `fister-firerescue` in your resources folder and add `ensure fister-firerescue` after ox_lib.
2. Give admins the setup panel: `add_ace group.admin fister-firerescue.admin allow` (anyone with the `admin` ace has it already).
3. Optional, in `shared/config.lua`:
   - `Config.Dispatch`: send EMS and police alerts to your dispatch script.
   - `Config.MapTiles`: the fire map's picture. `'auto'` (the default) uses [fister-map](../fister-map) when it's running, or set any GTA map tile set.
   - `Config.GiveKeys`: your vehicle keys script.

## First-time setup (in game, `/firesetup`)

1. **Road points:** Road points › Record. It scans the map in a few minutes. NPC trucks and roadside car and bin fires need it. Only run it again after adding a map with new roads.
2. **Station:** stand where the locker ped should be, then press + New station here. Then set up:
   - **Vehicle bay:** stand on each parking space › + Add bay here.
   - **Vehicle return:** stand in the forecourt › Place here, and set the radius.
   - **Air refill:** an optional point to change breathing apparatus cylinders.
   - **Vehicles:** spawn name (`firetruk` or an add-on), label, and how many can be out. Engine = pumper with foam, Brush = smaller tank.
   - Press SAVE STATION.
3. **Uniforms:** dress in the uniform › Uniforms › Save what I'm wearing. Do it once as a male and once as a female character for each gear type.
4. **Fire spawn spots:** house, indoor, grass and fuel fires only start at spots you add. Add them standing there, or drop them on the fire map. Car, bin and electrical fires use the road points.
5. **Daily wildfire:** draw one or more wildfire zones on the fire map, then set the time window in Fire frequency.
6. **Pay rates:** set what suits your server's economy.

## How it plays

- **Locker ped:** pick gear and a vehicle, then clock on. A deposit comes off the bank and goes back when the rig is parked in the return area.
- **Pager:** [E] respond, [G] ignore.
- **At the rig:** Take hose, Put hose away, Change air cylinder, Check tank.
- **Hose:** hold [LMB] to spray, [X] for stream / fog / foam, [G] to put it down.
- **Hydrant:** hook your rig up to refill the tank.
- **Extinguisher:** anyone can use one, but only firefighters on duty are paid.

## The daily wildfire

- **When:** once a day at a random time inside the window, by default 18:00 to 23:59 on the server's clock. Set `Config.Wildfire.clock = 'uk'` for UK time wherever the server is hosted.
- **Size:** up to 60 flames. In clear weather two crews take about 15 minutes. In a heatwave it needs 3+ crews and around half an hour.
- **With nobody on duty:** it rages for 30 minutes, then dies down with no pay.
- **Warnings:** everyone gets phone warnings through fister-weather's Weather app, or a notification without it. Everyone sees the wildfire area on the map, and the smoke from 1.5 km away.
- **Performance (resmon):** each player's game only draws the nearest 24 flames in full, and the rest is smoke.

## For other scripts

```lua
-- server: start a fire (type = a key of Config.Types). Returns the incident id.
exports['fister-firerescue']:StartFire('car', vector3(x, y, z), 'Street name')
```

Rigs carry the vehicle state bag `fireRig`, and firefighters on duty carry the player state bag `fireDuty`.

## Files it writes

`data/stations.json`, `data/spots.json`, `data/nodes.json`, `data/outfits.json`, `data/settings.json`. Back these up with the rest of your server.

## Credits

- [Leaflet](https://leafletjs.com) (BSD 2-Clause): the fire map
- IBM Plex fonts (SIL Open Font License)

Licence texts are in `licenses`.
