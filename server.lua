local activeBlackouts = {}

if Config.Framework == 'esx' then
    ESX = ESX
    if Config.UseOldESX then
        ESX = nil
        TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
    end
end

Citizen.CreateThread(function()
    Citizen.Wait(5000)
    
    while true do
        local randomDelay = math.random(0, Config.AutoBlackoutInterval)
        Citizen.Wait(randomDelay * 1000)
        
        local randomZone = math.random(1, 3)
        TriggerBlackout(0, randomZone)
        
        Citizen.Wait((Config.AutoBlackoutInterval - randomDelay) * 1000)
    end
end)

RegisterCommand(Config.CutPowerCommand, function(source, args, rawCommand)
    print('[Power Grid] /cutpower command executed by source: ' .. source)
    
    local hasPermission = false
    
    if Config.Framework == 'ox' then
        hasPermission = IsPlayerAceAllowed(source, 'command.cutpower')
        print('[Power Grid] ox_lib permission check: ' .. tostring(hasPermission))
    else
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            hasPermission = IsPlayerAceAllowed(source, 'command.cutpower') or xPlayer.getGroup() == 'admin' or xPlayer.getGroup() == 'superadmin'
            print('[Power Grid] ESX permission check: ' .. tostring(hasPermission) .. ' | Group: ' .. xPlayer.getGroup())
        end
    end
    
    if not hasPermission then
        print('[Power Grid] Permission denied for source: ' .. source)
        if Config.Framework == 'ox' then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Power Grid',
                description = 'No permission',
                type = 'error'
            })
        else
            TriggerClientEvent('esx:showNotification', source, '~r~No permission')
        end
        return
    end
    
    local zone = tonumber(args[1])
    if not zone or zone < 1 or zone > 3 then
        if Config.Framework == 'ox' then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Power Grid',
                description = 'Usage: /cutpower [1-3]\n1: City | 2: Sandy Shores | 3: Paleto Bay',
                type = 'error'
            })
        else
            TriggerClientEvent('esx:showNotification', source, '~r~Usage: /cutpower [1-3]\n~w~1: City | 2: Sandy Shores | 3: Paleto Bay')
        end
        return
    end
    
    TriggerBlackout(source, zone)
end, false)

TriggerEvent('chat:addSuggestion', '/' .. Config.CutPowerCommand, 'Trigger a power outage in a specific zone', {
    { name = 'zone', help = '1: City | 2: Sandy Shores | 3: Paleto Bay' }
})

