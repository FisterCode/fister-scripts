# fister-access

Accessibility and comfort settings for every player, in one menu: **/access**. Everything starts off, and each player turns on only what they need. Settings are saved per character and only change that player's own screen.

## What's in it

**Seeing**
- **Text size:** normal, large or extra large, for the menu, the on-screen alerts, and any page that supports it (see [For developers](#for-developers)).
- **Colour-blind colours:** red/green or blue/yellow, with a live preview. The alerts always use shapes and words as well as colour.
- **Dyslexia-friendly font.**
- **High contrast.**

**Hearing**
- **Deaf / hard of hearing tag:** shown above the player for others nearby, so they know to type or use /me. There's a test that shows your own tag.
- **Sound alerts on screen:** police sirens, ambulance and fire sirens, gunshots, horns and car alarms near you, shown as coloured glows on the side of the screen they come from. Words say which way (AHEAD, BEHIND YOU · LEFT and so on), how near, and whether a siren is closing in.
- **Talking indicator:** who is talking on your radio channel (by name, your own channel only), and that someone near you is talking. Nearby talkers only show which side they're on, never a name, so it can't be used to metagame.
- **/soundtest:** tries every alert anywhere, from any side, without needing a real siren.

**Comfort and seizure safety**
- **Flash protection** (photosensitive epilepsy): stops GTA's bright full-screen flashes, such as the taser, explosion flashes and celebration flashes. It also slows the menu's own alerts right down.
- **Soften emergency lights:** dims the glare around police, EMS and fire lights near you.
- **No camera shake:** explosions, crashes and gunfire stop shaking the view.
- **No drunk or high blur:** the screen stays clear. The stumbling from those scripts still happens.

**Controls**
- **Tap to sprint:** tap Shift to run, tap again to walk.
- **Auto-walk key:** one press and the character keeps walking where the camera faces. Steer with the mouse, and press S to stop.
- **Tap instead of hold:** for scripts that use the `held` export (below), tap to start an action you'd normally hold, and tap again to stop.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)
- Framework: Qbox, QBCore, ESX, ox_core, ND_Core, or none. With no framework, settings are saved to the player's licence.
- Talking indicator:
  - **Radio part:** needs [pma-voice](https://github.com/AvarianKnight/pma-voice).
  - **Nearby part:** works with any FiveM (Mumble) voice.

## Install

1. Put `fister-access` in your resources folder and add `ensure fister-access` after ox_lib and oxmysql. The database table is made on first start.
2. Optional: set the command, your server's name in the menu, the tag text, ranges and so on in `shared/config.lua`.
3. Players type **/access**.

If your server's siren script mutes GTA's own siren and plays its own sounds, stand next to one of its cars with the siren on and type **/sirenpeek**. That shows what it shares, so you can add its state bag name to `Config.SirenStateBags`.

## Please read: what this can't change

This resource can only change things it can reach. Please make sure your players know this too, so nobody relies on a setting where it can't work.

- **Escrowed (locked) scripts can't be helped.** Many paid scripts are escrowed: their code is locked, so nobody but their maker can change it. If an escrowed script draws its own flashes, sounds or screens, these settings can't reach them. For example, a flashbang drawn in its own page, or a locked phone or HUD that doesn't load `a11y.js`. Text size, colour-blind colours, the dyslexia font and high contrast only work in this menu, the on-screen alerts, and pages whose makers added support. If an escrowed script matters to your players, ask its maker to add support (it's two lines, see below).
- **What everyone sees is synced:** emergency light patterns and other people's animations are the same for everyone. They can be softened, but not stopped, for one player.
- **TeamSpeak-based voice** (SaltyChat, TokoVOIP) isn't visible to the game, so the talking indicator can't show it.
- **It isn't a medical device.** Flash protection removes the effects it knows about and greatly reduces flashing, but it can't promise no flashing at all from every script, map or vehicle on a server. Players with photosensitive epilepsy should still take the care they normally would.

## For developers

**Make your own page follow the player's settings** (text size, colour-blind colours, dyslexia font, high contrast). Add two lines to any NUI page or phone/tablet app:

```html
<link rel="stylesheet" href="https://cfx-nui-fister-access/html/a11y.css">
<script src="https://cfx-nui-fister-access/html/a11y.js"></script>
```

Classes are added to `<html>`: `a11y-size1` / `a11y-size2`, `a11y-dys`, `a11y-hc`, `a11y-cb1` / `a11y-cb2`. Read `window.A11Y`, or listen for the `a11y` event on `window`.

**Client exports**

```lua
exports['fister-access']:get('flash')        -- one setting (or all with no key)
exports['fister-access']:isOn('alerts')
exports['fister-access']:open()              -- open the menu
-- held keys: true while held, or with "tap instead of hold" on, between one tap and the next
if exports['fister-access']:held('hose', 0, 24, true) then ... end   -- call it every frame while it can be used
exports['fister-access']:releaseHeld('hose')
```

The client event `fister-access:changed` (settings) fires whenever they change.

**Server export:** `exports['fister-access']:get(source)` returns that player's settings.

## Commands

| Command | What |
|---|---|
| `/access` | the menu (name set by `Config.Command`) |
| `/soundtest [all \| police \| ems \| gun \| horn \| alarm \| tag \| talk] [side]` | try the alerts |
| `/sirenpeek` | show what siren the nearest car is sending (for setting up `Config.SirenStateBags`) |

## Credits

Fonts: Inter, Barlow Condensed, Source Serif 4 and JetBrains Mono (SIL Open Font License). Licence texts are in `licenses`.
