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
    if p.auras then pcall(function() p.auras:SetEnabled(false); p.auras:Hide() end) end
    if p.cast then p.cast:Hide() end
    p.threat:SetText(""); p.target:SetText("")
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
    p.threat=p:CreateFontString(nil,"OVERLAY")
    p.threat:SetFont(STANDARD_TEXT_FONT,12,"OUTLINE")
    p.threat:SetPoint("RIGHT",p,"LEFT",-6,0)
    p.threat:SetTextColor(1,.94,.82)
    p.target=p:CreateFontString(nil,"OVERLAY")
    p.target:SetFont(STANDARD_TEXT_FONT,11,"OUTLINE")
    p.target:SetPoint("TOP",p,"BOTTOM",0,-23)
    p.target:SetTextColor(1,.85,.45)
    local cast=CreateFrame("StatusBar",nil,p)
    cast:SetPoint("TOPLEFT",p,"BOTTOMLEFT",0,-4)
    cast:SetPoint("TOPRIGHT",p,"BOTTOMRIGHT",0,-4)
    cast:SetHeight(14)
    cast:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    cast:SetStatusBarColor(.75,.59,.29)
    local cbg=cast:CreateTexture(nil,"BACKGROUND")
    cbg:SetAllPoints(); cbg:SetColorTexture(.09,.08,.07,.95)
    cast.label=cast:CreateFontString(nil,"OVERLAY")
    cast.label:SetFont(STANDARD_TEXT_FONT,10,"OUTLINE")
    cast.label:SetPoint("CENTER")
    cast:Hide()
    p.cast=cast
    pcall(function()
        local a=CreateFrame("AuraContainer",nil,p,"CustomAuraContainerTemplate")
        a:SetPoint("BOTTOM",p.name,"TOP",0,4)
        a:AddAuraGroup("eloEnemy","HARMFUL|PLAYER",{
            maxFrameCount=5,
            layout={elementWidth=22,elementHeight=22,elementSpacing=3,lineSpacing=1,groupSpacing=0},
            initializeFrame=function(btn)
                btn:SetSize(22,22)
                local icon=btn:CreateTexture(nil,"ARTWORK")
                icon:SetAllPoints(); btn:SetIcon(icon)
                local cd=CreateFrame("Cooldown",nil,btn,"CooldownFrameTemplate")
                cd:SetAllPoints(); cd:SetDrawEdge(false)
                cd:SetHideCountdownNumbers(true)
                btn:SetDurationCooldown(cd)
            end
        })
        a:Hide()
        p.auras=a
    end)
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
local function tankUnit()
    if not IsInGroup() then return end
    local raid=IsInRaid()
    for i=1,(raid and GetNumGroupMembers() or GetNumSubgroupMembers()) do
        local token=(raid and "raid" or "party")..i
        local role=UnitGroupRolesAssigned(token)
        if readable(role) and role=="TANK" then return token end
    end
    local role=UnitGroupRolesAssigned("player")
    if readable(role) and role=="TANK" then return "player" end
end
local function paintCombat(p,u,tank)
    p.threat:SetText("")
    p.target:SetText("")
    local denied=UnitIsTapDenied and UnitIsTapDenied(u)
    if readable(denied) and denied then p.bar:SetStatusBarColor(.48,.48,.48) end
    local fighting=UnitAffectingCombat("player")
    if readable(fighting) and fighting then
        local aggro,_,pct=UnitDetailedThreatSituation("player",u)
        if not readable(pct) or type(pct)=="number" then
            pcall(p.threat.SetFormattedText,p.threat,"%.0f%%",pct)
        elseif readable(aggro) and aggro then p.threat:SetText("100%") end
        if readable(aggro) and aggro then p.target:SetText("AGGRO"); return end
    end
    local attacking=UnitIsUnit(u.."target","player")
    if readable(attacking) and attacking then p.target:SetText("YOU"); return end
    if tank then
        local same=UnitIsUnit(u,tank.."target")
        if readable(same) and same then p.target:SetText("TANK") end
    end
end
local function paintCast(p,u)
    local name,_,_,startMS,endMS=UnitCastingInfo(u)
    local channel=false
    if not name then
        name,_,_,startMS,endMS=UnitChannelInfo(u)
        channel=true
    end
    if not name then p.cast:Hide(); return end
    p.cast.label:SetText(name)
    if readable(startMS) and readable(endMS) and startMS and endMS and endMS>startMS then
        p.cast:SetMinMaxValues(0,endMS-startMS)
        local elapsed=GetTime()*1000-startMS
        p.cast:SetValue(channel and endMS-startMS-elapsed or elapsed)
    elseif p.cast.SetTimerDuration then
        local duration=channel and UnitChannelDuration or UnitCastingDuration
        if not duration then p.cast:Hide(); return end
        p.cast:SetTimerDuration(duration(u))
    else p.cast:Hide(); return end
    p.cast:Show()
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
    pcall(paintCombat,p,u,tankUnit())
    if p.auras then pcall(function() p.auras:SetUnit(u); p.auras:SetEnabled(true); p.auras:Show() end) end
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
    local ok,tank=pcall(tankUnit)
    if not ok then tank=nil end
    for u,p in pairs(active) do
        if not pcall(paint,p,u) then restore(p); active[u]=nil
        else
            if not pcall(paintCast,p,u) then p.cast:Hide() end
            if not pcall(paintCombat,p,u,tank) then p.threat:SetText(""); p.target:SetText("") end
        end
    end
end)
