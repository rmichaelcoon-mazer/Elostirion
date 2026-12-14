local U=EvergreenUI
local driver=CreateFrame("Frame")
local bar,drawer,slots,pending
local saved={}
local function refresh()
    local free=0
    for bag=0,NUM_BAG_SLOTS or 4 do
        free=free+(C_Container.GetContainerNumFreeSlots(bag) or 0)
    end
    slots:SetText(free)
end

local function button(name,x,width,left,tip,template)
    local b=CreateFrame("Button",name,bar,template)
    b:SetPoint("LEFT",bar,"LEFT",x,0)
    b:SetSize(width,50)
    U.combatSurface(b,0,0,0,0)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("LEFT",6,0)
    icon:SetSize(38,38)
    icon:SetTexture("Interface\\AddOns\\Evergreen\\BagMenu.tga")
    icon:SetTexCoord(left,left+.5,0,1)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText(tip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end

local function create()
    bar=CreateFrame("Frame","EvergreenBagMenu",UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-10,10)
    bar:SetSize(141,50)
    local bag=button("EvergreenSatchel",0,85,0,"Open or close all bags • Free slots")
    bag:SetScript("OnClick",function() ToggleAllBags() end)
    slots=bag:CreateFontString(nil,"OVERLAY","GameFontNormal")
    U.combatText(slots,16)
    slots:SetPoint("CENTER",bag,"LEFT",63,0)
    drawer=CreateFrame("Frame","EvergreenMenuDrawer",UIParent,"SecureHandlerBaseTemplate")
    drawer:SetFrameStrata("HIGH")
    drawer:SetPoint("BOTTOMRIGHT",bar,"TOPRIGHT",0,6)
    drawer:Hide()
    U.combatSurface(drawer,0,0,0,0)
    local menu=button("EvergreenCompass",91,50,.5,"Game menu and equipped bags","SecureHandlerClickTemplate")
    menu:SetFrameRef("drawer",drawer)
    menu:SetAttribute("_onclick",[[
        local drawer=self:GetFrameRef("drawer")
        if drawer:IsShown() then drawer:Hide() else drawer:Show() end
    ]])
end

local function move(frame,y)
    if not saved[frame] then
        local points={}
        for i=1,frame:GetNumPoints() do points[i]={frame:GetPoint(i)} end
        saved[frame]={parent=frame:GetParent(),points=points,level=frame:GetFrameLevel(),strata=frame:GetFrameStrata()}
    end
    frame:SetParent(drawer)
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMRIGHT",drawer,"BOTTOMRIGHT",-10,y)
end

local function restore()
    if not bar then return end
    drawer:Hide()
    bar:Hide()
    for frame,state in pairs(saved) do
        frame:ClearAllPoints()
        frame:SetParent(state.parent)
        frame:SetFrameStrata(state.strata)
        frame:SetFrameLevel(state.level)
        for _,point in ipairs(state.points) do frame:SetPoint(unpack(point,1,5)) end
        saved[frame]=nil
    end
end

function U.applyBagMenu()
    if InCombatLockdown() then pending=true; return end
    pending=false
    if not EvergreenDB or not EvergreenDB.compactBagMenu or not MicroMenuContainer or not BagsBar
        or not ToggleAllBags or not C_Container or not C_Container.GetContainerNumFreeSlots then
        restore()
        return
    end
    -- The optional map drawer already provides both functions.
    if MicroMenuContainer:GetParent()~=UIParent and MicroMenuContainer:GetParent()~=drawer then return end
    if not bar then create() end
    local bagHeight=math.max(45,BagsBar:GetHeight())
    local menuHeight=math.max(36,MicroMenuContainer:GetHeight())
    drawer:SetSize(math.max(350,MicroMenuContainer:GetWidth()+20,BagsBar:GetWidth()+20),bagHeight+menuHeight+26)
    move(BagsBar,10)
    move(MicroMenuContainer,bagHeight+16)
    refresh()
    bar:Show()
end

driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("BAG_UPDATE_DELAYED")
driver:SetScript("OnEvent",function(_,event)
    if event=="BAG_UPDATE_DELAYED" then
        if bar and bar:IsShown() then refresh() end
    elseif event=="PLAYER_ENTERING_WORLD" or pending then
        C_Timer.After(0,U.applyBagMenu)
    end
end)
