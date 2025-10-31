Config = {}

Config.Framework = 'ox'
Config.UseOldESX = false

Config.AutoBlackoutInterval = 21600
Config.PowerBoxFixTime = 10000
Config.MinPowerBoxes = 3
Config.MaxPowerBoxes = 6

Config.SparkEffect = true
Config.SparkDistance = 50.0

Config.NotifyImageBlackoutON = 'CHAR_LESTER_DEATHWISH'
Config.NotifyImageBlackoutOFF = 'CHAR_CALL911'

Config.DiscordLog = true
Config.DiscordWebhook = 'INSERT_WEBHOOK_HERE'

Config.CutPowerCommand = 'cutpower'
Config.FixPowerCommand = 'powerfix'
Config.TabletCommand = 'powertablet'

Config.Zones = {
    [1] = {
        name = "Los Santos City",
        label = "City",
    },
    [2] = {
        name = "Sandy Shores",
        label = "Sandy Shores",
    },
    [3] = {
        name = "Paleto Bay",
        label = "Paleto Bay",
    }
}

Config.PowerBoxes = {
    {zone = 1, coords = vector3(35.98, -1003.49, 29.34), fixed = true},
    {zone = 1, coords = vector3(256.98, -1004.89, 29.28), fixed = true},
    {zone = 1, coords = vector3(-38.10, -1098.36, 26.42), fixed = true},
    {zone = 1, coords = vector3(-200.38, -1160.64, 23.03), fixed = true},
    {zone = 1, coords = vector3(-339.04, -1524.85, 27.71), fixed = true},
    {zone = 1, coords = vector3(127.82, -1295.97, 29.27), fixed = true},
    {zone = 1, coords = vector3(453.29, -1580.30, 29.29), fixed = true},
    {zone = 1, coords = vector3(285.28, -1268.23, 29.44), fixed = true},
    {zone = 1, coords = vector3(-71.61, -1430.23, 29.31), fixed = true},
    {zone = 1, coords = vector3(-592.75, -891.60, 25.91), fixed = true},
    
    {zone = 2, coords = vector3(1689.22, 3750.25, 34.47), fixed = true},
    {zone = 2, coords = vector3(1697.35, 3597.04, 35.55), fixed = true},
    {zone = 2, coords = vector3(1960.13, 3748.74, 32.26), fixed = true},
    {zone = 2, coords = vector3(2558.13, 3757.92, 40.61), fixed = true},
    {zone = 2, coords = vector3(1844.92, 3686.55, 34.27), fixed = true},
    {zone = 2, coords = vector3(2004.37, 3073.12, 47.04), fixed = true},
    {zone = 2, coords = vector3(1741.37, 3281.98, 41.13), fixed = true},
    {zone = 2, coords = vector3(2684.05, 3504.85, 52.88), fixed = true},
    
    {zone = 3, coords = vector3(-378.58, 6062.45, 31.50), fixed = true},
    {zone = 3, coords = vector3(-95.42, 6410.59, 31.64), fixed = true},
    {zone = 3, coords = vector3(31.98, 6596.78, 32.82), fixed = true},
    {zone = 3, coords = vector3(1.97, 6308.88, 31.37), fixed = true},
    {zone = 3, coords = vector3(-144.53, 6204.55, 31.31), fixed = true},
    {zone = 3, coords = vector3(-278.57, 6230.58, 31.70), fixed = true},
    {zone = 3, coords = vector3(-396.84, 6255.24, 31.49), fixed = true},
}

Config.TabletItem = 'power_tablet'
Config.TabletProp = 'prop_cs_tablet'
Config.TabletAnimation = {
    dict = 'amb@code_human_in_bus_passenger_idles@female@tablet@idle_a',
    anim = 'idle_a'
}