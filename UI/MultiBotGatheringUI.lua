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

-- V1 acknowledges the latest mask, not individual clicks. A new request
-- supersedes all earlier timers, including a retry for the same mask.
local pending
local function current(request)
    return request and request == pending and capable()
        and request.generation == MultiBot.bridge.connectionGeneration
end

local function sendPreferences(request)
    if not MultiBot.Comm.Send("GATHERING_PREFS_SET", request.mask) then
        pending = nil
        return show("unavailable")
    end
    MultiBot.TimerAfter(2, function()
        if not current(request) then return end
        if not request.retried then
            request.retried = true
            return sendPreferences(request)
        end
        pending = nil
        MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. MultiBot.L("gathering.menu")
            .. " - " .. MultiBot.L("invSnapshot.timeout"))
    end)
end

function Gathering.Sync()
    pending = nil
    if not capable() then return end
    local prefs = settings()
    local mask = prefs.enabled and ((prefs.mining and 1 or 0) + (prefs.herbs and 2 or 0)) or 0
    pending = { mask = tostring(mask), generation = MultiBot.bridge.connectionGeneration }
    sendPreferences(pending)
end

function Gathering.Acknowledge(payload)
    if not current(pending) then return end
    if payload ~= "OFF" and payload ~= pending.mask then return end
    pending = nil
    if payload == "OFF" and settings().enabled then show("off") end
end

local function playAlertSound()
    PlaySoundFile("Sound\\Interface\\MapPing.wav", "Master")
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

-- Prefer the AreaTable ID. TomTom needs a unique index from this client,
-- not the map ID or the position in another locale's zone list.
local function localizedZone(area, zone)
    local name = MultiBot.GetLocaleString("gathering.zone." .. area, "")
    if name ~= "" then return name end
    -- Optional translations for additional zones on customized clients.
    local stub = _G.LibStub
    if stub and type(stub.GetLibrary) == "function" then
        local lib = stub:GetLibrary("LibBabble-Zone-3.0", true)
        if lib and type(lib.GetUnstrictLookupTable) == "function" then
            return lib:GetUnstrictLookupTable()[zone]
        end
    end
end

local function waypoint(area, zone, x, y, label)
    local translated = localizedZone(area, zone)
    local continent, zoneIndex
    for c in ipairs({GetMapContinents()}) do
        for z, name in ipairs({GetMapZones(c)}) do
            if name == translated or name == zone then
                if continent then return end
                continent, zoneIndex = c, z
            end
        end
    end
    if continent then
        pcall(TomTom.AddZWaypoint, TomTom, continent, zoneIndex, x, y, label, false, true, true, nil, true)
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
    if not bot or not node or not zone or tonumber(fields[6]) == 0 or direction > 7 or x > 100 or y > 100 or distance > 100 then return end
    local message = string.format(MultiBot.L("gathering.alert"), bot, node, distance,
        MultiBot.L("gathering.dir" .. direction), zone)
    if prefs.coords then message = message .. string.format(" (%.1f, %.1f)", x, y) end
    MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. message)
    if prefs.sound then playAlertSound() end
    if prefs.waypoints and hasTomTom() then waypoint(tonumber(fields[6]), zone, x, y, node .. " - " .. bot) end
end
