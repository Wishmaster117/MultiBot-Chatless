if not MultiBot then return end

local MAIN_FRAME_NAME = "Main"
local MAIN_BUTTON_NAME = "Main"
local MAIN_BUTTON_ICON = "inv_gizmo_02"
local MAIN_FRAME_X = -2
local MAIN_FRAME_Y = 38
local MULTIBAR_LAYOUT_KEY = "MultiBarPoint"
local MAINBAR_BUTTON_ORDER_LAYOUT_KEY = "MainBarButtonsOrder"
local MAINBAR_BUTTON_STEP_Y = 34
local LEFT_LAYOUT_SHIFT = 34
local MAINBAR_AUTOHIDE_HOTSPOT_SIZE = 42
local MAINBAR_AUTOHIDE_UPDATE_INTERVAL = 0.2

local LEFT_LAYOUT_NAMES = {
    "Creator",
    "Beast",
    "Disperse",
    "Loot",
    "BotRTI",
    "Tanker",
    "Attack",
    "Mode",
    "Stay",
    "Follow",
    "ExpandStay",
    "ExpandFollow",
    "Flee",
    "Format",
    "Beast",
}

local LEFT_LAYOUT_FRAME_NAMES = {
    BotRTI = "BotRTIAction",
    Disperse = "DisperseMenu",
    Loot = "LootMenu",
}

local PRE_FORMAT_LEFT_TOGGLE_ORDER = {
    "Creator",
    "Beast",
}

local POST_FORMAT_LEFT_TOGGLE_ORDER = {
    "Disperse",
    "Loot",
}

local leftLayoutBase = nil

local function withLeftRoot(callback)
    local multibar = MultiBot.frames and MultiBot.frames["MultiBar"]
    local leftRoot = multibar and multibar.frames and multibar.frames["Left"]
    if not leftRoot then
        return
    end

    callback(leftRoot, multibar)
end

local function getMainToggleState(name)
    local multibar = MultiBot.frames and MultiBot.frames["MultiBar"]
    local mainFrame = multibar and multibar.frames and multibar.frames["Main"]
    local button = mainFrame and mainFrame.buttons and mainFrame.buttons[name]
    return button and button.state == true
end

local function captureLeftLayoutBase(leftRoot)
    if leftLayoutBase then
        return
    end

    leftLayoutBase = {
        buttons = {},
        frames = {},
    }

    for _, name in ipairs(LEFT_LAYOUT_NAMES) do
        local button = leftRoot.buttons and leftRoot.buttons[name]
        if button then
            leftLayoutBase.buttons[name] = { x = button.x, y = button.y }
        end

        local frameName = LEFT_LAYOUT_FRAME_NAMES[name] or name
        local frame = leftRoot.frames and leftRoot.frames[frameName]
        if frame then
            leftLayoutBase.frames[frameName] = { x = frame.x, y = frame.y }
        end
    end
end

local function setLeftElementX(leftRoot, name, x)
    local button = leftRoot.buttons and leftRoot.buttons[name]
    if button then
        button.setPoint(x, button.y)
    end

    local frameName = LEFT_LAYOUT_FRAME_NAMES[name] or name
    local frame = leftRoot.frames and leftRoot.frames[frameName]
    if frame then
        local baseButton = leftLayoutBase and leftLayoutBase.buttons and leftLayoutBase.buttons[name]
        local baseFrame = leftLayoutBase and leftLayoutBase.frames and leftLayoutBase.frames[frameName]
        local frameOffset = -2
        if baseButton and baseFrame then
            frameOffset = baseFrame.x - baseButton.x
        end
        frame.setPoint(x + frameOffset, frame.y)
    end
end

local function getLeftBaseX(leftRoot, name)
    local baseButton = leftLayoutBase and leftLayoutBase.buttons and leftLayoutBase.buttons[name]
    if baseButton then
        return baseButton.x
    end

    local button = leftRoot.buttons and leftRoot.buttons[name]
    if button then
        return button.x
    end

    return 0
end

local function hideLeftControl(leftRoot, name)
    local frameName = LEFT_LAYOUT_FRAME_NAMES[name] or name
    local frame = leftRoot.frames and leftRoot.frames[frameName]
    if frame then
        frame:Hide()
        if MultiBot.RequestClickBlockerUpdate then
            MultiBot.RequestClickBlockerUpdate(frame)
        end
    end

    local button = leftRoot.buttons and leftRoot.buttons[name]
    if button then
        button:Hide()
    end
end

local leftLayoutPending = false

