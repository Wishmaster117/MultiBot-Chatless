-- Shared visual tokens for the modern MultiBot interface; no gameplay code.
local Theme = {
    white = "Interface\\Buttons\\WHITE8X8",
    window = {0.067, 0.078, 0.094, 0.99},
    panel = {0.102, 0.122, 0.145, 1},
    border = {0.205, 0.235, 0.27, 1},
    row = {0.137, 0.161, 0.188, 1},
    hover = {0.205, 0.24, 0.28, 1},
    text = {0.88, 0.90, 0.93, 1},
    muted = {0.64, 0.69, 0.74, 1},
    red = {0.92, 0.30, 0.31, 1},
    green = {0.42, 0.77, 0.58, 1},
    amber = {0.92, 0.70, 0.40, 1},
    nc = {0.55, 0.82, 0.74, 1},
    co = {0.86, 0.69, 0.54, 1},
}
MultiBot.ModernTheme = Theme

function Theme.Paint(frame, background, border)
    frame:SetBackdrop({bgFile=Theme.white, edgeFile=Theme.white, edgeSize=1,
        insets={left=1,right=1,top=1,bottom=1}})
    frame:SetBackdropColor(unpack(background or Theme.panel))
    frame:SetBackdropBorderColor(unpack(border or Theme.border))
end

-- Artwork-bearing panels keep the original game/addon texture. A
-- full-opacity backdrop competes with the existing BACKGROUND texture;
-- use only an edge and explicitly place the image inside that edge.
function Theme.PaintArtworkPanel(frame, tint)
    if not frame then return end
    frame:SetBackdrop({edgeFile=Theme.white,edgeSize=1,
        insets={left=1,right=1,top=1,bottom=1}})
    frame:SetBackdropBorderColor(unpack(Theme.border))
    local art=frame.texture
    if not art then return end
    art:ClearAllPoints()
    art:SetPoint("TOPLEFT",frame,"TOPLEFT",1,-1)
    art:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-1,1)
    art:SetDrawLayer("ARTWORK")
    art:SetAlpha(1)
    art:SetVertexColor(unpack(tint or {1,1,1,1}))
    art:Show()
end

function Theme.Color(label, color)
    label:SetTextColor(unpack(color or Theme.text))
end

function Theme.Label(parent, x, y, width, size, color, height)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local path, _, flags = GameFontHighlight:GetFont()
    if path then label:SetFont(path, size, flags or "") end
    label:SetPoint("TOPLEFT", x, y)
    label:SetWidth(width)
    if height then label:SetHeight(height) end
    label:SetJustifyH("LEFT")
    label:SetJustifyV("MIDDLE")
    Theme.Color(label, color)
    return label
end

function Theme.Block(parent, x, y, width, height, color)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("TOPLEFT", x, y)
    texture:SetSize(width, height)
    texture:SetTexture(unpack(color))
    return texture
end


-- Original alpha masks, no global skinning. Compose rounded rectangles
-- from four mirrored corners and three solid strips on separate layers.
local asset = "Interface\\AddOns\\MultiBot\\Icons\\"
local function roundLayer(parent, x, y, width, height, radius, color, layer)
    local function part(px, py, w, h, corner, flipX, flipY)
        local texture = parent:CreateTexture(nil, layer)
        texture:SetPoint("TOPLEFT", px, py)
        texture:SetSize(w, h)
        if corner then
            texture:SetTexture(asset .. "modern_corner.tga")
            texture:SetTexCoord(flipX and 1 or 0, flipX and 0 or 1,
                flipY and 1 or 0, flipY and 0 or 1)
            texture:SetVertexColor(unpack(color))
        else
            texture:SetTexture(unpack(color))
        end
    end
    local r = radius
    part(x+r, y, width-2*r, height)
    part(x, y-r, r, height-2*r)
    part(x+width-r, y-r, r, height-2*r)
    part(x,y,r,r,true,false,false)
    part(x+width-r,y,r,r,true,true,false)
    part(x,y-height+r,r,r,true,false,true)
    part(x+width-r,y-height+r,r,r,true,true,true)
end

function Theme.RoundWindow(frame, width, height, radius)
    roundLayer(frame, 0, 0, width, height, radius, Theme.border, "BACKGROUND")
    roundLayer(frame, 1, -1, width-2, height-2, radius-1, Theme.window, "BORDER")
