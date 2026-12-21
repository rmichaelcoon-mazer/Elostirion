-- Core controls run after companion login so originals include the dock's
-- parents. Keep native events and unit watches intact while hidden.
local U = EvergreenUI
local events = CreateFrame("Frame")
local hidden = CreateFrame("Frame",nil,UIParent)
hidden:Hide()
local parents = {}
local player, target, moving, pending

local function suppress(frame,enabled)
    if not frame then return end
    if enabled and not parents[frame] then
        parents[frame] = frame:GetParent() or UIParent
        frame:SetParent(hidden)
    elseif not enabled and parents[frame] then
        frame:SetParent(parents[frame])
        parents[frame] = nil
    end
end

local function meter(parent,y,height)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",12,y)
    bar:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-12,y)
    bar:SetHeight(height)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local track=bar:CreateTexture(nil,"BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(.025,.035,.032,.9)
    return bar
end

local function label(parent,size)
    local t=parent:CreateFontString(nil,"OVERLAY")
    U.combatText(t,size)
    return t
end

local function createPvPCrest(parent)
    local badge=CreateFrame("Frame",nil,parent)
    badge:SetSize(30,30)
    badge:SetPoint("CENTER",parent,"LEFT",-5,0)
    badge:EnableMouse(false)
    local rim=badge:CreateTexture(nil,"BACKGROUND")
    rim:SetAllPoints()
    rim:SetColorTexture(.62,.49,.28,.95)
    local inset=badge:CreateTexture(nil,"BORDER")
    inset:SetPoint("TOPLEFT",1,-1)
    inset:SetPoint("BOTTOMRIGHT",-1,1)
    inset:SetColorTexture(.035,.065,.055,1)
    badge.icon=badge:CreateTexture(nil,"ARTWORK")
    badge.icon:SetSize(28,28)
    badge.icon:SetPoint("CENTER")
    badge.icon:SetTexCoord(0,.625,0,.625)
    badge:Hide()
    return badge
end

local function updatePvPCrest(badge)
    local faction=UnitFactionGroup("player")
    if faction~="Horde" and faction~="Alliance" then
        badge:Hide()
        return
    end
    if badge.faction~=faction then
        badge.icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-"..faction)
        badge.faction=faction
    end
    badge:SetShown(UnitIsPVP("player") or (UnitIsPVPFreeForAll and UnitIsPVPFreeForAll("player")) or false)
end

-- Native aura containers handle duration objects and restricted aura data.
local function createAuras(parent,unit,filter,above)
    local a=CreateFrame("AuraContainer",nil,parent,"CustomAuraContainerTemplate")
    a:SetPoint(above and "BOTTOMLEFT" or "TOPLEFT",parent,above and "TOPLEFT" or "BOTTOMLEFT",12,above and 3 or -3)
    a:AddAuraGroup("evergreenPersonal"..filter,filter,{
        maxFrameCount=11,
        layout={elementWidth=20,elementHeight=20,elementSpacing=3,lineSpacing=1,groupSpacing=0},
        initializeFrame=function(btn)
            btn:SetSize(20,20)
            local icon=btn:CreateTexture(nil,"ARTWORK")
            icon:SetAllPoints()
            btn:SetIcon(icon)
            local cd=CreateFrame("Cooldown",nil,btn,"CooldownFrameTemplate")
            cd:SetAllPoints()
            cd:SetDrawEdge(false)
            cd:SetHideCountdownNumbers(true)
            btn:SetDurationCooldown(cd)
        end
    })
    a:SetUnit(unit)
    a:SetEnabled(true)
    a:Show()
    return a
end

local function refreshAuras(f,unit)
    for _,a in ipairs(f.auras or {}) do
        a:SetUnit(unit)
    end
end

local function refresh(f,event)
    local unit=f.unitToken
    if unit=="target" and not UnitExists(unit) then return end
    if unit=="target" and (not event or event=="PLAYER_TARGET_CHANGED") then refreshAuras(f,unit) end
    if f.rank then U.refreshRank(f.rank,unit,UnitLevel(unit),f.name) end
    f.name:SetText(UnitName(unit))
    local hp,maxHP=UnitHealth(unit),UnitHealthMax(unit)
    local power,maxPower=UnitPower(unit),UnitPowerMax(unit)
    f.hp:SetMinMaxValues(0,maxHP)
    f.hp:SetValue(hp)
    f.hp.text:SetFormattedText("%d / %d",hp,maxHP)
    f.power:SetMinMaxValues(0,maxPower)
    f.power:SetValue(power)
    if (issecretvalue and issecretvalue(maxPower)) or maxPower>0 then
        f.power.text:SetFormattedText("%d / %d",power,maxPower)
    else
        f.power.text:SetText("")
        f.power:SetMinMaxValues(0,1)
        f.power:SetValue(0)
    end
    local kind=UnitPowerType(unit)
    local c
    if not issecretvalue or not issecretvalue(kind) then c=PowerBarColor and PowerBarColor[kind] end
    if c then f.power:SetStatusBarColor(c.r,c.g,c.b)
    else f.power:SetStatusBarColor(.3,.55,.9) end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        f.value:SetFormattedText("%.0f%%",UnitHealthPercent(unit,true,CurveConstants.ScaleTo100))
    elseif (not issecretvalue or (not issecretvalue(hp) and not issecretvalue(maxHP))) and maxHP>0 then
        f.value:SetFormattedText("%.0f%%",100*hp/maxHP)
    else f.value:SetText("") end
    if not f.combat then return end
    if not event or event=="UNIT_FLAGS" or event=="UNIT_FACTION" or event=="PLAYER_ENTERING_WORLD" then
        updatePvPCrest(f.pvp)
    end
    if not event or event=="PLAYER_UPDATE_RESTING" or event=="PLAYER_ENTERING_WORLD" then
        f.resting:SetShown(IsResting() and true or false)
    end
    if event=="PLAYER_REGEN_DISABLED" then f.combat:Show()
    elseif event=="PLAYER_REGEN_ENABLED" then f.combat:Hide()
    elseif not event or event=="PLAYER_ENTERING_WORLD" then
        f.combat:SetShown(UnitAffectingCombat("player") and true or false)
    end
end

local function stopDrag(f)
    if moving~=f then return end
    if InCombatLockdown() then pending=true; return end
    f:StopMovingOrSizing()
    moving=false
    local x,y=f:GetCenter()
    if x and y then
        EvergreenDB[f.positionKey]={x-UIParent:GetWidth()/2,y-UIParent:GetHeight()/2}
    end
end

local function refreshPet(f,event)
    if not UnitExists("pet") then return end
    if not event or event=="UNIT_PET" or event=="PLAYER_ENTERING_WORLD" then refreshAuras(f,"pet") end
    local hp,maxHP=UnitHealth("pet"),UnitHealthMax("pet")
    f.hp:SetMinMaxValues(0,maxHP)
    f.hp:SetValue(hp)
    f.value:SetFormattedText("%d / %d",hp,maxHP)
    f.name:SetText(UnitName("pet") or PET)
end

local function createHunterPet(parent)
    local f=CreateFrame("Button","EvergreenPersonalPet",parent,"SecureUnitButtonTemplate")
    f:Hide()
    f:SetPoint("TOPLEFT",parent,"BOTTOMLEFT",0,-1)
    f:SetPoint("TOPRIGHT",parent,"BOTTOMRIGHT",0,-1)
    f:SetHeight(24)
    f:SetAttribute("unit","pet")
    f:SetAttribute("*type1","target")
    f:SetAttribute("*type2","togglemenu")
    f:RegisterForClicks("AnyUp")
    U.combatSurface(f,0,0,0,0)
    f.hp=meter(f,4,16)
    f.hp:SetStatusBarColor(.23,.58,.41)
    f.value=label(f.hp,12)
    f.value:SetPoint("RIGHT",f.hp,"RIGHT",-5,0)
    f.name=label(f.hp,12)
    f.name:SetPoint("LEFT",f.hp,"LEFT",5,0)
    f.name:SetPoint("RIGHT",f.value,"LEFT",-6,0)
    f.name:SetJustifyH("LEFT")
    f.name:SetWordWrap(false)
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_NAME_UPDATE"}) do
        f:RegisterUnitEvent(event,"pet")
    end
    f:RegisterUnitEvent("UNIT_PET","player")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f.auras={createAuras(f,"pet","HELPFUL",false)}
    f:SetScript("OnEvent",refreshPet)
    f:SetScript("OnShow",refreshPet)
    RegisterUnitWatch(f)
end

local function createUnit(unit)
    local isPlayer=unit=="player"
    local f=CreateFrame("Button",isPlayer and "EvergreenPersonalPlayer" or "EvergreenPersonalTarget",UIParent,"SecureUnitButtonTemplate")
    f.unitToken=unit
    f.positionKey=isPlayer and "personalPosition" or "personalTargetPosition"
    f:Hide()
    f:SetSize(282,56)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    local pos=EvergreenDB[f.positionKey]
    if pos then f:SetPoint("CENTER",UIParent,"CENTER",pos[1],pos[2])
    else f:SetPoint("CENTER",UIParent,"CENTER",isPlayer and -340 or 340,-100) end
    f:SetAttribute("unit",unit)
    f:SetAttribute("*type1","target")
    f:SetAttribute("*type2","togglemenu")
    f:RegisterForClicks("AnyUp")
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)
        if not InCombatLockdown() then self:StartMoving(); moving=self end
    end)
    f:SetScript("OnDragStop",stopDrag)
    U.combatSurface(f,0,0,0,0)
    f.hp=meter(f,20,14)
    f.hp:SetStatusBarColor(.23,.58,.41)
    f.power=meter(f,5,13)
    for _,bar in ipairs({f.hp,f.power}) do
        bar.text=label(bar,12)
        bar.text:SetPoint("CENTER")
    end
    f.value=label(f,14)
    f.value:SetPoint("TOPRIGHT",f,"TOPRIGHT",-13,-4)
    if isPlayer then
        if select(2,UnitClass("player"))=="HUNTER" then createHunterPet(f) end
        f.pvp=createPvPCrest(f)
        f.resting=label(f,16)
        f.resting:SetText("Zzz")
        f.resting:SetTextColor(.85,.72,.43)
        f.resting:SetPoint("BOTTOMLEFT",f,"TOPLEFT",12,3)
        f.resting:Hide()
        f:RegisterEvent("PLAYER_UPDATE_RESTING")
        f:RegisterUnitEvent("UNIT_FLAGS",unit)
        f:RegisterUnitEvent("UNIT_FACTION",unit)
        f.combat=label(f,12)
        f.combat:SetText("IN COMBAT")
        f.combat:SetTextColor(1,.77,.37)
        f.combat:SetPoint("RIGHT",f.value,"LEFT",-10,0)
        f:RegisterEvent("PLAYER_REGEN_DISABLED")
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        f.auras={createAuras(f,unit,"HELPFUL",true),createAuras(f,unit,"HARMFUL",false)}
        f.rank=U.rankIcon(f)
        f.rank:SetPoint("TOPLEFT",f,"TOPLEFT",12,-3)
        f:RegisterUnitEvent("UNIT_CLASSIFICATION_CHANGED",unit)
        f:RegisterEvent("PLAYER_TARGET_CHANGED")
        f:SetScript("OnShow",function(self) refresh(self) end)
    end
    local name=label(f,15)
    name:SetPoint("TOPLEFT",f,"TOPLEFT",13,-4)
    name:SetPoint("RIGHT",f.combat or f.value,"LEFT",-6,0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    f.name=name
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_NAME_UPDATE"}) do
        f:RegisterUnitEvent(event,unit)
    end
    f:SetScript("OnEvent",function(self,event) if self:IsShown() then refresh(self,event) end end)
    return f
end

function U.applyPersonalFrames()
    if not EvergreenDB then return end
    if InCombatLockdown() then pending=true; return end
    pending=false
    local useTarget=EvergreenDB.replaceTargetFrame
    if useTarget then
        target=target or createUnit("target")
        if not target.watching then
            RegisterUnitWatch(target)
            target.watching=true
        end
        refresh(target)
    elseif target and target.watching then
        stopDrag(target)
        UnregisterUnitWatch(target)
        target.watching=false
        target:Hide()
    end
    local hide=useTarget or EvergreenDB.hideTargetFrame
    suppress(TargetFrame,hide)
    suppress(ComboFrame,hide)
    suppress(EvergreenUITarget,hide)
    local replace=EvergreenDB.replacePlayerFrame
    if replace then
        player=player or createUnit("player")
        refresh(player)
        player:Show()
    elseif player then
        stopDrag(player)
        player:Hide()
    end
    suppress(PlayerFrame,replace)
    suppress(EvergreenUIPlayer,replace)
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_ENTERING_WORLD" or pending or moving then
        if moving then stopDrag(moving) end
        U.applyPersonalFrames()
    end
end)
