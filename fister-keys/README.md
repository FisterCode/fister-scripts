# fister-keys

Every keybind on your server in one menu. Players type `/keys` and see a full keyboard: lit keys are in use, red keys do two jobs at once. Click a clash and it opens GTA's key settings, tells them where to look, suggests free keys and checks the change worked.

## What it does

- **Finds every key by itself**: reads every script's keybinds, including locked (escrowed) scripts. Nothing to fill in.
- **Only flags real clashes**: two keys clash only when both can be used at the same time. The E key at a shop and the E key at a door never count.
- **Change helper**: opens Settings > Key Bindings > FiveM, says which line to change, suggests free keys, and confirms.
- **First-join note**: new players are told about `/keys` once, and again whenever their keys clash.
- **Staff key names**: if a key shows up as `KEY 1234`, name it with `/keyname b_1234 F13`. It is saved for everyone.

## Works with

- **Frameworks:** Qbox, QBCore, ESX, ox_core, ND, or no framework at all
- **No dependencies:** ox_lib and ox_target are not needed
- **Phones, inventories and targets:** any. Common ones (lb-phone, qb-phone, qs-smartphone, npwd, gksphone, yseries, okokPhone, ox_inventory, qb-inventory, qs-inventory, ox_target, qb-target...) have friendly names and clash rules built in. Everything else is found automatically.

## Install

1. Put `fister-keys` in your resources and add `ensure fister-keys` to `server.cfg`.
2. Staff commands (optional):
   ```
   add_ace group.admin command.keyname allow
   add_ace group.admin command.keycodes allow
   ```
3. Set `Config.Brand` to your server's name.

## Config

- `Config.AutoCtx`: tell it how a script's keys are used (`any`, `foot`, `car`, `duty`, `place`) so clashes are right. Popular scripts are already filled in.
- `Config.Binds`: give keys friendly names. Rows for scripts you don't run never appear.
- `Config.AutoIgnore`: scripts you don't want listed (staff tools).
- `Config.Locale`: copy `locales/en.lua` to translate every word in the menu.

## Commands

| Command | Who | What |
|---|---|---|
| `/keys` | everyone | open the menu |
| `/keycodes` | staff | list key codes nobody has named yet |
| `/keyname <code> <name>` | staff | name a key code for everyone |

## For developers

```lua
exports['fister-keys']:Open()           -- open the menu
exports['fister-keys']:GetKeyList()     -- { { id, label, group, key, status }, ... }
```
