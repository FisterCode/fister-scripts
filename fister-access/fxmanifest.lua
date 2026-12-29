fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fister-access'
author 'FisterCode'
description 'Accessibility & comfort: /access menu, deaf / hard of hearing tag, on-screen sound alerts, talking indicator, flash protection and easier controls'
version '1.0.0'

dependencies { 'ox_lib', 'oxmysql' }

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/bridge_fw.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/tags.lua',
    'client/sounds.lua',
    'client/talk.lua',
    'client/comfort.lua',
    'client/controls.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/fonts.css',
    'html/style.css',
    'html/app.js',
    'html/a11y.js',
    'html/a11y.css',
    'html/fonts/*.woff2',
}