function TriggerBlackout(source, zone)
    if activeBlackouts[zone] then
        if source ~= 0 then
            if Config.Framework == 'ox' then
                TriggerClientEvent('ox_lib:notify', source, {
                    title = 'Power Grid',
                    description = 'Zone already has active blackout',
                    type = 'error'
                })
            else
                TriggerClientEvent('esx:showNotification', source, '~r~Zone already has active blackout')
            end
        end
        return
    end
    
    local zonePowerBoxes = {}
    for i = 1, #Config.PowerBoxes do
        if Config.PowerBoxes[i].zone == zone then
            table.insert(zonePowerBoxes, {
                id = i,
                zone = zone,
                coords = Config.PowerBoxes[i].coords,
                fixed = false
            })
        end
    end
    
    local boxCount = math.random(Config.MinPowerBoxes, math.min(Config.MaxPowerBoxes, #zonePowerBoxes))
    local brokenBoxes = {}
    
    for i = 1, boxCount do
        local randomIndex = math.random(1, #zonePowerBoxes)
        table.insert(brokenBoxes, zonePowerBoxes[randomIndex])
        table.remove(zonePowerBoxes, randomIndex)
    end
    
    activeBlackouts[zone] = {
        boxes = brokenBoxes,
        startTime = os.time(),
        triggeredBy = source
    }
    
    TriggerClientEvent('mb_powerbox:triggerBlackout', -1, zone, brokenBoxes)
    
    if Config.DiscordLog and source ~= 0 then
        local playerName = GetPlayerName(source)
        local identifier = GetPlayerIdentifiers(source)[1]
        local zoneName = Config.Zones[zone].name
        SendDiscordLog('🔌 Power Outage', string.format('**Player:** %s (%s)\n**Zone:** %s\n**Boxes:** %d\n**Status:** Manual trigger', playerName, identifier, zoneName, #brokenBoxes))
    elseif Config.DiscordLog and source == 0 then
        local zoneName = Config.Zones[zone].name
        SendDiscordLog('🔌 Automatic Power Outage', string.format('**Zone:** %s\n**Boxes:** %d\n**Status:** Automatic trigger', zoneName, #brokenBoxes))
    end
    
    print(string.format('[Power Grid] Blackout triggered in %s (%d boxes)', Config.Zones[zone].name, #brokenBoxes))
end

function RestorePower(zone)
    if not activeBlackouts[zone] then return end
    
    local duration = os.time() - activeBlackouts[zone].startTime
    local minutes = math.floor(duration / 60)
    local seconds = duration % 60
    
    activeBlackouts[zone] = nil
    TriggerClientEvent('mb_powerbox:restorePower', -1, zone)
    
    if Config.DiscordLog then
        local zoneName = Config.Zones[zone].name
        SendDiscordLog('✅ Power Restored', string.format('**Zone:** %s\n**Duration:** %dm %ds\n**Status:** All boxes repaired', zoneName, minutes, seconds))
    end
    
    print(string.format('[Power Grid] Power restored in %s after %dm %ds', Config.Zones[zone].name, minutes, seconds))
end

RegisterServerEvent('mb_powerbox:fixBox')
AddEventHandler('mb_powerbox:fixBox', function(boxId)
    local source = source
    
    local targetZone = nil
    for zone, data in pairs(activeBlackouts) do
        for i = 1, #data.boxes do
            if data.boxes[i].id == boxId then
                targetZone = zone
                data.boxes[i].fixed = true
                break
            end
        end
        if targetZone then break end
    end
    
    if not targetZone then return end
    
    TriggerClientEvent('mb_powerbox:updateBoxes', -1, activeBlackouts[targetZone].boxes)
    
    if Config.Framework == 'ox' then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Power Grid',
            description = 'Power box repaired!',
            type = 'success'
        })
    else
        TriggerClientEvent('esx:showNotification', source, '~g~Power box repaired!')
    end
    
    local allFixed = true
    local fixedCount = 0
    for i = 1, #activeBlackouts[targetZone].boxes do
        if activeBlackouts[targetZone].boxes[i].fixed then
            fixedCount = fixedCount + 1
        else
            allFixed = false
        end
    end
    
    print(string.format('[Power Grid] Box repaired in zone %d (%d/%d fixed)', targetZone, fixedCount, #activeBlackouts[targetZone].boxes))
    
    if allFixed then
        RestorePower(targetZone)
    end
end)

function SendDiscordLog(title, message)
    if not Config.DiscordWebhook or Config.DiscordWebhook == 'INSERT_WEBHOOK_HERE' then
        return
    end
    
    local embed = {
        {
            ["color"] = 3158326,
            ["title"] = title,
            ["description"] = message,
            ["footer"] = {
                ["text"] = os.date("%d/%m/%Y - %X")
            }
        }
    }
    
    PerformHttpRequest(Config.DiscordWebhook, function(err, text, headers) end, 'POST', json.encode({username = 'Power Grid System', embeds = embed}), {['Content-Type'] = 'application/json'})
end

RegisterCommand('restorepower', function(source, args, rawCommand)
    print('[Power Grid] /restorepower command executed by source: ' .. source)
    
    local hasPermission = false
    
    if Config.Framework == 'ox' then
        hasPermission = IsPlayerAceAllowed(source, 'command.cutpower')
        print('[Power Grid] restorepower permission check: ' .. tostring(hasPermission))
    else
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            hasPermission = IsPlayerAceAllowed(source, 'command.cutpower') or xPlayer.getGroup() == 'admin' or xPlayer.getGroup() == 'superadmin'
            print('[Power Grid] restorepower permission check: ' .. tostring(hasPermission) .. ' | Group: ' .. xPlayer.getGroup())
        end
    end
    
    if not hasPermission then
        print('[Power Grid] Restorepower permission denied for source: ' .. source)
        return
    end
    
    local zone = tonumber(args[1])
    if not zone or zone < 1 or zone > 3 then
        if Config.Framework == 'ox' then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Power Grid',
                description = 'Usage: /restorepower [1-3]',
                type = 'error'
            })
        else
            TriggerClientEvent('esx:showNotification', source, '~r~Usage: /restorepower [1-3]')
        end
        return
    end
    
    if activeBlackouts[zone] then
        RestorePower(zone)
        if Config.Framework == 'ox' then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Power Grid',
                description = 'Power manually restored in zone ' .. zone,
                type = 'success'
            })
        else
            TriggerClientEvent('esx:showNotification', source, '~g~Power manually restored in zone ' .. zone)
        end
    else
        if Config.Framework == 'ox' then
            TriggerClientEvent('ox_lib:notify', source, {
                title = 'Power Grid',
                description = 'No active blackout in zone ' .. zone,
                type = 'error'
            })
        else
            TriggerClientEvent('esx:showNotification', source, '~r~No active blackout in zone ' .. zone)
        end
    end
end, false)

TriggerEvent('chat:addSuggestion', '/restorepower', 'Manually restore power in a specific zone', {
    { name = 'zone', help = '1: City | 2: Sandy Shores | 3: Paleto Bay' }
})

RegisterCommand('checkblackouts', function(source, args, rawCommand)
    local hasPermission = false
    
    if Config.Framework == 'ox' then
        hasPermission = IsPlayerAceAllowed(source, 'command.cutpower')
    else
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            hasPermission = IsPlayerAceAllowed(source, 'command.cutpower') or xPlayer.getGroup() == 'admin' or xPlayer.getGroup() == 'superadmin'
        end
    end
    
    if not hasPermission then return end
    
    local count = 0
    for zone, data in pairs(activeBlackouts) do
        count = count + 1
        print(string.format('[Power Grid] Zone %d: %d boxes (%d fixed)', zone, #data.boxes, CountFixedBoxesInZone(data.boxes)))
    end
    
    if count == 0 then
        print('[Power Grid] No active blackouts')
    end
    
    if Config.Framework == 'ox' then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Power Grid',
            description = 'Active blackouts: ' .. count .. '\nCheck server console for details',
            type = 'info'
        })
    else
        TriggerClientEvent('esx:showNotification', source, 'Active blackouts: ' .. count .. '\nCheck server console')
    end
end, false)

function CountFixedBoxesInZone(boxes)
    local count = 0
    for i = 1, #boxes do
        if boxes[i].fixed then
            count = count + 1
        end
    end
    return count
end