local function refreshLeftLayout()
    if _G.InCombatLockdown() then
        leftLayoutPending = true
        return
    end
    leftLayoutPending = false
    withLeftRoot(function(leftRoot)
        captureLeftLayoutBase(leftRoot)

        if not leftLayoutBase then
            return
        end

        local preShift = 0
        local postVisibleCount = 0
        local expandEnabled = getMainToggleState("Expand")

        for _, name in ipairs(PRE_FORMAT_LEFT_TOGGLE_ORDER) do
            local button = leftRoot.buttons and leftRoot.buttons[name]
            local enabled = getMainToggleState(name)

            if button then
                if enabled then
                    setLeftElementX(leftRoot, name, -preShift)
                    button:Show()
                    preShift = preShift + LEFT_LAYOUT_SHIFT
                else
                    hideLeftControl(leftRoot, name)
                end
            end
        end

        local formatX = getLeftBaseX(leftRoot, "Format") - preShift
        setLeftElementX(leftRoot, "Format", formatX)

        local postX = formatX - LEFT_LAYOUT_SHIFT
        for _, name in ipairs(POST_FORMAT_LEFT_TOGGLE_ORDER) do
            local button = leftRoot.buttons and leftRoot.buttons[name]
            local enabled = getMainToggleState(name)

            if button then
                if enabled then
                    setLeftElementX(leftRoot, name, postX)
                    button:Show()
                    postVisibleCount = postVisibleCount + 1
                    postX = postX - LEFT_LAYOUT_SHIFT
                else
                    hideLeftControl(leftRoot, name)
                end
            end
        end

        local commonShift = -preShift + ((#POST_FORMAT_LEFT_TOGGLE_ORDER - postVisibleCount) * LEFT_LAYOUT_SHIFT)
        local heavyShift = commonShift
        if expandEnabled then
            heavyShift = heavyShift - LEFT_LAYOUT_SHIFT
        end

        setLeftElementX(leftRoot, "BotRTI", getLeftBaseX(leftRoot, "BotRTI") + heavyShift)
        setLeftElementX(leftRoot, "Tanker", getLeftBaseX(leftRoot, "Tanker") + heavyShift)
        setLeftElementX(leftRoot, "Attack", getLeftBaseX(leftRoot, "Attack") + heavyShift)
        setLeftElementX(leftRoot, "Mode", getLeftBaseX(leftRoot, "Mode") + heavyShift)

        setLeftElementX(leftRoot, "Stay", getLeftBaseX(leftRoot, "Stay") + commonShift)
        setLeftElementX(leftRoot, "Follow", getLeftBaseX(leftRoot, "Follow") + commonShift)
        setLeftElementX(leftRoot, "ExpandStay", getLeftBaseX(leftRoot, "ExpandStay") + commonShift)
        setLeftElementX(leftRoot, "ExpandFollow", getLeftBaseX(leftRoot, "ExpandFollow") + commonShift)
        setLeftElementX(leftRoot, "Flee", getLeftBaseX(leftRoot, "Flee") + commonShift)

        if expandEnabled then
            leftRoot.buttons["ExpandFollow"]:Show()
            leftRoot.buttons["ExpandStay"]:Show()
            leftRoot.buttons["Follow"]:Hide()
            leftRoot.buttons["Stay"]:Hide()
        else
            leftRoot.buttons["ExpandFollow"]:Hide()
            leftRoot.buttons["ExpandStay"]:Hide()

            local followButton = leftRoot.buttons["Follow"]
            local stayButton = leftRoot.buttons["Stay"]
            local followShown = followButton and followButton:IsShown()
            local stayShown = stayButton and stayButton:IsShown()

            -- Garder Follow/Stay mutuellement exclusifs en layout collapsed.
            -- On préserve l'état courant; en cas d'état ambigu, on retombe sur Stay visible.
            if followShown and not stayShown then
                followButton:Show()
                stayButton:Hide()
            else
                stayButton:Show()
                followButton:Hide()
            end
        end
    end)
end

MultiBot.RefreshLeftLayout = refreshLeftLayout

function MultiBot.FlushPendingLeftLayout()
    if leftLayoutPending then refreshLeftLayout() end
end

local function resetDefaultWindowPositions()
    if _G.InCombatLockdown() then return end
    MultiBot.frames["MultiBar"].setPoint(-363, 144)
    MultiBot.inventory.setPoint(-700, -144)
    MultiBot.spellbook.setPoint(-802, 302)
    MultiBot.talent.setPoint(-104, -276)
    MultiBot.reward.setPoint(-754, 238)
    MultiBot.itemus.setPoint(-860, -144)
    MultiBot.iconos.setPoint(-860, -144)
    local statsFrame = MultiBot.EnsureStatsUI and MultiBot.EnsureStatsUI() or MultiBot.stats
    if statsFrame and statsFrame.setPoint then
        statsFrame.setPoint(-60, 560)
    end
end

local function toggleMasters(button)
    if MultiBot.GM ~= true then
        SendChatMessage(MultiBot.L("info.rights"), "SAY")
        return
    end
    if _G.InCombatLockdown() then return end
    MultiBot.SetMastersPreference(not button.state)
end

-- One button row, in UIParent units; with RTSC on the bar sits this far above its resting place.
function MultiBot.GetMainBarRtscShift()
    return 34 * MultiBot.frames["MultiBar"]:GetScale()
end

local function toggleRTSC(button)
    local bar = MultiBot.frames and MultiBot.frames["MultiBar"]
    if not bar or not bar.frames or not bar.frames["RTSC"] then return end
    -- This click also sends a group order. Never queue it for a later group.
    if _G.InCombatLockdown() then return end

    if MultiBot.OnOffSwitch(button) then
        MultiBot.frames["MultiBar"].setPoint(MultiBot.frames["MultiBar"].x, MultiBot.frames["MultiBar"].y + MultiBot.GetMainBarRtscShift())
        MultiBot.frames["MultiBar"].frames["RTSC"]:Show()
        MultiBot.ActionToGroup("rtsc")
        return
    end

    MultiBot.frames["MultiBar"].setPoint(MultiBot.frames["MultiBar"].x, MultiBot.frames["MultiBar"].y - MultiBot.GetMainBarRtscShift())
    MultiBot.frames["MultiBar"].frames["RTSC"]:Hide()
    MultiBot.ActionToGroup("rtsc reset")
end

local function toggleRaidus(button)
    if MultiBot.OnOffSwitch(button) then
        if not MultiBot.raidus._sessionLayoutInitialized then
          MultiBot.raidus.setRaidus()
          if type(MultiBot.raidus.restoreWorkingLayout) == "function" then
            MultiBot.raidus.restoreWorkingLayout()
          end
          if type(MultiBot.raidus.persistWorkingLayout) == "function" then
            MultiBot.raidus.persistWorkingLayout()
          end
          MultiBot.raidus._sessionLayoutInitialized = true
        end
        MultiBot.raidus:Show()
        return
    end

    MultiBot.raidus:Hide()
    end
local function toggleLeftControl(button, controlName)
    withLeftRoot(function(leftRoot)
        local frameName = LEFT_LAYOUT_FRAME_NAMES[controlName] or controlName
        local frame = leftRoot.frames and leftRoot.frames[frameName]
        if frame then
            frame:Hide()
        end

        MultiBot.OnOffSwitch(button)
        refreshLeftLayout()
    end)
end

local function toggleCreator(button)
    toggleLeftControl(button, "Creator")
end

local function toggleBeast(button)
    toggleLeftControl(button, "Beast")
end

local function toggleDisperse(button)
    toggleLeftControl(button, "Disperse")
end

local function toggleLoot(button)
    toggleLeftControl(button, "Loot")
end

local function toggleExpand(button)
    MultiBot.OnOffSwitch(button)
    refreshLeftLayout()
end

local function toggleRelease(button)
    MultiBot.auto.release = MultiBot.OnOffSwitch(button) and true or false
end

local function toggleStats(button)
    local statsFrame = MultiBot.EnsureStatsUI and MultiBot.EnsureStatsUI() or MultiBot.stats
    if not statsFrame then
        return
    end

    if GetNumRaidMembers() > 0 then
        SendChatMessage(MultiBot.L("info.stats"), "SAY")
        return
    end

    if MultiBot.OnOffSwitch(button) then
        MultiBot.auto.stats = true
        for index = 1, GetNumPartyMembers() do
            local botName = UnitName("party" .. index)
            if MultiBot.RequestStatsRefresh then
                MultiBot.RequestStatsRefresh(botName)
            end
        end
        statsFrame:Show()
        return
    end

    MultiBot.auto.stats = false
    for _, value in pairs(statsFrame.frames) do
        value:Hide()
    end
    statsFrame:Hide()
end

local function createRewardButton(mainFrame)
    local rewardButton = mainFrame.addButton(
        "Reward",
        0,
        306,
        "Interface\\AddOns\\MultiBot\\Icons\\reward.blp",
        MultiBot.L("tips.main.reward")
    ):setDisable()

    rewardButton.doRight = function()
        MultiBot.rewardReopenIfAvailable()
    end

    rewardButton.doLeft = function(button)
        local wasSavedEnabled = MultiBot.GetSavedMainBarValue and MultiBot.GetSavedMainBarValue("Reward") == "true"
        local isEnabled = MultiBot.OnOffSwitch(button)

        MultiBot.rewardSetEnabled(isEnabled)

        if MultiBot.SetSavedMainBarValue then
            MultiBot.SetSavedMainBarValue("Reward", MultiBot.IF(isEnabled, "true", "false"))
        end

        if isEnabled and not wasSavedEnabled and MultiBot.rewardShowConfigPopup then
            MultiBot.rewardShowConfigPopup()
        end
    end

    return rewardButton
end

local function createMainActionButton(mainFrame, definition)
    local button = mainFrame.addButton(definition.name, 0, definition.y, definition.icon, MultiBot.L(definition.tip))

    if definition.disabled then
        button:setDisable()
    end

    button.doLeft = definition.doLeft

    if definition.doRight then
        button.doRight = definition.doRight
    end

    return button
end

local function showPullControlError(key)
    if UIErrorsFrame then
        UIErrorsFrame:AddMessage(MultiBot.L(key), 1, 0.25, 0.25, 1)
    end
end

local function setPullControlButtonState(button, enabled)
    if not button then
        return
    end

    button.state = enabled and true or false
    button.mbActive = button.state

    if button.setEnable and button.setDisable then
        if button.state then
            button.setEnable()
        else
            button.setDisable()
        end
        return
    end

    if button.icon and button.icon.SetDesaturated then
        button.icon:SetDesaturated(not button.state)
    end

    if button.border then
        if button.state then
            button.border:Show()
        else
            button.border:Hide()
        end
    end
end

local function resolvePullControlScope(frame)
    local scope = frame and frame._mbPullScope or "BOT"
    local target = ""

    if scope == "BOT" then
        target = UnitName("target") or ""

        if target == "" or target == UnitName("player") then
            showPullControlError("info.pullcontrol.no_selected_bot")
            return nil, nil
        end
    end

    return scope, target
end

local function runPullControlCombatCommands(frame, commands)
    local scope, target = resolvePullControlScope(frame)
    if not scope then
        return false
    end

    local comm = MultiBot.Comm
    if not comm or not comm.RunCombatCommand then
        showPullControlError("info.pullcontrol.bridge")
        return false
    end

    local sent = false

    for _, command in ipairs(commands or {}) do
        if comm.RunCombatCommand(scope, target, command) then
            sent = true
        end
    end

    if not sent then
        showPullControlError("info.pullcontrol.bridge")
    end

    return sent
end

local function runPullControlRtiCommand(frame, command)
    local scope, target = resolvePullControlScope(frame)
    if not scope then
        return false
    end

    local comm = MultiBot.Comm
    if not comm or not comm.RunRtiCommand then
        showPullControlError("info.pullcontrol.bridge")
        return false
    end

    if comm.RunRtiCommand(scope, target, command) then
        return true
    end

    showPullControlError("info.pullcontrol.bridge")
    return false
end

local function pullControlTooltip(owner, key)
    if not owner or not GameTooltip then
        return
    end

    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(MultiBot.L(key), 1, 1, 1, true)
    GameTooltip:Show()
end

local function createPullControlIcon(frame, name, x, y, icon, tipKey, onLeft)
    local button = CreateFrame("Button", nil, frame)
    button:SetWidth(28)
    button:SetHeight(28)
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
    button:RegisterForClicks("LeftButtonDown")
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    button.tipKey = tipKey
    button.state = false

    button.icon = button:CreateTexture(nil, "BACKGROUND")
    button.icon:SetTexture(MultiBot.SafeTexturePath(icon))
    button.icon:SetAllPoints(button)
    if button.icon.SetTexCoord then
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    button.border = button:CreateTexture(nil, "ARTWORK")
    button.border:SetTexture("Interface\\AddOns\\MultiBot\\Icons\\border.blp")
    button.border:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.border:SetWidth(34)
    button.border:SetHeight(34)
    button.border:Hide()

    button:SetScript("OnEnter", function(self)
        pullControlTooltip(self, self.tipKey)
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:SetScript("OnClick", function(self)
        if type(onLeft) == "function" then
            onLeft(self)
        end
    end)

    frame.buttons[name] = button
    return button
end

local function createPullControlScopeButton(frame, name, x, text, tipKey, scope)
    local button = CreateFrame("Button", "MultiBotPullControl" .. name, frame, "UIPanelButtonTemplate")
    button:SetWidth(66)
    button:SetHeight(20)
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -28)
    button:SetText(text)
    button.tipKey = tipKey
    button.scope = scope

    button:SetScript("OnEnter", function(self)
        pullControlTooltip(self, self.tipKey)
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:SetScript("OnClick", function(self)
        frame._mbPullScope = self.scope

        for _, scopeButton in pairs(frame.scopeButtons) do
            scopeButton:SetButtonState(scopeButton == self and "PUSHED" or "NORMAL", scopeButton == self)
        end
    end)

    frame.scopeButtons[name] = button
    return button
end

local function updatePullControlWaitLabel(frame)
    if not frame or not frame.waitLabel then
        return
    end

    frame.waitLabel:SetText("Wait: " .. tostring(frame._mbWaitTime or 0) .. "s")
end

local function setPullControlStates(frame, wait, focus, dpsAssist, dpsAoe)
    setPullControlButtonState(frame.buttons["PullWait"], wait)
    setPullControlButtonState(frame.buttons["PullFocus"], focus)
    setPullControlButtonState(frame.buttons["PullDpsAssist"], dpsAssist)
    setPullControlButtonState(frame.buttons["PullDpsAoe"], dpsAoe)
end

local function createPullControlFrame(mainFrame, pullButton)
    local frame = CreateFrame("Frame", "MultiBotPullControlFrame", mainFrame)
    frame:SetWidth(232)
    frame:SetHeight(176)
    frame:SetFrameLevel((mainFrame:GetFrameLevel() or 0) + 12)
    frame:EnableMouse(true)
    frame:Hide()

    if pullButton then
        frame:SetPoint("BOTTOMLEFT", pullButton, "BOTTOMRIGHT", 8, -140)
    else
        frame:SetPoint("TOPLEFT", mainFrame, "TOPRIGHT", 8, -340)
    end

    frame.buttons = {}
    frame.scopeButtons = {}
    frame._mbDropdownManaged = true
    frame._mbPullScope = "BOT"
    frame._mbWaitTime = 3

    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.bg:SetAllPoints(frame)
    frame.bg:SetVertexColor(0, 0, 0, 0.78)

    frame:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
    })
    frame:SetBackdropBorderColor(0.85, 0.85, 0.85, 0.85)

    frame.title = frame:CreateFontString(nil, "ARTWORK")
    frame.title:SetFont("Fonts\\ARIALN.ttf", 12, "OUTLINE")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -8)
    frame.title:SetText("Pull Control")

    createPullControlScopeButton(frame, "ScopeBot", 10, "Selected", "tips.main.pullscopebot", "BOT")
    createPullControlScopeButton(frame, "ScopeGroup", 82, "Party", "tips.main.pullscopegroup", "GROUP")
    createPullControlScopeButton(frame, "ScopeAll", 154, "Raid", "tips.main.pullscopeall", "ALL")
    frame.scopeButtons.ScopeBot:SetButtonState("PUSHED", true)

    frame.waitLabel = frame:CreateFontString(nil, "ARTWORK")
    frame.waitLabel:SetFont("Fonts\\ARIALN.ttf", 11, "OUTLINE")
    frame.waitLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -58)

    local waitSlider = CreateFrame("Slider", "MultiBotPullControlWaitSlider", frame, "OptionsSliderTemplate")
    waitSlider:SetWidth(118)
    waitSlider:SetHeight(16)
    waitSlider:SetPoint("TOPLEFT", frame, "TOPLEFT", 92, -55)
    waitSlider:SetMinMaxValues(0, 10)
    waitSlider:SetValueStep(1)
    waitSlider:SetValue(frame._mbWaitTime)

    if waitSlider.SetObeyStepOnDrag then
        waitSlider:SetObeyStepOnDrag(true)
    end

    if _G.MultiBotPullControlWaitSliderLow then
        _G.MultiBotPullControlWaitSliderLow:SetText("0")
    end
    if _G.MultiBotPullControlWaitSliderHigh then
        _G.MultiBotPullControlWaitSliderHigh:SetText("10")
    end
    if _G.MultiBotPullControlWaitSliderText then
        _G.MultiBotPullControlWaitSliderText:SetText("")
    end

    waitSlider:SetScript("OnValueChanged", function(_, value)
        frame._mbWaitTime = math.floor((tonumber(value) or 0) + 0.5)
        updatePullControlWaitLabel(frame)

        if frame.buttons["PullWait"] and frame.buttons["PullWait"].state then
            runPullControlCombatCommands(frame, {
                "wait for attack time " .. tostring(frame._mbWaitTime or 0),
            })
        end
    end)

    updatePullControlWaitLabel(frame)

    createPullControlIcon(frame, "PullWait", 10, -82, "Spell_Holy_BorrowedTime", "tips.main.pullwait", function(button)
        if button.state then
            if runPullControlCombatCommands(frame, { "wait for attack time 0" }) then
                setPullControlButtonState(button, false)
            end
            return
        end

        if runPullControlCombatCommands(frame, {
            "wait for attack time " .. tostring(frame._mbWaitTime or 0),
        }) then
            setPullControlButtonState(button, true)
        end
    end)

    createPullControlIcon(frame, "PullFocus", 44, -82, "Ability_Hunter_MasterMarksman", "tips.main.pullfocus", function(button)
        local enabled = not button.state
        if runPullControlCombatCommands(frame, { enabled and "co +focus" or "co -focus" }) then
            setPullControlButtonState(button, enabled)
        end
    end)

    createPullControlIcon(frame, "PullDpsAssist", 78, -82, "Ability_Hunter_Assassinate2", "tips.main.pulldpsassist", function(button)
        local enabled = not button.state
        if runPullControlCombatCommands(frame, { enabled and "co +dps assist" or "co -dps assist" }) then
            setPullControlButtonState(button, enabled)
        end
    end)

    createPullControlIcon(frame, "PullDpsAoe", 112, -82, "Spell_Fire_SelfDestruct", "tips.main.pullaoe", function(button)
        local enabled = not button.state
        if runPullControlCombatCommands(frame, { enabled and "co +dps aoe" or "co -dps aoe" }) then
            setPullControlButtonState(button, enabled)
        end
    end)

    createPullControlIcon(frame, "PullPresetSingle", 10, -118, "ability_warrior_punishingblow", "tips.main.pullpresetsingle", function()
        if runPullControlCombatCommands(frame, {
            "wait for attack time 2",
            "co +focus",
            "co +dps assist",
            "co -dps aoe",
        }) then
            frame._mbWaitTime = 2
            waitSlider:SetValue(2)
            setPullControlStates(frame, true, true, true, false)
        end
    end)

    createPullControlIcon(frame, "PullPresetAoe", 44, -118, "spell_fire_meteorstorm", "tips.main.pullpresetaoe", function()
        if runPullControlCombatCommands(frame, {
            "wait for attack time 1",
            "co -focus",
            "co +dps assist",
            "co +dps aoe",
        }) then
            frame._mbWaitTime = 1
            waitSlider:SetValue(1)
            setPullControlStates(frame, true, false, true, true)
        end
    end)

    createPullControlIcon(frame, "PullPresetSafe", 78, -118, "ability_hunter_snipershot", "tips.main.pullpresetsafe", function()
        if runPullControlCombatCommands(frame, {
            "wait for attack time 5",
            "co +focus",
            "co -dps aoe",
        }) then
            frame._mbWaitTime = 5
            waitSlider:SetValue(5)
            setPullControlButtonState(frame.buttons["PullWait"], true)
            setPullControlButtonState(frame.buttons["PullFocus"], true)
            setPullControlButtonState(frame.buttons["PullDpsAoe"], false)
        end
    end)

    createPullControlIcon(frame, "PullPresetReset", 112, -118, "spell_shadow_charm", "tips.main.pullpresetreset", function()
        if runPullControlCombatCommands(frame, {
            "wait for attack time 0",
            "co -focus",
            "co -dps assist",
            "co -dps aoe",
        }) then
            frame._mbWaitTime = 0
            waitSlider:SetValue(0)
            setPullControlStates(frame, false, false, false, false)
        end
    end)

    createPullControlIcon(frame, "PullRtiTarget", 160, -82, "ability_hunter_markedfordeath", "tips.main.pullrti", function()
        runPullControlRtiCommand(frame, "pull rti target")
    end)

    createPullControlIcon(frame, "AttackRtiTarget", 194, -82, "ability_warrior_decisivestrike", "tips.main.attackrti", function()
        runPullControlRtiCommand(frame, "attack rti target")
    end)

    frame.actionsText = frame:CreateFontString(nil, "ARTWORK")
    frame.actionsText:SetFont("Fonts\\ARIALN.ttf", 10, "OUTLINE")
    frame.actionsText:SetPoint("TOPLEFT", frame, "TOPLEFT", 158, -118)
    frame.actionsText:SetWidth(64)
    frame.actionsText:SetJustifyH("CENTER")
    frame.actionsText:SetText("RTI\nActions")

    setPullControlStates(frame, false, false, false, false)

    return frame
