-- Optional replacement layout. Native secure action buttons and unit click targets remain in use.
local U=EvergreenUI
local E=CreateFrame("Frame")
local dock,player,target,bagButton
local function safe(label,fn)
 local ok,err=pcall(fn); if not ok then print("Evergreen UI ("..label.."): "..tostring(err)) end
end
local function surface(parent,w,h)
 local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 f:SetSize(w,h); f:EnableMouse(false)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
 f:SetBackdropColor(.12,.13,.09,.96); f:SetBackdropBorderColor(.63,.53,.32,1)
 local t=f:CreateTexture(nil,"BACKGROUND",nil,1); t:SetPoint("TOPLEFT",4,-4); t:SetPoint("BOTTOMRIGHT",-4,4); t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background"); t:SetVertexColor(.55,.51,.36,.55)
 return f
end
local function label(f,size,point,x,y)
 local t=f:CreateFontString(nil,"OVERLAY"); U.ink(t,size,"body"); t:SetPoint(point,x,y); return t
end
local function move(f,point,relative,relpoint,x,y)
 if not f then return end
 f:ClearAllPoints(); f:SetPoint(point,relative,relpoint,x,y)
end
local function skinButton(b)
 local n=b:GetNormalTexture(); if n then n:SetVertexColor(.76,.65,.43) end
 local hot=b.HotKey or _G[b:GetName().."HotKey"]; if hot then U.ink(hot,13,"body") end
end
local function bar(prefix,y,x)
 for i=1,12 do local b=_G[prefix..i]; if b then
  move(b,"BOTTOMLEFT",dock,"BOTTOMLEFT",x+(i-1)*39,y); b:SetSize(36,36); skinButton(b)
 end end
end
local function hideArt()
 for _,name in ipairs({"MainMenuBarLeftEndCap","MainMenuBarRightEndCap","MainMenuBarTexture0","MainMenuBarTexture1","MainMenuBarTexture2","MainMenuBarTexture3","MainMenuBarArtFrameBackground","MainMenuBarPageNumber","ActionBarUpButton","ActionBarDownButton"}) do local f=_G[name]; if f then f:Hide() end end
 local art=_G.MainMenuBarArtFrame
 if art then for _,r in ipairs({art:GetRegions()}) do if r:GetObjectType()=="Texture" then r:Hide() end end end
end
local function makeUnit(unit)
 local f=surface(UIParent,210,58)
 local portrait=f:CreateTexture(nil,"ARTWORK"); portrait:SetSize(44,44); portrait:SetPoint("LEFT",7,0)
 local name=label(f,15,"TOPLEFT",57,-6); name:SetWidth(145); name:SetJustifyH("LEFT"); name:SetWordWrap(false)
 local hp=CreateFrame("StatusBar",nil,f); hp:SetPoint("TOPLEFT",57,-25); hp:SetPoint("BOTTOMRIGHT",-8,14); hp:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); hp:SetStatusBarColor(.35,.63,.28)
 local bg=hp:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(.12,.15,.09,1)
 local value=label(hp,13,"CENTER",0,0)
 local power=CreateFrame("StatusBar",nil,f); power:SetPoint("TOPLEFT",hp,"BOTTOMLEFT",0,-2); power:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,6); power:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
 local click=CreateFrame("Button",nil,f,"SecureUnitButtonTemplate"); click:SetAllPoints(); click:RegisterForClicks("AnyUp"); click:SetAttribute("unit",unit); click:SetAttribute("*type1","target"); click:SetAttribute("*type2","togglemenu")
 -- Native context menus are retained via the original unit frames.
 f.unit=unit; f.portrait=portrait; f.name=name; f.hp=hp; f.value=value; f.power=power
 return f
end
local function updateUnit(f)
 if not f then return end
 local u=f.unit
 if not UnitExists(u) then if not InCombatLockdown() then f:Hide() end; return end
 if not InCombatLockdown() then f:Show() end
 local function readable(v) return not issecretvalue or not issecretvalue(v) end
 local n=UnitName(u); if readable(n) then f.name:SetText(n or "") end
 SetPortraitTexture(f.portrait,u)
 local h,m=UnitHealth(u),UnitHealthMax(u)
 if readable(h) and readable(m) then f.hp:SetMinMaxValues(0,math.max(1,m)); f.hp:SetValue(h); f.value:SetText(h.." / "..m) end
 local p,pm=UnitPower(u),UnitPowerMax(u)
 if readable(p) and readable(pm) then f.power:SetMinMaxValues(0,math.max(1,pm)); f.power:SetValue(p) end
 local _,token=UnitPowerType(u); local c=PowerBarColor and PowerBarColor[token]; if c then f.power:SetStatusBarColor(c.r,c.g,c.b) end
