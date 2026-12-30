-- Native 3.3.5a widgets, styled independently from Blizzard/AceGUI chrome.
local T = MultiBot.ModernTheme
local W = {}
MultiBot.ModernWidgets = W

function W.Panel(parent, x, y, width, height)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", x, y)
    frame:SetSize(width, height)
    T.Paint(frame)
    return frame
end

function W.Button(parent, text, x, y, width, height, callback, fontSize)
    local frame = CreateFrame("Button", nil, parent)
    frame:SetPoint("TOPLEFT", x, y)
    frame:SetSize(width, height)
    frame:EnableMouse(true)
    T.Paint(frame, T.row)
    local label = T.Label(frame, 0, 0, width, fontSize or 15, T.text, height)
    label:SetJustifyH("CENTER")
    label:SetText(text)
    frame._mbLabel=label
    frame:SetScript("OnEnter", function(self)
        local enabled = self:IsEnabled()
        if enabled == 1 or enabled == true then self:SetBackdropColor(unpack(T.hover)) end
    end)
    frame:SetScript("OnLeave", function(self)
        self:SetBackdropColor(unpack(self._mbSelected and T.hover or T.row))
    end)
    frame:SetScript("OnDisable", function(self)
        T.Color(label, T.muted)
        self:SetAlpha(0.45)
    end)
    frame:SetScript("OnEnable", function(self)
        T.Color(label, T.text)
        self:SetAlpha(1)
    end)
    function frame:SetCaption(value) label:SetText(value) end
    -- Preserve the native SetText interface used by legacy row renderers.
    function frame:SetText(value) self:SetCaption(value) end
    function frame:SetSelected(value)
        self._mbSelected = value
        self:SetBackdropColor(unpack(value and T.hover or T.row))
        self:SetBackdropBorderColor(unpack(value and T.nc or T.border))
    end
    frame:SetScript("OnClick", callback)
    return frame
end

-- Reusable labelled action: the existing button remains the sole hit target.
function W.ToolAction(parent, text, icon, x, y, width, height, callback, danger)
    local button=W.Button(parent,text,x,y,width,height,callback,12)
    local texture=button:CreateTexture(nil,"ARTWORK")
    texture:SetPoint("LEFT",9,0)
    texture:SetSize(25,25)
    texture:SetTexture("Interface\\Icons\\"..icon)
    texture:SetTexCoord(0.07,0.93,0.07,0.93)
    local label=button._mbLabel
    label:ClearAllPoints()
    label:SetPoint("LEFT",43,0)
    label:SetWidth(width-51)
    label:SetJustifyH("LEFT")
    if danger then button:SetBackdropBorderColor(unpack(T.red)) end
    return button
end

