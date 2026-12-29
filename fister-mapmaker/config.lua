Config = {}

-- Who can run it: an ace or group. Staff only.
Config.Group = 'group.admin'

-- The camera: straight down, this high above the GROUND (it climbs over hills and Mount Chiliad), with this field of view.
-- Higher = fewer photos but less detail. 900 m / 25 degrees gives about 0.4 m per pixel at 1080p.
Config.Height = 900.0
Config.Fov = 25.0

-- Only the middle part of each photo is used (no leaning buildings at the edges), so photos overlap.
-- Works on any screen: the real width each photo covers is measured in game, and on ultrawide or
-- super-ultrawide screens the used part is capped at a 16:9 shape so the sides do not lean.
Config.UseFraction = 0.6
Config.MaxUseAspect = 16 / 9

-- Look: clear sky, morning sun for long shadows. Change Hour if the shadows point the wrong way.
Config.Weather = 'EXTRASUNNY'
Config.Hour, Config.Minute = 7, 0

-- How far shadows are drawn from the camera (1 = GTA's normal). Higher = shadows on the ground from up high.
Config.ShadowReach = 1.0

-- How long to wait at each spot for the city to load before taking the photo (ms)
Config.SettleMs = 2200
Config.FirstSettleMs = 6000

-- Every RestEvery photos the camera goes back over your character for RestMs so the game can unload the
-- city it streamed in (without this a long run fills GTA's physics pool and crashes: phInstGta Pool Full)
Config.RestEvery = 20
Config.RestMs = 6000

-- A photo with more than this share of black (the game hadn't finished drawing) is taken again, up to Retries times
Config.MaxDark = 0.02
Config.Retries = 3

-- Photo quality (jpg 0-1). Bigger = sharper but slower to send to the server.
Config.Quality = 0.88

-- Before sending, each photo is trimmed to its middle (only the middle is used) and shrunk, so it is
-- about 200 KB instead of 2 MB. SendCrop = share of a 16:9 frame kept around the centre (must stay
-- bigger than UseFraction). SendWidth = width in pixels after shrinking.
Config.SendCrop = 0.75
Config.SendWidth = 1280

-- Sent in small pieces at a gentle rate, so nobody gets kicked
Config.ChunkSize = 60000      -- characters per piece
Config.SendRate = 200000      -- bytes per second, photos to the server
Config.BuildRate = 2000000    -- bytes per second, photos back to you while building the map

-- Areas (game coordinates). test = downtown Los Santos (a quick look); island = the whole map;
-- cayo = Cayo Perico.
Config.Areas = {
    test   = { minX = -600.0,  maxX = 900.0,  minY = -1400.0, maxY = 100.0 },
    island = { minX = -3900.0, maxX = 4500.0, minY = -4200.0, maxY = 8200.0 },
    cayo   = { minX = 3800.0,  maxX = 5700.0, minY = -6300.0, maxY = -4300.0 },
}

-- The common GTA map tile maths (256 px tiles, zoom 0 to 5), so the tiles line up with other GTA tile sets
Config.Map = { centerX = 121.4258, centerY = 155.3049, scaleX = 0.012522, scaleY = 0.012573, maxZoom = 5 }

-- Building the tiles (/mapmaker build <area>)
Config.Build = {
    -- where the tiles go: into this resource's tiles folder. 'fister-map' if it's there, otherwise this resource.
    resource = 'fister-map',
    -- 'rich' = deeper colours and contrast, 'natural' = the photos as they are
    look = 'rich',
    -- the open sea where nothing was photographed (red, green, blue)
    sea = { 59, 98, 137 },
    -- jpg quality of the tiles (0-1)
    quality = 0.86,
}
