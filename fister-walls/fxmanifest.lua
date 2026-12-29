fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fister-walls'
description 'Invisible walls and blocked-off zones placed with an in-game box creator'
version '1.1.0'

shared_scripts { 'config.lua', 'locales/*.lua', 'shared/locale.lua' }
client_script 'client.lua'
server_script 'server.lua'