end

local function sendMainCombatStrategy(scope, strategyName, enabled)
	local command = "co " .. (enabled and "+" or "-") .. strategyName

	if MultiBot.Comm and type(MultiBot.Comm.RunCombatCommand) == "function" then
		return MultiBot.Comm.RunCombatCommand(scope, "", command)
	end

	return false
end

local function runMainResetCommand(operation)
    local targetName = UnitName("target")
    local scope
    local target = ""

    if targetName ~= nil and targetName ~= "Unknown Entity" then
        scope = "TARGET"
        target = targetName
    elseif GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 then
        scope = "GROUP"
    else
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(MultiBot.L("info.neither"), 1, 0.25, 0.25, 1)
        end
        return false
    end

    if MultiBot.Comm and type(MultiBot.Comm.RunBotResetCommand) == "function" then
        return MultiBot.Comm.RunBotResetCommand(scope, operation, target)
    end

    return false
end

local function showMainCombatStrategyTooltip(owner)
	if not owner or not GameTooltip then
		return
	end

	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetText(owner._mbTip or "", 1, 1, 1, true)
	GameTooltip:Show()
end

local function hideMainCombatStrategyTooltip()
	if GameTooltip then
		GameTooltip:Hide()
	end
end

local function addMainCombatStrategyButton(frame, name, x, y, icon, tipKey, scope, strategyName)
	if not frame then
		return nil
	end

	local button = CreateFrame("Button", "MultiBot" .. name, frame)
	button:SetSize(28, 28)
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
	button:RegisterForClicks("LeftButtonDown")
	button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	button:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
	button._mbTip = MultiBot.L(tipKey)
	button._mbScope = scope
	button._mbStrategyName = strategyName

	button.icon = button:CreateTexture(nil, "BACKGROUND")
	button.icon:SetTexture(MultiBot.SafeTexturePath("Interface\\Icons\\" .. icon))
	button.icon:SetAllPoints(button)

	button.border = button:CreateTexture(nil, "ARTWORK")
	button.border:SetTexture("Interface\\AddOns\\MultiBot\\Icons\\border.blp")
	button.border:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.border:SetSize(34, 34)
	button.border:Hide()

	button:SetScript("OnEnter", showMainCombatStrategyTooltip)
	button:SetScript("OnLeave", hideMainCombatStrategyTooltip)
	button:SetScript("OnClick", function(self)
		local enabled = not self.state
		if sendMainCombatStrategy(self._mbScope, self._mbStrategyName, enabled) then
			setPullControlButtonState(self, enabled)
		end
	end)

	setPullControlButtonState(button, false)

	frame.buttons = frame.buttons or {}
	frame.buttons[name] = button
	return button
