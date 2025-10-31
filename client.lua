local isBlackout = false
local currentZone = 0
local brokenBoxes = {}
local tabletOpen = false
local tabletProp = nil
local nearestPowerBox = nil
local checkThread = false
local sparkEffects = {}

if Config.Framework == 'esx' then
    ESX = ESX
    if Config.UseOldESX then
        ESX = nil
        Citizen.CreateThread(function()
            while ESX == nil do
                TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
                Citizen.Wait(0)
            end
        end)
    end
end

local function ShowNotification(msg, type)
    if Config.Framework == 'ox' then
        lib.notify({
            title = 'Power Grid',
            description = msg,
            type = type or 'info'
        })
    else
        ESX.ShowNotification(msg)
    end
end

local function ShowAdvancedNotification(title, subtitle, msg, icon, iconType)
    if Config.Framework == 'ox' then
        local notifType = 'info'
        if string.find(msg, '~r~') then notifType = 'error' end
        if string.find(msg, '~g~') then notifType = 'success' end
        
        lib.notify({
            title = title,
            description = msg:gsub('~%w~', ''),
            type = notifType,
            duration = 7000
        })
    else
        ESX.ShowAdvancedNotification(title, subtitle, msg, icon, iconType, false)
    end
end

local function GetClosestPowerBox()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local closest = nil
    local closestDist = 3.0
    
    for i = 1, #brokenBoxes do
        local box = brokenBoxes[i]
        if box and not box.fixed then
            local dist = #(coords - box.coords)
            if dist < closestDist then
                closest = box
                closestDist = dist
            end
        end
    end
    
    return closest
end

