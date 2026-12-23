-- Stone and gold: the one look shared by every Evergreen window and panel.
-- One frame per thing: a window gets the game's heavy bronze frame and title
-- plate, and nothing inside it is boxed again. Columns are split by a single
-- gold line. Panels on the main screen are plain stone with no edge, except the
-- minimap. Buttons, fields and rows are set apart by their fill, not by lines.
-- Green is only used where it means something, such as health.
-- All artwork ships with the game. Change a colour here to change it everywhere.
local S={}
EvergreenKit.stone=S
S.colors={
    gold={1,.82,0},
    text={.93,.90,.82},
    muted={.72,.67,.56},
    rule={.75,.60,.25,.7},
    line={.04,.025,.015,1},      -- dark line outside the bronze
    edge={.56,.39,.24,1},        -- bronze, lit side
    shade={.29,.19,.11,1},       -- bronze, shadow side
    raisedTop={.33,.20,.10,1},
    raisedBottom={.18,.10,.05,1},
    raised={.30,.18,.085,1},     -- heading bar, before it fades out
    chosen={.52,.34,.12,1},      -- selected row, before it fades out
    field={.19,.145,.10,1},     -- dropdowns and typing boxes
    hover={1,.82,0,.12},
    track={.03,.025,.02,.9},     -- empty part of a health or power bar
}
local styles={
    title={"GameFontNormalLarge","gold"},
    label={"GameFontNormal","gold"},
    section={"GameFontNormalSmall","muted"},
    body={"GameFontHighlight","text"},
    small={"GameFontHighlightSmall","muted"},
}

function S.text(label,style)
    label:SetFontObject(styles[style][1])
    label:SetTextColor(unpack(S.colors[styles[style][2]]))
    return label
end

function S.rule(parent)
    local line=parent:CreateTexture(nil,"ARTWORK")
    line:SetColorTexture(unpack(S.colors.rule))
    return line
end

local function gradient(texture,top,bottom)
    texture:SetColorTexture(1,1,1,1)
    texture:SetGradient("VERTICAL",CreateColor(unpack(S.colors[bottom])),CreateColor(unpack(S.colors[top])))
end

local function switch(parts)
    return function(shown)
        for _,texture in ipairs(parts) do texture:SetShown(shown) end
    end
end

