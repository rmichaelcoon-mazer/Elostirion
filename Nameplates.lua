-- Independent enemy nameplate renderer. No protected frame measurements.
local driver=CreateFrame("Frame")
local active, pool, held, hooked = {}, {}, {}, {}
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end
local function restore(p)
    if p.native then
        held[p.native]=nil
        p.native:SetAlpha(1)
        p.native=nil
    end
    p:Hide()
end
local function build(base)
    local p=CreateFrame("Frame",nil,base)
    p:SetSize(156,18)
    p:SetPoint("CENTER",base,"CENTER")
    local bg=p:CreateTexture(nil,"BACKGROUND")
    bg:SetPoint("TOPLEFT",-1,1)
    bg:SetPoint("BOTTOMRIGHT",1,-1)
    bg:SetColorTexture(.15,.12,.09,1)
    local bar=CreateFrame("StatusBar",nil,p)
    bar:SetAllPoints()
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local empty=bar:CreateTexture(nil,"BACKGROUND")
    empty:SetAllPoints()
    empty:SetColorTexture(.09,.08,.07,.95)
    p.bar=bar
    p.name=p:CreateFontString(nil,"OVERLAY")
    p.name:SetFont(STANDARD_TEXT_FONT,12,"OUTLINE")
    p.name:SetPoint("BOTTOM",p,"TOP",0,3)
    p.name:SetWidth(200)
    p.name:SetWordWrap(false)
    p.name:SetTextColor(1,.94,.82)
    p.level=p:CreateFontString(nil,"OVERLAY")
    p.level:SetFont(STANDARD_TEXT_FONT,11,"OUTLINE")
    p.level:SetPoint("LEFT",p,"RIGHT",5,0)
    p.percent=bar:CreateFontString(nil,"OVERLAY")
    p.percent:SetFont(STANDARD_TEXT_FONT,11,"OUTLINE")
    p.percent:SetPoint("CENTER")
    p:Hide()
    return p
end
local function paint(p,u)
    local maximum,current=UnitHealthMax(u),UnitHealth(u)
    p.bar:SetMinMaxValues(0,maximum)
    p.bar:SetValue(current)
    p.name:SetText(UnitName(u))
    local level=UnitLevel(u)
    if readable(level) and level and level>0 then p.level:SetText(level)
    else p.level:SetText("?") end
    p.percent:SetText("")
    if readable(maximum) and readable(current) and maximum>0 then
        p.percent:SetFormattedText("%.0f%%",100*current/maximum)
    elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        pcall(function() p.percent:SetFormattedText("%.0f%%",UnitHealthPercent(u,true,CurveConstants.ScaleTo100)) end)
    end
    local reaction=UnitReaction(u,"player")
    if readable(reaction) and reaction and reaction==4 then
        p.bar:SetStatusBarColor(.72,.56,.22)
    else
        p.bar:SetStatusBarColor(.65,.29,.22)
    end
end
local function enabled()
    return ElostirionDB and ElostirionDB.nameplatesEnabled==true
end
local function add(u)
    if not enabled() then return end
    local base=C_NamePlate.GetNamePlateForUnit(u)
    if not base or not base.UnitFrame then return end
    local enemy=UnitCanAttack("player",u)
    if not readable(enemy) or not enemy then return end
    local p=pool[base]
    if not p then p=build(base); pool[base]=p end
    for token,other in pairs(active) do
        if other==p then active[token]=nil end
    end
    restore(p)
    if not pcall(paint,p,u) then return end
    local native=base.UnitFrame
    if not hooked[native] then
        hooksecurefunc(native,"SetAlpha",function(self,alpha)
            if held[self] and readable(alpha) and alpha~=0 then self:SetAlpha(0) end
        end)
        hooked[native]=true
    end
    p.native=native
    held[native]=true
    native:SetAlpha(0)
    p:Show()
    active[u]=p
end
function ElostirionRefreshNameplates()
    for token,p in pairs(active) do restore(p); active[token]=nil end
    if enabled() then
        if GetCVar and SetCVar then
            if ElostirionDB.previousFriendlyPlates==nil then ElostirionDB.previousFriendlyPlates=GetCVar("nameplateShowFriends") end
            SetCVar("nameplateShowFriends","0")
        end
        for i=1,40 do pcall(add,"nameplate"..i) end
    elseif ElostirionDB and ElostirionDB.previousFriendlyPlates~=nil then
        SetCVar("nameplateShowFriends",ElostirionDB.previousFriendlyPlates)
        ElostirionDB.previousFriendlyPlates=nil
    end
end
driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:SetScript("OnEvent",function(_,event,u)
    if event=="NAME_PLATE_UNIT_ADDED" then
        pcall(add,u)
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        if active[u] then restore(active[u]); active[u]=nil end
    else
        ElostirionRefreshNameplates()
    end
end)
local elapsed=0
driver:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.15 then return end
    elapsed=0
    for u,p in pairs(active) do
        if not pcall(paint,p,u) then restore(p); active[u]=nil end
    end
end)