end

local function createCombatStrategiesHeader(frame, text, x)
	local label = frame:CreateFontString(nil, "ARTWORK")
	label:SetFont("Fonts\\ARIALN.ttf", 10, "OUTLINE")
	label:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -8)
	label:SetWidth(34)
	label:SetJustifyH("CENTER")
	label:SetText(text)
	return label
end

local function createCombatStrategiesButton(mainFrame)
	local controlFrame = CreateFrame("Frame", "MultiBotCombatStrategiesControl", mainFrame)
	controlFrame:SetSize(92, 138)
	controlFrame:SetFrameLevel((mainFrame:GetFrameLevel() or 0) + 20)
	controlFrame:EnableMouse(true)
	controlFrame._mbDropdownManaged = true
	controlFrame:Hide()

	controlFrame.bg = controlFrame:CreateTexture(nil, "BACKGROUND")
	controlFrame.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
	controlFrame.bg:SetAllPoints(controlFrame)
	controlFrame.bg:SetVertexColor(0, 0, 0, 0.78)

	controlFrame.edge = CreateFrame("Frame", nil, controlFrame)
	controlFrame.edge:SetPoint("TOPLEFT", controlFrame, "TOPLEFT", -1, 1)
	controlFrame.edge:SetPoint("BOTTOMRIGHT", controlFrame, "BOTTOMRIGHT", 1, -1)
	controlFrame.edge:SetBackdrop({
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		edgeSize = 12,
	})
	controlFrame.edge:SetBackdropBorderColor(0.85, 0.85, 0.85, 0.85)

	createCombatStrategiesHeader(controlFrame, "Party", 10)
	createCombatStrategiesHeader(controlFrame, "Raid", 50)

	addMainCombatStrategyButton(controlFrame, "CombatPartyAvoidAoe", 12, -26, "spell_shadow_antishadow", "tips.main.combat.party.avoidaoe", "GROUP", "avoid aoe")
	addMainCombatStrategyButton(controlFrame, "CombatRaidAvoidAoe", 52, -26, "spell_shadow_antishadow.blp", "tips.main.combat.raid.avoidaoe", "ALL", "avoid aoe")
	addMainCombatStrategyButton(controlFrame, "CombatPartySaveMana", 12, -54, "spell_frost_manarecharge.blp", "tips.main.combat.party.savemana", "GROUP", "save mana")
	addMainCombatStrategyButton(controlFrame, "CombatRaidSaveMana", 52, -54, "spell_frost_manarecharge.blp", "tips.main.combat.raid.savemana", "ALL", "save mana")
	addMainCombatStrategyButton(controlFrame, "CombatPartyThreat", 12, -82, "ability_warrior_challange.blp", "tips.main.combat.party.threat", "GROUP", "threat")
	addMainCombatStrategyButton(controlFrame, "CombatRaidThreat", 52, -82, "ability_warrior_challange.blp", "tips.main.combat.raid.threat", "ALL", "threat")
	addMainCombatStrategyButton(controlFrame, "CombatPartyBehind", 12, -110, "ability_backstab.blp", "tips.main.combat.party.behind", "GROUP", "behind")
	addMainCombatStrategyButton(controlFrame, "CombatRaidBehind", 52, -110, "ability_backstab.blp", "tips.main.combat.raid.behind", "ALL", "behind")

	return createMainActionButton(mainFrame, {
		name = "CombatStrategies",
		y = 340,
		icon = "ability_warrior_battleshout",
		tip = "tips.main.combat",
		doLeft = function(button)
			if controlFrame:IsShown() then
				controlFrame:Hide()
				button:setDisable()
				return
			end

			controlFrame:ClearAllPoints()
			controlFrame:SetPoint("RIGHT", button, "LEFT", -6, 0)
			controlFrame:Show()
			button:setEnable()
		end,
	})
