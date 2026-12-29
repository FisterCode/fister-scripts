fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fister-keys'
author 'Fister Scripts'
description 'See every keybind on the server in one place, spot clashes and fix them (/keys). Works on any framework.'
version '1.0.0'

shared_scripts {
    'config.lua',
    'locales/*.lua',
}

client_scripts {
    'shared/keynames.lua',
    'client/state.lua',
    'client/bridge.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

-- No dependencies. ox_lib, ox_target, any framework, any inventory, any phone: all optional.
