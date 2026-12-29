# fister-mapmaker

Makes a satellite map of **your** server: it flies a camera straight down over the map, photographs it spot by spot, and stitches the photos into map tiles. Your MLOs, custom islands and map edits are in it, because it's photographed on your server.

The tiles work with [fister-map](../fister-map), so fister-weather, fister-headunit and fister-firerescue show your own map. They use the common GTA tile maths (256 px tiles, zoom 0 to 5, named `{z}_{x}_{y}.jpg`), so other scripts that take GTA tiles can use them too.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [screenshot-basic](https://github.com/citizenfx/screenshot-basic)

## Making your map

1. `ensure fister-mapmaker` (and `ensure fister-map` if you use it). Staff in `group.admin` can use it (`Config.Group`).
2. Somewhere quiet, run **`/mapmaker test`**. It photographs downtown in a few minutes, so you can check it works on your PC.
3. Run **`/mapmaker island`** for the whole map. It takes about an hour (around 1,100 photos). Leave the game in front and don't touch anything; Backspace or `/mapmaker stop` stops it.
   - Progress shows in F8. If it stops or you crash, run it again: it carries on from where it left off.
   - Every 20 photos the camera goes back over your character for a few seconds so the game can clear its memory. That's normal, and nothing is photographed then.
   - Your character is hidden while it runs. Other players' cars and people are cleared from each spot.
   - A photo that comes out partly black (the game hadn't finished drawing) is taken again automatically.
4. Run **`/mapmaker build island`**. Your game stitches the photos into 1,365 tiles (a few minutes, you can keep playing) and the server saves them into `fister-map/tiles`, or this resource's `tiles` folder if fister-map isn't there.
5. `restart fister-map` so players download the new tiles.

`/mapmaker cayo` and `/mapmaker build cayo` do the same for Cayo Perico. `/mapmaker reset island` forgets the photos so the next run starts again.

## Tips

- Your screen shape doesn't matter: the real ground each photo covers is measured in game, and on ultrawide screens only a 16:9 middle is used.
- Changing `Config.Height`, `Config.Fov` or your screen size starts the photos again, because old and new photos wouldn't line up.
- `Config.Build.look`: `'rich'` gives deeper colours and contrast, `'natural'` keeps the photos as they are.
- The photos are kept in `captures/<area>/`, so you can build again with a different look without taking them again. If you add an area to `Config.Areas`, make an empty folder for it in `captures/` too.
- Weather and time are held at a clear 7am while it runs. Renewed-Weathersync and qb/qbx weathersync are paused and turned back on at the end.