end

local mainBarScalePending = false

-- The bar's x/y stay in UIParent units; setPoint divides them by the new scale, so the bottom right corner does not move.
function MultiBot.ApplyMainBarScale()
    local multiBar = MultiBot.frames and MultiBot.frames["MultiBar"]
    if not multiBar then
        return
    end

    -- The client blocks SetScale/SetPoint on the bar in combat; PLAYER_REGEN_ENABLED applies the saved value.
    if InCombatLockdown() then
        mainBarScalePending = true
        return
    end
    local wasPending = mainBarScalePending
    mainBarScalePending = false

    local scale = (MultiBot.GetMainBarScale and MultiBot.GetMainBarScale() or 100) / 100
    if multiBar:GetScale() == scale and not wasPending then
        return
    end

    -- With RTSC on the bar sits one RTSC row above its resting place: keep the bottom of that row where it is.
    local rtscButton = multiBar.frames["Main"] and multiBar.frames["Main"].buttons["RTSC"]
    local rtscOn = rtscButton and rtscButton.state == true
    local y = multiBar.y
    if rtscOn then
        y = y - MultiBot.GetMainBarRtscShift()
    end
    multiBar:SetScale(scale)
    if rtscOn then
        y = y + MultiBot.GetMainBarRtscShift()
    end
    multiBar.setPoint(multiBar.x, y)
