# fister-deepwater

> **Available on request.** This page describes the script; its code isn't in this repository. To get it, message me on Discord: `captainironsides`.

Read the water, cast, strike on the real bite, fight the fish by its style, and land it. Every catch is a unique item with its own data. Needs ox_lib, ox_inventory, ox_target and oxmysql.

## Install
1. Put `fister-deepwater` in your resources and `ensure fister-deepwater` after your framework and the ox resources.
2. **Items:** paste `install/items_snippet.lua` into `ox_inventory/data/items.lua`, before the last closing `}`.
3. **Item pictures:** copy `install/ox_inventory_images/*.png` into `ox_inventory/web/images/`.
4. Restart the server so ox_inventory picks up the items.

**Framework:** Qbox, QBCore, ESX, ox_core, ND_Core, or none. It finds yours by itself; set `Config.Framework` to force one. Without a framework, progress is saved per license and cash is the ox_inventory `money` item. Hired boats get keys from qbx_vehiclekeys or the qb keys event; plug your own into `Config.GiveKeys`.

**Optional:** wall plaques look best with the free "Custom Taxidermy Heads and Stuffed Statues" props (`props_taxidermy2`) by SMGMissy from the Cfx.re forum, installed as its own resource. Without it they use the GTA fish model.

The database tables (`dw_anglers`, `dw_catches`, `dw_profile`, `dw_legend_catches`, `dw_legend_cd`, `dw_settings`, `dw_trophies`, `dw_violations`) create themselves on first start.

Optional: if lb-phone is running, a **Deepwater** app (forecast, contracts, tournament) is added to the phone automatically.

## How to play
1. Use a **Fishing Rod** from your inventory to hold it.
2. Face the water and **hold left click** to charge your cast. Release inside the white box for a perfect cast, which goes further and gets bites faster. Holding to 100% tangles the line.
3. **B** cycles your bait. **Scroll** raises or lowers the bait depth while you wait.
4. With a **Fish Finder** in your inventory, a sonar shows the fish below you. Blue marks are common fish, green are targets and gold are rare.
5. Nibbles are fake. When it says **BITE!**, left click to strike. Too early spooks the fish, and too late lets it steal the bait.
6. **The fight:** keep the white marker in the green zone.
   - Hold **left click** to reel. **Scroll** adjusts the drag.
   - **Runners** pull sideways: hold the opposite key (A or D).
   - **Divers** pull down: lower the drag.
   - **Jumpers** leap: press **SPACE** as they jump.
   - **Thrashers** shake: reel in short bursts.
   - In the red zone the line wears and snaps. Leave it slack and the hook slips out.
7. **Catch card:** **E** keeps it, **R** releases it for double XP (the record still counts).
8. Sell fish to the **fish market** ped (Del Perro and Paleto). Undersized fish are refused.

Which fish bite depends on freshwater vs sea, the zone (Alamo Sea, rivers, shallows, coastal, offshore, deep sea), the bait depth, the time of day, the weather and your bait. There are 25 species.

## Economy (placeholders)
`Config.SellingEnabled`, `Config.ShopEnabled`, `Config.WorkbenchEnabled`, `Config.TaxidermyEnabled`, `Config.BigGameEnabled` and `Config.FenceEnabled` are **false**, and all prices are 0, until your owner agrees the economy. Admins (`group.admin`) can still use the market and shop to test. Set `pricePerKg` per species in `shared/species.lua` and shop prices in `shared/config.lua`. Part prices, legend price per kg, creature `payKg`, fines, licence price and tournament prizes are in `shared/config_more.lua`.