-- Thin bronze edge, used around the minimap. Offsets move it from the frame's
-- own corners. Returns a function that shows or hides it.
function S.edge(frame,left,top,right,bottom)
    left,top,right,bottom=left or 0,top or 0,right or 0,bottom or 0
    local parts={}
    for i,color in ipairs({"line","edge","shade"}) do
        local l,t,r,b=left+i-1,top-i+1,right-i+1,bottom+i-1
        local function strip(first,x1,y1,last,x2,y2,horizontal)
            local texture=frame:CreateTexture(nil,"BACKGROUND",nil,-3)
            texture:SetColorTexture(unpack(S.colors[color]))
            texture:SetPoint(first,frame,first,x1,y1)
            texture:SetPoint(last,frame,last,x2,y2)
            if horizontal then texture:SetHeight(1) else texture:SetWidth(1) end
            parts[#parts+1]=texture
        end
        strip("TOPLEFT",l,t,"TOPRIGHT",r,t,true)
        strip("BOTTOMLEFT",l,b,"BOTTOMRIGHT",r,b,true)
        strip("TOPLEFT",l,t-1,"BOTTOMLEFT",l,b+1)
        strip("TOPRIGHT",r,t-1,"BOTTOMRIGHT",r,b+1)
    end
    return switch(parts)
end

-- The stone itself: the game's rock with the dark wash its own windows use.
local function stone(frame,left,top,right,bottom,opacity)
    local parts={}
    for i,file in ipairs({"Interface\\FrameGeneral\\UI-Background-Rock","Interface\\DialogFrame\\UI-DialogBox-Background"}) do
        local texture=frame:CreateTexture(nil,"BACKGROUND",nil,i-9)
        texture:SetPoint("TOPLEFT",frame,"TOPLEFT",left,top)
        texture:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",right,bottom)
        texture:SetTexture(file,"REPEAT","REPEAT")
        texture:SetHorizTile(true)
        texture:SetVertTile(true)
        texture:SetAlpha(opacity or 1)
        parts[i]=texture
    end
    return switch(parts)
end

-- A panel on the main screen. Everything is anchored rather than measured, so it
-- is safe on nameplates and on secure frames. Returns a function that shows or
-- hides it.
function S.panel(frame,left,top,right,bottom,opacity)
    return stone(frame,left or 0,top or 0,right or 0,bottom or 0,opacity)
end

-- A bar of bronze behind a row that fades out to the right: "raised" for
-- headings, "chosen" for the selected row.
function S.bar(frame,kind)
    local fill=frame:CreateTexture(nil,"BACKGROUND",nil,-5)
    -- A sliver of stone below keeps stacked rows apart without a line.
    fill:SetPoint("TOPLEFT")
    fill:SetPoint("BOTTOMRIGHT",0,2)
    fill:SetColorTexture(1,1,1,1)
    local r,g,b=unpack(S.colors[kind])
    fill:SetGradient("HORIZONTAL",CreateColor(r,g,b,1),CreateColor(r,g,b,0))
    return fill
end

function S.hover(button)
    local glow=button:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(unpack(S.colors.hover))
end

-- The game menu's frame, with solid stone behind it.
function S.window(frame,title)
    local rock=frame:CreateTexture(nil,"BACKGROUND",nil,-8)
    rock:SetPoint("TOPLEFT",7,-7)
    rock:SetPoint("BOTTOMRIGHT",-7,7)
    rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock","REPEAT","REPEAT")
    rock:SetHorizTile(true)
    rock:SetVertTile(true)
    local border=CreateFrame("Frame",nil,frame,"DialogBorderTemplate")
    border:SetAllPoints()
    border:SetFrameLevel(frame:GetFrameLevel())
    local header=CreateFrame("Frame",nil,frame,"DialogHeaderTemplate")
    header:Setup(title)
    -- Everything readable goes on this frame, above the artwork.
    local body=CreateFrame("Frame",nil,frame)
    body:SetAllPoints()
    body:SetFrameLevel(frame:GetFrameLevel()+5)
    return body
end

-- The game's red close button, in the same corner of every window.
function S.close(button)
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT",-5,-5)
end

function S.button(parent,width,height,text)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(width,height)
    local fill=b:CreateTexture(nil,"BACKGROUND",nil,-5)
    fill:SetAllPoints()
    gradient(fill,"raisedTop","raisedBottom")
    S.hover(b)
    b:SetNormalFontObject("GameFontNormal")
    b:SetHighlightFontObject("GameFontHighlight")
    b:SetPushedTextOffset(1,-1)
    b:SetText(text)
    return b
end

-- Typing boxes keep the game's behaviour and swap its grey border for ours.
function S.edit(box)
    for _,part in ipairs({"Left","Middle","Right"}) do
        if box[part] then box[part]:SetAlpha(0) end
    end
    local fill=box:CreateTexture(nil,"BACKGROUND",nil,-7)
    fill:SetPoint("TOPLEFT",-5,0)
    fill:SetPoint("BOTTOMRIGHT")
    fill:SetColorTexture(unpack(S.colors.field))
end

function S.check(b,label)
    b:SetSize(26,26)
    S.text(label,"body")
    label:ClearAllPoints()
    label:SetPoint("LEFT",b,"RIGHT",4,0)
end

function S.dropdown(d)
    local name=d:GetName()
    for _,part in ipairs({"Left","Middle","Right"}) do _G[name..part]:SetAlpha(0) end
    local fill=d:CreateTexture(nil,"BACKGROUND",nil,-7)
    fill:SetPoint("TOPLEFT",d,"TOPLEFT",17,-1)
    fill:SetPoint("BOTTOMRIGHT",_G[name.."Button"],"BOTTOMRIGHT",1,-1)
    fill:SetColorTexture(unpack(S.colors.field))
    S.text(_G[name.."Text"],"body")
    UIDropDownMenu_JustifyText(d,"LEFT")
end
