-- Independent visual overlays; never change secure unit attributes.
local plates=setmetatable({}, {__mode='k'})
local function bar(parent,y,h,r,g,b)
 local f=CreateFrame('StatusBar',nil,parent); f:SetPoint('TOPLEFT',parent,'TOPLEFT',3,y); f:SetPoint('TOPRIGHT',parent,'TOPRIGHT',-3,y); f:SetHeight(h)
 f:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar'); f:SetStatusBarColor(r,g,b); f:SetMinMaxValues(0,100)
 local bg=f:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.08,.07,.05,.95)
 local text=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); text:SetPoint('CENTER'); return f,text
end
local function create(plate)
 local f=CreateFrame('Frame',nil,plate,'BackdropTemplate'); f:SetSize(126,32); f:SetPoint('CENTER',plate,'CENTER',0,7); f:EnableMouse(false)
 f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=9,insets={left=2,right=2,top=2,bottom=2}}); f:SetBackdropColor(.08,.06,.04,.97); f:SetBackdropBorderColor(.72,.58,.34,1)
 f.name=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); f.name:SetPoint('TOP',0,-3); f.name:SetWidth(120); f.name:SetWordWrap(false)
 f.hp,f.hpText=bar(f,-15,14,.25,.65,.12)
 local t=CreateFrame('Frame',nil,f,'BackdropTemplate'); t:SetSize(48,32); t:SetPoint('RIGHT',f,'LEFT',-3,0); t:EnableMouse(false)
 t:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=8,insets={left=2,right=2,top=2,bottom=2}}); t:SetBackdropColor(.08,.06,.04,.97); t:SetBackdropBorderColor(.72,.58,.34,1)
 f.threat=t; f.threatText=t:CreateFontString(nil,'OVERLAY','GameFontNormal'); f.threatText:SetPoint('TOP',0,-4); f.threatText:SetTextColor(1,.95,.85)
 f.aggro=t:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); f.aggro:SetPoint('BOTTOM',0,3); f.aggro:SetText('THREAT'); f.aggro:SetTextColor(.85,.8,.7)
 plates[plate]=f; return f
end
-- Hide only native visual regions, leaving the unit frame and cast bar intact.
local function restoreNative(f)
 if not f or not f.native then return end
 for region,alpha in pairs(f.native) do pcall(region.SetAlpha,region,alpha) end
 f.native=nil
end
local function hideNative(plate,f)
 local u=plate.UnitFrame or plate.unitFrame
 if not u then return end
 local wanted={}
 local function add(region)
  if region and region~=f and region.GetAlpha and region.SetAlpha then wanted[region]=true end
 end
 add(u.healthBar); add(u.HealthBar); add(u.name); add(u.Name); add(u.nameText); add(u.NameText)
 add(u.healthBarBorder); add(u.HealthBarBorder)
 f.native=f.native or {}
 for region,alpha in pairs(f.native) do
  if not wanted[region] then pcall(region.SetAlpha,region,alpha); f.native[region]=nil end
 end
 for region in pairs(wanted) do
  if f.native[region]==nil then f.native[region]=region:GetAlpha() end
  region:SetAlpha(0)
 end
end
local function deactivate(f)
 if f then restoreNative(f); f:Hide() end
end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function update(plate,unit)
 local db=ElostirionDB; local f=plates[plate]
 if not db or not db.threatEnabled or not unit or not UnitExists(unit) or UnitIsPlayer(unit) or not UnitCanAttack('player',unit) then deactivate(f); return end
 f=f or create(plate); f:SetScale(db.threatScale or 1); f.name:SetText(UnitName(unit)); f.hp:SetMinMaxValues(0,UnitHealthMax(unit)); f.hp:SetValue(UnitHealth(unit))
 if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then f.hpText:SetFormattedText('%.0f%%',UnitHealthPercent(unit,true,CurveConstants.ScaleTo100)) else local h,m=UnitHealth(unit),UnitHealthMax(unit); if not secret(h) and not secret(m) and m>0 then f.hpText:SetFormattedText('%.0f%%',100*h/m) else f.hpText:SetText('') end end
 -- Tap ownership overrides the normal health color; reset on every refresh for reused plates.
 local denied=UnitIsTapDenied and UnitIsTapDenied(unit)
 if not secret(denied) and denied then f.hp:SetStatusBarColor(.5,.5,.5) else f.hp:SetStatusBarColor(.25,.65,.12) end
 local tank,status,pct=UnitDetailedThreatSituation('player',unit)
 f.threat:Hide(); f:SetBackdropBorderColor(.72,.58,.34,1)
 f.threat:SetBackdropBorderColor(.72,.58,.34,1); f.aggro:SetText('THREAT'); f.aggro:SetTextColor(.85,.8,.7); f.threatText:SetTextColor(1,.95,.85)
 if UnitAffectingCombat('player') then
  if secret(pct) or type(pct)=='number' then f.threatText:SetFormattedText('%.0f%%',pct); f.threat:Show()
  elseif not secret(tank) and tank then f.threatText:SetText('100%'); f.threat:Show() end
  if not secret(tank) and tank then f.aggro:SetText('AGGRO'); f.aggro:SetTextColor(1,.8,.25); f.threatText:SetTextColor(1,.8,.25); f.threat:SetBackdropBorderColor(1,.7,.15,1); f:SetBackdropBorderColor(1,.7,.15,1) end
 end
 hideNative(plate,f)
 f:Show()
end
local units={}
function ElostirionThreatRefresh()
 for unit,plate in pairs(units) do local ok=pcall(update,plate,unit); if not ok then deactivate(plates[plate]) end end
end
local e=CreateFrame('Frame'); e:RegisterEvent('NAME_PLATE_UNIT_ADDED'); e:RegisterEvent('NAME_PLATE_UNIT_REMOVED'); e:RegisterEvent('PLAYER_ENTERING_WORLD')
e:SetScript('OnEvent',function(_,event,unit)
 if event=='NAME_PLATE_UNIT_ADDED' then local plate=C_NamePlate.GetNamePlateForUnit(unit); if plate then units[unit]=plate; ElostirionThreatRefresh() end
 elseif event=='NAME_PLATE_UNIT_REMOVED' then local plate=units[unit]; if plate then deactivate(plates[plate]) end; units[unit]=nil
 else for _,plate in pairs(units) do deactivate(plates[plate]) end; wipe(units); for i=1,40 do local u='nameplate'..i; local p=C_NamePlate.GetNamePlateForUnit(u); if p then units[u]=p end end; ElostirionThreatRefresh() end
end)
C_Timer.NewTicker(.15,ElostirionThreatRefresh)