-- Fixed row pool: only visible rows are created. No ScrollFrame template,
-- no Blizzard scrollbar, no network requests and no writes to the model.
function W.StrategyPanel(parent, x, y, width, title, tint)
    local visible, rowHeight = 14, 17
    local height = 41 + visible * rowHeight + 7
    local p = W.Panel(parent, x, y, width, height)
    local heading = T.Label(p, 10, -8, width - 54, 12, tint, 21)
    heading:SetText(title)
    local count = T.Label(p, width - 45, -8, 34, 12, T.muted, 19)
    count:SetJustifyH("RIGHT")
    T.Block(p, 10, -33, width - 20, 1, T.border)
    local message = T.Label(p, 12, -48, width - 24, 12, T.muted, 43)
    message:SetJustifyV("TOP")

    local slider = CreateFrame("Slider", nil, p)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPRIGHT", -8, -41)
    slider:SetSize(5, visible * rowHeight)
    slider:EnableMouse(true)
    slider:SetValueStep(1)
    slider:SetMinMaxValues(0, 1)
    T.Paint(slider, T.window, T.window)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(T.white)
    thumb:SetVertexColor(unpack(T.muted))
    thumb:SetSize(5, 25)
    slider:SetThumbTexture(thumb)
    slider:Hide()

    local rows, values, offset, maxOffset = {}, {}, 0, 0
    local previousRaw, previousMessage
    for i = 1, visible do
        local row = CreateFrame("Frame", nil, p)
        row:SetPoint("TOPLEFT", 9, -38 - (i - 1) * rowHeight)
        row:SetSize(width - 28, rowHeight - 1)
        if i % 2 == 1 then T.Paint(row, T.row, T.row) end
        local label = T.Label(row, 6, 0, width - 51, 12, T.text, rowHeight - 1)
        local indicator = T.Block(row, width - 39, -5, 6, 6, T.green)
        rows[i] = {frame=row, label=label, indicator=indicator}
        row:Hide()
    end
    local function draw()
        local start = math.floor(offset + 0.5)
        for i, row in ipairs(rows) do
            local value = values[start + i]
            if value then
                row.label:SetText(value)
                row.frame:Show()
            else
                row.frame:Hide()
            end
        end
    end
    slider:SetScript("OnValueChanged", function(_, value)
        offset = math.max(0, math.min(maxOffset, math.floor(value + 0.5)))
        draw()
    end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta)
        if maxOffset > 0 then slider:SetValue(math.max(0, math.min(maxOffset, offset - delta * 3))) end
    end)

    function p:SetStrategies(raw, unavailable, reset, split)
        if raw == previousRaw and unavailable == previousMessage and not reset then return end
        previousRaw, previousMessage = raw, unavailable
        values = unavailable and {} or split(raw)
        maxOffset = math.max(0, #values - visible)
        if reset then offset = 0 else offset = math.min(offset, maxOffset) end
        slider:SetMinMaxValues(0, math.max(1, maxOffset))
        slider:SetValue(offset)
        if maxOffset > 0 then slider:Show() else slider:Hide() end
        count:SetText(unavailable and "" or tostring(#values))
        message:SetText(unavailable or (#values == 0 and MultiBot.L("modern.no_strategies") or ""))
        draw()
    end
    return p
end

-- Two independent, virtualized catalogue columns. No network activity.
function W.StrategyEditor(parent, x, y, width, title, tint, click)
    local height, rowHeight, visible = 286, 20, 12
    local p = W.Panel(parent, x, y, width, height)
    local heading = T.Label(p,10,-8,width-54,12,tint,21)
    heading:SetText(title)
    local count = T.Label(p,width-44,-8,34,11,T.muted,21)
    count:SetJustifyH("RIGHT")
    T.Block(p,10,-33,width-20,1,T.border)
    local message=T.Label(p,10,-43,width-20,11,T.muted,40)
    local slots, values, offset, maxOffset = {}, {}, 0, 0
    local targetName,targetScope,targetClass
    local tooltipOwner
    local function L(key) return MultiBot.L("modern." .. key) end
    local slider=CreateFrame("Slider",nil,p)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPRIGHT",-8,-38)
    slider:SetSize(5,visible*rowHeight)
    slider:EnableMouse(true)
    slider:SetValueStep(1)
    slider:SetMinMaxValues(0,1)
    T.Paint(slider,T.window,T.window)
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetTexture(T.white)
    thumb:SetVertexColor(unpack(T.muted))
    thumb:SetSize(5,25)
    slider:SetThumbTexture(thumb)
    slider:Hide()
    local function wheel(_,delta)
        if maxOffset>0 then slider:SetValue(math.max(0,math.min(maxOffset,offset-delta*3))) end
    end
    local function leave(owner)
        if tooltipOwner==owner then
            if GameTooltip and GameTooltip:GetOwner()==owner then GameTooltip:Hide() end
            tooltipOwner=nil
        end
    end
    local function showTip(owner,slot)
        if not GameTooltip or not slot.title then return end
        GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
        GameTooltip:SetText(slot.title)
        if not slot.expected then GameTooltip:AddLine(L("catalog_readonly"),0.7,0.7,0.7,true) end
        GameTooltip:Show()
        tooltipOwner=owner
    end
    for i=1,visible do
        local yPos=-38-(i-1)*rowHeight
        local group=T.Label(p,10,yPos,width-25,11,tint,19)
        local button=W.Button(p,"",9,yPos,width-27,19,function()
            local slot=slots[i]
            if slot.expected then click(slot.expected) end
        end,11)
        local label=T.Label(button,7,0,width-117,11,T.text,19)
        local state=T.Label(button,width-108,0,74,10,T.muted,19)
        state:SetJustifyH("RIGHT")
        local hover=CreateFrame("Frame",nil,button)
        hover:SetAllPoints(button)
        hover:EnableMouse(true)
        hover:EnableMouseWheel(true)
        hover:SetScript("OnMouseWheel",wheel)
        hover:SetScript("OnEnter",function(self) showTip(self,slots[i]) end)
        hover:SetScript("OnLeave",leave)
        hover:Hide()
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel",wheel)
        button:SetScript("OnEnter",function(self)
            self:SetBackdropColor(unpack(T.hover)); showTip(self,slots[i])
        end)
        button:SetScript("OnLeave",function(self)
            self:SetBackdropColor(unpack(self._mbSelected and T.hover or T.row)); leave(self)
        end)
        slots[i]={group=group,button=button,label=label,state=state,hover=hover}
        group:Hide(); button:Hide()
    end
    local function draw()
        local start=math.floor(offset+0.5)
        for i,slot in ipairs(slots) do
            local value=values[start+i]
            -- Never retain a previous row's click target after recycling.
            slot.expected=nil
            local oldTitle=slot.title
            slot.title=value and value.title or nil
            if tooltipOwner and (tooltipOwner==slot.button or tooltipOwner==slot.hover) and oldTitle~=slot.title then
                leave(tooltipOwner)
            end
            if not value then
                slot.group:Hide(); slot.button:Hide(); slot.hover:Hide()
            elseif value.heading then
                slot.group:SetText(value.title)
                slot.group:Show(); slot.button:Hide(); slot.hover:Hide()
            else
                slot.group:Hide(); slot.button:Show()
                slot.label:SetText(value.title)
                local active=value.active
                slot.state:SetText((value.expected and "" or "* ") ..
                    (active==nil and L("str_unknown") or L(active and "str_on" or "str_off")))
                T.Color(slot.state,active==nil and T.muted or (active and T.green or T.muted))
                slot.button:SetSelected(active==true)
                if value.expected then
                    slot.expected=value.expected
                    slot.button:Enable(); slot.hover:Hide()
                    T.Color(slot.label,T.text)
                else
                    slot.button:Disable()
                    -- Read-only rows must remain legible for comparison.
                    slot.button:SetAlpha(1); slot.hover:Show()
                    T.Color(slot.label,T.muted)
                end
            end
        end
    end
    slider:SetScript("OnValueChanged",function(_,value)
        offset=math.max(0,math.min(maxOffset,math.floor(value+0.5)))
        draw()
    end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",wheel)
    p:SetScript("OnHide",function() if tooltipOwner then leave(tooltipOwner) end end)
    function p:SetGroups(groups,item,entry,scope,model)
        local name=item and item.name
        local class=item and item.button.class
        local reset=name~=targetName or scope~=targetScope or class~=targetClass
        targetName,targetScope,targetClass=name,scope,class
        local nextValues,total={},0
        for _,group in ipairs(groups) do
            nextValues[#nextValues+1]={heading=true,title=model.GroupTitle(group)}
            for _,def in ipairs(group.rows) do
                local active=model.Active(def,entry)
                local expected
                if model.CanChange(item,def,entry) then
                    expected={name=item.name,button=item.button,scope=scope,id=def.id,active=active}
                end
                nextValues[#nextValues+1]={title=model.Title(def),active=active,expected=expected}
                total=total+1
            end
        end
        values=nextValues
        local newMax=math.max(0,#values-visible)
        offset=reset and 0 or math.min(offset,newMax)
        if newMax~=maxOffset then
            maxOffset=newMax
            slider:SetMinMaxValues(0,math.max(1,maxOffset))
        end
        slider:SetValue(offset)
        if maxOffset>0 then slider:Show() else slider:Hide() end
        count:SetText(item and tostring(total) or "")
        message:SetText(total==0 and L(item and "no_strategies" or "unavailable") or "")
        draw()
    end
    return p
end

-- Native scrolling surface without Blizzard scrollbar art. Preserve the
-- ScrollFrame API and native range changes for all existing row renderers.
-- Existing viewport stays in place. Replace only the named template scrollbar
-- and scroll scripts on the audited MultiBot viewport, never a global template.
function W.SkinScrollFrame(scroll,parent)
    if scroll._mbSlider then return scroll end
    local name=scroll:GetName()
    local legacy=name and _G[name.."ScrollBar"]
    if legacy then
        legacy:Hide()
        legacy:HookScript("OnShow",function(self) self:Hide() end)
    end
    local slider=CreateFrame("Slider",nil,parent)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPLEFT",scroll,"TOPRIGHT",8,0)
    slider:SetPoint("BOTTOMLEFT",scroll,"BOTTOMRIGHT",8,0)
    slider:SetWidth(6)
    slider:SetMinMaxValues(0,1)
    slider:SetValueStep(1)
    slider:EnableMouse(true)
    T.Paint(slider,T.window,T.border)
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetTexture(T.white)
    thumb:SetVertexColor(unpack(T.muted))
    thumb:SetSize(6,23)
    slider:SetThumbTexture(thumb)
    local syncing=false
    local function sync()
        if syncing then return end
        syncing=true
        local range=math.max(0,scroll:GetVerticalScrollRange() or 0)
        local offset=math.max(0,math.min(range,scroll:GetVerticalScroll() or 0))
        slider:SetMinMaxValues(0,math.max(1,range))
        slider:SetValue(offset)
        if range>0 then slider:Show() else slider:Hide() end
        if scroll:GetVerticalScroll()~=offset then scroll:SetVerticalScroll(offset) end
        syncing=false
    end
    slider:SetScript("OnValueChanged",function(_,value)
        if not syncing then scroll:SetVerticalScroll(value) end
    end)
    scroll:SetScript("OnScrollRangeChanged",sync)
    scroll:SetScript("OnVerticalScroll",sync)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(self,delta)
        local range=self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.max(0,math.min(range,self:GetVerticalScroll()-delta*48)))
    end)
    slider:Hide()
    scroll._mbSlider=slider
    sync()
    return scroll
end

function W.ScrollFrame(parent,name)
    return W.SkinScrollFrame(CreateFrame("ScrollFrame",name,parent),parent)
end

-- Preserve the actual button, its font string, native enable/disable, click
-- registration, tooltip and callbacks. Only replace template art.
function W.SkinNativeButton(button)
    if not button or button.__mbModernNativeButton then return end
    button.__mbModernNativeButton=true
    for _,region in ipairs({button:GetRegions()}) do
        if region:GetObjectType()=="Texture" then
            local file=region:GetTexture()
            if type(file)=="string" and file:lower():find("ui-panel-button",1,true) then
                region:SetAlpha(0)
            end
        end
    end
    button:SetNormalTexture("")
    button:SetPushedTexture("")
    button:SetDisabledTexture("")
    button:SetHighlightTexture(T.white,"BLEND")
    local highlight=button:GetHighlightTexture()
    if highlight then highlight:SetVertexColor(0.55,0.82,0.74,0.12) end
    T.Paint(button,T.row,T.border)
    local label=button:GetFontString()
    if label then
        local path,_,flags=GameFontHighlight:GetFont()
        if path then label:SetFont(path,11,flags or "") end
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT",button,"TOPLEFT",3,-1)
        label:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",-3,1)
        label:SetJustifyH("CENTER")
        label:SetJustifyV("MIDDLE")
    end
    local function sync(self)
        local enabled=self:IsEnabled()
        enabled=enabled==true or enabled==1
        self:SetBackdropColor(unpack(enabled and T.row or T.panel))
        if label then T.Color(label,enabled and T.text or T.muted) end
    end
    if button.HasScript and button:HasScript("OnEnable") then button:HookScript("OnEnable",sync) end
    if button.HasScript and button:HasScript("OnDisable") then button:HookScript("OnDisable",sync) end
    sync(button)
end

function W.SkinNativeCheck(check)
    if not check or check.__mbModernNativeCheck then return end
    check.__mbModernNativeCheck=true
    check:SetNormalTexture("")
    check:SetPushedTexture("")
    check:SetHighlightTexture(T.white,"BLEND")
    local highlight=check:GetHighlightTexture()
    if highlight then highlight:SetVertexColor(0.55,0.82,0.74,0.20) end
    T.Paint(check,T.window,T.border)
    local mark=check:CreateTexture(nil,"ARTWORK")
    mark:SetTexture(T.white)
    mark:SetVertexColor(unpack(T.nc))
    mark:SetPoint("TOPLEFT",check,"TOPLEFT",3,-3)
    mark:SetPoint("BOTTOMRIGHT",check,"BOTTOMRIGHT",-3,3)
    check:SetCheckedTexture(mark)
    local disabled=check:CreateTexture(nil,"ARTWORK")
    disabled:SetTexture(T.white)
    disabled:SetVertexColor(unpack(T.muted))
    disabled:SetPoint("TOPLEFT",check,"TOPLEFT",3,-3)
    disabled:SetPoint("BOTTOMRIGHT",check,"BOTTOMRIGHT",-3,3)
    if check.SetDisabledCheckedTexture then check:SetDisabledCheckedTexture(disabled) else disabled:Hide() end
end

-- Modal lifecycle: silent Close for expiry/transport cleanup; Cancel (X,
-- Escape, external hide) consumes its callback once. Accept never cancels.
function W.ConfirmDialog(parent,options)
    options=options or {}
    local width,height=options.width or 386,options.height or 168
    local shield=CreateFrame("Frame",nil,parent)
    shield:SetAllPoints(parent)
    shield:SetFrameLevel((parent:GetFrameLevel() or 0)+20)
    if options.strata then shield:SetFrameStrata(options.strata) end
    shield:EnableMouse(true)
    local shade=shield:CreateTexture(nil,"ARTWORK")
    shade:SetAllPoints(shield)
    shade:SetTexture(0.02,0.025,0.03,0.66)
    local panel=CreateFrame("Frame",nil,shield)
    panel:SetSize(width,height)
    panel:SetPoint("CENTER")
    panel:EnableMouse(true)
    panel:SetFrameLevel((shield:GetFrameLevel() or 20)+2)
    T.RoundWindow(panel,width,height,8)
    local title=T.Label(panel,14,-8,width-54,15,T.text,24)
    T.Block(panel,14,-39,width-28,1,T.border)
    local body=T.Label(panel,16,-49,width-32,12,T.text,height-104)
    body:SetJustifyV("TOP")
    local callback,onCancel
    function shield:Close() callback=nil; onCancel=nil; self:Hide() end
    function shield:Cancel()
        local action=onCancel
        self:Close()
        if action then action() end
    end
    shield:SetScript("OnHide",function()
        local action=onCancel
        callback=nil; onCancel=nil
        if action then action() end
    end)
    W.Button(panel,"X",width-36,-8,24,24,function() shield:Cancel() end,12)
    local half=math.floor((width-38)/2)
    local cancel=W.Button(panel,"",14,-height+44,half,31,function() shield:Cancel() end,12)
    local confirm=W.Button(panel,"",width-half-14,-height+44,half,31,function()
        if not shield:IsShown() then return end
        local action=callback
        shield:Close()
        if action then action() end
    end,12)
    if options.alert then
        cancel:Hide()
        confirm:ClearAllPoints()
        confirm:SetPoint("BOTTOM",panel,"BOTTOM",0,13)
    end
    function shield:Open(heading,message,cancelText,confirmText,action,cancelAction,danger)
        callback=action
        onCancel=cancelAction
        title:SetText(heading)
        body:SetText(message)
        cancel:SetCaption(cancelText)
        confirm:SetCaption(confirmText)
        confirm:SetBackdropBorderColor(unpack(danger==false and T.nc or T.red))
        self:Show()
    end
    shield._mbConfirmButton=confirm
    shield._mbCancelButton=cancel
    MultiBot.AceUI.RegisterWindowEscapeClose({frame=shield},"ModernConfirm")
    shield:Hide()
    return shield
end