end
local function groupLayout()
 local g,t=EvergreenGroup,EvergreenTank
 if not g or not g:IsShown() then return end
 local raid=(IsInRaid and IsInRaid()) or g:GetWidth()>400
 if raid then move(g,"BOTTOM",dock,"TOP",0,70)
 else move(g,"LEFT",UIParent,"CENTER",UIParent:GetWidth()*.13,25) end
 if t then move(t,"BOTTOM",g,"TOP",0,8) end
end
local function layout()
 if not dock or InCombatLockdown() then return end
 safe("actions",function()
  hideArt(); bar("ActionButton",8,10); bar("MultiBarBottomLeftButton",47,10); bar("MultiBarBottomRightButton",8,482)
  -- Existing right-side bars remain accessible in their native locations.
  if StanceBarFrame then move(StanceBarFrame,"BOTTOMLEFT",dock,"TOPLEFT",8,5) end
  if PetActionBarFrame then move(PetActionBarFrame,"BOTTOMRIGHT",dock,"TOPRIGHT",-8,5) end
 end)
 safe("units",function()
  move(player,"BOTTOMLEFT",dock,"TOPLEFT",0,45); move(target,"BOTTOMRIGHT",dock,"TOPRIGHT",0,45)
  updateUnit(player); updateUnit(target)
 end)
 safe("group",groupLayout)
end
local function apply()
 dock=surface(UIParent,960,92); dock:SetPoint("BOTTOM",UIParent,"BOTTOM",0,12); dock:SetFrameStrata("BACKGROUND")
 safe("unit frames",function()
  player=makeUnit("player"); target=makeUnit("target")
  -- Keep original frames available until replacement context menus and combat behavior are verified.
 end)
 safe("chat",function()
  local f=ChatFrame1
  if f then
   move(f,"BOTTOMLEFT",UIParent,"BOTTOMLEFT",20,120)
   for i=1,NUM_CHAT_WINDOWS or 10 do local c=_G["ChatFrame"..i]; if c then local _,s,flags=c:GetFont(); c:SetFont(U.face,math.max(s or 14,14),flags) end end
  end
 end)
 safe("inventory",function()
  bagButton=CreateFrame("Button",nil,UIParent,"UIPanelButtonTemplate"); bagButton:SetSize(100,28); bagButton:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-20,16); bagButton:SetText("Inventory"); U.button(bagButton)
  bagButton:SetScript("OnClick",function() if ToggleAllBags then ToggleAllBags() elseif OpenAllBags then OpenAllBags() end end)
 end)
 safe("map",function() if MinimapBorder then MinimapBorder:SetVertexColor(.76,.65,.43) end end)
 layout()
 if EvergreenGroup then EvergreenGroup:HookScript("OnSizeChanged",function() if not InCombatLockdown() then safe("group",groupLayout) end end) end
end
E:RegisterEvent("PLAYER_LOGIN"); E:RegisterEvent("PLAYER_ENTERING_WORLD"); E:RegisterEvent("GROUP_ROSTER_UPDATE"); E:RegisterEvent("PLAYER_REGEN_ENABLED"); E:RegisterEvent("PLAYER_TARGET_CHANGED"); E:RegisterEvent("UNIT_HEALTH"); E:RegisterEvent("UNIT_POWER_UPDATE"); E:RegisterEvent("UNIT_MAXHEALTH"); E:RegisterEvent("UNIT_DISPLAYPOWER")
E:SetScript("OnEvent",function(_,event,unit)
 if event=="PLAYER_LOGIN" then
  SLASH_EVERGREENUI1="/egui"; SlashCmdList.EVERGREENUI=function()
   if InCombatLockdown() then print("Evergreen UI: leave combat first."); return end
   EvergreenDB=EvergreenDB or {}; EvergreenDB.fullUI=not EvergreenDB.fullUI; ReloadUI()
  end
  if EvergreenDB and EvergreenDB.fullUI then apply() end
 elseif EvergreenDB and EvergreenDB.fullUI then
  if event=="PLAYER_TARGET_CHANGED" or event:sub(1,5)=="UNIT_" then
   if not unit or unit=="player" then safe("player",function() updateUnit(player) end) end
   if not unit or unit=="target" then safe("target",function() updateUnit(target) end) end
  else layout() end
 end
end)