local function CreateSparkEffect(coords)
    if not Config.SparkEffect then return end
    
    RequestNamedPtfxAsset("core")
    while not HasNamedPtfxAssetLoaded("core") do
        Citizen.Wait(0)
    end
    
    UseParticleFxAsset("core")
    local spark = StartParticleFxLoopedAtCoord("ent_amb_elec_crackle", coords.x, coords.y, coords.z + 1.0, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
    return spark
end

local function RemoveSparkEffect(effect)
    if effect then
        StopParticleFxLooped(effect, false)
    end
end

local function StartProximityCheck()
    if checkThread then return end
    checkThread = true
    
    Citizen.CreateThread(function()
        while #brokenBoxes > 0 do
            local sleep = 500
            local playerCoords = GetEntityCoords(PlayerPedId())
            nearestPowerBox = GetClosestPowerBox()
            
            for i = 1, #brokenBoxes do
                local box = brokenBoxes[i]
                if box and not box.fixed then
                    local dist = #(playerCoords - box.coords)
                    
                    if dist < Config.SparkDistance then
                        sleep = 0
                        if not sparkEffects[i] then
                            sparkEffects[i] = CreateSparkEffect(box.coords)
                        end
                    else
                        if sparkEffects[i] then
                            RemoveSparkEffect(sparkEffects[i])
                            sparkEffects[i] = nil
                        end
                    end
                end
            end
            
            if nearestPowerBox then
                sleep = 0
                local coords = nearestPowerBox.coords
                DrawMarker(27, coords.x, coords.y, coords.z - 0.98, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.0, 255, 50, 50, 100, false, true, 2, false, nil, nil, false)
                
                if Config.Framework == 'ox' then
                    lib.showTextUI('[E] Repair Power Box', {
                        position = "left-center",
                        icon = 'bolt',
                    })
                else
                    ESX.ShowHelpNotification('Press ~INPUT_CONTEXT~ to use ~b~/powerfix~w~ to repair the power box')
                end
            else
                if Config.Framework == 'ox' then
                    lib.hideTextUI()
                end
            end
            
            Citizen.Wait(sleep)
        end
        
        for i, effect in pairs(sparkEffects) do
            RemoveSparkEffect(effect)
            sparkEffects[i] = nil
        end
        
        nearestPowerBox = nil
        checkThread = false
        if Config.Framework == 'ox' then
            lib.hideTextUI()
        end
    end)
end

RegisterNetEvent('mb_powerbox:triggerBlackout')
AddEventHandler('mb_powerbox:triggerBlackout', function(zone, boxes)
    if isBlackout then return end
    
    isBlackout = true
    currentZone = zone
    brokenBoxes = boxes
    
    if zone == 0 or zone == currentZone then
        SetArtificialLightsState(true)
        SetArtificialLightsStateAffectsVehicles(false)
        PlaySoundFrontend(-1, "Power_Down", "DLC_HEIST_HACKING_SNAKE_SOUNDS", 1)
        
        local zoneName = zone == 0 and "All Zones" or Config.Zones[zone].name
        ShowAdvancedNotification('POWER OUTAGE', zoneName, '~r~Power grid failure detected~w~\nRepair power boxes to restore power', Config.NotifyImageBlackoutON, 5)
    end
    
    StartProximityCheck()
end)

RegisterNetEvent('mb_powerbox:restorePower')
AddEventHandler('mb_powerbox:restorePower', function(zone)
    if not isBlackout then return end
    
    if zone == 0 or zone == currentZone then
        isBlackout = false
        currentZone = 0
        brokenBoxes = {}
        nearestPowerBox = nil
        
        for i, effect in pairs(sparkEffects) do
            RemoveSparkEffect(effect)
            sparkEffects[i] = nil
        end
        
        SetArtificialLightsState(false)
        SetArtificialLightsStateAffectsVehicles(true)
        PlaySoundFrontend(-1, "police_notification", "DLC_AS_VNT_Sounds", 1)
        
        local zoneName = zone == 0 and "All Zones" or Config.Zones[zone].name
        ShowAdvancedNotification('POWER RESTORED', zoneName, '~g~Power grid operational~w~\nAll systems online', Config.NotifyImageBlackoutOFF, 5)
    end
end)

RegisterNetEvent('mb_powerbox:updateBoxes')
AddEventHandler('mb_powerbox:updateBoxes', function(boxes)
    for i = 1, #brokenBoxes do
        if brokenBoxes[i].fixed and sparkEffects[i] then
            RemoveSparkEffect(sparkEffects[i])
            sparkEffects[i] = nil
        end
    end
    
    brokenBoxes = boxes
    
    if tabletOpen then
        local boxesData = {}
        for i = 1, #brokenBoxes do
            local box = brokenBoxes[i]
            table.insert(boxesData, {
                id = i,
                zone = Config.Zones[box.zone].label,
                coords = {x = math.floor(box.coords.x), y = math.floor(box.coords.y), z = math.floor(box.coords.z)},
                fixed = box.fixed
            })
        end
        
        SendNUIMessage({
            action = 'updateTablet',
            boxes = boxesData,
            totalBoxes = #brokenBoxes,
            fixedBoxes = CountFixedBoxes()
        })
    end
    
    if #brokenBoxes == 0 then
        nearestPowerBox = nil
    end
end)

RegisterNUICallback('closeTablet', function(data, cb)
    print('[Power Grid Client] Close tablet callback received')
    CloseTablet()
    cb('ok')
end)

RegisterNUICallback('setWaypoint', function(data, cb)
    print('[Power Grid Client] Set waypoint callback received for box:', data.boxId)
    local boxId = tonumber(data.boxId)
    if boxId and brokenBoxes[boxId] then
        local coords = brokenBoxes[boxId].coords
        SetNewWaypoint(coords.x, coords.y)
        ShowNotification('Waypoint set to power box location', 'success')
        print('[Power Grid Client] Waypoint set to:', coords.x, coords.y)
    else
        print('[Power Grid Client] Box not found:', boxId)
    end
    cb('ok')
end)

function OpenTablet()
    if tabletOpen then return end
    print('[Power Grid Client] Opening tablet')
    tabletOpen = true
    
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    
    local model = GetHashKey(Config.TabletProp)
    RequestModel(model)
    while not HasModelLoaded(model) do
        Citizen.Wait(0)
    end
    
    tabletProp = CreateObject(model, coords.x, coords.y, coords.z + 0.2, true, true, true)
    AttachEntityToEntity(tabletProp, ped, GetPedBoneIndex(ped, 28422), -0.05, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    
    RequestAnimDict(Config.TabletAnimation.dict)
    while not HasAnimDictLoaded(Config.TabletAnimation.dict) do
        Citizen.Wait(0)
    end
    TaskPlayAnim(ped, Config.TabletAnimation.dict, Config.TabletAnimation.anim, 8.0, -8, -1, 49, 0, 0, 0, 0)
    
    local boxesData = {}
    for i = 1, #brokenBoxes do
        local box = brokenBoxes[i]
        table.insert(boxesData, {
            id = i,
            zone = Config.Zones[box.zone].label,
            coords = {x = math.floor(box.coords.x), y = math.floor(box.coords.y), z = math.floor(box.coords.z)},
            fixed = box.fixed
        })
    end
    
    print('[Power Grid Client] Sending NUI message with', #boxesData, 'boxes')
    
    SendNUIMessage({
        action = 'openTablet',
        boxes = boxesData,
        totalBoxes = #brokenBoxes,
        fixedBoxes = CountFixedBoxes()
    })
    
    Citizen.Wait(150)
    
    print('[Power Grid Client] Setting NUI focus')
    SetNuiFocus(true, true)
end

function CloseTablet()
    if not tabletOpen then return end
    print('[Power Grid Client] Closing tablet')
    tabletOpen = false
    
    SetNuiFocus(false, false)
    
    Citizen.Wait(50)
    
    SendNUIMessage({action = 'closeTablet'})
    
    local ped = PlayerPedId()
    ClearPedSecondaryTask(ped)
    
    if DoesEntityExist(tabletProp) then
        DeleteObject(tabletProp)
        tabletProp = nil
    end
    
    for i = 0, 2 do
        EnableAllControlActions(i)
    end
    
    print('[Power Grid Client] Tablet closed, controls restored')
end

function CountFixedBoxes()
    local count = 0
    for i = 1, #brokenBoxes do
        if brokenBoxes[i].fixed then
            count = count + 1
        end
    end
    return count
end

RegisterCommand(Config.TabletCommand, function()
    print('[Power Grid Client] Tablet command executed')
    if not isBlackout then
        ShowNotification('No active power outage', 'error')
        return
    end
    
    if tabletOpen then
        print('[Power Grid Client] Tablet already open, closing')
        CloseTablet()
    else
        print('[Power Grid Client] Opening tablet')
        OpenTablet()
    end
end, false)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        if tabletOpen then
            if IsControlJustPressed(0, 322) or IsControlJustPressed(0, 177) then
                print('[Power Grid Client] ESC key pressed, closing tablet')
                CloseTablet()
            end
        else
            Citizen.Wait(500)
        end
    end
end)

RegisterCommand(Config.FixPowerCommand, function()
    if not nearestPowerBox or nearestPowerBox.fixed then
        ShowNotification('No power box nearby', 'error')
        return
    end
    
    local ped = PlayerPedId()
    
    if Config.Framework == 'ox' then
        if lib.progressCircle({
            duration = Config.PowerBoxFixTime,
            position = 'bottom',
            useWhileDead = false,
            canCancel = true,
            disable = {
                car = true,
                move = true,
                combat = true,
            },
            anim = {
                dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@',
                clip = 'machinic_loop_mechandplayer'
            },
        }) then
            TriggerServerEvent('mb_powerbox:fixBox', nearestPowerBox.id)
        else
            ShowNotification('Repair cancelled', 'error')
        end
    else
        ShowNotification('Repairing power box...', 'info')
        
        RequestAnimDict("anim@amb@clubhouse@tutorial@bkr_tut_ig3@")
        while not HasAnimDictLoaded("anim@amb@clubhouse@tutorial@bkr_tut_ig3@") do
            Citizen.Wait(0)
        end
        TaskPlayAnim(ped, "anim@amb@clubhouse@tutorial@bkr_tut_ig3@", "machinic_loop_mechandplayer", 8.0, -8, -1, 16, 0, 0, 0, 0)
        
        Citizen.Wait(Config.PowerBoxFixTime)
        
        ClearPedTasks(ped)
        TriggerServerEvent('mb_powerbox:fixBox', nearestPowerBox.id)
    end
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        if isBlackout then
            SetArtificialLightsState(false)
            SetArtificialLightsStateAffectsVehicles(true)
        end
        if tabletOpen then
            CloseTablet()
        end
        for i, effect in pairs(sparkEffects) do
            RemoveSparkEffect(effect)
        end
    end
end)