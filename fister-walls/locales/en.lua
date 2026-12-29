Locales = Locales or {}

Locales['en'] = {
    title            = 'Walls',
    no_permission    = 'You do not have permission.',
    ingame_only      = 'This command only works in game.',
    invalid          = 'Invalid wall data, nothing saved.',
    saved            = 'Saved #%d (%s).',
    deleted          = 'Deleted #%d (%s).',
    not_found        = 'No wall found to delete.',
    no_id            = 'No wall with id %d.',
    none_placed      = 'No walls placed.',
    list_line        = '#%d %s  (%.0f, %.0f, %.0f)  %.1fx%.1fm',
    none_near        = 'No wall within 10m. Use /%s <id> (see /%s).',
    outlines_shown   = 'Wall outlines shown',
    outlines_hidden  = 'Wall outlines hidden',
    bypass_on        = 'Bypass ON (walls ignore you)',
    bypass_off       = 'Bypass OFF',
    default_label    = 'Wall %d',

    -- chat suggestions
    help_create      = 'Place an invisible wall / blocked zone',
    help_label       = 'optional name',
    help_delete      = 'Delete a wall (nearest if no id)',
    help_id          = 'wall id (optional)',
    help_list        = 'List all walls',
    help_show        = 'Toggle wall outlines',
    help_bypass      = 'Toggle walking through walls',

    -- creator panel
    c_title          = '~g~WALL CREATOR~s~  %s',
    c_aim            = 'Aim to place the box     [G] lock position: %s',
    c_rotate         = '[Scroll] rotate: %.0f deg     [Alt+Scroll] raise/lower: %.2fm',
    c_size           = '[Up/Down] length: %.1fm     [Left/Right] width: %.1fm',
    c_height         = '[PgUp/PgDn] height: %.1fm     [Q] thin wall: %s',
    c_fine           = '[Shift] fine adjust',
    c_keys           = '[Enter] save     [Backspace] cancel',
    c_on             = '~y~ON~s~',
    c_off            = 'off',
}
