-- Optional native UI composition. Reload restores original Blizzard layout when disabled.
local U=EvergreenUI
local E=CreateFrame("Frame")
local panels={}
local function safe(f,fn)
 if f then local ok,err=pcall(fn,f); if not ok then print("Evergreen UI: "..tostring(err)) end end
end
local function plate(key,parent,title)
 if panels[key] then return panels[key] end
 local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 f:EnableMouse(false); f:SetFrameLevel(math.max(0,parent:GetFrameLevel()-1))
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
 f:SetBackdropColor(.075,.085,.065,.94); f:SetBackdropBorderColor(.52,.46,.32,1)
 local grain=f:CreateTexture(nil,"BACKGROUND",nil,1); grain:SetPoint("TOPLEFT",4,-4); grain:SetPoint("BOTTOMRIGHT",-4,4); grain:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background"); grain:SetVertexColor(.48,.49,.37,.7)
 if title then local t=f:CreateFontString(nil,"ARTWORK"); U.ink(t,15,"heading"); t:SetPoint("TOPLEFT",10,-7); t:SetText(title) end
 panels[key]=f; return f
end
local function surround(key,anchor,title,pad)
 if not anchor then return end
 local f=plate(key,anchor,title); f:ClearAllPoints(); f:SetPoint("TOPLEFT",anchor,"TOPLEFT",-pad,title and 25 or pad); f:SetPoint("BOTTOMRIGHT",anchor,"BOTTOMRIGHT",pad,-pad)
end
local function tintFont(f,size)
 if f and f.GetFont then U.ink(f,size,"body") end
end
local function buttons(prefix,n)
 for i=1,n do safe(_G[prefix..i],function(b)
  local icon=b.icon or _G[b:GetName().."Icon"]
  local normal=b:GetNormalTexture()
  if normal then normal:SetVertexColor(.72,.64,.43) end
  if icon then
   local rim=b:CreateTexture(nil,"BACKGROUND",nil,-1); rim:SetPoint("TOPLEFT",-2,2); rim:SetPoint("BOTTOMRIGHT",2,-2); rim:SetColorTexture(.18,.15,.09,1)
  end
  tintFont(b.HotKey or _G[b:GetName().."HotKey"],12)
  tintFont(b.Count or _G[b:GetName().."Count"],12)
 end) end
end
local function groupLayout()
 if InCombatLockdown() then return end
 local g,t=EvergreenGroup,EvergreenTank
 if not g or not g:IsShown() then return end
 local raid=IsInRaid and IsInRaid()
 -- Preview layout also uses the actual group width.
 raid=raid or g:GetWidth()>400
 g:ClearAllPoints()
 if raid then
  g:SetPoint("BOTTOM",UIParent,"BOTTOM",0,205)
 else
  g:SetPoint("RIGHT",UIParent,"CENTER",UIParent:GetWidth()*.24,20)
 end
 if t then t:ClearAllPoints(); t:SetPoint("BOTTOM",g,"TOP",0,8) end
end
local function layout()
 if InCombatLockdown() then return end
 groupLayout()
end
local function apply()
 if not EvergreenDB or not EvergreenDB.fullUI then return end
 for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton","MultiBarRightButton","MultiBarLeftButton","StanceButton","PetActionButton"}) do buttons(prefix,12) end
 safe(ChatFrame1,function(f) surround("chat",f,"Communications",8) end)
 safe(Minimap,function(f)
  local border=_G.MinimapBorder; if border then border:SetVertexColor(.72,.64,.43) end
 end)
 for _,name in ipairs({"PlayerFrame","TargetFrame","FocusFrame"}) do safe(_G[name],function(f)
  local texture=_G[name.."Texture"] or (f.TargetFrameContainer and f.TargetFrameContainer.FrameTexture)
  if texture and texture.SetVertexColor then texture:SetVertexColor(.77,.70,.49) end
 end) end
 safe(ObjectiveTrackerFrame,function(f) surround("quests",f,nil,5) end)
 for i=1,NUM_CHAT_WINDOWS or 10 do safe(_G["ChatFrame"..i],function(f)
  local face,size,flags=f:GetFont(); if face and size then f:SetFont(U.face,math.max(size,14),flags) end
 end) end
 safe(_G.MainMenuBar,function(f)
  local art=_G.MainMenuBarArtFrame
  if art then for _,r in ipairs({art:GetRegions()}) do if r:GetObjectType()=="Texture" then r:SetVertexColor(.72,.66,.47) end end end
 end)
 layout()
 -- Existing roster updates can reset anchors; apply after size changes, outside combat.
 if EvergreenGroup then EvergreenGroup:HookScript("OnSizeChanged",function() if not InCombatLockdown() then groupLayout() end end) end
end
E:RegisterEvent("PLAYER_LOGIN"); E:RegisterEvent("PLAYER_ENTERING_WORLD"); E:RegisterEvent("GROUP_ROSTER_UPDATE"); E:RegisterEvent("PLAYER_REGEN_ENABLED")
E:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_LOGIN" then
  SLASH_EVERGREENUI1="/egui"
  SlashCmdList.EVERGREENUI=function()
   if InCombatLockdown() then print("Evergreen UI: leave combat first."); return end
   EvergreenDB=EvergreenDB or {}; EvergreenDB.fullUI=not EvergreenDB.fullUI; ReloadUI()
  end
  if EvergreenDB and EvergreenDB.fullUI then apply() end
 elseif EvergreenDB and EvergreenDB.fullUI then layout() end
end)
