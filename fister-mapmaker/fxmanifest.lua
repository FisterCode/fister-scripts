fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fister-mapmaker'
author 'FisterCode'
description 'Staff tool: photographs the map from above and builds satellite map tiles from your own server (/mapmaker)'
version '1.0.0'

dependencies { 'ox_lib', 'screenshot-basic' }

shared_scripts { '@ox_lib/init.lua', 'config.lua', 'shared/grid.lua' }
client_script 'client/main.lua'
server_script 'server/main.lua'

ui_page 'html/index.html'
files { 'html/index.html', 'html/build.js' }
