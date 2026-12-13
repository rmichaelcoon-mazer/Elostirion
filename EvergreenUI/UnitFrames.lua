local _, E = ...
local U = {frames={}}

local function refresh(f)
    local unit = f.unit
    if not UnitExists(unit) then return end
    f.name:SetText(UnitName(unit))
    -- Pass restricted combat values directly to native widgets.
    f.health:SetMinMaxValues(0,UnitHealthMax(unit))
    f.health:SetValue(UnitHealth(unit))
    f.power:SetMinMaxValues(0,UnitPowerMax(unit))
    f.power:SetValue(UnitPower(unit))
    local kind = UnitPowerType(unit)
    local color
    if not issecretvalue or not issecretvalue(kind) then
        color = PowerBarColor and PowerBarColor[kind]
    end
    if color then f.power:SetStatusBarColor(color.r,color.g,color.b)
    else f.power:SetStatusBarColor(.3,.55,.9) end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        f.value:SetFormattedText("%.0f%%",UnitHealthPercent(unit,true,CurveConstants.ScaleTo100))
    else
        f.value:SetText(UnitHealth(unit))
    end
end

local function meter(panel, offset, height)
    local bar = CreateFrame("StatusBar", nil, panel)
    bar:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",8,offset)
    bar:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-8,offset)
    bar:SetHeight(height)
    bar:SetStatusBarTexture(E.Theme.status)
    return bar
end

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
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

local function addAuras(panel,filter,key,y)
    local a = CreateFrame("AuraContainer",nil,panel,"CustomAuraContainerTemplate")
    a:SetPoint("BOTTOM",panel,"TOP",0,y)
    a:AddAuraGroup(key,filter,{
        maxFrameCount=7,
        layout={elementWidth=21,elementHeight=21,elementSpacing=3,lineSpacing=1,groupSpacing=0},
        initializeFrame=function(button)
            button:SetSize(21,21)
            local icon=button:CreateTexture(nil,"ARTWORK")
            icon:SetAllPoints()
            button:SetIcon(icon)
            local cd=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate")
            cd:SetAllPoints()
            cd:SetDrawEdge(false)
            cd:SetHideCountdownNumbers(true)
            button:SetDurationCooldown(cd)
        end
    })
    a:SetUnit("target")
    a:SetEnabled(true)
    a:Show()
end

local function targetDetails(panel)
    panel.cast = meter(panel,126,17)
    panel.cast:SetStatusBarColor(.48,.32,.13)
    panel.cast.label = E.Theme:Text(panel.cast,13)
    panel.cast.label:SetPoint("CENTER")
    panel.cast:Hide()
    local points = {}
    for i=1,5 do
        local pip = panel:CreateTexture(nil,"OVERLAY")
        pip:SetSize(20,5)
        pip:SetPoint("BOTTOM",panel,"TOP",(i-3)*24,3)
        pip:SetColorTexture(1,.79,.36,1)
        pip:Hide()
        points[i]=pip
    end
    local function update()
        local n
        if GetComboPoints then n=GetComboPoints("player","target")
        elseif Enum and Enum.PowerType and Enum.PowerType.ComboPoints then
            n=UnitPower("player",Enum.PowerType.ComboPoints)
        end
        for i,pip in ipairs(points) do
            pip:SetShown(readable(n) and n~=nil and n>=i)
        end
        if UnitCastingInfo and UnitChannelInfo then paintCast(panel,"target") end
    end
    local elapsed=0
    panel:SetScript("OnShow",update)
    panel:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.08 then elapsed=0; update() end
    end)
    if not pcall(addAuras,panel,"HARMFUL|PLAYER","egTargetDebuffs",36) or
       not pcall(addAuras,panel,"HELPFUL","egTargetBuffs",11) then
        print("Evergreen UI: target auras unavailable. /egui compare restores native frames.")
    end
end

function U:Initialize()
    if not E.db.previewBars then return end
    E.Ownership:Claim("UnitPreview",self)
    for _, region in ipairs({"Player","Target"}) do
        local unit = region:lower()
        local f = CreateFrame("Button","EvergreenUI"..region,E.Layout:Get(region),"SecureUnitButtonTemplate")
        self.frames[unit] = f
        f.unit = unit
        f:SetAllPoints()
        f:RegisterForClicks("AnyUp")
        f:SetAttribute("unit",unit)
        f:SetAttribute("*type1","target")
        f:SetAttribute("*type2","togglemenu")
        local panel = E.Theme:Panel(f)
        if unit=="target" then targetDetails(panel) end
        f.name = E.Theme:Text(panel,15)
        f.value = E.Theme:Text(panel,14)
        f.value:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-9,-8)
        f.name:SetPoint("TOPLEFT",panel,"TOPLEFT",9,-8)
        f.name:SetPoint("RIGHT",f.value,"LEFT",-6,0)
        f.name:SetJustifyH("LEFT")
        f.name:SetWordWrap(false)
        f.health = meter(panel,19,17)
        f.health:SetStatusBarColor(.23,.58,.41)
        f.power = meter(panel,8,8)
        for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_NAME_UPDATE"}) do
            f:RegisterUnitEvent(event,unit)
        end
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
        if unit == "target" then f:RegisterEvent("PLAYER_TARGET_CHANGED") end
        f:SetScript("OnEvent",refresh)
        RegisterUnitWatch(f)
        refresh(f)
    end
end

function U:Shutdown()
    for _, f in pairs(self.frames) do
        f:UnregisterAllEvents()
        UnregisterUnitWatch(f)
        f:Hide()
    end
end
E:Register("UnitFrames",U)
