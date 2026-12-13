local _, E = ...
-- Central resource contract. Art direction is intentionally provisional.
E.Theme = {
    font = "Interface\\AddOns\\EvergreenUI\\Media\\Philosopher-Bold.ttf",
    status = "Interface\\TargetingFrame\\UI-StatusBar",
    colors = { text = {0.92,0.89,0.80}, shadow = {0.06,0.08,0.07} },
}
function E.Theme:Text(parent, size)
    local text = parent:CreateFontString(nil, "OVERLAY")
    if not text:SetFont(self.font, size or 14, "") then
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
