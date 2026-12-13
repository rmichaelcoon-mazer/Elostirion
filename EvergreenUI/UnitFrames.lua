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