## Admin commands (need ace `command.<name>`)
| Command | What it does |
|---|---|
| `/dw_givekit [id]` | Starter rod, fish finder and every bait |
| `/dw_giverod <starter\|trout\|tuna\|biggame\|kraken> [id]` | A complete rod |
| `/dw_giveallrods` | One of every rod |
| `/dw_giveall [id]` | Every fister-deepwater item: all rods, finder, bait, charms, licence, journal, big-game and illegal gear |
| `/dw_givebait <item> [amount] [id]` | Bait or lures |
| `/dw_givefish <species> [kg]` | Spawns a fish item (for testing the market) |
| `/dw_addxp [amount] [id]` | Adds angler XP |
| `/dw_fishdebug` | Shows the water type, zone and depth 20m ahead of you |
| `/dw_coords` | Copies your position as a vector4 (for moving the market peds) |
| `/dw_setlair <legend> [radius]` | Makes a legend's lair where you stand (legends only bite inside it) |
| `/dw_clearlair <legend>` · `/dw_resetlegend <legend>` | Remove a lair · reset a legend's catches this season |
| `/dw_spawnbig <tiger\|hammer\|white\|orca\|humpback\|kraken>` | Spawns a big-game animal near you |
| `/dw_setdock [illegal] [label]` · `/dw_cleardocks` | Sets a delivery dock where you stand (legal, or illegal smuggler dock) |
| `/dw_leviathan` | Forces a Leviathan sighting |
| `/dw_beat` | Instantly beats the nearest big-game animal (to test tying and towing) |
| `/dw_addreserve [radius] [label]` · `/dw_clearreserves` | Marks a protected marine reserve |
| `/dw_fence` | Shows where the fence is today |
| `/dw_tournament start <minutes> [species\|any] [zone\|any]` · `stop` | Runs a tournament with a live leaderboard |

The market ped positions in `Config.Markets` are approximate. Stand where you want each one, use `/dw_coords`, and paste the result into the config.

## Rod stats in play
| Stat | Effect |
|---|---|
| Cast | Cast distance: 12m + 0.55m per point |
| Strength | How heavy a fish the rod handles before the fight turns against you |
| Flex | Width of the green zone |
| Feel | Longer strike window, plus an early "Get ready…" cue |
| Spool | How much line you have before a running fish strips it |
| Durability | Drops each fight, and more when the line snaps. At 0 the rod is broken |

## Player commands
`/journal` (needs the journal item) · `/legends` · `/towline` (tie a harpooned animal to your boat) · `/fishguide` (hide or show the step guide). Put the rod away, reel in or cut the line with **Backspace**.

## What's in it
- **Step guides**: a panel on the left walks players through fishing (cast, wait, fight, keep) and big game (chum, wait, harpoon, tie, tow, land), with live info like fight left, bolts and dock distance.
- **Boat hire**: "Hire a boat" on every fish market vendor. The boat spawns in the nearest open water with keys; return it from the same menu. Free until prices are agreed (`Config.BoatHire`).
- **Rod workbench** (at a fish market): pick a blank, reel, line and hook; see the rod in 3D and the stats change; name it. Repair rods and fit charms there too.
- **Legends**: six legendary fish with a fixed number per 30-day season, strict conditions (place, time, weather, bait), a 48h personal cooldown and a server-wide announcement. Each drops a rod charm. The Hall of Legends board is at the first fish market.
- **Taxidermy**: at a fish market, mount a fish or shark jaw. Six steps: cut, gut (don't burst the bile sac), clean, stuff, sew, pose and paint. Your score sets the trophy quality. Use the trophy item to place it on a wall or floor in any house; everyone sees it with a name plaque.
- **Big game**: chum offshore to draw sharks, harpoon them, `/towline` them to a cleat, tow the floating carcass to a dock. Protected animals must go to an illegal dock, and a legal dock calls police. Rare server-wide Leviathan event.
- **Illegal fishing**: undersized and protected fish, marine reserves, fishing without a licence (off by default), gill nets, dynamite, a fence that moves daily, and unmarked fillet spots. Police can inspect any player through ox_target, seize items, fine them and see past violations.
- **Journal**: species log with server records, four skills (one point per level), three daily contracts, a daily forecast and legend rumours, and tournaments.

## Known limits
- Legend lairs, docks and reserves start empty: set them in game with the commands above.
- Big-game animals use GTA's shark and whale models; the Kraken and Leviathan are re-skinned whales.
- Fence and fillet positions in `Config.FenceSpots` and `Config.FilletSpots` are placeholders. Use `/dw_coords` to fix them.

## Hooks for other scripts
- `fister-deepwater:legendCaught` (server event): `src, legendKey, label` when someone lands a legend, for your own rewards.
