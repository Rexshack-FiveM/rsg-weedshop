fx_version 'cerulean'
game 'gta5'
name 'rsg-weedshop'
author 'RexShack'
version '1.0.0'
repository 'https://github.com/Rexshack-FiveM/rsg-weedshop'
description 'RSG weed shop for FiveM for GTA V Enhanced: one player owned shop with staff and delivery rounds, that sells legal weed and what the weed farms grow, until the police ask for the papers'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua', 'shared/places.lua' }
client_scripts { 'client/main.lua', 'client/page.lua', 'client/inside.lua', 'client/rounds.lua', 'client/smoke.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', '@rsg-core/shared/economy.lua', 'server/main.lua', 'server/room.lua', 'server/counter.lua', 'server/company.lua', 'server/rounds.lua', 'server/raids.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core', 'oxmysql' }