end

-- Draw a round indicator with solid native textures; no external asset.
function Theme.StatusDot(parent, x, y, size)
    local dot = CreateFrame("Frame", nil, parent)
    dot:SetPoint("TOPLEFT", x, y)
    dot:SetSize(size, size)
    local strips = {
        Theme.Block(dot, 2, 0, size-4, 1, Theme.muted),
        Theme.Block(dot, 1, -1, size-2, 1, Theme.muted),
        Theme.Block(dot, 0, -2, size, size-4, Theme.muted),
        Theme.Block(dot, 1, -(size-2), size-2, 1, Theme.muted),
        Theme.Block(dot, 2, -(size-1), size-4, 1, Theme.muted),
    }
    function dot:SetVertexColor(r,g,b,a)
        for _, strip in ipairs(strips) do strip:SetTexture(r,g,b,a or 1) end
    end
    return dot
end

-- Class-colour only the actual character name, not the localized title.
function Theme.TalentTitle(text, name, class)
    if type(text)~="string" or type(name)~="string" or name=="" or type(class)~="string" then return text end
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class:upper():gsub("[%s_]","")]
    if not color or type(color.r)~="number" or type(color.g)~="number" or type(color.b)~="number" then return text end
    local first,last,offset=nil,nil,1
    while true do
        local a,b=text:find(name,offset,true)
        if not a then break end
        first,last,offset=a,b,b+1
    end
    if not first then return text end
    local function byte(v) return math.floor(math.max(0,math.min(1,v))*255+0.5) end
    local rgb=string.format("%02x%02x%02x",byte(color.r),byte(color.g),byte(color.b))
    return text:sub(1,first-1).."|cff"..rgb..name.."|r"..text:sub(last+1)
end

-- Own a separate header strip above each existing tree; never move its grid.
function Theme.SkinTalentTreeHeader(tree)
    if not tree or not tree.texts or not tree.texts.Title then return end
    if tree.__mbModernHeader then return end
    local header=CreateFrame("Frame",nil,tree)
    header:SetPoint("BOTTOMLEFT",tree,"TOPLEFT",0,2)
    header:SetPoint("BOTTOMRIGHT",tree,"TOPRIGHT",0,2)
    header:SetHeight(21)
    Theme.Paint(header,Theme.panel,Theme.border)
    local title=tree.texts.Title
    title:SetParent(header)
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT",header,"TOPLEFT",3,-1)
    title:SetPoint("BOTTOMRIGHT",header,"BOTTOMRIGHT",-3,1)
    title:SetJustifyH("CENTER")
    title:SetJustifyV("MIDDLE")
    local path,_,flags=GameFontHighlight:GetFont()
    if path then title:SetFont(path,12,flags or "") end
    Theme.Color(title,Theme.text)
    tree.__mbModernHeader=header
end

-- Reuse the original clickable tab button, but discard all legacy ChatFrame
-- art. No second button, no extra hit target, no change to OnClick actions.
function Theme.SetTalentTabVisual(button, active)
    if not button or not button.__mbModernTalentTab then return end
    button.__mbTalentSelected=active==true
    button:SetBackdropColor(unpack(active and Theme.hover or Theme.row))
    button:SetBackdropBorderColor(unpack(active and Theme.nc or Theme.border))
    Theme.Color(button.text,active and Theme.text or Theme.muted)
end

function Theme.SkinTalentTab(tabFrame,button)
    if not tabFrame or not button or not button.text or button.__mbModernTalentTab then return end
    for _,texture in ipairs(tabFrame.__mbLegacyArt or {}) do texture:Hide() end
    tabFrame:SetHeight(26)
    button:ClearAllPoints()
    button:SetAllPoints(tabFrame)
    Theme.Paint(button,Theme.row,Theme.border)
    button.text:ClearAllPoints()
    button.text:SetPoint("TOPLEFT",button,"TOPLEFT",3,-1)
    button.text:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",-3,1)
    button.text:SetJustifyH("CENTER")
    button.text:SetJustifyV("MIDDLE")
    local path,_,flags=GameFontHighlight:GetFont()
    if path then button.text:SetFont(path,11,flags or "") end
    button.__mbModernTalentTab=true
    button:SetScript("OnEnter",function(self)
        self:SetBackdropColor(unpack(Theme.hover))
    end)
    button:SetScript("OnLeave",function(self)
        Theme.SetTalentTabVisual(self,self.__mbTalentSelected)
    end)
    Theme.SetTalentTabVisual(button,false)
