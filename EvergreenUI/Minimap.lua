local _, E = ...
local M = {}
function M:Initialize()
    if not Minimap or not Minimap.SetMaskTexture then return end
    E.Ownership:Claim("Minimap", self)
    local region = E.Layout:Get("Map")
    self.shell = E.Theme:Panel(region)
    local state = E.Ownership:Capture(Minimap,self)
    state.mask = (Minimap.GetMaskTexture and Minimap:GetMaskTexture()) or "Textures\\MinimapMask"
    Minimap:SetParent(self.shell)
    Minimap:ClearAllPoints()
    Minimap:SetPoint("TOPLEFT",self.shell,"TOPLEFT",6,-6)
    Minimap:SetPoint("BOTTOMRIGHT",self.shell,"BOTTOMRIGHT",-6,6)
    Minimap:SetMaskTexture("Interface\\Buttons\\WHITE8X8")
    -- Keep tracking, mail, calendar and addon buttons until their replacements exist.
    for _, name in ipairs({"MinimapBorder","MinimapBorderTop"}) do
        local texture = _G[name]
        if texture and texture.Hide then E.Ownership:Capture(texture,self); texture:Hide() end
    end
    self.zone = E.Theme:Text(self.shell,14)
    self.zone:SetPoint("TOP",self.shell,"BOTTOM",0,-5)
    local event = CreateFrame("Frame",nil,self.shell)
    self.events = event
    local function update() self.zone:SetText(GetMinimapZoneText() or "") end
    event:RegisterEvent("ZONE_CHANGED")
    event:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    event:RegisterEvent("ZONE_CHANGED_INDOORS")
    event:SetScript("OnEvent",update)
    update()
end
function M:Shutdown()
    if self.events then self.events:UnregisterAllEvents() end
    if self.shell then self.shell:Hide() end
end
E:Register("Minimap", M)
