-- Elostirion enemy plates: independent presentation, native aura renderer.
local active, pool = {}, setmetatable({}, {__mode="k"})
local cooldowns = setmetatable({}, {__mode="k"})
local function secret(v) return issecretvalue and issecretvalue(v) end
local function enabled() return ElostirionDB and ElostirionDB.threatEnabled end
local function safe(f,key,fn)
 local ok,err=pcall(fn)
 if not ok and f.errors[key]~=err then f.errors[key]=err; print("Elostirion plates ("..key.."):",err) end
 return ok
end
local function label(p,size)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 local face=t:GetFont(); t:SetFont(face,size,"OUTLINE"); t:SetShadowOffset(1,-1); return t
end
local function bar(p)
 local b=CreateFrame("StatusBar",nil,p); b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
 local bg=b:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(.08,.08,.08,.95)
 b:SetMinMaxValues(0,1); b:SetValue(0); return b
end
local function create(p)
 local f=CreateFrame("Frame",nil,p); f:EnableMouse(false); f:SetPoint("CENTER"); f.errors={}
 f.hp=bar(f); f.hp:SetPoint("CENTER")
 f.name=label(f,13); f.name:SetPoint("BOTTOM",f.hp,"TOP",0,3); f.name:SetWordWrap(false)
 f.level=label(f,12); f.level:SetPoint("LEFT",f.hp,"RIGHT",5,0)
 f.percent=label(f.hp,12); f.percent:SetPoint("CENTER")
 f.threat=label(f,13); f.threat:SetPoint("RIGHT",f.hp,"LEFT",-6,0)
 f.target=label(f,12); f.target:SetPoint("TOP",f.hp,"BOTTOM",0,-3); f.target:SetTextColor(1,.85,.45)
 f.cast=bar(f); f.cast:SetPoint("TOPLEFT",f.hp,"BOTTOMLEFT",0,-19); f.cast:SetPoint("TOPRIGHT",f.hp,"BOTTOMRIGHT",0,-19)
 f.cast.text=label(f.cast,11); f.cast.text:SetPoint("CENTER"); f.cast:Hide()
 f.auraAnchor=CreateFrame("Frame",nil,f); f.auraAnchor:SetSize(1,1); f.auraAnchor:SetPoint("BOTTOM",f.name,"TOP",0,5)
 f:Hide(); pool[p]=f; return f
end
local function hideNumbers(item)
 if not enabled() or not item or (item.IsForbidden and item:IsForbidden()) then return end
 local cd=item.Cooldown or item.cooldown
 if cd and cd.SetHideCountdownNumbers then
  if not cooldowns[cd] then cooldowns[cd]=true end
  cd:SetHideCountdownNumbers(true)
 end
end
local auraHook=false
local function installHook()
 if not auraHook and NamePlateAuraItemMixin and NamePlateAuraItemMixin.SetAura then
  hooksecurefunc(NamePlateAuraItemMixin,"SetAura",function(item) pcall(hideNumbers,item) end); auraHook=true
 end
end
local function scanAuras(frame,depth)
 if depth>5 or (frame.IsForbidden and frame:IsForbidden()) then return end
 hideNumbers(frame)
 if frame.GetObjectType and frame:GetObjectType()=="Cooldown" and frame.SetHideCountdownNumbers then cooldowns[frame]=true; frame:SetHideCountdownNumbers(true) end
 if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do scanAuras(child,depth+1) end end
end
local function restore(f)
 if f.native then
  for region,alpha in pairs(f.savedRegions or {}) do pcall(region.SetAlpha,region,alpha) end
  f.savedRegions={}; f.native=nil
 end
 f.cast:Hide(); f:Hide(); f.unit=nil
end
local function tankUnit()
 if not IsInGroup() then return end
 local raid=IsInRaid()
 for i=1,raid and GetNumGroupMembers() or GetNumSubgroupMembers() do
  local u=(raid and "raid" or "party")..i; local role=UnitGroupRolesAssigned(u)
  if not secret(role) and role=="TANK" then return u end
 end
end
local function updateHealth(f,unit)
 local h,m=UnitHealth(unit),UnitHealthMax(unit)
 f.hp:SetMinMaxValues(0,m); f.hp:SetValue(h)
 if not secret(h) and not secret(m) and m>0 then f.percent:SetFormattedText("%.0f%%",100*h/m)
 elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then f.percent:SetFormattedText("%.0f%%",UnitHealthPercent(unit,true,CurveConstants.ScaleTo100))
 else f.percent:SetText("") end
 local tapped=UnitIsTapDenied and UnitIsTapDenied(unit)
 if not secret(tapped) and tapped then f.hp:SetStatusBarColor(.48,.48,.48)
 elseif secret(tapped) and C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean then
  local c=C_CurveUtil.EvaluateColorFromBoolean(tapped,CreateColor(.48,.48,.48),CreateColor(.62,.26,.20)); f.hp:SetStatusBarColor(c:GetRGB())
 else f.hp:SetStatusBarColor(.62,.26,.20) end
end
local function updateIdentity(f,unit)
 f.name:SetText(UnitName(unit))
 local lv=UnitLevel(unit)
 if secret(lv) then f.level:SetFormattedText("%d",lv)
 elseif lv and lv<0 then f.level:SetText("??")
 else f.level:SetText(lv or "") end
