-- Independent enemy nameplate renderer. No protected frame measurements.
local driver=CreateFrame("Frame")
local active, pool, held, hooked = {}, {}, {}, {}
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end
-- The aura container stays attached to this spacer. Only the first and
-- last combo point change its height, so building points never moves icons.
local marked
local function clearPoints(p)
    if marked~=p then return end
    marked=nil
    p.points:Hide()
    p.spacer:SetHeight(1)
end

local function makePoints(p)
    local row=CreateFrame("Frame",nil,p)
    row:Hide()
    row:SetSize(90,16)
    row:SetPoint("CENTER",p.spacer,"CENTER",0,2)
    row.fills={}
    for i=1,5 do
        local function diamond(layer,size,r,g,b)
            local t=row:CreateTexture(nil,layer)
            t:SetSize(size,size)
            t:SetPoint("CENTER",row,"CENTER",(i-3)*18,0)
            t:SetColorTexture(r,g,b,1)
            t:SetRotation(math.pi/4)
            return t
        end
        diamond("BACKGROUND",11,.14,.09,.045)
        diamond("BORDER",9,.76,.61,.33)
        diamond("ARTWORK",7,.06,.08,.07)
        row.fills[i]=diamond("OVERLAY",9,1,.82,.34)
    end
    p.points=row
end

local function updatePoints()
    local count=GetComboPoints and GetComboPoints("player","target")
    local plate
    if readable(count) and type(count)=="number" and count>0 then
        local base=C_NamePlate.GetNamePlateForUnit("target")
        local candidate=base and pool[base]
        if candidate and candidate.native then plate=candidate end
    end
    if marked and marked~=plate then clearPoints(marked) end
    if not plate then return end
    if not plate.points then makePoints(plate) end
    for i,fill in ipairs(plate.points.fills) do fill:SetShown(i<=count) end
    if marked~=plate then
        marked=plate
        plate.spacer:SetHeight(21)
        plate.points:Show()
    end
end

local function refreshPoints()
    if not pcall(updatePoints) and marked then clearPoints(marked) end
end

local function restore(p)
    clearPoints(p)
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
    p:SetSize(166,15)
    p:SetPoint("CENTER",base,"CENTER")
    EvergreenUI.combatSurface(p,-10,21,10,-5)
    local bar=CreateFrame("StatusBar",nil,p)
    bar:SetAllPoints()
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local empty=bar:CreateTexture(nil,"BACKGROUND")
    empty:SetAllPoints()
    empty:SetColorTexture(.025,.035,.032,.96)
    p.bar=bar
    p.name=p:CreateFontString(nil,"OVERLAY")
    EvergreenUI.combatText(p.name,14)
    p.name:SetPoint("BOTTOM",p,"TOP",0,3)
    p.name:SetWidth(174)
    p.name:SetWordWrap(false)
    
    p.level=p:CreateFontString(nil,"OVERLAY")
    if not p.level:SetFont(EvergreenUI.face,11,"OUTLINE") then p.level:SetFont(STANDARD_TEXT_FONT,11,"OUTLINE") end
    p.level:SetPoint("LEFT",p,"RIGHT",14,0)
    p.rank=EvergreenUI.rankIcon(p)
    p.rank:SetPoint("LEFT",p.level,"RIGHT",3,0)
    p.percent=bar:CreateFontString(nil,"OVERLAY")
    EvergreenUI.combatText(p.percent,13)
    p.percent:SetPoint("CENTER")
    p.threat=p:CreateFontString(nil,"OVERLAY")
    if not p.threat:SetFont(EvergreenUI.face,12,"OUTLINE") then p.threat:SetFont(STANDARD_TEXT_FONT,12,"OUTLINE") end
    p.threat:SetPoint("RIGHT",p,"LEFT",-14,0)
    p.threat:SetTextColor(1,.94,.82)
    p.target=p:CreateFontString(nil,"OVERLAY")
    if not p.target:SetFont(EvergreenUI.face,11,"OUTLINE") then p.target:SetFont(STANDARD_TEXT_FONT,11,"OUTLINE") end
    p.target:SetPoint("TOP",p,"BOTTOM",0,-26)
    p.target:SetTextColor(1,.85,.45)
    local cast=CreateFrame("StatusBar",nil,p)
    cast:SetPoint("TOPLEFT",p,"BOTTOMLEFT",0,-7)
    cast:SetPoint("TOPRIGHT",p,"BOTTOMRIGHT",0,-7)
    cast:SetHeight(14)
    cast:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    cast:SetStatusBarColor(.48,.32,.13)
    local cbg=cast:CreateTexture(nil,"BACKGROUND")
    cbg:SetAllPoints(); cbg:SetColorTexture(.025,.035,.032,.96)
    cast.label=cast:CreateFontString(nil,"OVERLAY")
    EvergreenUI.combatText(cast.label,13)
    cast.label:SetWidth(162)
    cast.label:SetWordWrap(false)
    cast.label:SetPoint("CENTER")
    cast:Hide()
    p.cast=cast
    p.spacer=CreateFrame("Frame",nil,p)
    p.spacer:SetSize(1,1)
    p.spacer:SetPoint("BOTTOM",p.name,"TOP")
    pcall(function()
        local a=CreateFrame("AuraContainer",nil,p,"CustomAuraContainerTemplate")
        a:SetPoint("BOTTOM",p.spacer,"TOP",0,3)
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
    EvergreenUI.refreshRank(p.rank,u,level)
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
    return EvergreenDB and EvergreenDB.nameplatesEnabled==true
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
    refreshPoints()
    pcall(paintCombat,p,u,tankUnit())
    if p.auras then pcall(function() p.auras:SetUnit(u); p.auras:SetEnabled(true); p.auras:Show() end) end
end
function EvergreenRefreshNameplates()
    for token,p in pairs(active) do restore(p); active[token]=nil end
    if enabled() then
        if GetCVar and SetCVar then
            if EvergreenDB.previousFriendlyPlates==nil then EvergreenDB.previousFriendlyPlates=GetCVar("nameplateShowFriends") end
            SetCVar("nameplateShowFriends","0")
        end
        for i=1,40 do pcall(add,"nameplate"..i) end
    elseif EvergreenDB and EvergreenDB.previousFriendlyPlates~=nil then
        SetCVar("nameplateShowFriends",EvergreenDB.previousFriendlyPlates)
        EvergreenDB.previousFriendlyPlates=nil
    end
end
driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_TARGET_CHANGED")
driver:RegisterEvent("COMBO_TARGET_CHANGED")
driver:RegisterUnitEvent("UNIT_POWER_UPDATE","player")
driver:RegisterUnitEvent("UNIT_POWER_FREQUENT","player")
driver:SetScript("OnEvent",function(_,event,u)
    if event=="NAME_PLATE_UNIT_ADDED" then
        pcall(add,u)
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        if active[u] then restore(active[u]); active[u]=nil end
    elseif event=="PLAYER_ENTERING_WORLD" then
        EvergreenRefreshNameplates()
    elseif next(active) then
        refreshPoints()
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
