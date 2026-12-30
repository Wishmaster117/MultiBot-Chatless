-- UI-04A: overview and staged strategy configuration.
local T, W, S
local Modern = {}
MultiBot.Modern = Modern

local function L(key)
    return MultiBot.L("modern." .. key)
end

function Modern.GetMode()
    local store = MultiBot.Store.GetUIChildStore("modernInterface")
    return store and store.mode == "modern" and "modern" or "classic"
end

function Modern.SetModeAndReload(mode)
    if mode ~= "classic" and mode ~= "modern" then return false end
    if InCombatLockdown and InCombatLockdown() then
        UIErrorsFrame:AddMessage(L("combat_block"), 1, 0.3, 0.3)
        return false
    end
    if Modern.GetMode() == mode then return true end
    local ui = MultiBot.Store.EnsureUIStore()
    if type(ui.modernInterface) ~= "table" then ui.modernInterface = {} end
    ui.modernInterface.mode = mode
    ReloadUI()
    return true
end

-- Read only; the original roster/filter and its existing objects are authoritative.
local validRosters = { players=true, friends=true, members=true, actives=true, favorites=true }
function Modern.ReadRoster()
    local bar = MultiBot.frames and MultiBot.frames.MultiBar
    local selector = bar and bar.buttons and bar.buttons.Units
    local units = bar and bar.frames and bar.frames.Units
    local index = MultiBot.index
    local roster = selector and selector.roster
    local filter = selector and selector.filter or "none"
    if not validRosters[roster] then roster = "players" end
    local source = index and index[roster]
    if filter ~= "none" then
        source = index and index.classes and index.classes[roster] and index.classes[roster][filter]
    end
    local entries, seen = {}, {}
    if type(source) == "table" and units and units.buttons then
        for _, name in ipairs(source) do
            if type(name) == "string" and name ~= "" and units.buttons[name]
                and not seen[string.lower(name)] then
                seen[string.lower(name)] = true
                entries[#entries + 1] = { name=name, button=units.buttons[name] }
            end
        end
    end
    return entries, roster, filter
end

function Modern.ResolveSelection(entries, previous, offset)
    local count = #entries
    if count == 0 then return nil, 0 end
    local position = 1
    for i, item in ipairs(entries) do
        if item.name == previous then position = i; break end
    end
    position = ((position - 1 + (offset or 0)) % count) + 1
    return entries[position], position
end

-- Reuse the exact roster-specific online authority; do not infer it from
-- whether a strategy snapshot happens to be present.
local function isSelf(item)
    local player = UnitName("player")
    return item and type(player) == "string" and string.lower(item.name) == string.lower(player)
end

local function rosterOnline(item, roster)
    local resolver = MultiBot.IsUnitBotOnline
    if roster == "players" then resolver = MultiBot.IsBridgePlayerRosterBotOnline or resolver
    elseif roster == "members" then resolver = MultiBot.IsGuildRosterBotOnline or resolver
    elseif roster == "friends" then resolver = MultiBot.IsFriendRosterBotOnline or resolver
    elseif roster == "favorites" then resolver = MultiBot.IsFavoriteRosterBotOnline or resolver end
    return type(resolver) == "function" and resolver(item.button, item.name) or false
end

local function transitioning(state)
    return state == "RESOLVING" or state == "CONNECTING"
        or state == "DISCONNECTING" or state == "DISCONNECT_RESOLVING"
end

function Modern.ReadLifecycle(item, roster)
    if not item then return "empty", nil end
    local bridge, b = MultiBot.bridge, item.button
    if not bridge or bridge.connected ~= true then return "bridge_off", nil end
    if isSelf(item) then
        if b._mbSelfBotPending then return "pending", nil end
        if type(bridge.selfBotLastActive) ~= "boolean" then return "status_unknown", nil end
        return bridge.selfBotLastActive and "self_active" or "self_inactive",
            bridge.selfBotLastActive and "deactivate" or "activate"
    end
    if b._mbAltLifecyclePending or b._mbGroupDisconnectPending
        or transitioning(b._mbGroupLifecyclePhase) or transitioning(b._mbGuildLifecyclePhase)
        or transitioning(b._mbFriendLifecyclePhase) or transitioning(b._mbFavoriteLifecyclePhase) then
        return "pending", nil
    end
    local lifecycle = roster == "players" and b._mbAltState
        or roster == "members" and b._mbGuildBridgeState
        or roster == "friends" and b._mbFriendBridgeState
        or roster == "favorites" and b._mbFavoriteBridgeState
    if transitioning(lifecycle) then return "pending", nil end
    if roster == "players" and b._mbAltGuid and lifecycle ~= "ONLINE" and lifecycle ~= "OFFLINE" then
        return "status_unknown", nil
    end
    local online = rosterOnline(item, roster)
    return online and "online" or "offline", online and "disconnect" or "connect"
end

-- Returns the already implemented legacy lifecycle handler, never a new
-- protocol call. The same guard and pending state remain authoritative.
function Modern.GetLifecycleHandler(item, roster, action)
    if not item or not item.button or not action then return nil end
    local b, bridge, comm = item.button, MultiBot.bridge, MultiBot.Comm
    if not bridge or bridge.connected ~= true or not comm then return nil end
    if isSelf(item) then
        if roster == "players" and (action == "activate" or action == "deactivate")
            and bridge.selfBotCapable == true and type(comm.RunSelfBot) == "function"
            and b._mbSelfBotHandlerBound == true
            and b.state == bridge.selfBotLastActive and type(b.doLeft) == "function" then
            return b.doLeft
        end
        return nil
    end
    if action ~= "connect" and action ~= "disconnect" then return nil end
    if bridge.botLifecycleCapable ~= true or type(comm.RunBotLifecycle) ~= "function" then return nil end
    local wantsConnect = action == "connect"
    local function choose(connect, disconnect)
        if wantsConnect then return connect end
        return disconnect
    end
    if roster == "players" and b._mbAltGuid then
        if bridge.altRosterCapable ~= true then return nil end
        if b._mbAltState ~= (wantsConnect and "OFFLINE" or "ONLINE") then return nil end
        return choose(MultiBot.TryBridgePlayerRosterLeftClick, MultiBot.TryBridgePlayerRosterRightClick)
    end
    if bridge.botTargetResolveCapable ~= true or type(comm.ResolveBotTarget) ~= "function" then return nil end
    if roster == "members" then
        return choose(MultiBot.TryGuildRosterLeftClick, MultiBot.TryGuildRosterRightClick)
    elseif roster == "friends" then
        return choose(MultiBot.TryFriendRosterLeftClick, MultiBot.TryFriendRosterRightClick)
    elseif roster == "favorites" then
        return choose(MultiBot.TryFavoriteRosterLeftClick, MultiBot.TryFavoriteRosterRightClick)
    elseif roster == "actives" or (roster == "players" and b.bridge ~= nil) then
        if type(MultiBot.IsBridgeRosterBotActive) ~= "function" or not MultiBot.IsBridgeRosterBotActive(item.name) then return nil end
        return choose(MultiBot.TryStructuredGroupReconnect, MultiBot.TryStructuredGroupDisconnect)
    end
    return nil
end

function Modern.ReadState(item, roster)
    local state = Modern.ReadLifecycle(item, roster)
    if state ~= "online" and state ~= "self_active" then return nil, state end
    if isSelf(item) and MultiBot.bridge.selfStrategyCapable ~= true then return nil, "unknown" end
    local entry = MultiBot.GetCachedBridgeState(item.name)
    if type(entry) ~= "table" or type(entry.combat) ~= "string"
        or type(entry.normal) ~= "string" then return nil, "unknown" end
    return entry, "cached"
end

-- Escape WoW markup in data; never interpret server strings as UI formatting.
local function safe(value)
    return (tostring(value or ""):gsub("|", "||"):gsub("[%c]", " "))
end

function Modern.SplitStrategies(raw)
    local lines = {}
    if type(raw) == "string" then
        for token in string.gmatch(raw, "([^,]+)") do
            token = token:gsub("^%s+", ""):gsub("%s+$", "")
            if token ~= "" then lines[#lines + 1] = safe(token) end
        end
    end
    return lines
end

local function talentPoint(value)
    local point = tonumber(value)
    if not point or point < 0 or point > 71 or point ~= math.floor(point) then return nil end
    return point
end

-- DETAIL and STATE are separate caches. Do not infer talent trees from CO/NC.
function Modern.ReadTalentSummary(item)
    if not item or not MultiBot.bridge or MultiBot.bridge.connected ~= true then return nil end
    local detail = MultiBot.GetCachedBridgeDetail(item.name)
    if type(detail) ~= "table" or type(detail.name) ~= "string"
        or string.lower(detail.name) ~= string.lower(item.name) then return nil end
    local p1, p2, p3 = talentPoint(detail.talent1), talentPoint(detail.talent2), talentPoint(detail.talent3)
    if not p1 or not p2 or not p3 then return nil end
    local class = MultiBot.toClass(detail.className or detail.class or "")
    local maximum = math.max(p1, p2, p3)
    local spec = L("spec_unknown")
    if maximum == 0 then
        spec = L("spec_none")
    else
        local points, tab, tied = {p1, p2, p3}, nil, false
        for i, value in ipairs(points) do
            if value == maximum then
                if tab then tied = true else tab = i end
            end
        end
        if tied then
            spec = L("spec_mixed")
        elseif class and class ~= "Unknown" then
            local key = "info.talent." .. class .. tab
            local name = MultiBot.L(key)
            if type(name) == "string" and name ~= "" and name ~= key then
                spec = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            end
        end
    end
    return { spec=spec, points=string.format("%d/%d/%d",p1,p2,p3),
        lastUpdateAt=tonumber(detail.lastUpdateAt) }
end

local function font(parent, template, x, y, width)
    local label = parent:CreateFontString(nil, "OVERLAY", template)
    label:SetPoint("TOPLEFT", x, y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    return label
end

local function button(parent, text, x, y, w, callback)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 25)
    b:SetPoint("TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", callback)
    return b
end

local selectedName, selectedScope
local card
local selectedPage = "overview"
-- UI-04B2A: only the visible selected bot is refreshed. Respect pending
-- structured requests, which otherwise supersede one another in Comm.
local refreshPeriod, minRequestGap = 15, 3
local stateRefresh = {}
local function hasOutstandingRequest(bridge, key, selfBot)
    for _, request in pairs(bridge.stateRequests or {}) do
        if type(request) == "table" and (request.global or
            string.lower(request.botName or "") == key) then return true end
    end
    if selfBot then
        return next(bridge.selfStrategyCommands or {}) ~= nil
    end
    for _, command in pairs(bridge.strategyMutationCommands or {}) do
        if type(command) == "table" and (command.scope ~= "BOT" or
            string.lower(command.target or "") == key) then return true end
    end
    return false
end

function Modern.MaybeRefreshState(item, roster, entry, force)
    if not card or not card.window:IsShown() or Modern.GetMode() ~= "modern" or not item or item.name ~= selectedName then return false end
    local bridge, comm = MultiBot.bridge, MultiBot.Comm
    if not bridge or bridge.connected ~= true or bridge.capabilitiesResolved ~= true
        or bridge.stateFramingCapable ~= true or not comm then return false end
    local lifecycle = Modern.ReadLifecycle(item, roster)
    local selfBot = isSelf(item)
    if lifecycle ~= "online" and lifecycle ~= "self_active" then return false end
    local request = selfBot and comm.RequestSelfStrategyState or nil
    if selfBot then
        if bridge.selfStrategyCapable ~= true or bridge.selfBotCapable ~= true
            or type(request) ~= "function" then return false end
    else
        request = comm.RequestState
        if type(request) ~= "function" then return false end
    end
    if S.Status(item) == L("pending") then return false end
    local key = string.lower(item.name)
    if hasOutstandingRequest(bridge,key,selfBot) then return false end
    local now = GetTime()
    if stateRefresh.bridge ~= bridge or stateRefresh.generation ~= bridge.connectionGeneration then
        stateRefresh = {bridge=bridge,generation=bridge.connectionGeneration,attempts={}}
    end
    local age = entry and tonumber(entry.lastUpdateAt)
    if age and age <= now and now-age < (force and minRequestGap or refreshPeriod) then return false end
    if stateRefresh.last and now-stateRefresh.last < minRequestGap then return false end
    local previous = stateRefresh.attempts[key]
    if previous and now-previous < refreshPeriod then return false end
    -- Keep only recent attempts; this also bounds the per-generation map.
    for name, at in pairs(stateRefresh.attempts) do
        if now-at >= refreshPeriod then stateRefresh.attempts[name] = nil end
    end
    stateRefresh.last, stateRefresh.attempts[key] = now, now
    if selfBot then return request() end
    return request(item.name)
end
local function refresh(offset)
    if not card then return end
    S.Update()
    local entries, roster, filter = Modern.ReadRoster()
    local scope = roster .. ":" .. filter
    if scope ~= selectedScope then selectedName = nil; selectedScope = scope end
    local item, position = Modern.ResolveSelection(entries, selectedName, offset)
    local previous = selectedName
    selectedName = item and item.name or nil
    local changed = previous ~= selectedName
    local entry, state = Modern.ReadState(item, roster)
    if changed then card.refreshSelection = true end
    local refreshed = Modern.MaybeRefreshState(item, roster, entry, card.refreshSelection)
    if refreshed or (entry and tonumber(entry.lastUpdateAt) and GetTime()-entry.lastUpdateAt < minRequestGap) then
        card.refreshSelection = nil
    end
    local lifecycle, action = Modern.ReadLifecycle(item, roster)
    local class = item and item.button.class or "Unknown"
    if type(class) ~= "string" or class == "" then class = "Unknown" end
    local classText = MultiBot.GetClassDisplay(class) or class
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[string.upper(class)] or nil
    card.name:SetText(item and safe(item.name) or L("empty"))
    card.name:SetTextColor(color and color.r or 1, color and color.g or 0.82, color and color.b or 0.3)
    card.icon:SetTexture(item and class ~= "Unknown" and class ~= "UNKNOWN"
        and "Interface\\AddOns\\MultiBot\\Icons\\class_" .. string.lower(class) .. ".blp"
        or "Interface\\Icons\\INV_Misc_QuestionMark")
    local level = item and tonumber(item.button.level)
    card.detail:SetText(item and (safe(classText) .. (level and ("  /  " .. string.format(L("level"), level)) or "")
        .. (isSelf(item) and "  /  " .. L("selfbot") or "")) or "")
    local talents = Modern.ReadTalentSummary(item)
    card.spec:SetText(item and (talents and (safe(talents.spec) .. "  /  " .. talents.points)
        or L("talents_unavailable")) or "")
    if talents then T.Color(card.spec, T.text) else T.Color(card.spec, T.muted) end
    local filterText = filter ~= "none" and " / " .. safe(MultiBot.GetClassDisplay(filter) or filter) or ""
    card.roster:SetText(L("roster_" .. roster) .. filterText)
    card.position:SetText(string.format("%d / %d", position, #entries))
    if #entries > 1 then card.prev:Enable(); card.next:Enable()
    else card.prev:Disable(); card.next:Disable() end
    local age = entry and tonumber(entry.lastUpdateAt)
    local status = L(state)
    card.state:SetText(item and L(lifecycle) or "")
    local indicator = T.muted
    if lifecycle == "online" or lifecycle == "self_active" then indicator = T.green
    elseif lifecycle == "offline" or lifecycle == "self_inactive" then indicator = T.red
    elseif lifecycle == "pending" then indicator = T.amber end
    T.Color(card.state, indicator)
    card.dot:SetVertexColor(unpack(indicator))
    if item then card.dot:Show() else card.dot:Hide() end
    card.target = nil
    if item then
        card.action:Show()
        card.action:SetCaption(L(action or (lifecycle == "pending" and "pending" or "status_unknown")))
        if action and type(Modern.GetLifecycleHandler(item, roster, action)) == "function" then
            card.target = {name=item.name, scope=scope, button=item.button, action=action}
            card.action:Enable()
        else
            card.action:Disable()
        end
    else
        card.action:Hide()
    end
    if age then status = status .. "  /  " .. string.format(L("age"), math.max(0, math.floor(GetTime() - age))) end
    card.status:SetText(entry and status or (state == "unknown" and L("unavailable") or ""))
    local talentAge = talents and talents.lastUpdateAt
    card.talentStatus:SetText(talentAge and string.format(L("talents_age"),
        math.max(0, math.floor(GetTime() - talentAge))) or (talents and L("talents_cached") or ""))
    card.nc:SetStrategies(entry and entry.normal, not entry and L("unavailable"), changed, Modern.SplitStrategies)
    card.co:SetStrategies(entry and entry.combat, not entry and L("unavailable"), changed, Modern.SplitStrategies)
    local strategies = selectedPage == "strategies"
    if strategies then
        card.nc:Hide(); card.co:Hide()
        card.editNC:Show(); card.editCO:Show()
        local left,right = S.Groups(item,entry)
        card.editNC:SetGroups(left,item,entry,scope,S)
        card.editCO:SetGroups(right,item,entry,scope,S)
        card.pageStatus:SetText(S.Status(item))
        if S.Status(item)=="" then card.pageStatus:SetText(L("catalog_legend")) end
    else
        card.editNC:Hide(); card.editCO:Hide()
        card.nc:Show(); card.co:Show()
        card.pageStatus:SetText(L("preview_short"))
    end
    card.tabs.overview:SetSelected(not strategies)
    card.tabs.strategies:SetSelected(strategies)
end

function Modern.ClickStrategy(expected)
    if type(expected)~="table" or Modern.GetMode()~="modern" or selectedPage~="strategies"
        or expected.name~=selectedName or expected.scope~=selectedScope then return false end
    local items,roster,filter=Modern.ReadRoster()
    if expected.scope~=roster..":"..filter then return false end
    for _,item in ipairs(items) do
        if item.name==expected.name and item.button==expected.button then
            local entry=Modern.ReadState(item,roster)
            return S.Toggle(item,entry,expected.id,expected.active)
        end
    end
    return false
end

-- Re-resolve the visible target and action at click time; never let a
-- mid-refresh roster change convert a Connect click into Disconnect.
function Modern.ClickLifecycle(expected)
    if type(expected) ~= "table" or Modern.GetMode() ~= "modern" then return false end
    local entries, roster, filter = Modern.ReadRoster()
    if expected.scope ~= roster .. ":" .. filter then return false end
    local item
    for _, candidate in ipairs(entries) do
        if candidate.name == expected.name then item = candidate; break end
    end
    if not item or item.button ~= expected.button then return false end
    local _, action = Modern.ReadLifecycle(item, roster)
    if not action or action ~= expected.action then return false end
    local handler = Modern.GetLifecycleHandler(item, roster, action)
    if type(handler) ~= "function" then return false end
    handler(item.button)
    return true
end

local function createCard()
    local window = CreateFrame("Frame", nil, UIParent)
    window:SetSize(560, 511)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:SetToplevel(true)
    window:EnableMouse(true)
    T.RoundWindow(window, 560, 511, 8)

    local titleBar = CreateFrame("Frame", nil, window)
    titleBar:SetPoint("TOPLEFT", 1, -1)
    titleBar:SetSize(518, 34)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() window:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
    window:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)
    local title = T.Label(titleBar, 13, -1, 494, 14, T.muted, 32)
    title:SetText(L("card_title"))
    W.Button(window, "X", 529, -5, 24, 24, function() window:Hide() end)
    T.Block(window, 1, -35, 558, 1, T.border)

    local c = { window=window }
    MultiBot.AceUI.RegisterWindowEscapeClose({frame=window}, "ModernCard")
    local header = W.Panel(window, 12, -44, 536, 95)
    local iconFrame = W.Panel(header, 10, -13, 51, 51)
    c.icon = iconFrame:CreateTexture(nil, "ARTWORK")
    c.icon:SetPoint("TOPLEFT", 2, -2)
    c.icon:SetSize(47, 47)
    c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    c.name = T.Label(header, 72, -10, 275, 18, T.text, 22)
    c.detail = T.Label(header, 72, -34, 275, 12, T.muted, 18)
    c.spec = T.Label(header, 72, -53, 275, 13, T.text, 19)
    c.dot = T.StatusDot(header, 12, -78, 8)
    c.state = T.Label(header, 25, -75, 320, 10, T.muted, 15)
    c.roster = T.Label(header, 358, -14, 165, 12, T.muted, 24)
    c.roster:SetJustifyH("CENTER")
    c.prev = W.Button(header, "<", 365, -43, 29, 27, function() refresh(-1) end)
    c.next = W.Button(header, ">", 491, -43, 29, 27, function() refresh(1) end)
    c.position = T.Label(header, 395, -43, 95, 14, T.text, 27)
    c.position:SetJustifyH("CENTER")
    -- Separate action row: button text fits long locales without crowding the
    -- arrows. Recheck stored target before delegating a genuine user click.
    c.action = W.Button(header, "", 355, -73, 169, 19, function()
        local expected = card and card.target
        if card then card.target = nil; card.action:Disable() end
        Modern.ClickLifecycle(expected)
        refresh()
    end, 11)
    c.tabs={}
    local tabs={"overview","strategies","general","class","tools"}
    for i,id in ipairs(tabs) do
        local tab=W.Button(window,L("tab_"..id),12+(i-1)*108,-148,104,26,function()
            if id=="overview" or id=="strategies" then selectedPage=id; refresh() end
        end,11)
        c.tabs[id]=tab
        if i>2 then tab:Disable() end
    end
    c.nc = W.StrategyPanel(window, 12, -181, 264, L("nc"), T.nc)
    c.co = W.StrategyPanel(window, 284, -181, 264, L("co"), T.co)
    local function click(expected) Modern.ClickStrategy(expected); refresh() end
    c.editNC=W.StrategyEditor(window,12,-181,264,L("nc"),T.nc,click)
    c.editCO=W.StrategyEditor(window,284,-181,264,L("co"),T.co,click)
    c.editNC:Hide(); c.editCO:Hide()
    T.Block(window, 12, -475, 536, 1, T.border)
    c.status = T.Label(window, 12, -480, 265, 10, T.muted, 13)
    c.talentStatus = T.Label(window, 12, -494, 265, 10, T.muted, 13)
    c.pageStatus = T.Label(window, 280, -480, 268, 10, T.muted, 27)
    c.pageStatus:SetJustifyH("RIGHT")
    local elapsed = 0
    window:SetScript("OnUpdate", function(self, dt)
        if not self:IsShown() then return end
        elapsed = elapsed + dt
        if elapsed >= 0.5 then elapsed = 0; refresh() end
    end)
    return c
end

function Modern.OpenCard()
    if Modern.GetMode() ~= "modern" then
        UIErrorsFrame:AddMessage(L("enable_first"), 1, 0.7, 0.2)
        return
    end
    if not card then
        T, W, S = MultiBot.ModernTheme, MultiBot.ModernWidgets, MultiBot.ModernStrategies
        if type(T) ~= "table" or type(T.RoundWindow) ~= "function"
            or type(W) ~= "table" or type(W.StrategyEditor) ~= "function"
            or type(S) ~= "table" or type(S.Toggle) ~= "function" then
            UIErrorsFrame:AddMessage(L("modules_missing"), 1, 0.3, 0.3)
            return
        end
        card = createCard()
        card.refreshSelection = true
    end
    if card then
        if not card.window:IsShown() then selectedPage="overview"; card.refreshSelection=true end
        card.window:Show(); refresh()
    end
end

function Modern.BuildOptions(parentName)
    local category = CreateFrame("Frame", "MultiBotModernOptions", UIParent)
    category:Hide()
    category.name = L("options")
    category.parent = parentName
    local title = font(category, "GameFontNormalLarge", 16, -16, 500)
    title:SetText(L("options"))
    local desc = font(category, "GameFontHighlight", 16, -50, 440)
    desc:SetText(L("description"))
    local status = font(category, "GameFontNormal", 16, -132, 440)
    local classic = button(category, L("classic_reload"), 16, -158, 300, function()
        Modern.SetModeAndReload("classic")
    end)
    local modern = button(category, L("modern_reload"), 16, -192, 300, function()
        Modern.SetModeAndReload("modern")
    end)
    local open = button(category, L("open"), 16, -235, 300, Modern.OpenCard)
    category:SetScript("OnShow", function()
        local active = Modern.GetMode() == "modern"
        status:SetText(L(active and "current_modern" or "current_classic"))
        if active then classic:Enable(); modern:Disable(); open:Enable()
        else classic:Disable(); modern:Enable(); open:Disable() end
    end)
    if InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(category)
    elseif InterfaceOptionsFrame_AddCategory then InterfaceOptionsFrame_AddCategory(category)
    elseif type(INTERFACEOPTIONS_ADDONCATEGORIES) == "table" then
        table.insert(INTERFACEOPTIONS_ADDONCATEGORIES, category)
    end
end

MultiBot.RegisterCommandAliases("MULTIBOTMODERNCARD", Modern.OpenCard, {"mbcard"})
