-- Extend Blizzard's existing nameplate; do not draw a second health bar.
local states=setmetatable({}, {__mode="k"})
local function secret(v) return issecretvalue and issecretvalue(v) end
local function readable(v) return not secret(v) end
local function tankUnit()
 if not IsInGroup() then return end
 local prefix=IsInRaid() and "raid" or "party"
 for i=1,(IsInRaid() and GetNumGroupMembers() or GetNumSubgroupMembers()) do
  local u=prefix..i; local role=UnitGroupRolesAssigned(u)
  if readable(role) and role=="TANK" then return u end
 end
end
local function reset(s)
 if not s then return end
 s.overlay:Hide()
 if s.auras then s.auras:Hide() end
 if s.nativeScale then pcall(s.native.SetScale,s.native,s.nativeScale); s.nativeScale=nil end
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
 s.target=text("LEFT","RIGHT",8)
 s.target:SetTextColor(1,.85,.45)
 for _,t in ipairs({s.hp,s.threat,s.target}) do t:SetShadowColor(0,0,0,1); t:SetShadowOffset(1,-1) end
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
 s.native=u
 if not s.nativeScale then local v=u:GetScale(); if readable(v) then s.nativeScale=v end end
 if s.nativeScale then u:SetScale(s.nativeScale*1.25*scale) end
 for _,t in ipairs({s.hp,s.threat,s.target}) do
  local face=t:GetFont(); if face then t:SetFont(face,math.max(10,12*scale),"OUTLINE") end
 end
 s.target:SetText("")
 local tu=tankUnit()
 if tu then
  local same=UnitIsUnit(unit,tu.."target")
  if readable(same) and same then s.target:SetText("TANK") end
 end
 local attacking=UnitIsUnit(unit.."target","player")
 if readable(attacking) and attacking then s.target:SetText("YOU") end
 if not s.auras then
  local ok=pcall(function()
   local c=CreateFrame("AuraContainer",nil,f,"CustomAuraContainerTemplate")
   s.auras=c; c:SetPoint("BOTTOM",u,"TOP",0,5); c:SetFrameLevel(f:GetFrameLevel()+2)
   if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
   if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
   c:AddAuraGroup("eloEnemy","HARMFUL|PLAYER",{maxFrameCount=5,layout={elementWidth=20,elementHeight=30,elementSpacing=3,lineSpacing=1,groupSpacing=0},initializeFrame=function(btn)
    btn:SetSize(20,20)
    if btn.SetMouseClickEnabled then btn:SetMouseClickEnabled(false) end
    if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
    local icon=btn:CreateTexture(nil,"ARTWORK"); icon:SetAllPoints(); btn:SetIcon(icon)
    if btn.SetDurationCooldown then
     local cd=CreateFrame("Cooldown",nil,btn,"CooldownFrameTemplate"); cd:SetPoint("TOP",btn,"BOTTOM"); cd:SetSize(20,10); cd:SetDrawEdge(false); if cd.SetDrawSwipe then cd:SetDrawSwipe(false) end; if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end; btn:SetDurationCooldown(cd)
    end
   end})
   s.auraReady=true
  end)
 end
 if s.auraReady then pcall(function() s.auras:SetUnit(unit); s.auras:SetEnabled(true); s.auras:Show() end) end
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
 local fighting=UnitAffectingCombat("player")
 if readable(fighting) and fighting then
  local tank,status,pct=UnitDetailedThreatSituation("player",unit)
  if secret(pct) or type(pct)=="number" then s.threat:SetFormattedText("%.0f%%",pct); s.threat:Show()
  elseif not secret(tank) and tank then s.threat:SetText("100%"); s.threat:Show() end
  if not secret(tank) and tank then s.target:SetText("AGGRO"); s.threat:SetTextColor(1,.8,.25) else s.threat:SetTextColor(1,.95,.85) end
 end
 f:Show()
end
local units={}
local friendlyOriginal
local function friendlyPlates()
 if InCombatLockdown() then return end
 if ElostirionDB and ElostirionDB.threatEnabled then
  if friendlyOriginal==nil then friendlyOriginal=GetCVar('nameplateShowFriends') end
  if GetCVar('nameplateShowFriends')~='0' then SetCVar('nameplateShowFriends','0') end
 elseif friendlyOriginal~=nil then SetCVar('nameplateShowFriends',friendlyOriginal); friendlyOriginal=nil end
end
function ElostirionThreatRefresh()
 pcall(friendlyPlates)
 for unit,plate in pairs(units) do
  local ok,err=pcall(update,plate,unit)
  if not ok then local s=states[plate]; if s and s.error~=err then s.error=err; print("Elostirion plates:",err) end; reset(s) end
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
