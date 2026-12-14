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
    local function hide(region)
        if region and region.Hide then
            E.Ownership:Capture(region,self)
            region:Hide()
        end
    end
    hide(MinimapBorder)
    hide(MinimapBorderTop)
    hide(Minimap.Border)
    hide(MinimapCompassTexture)
    hide(MinimapCompassFrame and MinimapCompassFrame.CompassTexture)
    local cluster = MinimapCluster
    if cluster then
        if cluster.BorderTop then hide(cluster.BorderTop.Background) end
        hide(cluster.ZoneTextButton)
        local holder = cluster.MinimapContainer
        if holder then
            hide(holder.Border)
            hide(holder.CompassTexture)
        end
    end
    hide(MinimapZoneTextButton)
    self.zone = E.Theme:Text(self.shell,14,true)
    self.zone:SetPoint("TOP",self.shell,"BOTTOM",0,-24)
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
