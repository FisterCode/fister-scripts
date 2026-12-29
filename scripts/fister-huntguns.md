# fister-huntguns

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

The rifle and shotgun for `fister-backcountry`: `WEAPON_HUNTRIFLE` (Hunter 700) and `WEAPON_HUNTSHOTGUN` (Field Shotgun), with their own ammo. They are separate weapons, so the normal sniper rifle and double-barrel are left alone, and fister-backcountry makes them harmless to players.

They use the GTA sniper rifle and double-barrel models, so they work straight away. To use your own models, put them in a `stream/` folder and change `<Model>` in `meta/weapons_hunt.meta` and `meta/weaponcomponents_hunt.meta`.

`ensure fister-huntguns` before `fister-backcountry`. The ox_inventory entries are in `fister-backcountry/install/weapons_snippet.lua`.
