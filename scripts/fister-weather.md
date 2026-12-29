# fister-weather

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

Weather that changes by area instead of one sky for the whole map, with a Weather phone app to go with it.

- **Seven zones** (Los Santos, Vinewood Hills, Sandy Shores, Grapeseed, Paleto Bay, Mount Chiliad, coast and countryside). Each zone has its own forecast and its own weather mix by month. Weather blends in as you drive from one zone into the next.
- **Moving storms** start on the coast and travel inland zone by zone. Lightning can cut the power in a zone for a few minutes.
- **Other events:** hurricanes with rough seas, desert sandstorms, heatwaves, snow on Chiliad in winter, fog banks and Christmas snow.
- **Black ice:** in snow, short patches where tyres lose grip at speed.
- **Tsunami before restarts:** with txAdmin's scheduled restarts, the sea rises over the last minutes before a restart. It can be switched off.
- **Admin panel (`/weatheradmin`):** a map of the zones, an 8-hour forecast, holds, events and options. Admins can redraw the zone shapes on the map.
- **Weather phone app:** a forecast for where you are, the weather in each region, and amber and yellow warnings. It sends notifications for storms and power cuts.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)

No framework is needed. The app item works with Qbox, QBCore, ESX and ox_inventory.

## Install

1. Put `fister-weather` in your resources folder and add `ensure fister-weather` after `ox_lib`.
2. Let admins open the panel: `add_ace group.admin command.weatheradmin allow`
3. Turn off weather changes in any other weather script you run. It can keep the clock (see below).

## The phone app

The app is added by itself to:

| Phone | |
|---|---|
| lb-phone | added as an app, with notifications |
| qs-smartphone | added as an app |
| 17mov_Phone | added as an app |

**Any other phone, or no phone script:** players open the app with `/weather`, an optional key, or an optional item (`Config.App` in `config_app.lua`). It shows as a phone in their hand. Esc closes it.

To open it from your own phone's app button, call this on the client:

```lua
exports['fister-weather']:OpenApp()
```

To open it with an ox_inventory item, add this to the item:

```lua
client = { export = 'fister-weather.useApp' }
```

On QBCore, Qbox (without ox_inventory) and ESX, set `Config.App.item` to the item name.

## The clock

`Config.Clock.mode = 'auto'` (the default) leaves the clock to a time script you already run: Renewed-Weathersync, qb-weathersync, cd_easytime, vSync and others listed in the config. If none is running, fister-weather keeps everyone's clock in sync itself and adds `/time <hour> [minute]` and `/freezetime`.

Renewed-Weathersync can run alongside it. It keeps the clock, `/blackout` and house interiors, and a weather set from its menu holds every zone until you clear it.

## The map

The admin panel and the app's Regions tab show a satellite map when [fister-map](../fister-map) is running (`Config.Map.tiles = 'auto'`, the default). To use another GTA map tile set instead, set `Config.Map.tiles` to an address with `{z}`, `{x}` and `{y}` in it, such as a CAD or MDT map's tiles. With no tiles, the zones are drawn on a coordinate grid, and everything still works.

## Exports

Server:

```lua
exports['fister-weather']:GetZoneAt(x, y)          -- zone id at a position
exports['fister-weather']:GetPlayerZone(source)    -- zone id the player is in
exports['fister-weather']:GetZoneWeather(zone)     -- weather, and where it came from
exports['fister-weather']:GetForecast(zone)        -- the next 8 hours
exports['fister-weather']:IsPowerCut(zone)
exports['fister-weather']:SetZoneLock(zone, weather) -- nil to hand it back to the forecast
exports['fister-weather']:StartStorm('storm' or 'hurricane')
exports['fister-weather']:GetTime()                -- hour, minute (only when it keeps the clock)
```

Client:

```lua
exports['fister-weather']:GetZone()
exports['fister-weather']:GetWeather()
exports['fister-weather']:Pause(true / false) -- step aside while your script needs the sky
exports['fister-weather']:OpenApp()
exports['fister-weather']:CloseApp()
```

Events: `fister-weather:changed`, `fister-weather:stormStarted`, `fister-weather:powerCut`, `fister-weather:powerRestored` (server), and `fister-weather:zoneChanged` (client).

## Commands

| Command | Who | What |
|---|---|---|
| `/weatheradmin` | ace `command.weatheradmin` | the admin panel |
| `/weatherzone <zone> <weather or off>` | group.admin | hold a zone on a weather |
| `/weatherstorm [hurricane]` | group.admin | send a storm in from the coast |
| `/weatherclear` | group.admin | drop a weather another script set |
| `/weather` | everyone | the Weather app |

## Credits

- [Leaflet](https://leafletjs.com) (BSD 2-Clause): the map
- Inter, Montserrat and Roboto fonts (SIL Open Font License)

Licence texts are in the `licenses` folder.