end

-- Skin just the one audited AceGUI Window instance. Keep its actual container,
-- positioning, close callback and talent/glyph child frames intact.
function Theme.SkinWindowHost(window, width, height, options)
    options=options or {}
    if not window or not window.frame or not window.content or not window.titletext
        or not window.closebutton or not window.title then return false end
    if window.__mbModernSkin then return true end
    local W=MultiBot.ModernWidgets
    if not W or type(W.Button)~="function" then return false end
    local frame=window.frame
    local oldArt={
        ["interface\\paperdollinfoframe\\ui-gearmanager-title-background"]=true,
        ["interface\\tooltips\\ui-tooltip-background"]=true,
        ["interface\\paperdollinfoframe\\ui-gearmanager-border"]=true,
    }
    for _,region in ipairs({frame:GetRegions()}) do
        if region:GetObjectType()=="Texture" then
            local file=region:GetTexture()
            if type(file)=="string" and oldArt[file:lower():gsub("[/\\]+","\\"):gsub("%.blp$","")] then
                region:Hide()
            end
        end
    end
    -- Keep 10 UI units below the title separator (bottom y=-30).
    -- Preserve larger caller-specific spaces for tabs/tree headers and grow
    -- the host by the added space, rather than reducing the usable content.
    local footer=options.footer or 0
    local padding,top,bottom=options.padding or 12,options.top or 32,options.bottom or 13
    local headerGap=math.max(options.headerGap or 0,40-top)
    window:SetHeight(height+footer+headerGap)
    window.content:ClearAllPoints()
    window.content:SetPoint("TOPLEFT",frame,"TOPLEFT",padding,-top-headerGap)
    window.content:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-padding,bottom+footer)
    Theme.RoundWindow(frame,width,height+footer+headerGap,8)
    Theme.Block(frame,1,-29,width-2,1,Theme.border)
    frame:SetClampedToScreen(true)
    local title=window.titletext
    local path,_,flags=GameFontHighlight:GetFont()
    if path then title:SetFont(path,14,flags or "") end
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT",frame,"TOPLEFT",12,-5)
    title:SetPoint("BOTTOMRIGHT",frame,"TOPRIGHT",-38,-27)
    title:SetJustifyH("LEFT")
    Theme.Color(title,Theme.muted)
    local originalTitle=window.SetTitle
    window.SetTitle=function(self,text)
        local name,class
        if options.identity then name,class=options.identity() end
        originalTitle(self,Theme.TalentTitle(text,name,class))
    end
    window.title:ClearAllPoints()
    window.title:SetPoint("TOPLEFT",frame,"TOPLEFT",1,-1)
    window.title:SetPoint("BOTTOMRIGHT",frame,"TOPRIGHT",-33,-29)
    window.closebutton:Hide()
    local close=W.Button(frame,"X",width-30,-3,25,24,function()
        if options.close then options.close() else window:Hide() end
    end,13)
    close:SetFrameLevel(frame:GetFrameLevel()+5)
    window.__mbModernSkin=true
    return true
end


function Theme.SkinTalentHost(window,width,height)
    return Theme.SkinWindowHost(window,width,height,{footer=34,headerGap=16,
        identity=function()
            local talent=MultiBot.talent
            return talent and talent.name,talent and talent.class
        end})
end

function Theme.IsModern()
    return MultiBot.Modern and type(MultiBot.Modern.GetMode)=="function"
        and MultiBot.Modern.GetMode()=="modern"
end

function Theme.BotIdentity(name)
    local bar=MultiBot.frames and MultiBot.frames.MultiBar
    local units=bar and bar.frames and bar.frames.Units
    local item=units and units.buttons and units.buttons[name]
    if item and type(item.class)=="string" then return name,item.class end
    local detail=type(MultiBot.GetCachedBridgeDetail)=="function" and name
        and MultiBot.GetCachedBridgeDetail(name)
    return name,detail and detail.className
end

-- Construct native, template-free buttons with the shared theme. The caller
-- continues to own enable/disable, click handlers and selected state.
function Theme.SetActionVisual(button,selected)
    if not button or not button._mbLabel then return end
    button:SetSelected(selected==true)
end
