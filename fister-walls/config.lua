Config = {}

-- Language file to use (locales/<name>.lua)
Config.Locale = 'en'

-- ACE permission needed to create / delete walls.
-- server.cfg:  add_ace group.admin fister-walls.admin allow
Config.AcePermission = 'fister-walls.admin'

-- ACE permission that only lets someone walk/drive through walls (for staff who should not edit them).
-- Admins with the permission above can always bypass.
-- server.cfg:  add_ace group.moderator fister-walls.bypass allow
Config.BypassAce = 'fister-walls.bypass'

-- Command names (change them if they clash with another script)
Config.Commands = {
    create = 'wallcreate',
    delete = 'walldelete',
    list   = 'walllist',
    show   = 'walls',
    bypass = 'wallbypass',
}

-- How messages reach the player. Leave nil to use the chat box.
-- To use your own notifications, set a function that runs on the CLIENT, for example:
-- Config.Notify = function(msg) exports['ox_lib']:notify({ title = 'Walls', description = msg }) end
Config.Notify = nil

-- How close (metres, beyond the zone's own size) a player must be before
-- the wall checks start running every frame. Keep this generous so fast
-- vehicles can't outrun the check.
Config.CheckDistance = 60.0

-- Collision radius of a player on foot.
Config.PedRadius = 0.4

-- How much a vehicle bounces off a wall (0 = dead stop, 0.5 = big bounce).
Config.VehicleBounce = 0.15

-- Draw distance for the red outlines when /walls is toggled on.
Config.DebugDrawDistance = 150.0

-- Show existing walls to admins by default (normally false).
Config.ShowWallsByDefault = false

-- Largest length/width a single zone can be.
Config.MaxSize = 250.0

Config.Creator = {
    DefaultLength   = 6.0,
    DefaultWidth    = 6.0,
    DefaultHeight   = 4.0,
    WallThickness   = 0.4,   -- width used when "thin wall" mode is toggled (Q)
    RaycastDistance = 60.0,  -- how far you can aim the box
    GroundSink      = 1.0,   -- the saved box starts this far below the ground so nobody slips under it
}