end
local function updateThreat(f,unit)
 f.threat:SetText(""); f.target:SetText("")
 local tu=tankUnit()
 if tu then local same=UnitIsUnit(unit,tu.."target"); if not secret(same) and same then f.target:SetText("TANK") end end
 local onMe=UnitIsUnit(unit.."target","player")
 if not secret(onMe) and onMe then f.target:SetText("YOU") end
 local tank,status,pct=UnitDetailedThreatSituation("player",unit)
 if secret(pct) or type(pct)=="number" then f.threat:SetFormattedText("%.0f%%",pct) end
 if not secret(tank) and tank then f.target:SetText("AGGRO") end
end
local function updateCast(f,unit)
 local name,_,_,startMS,endMS=UnitCastingInfo(unit); local channel=false
 if not secret(name) and not name then name,_,_,startMS,endMS=UnitChannelInfo(unit); channel=true end
 if not secret(name) and not name then f.cast:Hide(); f.castKey=nil; return end
 f.cast.text:SetText(name); f.cast:SetStatusBarColor(.65,.49,.20)
 if f.cast.SetTimerDuration and UnitCastingDuration and UnitChannelDuration then
  local duration=channel and UnitChannelDuration(unit) or UnitCastingDuration(unit)
  f.cast:SetTimerDuration(duration,Enum.StatusBarInterpolation.Immediate,channel and Enum.StatusBarTimerDirection.RemainingTime or Enum.StatusBarTimerDirection.ElapsedTime)
 elseif not secret(startMS) and not secret(endMS) and startMS and endMS and endMS>startMS then
  f.cast:SetMinMaxValues(0,endMS-startMS); local elapsed=GetTime()*1000-startMS; f.cast:SetValue(channel and endMS-startMS-elapsed or elapsed)
 else f.cast:SetMinMaxValues(0,1); f.cast:SetValue(1) end
 f.cast:Show()
end
local function update(p,unit)
 local f=pool[p]
 local u=p.UnitFrame or p.unitFrame
 local hostile=UnitCanAttack("player",unit)
 local player=UnitIsPlayer(unit)
 if not enabled() or not u or (u.IsForbidden and u:IsForbidden()) or secret(hostile) or not hostile or secret(player) or player then if f then restore(f) end; return end
 f=f or create(p)
 if f.unit~=unit or f.native~=u then
  restore(f); f.unit=unit; f.native=u; f.savedRegions={}
 end
 local scale=ElostirionDB.threatScale or 1
 f:SetSize(150,18); f:SetScale(scale); f.hp:SetSize(150,18); f.cast:SetHeight(13); f.name:SetWidth(190)
 f:SetFrameLevel(u:GetFrameLevel()+5)
 if not safe(f,"health",function() updateHealth(f,unit) end) then restore(f); return end

 safe(f,"threat",function() updateThreat(f,unit) end)

 -- Keep the native plate intact. Only augment its health bar; never measure or reparent native auras.
 local bar=(u.HealthBarsContainer and u.HealthBarsContainer.healthBar) or u.healthBar or u.HealthBar
 if not bar then restore(f); return end
 f:ClearAllPoints(); f:SetAllPoints(bar); f:SetScale(1)
 f.hp:Hide(); f.name:Hide(); f.level:Hide(); f.cast:Hide()
 f.percent:SetParent(f); f.percent:ClearAllPoints(); f.percent:SetPoint("CENTER",f)
 f.threat:ClearAllPoints(); f.threat:SetPoint("RIGHT",f,"LEFT",-6,0)
 f.target:ClearAllPoints(); f.target:SetPoint("LEFT",f,"RIGHT",42,0)
 f.savedRegions=f.savedRegions or {}
 for _,key in ipairs({"Text","LeftText","RightText"}) do
  local region=bar[key]
  if region and region.SetAlpha and region.GetAlpha then
   if f.savedRegions[region]==nil then local alpha=region:GetAlpha(); if not secret(alpha) then f.savedRegions[region]=alpha end end
   if f.savedRegions[region]~=nil then region:SetAlpha(0) end
  end
 end
 f:Show()
end
local originalFriends
local function friendly()
 if InCombatLockdown() then return end
 if enabled() then
  if originalFriends==nil then originalFriends=GetCVar("nameplateShowFriends") end
  if GetCVar("nameplateShowFriends")~="0" then SetCVar("nameplateShowFriends","0") end
 elseif originalFriends~=nil then SetCVar("nameplateShowFriends",originalFriends); originalFriends=nil end
end
function ElostirionThreatRefresh()
 pcall(friendly); pcall(installHook)
 if not enabled() then for cd in pairs(cooldowns) do pcall(cd.SetHideCountdownNumbers,cd,false); cooldowns[cd]=nil end end
 for unit,p in pairs(active) do
  local ok,err=pcall(update,p,unit)
  if not ok then local f=pool[p]; if f then if f.errors.outer~=err then f.errors.outer=err; print("Elostirion plates:",err) end; restore(f) end end
 end
end
local e=CreateFrame("Frame")
e:RegisterEvent("NAME_PLATE_UNIT_ADDED"); e:RegisterEvent("NAME_PLATE_UNIT_REMOVED"); e:RegisterEvent("PLAYER_ENTERING_WORLD")
e:SetScript("OnEvent",function(_,event,unit)
 if event=="NAME_PLATE_UNIT_ADDED" then local p=C_NamePlate.GetNamePlateForUnit(unit); if p then active[unit]=p end
 elseif event=="NAME_PLATE_UNIT_REMOVED" then local p=active[unit]; if p and pool[p] then restore(pool[p]) end; active[unit]=nil
 else for _,f in pairs(pool) do restore(f) end; wipe(active); for i=1,40 do local u="nameplate"..i; local p=C_NamePlate.GetNamePlateForUnit(u); if p then active[u]=p end end end
 ElostirionThreatRefresh()
end)
C_Timer.NewTicker(.15,ElostirionThreatRefresh)
