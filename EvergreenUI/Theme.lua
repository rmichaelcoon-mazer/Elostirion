local _, E = ...
-- Central resource contract. Art direction is intentionally provisional.
E.Theme = {
    font = "Interface\\AddOns\\EvergreenUI\\Media\\Philosopher-Regular.ttf",
    bold = "Interface\\AddOns\\EvergreenUI\\Media\\Philosopher-Bold.ttf",
    status = "Interface\\TargetingFrame\\UI-StatusBar",
    colors = { text = {0.92,0.89,0.80}, shadow = {0.06,0.08,0.07} },
}
function E.Theme:Text(parent, size, bold)
    local text = parent:CreateFontString(nil, "OVERLAY")
    if not text:SetFont(bold and self.bold or self.font, size or 14, "") then
        text:SetFontObject(GameFontNormal)
    end
    text:SetTextColor(unpack(self.colors.text))
    return text
end

function E.Theme:Panel(parent)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    panel:SetAllPoints()
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=12})
    panel:SetBackdropColor(.07,.09,.07,.96)
    panel:SetBackdropBorderColor(.65,.55,.36,1)
    return panel
end

-- One solid center with rounded shoulders. Build once, then let the anchors
-- follow the unit frame width without resizing or stretching the corners.
function E.Theme:UnitBacking(panel)
    local function band(top,bottom,inset)
        local t=panel:CreateTexture(nil,"BACKGROUND")
        t:SetPoint("TOPLEFT",panel,"TOPLEFT",inset-13,top)
        t:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",13-inset,bottom)
        t:SetColorTexture(.07,.09,.07,.96)
    end
    band(-10,10,0)
    local radius=16
    for i=0,radius-1 do
        local dy=radius-i-.5
        local inset=math.floor(radius-math.sqrt(radius*radius-dy*dy)+.5)
        band(6-i,44+5-i,inset)
        band(-44-5+i,-6+i,inset)
    end
end