end

function MultiBot.FlushPendingMainBarScale()
    if mainBarScalePending then MultiBot.ApplyMainBarScale() end
end

-- Logout can precede the deferred resize. Save the point for the new row height.
function MultiBot.MainBarLogoutY(y)
    if mainBarScalePending and getMainToggleState("RTSC") then
        local delta = 34 * MultiBot.GetMainBarScale() / 100 - MultiBot.GetMainBarRtscShift()
        return math.floor(y + delta + 0.5)
    end
    return y
end

local function saveMultiBarPosition()
    local multiBar = MultiBot.frames and MultiBot.frames["MultiBar"]
    if not multiBar or not MultiBot.SetSavedLayoutValue or not MultiBot.toPoint then
        return
    end

    local offsetX, offsetY = MultiBot.toPoint(multiBar)
    multiBar.x = offsetX
    multiBar.y = offsetY
    MultiBot.SetSavedLayoutValue(MULTIBAR_LAYOUT_KEY, offsetX .. ", " .. offsetY)
    if MultiBot.RefreshMainBarAutoHideState then
        MultiBot.RefreshMainBarAutoHideState()
    end
end

local function isMouseOverFrameNode(node)
    if not node or (node.IsShown and not node:IsShown()) then
        return false
    end

    if node.IsMouseOver and node:IsMouseOver() then
        return true
    end

    local buttons = node.buttons
    if type(buttons) == "table" then
        for _, button in pairs(buttons) do
            if button and button.IsShown and button:IsShown() and button.IsMouseOver and button:IsMouseOver() then
                return true
            end
        end
    end

    local children = node.frames
    if type(children) == "table" then
        for _, child in pairs(children) do
            if isMouseOverFrameNode(child) then
                return true
            end
        end
    end

    return false
end

local syncMainBarDetectorPosition

local function hideMainBarForAutoHide(state)
    if state.hidden or _G.InCombatLockdown() or MultiBot.state == false then
        return
    end

    local multiBar = state.multiBar
    if not multiBar then
        return
    end

    if syncMainBarDetectorPosition then
        syncMainBarDetectorPosition(state)
    end

    multiBar:Hide()
    state.hidden = true
    if state.detector then
        state.detector:Show()
    end
end

local function showMainBarFromAutoHide(state)
    local multiBar = state.multiBar
    if not multiBar then
        return
    end

    if state.hidden then
        if _G.InCombatLockdown() then
            state.revealPending = true
            return
        end
        state.revealPending = false
        if MultiBot.state ~= false then multiBar:Show() end
        state.hidden = false
    end

    if state.detector then
        state.detector:Hide()
    end
end

local function markMainBarInteraction(state)
    state.lastInteraction = GetTime()
    showMainBarFromAutoHide(state)
end

syncMainBarDetectorPosition = function(state)
    local detector = state and state.detector
    local multiBar = state and state.multiBar
    if not detector or not multiBar then
        return
    end

    local hotspotSize = MAINBAR_AUTOHIDE_HOTSPOT_SIZE * multiBar:GetScale()
    detector:SetSize(hotspotSize, hotspotSize)
    detector:ClearAllPoints()
    detector:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", multiBar.x or 0, multiBar.y or 0)
    state.syncedX = multiBar.x or 0
    state.syncedY = multiBar.y or 0
end

local function splitCsv(value)
    if type(value) ~= "string" or value == "" then
        return {}
    end

    local result = {}
    for token in string.gmatch(value, "([^,]+)") do
        local trimmed = string.gsub(token, "^%s*(.-)%s*$", "%1")
        if trimmed ~= "" then
            table.insert(result, trimmed)
        end
    end
    return result
end

local function findOrderIndex(order, name)
    for index, value in ipairs(order) do
        if value == name then
            return index
        end
    end
    return nil
end

local function buildResolvedOrder(defaultOrder, savedOrder)
    local resolved = {}
    local seen = {}

    for _, name in ipairs(savedOrder) do
        if findOrderIndex(defaultOrder, name) and not seen[name] then
            table.insert(resolved, name)
            seen[name] = true
        end
    end

    for _, name in ipairs(defaultOrder) do
        if not seen[name] then
            local insertAt = #resolved + 1
            local defaultIndex = findOrderIndex(defaultOrder, name)

            for index, resolvedName in ipairs(resolved) do
                local resolvedDefaultIndex = findOrderIndex(defaultOrder, resolvedName)
                if resolvedDefaultIndex and defaultIndex and resolvedDefaultIndex > defaultIndex then
                    insertAt = index
                    break
                end
            end

            table.insert(resolved, insertAt, name)
            seen[name] = true
        end
    end

    return resolved
end

local function applyMainButtonOrder(mainFrame, order)
    if not mainFrame or not mainFrame.buttons then
        return
    end

    for index, name in ipairs(order) do
        local button = mainFrame.buttons[name]
        if button and button.setPoint then
            button.setPoint(0, (index - 1) * MAINBAR_BUTTON_STEP_Y)
        end
    end
end

local function saveMainButtonOrder(order)
    if not MultiBot.SetSavedLayoutValue then
        return
    end

    MultiBot.SetSavedLayoutValue(MAINBAR_BUTTON_ORDER_LAYOUT_KEY, table.concat(order, ","))
end

