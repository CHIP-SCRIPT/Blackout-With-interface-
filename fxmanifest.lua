fx_version 'cerulean'
game 'gta5'

author 'Chip'
description 'Advanced blackout system with tablet interface and power box repair'
version '2.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',  
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html'
}

dependencies {
    'ox_lib'  
}

