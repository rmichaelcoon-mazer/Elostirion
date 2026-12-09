-- Extend Blizzard's existing nameplate; do not draw a second health bar.
local states=setmetatable({}, {__mode="k"})
local function secret(v) return issecretvalue and issecretvalue(v) end
local function reset(s)
 if not s then return end
 s.overlay:Hide()
 if s.hidden then for region,alpha in pairs(s.hidden) do pcall(region.SetAlpha,region,alpha) end end
 s.hidden={}
 if s.color then pcall(s.bar.SetStatusBarColor,s.bar,unpack(s.color)); s.color=nil end
end
local function create(plate,bar)
 local f=CreateFrame("Frame",nil,plate)
 f:EnableMouse(false)
 local function text(point,relative,x)
  local t=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  t:SetPoint(point,f,relative,x,0); return t
 end
 local s={overlay=f,bar=bar,hidden={}}
 s.hp=text("CENTER","CENTER",0)
 s.threat=text("RIGHT","LEFT",-8)
 states[plate]=s
 return s
end
local function update(plate,unit)
 local s=states[plate]
 local db=ElostirionDB
 if not db or not db.threatEnabled or not unit or not UnitExists(unit) or UnitIsPlayer(unit) or not UnitCanAttack("player",unit) then reset(s); return end
 local u=plate.UnitFrame or plate.unitFrame
 if not u or (u.IsForbidden and u:IsForbidden()) then reset(s); return end
 local bar=(u.HealthBarsContainer and u.HealthBarsContainer.healthBar) or u.healthBar or u.HealthBar
 if not bar or not bar:IsShown() then reset(s); return end
 if s and s.bar~=bar then reset(s); s.overlay:Hide(); s=nil end
 s=s or create(plate,bar)
 local f=s.overlay
 f:ClearAllPoints(); f:SetAllPoints(bar); f:SetFrameLevel(bar:GetFrameLevel()+5)
 local scale=db.threatScale or 1
 s.hp:SetScale(scale); s.threat:SetScale(scale)
 for _,key in ipairs({"Text","LeftText","RightText"}) do
  local region=bar[key]
  if region and region.SetAlpha and region.GetAlpha then
   if s.hidden[region]==nil then s.hidden[region]=region:GetAlpha() end
   region:SetAlpha(0)
  end
 end
 local h,m=UnitHealth(unit),UnitHealthMax(unit)
 if not secret(h) and not secret(m) and m>0 then s.hp:SetFormattedText("%.0f%%",100*h/m)
 elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then s.hp:SetFormattedText("%.0f%%",UnitHealthPercent(unit,true,CurveConstants.ScaleTo100))
 else s.hp:SetText("") end
 local denied=UnitIsTapDenied and UnitIsTapDenied(unit)
 if not secret(denied) and denied then
  if not s.color then local r,g,b,a=bar:GetStatusBarColor(); if not secret(r) and not secret(g) and not secret(b) and not secret(a) then s.color={r,g,b,a} end end
  if s.color then bar:SetStatusBarColor(.5,.5,.5) end
 elseif s.color then bar:SetStatusBarColor(unpack(s.color)); s.color=nil end
 s.threat:Hide()
 if UnitAffectingCombat("player") then
  local tank,status,pct=UnitDetailedThreatSituation("player",unit)
  if secret(pct) or type(pct)=="number" then s.threat:SetFormattedText("%.0f%%",pct); s.threat:Show()
  elseif not secret(tank) and tank then s.threat:SetText("100%"); s.threat:Show() end
  if not secret(tank) and tank then s.threat:SetTextColor(1,.8,.25) else s.threat:SetTextColor(1,.95,.85) end
 end
 f:Show()
end
local units={}
function ElostirionThreatRefresh()
 for unit,plate in pairs(units) do
  local ok=pcall(update,plate,unit)
  if not ok then reset(states[plate]) end
 end
end
local e=CreateFrame("Frame")
e:RegisterEvent("NAME_PLATE_UNIT_ADDED"); e:RegisterEvent("NAME_PLATE_UNIT_REMOVED"); e:RegisterEvent("PLAYER_ENTERING_WORLD")
e:SetScript("OnEvent",function(_,event,unit)
 if event=="NAME_PLATE_UNIT_ADDED" then
  local plate=C_NamePlate.GetNamePlateForUnit(unit)
  if plate then units[unit]=plate; ElostirionThreatRefresh() end
 elseif event=="NAME_PLATE_UNIT_REMOVED" then
  local plate=units[unit]; if plate then reset(states[plate]) end; units[unit]=nil
 else
  for _,plate in pairs(units) do reset(states[plate]) end
  wipe(units)
  for i=1,40 do local u="nameplate"..i; local p=C_NamePlate.GetNamePlateForUnit(u); if p then units[u]=p end end
  ElostirionThreatRefresh()
 end
end)
C_Timer.NewTicker(.15,ElostirionThreatRefresh)
