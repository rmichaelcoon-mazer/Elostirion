-- Core controls run after companion login so originals include the dock's
-- parents. Keep native events and unit watches intact while hidden.
local U = EvergreenUI
local events = CreateFrame("Frame")
local hidden = CreateFrame("Frame",nil,UIParent)
hidden:Hide()
local parents = {}
local player, moving, pending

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

local function refresh(f,event)
    f.hp:SetMinMaxValues(0,UnitHealthMax("player"))
    f.hp:SetValue(UnitHealth("player"))
    f.power:SetMinMaxValues(0,UnitPowerMax("player"))
    f.power:SetValue(UnitPower("player"))
    local kind=UnitPowerType("player")
    local c
    if not issecretvalue or not issecretvalue(kind) then c=PowerBarColor and PowerBarColor[kind] end
    if c then f.power:SetStatusBarColor(c.r,c.g,c.b)
    else f.power:SetStatusBarColor(.3,.55,.9) end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        f.value:SetFormattedText("%.0f%%",UnitHealthPercent("player",true,CurveConstants.ScaleTo100))
    else f.value:SetText(UnitHealth("player")) end
    if event=="PLAYER_REGEN_DISABLED" then f.combat:Show()
    elseif event=="PLAYER_REGEN_ENABLED" then f.combat:Hide()
    elseif not event or event=="PLAYER_ENTERING_WORLD" then
        f.combat:SetShown(UnitAffectingCombat("player") and true or false)
    end
end

local function stopDrag(f)
    if not moving then return end
    if InCombatLockdown() then pending=true; return end
    f:StopMovingOrSizing()
    moving=false
    local x,y=f:GetCenter()
    if x and y then
        EvergreenDB.personalPosition={x-UIParent:GetWidth()/2,y-UIParent:GetHeight()/2}
    end
end

local function createPlayer()
    local f=CreateFrame("Button","EvergreenPersonalPlayer",UIParent,"SecureUnitButtonTemplate")
    f:Hide()
    f:SetSize(282,56)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    local pos=EvergreenDB.personalPosition
    if pos then f:SetPoint("CENTER",UIParent,"CENTER",pos[1],pos[2])
    else f:SetPoint("CENTER",UIParent,"CENTER",-340,-100) end
    f:SetAttribute("unit","player")
    f:SetAttribute("*type1","target")
    f:SetAttribute("*type2","togglemenu")
    f:RegisterForClicks("AnyUp")
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)
        if not InCombatLockdown() then self:StartMoving(); moving=true end
    end)
    f:SetScript("OnDragStop",stopDrag)
    U.combatSurface(f,0,0,0,0)
    f.hp=meter(f,15,14)
    f.hp:SetStatusBarColor(.23,.58,.41)
    f.power=meter(f,6,6)
    f.value=label(f,14)
    f.value:SetPoint("TOPRIGHT",f,"TOPRIGHT",-13,-7)
    f.combat=label(f,12)
    f.combat:SetText("IN COMBAT")
    f.combat:SetTextColor(1,.77,.37)
    f.combat:SetPoint("RIGHT",f.value,"LEFT",-10,0)
    local name=label(f,15)
    name:SetPoint("TOPLEFT",f,"TOPLEFT",13,-7)
    name:SetPoint("RIGHT",f.combat,"LEFT",-6,0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    name:SetText(UnitName("player"))
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER"}) do
        f:RegisterUnitEvent(event,"player")
    end
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent",function(self,event) if self:IsShown() then refresh(self,event) end end)
    return f
end

function U.applyPersonalFrames()
    if not EvergreenDB then return end
    if InCombatLockdown() then pending=true; return end
    pending=false
    local hide=EvergreenDB.hideTargetFrame
    suppress(TargetFrame,hide)
    suppress(ComboFrame,hide)
    suppress(EvergreenUITarget,hide)
    local replace=EvergreenDB.replacePlayerFrame
    if replace then
        player=player or createPlayer()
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
        if moving then stopDrag(player) end
        U.applyPersonalFrames()
    end
end)
