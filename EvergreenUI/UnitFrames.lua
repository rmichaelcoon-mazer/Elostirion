local _, E = ...
local U = {frames={}}

local function refresh(f,event)
    if f.combat then
        if event=="PLAYER_REGEN_DISABLED" then f.combat:Show()
        elseif event=="PLAYER_REGEN_ENABLED" then f.combat:Hide()
        elseif not event or event=="PLAYER_ENTERING_WORLD" then
            f.combat:SetShown(UnitAffectingCombat("player") and true or false)
        end
    end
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
    bar:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",0,offset)
    bar:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",0,offset)
    bar:SetHeight(height)
    bar:SetStatusBarTexture(E.Theme.status)
    local track = bar:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("TOPLEFT",bar,"TOPLEFT",-1,1)
    track:SetPoint("BOTTOMRIGHT",bar,"BOTTOMRIGHT",1,-1)
    track:SetColorTexture(.025,.035,.032,.88)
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
    panel.cast = meter(panel,119,17)
    panel.cast:SetStatusBarColor(.48,.32,.13)
    panel.cast.label = E.Theme:Text(panel.cast,13)
    panel.cast.label:SetPoint("CENTER")
    panel.cast:Hide()
    local points = {}
    panel.points=points
    for i=1,5 do
        local rim=panel:CreateTexture(nil,"ARTWORK")
        rim:SetSize(13,13)
        rim:SetPoint("BOTTOM",panel,"TOP",(i-3)*21,6)
        rim:SetColorTexture(.09,.055,.02,.95)
        rim:SetRotation(math.pi/4)
        rim:Hide()
        local pip=panel:CreateTexture(nil,"OVERLAY")
        pip:SetSize(10,10)
        pip:SetPoint("CENTER",rim,"CENTER")
        pip:SetColorTexture(1,.81,.32,1)
        pip:SetRotation(math.pi/4)
        pip:Hide()
        points[i]={rim=rim,fill=pip}
    end
    local function updatePoints()
        local n=0
        if UnitExists("target") and GetComboPoints then
            n=GetComboPoints("player","target")
        end
        if not readable(n) or type(n)~="number" then n=0 end
        for i,pip in ipairs(points) do
            pip.rim:SetShown(n>0)
            pip.fill:SetShown(n>=i)
        end
    end
    panel:RegisterEvent("PLAYER_TARGET_CHANGED")
    panel:RegisterEvent("COMBO_TARGET_CHANGED")
    panel:RegisterEvent("PLAYER_ENTERING_WORLD")
    panel:RegisterUnitEvent("UNIT_POWER_FREQUENT","player")
    panel:RegisterUnitEvent("UNIT_POWER_UPDATE","player")
    panel:SetScript("OnEvent",updatePoints)
    updatePoints()
    local function update()
        if UnitCastingInfo and UnitChannelInfo then paintCast(panel,"target") end
    end
    local elapsed=0
    panel:SetScript("OnShow",function() updatePoints(); update() end)
    panel:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.08 then elapsed=0; update() end
    end)
    if not pcall(addAuras,panel,"HARMFUL|PLAYER","egTargetDebuffs",53) or
       not pcall(addAuras,panel,"HELPFUL","egTargetBuffs",28) then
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
        local panel = CreateFrame("Frame",nil,f)
        panel:SetAllPoints()
        f.panel=panel
        -- Fade the backing toward the name, leaving the bars unboxed.
        local shade=panel:CreateTexture(nil,"BACKGROUND")
        shade:SetPoint("TOPLEFT",panel,"TOPLEFT",-5,2)
        shade:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",5,22)
        shade:SetColorTexture(.025,.04,.03,.62)
        if shade.SetGradient and CreateColor then
            local outer=CreateColor(.03,.045,.04,.16)
            local inner=CreateColor(.03,.045,.04,.82)
            shade:SetGradient("HORIZONTAL",unit=="player" and outer or inner,unit=="player" and inner or outer)
        end
        if unit=="target" then targetDetails(panel) end
        f.name = E.Theme:Text(panel,15)
        f.value = E.Theme:Text(panel,14)
        f.value:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-3,-2)
        f.name:SetPoint("TOPLEFT",panel,"TOPLEFT",3,-2)
        local limit=f.value
        if unit=="player" then
            f.combat=E.Theme:Text(panel,12)
            f.combat:SetText("IN COMBAT")
            f.combat:SetTextColor(1,.77,.37)
            f.combat:SetPoint("RIGHT",f.value,"LEFT",-10,0)
            f:RegisterEvent("PLAYER_REGEN_DISABLED")
            f:RegisterEvent("PLAYER_REGEN_ENABLED")
            limit=f.combat
        end
        for _,label in ipairs({f.name,f.value,f.combat}) do
            label:SetShadowColor(0,0,0,1)
            label:SetShadowOffset(1,-1)
        end
        f.name:SetPoint("RIGHT",limit,"LEFT",-6,0)
        f.name:SetJustifyH("LEFT")
        f.name:SetWordWrap(false)
        f.health = meter(panel,9,14)
        f.health:SetStatusBarColor(.23,.58,.41)
        f.power = meter(panel,0,6)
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
        if f.panel then f.panel:UnregisterAllEvents() end
        UnregisterUnitWatch(f)
        f:Hide()
    end
end
E:Register("UnitFrames",U)
