local Gathering = {}
MultiBot.Gathering = Gathering

local options = {
    { "enabled", "inv_misc_bell_01" },
    { "mining", "trade_mining" },
    { "herbs", "trade_herbalism" },
    { "coords", "inv_misc_map_01" },
    { "waypoints", "ability_hunter_pathfinding" },
    { "sound", "inv_misc_horn_01" },
}

local function settings()
    local prefs = MultiBot.Store.EnsureUIChildStore("gathering")
    for _, option in ipairs(options) do
        local key = option[1]
        if prefs[key] == nil then prefs[key] = key ~= "enabled" end
    end
    return prefs
end

local function hasTomTom()
    return TomTom and type(TomTom.AddZWaypoint) == "function"
end

local function capable()
    local state = MultiBot.bridge
    return state and state.connected and state.capabilitiesResolved and state.gatheringCapable
end

local function show(key)
    MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. MultiBot.L("gathering." .. key))
end

function Gathering.Sync()
    if not capable() then return end
    local prefs = settings()
    local mask = prefs.enabled and ((prefs.mining and 1 or 0) + (prefs.herbs and 2 or 0)) or 0
    if not MultiBot.Comm.Send("GATHERING_PREFS_SET", tostring(mask)) then
        show("unavailable")
    end
end

function Gathering.Acknowledge(payload)
    if payload == "OFF" and settings().enabled then show("off") end
end

local function playAlertSound()
    PlaySoundFile("Sound\\Interface\\iTellMessage.wav", "Master")
end

function Gathering.Build(parent)
    local root = parent.addButton("Gathering", 0, 180, "trade_mining", MultiBot.L("gathering.menu"))
    local menu = parent.addFrame("GatheringOptions", 30, 180, 28, 180, 30)
    menu:Hide()
    local buttons = {}
    local function refresh()
        local prefs = settings()
        for key, button in pairs(buttons) do
            if prefs[key] and (key ~= "waypoints" or hasTomTom()) then
                button.setEnable()
            else
                button.setDisable()
            end
        end
    end
    for index, option in ipairs(options) do
        local key = option[1]
        local button = menu.addButton(key, (index - 1) * 30, 0, option[2], MultiBot.L("gathering." .. key))
        buttons[key] = button
        button.doLeft = function()
            if not capable() then return show("unavailable") end
            if key == "waypoints" and not hasTomTom() then return show("missing") end
            local prefs = settings()
            prefs[key] = not prefs[key]
            refresh()
            if key == "sound" and prefs.sound then playAlertSound() end
            if index <= 3 then Gathering.Sync() end
        end
    end
    root.doLeft = function()
        if not capable() then return show("unavailable") end
        refresh()
        MultiBot.ShowHideSwitch(menu)
    end
end

local function waypoint(zone, x, y, label)
    local continent, zoneIndex
    for c in ipairs({GetMapContinents()}) do
        for z, name in ipairs({GetMapZones(c)}) do
            if name == zone then
                if continent then return end
                continent, zoneIndex = c, z
            end
        end
    end
    if continent then
        TomTom:AddZWaypoint(continent, zoneIndex, x, y, label, false, true, true, nil, true)
    end
end

function Gathering.Alert(fields, decode)
    if not capable() or #fields ~= 10 then return end
    local prefs = settings()
    local skill = fields[3]
    if not prefs.enabled or not ((skill == "186" and prefs.mining) or (skill == "182" and prefs.herbs)) then
        return
    end
    for i = 2, 8 do
        if not fields[i]:match("^%d+$") or #fields[i] > 10 then return end
    end
    local bot, node, zone = decode(fields[1], 64, false), decode(fields[9], 160, false), decode(fields[10], 128, false)
    local distance, direction = tonumber(fields[4]), tonumber(fields[5])
    local x, y = tonumber(fields[7]) / 10, tonumber(fields[8]) / 10
    if not bot or not node or not zone or direction > 7 or x > 100 or y > 100 or distance > 100 then return end
    local message = string.format(MultiBot.L("gathering.alert"), bot, node, distance,
        MultiBot.L("gathering.dir" .. direction), zone)
    if prefs.coords then message = message .. string.format(" (%.1f, %.1f)", x, y) end
    MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. message)
    if prefs.sound then playAlertSound() end
    if prefs.waypoints and hasTomTom() then waypoint(zone, x, y, node .. " - " .. bot) end
end
