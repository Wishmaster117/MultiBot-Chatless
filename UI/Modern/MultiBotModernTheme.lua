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
