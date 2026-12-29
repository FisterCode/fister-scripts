# fister-map

A satellite map of the whole island, as map tiles: 1,365 tiles of 256 px, zoom 0 to 5, about 6 MB.

> **Make your own map.** The tiles included here were photographed on our server, so they show our MLOs and map
> additions (a custom island resort off the south-west coast, for example), and won't show yours.
> Use [fister-mapmaker](../fister-mapmaker) to photograph your own server and build tiles that match it exactly:
> `/mapmaker island`, then `/mapmaker build island`, then `restart fister-map`. The included tiles are just a starting point.

It's shared by the Fister scripts that show a map:

- **fister-weather**: the /weatheradmin map and the phone app's Regions tab
- **fister-headunit**: the map for picking where autopilot drives
- **fister-firerescue**: the admin fire map

Start it before them (`ensure fister-map`). Their map setting is `'auto'` by default, which uses these tiles when fister-map is running and a plain coordinate grid when it isn't.

## Using it in your own scripts

Tile address, from any NUI page:

```
https://cfx-nui-fister-map/tiles/{z}_{x}_{y}.jpg
```

The tiles use the common GTA tile maths, so they line up with other GTA tile sets of this kind. With Leaflet:

```js
const crs = L.extend({}, L.CRS.Simple, {
  projection: L.Projection.LonLat,
  scale: z => Math.pow(2, z),
  zoom: s => Math.log(s) / 0.6931471805599453,
  transformation: new L.Transformation(0.012522, 121.4258, -0.012573, 155.3049),
  infinite: true,
});
const map = L.map('map', { crs, minZoom: 0, maxZoom: 7 });
L.tileLayer('https://cfx-nui-fister-map/tiles/{z}_{x}_{y}.jpg', { maxNativeZoom: 5, noWrap: true }).addTo(map);
// a game position: map.latLngToContainerPoint([y, x])
```

The included tiles were made with [fister-mapmaker](../fister-mapmaker): photos taken in game, straight down, in clear morning light.
