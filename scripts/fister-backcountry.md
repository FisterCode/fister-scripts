# fister-backcountry

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

Hunting from the Paleto lodge. Buy a licence and kill tags, read the wind, mask your scent and track animals with a thermal field guide. Harvest what you shoot, sell the meat and hides, mount your best heads at the taxidermist and chase three legendary animals each month. Poaching protected animals brings the rangers.

**Needs:** ox_lib, ox_inventory, ox_target, oxmysql and `fister-huntguns` (in this repo).
**Framework:** Qbox, QBCore, ESX, ox_core, ND_Core, or none. It finds yours by itself; set `Config.Framework` to force one. Without a framework, progress is saved per license and cash is the ox_inventory `money` item.

## Install
1. Put `fister-huntguns` and `fister-backcountry` in your resources and add, after your framework and the ox resources:
   ```
   ensure fister-huntguns
   ensure fister-backcountry
   ```
2. **Items:** paste `install/items_snippet.lua` into `ox_inventory/data/items.lua` (before the last `}`).
3. **Weapons:** paste the three parts of `install/weapons_snippet.lua` into the matching tables in `ox_inventory/data/weapons.lua` (Weapons, Components and Ammo).
4. **Item pictures:** copy `install/ox_inventory_images/*.png` into `ox_inventory/web/images/`.
5. Restart the server. The tables (`bc_hunters`, `bc_records`, `bc_legends`, `bc_mounts`, `bc_cams`) create themselves.

### Optional
- **Phone app:** with lb-phone running, a Backcountry app is added by itself (`Config.PhoneApp`). Set `Config.MapImage` to a picture of the GTA map for the hunting map.
- **Dispatch:** plug your own alerts into `Config.CustomDispatch`.

## Players
- `/hunting` opens the Backcountry app full screen.
- Third eye on a kill: **Tag**, **Harvest**, **Inspect**. Hold **ALT** to follow the blood trail of something you wounded.
- Hold the Hunter 700 and use `/customise` to fit a scope or suppressor in your hands (bind it to a key in GTA's settings).

## Staff (admin ace)
- `/bc_setpoint clerk|butcher|taxidermist` moves a lodge point to where you stand (saved).
- `/bc_legend old_chiliad|razorback|grey_ghost` spawns a legend next to you for testing.

## Economy
Prices are placeholders. While `Config.EconomyEnabled = false` only `Config.TestAce` can buy, sell or pay the taxidermist, so you can test before you open it up.

## Hooks for other scripts
- `fister-backcountry:harvested` (server event): `src, legendKey or nil, species` after a harvest, for your own rewards.

## Mounts
Whitetail heads go on the wall (the deer head prop is included), and legendary animals can be full mounts on the floor. Other animals can't be mounted. To add more wall heads, stream your own props and list them in `Config.HeadProps`.

## Credits
- Deer head wall mount: ["Deer Head"](https://sketchfab.com/3d-models/deer-head-cc4c4e400183457caad7df6cb58367e9) by Natalia Dyszy, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Scaled to life size and converted to a GTA prop.
- Field-guide thermal art made from free CC0 animal models by Quaternius.
