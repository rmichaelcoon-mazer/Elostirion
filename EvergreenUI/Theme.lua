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