function MultiBot.InitializeMainUI(tMultiBar)
    if not tMultiBar or not tMultiBar.addButton or not tMultiBar.addFrame then
        return nil
    end

    local mainButton = tMultiBar.addButton(MAIN_BUTTON_NAME, 0, 0, MAIN_BUTTON_ICON, MultiBot.L("tips.main.master"))
    mainButton:RegisterForDrag("RightButton")
    local autoHideState = {
        multiBar = MultiBot.frames and MultiBot.frames["MultiBar"],
        hidden = false,
        enabled = false,
        delay = 60,
        elapsed = 0,
        lastInteraction = GetTime(),
        syncedX = nil,
        syncedY = nil,
    }

    local detector = CreateFrame("Frame", "MultiBotMainBarAutoHideDetector", UIParent)
    detector:SetFrameStrata("TOOLTIP")
    detector:SetSize(MAINBAR_AUTOHIDE_HOTSPOT_SIZE, MAINBAR_AUTOHIDE_HOTSPOT_SIZE)
    detector:EnableMouse(true)
    detector:Hide()
    autoHideState.detector = detector

    -- Resync hotspot on every programmatic bar move (layout restore, RTSC restore, reset coords, etc.).
    if autoHideState.multiBar
        and type(autoHideState.multiBar.setPoint) == "function"
        and not autoHideState.multiBar.__mbAutoHideSetPointHooked
    then
        local originalSetPoint = autoHideState.multiBar.setPoint
        autoHideState.multiBar.setPoint = function(...)
            originalSetPoint(...)
            syncMainBarDetectorPosition(autoHideState)
            markMainBarInteraction(autoHideState)
        end
        autoHideState.multiBar.__mbAutoHideSetPointHooked = true
    end

    -- If hidden/shown by external paths, keep detector aligned.
    if autoHideState.multiBar
        and autoHideState.multiBar.HookScript
        and not autoHideState.multiBar.__mbAutoHideOnHideHooked
    then
        autoHideState.multiBar:HookScript("OnHide", function()
            syncMainBarDetectorPosition(autoHideState)
        end)
        autoHideState.multiBar.__mbAutoHideOnHideHooked = true
    end

    detector:SetScript("OnEnter", function()
        markMainBarInteraction(autoHideState)
    end)

    local function applyMoveLockState(moveLocked)
        local locked = moveLocked
        if locked == nil and MultiBot.GetMainBarMoveLocked then
            locked = MultiBot.GetMainBarMoveLocked()
        end
        if locked == nil then
            locked = true
        end
        mainButton.__mbMoveLocked = locked and true or false
    end

    MultiBot.ApplyMainBarMoveLockState = applyMoveLockState
    applyMoveLockState()

    -- Native movement could require a protected StopMovingOrSizing after combat starts.
    -- Track the pointer only while dragging, using the existing update hook.
    local drag
    local function moveWithCursor()
        local x, y = GetCursorPosition()
        local scale = tMultiBar:GetEffectiveScale()
        tMultiBar:SetPoint("BOTTOMRIGHT", drag.x + (x - drag.cx) / scale, drag.y + (y - drag.cy) / scale)
    end

    local function finishDrag()
        if not drag then return end
        drag = nil
        saveMultiBarPosition()
        syncMainBarDetectorPosition(autoHideState)
        autoHideState.lastInteraction = GetTime()
    end

    mainButton:SetScript("OnDragStart", function()
        if _G.InCombatLockdown() then return end
        markMainBarInteraction(autoHideState)
        local moveLocked = mainButton.__mbMoveLocked
        if moveLocked and not IsControlKeyDown() then
            if UIErrorsFrame then
                UIErrorsFrame:AddMessage(MultiBot.L("mainbar.swap.locked"), 1, 0.25, 0.25, 1)
            end
            return
        end

        local cx, cy = GetCursorPosition()
        local x, y = MultiBot.toPoint(tMultiBar)
        -- toPoint returns UIParent units, while SetPoint uses the scaled bar.
        local scale = tMultiBar:GetScale()
        drag = { x = x / scale, y = y / scale, cx = cx, cy = cy }
    end)
    mainButton:SetScript("OnDragStop", function()
        if drag and not _G.InCombatLockdown() then moveWithCursor() end
        finishDrag()
    end)
    tMultiBar:HookScript("OnHide", finishDrag)
    mainButton.doLeft = function(button)
        markMainBarInteraction(autoHideState)
        MultiBot.ShowHideSwitch(button.parent.frames[MAIN_FRAME_NAME])
    end

    local mainFrame = tMultiBar.addFrame(MAIN_FRAME_NAME, MAIN_FRAME_X, MAIN_FRAME_Y)
    mainFrame:Hide()
    mainFrame:HookScript("OnShow", function()
        markMainBarInteraction(autoHideState)
    end)
    mainFrame:HookScript("OnHide", function()
        markMainBarInteraction(autoHideState)
    end)

    -- An explicit /mb or minimap choice supersedes any automatic reveal.
    function MultiBot.MainBarVisibilityApplied()
        autoHideState.hidden = false
        autoHideState.revealPending = false
        autoHideState.lastInteraction = GetTime()
        detector:Hide()
    end

    function MultiBot.ResumeMainBarAfterCombat()
        if _G.InCombatLockdown() then return end
        finishDrag()
        autoHideState.lastInteraction = GetTime()
        autoHideState.elapsed = 0
        if autoHideState.revealPending then showMainBarFromAutoHide(autoHideState) end
    end

    function MultiBot.MainBarAutoHide_NotifyInteraction()
        markMainBarInteraction(autoHideState)
    end

    function MultiBot.RefreshMainBarAutoHideState()
        autoHideState.enabled = MultiBot.GetMainBarAutoHideEnabled and MultiBot.GetMainBarAutoHideEnabled() or false
        autoHideState.delay = MultiBot.GetMainBarAutoHideDelay and MultiBot.GetMainBarAutoHideDelay() or 60
        syncMainBarDetectorPosition(autoHideState)
        if not autoHideState.enabled then
            showMainBarFromAutoHide(autoHideState)
            autoHideState.lastInteraction = GetTime()
        end
    end

    if autoHideState.multiBar and autoHideState.multiBar.HookScript then
        autoHideState.multiBar:HookScript("OnShow", function()
            if autoHideState.enabled and autoHideState.hidden then
                return
            end
            autoHideState.hidden = false
            if autoHideState.detector then
                autoHideState.detector:Hide()
            end
        end)
    end

    mainButton:HookScript("PostClick", function()
        markMainBarInteraction(autoHideState)
    end)

    if autoHideState.multiBar and autoHideState.multiBar.HookScript then
        -- M11 ownership: keep this OnUpdate local for autohide.
        -- Reason: hover/mouse interaction needs near real-time polling to preserve UX.
        autoHideState.multiBar:HookScript("OnUpdate", function(_, elapsed)
            if drag then
                if _G.InCombatLockdown() then finishDrag() else moveWithCursor() end
                return
            end
            autoHideState.elapsed = autoHideState.elapsed + elapsed
            if autoHideState.elapsed < MAINBAR_AUTOHIDE_UPDATE_INTERVAL then
                return
            end
            autoHideState.elapsed = 0
            if _G.InCombatLockdown() then return end

            local configuredEnabled = MultiBot.GetMainBarAutoHideEnabled and MultiBot.GetMainBarAutoHideEnabled() or false
            local configuredDelay = MultiBot.GetMainBarAutoHideDelay and MultiBot.GetMainBarAutoHideDelay() or autoHideState.delay
            if configuredEnabled ~= autoHideState.enabled then
                autoHideState.enabled = configuredEnabled and true or false
                autoHideState.delay = configuredDelay
                if autoHideState.enabled then
                    autoHideState.lastInteraction = GetTime()
                else
                    showMainBarFromAutoHide(autoHideState)
                    autoHideState.lastInteraction = GetTime()
                end
            else
                autoHideState.delay = configuredDelay
            end

            local currentX = autoHideState.multiBar.x or 0
            local currentY = autoHideState.multiBar.y or 0
            if currentX ~= autoHideState.syncedX or currentY ~= autoHideState.syncedY then
                syncMainBarDetectorPosition(autoHideState)
            end

            if not autoHideState.enabled or autoHideState.hidden then
                return
            end

            if isMouseOverFrameNode(autoHideState.multiBar) then
                autoHideState.lastInteraction = GetTime()
                return
            end

            if (GetTime() - autoHideState.lastInteraction) >= autoHideState.delay then
                hideMainBarForAutoHide(autoHideState)
            end
        end)
    end

    MultiBot.RefreshMainBarAutoHideState()

    local defaultMainButtonOrder = {
        "Coords",
        "Masters",
        "RTSC",
        "Raidus",
        "Creator",
        "Beast",
        "Disperse",
        "Loot",
        "Expand",
        "Release",
        "Stats",
        "Reward",
        "CombatStrategies",
        "PullControl",
        "Reset",
        "Actions",
    }
    local savedOrderValue = MultiBot.GetSavedLayoutValue and MultiBot.GetSavedLayoutValue(MAINBAR_BUTTON_ORDER_LAYOUT_KEY) or nil
    local currentMainButtonOrder = buildResolvedOrder(defaultMainButtonOrder, splitCsv(savedOrderValue))
    local selectedSwapButtonName = nil

    local function swapMainButtons(buttonName)
        if _G.InCombatLockdown() then
            selectedSwapButtonName = nil
            return
        end
        if not buttonName then
            return
        end

        if not selectedSwapButtonName then
            selectedSwapButtonName = buttonName
            UIErrorsFrame:AddMessage(MultiBot.L("mainbar.swap.source_prefix") .. buttonName, 1, 0.82, 0, 1)
            return
        end

        if selectedSwapButtonName == buttonName then
            selectedSwapButtonName = nil
            UIErrorsFrame:AddMessage(MultiBot.L("mainbar.swap.cancelled"), 1, 0.25, 0.25, 1)
            return
        end

        local fromIndex = findOrderIndex(currentMainButtonOrder, selectedSwapButtonName)
        local toIndex = findOrderIndex(currentMainButtonOrder, buttonName)
        if not fromIndex or not toIndex then
            selectedSwapButtonName = nil
            return
        end

        currentMainButtonOrder[fromIndex], currentMainButtonOrder[toIndex] =
            currentMainButtonOrder[toIndex], currentMainButtonOrder[fromIndex]

        applyMainButtonOrder(mainFrame, currentMainButtonOrder)
        saveMainButtonOrder(currentMainButtonOrder)

        UIErrorsFrame:AddMessage(MultiBot.L("mainbar.swap.preview_prefix") .. selectedSwapButtonName .. " <-> " .. buttonName, 0.25, 1, 0.25, 1)
        selectedSwapButtonName = nil
    end

    local function wireShiftRightSwap(button, buttonName)
        if not button or not buttonName then
            return
        end

        local originalDoRight = button.doRight
        button.doRight = function(btn)
            if IsShiftKeyDown() then
                swapMainButtons(buttonName)
                return
            end

            if originalDoRight then
                originalDoRight(btn)
            end
        end
    end

    createMainActionButton(mainFrame, {
        name = "Coords",
        y = 0,
        icon = "inv_gizmo_03",
        tip = "tips.main.coords",
        doLeft = function()
            resetDefaultWindowPositions()
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Coords"], "Coords")

    createMainActionButton(mainFrame, {
        name = "Masters",
        y = 34,
        icon = "mail_gmicon",
        tip = "tips.main.masters",
        disabled = true,
        doLeft = function(button)
            toggleMasters(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Masters"], "Masters")

    createMainActionButton(mainFrame, {
        name = "RTSC",
        y = 68,
        icon = "ability_hunter_markedfordeath",
        tip = "tips.main.rtsc",
        disabled = true,
        doLeft = function(button)
            toggleRTSC(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["RTSC"], "RTSC")

    createMainActionButton(mainFrame, {
        name = "Raidus",
        y = 102,
        icon = "inv_misc_head_dragon_01",
        tip = "tips.main.raidus",
        disabled = true,
        doLeft = function(button)
            toggleRaidus(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Raidus"], "Raidus")

    createMainActionButton(mainFrame, {
        name = "Creator",
        y = 136,
        icon = "inv_helmet_145a",
        tip = "tips.main.creator",
        disabled = true,
        doLeft = function(button)
            toggleCreator(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Creator"], "Creator")

    createMainActionButton(mainFrame, {
        name = "Beast",
        y = 170,
        icon = "ability_mount_swiftredwindrider",
        tip = "tips.main.beast",
        disabled = true,
        doLeft = function(button)
            toggleBeast(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Beast"], "Beast")

    createMainActionButton(mainFrame, {
        name = "Disperse",
        y = 204,
        icon = "spell_nature_wispsplode",
        tip = "tips.main.disperse",
        disabled = true,
        doLeft = function(button)
            toggleDisperse(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Disperse"], "Disperse")

    createMainActionButton(mainFrame, {
        name = "Loot",
        y = 238,
        icon = "inv_misc_bag_10",
        tip = "tips.main.loot",
        disabled = true,
        doLeft = function(button)
            toggleLoot(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Loot"], "Loot")

    createMainActionButton(mainFrame, {
        name = "Expand",
        y = 272,
        icon = "Interface\\AddOns\\MultiBot\\Icons\\command_follow.blp",
        tip = "tips.main.expand",
        disabled = true,
        doLeft = function(button)
            toggleExpand(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Expand"], "Expand")

    createMainActionButton(mainFrame, {
        name = "Release",
        y = 306,
        icon = "achievement_bg_xkills_avgraveyard",
        tip = "tips.main.release",
        disabled = true,
        doLeft = function(button)
            toggleRelease(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Release"], "Release")

    createMainActionButton(mainFrame, {
        name = "Stats",
        y = 340,
        icon = "inv_scroll_08",
        tip = "tips.main.stats",
        disabled = true,
        doLeft = function(button)
            toggleStats(button)
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Stats"], "Stats")

    local rewardButton = createRewardButton(mainFrame)
    wireShiftRightSwap(rewardButton, "Reward")

    local combatStrategiesButton = createCombatStrategiesButton(mainFrame)
    wireShiftRightSwap(combatStrategiesButton, "CombatStrategies")

    local pullControlButton = createMainActionButton(mainFrame, {
        name = "PullControl",
        y = 340,
        icon = "ability_hunter_markedfordeath",
        tip = "tips.main.pullcontrol",
        doLeft = function(button)
            if not button._mbPullControlFrame then
                button._mbPullControlFrame = createPullControlFrame(mainFrame, button)
            end

            MultiBot.ShowHideSwitch(button._mbPullControlFrame)
        end,
    })
    wireShiftRightSwap(pullControlButton, "PullControl")

    refreshLeftLayout()

    createMainActionButton(mainFrame, {
        name = "Reset",
        y = 374,
        icon = "inv_misc_tournaments_symbol_gnome",
        tip = "tips.main.reset",
        doLeft = function()
            runMainResetCommand("AI")
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Reset"], "Reset")

    createMainActionButton(mainFrame, {
        name = "Actions",
        y = 408,
        icon = "inv_helmet_02",
        tip = "tips.main.action",
        doLeft = function()
            runMainResetCommand("ACTIONS")
        end,
    })
    wireShiftRightSwap(mainFrame.buttons["Actions"], "Actions")

    applyMainButtonOrder(mainFrame, currentMainButtonOrder)

    return {
        mainButton = mainButton,
        frame = mainFrame,
        rewardButton = rewardButton,
    }
end