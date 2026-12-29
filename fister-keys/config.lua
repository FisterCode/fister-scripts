Config = {}

-- Text in the top-left badge of the menu (your server's name)
Config.Brand = 'MY CITY'

-- Language file in locales/ (en by default). Copy locales/en.lua to add your own.
Config.Locale = 'en'

Config.Command = 'keys'          -- /keys opens the menu. No default key, so it never steals one.
Config.FirstJoinNote = true      -- small note after spawn: the first time, or whenever keys clash
Config.FirstJoinDelay = 20000    -- ms after the player has loaded in

-- Staff commands: /keyname and /keycodes. Give them with:
--   add_ace group.admin command.keyname allow
--   add_ace group.admin command.keycodes allow

-- Groups shown as tabs in the menu
Config.Groups = {
    { id = 'voice',   label = 'Voice & radio',    color = '#4fd1ff' },
    { id = 'driving', label = 'Driving',          color = '#ffb347' },
    { id = 'menus',   label = 'Phone & menus',    color = '#b38cff' },
    { id = 'actions', label = 'Actions & emotes', color = '#7dff9a' },
    { id = 'job',     label = 'My job',           color = '#e9dfcf' },
    { id = 'other',   label = 'Other scripts',    color = '#9aa4b2' },
    { id = 'game',    label = 'GTA keys',         color = '#8f8574' },
}

-- Finds every other script's keys by itself, locked (escrowed) scripts too. They show under "Other scripts".
-- They only count as clashes when their script is listed in AutoCtx, so the many E keys that only work in
-- one spot (shops, doors, benches...) are never flagged.
Config.AutoFind = true
Config.AutoIgnore = { 'txAdmin', 'monitor', 'fister-keys' }   -- staff tools you don't want listed

-- How a script's keys are used, for clash checks:
--   'any'  = works anywhere (on foot and in a car)   'foot' = on foot only   'car' = in a vehicle only
--   'duty' = only while on a job                     'place' = one spot or menu only (never a clash)
-- Common scripts are filled in already; add yours. Scripts not listed count as 'place'.
Config.AutoCtx = {
    -- voice / radio
    ['pma-voice'] = 'any', ['saltychat'] = 'any', ['mumble-voip'] = 'any',
    ['ox_radio'] = 'any', ['qb-radio'] = 'any', ['qs-radio'] = 'any', ['mm_radio'] = 'any', ['yaca-voice'] = 'any',
    -- phones
    ['lb-phone'] = 'any', ['qb-phone'] = 'any', ['qs-smartphone'] = 'any', ['qs-smartphone-pro'] = 'any',
    ['npwd'] = 'any', ['gksphone'] = 'any', ['yseries'] = 'any', ['okokPhone'] = 'any', ['roadphone'] = 'any',
    ['lb-tablet'] = 'any',
    -- emotes / animations
    ['rpemotes'] = 'any', ['rpemotes-reborn'] = 'any', ['dpemotes'] = 'any', ['scully_emotemenu'] = 'any',
    -- menus / huds / multijob
    ['ox_lib'] = 'any', ['qb-radialmenu'] = 'any', ['qb-menu'] = 'any',
    ['ps-multijob'] = 'any', ['jc_multi_job'] = 'any',
    -- inventories
    ['ox_inventory'] = 'any', ['qb-inventory'] = 'any', ['ps-inventory'] = 'any', ['lj-inventory'] = 'any',
    ['qs-inventory'] = 'any', ['codem-inventory'] = 'any', ['tgiann-inventory'] = 'any', ['core_inventory'] = 'any',
    -- driving
    ['qb-smallresources'] = 'car', ['qbx_smallresources'] = 'car', ['qbx_seatbelt'] = 'car', ['jim-mechanic'] = 'car',
    ['LegacyFuel'] = 'car', ['ox_fuel'] = 'car', ['lc_fuel'] = 'car', ['cdn-fuel'] = 'car', ['ps-fuel'] = 'car',
    -- police / EMS / mechanic tools
    ['qb-policejob'] = 'duty', ['qbx_police'] = 'duty', ['esx_policejob'] = 'duty', ['ps-mdt'] = 'duty',
    ['qb-ambulancejob'] = 'duty', ['qbx_ambulancejob'] = 'duty', ['esx_ambulancejob'] = 'duty',
    ['wasabi_police'] = 'duty', ['wasabi_ambulance'] = 'duty',
}

-- Keys suggested as free when changing a key (the first 3 that nothing uses are shown)
Config.SuggestKeys = {
    'CAPS', 'V', 'Q', 'Z', 'X', 'C', 'G', 'H', 'J', 'K', 'U', 'I', 'O', 'P',
    'F5', 'F6', 'F9', 'F10', 'PGUP', 'PGDN', 'HOME', 'END', 'INS', 'DEL',
}

-- Keybinds with friendly names. A row only shows when its script is running AND its command exists,
-- so entries for scripts you don't use simply never appear. Everything else is found by AutoFind.
-- cmd    : the command name (RegisterKeyMapping name; ox_lib addKeybind names become '+name')
-- script : resource name
-- ctx    : see AutoCtx above
-- share  : binds with the same share id may use the same key on purpose
-- setting: (optional) the text the player looks for in GTA Settings > Key Bindings > FiveM
Config.Binds = {
    -- voice
    { id = 'radio',      cmd = '+radiotalk',             label = 'Talk on radio',              group = 'voice',   script = 'pma-voice',          ctx = 'any',   setting = 'Talk over Radio' },
    { id = 'range',      cmd = 'cycleproximity',         label = 'Change voice range',         group = 'voice',   script = 'pma-voice',          ctx = 'any',   setting = 'Cycle Proximity' },
    -- targeting / menus
    { id = 'oxtarget',   cmd = '+ox_target',             label = 'Third eye (look at things)', group = 'actions', script = 'ox_target',          ctx = 'any'  },
    { id = 'qbtarget',   cmd = '+playerTarget',          label = 'Third eye (look at things)', group = 'actions', script = 'qb-target',          ctx = 'any'  },
    { id = 'oxradial',   cmd = '+ox_lib-radial',         label = 'Radial menu',                group = 'actions', script = 'ox_lib',             ctx = 'any'  },
    { id = 'qbradial',   cmd = 'radialmenu',             label = 'Radial menu',                group = 'actions', script = 'qb-radialmenu',      ctx = 'any'  },
    { id = 'cancel',     cmd = 'cancelprogress',         label = 'Cancel an action',           group = 'actions', script = 'ox_lib',             ctx = 'place' },
    -- inventory
    { id = 'oxinv',      cmd = '+inv',                   label = 'Open inventory',             group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'oxhotbar',   cmd = '+hotbar',                label = 'Show hotbar',                group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'hot1',       cmd = '+hotkey1',               label = 'Hotbar slot 1',              group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'hot2',       cmd = '+hotkey2',               label = 'Hotbar slot 2',              group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'hot3',       cmd = '+hotkey3',               label = 'Hotbar slot 3',              group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'hot4',       cmd = '+hotkey4',               label = 'Hotbar slot 4',              group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'hot5',       cmd = '+hotkey5',               label = 'Hotbar slot 5',              group = 'menus',   script = 'ox_inventory',       ctx = 'any'  },
    { id = 'qbinv',      cmd = 'inventory',              label = 'Open inventory',             group = 'menus',   script = 'qb-inventory',       ctx = 'any'  },
    { id = 'qbhotbar',   cmd = 'hotbar',                 label = 'Show hotbar',                group = 'menus',   script = 'qb-inventory',       ctx = 'any'  },
    -- phones (only the ones you run will show)
    { id = 'lbphone',    cmd = '+phone',                 label = 'Open phone',                 group = 'menus',   script = 'lb-phone',           ctx = 'any'  },
    { id = 'qbphone',    cmd = 'phone',                  label = 'Open phone',                 group = 'menus',   script = 'qb-phone',           ctx = 'any'  },
    -- driving
    { id = 'qbxbelt',    cmd = '+toggleseatbelt',        label = 'Seatbelt',                   group = 'driving', script = 'qbx_seatbelt',       ctx = 'car'  },
    { id = 'qbbelt',     cmd = 'toggleseatbelt',         label = 'Seatbelt',                   group = 'driving', script = 'qb-smallresources',  ctx = 'car'  },
    { id = 'qbxengine',  cmd = '+toggleengine',          label = 'Engine on / off',            group = 'driving', script = 'qbx_vehiclekeys',    ctx = 'car'  },
    { id = 'qbxlock',    cmd = '+togglelocks',           label = 'Lock / unlock car',          group = 'driving', script = 'qbx_vehiclekeys',    ctx = 'any'  },
    { id = 'qbengine',   cmd = 'engine',                 label = 'Engine on / off',            group = 'driving', script = 'qb-vehiclekeys',     ctx = 'car'  },
    { id = 'qblock',     cmd = 'togglelocks',            label = 'Lock / unlock car',          group = 'driving', script = 'qb-vehiclekeys',     ctx = 'any'  },
    { id = 'cruise',     cmd = '+toggle_cruise_control', label = 'Cruise control',             group = 'driving', script = 'qbx_smallresources', ctx = 'car'  },
    { id = 'shuffle',    cmd = '+shuffleSeat',           label = 'Shuffle seat',               group = 'driving', script = 'qbx_smallresources', ctx = 'car'  },
    { id = 'crouch',     cmd = '+crouch',                label = 'Crouch',                     group = 'actions', script = 'qbx_smallresources', ctx = 'foot' },
}

-- GTA's own keys, so the menu can warn "that's also Jump"
Config.GameControls = {
    { id = 'jump',       control = 22,  label = 'Jump',          group = 'game', ctx = 'foot' },
    { id = 'enter',      control = 23,  label = 'Enter vehicle', group = 'game', ctx = 'any'  },
    { id = 'interact',   control = 38,  label = 'Interact',      group = 'game', ctx = 'any'  },
    { id = 'reload',     control = 45,  label = 'Reload',        group = 'game', ctx = 'foot' },
    { id = 'sprint',     control = 21,  label = 'Sprint',        group = 'game', ctx = 'foot', share = 'sprint' },
    { id = 'cover',      control = 44,  label = 'Cover',         group = 'game', ctx = 'foot' },
    { id = 'chat',       control = 245, label = 'Chat',          group = 'game', ctx = 'any'  },
    { id = 'handbrake',  control = 76,  label = 'Handbrake',     group = 'game', ctx = 'car'  },
    { id = 'horn',       control = 86,  label = 'Horn',          group = 'game', ctx = 'car'  },
    { id = 'lookbehind', control = 79,  label = 'Look behind',   group = 'game', ctx = 'car'  },
    { id = 'ptt',        control = 249, label = 'Push to talk',  group = 'game', ctx = 'any'  },
}
