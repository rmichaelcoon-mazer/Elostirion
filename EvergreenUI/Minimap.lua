local _, E = ...
local M = {}
function M:Initialize()
    if not Minimap or not Minimap.SetMaskTexture then return end
    E.Ownership:Claim("Minimap", self)
    local region = E.Layout:Get("Map")
    self.shell = CreateFrame("Frame", nil, region, "BackdropTemplate")
    self.shell:SetAllPoints()
    self.shell:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    self.shell:SetBackdropColor(.07,.09,.07,1)
    self.shell:SetBackdropBorderColor(.65,.55,.36,1)
    Minimap:SetParent(self.shell)
    Minimap:ClearAllPoints()
    Minimap:SetPoint("TOPLEFT",self.shell,"TOPLEFT",6,-6)
    Minimap:SetPoint("BOTTOMRIGHT",self.shell,"BOTTOMRIGHT",-6,6)
    Minimap:SetMaskTexture("Interface\\Buttons\\WHITE8X8")
    -- Keep tracking, mail, calendar and addon buttons until their replacements exist.
    for _, name in ipairs({"MinimapBorder","MinimapBorderTop"}) do
        local texture = _G[name]
        if texture and texture.Hide then texture:Hide() end
    end
    self.zone = E.Theme:Text(self.shell,14)
    self.zone:SetPoint("TOP",self.shell,"BOTTOM",0,-5)
    local event = CreateFrame("Frame",nil,self.shell)
    local function update() self.zone:SetText(GetMinimapZoneText() or "") end
    event:RegisterEvent("ZONE_CHANGED")
    event:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    event:RegisterEvent("ZONE_CHANGED_INDOORS")
    event:SetScript("OnEvent",update)
    update()
end
E:Register("Minimap", M)
