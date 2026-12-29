# fister-radio

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

A real internet car radio in place of GTA's stations. Everyone in the car hears the same station, and the player's volume, presets and favourites are saved on their own PC.

- **Hand-picked lists:** a tab of your own stations, checked by hand. It comes with a Northern Ireland list as an example.
- **Any station in a country:** search by name or genre from the free [Radio Browser](https://www.radio-browser.info) directory.
- **Six presets** (hold a button to save one) and up to 40 favourites.
- **Who can change it:** only the driver and front passenger can change the station. Changes have a short cooldown so they can't be spammed.
- **Quieter for other audio:** it turns down while the pause menu is open, and goes silent while fister-director is filming.
- **Works with fister-headunit:** if a head unit is playing in the car, the radio stays quiet until it stops.

## Requirements

None. Works with any framework, or none.

## Install

1. Put `fister-radio` in your resources folder and add `ensure fister-radio`.
2. Players press **Q** in a vehicle (they can rebind it in Settings > Key Bindings > FiveM).

## Config

`config.lua`:

- `Config.Brand` is the name on the faceplate.
- `Config.Tabs` sets the tabs, in order. A tab is one of these:
  - a hand-picked list (`stations = { ... }`)
  - a country (`country = 'GB'`)
  - every country above it (`all = true`)

  Hand-picked stations show first when a search in their country matches them.
- Other settings: volume, cooldown, which vehicle classes have no radio, and whether a head unit takes priority.

For a quiet moment in your own script, set `LocalPlayer.state:set('radioMute', true, false)` on the client.

## Credits

- [hls.js](https://github.com/video-dev/hls.js) (Apache 2.0): plays HLS streams. Licence text is in `licenses`.
- Station search by [Radio Browser](https://www.radio-browser.info), a free community directory.
