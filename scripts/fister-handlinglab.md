# fister-handlinglab

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

A handling editor for staff, built to be used in game while you drive. Heavily inspired by JG Scripts.

- **Editor**: every useful handling value in plain words. It says what each one does, what raising or lowering it feels like, and the usual range. Values that change the car straight away do so as you drag.
- **Quick tune**: seven sliders (acceleration, top speed, grip, braking, balance, ride height, weight) and presets (street, pursuit, drag, drift, off-road).
- **Flags**: `strHandlingFlags` as switches, with the hex value for handling.meta.
- **Stock / your tune switch**: drive the same car back to back.
- **Telemetry** (F7): 0–100, 0–60 mph, quarter mile, 100–0 braking, top speed, tyre slip, g-meter, and a speed trace against your last run.
- **Test track**: drag, braking, top speed, skidpad and slalom from fixed start points, with leaderboards per class.
- **Apply to**: this plate, every car of the model (like editing handling.meta, with no restart), a job fleet (only while someone on that job drives), or just for now.
- **Showroom spec**: parts (and optionally a tune) that come fitted on a model. They show on dealership display cars and test drives, and stay on the car when someone buys it.
- **Profiles** with share codes, a **history** with one-click roll back, a Discord log, and export to handling.meta, Lua or JSON.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)

Works with Qbox, QBCore, ESX, ox_core, ND_Core, or no framework. Tables are created on first start.

## Install

1. Drop `fister-handlinglab` into your resources and `ensure` it after ox_lib and oxmysql.
2. Give staff access. Either use an ace:
   ```
   add_ace group.admin admin allow
   ```
   or add the group names your framework uses to `Config.AdminGroups` (default `admin`, `god`, `superadmin`).
3. Get in the driver's seat and type `/hlab`.

## Dealerships

A showroom spec works with any dealership script, because it doesn't need to hook into the dealership:

- **Display and preview cars** are dressed if they're local (non-networked) cars and either have one of the plates in `Config.Dealerships.plates` or are inside one of `Config.Dealerships.zones`. The zones cover the usual spots for qbx/qb-vehicleshop, esx_vehicleshop, jg-dealerships, okokVehicleShop and Quasar. Add your own dealership with `{ coords = vec3(x, y, z), radius = 40.0 }`.
- **Test drives**: a car nobody owns gets the parts when someone gets in it inside a dealership zone. Job cars, rentals and traffic elsewhere stay stock.
- **Bought cars**: the first time the new owner gets in, the parts are fitted and saved to the car in your garage table, so they come back out of any garage. Cars people already owned when the spec was saved keep their own look.

The garage table is found automatically: `player_vehicles` (Qbox, QBCore) or `owned_vehicles` (ESX). For anything else, set `Config.Garage`:

```lua
Config.Garage = { table = 'my_cars', plate = 'plate', props = 'mods', model = 'vehicle' }
```

If your dealership spawns cars in a way the zones don't catch, it can call these directly:

```lua
-- client: fit a model's showroom parts to a car
exports['fister-handlinglab']:dressVehicle(vehicle)
-- client or server: the parts a model ships with (ox_lib vehicle properties), or nil
exports['fister-handlinglab']:getShowroomSpec('sultan')
-- server: fit and save the spec on a car someone just bought, without waiting for them to get in
exports['fister-handlinglab']:fitShowroomSpec(source, NetworkGetNetworkIdFromEntity(vehicle))
```

## What changes when

- Values marked **works now** change the car as you edit, and are saved to a plate, fleet or model.
- Weight, gears, top speed limit, slide angle, balance point, rotation weight, the front/rear shares and the flags are read by GTA when a car is **created**. Save them to every car of the model and they show on cars spawned after that, with no restart. The panel marks these.
- GTA keeps each front/rear share as two numbers in memory. The lab writes both halves together. If a game build doesn't let scripts reach the rear half, the panel says so and those shares go in the export instead.
- For a model tune the lab needs the car's `handlingName`. Base cars use their spawn name. For an add-on car with a different handlingName, type it in the Apply tab.

## Commands and keys

| | |
|---|---|
| `/hlab` | open the lab (driver's seat) |
| `/hlabtele` or F7 | show or hide the telemetry strip |
| Page Down | reset the telemetry run |
| `/hlabstop` | cancel a test-track run |

Keys can be changed in GTA settings, Key Bindings, FiveM.

## Licences

Archivo font: SIL Open Font License 1.1 (`licenses/Archivo-OFL.txt`).
