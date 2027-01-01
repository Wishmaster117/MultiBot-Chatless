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

-- Use the client's actual party/raid membership, not the selected roster.
-- The old EveryBar uses /invite and /uninvite; no new Bridge command.
local function groupSnapshot(name)
    if type(name) ~= "string" or name == "" or name:find("[%s%c|/]") then return nil end
    if type(GetNumRaidMembers) ~= "function" or type(GetNumPartyMembers) ~= "function" then return nil end
    local raid, party = GetNumRaidMembers(), GetNumPartyMembers()
    if type(raid) ~= "number" or type(party) ~= "number" or raid < 0 or raid > 40
        or party < 0 or party > 4 then return nil end
    local player = UnitName("player")
    if type(player) ~= "string" or player == "" then return nil end
    local key, me = name:lower(), player:lower()
    if key == me then return nil end
    local kind = raid > 0 and "raid" or "group"
    local present, allowed, leader = false, false, false
    local members = {}
    if raid > 0 then
        if type(GetRaidRosterInfo) ~= "function" then return nil end
        local foundMe = false
        for i=1,raid do
            local member, rank = GetRaidRosterInfo(i)
            if type(member) ~= "string" or member == "" or type(rank) ~= "number" then return nil end
            member = member:lower()
            members[#members+1] = member .. ":" .. rank
            if member == me then foundMe=true; allowed=rank==1 or rank==2 end
            if member == key then present=true; leader=rank==2 end
        end
        if not foundMe then return nil end
    else
        if party == 0 then allowed=true
        elseif type(IsPartyLeader) == "function" then
            local rank=IsPartyLeader()
            allowed=rank==true or rank==1
        end
        for i=1,party do
            local member=UnitName("party"..i)
            if type(member) ~= "string" or member == "" then return nil end
            member=member:lower()
            members[#members+1]=member
            if member==key then present=true end
        end
        members[#members+1]=me
    end
    table.sort(members)
    local action=present and "remove" or "invite"
    local slash=present and "UNINVITE" or "INVITE"
    local can=allowed and not leader and (present or (raid>0 and raid<40 or raid==0 and party<4))
        and type(MultiBot.doSlash)=="function" and type(SlashCmdList)=="table"
        and type(SlashCmdList[slash])=="function"
        and not (InCombatLockdown and InCombatLockdown())
    return {action=action,kind=kind,present=present,allowed=can,
        signature=kind..":"..tostring(allowed)..":"..table.concat(members,",")}
end

local groupPending
function Modern.ReadGroupAction(item, roster)
    if not item or isSelf(item) or Modern.ReadLifecycle(item,roster)~="online" then return nil end
    return groupSnapshot(item.name)
end

local function updateGroupPending()
    if not groupPending then return end
    local current=groupSnapshot(groupPending.name)
    if (current and current.present==groupPending.wantPresent) or GetTime()>=groupPending.deadline then
        groupPending=nil
    end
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
    return { spec=spec, points=string.format("%02d/%02d/%02d",p1,p2,p3),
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
    if S.Status(item) == L("pending") or (Modern.WaitInProgress and Modern.WaitInProgress(item,roster)) then return false end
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
local function currentGroupTarget(expected)
    if not card or not card.window:IsShown() or Modern.GetMode()~="modern" or type(expected)~="table"
        or expected.name~=selectedName or expected.scope~=selectedScope or groupPending then return nil end
    local items,roster,filter=Modern.ReadRoster()
    if expected.scope~=roster..":"..filter then return nil end
    for _,item in ipairs(items) do
        if item.name==expected.name and item.button==expected.button then
            local action=Modern.ReadGroupAction(item,roster)
            if action and action.allowed and action.action==expected.action and action.kind==expected.kind
                and action.signature==expected.signature then return action end
        end
    end
end

local function sendGroupAction(expected)
    if not currentGroupTarget(expected) then return false end
    local slash=expected.action=="remove" and "/uninvite" or "/invite"
    local sent=MultiBot.doSlash(slash,expected.name)
    if sent then
        groupPending={name=expected.name,wantPresent=expected.action=="invite",deadline=GetTime()+8}
    end
    return sent==true
end

-- Only clicks may open tools. Never retarget a pending inspection from
-- navigation or the periodic refresh.
local function currentHeaderItem(expected, allowModal)
    if not card or not card.window:IsShown() or (card.confirm:IsShown() and not allowModal)
        or Modern.GetMode()~="modern" or type(expected)~="table"
        or expected.name~=selectedName or expected.scope~=selectedScope then return nil end
    local items,roster,filter=Modern.ReadRoster()
    if expected.scope~=roster..":"..filter then return nil end
    for _,item in ipairs(items) do
        if item.name==expected.name and item.button==expected.button then return item,roster end
    end
end

function Modern.OpenTalents(expected)
    local item,roster=currentHeaderItem(expected)
    if not item or isSelf(item) or Modern.ReadLifecycle(item,roster)~="online" then return false end
    local talent=MultiBot.talent
    if not talent or not MultiBot.auto or not MultiBot.timer or not MultiBot.timer.talent
        or type(talent.doClear)~="function" or type(MultiBot.RequestUnitInspection)~="function"
        or type(MultiBot.toUnit)~="function" then return false end
    if talent.name==item.name and (talent:IsShown() or (talent.inspectionRequest and MultiBot.auto.talent)) then return true end
    local unit=MultiBot.toUnit(item.name)
    if not unit or not UnitExists(unit) or UnitName(unit)~=item.name then
        UIErrorsFrame:AddMessage(L("talents_unavailable"),1,0.3,0.3)
        return false
    end
    if UnitLevel(unit)<10 then
        UIErrorsFrame:AddMessage(MultiBot.L("info.talent.Level"),1,0.3,0.3)
        return false
    end
    local _,classFile=UnitClass(unit)
    local class=MultiBot.toClass(classFile or "")
    if not class or class=="Unknown" then return false end
    local guid=MultiBot.RequestUnitInspection(unit,true)
    if not guid then
        UIErrorsFrame:AddMessage(L("talent_open_failed"),1,0.3,0.3)
        return false
    end
    talent:Hide()
    talent.doClear()
    talent.inspectionRequest={guid=guid,bot=item.name}
    talent.name,talent.class=item.name,class
    MultiBot.timer.talent.elapsed=0
    MultiBot.auto.talent=true
    return true
end

-- One catalogue for the Outils tab and the portrait shortcut. No legacy
-- click simulation or new transport. Self actions use their existing route.
local toolPending={}
local function reportToolFailure(reason, sending)
    local code=tostring(reason or "UNKNOWN")
    if code=="RATE_LIMIT" then code=MultiBot.L("selfaction.reason.RATE_LIMIT") end
    UIErrorsFrame:AddMessage(string.format(MultiBot.L(sending and "selfaction.send_failed" or "selfaction.failed"),code),1,0.3,0.3)
end

local function pendingTool(name,id)
    local key=string.lower(name)..":"..id
    local pending=toolPending[key]
    if pending and GetTime()>=pending.deadline then toolPending[key]=nil; pending=nil end
    return pending,key
end

local function sendTool(item,id,fn,...)
    local pending,key=pendingTool(item.name,id)
    if pending then return false end
    local request={deadline=GetTime()+35}
    toolPending[key]=request
    local args={...}
    args[#args+1]=function(result)
        if toolPending[key]==request then toolPending[key]=nil end
        if type(result)=="table" and result.status~="ok" then reportToolFailure(result.reason,false) end
    end
    local token=fn(unpack(args))
    if not token then
        if toolPending[key]==request then toolPending[key]=nil end
        reportToolFailure(MultiBot.bridge and MultiBot.bridge.lastError or "UNAVAILABLE",true)
    end
    return token and true or false
end

local function selfAvailable(bridge,comm)
    return bridge.selfBotCapable==true and bridge.selfActionCapable==true
        and type(comm.RunSelfAction)=="function"
end

-- Common EveryBar controls. Summon has a token/ACK/timeout already managed
-- by Comm; wait feedback reports the last routed command, not server readback.
local function summonPending(item)
    if not item then return false end
    local bridge=MultiBot.bridge
    for _,request in pairs(bridge and bridge.botSummonCommands or {}) do
        if type(request)=="table" and request.botNameKey==string.lower(item.name) then return true end
    end
    return false
end

local function summonAvailable(item,roster)
    local bridge,comm=MultiBot.bridge,MultiBot.Comm
    return item and not isSelf(item) and Modern.ReadLifecycle(item,roster)=="online"
        and bridge and bridge.botSummonCapable==true and comm and type(comm.RunBotSummon)=="function"
        and not summonPending(item) and not (groupPending and groupPending.name==item.name)
end

function Modern.ClickSummon(expected)
    local item,roster=currentHeaderItem(expected)
    if not summonAvailable(item,roster) then return false end
    local comm=MultiBot.Comm
    local function failure(key,reason)
        local text=string.format(MultiBot.L(key),item.name,tostring(reason or "UNKNOWN"))
        if type(comm.ShowSystemMessage)=="function" then comm.ShowSystemMessage(text)
        else UIErrorsFrame:AddMessage(text,1,0.3,0.3,1) end
    end
    local token=comm.RunBotSummon(item.name,function(result)
        if type(result)=="table" and result.status~="ok" then
            failure("info.every.summon.failed",result.reason)
        end
    end)
    if not token then failure("info.every.summon.send_failed",MultiBot.bridge and MultiBot.bridge.lastError or "UNAVAILABLE") end
    return token and true or false
end

local waits={0,3,5,10}
-- Session only: the BOT delay ACK confirms routing, not value readback.
-- Strategy mutation ACK verifies HasStrategy server-side; a fresh STATE
-- additionally supplies the authoritative strategy shown in the UI.
local waitHistory={}
local function waitStrategyActive(entry)
    if type(entry)~="table" or type(entry.combat)~="string" then return nil end
    for name in string.gmatch(entry.combat,"([^,]+)") do
        if string.lower(name:gsub("^%s+",""):gsub("%s+$",""))=="wait for attack" then return true end
    end
    return false
end

local function waitRecord(item,roster)
    if not item then return nil end
    local key=(isSelf(item) and "self:" or "bot:")..string.lower(item.name)
    local bridge=MultiBot.bridge
    local lifecycle=Modern.ReadLifecycle(item,roster)
    local record=waitHistory[key]
    if record and (not bridge or record.bridge~=bridge or record.generation~=bridge.connectionGeneration
        or (lifecycle~="online" and lifecycle~="self_active")) then
        waitHistory[key]=nil; record=nil
    end
    if record and record.pending then
        if GetTime()>=record.deadline then
            record.pending=false;record.failed=true
        elseif record.phase=="state" then
            local entry=MultiBot.GetCachedBridgeState(item.name)
            local stamp=entry and tonumber(entry.lastUpdateAt)
            if entry~=record.before and stamp and stamp>=record.requestedAt
                and waitStrategyActive(entry)==record.wantActive then
                record.pending=false;record.value=record.routed
            end
        end
    end
    return record,key
end

function Modern.WaitInProgress(item,roster)
    local record=waitRecord(item,roster)
    return record and record.pending or false
end

local function waitAvailable(item,roster)
    local bridge,comm=MultiBot.bridge,MultiBot.Comm
    if not item or not bridge or not comm or bridge.capabilitiesResolved~=true
        or bridge.stateFramingCapable~=true then return false end
    local lifecycle=Modern.ReadLifecycle(item,roster)
    local record=waitRecord(item,roster)
    if (record and record.pending) or S.Status(item)==L("pending")
        or hasOutstandingRequest(bridge,string.lower(item.name),isSelf(item)) then return false end
    if isSelf(item) then
        if lifecycle~="self_active" or not selfAvailable(bridge,comm)
            or bridge.selfStrategyCapable~=true or type(comm.RunSelfStrategyCommand)~="function"
            or type(comm.RequestSelfStrategyState)~="function" then return false end
        for _,pending in pairs(bridge.selfActionCommands or {}) do
            if type(pending)=="table" and pending.action=="WAIT_ATTACK_TIME" then return false end
        end
        return true
    end
    return lifecycle=="online" and bridge.strategyMutationCapable==true
        and type(comm.RunCombatCommand)=="function" and type(comm.RunStrategyCommand)=="function"
        and type(comm.RequestState)=="function"
end

function Modern.ClickWait(expected,value)
    if selectedPage~="general" then return false end
    if value~=0 and value~=3 and value~=5 and value~=10 then return false end
    local item,roster=currentHeaderItem(expected)
    if not waitAvailable(item,roster) then return false end
    local _,key=waitRecord(item,roster)
    local bridge,comm=MultiBot.bridge,MultiBot.Comm
    local name,selfBot=item.name,isSelf(item)
    local record={pending=true,phase="delay",deadline=GetTime()+16,bridge=bridge,
        generation=bridge.connectionGeneration,wantActive=value>0}
    waitHistory[key]=record
    local function valid(phase)
        local lifecycle=Modern.ReadLifecycle(item,roster)
        return waitHistory[key]==record and record.pending and record.phase==phase
            and GetTime()<record.deadline and MultiBot.bridge==bridge and bridge.connected==true
            and bridge.connectionGeneration==record.generation
            and lifecycle==(selfBot and "self_active" or "online")
    end
    local function fail()
        if waitHistory[key]==record and record.pending then
            record.pending=false;record.failed=true
        end
    end
    local function requestState()
        if selfBot then return comm.RequestSelfStrategyState() end
        return comm.RequestState(name)
    end
    local function onStrategy(result)
        if not valid("strategy") then return end
        if type(result)~="table" or result.status~="ok" or result.stateScope~="C"
            or (not selfBot and (result.scope~="BOT" or string.lower(tostring(result.target or ""))~=string.lower(name)
                or result.matched~=1 or result.succeeded~=1 or result.failed~=0)) then
            fail();requestState();return
        end
        record.before=MultiBot.GetCachedBridgeState(name)
        record.requestedAt=GetTime()
        record.phase="state";record.deadline=GetTime()+12
        if not requestState() then fail() end
    end
    local function onDelay(result)
        if not valid("delay") then return end
        if type(result)~="table" or result.status~="ok" then fail();return end
        record.routed=value
        -- Set the delay first (also for zero), so enabling the strategy
        -- never deliberately activates the previously configured duration.
        local change=(record.wantActive and "+" or "-").."wait for attack"
        record.phase="strategy";record.deadline=GetTime()+13
        local sent
        if selfBot then sent=comm.RunSelfStrategyCommand("C",change,onStrategy)
        else sent=comm.RunStrategyCommand("BOT",name,"C",change,onStrategy) end
        if not sent then fail();requestState() end
    end
    local sent
    if selfBot then sent=comm.RunSelfAction("WAIT_ATTACK_TIME",tostring(value),onDelay)
    else sent=comm.RunCombatCommand("BOT",name,"wait for attack time "..tostring(value),onDelay) end
    if sent then return true end
    fail()
    UIErrorsFrame:AddMessage(MultiBot.L("tips.every.combatbridge"),1,0.3,0.3,1)
    return false
end

local function rtiAvailable(item,roster)
    return item and not isSelf(item) and Modern.ReadLifecycle(item,roster)=="online"
        and type(MultiBot.SetStoredBotRTI)=="function" and type(MultiBot.GetStoredBotRTI)=="function"
end

function Modern.ClickRTI(expected,key)
    if selectedPage~="general" then return false end
    local item,roster=currentHeaderItem(expected)
    if not rtiAvailable(item,roster) then return false end
    return MultiBot.SetStoredBotRTI(item.name,key)
end

local tools={
    {id="character",icon="inv_misc_note_05",section="person",available=function(selfBot)
        return not selfBot and type(MultiBot.OpenCharacterInfo)=="function"
    end,run=function(item) return MultiBot.OpenCharacterInfo(item.name) end},
    {id="spellbook",icon="inv_misc_book_09",section="person",botOnly=true,available=function(selfBot,bridge,comm)
        return not selfBot and type(MultiBot.OpenBotSpellbook)=="function" and type(comm.RequestSpellbook)=="function"
    end,run=function(item) return MultiBot.OpenBotSpellbook(item.name) end},
    {id="trainer",icon="spell_holy_magicalsentry",section="person",botOnly=true,
        labelKey="info.trainer.window_title",available=function(selfBot,bridge,comm)
        return not selfBot and bridge.connected==true and type(MultiBot.OpenBotTrainer)=="function"
            and type(comm.RequestTrainer)=="function" and type(comm.RunTrainerLearn)=="function"
    end,run=function(item) return MultiBot.OpenBotTrainer(item.name) end},
    {id="hunterpet",icon="ability_hunter_beasttaming",section="person",botOnly=true,
        labelKey="modern.hunter_pet_title",visible=function(item)
            return item and tostring(item.button.class or ""):upper()=="HUNTER"
        end,available=function(selfBot,bridge,comm,item)
            local quick=MultiBot.HunterQuick
            return not selfBot and bridge.connected==true and (bridge.hunterPetManageCapable==true or bridge.hunterPetControlCapable==true)
                and quick and type(quick.CanTarget)=="function" and quick:CanTarget(item.name)
        end,run=function(item) return MultiBot.HunterQuick:OpenCard(item.name) end},
    {id="inventory",icon="inv_misc_bag_08",section="equipment",botOnly=true,available=function(selfBot,bridge,comm)
        return not selfBot and type(MultiBot.RequestBotInventory)=="function"
    end,run=function(item)
        return MultiBot.RequestBotInventory(item.name,true)
    end},
    {id="outfits",icon="inv_chest_chain_15",section="equipment",botOnly=true,available=function(selfBot,bridge,comm)
        return not selfBot and type(MultiBot.OpenBotOutfits)=="function" and bridge.outfitCapable==true
    end,run=function(item) return MultiBot.OpenBotOutfits(item.name) end},
    {id="enchant",icon="trade_engraving",section="equipment",botOnly=true,available=function(selfBot,bridge,comm,item)
        return not selfBot and type(MultiBot.OpenBotEnchanting)=="function"
            and type(MultiBot.IsBotEnchantingServiceAvailable)=="function"
            and MultiBot.IsBotEnchantingServiceAvailable(item.name)
    end,run=function(item) return MultiBot.OpenBotEnchanting(item.name) end},
    {id="autogear",icon="inv_misc_enggizmos_30",section="equipment",available=function(selfBot,bridge,comm)
        if selfBot then return selfAvailable(bridge,comm) end
        return bridge.autogearOptionsCapable==true and MultiBot.Autogear
            and type(MultiBot.Autogear.Open)=="function"
    end,run=function(item)
        if isSelf(item) then return sendTool(item,"autogear",MultiBot.Comm.RunSelfAction,"AUTOGEAR","") end
        return MultiBot.Autogear.Open(item.name)
    end},
    {id="maintenance",icon="Achievement_Halloween_Smiley_01",section="maintenance",available=function(selfBot,bridge,comm)
        if selfBot then return selfAvailable(bridge,comm) end
        return bridge.botMaintenanceCapable==true and type(comm.RunBotMaintenance)=="function"
    end,run=function(item)
        if isSelf(item) then return sendTool(item,"maintenance",MultiBot.Comm.RunSelfAction,"MAINTENANCE","") end
        return sendTool(item,"maintenance",MultiBot.Comm.RunBotMaintenance,item.name)
    end},
    {id="wipe",icon="Achievement_Halloween_Ghost_01",section="maintenance",danger=true,available=function(selfBot,bridge,comm)
        return not selfBot and bridge.botWipeCapable==true and type(comm.RunBotWipe)=="function"
    end,run=function(item) return sendTool(item,"wipe",MultiBot.Comm.RunBotWipe,item.name) end},
}
local function toolCaption(tool)
    return tool.labelKey and MultiBot.L(tool.labelKey) or L("tool_"..tool.id)
end
local toolById={}
for _,tool in ipairs(tools) do toolById[tool.id]=tool end

local function toolAvailable(tool,item,roster)
    if not item or not tool or (tool.visible and not tool.visible(item)) or (isSelf(item) and (tool.botOnly or tool.id=="character" or tool.id=="wipe")) then return false end
    local lifecycle=Modern.ReadLifecycle(item,roster)
    if lifecycle~="online" and lifecycle~="self_active" then return false end
    local bridge,comm=MultiBot.bridge,MultiBot.Comm
    return bridge and comm and not pendingTool(item.name,tool.id)
        and tool.available(isSelf(item),bridge,comm,item)
end

local function currentTool(expected,id,allowModal)
    local item,roster=currentHeaderItem(expected,allowModal)
    local tool=toolById[id]
    if not item or not toolAvailable(tool,item,roster) then return nil end
    if id~="character" and selectedPage~="tools" then return nil end
    return item,tool
end

function Modern.ClickTool(id,expected)
    local item,tool=currentTool(expected,id)
    if not item then return false end
    if tool.danger or (id=="autogear" and isSelf(item)) then
        card.toolConfirm={expected=expected,id=id}
        local message=id=="wipe" and L("tool_wipe_confirm") or MultiBot.L("tips.every.autogearpopup")
        card.confirm:Open(L("tool_"..id),string.format(message,safe(item.name)),
            L("confirm_cancel"),L("confirm_accept"),function()
                card.toolConfirm=nil
                local actual,action=currentTool(expected,id)
                if actual then action.run(actual) end
            end)
        return true
    end
    return tool.run(item)
end

function Modern.OpenCharacter(expected)
    return Modern.ClickTool("character",expected)
end

function Modern.ToggleFavorite(expected)
    local item=currentHeaderItem(expected)
    if not item or type(MultiBot.ToggleFavorite)~="function" then return false end
    MultiBot.ToggleFavorite(item.name)
    -- Same icon state as the legacy Misc action; tolerate an absent EveryBar.
    local bar=MultiBot.frames and MultiBot.frames.MultiBar
    local units=bar and bar.frames and bar.frames.Units
    local frame=units and units.frames and units.frames[item.name]
    local legacy=frame and frame.getButton and frame.getButton("Favorite")
    local texture=legacy and legacy.icon
    if texture and type(MultiBot.IsFavorite)=="function" then
        local active=MultiBot.IsFavorite(item.name)
        if texture.SetDesaturated then texture:SetDesaturated(not active) end
        texture:SetVertexColor(active and 1 or 0.5,active and 1 or 0.5,active and 1 or 0.5)
    end
    return true
end

local function attachTip(button,key)
    button:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(L(key))
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:GetOwner()==self then GameTooltip:Hide() end
    end)
end

-- Talent profile catalogue: one visible selection, no optimistic talent state.
local function profileAvailable(item, roster)
    local comm, spec = MultiBot.Comm, MultiBot.spec
    return item and not isSelf(item) and Modern.ReadLifecycle(item, roster) == "online"
        and comm and comm.IsTalentSpecApplyCapable and comm.IsTalentSpecApplyCapable()
        and spec and type(spec.ApplyCardProfile) == "function"
end

local function profileTarget(record, allowModal)
    if selectedPage ~= "class" or not card or card.profileRecord ~= record then return nil end
    local item, roster = currentHeaderItem(record.expected, allowModal)
    if not profileAvailable(item, roster) or MultiBot.bridge ~= record.bridge
        or record.generation ~= record.bridge.connectionGeneration then return nil end
    return item, roster
end

local function profileRows(entries, className)
    local groups, seen, rows = {{},{},{},{}}, {}, {}
    for _, entry in ipairs(entries) do
        local index = tonumber(entry.index)
        local a,b,c = tostring(entry.build or ""):match("^(%d+)%-(%d+)%-(%d+)$")
        a,b,c = tonumber(a),tonumber(b),tonumber(c)
        if index and index >= 0 and index <= 30 and index == math.floor(index)
            and not seen[index] and type(entry.name) == "string" and entry.name ~= "" then
            seen[index] = true
            local group, points = 4, ""
            if a and b and c and a+b+c <= 71 then
                if a>b and a>c then group=1 elseif b>a and b>c then group=2 elseif c>a and c>b then group=3 end
                points = string.format("%02d/%02d/%02d",a,b,c)
            end
            groups[group][#groups[group]+1] = {index=index,name=entry.name,points=points,
                icon=MultiBot.spec:CardProfileLabel(className,entry.name)}
        end
    end
    for i, group in ipairs(groups) do
        if #group > 0 then
            local key = "info.talent."..className..i
            local label = i<4 and MultiBot.L(key) or L("profile_other")
            if not label or label==key then label=L("profile_other") end
            rows[#rows+1] = {heading=label}
            for _, row in ipairs(group) do rows[#rows+1]=row end
        end
    end
    return rows
end

-- Only the server-reported active slot/points can establish a point match.
-- Equal totals do not identify a premade build, even if only one matches.
local function markProfilePointMatches(record, points)
    local a,b,c
    if type(points)=="table" then
        a,b,c=talentPoint(points[1]),talentPoint(points[2]),talentPoint(points[3])
    end
    local totals=a and b and c and string.format("%02d/%02d/%02d",a,b,c) or nil
    if not totals or a+b+c==0 or a+b+c>71 then return end
    local first
    for i,row in ipairs(record.rows) do
        if not row.heading and row.points==totals then
            row.pointMatch=true
            first=first or i
        end
    end
    -- Include the preceding heading when possible and keep the result visible.
    if first and first>6 then record.offset=math.min(first-2,math.max(0,#record.rows-6)) end
end

-- Exact means the same talent ranks, not the historical profile or glyphs.
local function markProfileExactMatches(record, match)
    local count=0
    local first
    for i,row in ipairs(record.rows) do
        if not row.heading and math.floor(match.matched/2^row.index)%2==1 then
            row.exactMatch=true
            count=count+1
            first=first or i
        end
    end
    local complete=match.catalogue>0 and match.catalogue==match.evaluated
    if count==1 then
        record.matchStatus=complete and "profile_exact" or "profile_exact_partial"
    elseif count>1 then
        record.matchStatus="profile_equivalent"
    else
        record.matchStatus=complete and "profile_no_match" or "profile_match_unknown"
    end
    if first and first>6 then record.offset=math.min(first-2,math.max(0,#record.rows-6)) end
end

local function setVisible(frame, visible)
    if visible then
        if not frame:IsShown() then frame:Show() end
    elseif frame:IsShown() then frame:Hide() end
end

local drawProfiles
local function loadProfiles(record)
    local item = profileTarget(record)
    if not item or MultiBot.spec.busy or record.loading or record.applying then return end
    record.reload=nil
    record.loading=true
    record.rows,record.selected,record.active,record.slot={},nil,nil,nil
    record.offset=0
    record.matchStatus=nil
    record.status="profile_loading"
    drawProfiles(record)
    local className = MultiBot.toClass(item.button.class or "") or "Unknown"
    local token=MultiBot.Comm.RequestTalentSpecList(item.name,function(result)
        if card.profileRecord ~= record then return end
        record.loading=false
        if not profileTarget(record,true) then record.status="profile_failed"; return end
        local slot=result and tonumber(result.slot)
        if not result or (slot~=1 and slot~=2) then
            record.status="profile_failed"
        else
            record.rows=profileRows(result.entries,className)
            record.active=slot
            record.slot=slot
            if result.match then markProfileExactMatches(record,result.match)
            else markProfilePointMatches(record,result.points) end
            -- The profile response is correlated by Comm and profileTarget.
            -- Ask for a fresh DETAIL only if the active points differ from
            -- the header, or it is missing. Do not copy partial snapshot data
            -- into the shared DETAIL cache or add a periodic request.
            local points=result.points
            if type(points)=="table" then
                local a,b,c=talentPoint(points[1]),talentPoint(points[2]),talentPoint(points[3])
                if a and b and c and a+b+c<=71 then
                    local summary=Modern.ReadTalentSummary(item)
                    if (not summary or summary.points~=string.format("%02d/%02d/%02d",a,b,c))
                        and type(MultiBot.Comm.RequestBotDetail)=="function" then
                        MultiBot.Comm.RequestBotDetail(item.name,true)
                    end
                end
            end
            record.status=#record.rows>0 and "profile_choose" or "profile_empty"
        end
        drawProfiles(record)
    end)
    if not token then record.loading=false; record.status="profile_failed"; drawProfiles(record) end
end

local function requestProfileApply(record)
    local item=profileTarget(record)
    if not item or MultiBot.spec.busy or record.loading or record.applying or record.reload or not record.selected or not record.slot then return end
    local row,slot=record.selected,record.slot
    if row.points=="" then return end
    card.profileConfirm=record
    card.confirm:Open(L("profile_confirm_title"),
        string.format("%s / %s / %d\n%s",safe(item.name),safe(row.name),slot,L("profile_warning")),
        L("confirm_cancel"),L("profile_apply"),function()
            card.profileConfirm=nil
            local target=profileTarget(record)
            if not target or MultiBot.spec.busy or record.loading or record.applying or record.reload
                or record.selected~=row or record.slot~=slot then return end
            record.status="profile_applying"
            record.applying=true
            -- Do not keep a pre-apply slot/point indication as current.
            record.active=nil
            record.matchStatus=nil
            for _,entry in ipairs(record.rows) do entry.pointMatch=nil; entry.exactMatch=nil end
            drawProfiles(record)
            local token=MultiBot.spec:ApplyCardProfile(target.name,MultiBot.toClass(target.button.class),slot,row.index,row.name,
                function(result)
                    if card.profileRecord~=record then return end
                    record.status=result and result.status=="ok" and "profile_success" or "profile_apply_error"
                    record.outcome=record.status
                    record.selected=nil
                    record.applying=false
                    record.wasBusy=false
                    record.reload=true
                    drawProfiles(record)
                    loadProfiles(record)
                end)
            if not token then
                record.applying=false
                record.status="profile_apply_error"
                record.outcome=record.status
                record.reload=true
                drawProfiles(record)
                loadProfiles(record)
            end
        end,nil,false)
end

local function renderProfiles(item, roster)
    local record=card.profileRecord
    local available=profileAvailable(item,roster)
    if not available or not record or record.expected.name~=item.name
        or record.expected.button~=item.button or record.expected.scope~=selectedScope
        or record.bridge~=MultiBot.bridge or record.generation~=MultiBot.bridge.connectionGeneration then
        record=nil
        card.profileRecord=nil
        if available then
            record={expected=card.headerTarget,bridge=MultiBot.bridge,generation=MultiBot.bridge.connectionGeneration,
                rows={},offset=0,status="profile_loading",reload=true}
            card.profileRecord=record
        end
    end
    -- Detect a legacy apply while this page is visible; read the actual slot again.
    if record and record.wasBusy and not MultiBot.spec.busy and not record.loading and not record.applying then
        record.reload=true
    end
    if record then record.wasBusy=MultiBot.spec.busy end
    if record and record.reload and not MultiBot.spec.busy and not record.loading and not record.applying
        and not card.confirm:IsShown() then loadProfiles(record) end
    drawProfiles(record)
end

-- Paint only. Called in click/scroll/response handlers; never sends a request.
drawProfiles=function(record)
    if not card or selectedPage~="class" or card.profileRecord~=record then return end
    local p=card.profiles
    local busy=record and (record.loading or record.applying or record.reload or MultiBot.spec.busy)
    p.active:SetText(record and record.active and string.format(L("profile_active"),record.active) or L("profile_unknown"))
    for i,button in ipairs(p.slots) do
        local active=record and record.active==i
        local selected=record and record.slot==i
        button:SetSelected(selected or false)
        -- Active is distinct from a prospective destination.
        button:SetBackdropBorderColor(unpack(active and T.nc or selected and T.amber or T.border))
        if record and record.active and not busy then button:Enable() else button:Disable() end
    end
    local rows=record and record.rows or {}
    local maxOffset=math.max(0,#rows-6)
    if record then record.offset=math.min(record.offset,maxOffset) end
    p.updatingScroll=true
    if p.maxOffset~=maxOffset then
        p.maxOffset=maxOffset
        p.scroll:SetMinMaxValues(0,math.max(1,maxOffset))
    end
    local offset=record and record.offset or 0
    if p.scrollOffset~=offset then
        p.scrollOffset=offset
        p.scroll:SetValue(offset)
    end
    p.updatingScroll=false
    setVisible(p.scroll,maxOffset>0)
    for i,button in ipairs(p.rows) do
        local row=rows[(record and record.offset or 0)+i]
        button.entry=nil
        if row and row.heading then
            setVisible(button,false); p.headings[i]:SetText(row.heading); setVisible(p.headings[i],true)
        elseif row then
            setVisible(p.headings[i],false); setVisible(button,true); button.entry=row
            button:SetCaption(safe(row.name))
            button.points:SetText(row.points)
            button.icon:SetTexture(row.icon)
            local selected=row==record.selected
            button:SetSelected(selected)
            button:SetBackdropBorderColor(unpack(selected and T.amber or (row.exactMatch or row.pointMatch) and not busy and T.nc or T.border))
            button.match:SetText(not busy and (row.exactMatch and L(record.matchStatus) or row.pointMatch and L("profile_point_match")) or "")
            if not busy and row.points~="" then button:Enable() else button:Disable() end
        else
            setVisible(button,false); setVisible(p.headings[i],false)
        end
    end
    local status=record and record.status or "profile_unavailable"
    if record and not busy and status=="profile_choose" then
        status=record.outcome or (not record.selected and record.matchStatus) or status
    end
    p.status:SetText(L(status))
    if record and not busy then p.reload:Enable() else p.reload:Disable() end
    if record and not busy and record.selected and record.slot then p.apply:Enable() else p.apply:Disable() end
end

local function createProfilePanel(window)
    local p=W.Panel(window,12,-206,536,286)
    local title=T.Label(p,12,-7,235,13,T.nc,22); title:SetText(L("profile_title"))
    p.active=T.Label(p,250,-7,274,11,T.muted,22); p.active:SetJustifyH("RIGHT")
    T.Block(p,12,-32,512,1,T.border)
    p.slots={}
    for i=1,2 do
        p.slots[i]=W.Button(p,string.format(L("profile_slot"),i),12+(i-1)*200,-40,194,25,function()
            local r=card.profileRecord
            if r and profileTarget(r) and r.active and not r.loading and not r.applying
                and not r.reload and not MultiBot.spec.busy then
                r.slot=i
                drawProfiles(r)
            end
        end,11)
    end
    p.reload=W.Button(p,L("profile_refresh"),412,-40,112,25,function()
        local r=card.profileRecord
        if r and profileTarget(r) then r.outcome=nil; loadProfiles(r) end
    end,11)
    p.rows,p.headings={},{}
    p.scroll=CreateFrame("Slider",nil,p)
    p.scroll:EnableMouse(true); p.scroll:SetOrientation("VERTICAL"); p.scroll:SetPoint("TOPRIGHT",-12,-72); p.scroll:SetSize(5,150)
    p.scroll:SetValueStep(1); p.scroll:SetMinMaxValues(0,1)
    T.Paint(p.scroll,T.window,T.window)
    local thumb=p.scroll:CreateTexture(nil,"OVERLAY"); thumb:SetTexture(T.white); thumb:SetVertexColor(unpack(T.muted))
    thumb:SetSize(5,22); p.scroll:SetThumbTexture(thumb)
    p.scroll:SetScript("OnValueChanged",function(_,value)
        if p.updatingScroll then return end
        local r=card and card.profileRecord
        if r and profileTarget(r) then
            local offset=math.min(math.max(0,#r.rows-6),math.floor(value+0.5))
            p.scrollOffset=offset
            if r.offset~=offset then r.offset=offset; drawProfiles(r) end
        end
    end)
    local function wheel(_,delta)
        local r=card.profileRecord
        if r then p.scroll:SetValue(math.max(0,math.min(#r.rows-6,r.offset-delta*2))) end
    end
    p:EnableMouseWheel(true); p:SetScript("OnMouseWheel",wheel)
    for i=1,6 do
        local y=-72-(i-1)*25
        p.headings[i]=T.Label(p,12,y,490,11,T.nc,24)
        local button=W.Button(p,"",12,y,496,24,function(self)
            local r=card.profileRecord
            if r and profileTarget(r) and not r.loading and not r.applying and not r.reload
                and not MultiBot.spec.busy and self.entry and self.entry.points~="" then
                r.selected=self.entry; r.status="profile_choose"; r.outcome=nil
                drawProfiles(r)
            end
        end,11)
        button._mbLabel:ClearAllPoints()
        button._mbLabel:SetPoint("TOPLEFT",29,0); button._mbLabel:SetWidth(260); button._mbLabel:SetJustifyH("LEFT")
        button.icon=button:CreateTexture(nil,"ARTWORK"); button.icon:SetPoint("LEFT",4,0); button.icon:SetSize(20,20)
        button.match=T.Label(button,290,0,113,10,T.nc,24); button.match:SetJustifyH("RIGHT")
        button.points=T.Label(button,409,0,79,11,T.muted,24); button.points:SetJustifyH("RIGHT")
        button:EnableMouseWheel(true); button:SetScript("OnMouseWheel",wheel)
        p.rows[i]=button
    end
    p.status=T.Label(p,12,-225,512,10,T.muted,20)
    p.apply=W.Button(p,L("profile_apply"),12,-250,512,26,function()
        if card.profileRecord then requestProfileApply(card.profileRecord) end
    end,12)
    p:Hide(); return p
end

local function refresh(offset)
    if not card then return end
    S.Update()
    updateGroupPending()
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
    card.headerTarget=item and {name=item.name,button=item.button,scope=scope} or nil
    card.spec:SetText(item and (talents and (safe(talents.spec)..":") or L("talents_unavailable")) or "")
    card.pointsText:SetText(item and (talents and talents.points or L("talent_short")) or "")
    local left=item and math.min(190,math.ceil(card.spec:GetStringWidth() or 90)+5) or 0
    card.points:ClearAllPoints()
    card.points:SetPoint("TOPLEFT",72+left,-53)
    if item and lifecycle=="online" and not isSelf(item) then
        card.points:Enable()
        T.Color(card.pointsText,T.nc)
        if type(MultiBot.OpenCharacterInfo)=="function" then card.portrait:Enable() else card.portrait:Disable() end
    else
        card.points:Disable()
        T.Color(card.pointsText,T.muted)
        card.portrait:Disable()
    end
    if item and type(MultiBot.IsFavorite)=="function" and type(MultiBot.ToggleFavorite)=="function" then
        card.favorite:Show()
        card.favorite:Enable()
        local active=MultiBot.IsFavorite(item.name)
        card.favoriteIcon:SetVertexColor(active and 1 or 0.45,active and 0.85 or 0.45,active and 0.35 or 0.45)
    else card.favorite:Hide() end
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
    if card.confirmExpected and not currentGroupTarget(card.confirmExpected) then
        card.confirm:Close()
        card.confirmExpected=nil
    end
    if card.toolConfirm and not currentTool(card.toolConfirm.expected,card.toolConfirm.id,true) then
        card.confirm:Close()
        card.toolConfirm=nil
    end
    if card.profileConfirm and not profileTarget(card.profileConfirm,true) then
        card.confirm:Close(); card.profileConfirm=nil
    end
    if not card.confirm:IsShown() then card.confirmExpected=nil; card.toolConfirm=nil; card.profileConfirm=nil end
    card.groupTarget=nil
    local group=Modern.ReadGroupAction(item,roster)
    if group then
        card.groupAction:Show()
        card.groupAction:SetCaption(L(groupPending and groupPending.name==item.name and "pending" or
            group.action.."_"..group.kind))
        if group.allowed and not groupPending then
            card.groupTarget={name=item.name,button=item.button,scope=scope,action=group.action,
                kind=group.kind,signature=group.signature}
            card.groupAction:Enable()
        else card.groupAction:Disable() end
    else card.groupAction:Hide() end
    if item and not isSelf(item) then
        card.summon:Show()
        card.summon:SetCaption(L(summonPending(item) and "pending" or "summon"))
        if summonAvailable(item,roster) then card.summon:Enable() else card.summon:Disable() end
    else card.summon:Hide() end
    card.target = nil
    if item then
        card.action:Show()
        card.action:SetCaption(L(action or (lifecycle == "pending" and "pending" or "status_unknown")))
        if action and not (groupPending and groupPending.name==item.name)
            and type(Modern.GetLifecycleHandler(item, roster, action)) == "function" then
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
    local showingTools=selectedPage=="tools"
    local showingGeneral=selectedPage=="general"
    local showingClass=selectedPage=="class"
    local overview=not (strategies or showingTools or showingGeneral or showingClass)
    setVisible(card.tools,showingTools)
    setVisible(card.general,showingGeneral)
    setVisible(card.profiles,showingClass)
    setVisible(card.nc,overview); setVisible(card.co,overview)
    setVisible(card.editNC,strategies); setVisible(card.editCO,strategies)
    if not showingClass then card.profileRecord=nil end
    if showingClass then
        renderProfiles(item,roster)
        card.pageStatus:SetText("")
    elseif showingGeneral then
        local available=waitAvailable(item,roster)
        local record=waitRecord(item,roster)
        local active=waitStrategyActive(entry)
        local stamp=entry and tonumber(entry.lastUpdateAt)
        if not stamp or stamp>GetTime() or GetTime()-stamp>20
            or (record and (record.pending or record.phase=="state" and entry==record.before)) then active=nil end
        card.waitStrategy:SetText(L(active==true and "wait_active" or active==false and "wait_inactive" or "wait_state_unknown"))
        T.Color(card.waitStrategy,active==true and T.nc or T.muted)
        for value,button in pairs(card.waitButtons) do
            button:SetSelected(record and record.value==value and active==(value>0) or false)
            if available then button:Enable() else button:Disable() end
        end
        local status=record and (record.pending and "wait_pending" or record.failed and "wait_failed") or "wait_unknown"
        if record and record.value~=nil then
            card.waitStatus:SetText(string.format(L("wait_routed"),record.value))
            T.Color(card.waitStatus,active==(record.value>0) and T.nc or T.muted)
        elseif record and record.failed and record.routed~=nil then
            card.waitStatus:SetText(string.format(L("wait_partial"),record.routed))
            T.Color(card.waitStatus,T.muted)
        else
            card.waitStatus:SetText(L(status))
            T.Color(card.waitStatus,T.muted)
        end
        if item and isSelf(item) then card.rtiPanel:Hide()
        else
            card.rtiPanel:Show()
            local rtiEnabled=rtiAvailable(item,roster)
            local selected=item and type(MultiBot.GetStoredBotRTI)=="function" and MultiBot.GetStoredBotRTI(item.name)
            for key,button in pairs(card.rtiButtons) do
                button:SetSelected(key==selected)
                if rtiEnabled then button:Enable() else button:Disable() end
            end
            if rtiEnabled and selected then card.rtiReset:Enable() else card.rtiReset:Disable() end
        end
        card.pageStatus:SetText("")
    elseif showingTools then
        for _,tool in ipairs(tools) do
            local button=card.toolButtons[tool.id]
            if (tool.visible and not tool.visible(item)) or (isSelf(item) and (tool.botOnly or tool.id=="character" or tool.id=="wipe")) then button:Hide()
            else
                button:Show()
                local pending=item and pendingTool(item.name,tool.id)
                button:SetCaption(toolCaption(tool)..(pending and ("  /  "..L("pending")) or ""))
                if toolAvailable(tool,item,roster) then button:Enable() else button:Disable() end
            end
        end
        card.pageStatus:SetText("")
    elseif strategies then
        local left,right = S.ConfigurationGroups(item)
        card.editNC:SetGroups(left,item,entry,scope,S)
        card.editCO:SetGroups(right,item,entry,scope,S)
        card.pageStatus:SetText(S.Status(item))
        if S.Status(item)=="" then card.pageStatus:SetText(L("catalog_legend")) end
    else
        card.pageStatus:SetText(L("preview_short"))
    end
    card.tabs.overview:SetSelected(not strategies and not showingTools and not showingGeneral and not showingClass)
    card.tabs.class:SetSelected(showingClass)
    card.tabs.general:SetSelected(showingGeneral)
    card.tabs.strategies:SetSelected(strategies)
    card.tabs.tools:SetSelected(showingTools)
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
    if type(expected) ~= "table" or Modern.GetMode() ~= "modern"
        or (groupPending and groupPending.name==expected.name) then return false end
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
    window:SetSize(560, 536)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:SetToplevel(true)
    window:EnableMouse(true)
    T.RoundWindow(window, 560, 536, 8)

    local titleBar = CreateFrame("Frame", nil, window)
    titleBar:SetPoint("TOPLEFT", 1, -1)
    titleBar:SetSize(518, 34)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() window:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
    window:SetScript("OnHide", function(self)
        self:StopMovingOrSizing()
        if card then card.confirm:Close(); card.confirmExpected=nil; card.toolConfirm=nil; card.profileConfirm=nil; card.profileRecord=nil end
    end)
    local title = T.Label(titleBar, 13, -1, 494, 14, T.muted, 32)
    title:SetText(L("card_title"))
    W.Button(window, "X", 529, -5, 24, 24, function() window:Hide() end)
    T.Block(window, 1, -35, 558, 1, T.border)

    local c = { window=window }
    MultiBot.AceUI.RegisterWindowEscapeClose({frame=window}, "ModernCard")
    local header = W.Panel(window, 12, -44, 536, 120)
    local iconFrame = W.Panel(header, 10, -13, 51, 51)
    c.icon = iconFrame:CreateTexture(nil, "ARTWORK")
    c.icon:SetPoint("TOPLEFT", 2, -2)
    c.icon:SetSize(47, 47)
    c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    c.portrait=CreateFrame("Button",nil,iconFrame)
    c.portrait:SetAllPoints(iconFrame)
    c.portrait:EnableMouse(true)
    c.portrait:SetScript("OnClick",function() Modern.OpenCharacter(card and card.headerTarget) end)
    attachTip(c.portrait,"open_character")
    c.name = T.Label(header, 72, -10, 247, 18, T.text, 22)
    c.favorite=CreateFrame("Button",nil,header)
    c.favorite:EnableMouse(true)
    c.favorite:SetSize(22,22)
    c.favorite:SetPoint("TOPLEFT",325,-10)
    c.favoriteIcon=c.favorite:CreateTexture(nil,"ARTWORK")
    c.favoriteIcon:SetAllPoints(c.favorite)
    c.favoriteIcon:SetTexture("Interface\\TARGETINGFRAME\\UI-RaidTargetingIcon_1")
    c.favorite:SetScript("OnClick",function() Modern.ToggleFavorite(card and card.headerTarget); refresh() end)
    attachTip(c.favorite,"favorite_toggle")
    c.detail = T.Label(header, 72, -34, 275, 12, T.muted, 18)
    c.spec = T.Label(header, 72, -53, 190, 13, T.text, 19)
    c.points=CreateFrame("Button",nil,header)
    c.points:EnableMouse(true)
    c.points:SetSize(84,19)
    c.points:SetPoint("TOPLEFT",72,-53)
    c.pointsText=T.Label(c.points,0,0,84,13,T.nc,19)
    c.points:SetScript("OnClick",function() Modern.OpenTalents(card and card.headerTarget) end)
    attachTip(c.points,"open_talents")
    c.dot = T.StatusDot(header, 12, -78, 8)
    c.state = T.Label(header, 25, -75, 147, 10, T.muted, 15)
    c.roster = T.Label(header, 358, -14, 165, 12, T.muted, 24)
    c.roster:SetJustifyH("CENTER")
    c.prev = W.Button(header, "<", 365, -43, 29, 27, function() refresh(-1) end)
    c.next = W.Button(header, ">", 491, -43, 29, 27, function() refresh(1) end)
    c.position = T.Label(header, 395, -43, 95, 14, T.text, 27)
    c.position:SetJustifyH("CENTER")
    -- Separate action row: button text fits long locales without crowding the
    -- arrows. Recheck stored target before delegating a genuine user click.
    c.action = W.Button(header, "", 355, -96, 169, 21, function()
        local expected = card and card.target
        if card then card.target = nil; card.action:Disable() end
        Modern.ClickLifecycle(expected)
        refresh()
    end, 11)
    c.confirm=W.ConfirmDialog(window)
    c.groupAction=W.Button(header,"",175,-96,174,21,function()
        local expected=card and card.groupTarget
        if card.confirm:IsShown() or not currentGroupTarget(expected) then refresh(); return end
        if expected.action=="remove" then
            card.confirmExpected=expected
            card.confirm:Open(L("remove_"..expected.kind),
                string.format(L("confirm_remove_"..expected.kind),safe(expected.name)).."\n"..L("confirm_remove_hint"),
                L("confirm_cancel"),L("confirm_accept"),function()
                    card.confirmExpected=nil
                    sendGroupAction(expected)
                    refresh()
                end)
        else
            sendGroupAction(expected)
            refresh()
        end
    end,11)
    c.groupAction:Hide()
    c.summon=W.Button(header,L("summon"),12,-96,157,21,function()
        Modern.ClickSummon(card and card.headerTarget)
        refresh()
    end,11)
    c.tabs={}
    local tabs={"overview","strategies","general","class","tools"}
    for i,id in ipairs(tabs) do
        local tab=W.Button(window,L("tab_"..id),12+(i-1)*108,-173,104,26,function()
            if not c.confirm:IsShown() and (id=="overview" or id=="strategies" or id=="general" or id=="tools" or id=="class") then selectedPage=id; refresh() end
        end,11)
        c.tabs[id]=tab
    end
    c.profiles=createProfilePanel(window)
    c.nc = W.StrategyPanel(window, 12, -206, 264, L("nc"), T.nc)
    c.co = W.StrategyPanel(window, 284, -206, 264, L("co"), T.co)
    local function click(expected) Modern.ClickStrategy(expected); refresh() end
    c.editNC=W.StrategyEditor(window,12,-206,264,L("nc"),T.nc,click)
    c.editCO=W.StrategyEditor(window,284,-206,264,L("co"),T.co,click)
    c.editNC:Hide(); c.editCO:Hide()
    c.tools=W.Panel(window,12,-206,536,286)
    c.toolButtons={}
    local positions={person={12,-8},equipment={12,-108},maintenance={12,-208}}
    local slots={character={12,-33},spellbook={272,-33},trainer={12,-69},hunterpet={272,-69},
        inventory={12,-133},outfits={272,-133},autogear={12,-169},enchant={272,-169},
        maintenance={12,-233},wipe={272,-233}}
    local sections={"person","equipment","maintenance"}
    for _,section in ipairs(sections) do
        local pos=positions[section]
        local heading=T.Label(c.tools,pos[1],pos[2],510,13,T.nc,20)
        heading:SetText(L("tool_section_"..section))
        T.Block(c.tools,pos[1],pos[2]-23,512,1,T.border)
    end
    for _,tool in ipairs(tools) do
        local id=tool.id
        local pos=slots[id]
        c.toolButtons[id]=W.ToolAction(c.tools,toolCaption(tool),tool.icon,pos[1],pos[2],252,32,function()
            Modern.ClickTool(id,card and card.headerTarget)
            refresh()
        end,tool.danger)
    end
    c.tools:Hide()
    c.general=W.Panel(window,12,-206,536,286)
    local section=T.Label(c.general,12,-10,510,13,T.nc,20)
    section:SetText(L("group_combat"))
    section:SetWidth(240)
    c.waitStrategy=T.Label(c.general,260,-10,264,11,T.muted,20)
    c.waitStrategy:SetJustifyH("RIGHT")
    T.Block(c.general,12,-34,512,1,T.border)
    local waitLabel=T.Label(c.general,12,-38,512,12,T.text,20)
    waitLabel:SetText(L("wait_title"))
    c.waitButtons={}
    for i,value in ipairs(waits) do
        local seconds=value
        c.waitButtons[value]=W.Button(c.general,string.format(L("wait_seconds"),value),12+(i-1)*129,-63,121,27,function()
            Modern.ClickWait(card and card.headerTarget,seconds)
            refresh()
        end,12)
    end
    c.waitStatus=T.Label(c.general,12,-93,512,11,T.muted,15)
    c.waitStatus:SetText(L("wait_unknown"))
    local waitNote=T.Label(c.general,12,-109,512,10,T.muted,17)
    waitNote:SetText(L("wait_hint"))
    c.rtiPanel=W.Panel(c.general,8,-129,520,149)
    local rtiTitle=T.Label(c.rtiPanel,8,-5,500,13,T.nc,20)
    rtiTitle:SetText(L("rti_title"))
    local rtiNote=T.Label(c.rtiPanel,8,-24,500,10,T.muted,23)
    rtiNote:SetText(L("rti_hint"))
    c.rtiButtons={}
    local icons=type(MultiBot.GetBotRTIOptions)=="function" and MultiBot.GetBotRTIOptions() or {}
    for i,icon in ipairs(icons) do
        local key=icon.key
        local x=8+((i-1)%4)*127
        local y=-49-math.floor((i-1)/4)*32
        local button=W.Button(c.rtiPanel,MultiBot.L(icon.labelKey),x,y,122,28,function()
            Modern.ClickRTI(card and card.headerTarget,key)
            refresh()
        end,11)
        local mark=button:CreateTexture(nil,"ARTWORK")
        mark:SetPoint("LEFT",6,0)
        mark:SetSize(21,21)
        mark:SetTexture("Interface\\TARGETINGFRAME\\UI-RaidTargetingIcon_"..tostring(icon.id))
        button._mbLabel:ClearAllPoints()
        button._mbLabel:SetPoint("LEFT",31,0)
        button._mbLabel:SetWidth(87)
        c.rtiButtons[key]=button
    end
    c.rtiReset=W.Button(c.rtiPanel,L("rti_reset"),8,-114,503,27,function()
        Modern.ClickRTI(card and card.headerTarget,nil)
        refresh()
    end,11)
    c.general:Hide()
    T.Block(window, 12, -500, 536, 1, T.border)
    c.status = T.Label(window, 12, -505, 265, 10, T.muted, 13)
    c.talentStatus = T.Label(window, 12, -519, 265, 10, T.muted, 13)
    c.pageStatus = T.Label(window, 280, -505, 268, 10, T.muted, 27)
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
