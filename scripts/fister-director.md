# fister-director

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

A staff tool for making trailers and promo videos for your server, in game. Drop ready-made scenes anywhere in the city, frame them with camera paths, add titles, and roll a take with a clean feed. Record with OBS, Medal or anything else: nothing else needs to run.

- **47 ready-made scenes** across police, EMS, crime and city life: traffic stops, felony stops, pursuits, crash scenes, drug deals, robberies, street life, weddings and more. Each is a cast of NPCs, vehicles and props with timed actions.
- **Your own fleet:** set your police, EMS and fire vehicles and peds in `config.lua`. On servers running NANO's police and EMS jobs, the department vehicles, liveries and grade uniforms are read straight from those jobs.
- **Cameras:** free cam, camera paths with up to 9 shots, slow motion, cinema bars (1.85, 2.39, 2.76).
- **Look:** time of day, weather and film filters, on the director's screen only. Pauses Renewed-Weathersync and qb-weathersync while it's open, and hands back afterwards.
- **Titles:** title cards, captions and end cards.
- **Clean feed:** while a take rolls it hides GTA's HUD, other players, the crosshair, ox_target prompts and the lb-phone, and mutes pma-voice radio and calls.
- **Safe:** staff only. Anything the director's NPCs shoot does no damage. A scene can't spawn more than the limits in the config, and everything it spawned is removed when the director closes it or leaves.
- **Saved scenes:** save, load and replay scenes. Kept in the database.

## Requirements
- ox_lib
- oxmysql
- Any framework, or none. On QBCore, Qbox and ESX, saved scenes show the character's name.

## Install
1. Drop `fister-director` into your resources and `ensure fister-director` after ox_lib and oxmysql.
2. Permissions in `server.cfg`. Admins with the `command` ace can always use it. To give it to others:
   ```
   add_ace group.moderator director.use allow
   ```
3. The table is created on first start.

Open it with `/director` (change the name in `config.lua`).

## Anti-cheats
Many anti-cheats flag lots of entities spawned in a few seconds. By default a scene spawns at a pace that stays under common limits (`Config.SpawnPace`). Staff with one of `Config.FastSpawnAces` spawn at full speed: add your anti-cheat's bypass ace there, or give `director.fastspawn`.

## Hiding your own HUD and chat
GTA's HUD is hidden for you. To hide a custom HUD, chat or notifications while a take rolls, have it watch either of these on the client:
```lua
LocalPlayer.state.directorClean          -- true while rolling
AddEventHandler('fister-director:clean', function(on) end)
exports['fister-director']:IsClean()
```
`LocalPlayer.state.directorMute` is true when music and radio should be quiet.

## For dispatch and crime scripts
Stop a scene being reported as a real crime:
```lua
-- server
local isSet = exports['fister-director']:IsFilmSet(coords, 120.0)
local busy = exports['fister-director']:IsDirecting(source)
-- any side
GlobalState.directorSets  -- list of { x, y, z } for every scene being filmed
```
