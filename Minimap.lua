-- Keep the live map, pins, input handlers and surrounding widgets in place.
local U=EvergreenUI
local driver=CreateFrame("Frame")
local rim,header,original,hooked,pending
local function edge(side,first,last,x1,y1,x2,y2)
    local strip=rim:CreateTexture(nil,"ARTWORK")
    strip:SetColorTexture(.07,.09,.07,.98)
    strip:SetPoint(first,Minimap,first,x1,y1)
    strip:SetPoint(last,Minimap,last,x2,y2)
    if side=="horizontal" then strip:SetHeight(5) else strip:SetWidth(5) end
end

local function create(cluster)
    rim=CreateFrame("Frame",nil,Minimap)
    rim:SetAllPoints()
    rim:EnableMouse(false)
    edge("horizontal","TOPLEFT","TOPRIGHT",-4,5,4,5)
    edge("horizontal","BOTTOMLEFT","BOTTOMRIGHT",-4,-5,4,-5)
    edge("vertical","TOPLEFT","BOTTOMLEFT",-5,3,-5,-3)
    edge("vertical","TOPRIGHT","BOTTOMRIGHT",5,3,5,-3)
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
    if not EvergreenDB or not EvergreenDB.squareMinimap then restore(); return end
    if not hooked and cluster.UpdateMinimapConfig then
        hooksecurefunc(cluster,"UpdateMinimapConfig",function()
            if EvergreenDB and EvergreenDB.squareMinimap then U.applyMinimap() end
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
        if cluster.ZoneTextButton then mute(cluster.ZoneTextButton.StateTexture) end
        if MinimapZoneText then
            original.font={MinimapZoneText:GetFont()}
            original.height=MinimapZoneText:GetHeight()
            MinimapZoneText:SetHeight(17)
            U.type(MinimapZoneText,13,true)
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
