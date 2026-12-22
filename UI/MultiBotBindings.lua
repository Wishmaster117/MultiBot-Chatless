if not MultiBot then return end

local function frameAt(...)
    local frame = MultiBot.frames and MultiBot.frames["MultiBar"]
    for _, name in ipairs({ ... }) do
        frame = frame and frame.frames and frame.frames[name]
    end
    return frame
end

local function buttonAt(name, ...)
    local frame = frameAt(...)
    return frame and frame.buttons and frame.buttons[name]
end

-- Runs what a left-click on the bar's button runs, so the bar follows the key.
local function click(button)
    if button and type(button.doLeft) == "function" then
        button.doLeft(button)
    end
end

local function menuButton(menu, name)
    return function() click(buttonAt(name, "Left", menu)) end
end

local function groupButton(name, menu)
    return function() click(buttonAt(name, "Right", menu)) end
end

local function rtiButton(name)
    return function() click(buttonAt(name, "Units", "Control", "RTIControl")) end
end

local function isExpanded()
    local button = buttonAt("ExpandStay", "Left")
    return button ~= nil and button:IsShown()
end

local function orderButton(name)
    return buttonAt(isExpanded() and ("Expand" .. name) or name, "Left")
end

-- The bar shows Follow while the bots stay; in the expanded layout the lit button is the order given.
local function isStaying()
    if isExpanded() then
        return buttonAt("ExpandStay", "Left").state == true
    end

    local follow, stay = buttonAt("Follow", "Left"), buttonAt("Stay", "Left")
    return follow ~= nil and follow:IsShown() and not (stay ~= nil and stay:IsShown())
end

local function togglePassive()
    local mode = buttonAt("Mode", "Left")
    if mode and mode.state == true and mode._mbModeName == "PASSIVE" then
        click(mode)
        return
    end

    -- The menu entry also leaves Grind first.
    click(buttonAt("Passive", "Left", "Mode"))
end

local function toggleUI()
    -- The bar holds secure buttons, so hiding it in combat is blocked.
    if InCombatLockdown() or not MultiBot.ToggleMainUIVisibility then
        return
    end

    MultiBot.ToggleMainUIVisibility()
end

local HANDLERS = {
    FOLLOW = function() click(orderButton("Follow")) end,
    STAY = function() click(orderButton("Stay")) end,
    TOGGLE_FOLLOW_STAY = function() click(orderButton(isStaying() and "Follow" or "Stay")) end,
    FLEE = menuButton("Flee", "Flee"),
    ATTACK_ALL = menuButton("Attack", "Attack"),
    ATTACK_TANK = menuButton("Attack", "Tank"),
    ATTACK_DPS = menuButton("Attack", "Dps"),
    ATTACK_MELEE = menuButton("Attack", "Melee"),
    ATTACK_RANGED = menuButton("Attack", "Ranged"),
    ATTACK_RTI = rtiButton("AttackSelectedRTITargets"),
    PULL_RTI = rtiButton("PullSelectedRTITargets"),
    SUMMON = groupButton("Summon"),
    DRINK = groupButton("Drink", "GroupActionsMenu"),
    RELEASE = groupButton("Release", "GroupActionsMenu"),
    REVIVE = groupButton("Revive", "GroupActionsMenu"),
    PASSIVE = togglePassive,
    TOGGLE_UI = toggleUI,
}

function MultiBot.RunKeyBinding(name)
    local handler = HANDLERS[name]
    if handler then
        handler()
    end
end

_G["BINDING_HEADER_MULTIBOT"] = MultiBot.L("binding.header")
for name in pairs(HANDLERS) do
    _G["BINDING_NAME_MULTIBOT_" .. name] = MultiBot.L("binding." .. string.lower(name))
end
