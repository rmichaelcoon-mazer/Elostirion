-- Keep the live map, pins, input handlers and surrounding widgets in place.
local U=EvergreenKit
local driver=CreateFrame("Frame")
local rim,header,original,hooked,pending
local function coordinates()
    local id=C_Map.GetBestMapForUnit("player")
    local pos=id and C_Map.GetPlayerMapPosition(id,"player")
    if not pos then return end
    local x,y=pos:GetXY()
    if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return end
    if x and y then return ("%.1f, %.1f"):format(x*100,y*100) end
end

local function createStrip()
    local strip=CreateFrame("Frame",nil,rim)
    strip:SetPoint("TOPLEFT",Minimap,"BOTTOMLEFT",0,0)
    strip:SetPoint("TOPRIGHT",Minimap,"BOTTOMRIGHT",0,0)
    strip:SetHeight(25)
    strip:EnableMouse(false)
    U.combatSurface(strip,0,0,0,0)
    local coords=strip:CreateFontString(nil,"OVERLAY","GameFontNormal")
    U.combatText(coords,13)
    coords:SetPoint("LEFT",6,0)
    local holder=CreateFrame("Frame",nil,strip)
    holder:SetPoint("RIGHT",strip,"RIGHT",-6,0)
    holder:SetSize(1,1)
    local cash=holder:CreateFontString(nil,"OVERLAY","GameFontNormal")
    U.combatText(cash,13)
    cash:SetPoint("RIGHT")
    local function fit()
        -- Keep exact coin values even when the gold count grows.
        local room=strip:GetWidth()-20-coords:GetStringWidth()
        if room>0 then holder:SetScale(math.min(1,room/math.max(1,cash:GetStringWidth()))) end
    end
    local last
    local function locate()
        local ok,value=pcall(coordinates)
        local text=ok and value or "—"
        if text~=last then
            last=text
            coords:SetText(text)
            fit()
        end
    end
    local function refresh()
        local amount=GetMoney()
        local icons=C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString
        if icons and not (CVarCallbackRegistry and CVarCallbackRegistry:GetCVarValueBool("colorblindMode")) then
            cash:SetText(icons(amount,12))
        else
            cash:SetText(GetMoneyString(amount))
        end
        locate()
        fit()
    end
    local elapsed=0
    strip:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.3 then elapsed=0; locate() end
    end)
    strip:SetScript("OnSizeChanged",fit)
    strip:SetScript("OnShow",refresh)
    strip:RegisterEvent("PLAYER_MONEY")
    strip:SetScript("OnEvent",function(self) if self:IsVisible() then refresh() end end)
    refresh()
end

local function create(cluster)
    rim=CreateFrame("Frame",nil,Minimap)
    rim:SetAllPoints()
    rim:EnableMouse(false)
    createStrip()
    -- One frame around the map and the strip together.
    U.stone.edge(rim,-3,3,3,-28)
    if cluster.ZoneTextButton then header=U.combatSurface(cluster.ZoneTextButton,0,0,0,0) end
end

local function updateButton(square)
    U.squareMapActive=square
    if U.positionMapButton then U.positionMapButton() end
end

local function restore()
    if not original then return end
    rim:Hide()
    if header then header(false) end
    for texture,alpha in pairs(original.alpha) do texture:SetAlpha(alpha) end
    if original.font then
        MinimapZoneText:SetFont(unpack(original.font))
        MinimapZoneText:SetHeight(original.height)
    end
    Minimap:SetMaskTexture(original.mask)
    original=nil
    updateButton(false)
end

function U.applyMinimap()
    if InCombatLockdown() then pending=true; return end
    pending=false
    local cluster=MinimapCluster
    if not cluster or not Minimap or not Minimap.SetMaskTexture then return end
    if not U.look("squareMinimap") then restore(); return end
    if not hooked and cluster.UpdateMinimapConfig then
        hooksecurefunc(cluster,"UpdateMinimapConfig",function()
            if U.look("squareMinimap") then U.applyMinimap() end
        end)
        hooked=true
    end
    -- The companion shell owns its own mask. Rotating maps need the native compass.
    if Minimap:GetParent()~=cluster.MinimapContainer then return end
    if CVarCallbackRegistry and CVarCallbackRegistry:GetCVarValueBool("rotateMinimap") then restore(); return end
    if not rim then create(cluster) end
    if not original then
        original={alpha={},mask=(Minimap.GetMaskTexture and Minimap:GetMaskTexture()) or "ui-hud-minimap-frame-generic-mask"}
        local function mute(region)
            if region then original.alpha[region]=region:GetAlpha() end
        end
        mute(MinimapCompassTexture)
        mute(MinimapCompassTextureUnderlay)
        -- Forever centers its own coordinates over the money strip.
        mute(cluster.MinimapContainer.PlayerCoords)
        if cluster.ZoneTextButton then mute(cluster.ZoneTextButton.StateTexture) end
        if MinimapZoneText then
            original.font={MinimapZoneText:GetFont()}
            original.height=MinimapZoneText:GetHeight()
            MinimapZoneText:SetHeight(17)
            U.type(MinimapZoneText,13)
        end
    end
    for texture in pairs(original.alpha) do texture:SetAlpha(0) end
    Minimap:SetMaskTexture("Interface\\Buttons\\WHITE8X8")
    rim:Show()
    if header then header(true) end
    updateButton(true)
end

driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_ENTERING_WORLD" or pending then U.applyMinimap() end
end)
