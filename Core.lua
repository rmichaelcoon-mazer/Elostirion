local E = CreateFrame('Frame')
local db, panel, settings, tank, pending
local rows, selectors, previews = {}, {}, {}
local previewMode=false
local activeLayout, groupHeader, resizeHandle, resizing
local function layoutKey() return (previewMode=="raid" or (not previewMode and IsInRaid and IsInRaid())) and "raid" or "party" end
local tankHeader, tankResize, tankPreview, tankDrag
local lastError
local configureAuras, configureHots, previewEffects
local function secret(v) return issecretvalue and issecretvalue(v) end
-- Forecast only explicitly identified, successful personal casts. Never inspect secret values.
local hotForecast,hotPending,hotInfo={},{},{}
local hotDebug=false
local function hotLog(...) if hotDebug then print('Elo HoT:',...) end end
local function readable(v) if secret(v) then return '[restricted]' end; return tostring(v) end
local function loadHot(id)
 if secret(id) or type(id)~="number" or not C_Spell then return end
 local info=C_Spell.GetSpellInfo(id)
 if not info or secret(info.name) then return end
 local name=info.name
 if name~="Rejuvenation" and name~="Regrowth" then return end
 if C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
 local desc=C_Spell.GetSpellDescription(id)
 if secret(desc) or type(desc)~="string" then return end
 local amount,duration
 for n,d in desc:gmatch("([%d,]+)[%a%s]-over%s+(%d+)%s+sec") do amount=tonumber((n:gsub(",",""))); duration=tonumber(d) end
 if amount and duration and amount>0 and duration>0 then
  hotInfo[id]={amount=amount,duration=duration,kind=name}; return hotInfo[id]
 end
end
local function cacheHotInfo()
 for _,id in ipairs({774,1058,1430,2090,2091,3627,8910,9839,9840,9841,25299,8936,8938,8939,8940,8941,9750,9856,9857,9858}) do pcall(loadHot,id) end
end
local latestCast
local function hotEvent(event,unit,target,cast,id)
 if secret(unit) or unit~="player" then return end
 if event=="UNIT_SPELLCAST_SENT" then
  local name=not secret(target) and type(target)=="string" and target~="" and target or nil
  if not name then
   local friendly=UnitIsFriend("player","mouseover")
   if not secret(friendly) and friendly then local n=UnitName("mouseover"); if not secret(n) then name=n end end
  end
  latestCast={target=name,time=GetTime(),id=not secret(id) and id or nil}
  if not secret(cast) and type(cast)=="string" then hotPending[cast]=latestCast end
  hotLog("sent",name or "target unavailable",readable(id))
 else
  if secret(cast) or type(cast)~="number" then return end
  local p=not secret(target) and type(target)=="string" and hotPending[target] or nil
  if not p then p=latestCast end
  latestCast=nil
  if not secret(target) and type(target)=="string" then hotPending[target]=nil end
  if not p or not p.target or (p.id and p.id~=cast) or GetTime()-p.time>10 then return end
  local ok,info=pcall(loadHot,cast); info=ok and info or hotInfo[cast]
  if not info then hotLog("no readable spell estimate",cast); return end
  local name=p.target:match("^([^%-]+)") or p.target
  hotForecast[name]=hotForecast[name] or {}
  hotForecast[name][info.kind]={amount=info.amount,duration=info.duration,expires=GetTime()+info.duration}
  hotLog("forecast recorded",name,info.amount,info.duration)
 end
end
local mods = {'','shift-','ctrl-','alt-'}
local buttons = {'Left','Middle','Right'}
local function combat() return InCombatLockdown and InCombatLockdown() end
local function say(s) print('|cffd8bd80Elostirion:|r '..s) end
local function font(parent, size)
 local f=parent:CreateFontString(nil,'OVERLAY',size or 'GameFontNormalSmall'); return f
end
local function backdrop(f)
 if f.SetBackdrop then f:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=12,insets={left=3,right=3,top=3,bottom=3}}); f:SetBackdropColor(0.08,0.07,0.05,0.95) end
end
local function frame(name,parent,template)
 return CreateFrame('Frame',name,parent,template or (BackdropTemplateMixin and 'BackdropTemplate' or nil))
end
local function movable(f,key,handle)
 f:SetMovable(true); f:SetClampedToScreen(true); handle:EnableMouse(true); handle:RegisterForDrag('LeftButton')
 handle:SetScript('OnDragStart',function() if not db.locked and not combat() then f:StartMoving() end end)
 handle:SetScript('OnDragStop',function() f:StopMovingOrSizing(); local p,_,rp,x,y=f:GetPoint(); db[key=="groupPos" and (activeLayout=="raid" and "raidPos" or "groupPos") or key]={p,rp,x,y} end)
 local p=db[key]; f:SetPoint(p[1],UIParent,p[2],p[3],p[4])
end
local function bar(parent,r,g,b)
 local f=CreateFrame('StatusBar',nil,parent); f:SetStatusBarTexture('Interface\\Buttons\\WHITE8X8'); f:SetStatusBarColor(r,g,b); f:SetMinMaxValues(0,1); f:SetValue(0); return f
end
local function classTint(b, class)
 if b.dark then
  b.hp:SetStatusBarColor(.22,.65,.12)
  local coords=CLASS_ICON_TCOORDS and class and CLASS_ICON_TCOORDS[class]
  if coords then b.classIcon:SetTexCoord(unpack(coords)); b.classIcon:Show() else b.classIcon:Hide() end
  return
 end
 local c=class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
 if c then b.hp:SetStatusBarColor(.08+c.r*.72,.08+c.g*.72,.08+c.b*.72) else b.hp:SetStatusBarColor(.32,.40,.34) end
end
local function powerTint(b,c)
 if c then b.power:SetStatusBarColor(.08+c.r*.65,.08+c.g*.65,.08+c.b*.65) end
end
local function roleIcon(b,role)
 if role=='TANK' or role=='T' then b.role:SetAtlas('roleicon-tiny-tank'); b.role:Show()
 elseif role=='HEALER' or role=='H' then b.role:SetAtlas('roleicon-tiny-healer'); b.role:Show()
 else b.role:Hide() end
 if b.dark then return end
 b.nameText:ClearAllPoints(); b.nameText:SetPoint('LEFT',b.role:IsShown() and 19 or 4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0)
end
local function unitButton(parent,name,fake)
 local b=CreateFrame('Button',name,parent,not fake and 'SecureUnitButtonTemplate' or nil); b:RegisterForClicks('AnyUp'); if not fake then b:SetAttribute('useOnKeyDown',false) end; b:SetFrameLevel(parent:GetFrameLevel()+2)
 b.bg=b:CreateTexture(nil,"BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(.025,.025,.025,1)
 b.hp=bar(b,.32,.40,.34); b.hp:SetPoint('TOPLEFT',1,-1); b.hp:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,9); b.hp:SetFrameLevel(b:GetFrameLevel()+1); local empty=b.hp:CreateTexture(nil,'BACKGROUND'); empty:SetAllPoints(); empty:SetColorTexture(.19,.18,.17,1)
 b.incoming=b.hp:CreateTexture(nil,'ARTWORK'); b.incoming:SetColorTexture(.35,.85,1,.95); b.incoming:Hide()
 b.power=bar(b,.2,.45,.95); b.power:SetPoint('BOTTOMLEFT',1,1); b.power:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,1); b.power:SetHeight(7); b.power:SetFrameLevel(b:GetFrameLevel()+2); local emptyPower=b.power:CreateTexture(nil,'BACKGROUND'); emptyPower:SetAllPoints(); emptyPower:SetColorTexture(.14,.14,.14,1)
 b.labels=CreateFrame("Frame",nil,b); b.labels:SetAllPoints(b.hp); b.labels:SetFrameLevel(b:GetFrameLevel()+5); b.labels:EnableMouse(false)
 b.nameText=font(b.labels,"GameFontHighlight"); b.nameText:SetPoint('LEFT',4,0); b.nameText:SetJustifyH('LEFT')
 b.value=font(b.labels,'GameFontHighlightSmall'); b.value:SetPoint('RIGHT',-5,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-5,0); b.nameText:SetWordWrap(false); b.nameText:SetTextColor(1,1,1); b.value:SetTextColor(1,1,1)
 for _,label in ipairs({b.nameText,b.value}) do
  local face,size=label:GetFont(); if face then label:SetFont(face,math.max(size+2,12),'') end
  label:SetShadowColor(0,0,0,0.85); label:SetShadowOffset(1,-1)
 end
 b.role=b.labels:CreateTexture(nil,"OVERLAY"); b.role:SetSize(14,14); b.role:SetPoint("LEFT",3,0); b.role:Hide()
 b.icons={}; for i=1,4 do local t=b.hp:CreateTexture(nil,'OVERLAY',nil,7); t:SetSize(15,15); t:SetPoint('TOPRIGHT',b,'TOPRIGHT',-3-(i-1)*17, -3); t:Hide(); b.icons[i]=t end
 if not fake and CreateUnitHealPredictionCalculator and UnitGetDetailedHealPrediction then
  local ok,calc=pcall(CreateUnitHealPredictionCalculator)
  if ok and calc then
   local ready=pcall(function() calc:SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MissingHealth); calc:SetIncomingHealOverflowPercent(1) end)
   if ready then b.calc=calc; b.pred=bar(b,.35,.85,1); b.pred:EnableMouse(false); b.pred:SetFrameLevel(b.hp:GetFrameLevel()+1); b.pred:Hide() end
  end
 end
 if not fake then
  b.forecast=bar(b.hp,.85,.70,.38); b.forecast:EnableMouse(false); b.forecast:SetFrameLevel(b.hp:GetFrameLevel()+2); b.forecast:Hide()
  local stripe=b.forecast:CreateTexture(nil,"OVERLAY"); stripe:SetColorTexture(.25,.18,.08,.85); stripe:SetPoint("LEFT",b.forecast:GetStatusBarTexture(),"LEFT"); stripe:SetPoint("RIGHT",b.forecast:GetStatusBarTexture(),"RIGHT"); stripe:SetHeight(2); stripe:SetPoint("TOP",b.forecast:GetStatusBarTexture(),"TOP",0,-2)
  b.hp:SetClipsChildren(true)
 end
 b.classIcon=b:CreateTexture(nil,'ARTWORK'); b.classIcon:SetTexture('Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES'); b.classIcon:Hide()
 b.trim=frame(nil,b); b.trim:SetAllPoints(); b.trim:SetFrameLevel(b:GetFrameLevel()+4); b.trim:EnableMouse(false); b.trim:Hide()
 if b.trim.SetBackdrop then b.trim:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=10}); b.trim:SetBackdropBorderColor(.75,.65,.47,1) end
 return b
end
local function styleRow(b,dark,raid,width,height)
 b.dark=dark
 local icon=math.min(height-6,raid and 24 or 36)
 local left=dark and icon+7 or 1
 local right=dark and 70 or 1
 -- Reserve a separate effect lane inside the row footprint.
 b.hp:ClearAllPoints(); b.hp:SetPoint('TOPLEFT',left,dark and -math.floor(height*.38) or -1); b.hp:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-right,dark and 10 or 9)
 b.power:ClearAllPoints(); b.power:SetPoint('BOTTOMLEFT',left,2); b.power:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-right,2); b.power:SetHeight(dark and 5 or 7)
 local tex=dark and 'Interface\\TargetingFrame\\UI-StatusBar' or 'Interface\\Buttons\\WHITE8X8'
 b.hp:SetStatusBarTexture(tex); b.power:SetStatusBarTexture(tex)
 b.trim:SetShown(dark); b.classIcon:SetShown(dark); b.classIcon:ClearAllPoints(); b.classIcon:SetPoint('LEFT',3,0); b.classIcon:SetSize(icon,icon)
 b.labels:ClearAllPoints(); b.labels:SetAllPoints(b.hp)
 b.nameText:ClearAllPoints(); b.value:ClearAllPoints(); b.role:ClearAllPoints()
 if dark then
  b.nameText:SetPoint('BOTTOMLEFT',b.hp,'TOPLEFT',1,2); b.nameText:SetPoint('RIGHT',b.hp,'RIGHT',-15,0)
  b.value:SetPoint('CENTER',b.hp,'CENTER'); b.role:SetPoint('BOTTOMRIGHT',b.hp,'TOPRIGHT',0,1)
 else
  b.nameText:SetPoint('LEFT',4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0); b.value:SetPoint('RIGHT',-5,0); b.role:SetPoint('LEFT',3,0)
 end
 for _,a in ipairs({b.auras or false,b.hots or false}) do if a then a:ClearAllPoints(); if a==b.auras then a:SetPoint('TOPRIGHT',b,'TOPRIGHT',-2,-2) else a:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3,dark and 2 or 9) end end end
end
local function spells()
 local out,seen={},{}; local book=BOOKTYPE_SPELL or 'spell'
 local function add(name,rank,id,passive,helpful)
  if name and not passive and helpful then
   local label=name..((rank and rank~='') and '('..rank..')' or '')
   for _,v in ipairs({name,label}) do if not seen[v] then seen[v]=true; out[#out+1]=v end end
  end
 end
 if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
  local bank=Enum.SpellBookSpellBank.Player
  for tab=1,C_SpellBook.GetNumSpellBookSkillLines() do
   local line=C_SpellBook.GetSpellBookSkillLineInfo(tab)
   if line then for i=line.itemIndexOffset+1,line.itemIndexOffset+line.numSpellBookItems do
    local info=C_SpellBook.GetSpellBookItemInfo(i,bank)
    if info then
     local name,rank=C_SpellBook.GetSpellBookItemName(i,bank)
     local id=info.spellID or info.actionID
     local passive=C_SpellBook.IsSpellBookItemPassive and C_SpellBook.IsSpellBookItemPassive(i,bank)
     if not passive and C_Spell and C_Spell.IsSpellPassive and id then passive=C_Spell.IsSpellPassive(id) end
     local helpful=C_SpellBook.IsSpellBookItemHelpful and C_SpellBook.IsSpellBookItemHelpful(i,bank)
     local fn=C_Spell and (C_Spell.IsSpellHelpful or C_Spell.IsHelpfulSpell) or IsHelpfulSpell
     if not helpful and fn and id then helpful=fn(id) end
     if not helpful and fn and name then helpful=fn(name) end
     add(name,rank,id,passive,helpful)
    end
   end end
  end
 elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
  for tab=1,GetNumSpellTabs() do local _,_,offset,count=GetSpellTabInfo(tab); for i=offset+1,offset+count do
   local name,rank=GetSpellBookItemName(i,book); local passive=IsPassiveSpell and IsPassiveSpell(i,book); local helpful=IsHelpfulSpell and IsHelpfulSpell(i,book)
   add(name,rank,nil,passive,helpful)
  end end
 end
 table.sort(out); return out
end
-- Learned spell names, not cooldowns or current mana, determine dispel capability.
local dispelSpells={['Cure Disease']={'Disease'},['Abolish Disease']={'Disease'},['Dispel Magic']={'Magic'},['Purify']={'Disease','Poison'},['Cleanse']={'Disease','Poison','Magic'},['Cure Poison']={'Poison'},['Abolish Poison']={'Poison'},['Remove Curse']={'Curse'},['Remove Lesser Curse']={'Curse'}}
local function dispelTypes()
 local types={}; for _,name in ipairs(spells()) do for _,kind in ipairs(dispelSpells[name] or {}) do types[kind]=true end end; return types
end
configureAuras=function(b,u,types)
 if not u or not next(types) then if b.auras then b.auras:Hide() end; return end
 local ok,err=pcall(function()
  local c=b.auras
  if not c then
   c=CreateFrame('AuraContainer',nil,b,'CustomAuraContainerTemplate'); b.auras=c; c:Hide()
   c:SetPoint('TOPRIGHT',b,'TOPRIGHT',-2,-2); c:SetFrameLevel(b:GetFrameLevel()+10)
   if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
   if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
   if c.SetFlowLayoutAnchorPoint then c:SetFlowLayoutAnchorPoint('BOTTOMRIGHT') end
   if c.SetFlowLayoutGrowthDirection and AnchorUtil and AnchorUtil.FlowDirection then c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left,AnchorUtil.FlowDirection.Up) end
  end
  c:SetUnit(u)
  if not b.auraReady then
   for _,kind in ipairs({'Poison','Curse','Disease','Magic'}) do
    if types[kind] then
     c:AddAuraGroup('eloDispel'..kind,'HARMFUL',{maxFrameCount=1,layout={elementWidth=18,elementHeight=18,elementSpacing=2,lineSpacing=1,groupSpacing=2},candidateFilters={includeDispelTypes={[kind]=true}},initializeFrame=function(btn)
      btn:SetSize(18,18); if btn.SetMouseClickEnabled then btn:SetMouseClickEnabled(false) end; if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
      if not btn.eloIcon then btn.eloIcon=btn:CreateTexture(nil,'ARTWORK'); btn.eloIcon:SetAllPoints(); btn.eloIcon:SetAlpha(0) end; btn:SetIcon(btn.eloIcon)
      if not btn.eloDispelLabel then
       local bg=btn:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.12,.12,.12,1)
       local t=btn:CreateFontString(nil,'OVERLAY','GameFontNormal'); t:SetPoint('CENTER'); t:SetText(kind:sub(1,1)); t:SetTextColor(1,.9,.65); btn.eloDispelLabel=t
      end
     end})
    end
   end
   b.auraReady=true
  end
  c:SetEnabled(true); c:Show()
 end)
 if not ok then if b.auras then b.auras:Hide() end; if not b.auraFailed then b.auraFailed=true; say('Dispel display: '..tostring(err)) end end
end
-- Native aura filtering and duration binding avoid arithmetic on secret values.
local hotRanks={139,6074,6075,6076,6077,6078,10927,10928,10929,25315,774,1058,1430,2090,2091,3627,8910,9839,9840,9841,25299,8936,8938,8939,8940,8941,9750,9856,9857,9858,740,8918,9862,9863,33763,48438,61295}
local hotIDs={}; for _,id in ipairs(hotRanks) do hotIDs[id]=true end
configureHots=function(b,u)
 if not u then if b.hots then b.hots:Hide() end; return end
 local ok,err=pcall(function()
  local c=b.hots
  if not c then
   c=CreateFrame('AuraContainer',nil,b,'CustomAuraContainerTemplate'); b.hots=c; c:Hide()
   c:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3,b.dark and 2 or 9); c:SetFrameLevel(b:GetFrameLevel()+12)
   if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
   if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
   if c.SetFlowLayoutAnchorPoint then c:SetFlowLayoutAnchorPoint('BOTTOMRIGHT') end
   if c.SetFlowLayoutGrowthDirection and AnchorUtil and AnchorUtil.FlowDirection then c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left,AnchorUtil.FlowDirection.Up) end
  end
  c:SetUnit(u)
  if not b.hotReady then
   c:AddAuraGroup('eloHot','HELPFUL|PLAYER',{maxFrameCount=4,layout={elementWidth=16,elementHeight=26,elementSpacing=1,lineSpacing=1,groupSpacing=0},candidateFilters={includeSpellIDs=hotIDs},initializeFrame=function(btn)
    btn:SetSize(16,16)
    if btn.SetMouseClickEnabled then btn:SetMouseClickEnabled(false) end
    if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
    if not btn.eloHotIcon then btn.eloHotIcon=btn:CreateTexture(nil,'ARTWORK'); btn.eloHotIcon:SetAllPoints() end
    btn:SetIcon(btn.eloHotIcon)
    if btn.SetDurationCooldown and not btn.eloHotCD then
     local cd=CreateFrame('Cooldown',nil,btn,'CooldownFrameTemplate'); cd:SetPoint('TOP',btn,'BOTTOM',0,0); cd:SetSize(16,10); cd:SetReverse(true); cd:SetDrawEdge(false); if cd.SetDrawSwipe then cd:SetDrawSwipe(false) end; if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
     btn:SetDurationCooldown(cd); btn.eloHotCD=cd
    end
   end}); b.hotReady=true
  end
  c:SetEnabled(true); c:Show()
 end)
 if not ok then if b.hots then b.hots:Hide() end; if b.hotError~=err then b.hotError=err; say('HoT display: '..tostring(err)) end end
end
previewEffects=function(b,i,h)
 if not b.previewHots then
  b.previewHots={}
  for j=1,2 do
   local f=CreateFrame('Frame',nil,b); f:SetSize(16,16); f:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3-(j-1)*17,9); f:SetFrameLevel(b:GetFrameLevel()+12); f:EnableMouse(false)
   local t=f:CreateTexture(nil,'ARTWORK'); t:SetAllPoints(); t:SetTexture(j==1 and 'Interface\\Icons\\Spell_Holy_Renew' or 'Interface\\Icons\\Spell_Nature_Rejuvenation')
   local cd=CreateFrame('Cooldown',nil,f,'CooldownFrameTemplate'); cd:SetAllPoints(); cd:SetReverse(true); cd:SetDrawEdge(false); if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end; f.cd=cd; b.previewHots[j]=f
  end
 end
 for j,f in ipairs(b.previewHots) do f:ClearAllPoints(); f:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3-(j-1)*17,b.dark and 2 or 9); if i%3==2 and j==1 or i%5==3 then f:Show(); f.cd:SetCooldown(GetTime()-j*3,15) else f:Hide() end end
 b.incoming:Hide(); if i%3==2 and h<1 then local w=b.hp:GetWidth(); b.incoming:ClearAllPoints(); b.incoming:SetPoint('LEFT',b.hp,'LEFT',w*h,0); b.incoming:SetHeight(b.hp:GetHeight()); b.incoming:SetWidth(w*math.min(.22,1-h)); b.incoming:Show() end
 for j,t in ipairs(b.icons) do t:Hide(); if i%5==3 and j<=2 then t:ClearAllPoints(); t:SetPoint('TOPRIGHT',b,'TOPRIGHT',-3-(j-1)*16,-2); t:SetTexture(j==1 and 'Interface\\Icons\\Spell_Shadow_CurseOfTounges' or 'Interface\\Icons\\Spell_Nature_NullifyDisease'); t:Show() end end
end
local function bind(b)
 for _,m in ipairs(mods) do for i=1,3 do
  local k=m..i; local v=db.bindings[k]; local n=({1,3,2})[i]
  for _,attr in ipairs({'type','spell','helpbutton','harmbutton','type-target','macrotext'}) do b:SetAttribute(m..attr..n,nil) end
  if v=='Target unit' then
   b:SetAttribute(m..'helpbutton'..n,'target'..n)
   b:SetAttribute(m..'harmbutton'..n,'target'..n)
   b:SetAttribute(m..'type'..n,'target')
   b:SetAttribute(m..'type-target'..n,'target')
  elseif v=='Set Focus' then b:SetAttribute(m..'type'..n,'focus')
  elseif v=='Clear Focus' then b:SetAttribute(m..'type'..n,'macro'); b:SetAttribute(m..'macrotext'..n,'/clearfocus')
  elseif v=='Unit menu' then b:SetAttribute(m..'type'..n,'togglemenu')
  elseif v and v~='Unassigned' then b:SetAttribute(m..'type'..n,'spell'); b:SetAttribute(m..'spell'..n,v) end
 end end
end
-- Keep native event handlers and visibility state intact while hiding their parent.
local hiddenParent, originalParents = nil, {}
local function applyBlizzardFrames()
 if not db or combat() then return end
 if not hiddenParent then hiddenParent=CreateFrame('Frame',nil,UIParent); hiddenParent:Hide() end
 local party={'PartyFrame','CompactPartyFrame','PartyMemberFrame1','PartyMemberFrame2','PartyMemberFrame3','PartyMemberFrame4'}
 local raid={'CompactRaidFrameContainer'}
 local function apply(names,hide)
  for _,name in ipairs(names) do
   local f=_G[name]
   if f then
    if hide and not originalParents[f] then
     local parent=f:GetParent()
     local ok,err=pcall(f.SetParent,f,hiddenParent)
     if ok then originalParents[f]=parent else say('Could not hide '..name..': '..tostring(err)) end
    elseif not hide and originalParents[f] then
     local ok,err=pcall(f.SetParent,f,originalParents[f])
     if ok then originalParents[f]=nil else say('Could not restore '..name..': '..tostring(err)) end
    end
   end
  end
 end
 apply(party,db.enabled and db.hideBlizzardParty)
 apply(raid,db.enabled and db.hideBlizzardRaid)
end

local function roster()
 if combat() then pending=true; return end
 local mode=layoutKey(); local raid=mode=='raid'; local width=raid and db.raidWidth or db.width; local height=raid and db.raidHeight or db.height; local dark=db.darkWarcraft; if dark then width=raid and db.darkRaidWidth or db.darkWidth; height=raid and db.darkRaidHeight or db.darkHeight end
 if activeLayout~=mode then local p=db[raid and 'raidPos' or 'groupPos']; panel:ClearAllPoints(); panel:SetPoint(p[1],UIParent,p[2],p[3],p[4]); activeLayout=mode end
 local top=db.locked and 4 or 24; groupHeader:SetShown(not db.locked); if panel.SetBackdropColor then panel:SetBackdropColor(.08,.07,.05,db.locked and 0 or .95); panel:SetBackdropBorderColor(1,1,1,db.locked and 0 or 1) end
 local units={}; if IsInRaid and IsInRaid() then for i=1,GetNumGroupMembers() do units[#units+1]='raid'..i end else units[1]='player'; for i=1,4 do if UnitExists('party'..i) then units[#units+1]='party'..i end end end
 local types=dispelTypes()
 if previewMode then units={} end
 for i,b in ipairs(rows) do local u=units[i]; b.unit=u; b:SetAttribute('unit',u); bind(b); b:ClearAllPoints(); local col=math.floor((i-1)/5); local row=(i-1)%5; b:SetPoint('TOPLEFT',panel,'TOPLEFT',5+col*(width+7),-top-row*(height+1)); b:SetSize(width,height); styleRow(b,dark,raid,width,height); if u then b.nameText:SetText(UnitName(u) or u); b.hp:SetValue(1); b:Show() else b:Hide() end; configureAuras(b,u,types); configureHots(b,u) end
 for i,b in ipairs(previews) do
  local col=math.floor((i-1)/5); local row=(i-1)%5
  b:ClearAllPoints(); b:SetPoint('TOPLEFT',panel,'TOPLEFT',5+col*(width+7),-top-row*(height+1)); b:SetSize(width,height); styleRow(b,dark,raid,width,height)
  if previewMode and i<=(raid and 40 or 5) then
   local cast={{'Boromir','WARRIOR','RAGE','T'},{'Elrond','PRIEST','MANA','H'},{'Legolas','HUNTER','MANA',''},{'Mithrandir','MAGE','MANA',''},{'Gimli','WARRIOR','RAGE',''},{'Glorfindel','PALADIN','MANA','T'},{'Aiwendil','DRUID','MANA','H'},{'Beorn','DRUID','ENERGY',''},{'Beren','ROGUE','ENERGY',''},{'Alatar','MAGE','MANA',''},{'Hurin','WARRIOR','RAGE','T'},{'Melian','PRIEST','MANA','H'},{'Mablung','HUNTER','MANA',''},{'Pallando','MAGE','MANA',''},{'Turin','WARRIOR','RAGE',''},{'Ecthelion','WARRIOR','RAGE','T'},{'Galadriel','PRIEST','MANA','H'},{'Beleg','HUNTER','MANA',''},{'Luthien','MAGE','MANA',''},{'Frodo','ROGUE','ENERGY',''},{'Fingolfin','WARRIOR','RAGE','T'},{'Idril','PRIEST','MANA','H'},{'Haldir','HUNTER','MANA',''},{'Curunir','MAGE','MANA',''},{'Samwise','ROGUE','ENERGY',''},{'Elendil','PALADIN','MANA','T'},{'Arwen','PRIEST','MANA','H'},{'Faramir','HUNTER','MANA',''},{'Finrod','PALADIN','MANA',''},{'Peregrin','ROGUE','ENERGY',''},{'Thorin','WARRIOR','RAGE','T'},{'Este','PRIEST','MANA','H'},{'Bard','HUNTER','MANA',''},{'Feanor','MAGE','MANA',''},{'Meriadoc','ROGUE','ENERGY',''},{'Aragorn','PALADIN','MANA','T'},{'Yavanna','DRUID','MANA','H'},{'Orophin','HUNTER','MANA',''},{'Sauron','WARLOCK','MANA',''},{'Snaga','ROGUE','ENERGY',''}}; local p=cast[i]; local health={1,.62,.84,.37,.93,.76,.45,.98}; local j=(i-1)%8+1; classTint(b,p[2]); local color=PowerBarColor and PowerBarColor[p[3]]; powerTint(b,color); roleIcon(b,p[4]); b.nameText:SetText(p[1]); b.value:SetText(math.floor(health[j]*100)..'%'); b.hp:SetValue(health[j]); b.power:SetValue(({.8,.4,.65,.9,.55})[(i-1)%5+1]); b:Show(); previewEffects(b,i,health[j])
  else b:Hide() end
 end
 local count=previewMode and (raid and 40 or 5) or #units
 local cols=math.max(1,math.ceil(count/5)); local nr=math.max(1,math.min(5,count)); panel:SetSize(cols*width+(cols-1)*7+10,nr*height+(nr-1)+top+5); resizeHandle:SetShown(not db.locked)
 local tp=tank:GetParent(); local th=db.locked and 4 or 24
 tankHeader:SetShown(not db.locked); tankResize:SetShown(not db.locked)
 if tp.SetBackdropColor then tp:SetBackdropColor(.08,.07,.05,db.locked and 0 or .95); tp:SetBackdropBorderColor(1,1,1,db.locked and 0 or 1) end
 tank.unit='focustarget'; tank:SetAttribute('unit',tank.unit)
 tank:SetAttribute('type1','target'); tank:SetAttribute('helpbutton1','target1'); tank:SetAttribute('harmbutton1','target1'); tank:SetAttribute('type-target1','target')
 for _,b in ipairs({tank,tankPreview}) do b:ClearAllPoints(); b:SetPoint('TOPLEFT',5,-th); b:SetSize(db.tankWidth,db.tankHeight)
  b.trim:SetShown(dark); b.classIcon:Hide(); b.role:Hide(); b.power:Hide()
  b.hp:SetStatusBarTexture(dark and 'Interface\\TargetingFrame\\UI-StatusBar' or 'Interface\\Buttons\\WHITE8X8')
  b.hp:SetStatusBarColor(.58,.30,.23); b.hp:ClearAllPoints()
  b.hp:SetPoint('TOPLEFT',dark and 5 or 1,dark and -math.max(15,math.floor(db.tankHeight*.42)) or -1)
  b.hp:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',dark and -5 or -1,dark and 5 or 1)
  b.nameText:ClearAllPoints(); b.value:ClearAllPoints()
  if dark then b.nameText:SetPoint('BOTTOMLEFT',b.hp,'TOPLEFT',1,1); b.nameText:SetPoint('RIGHT',b.hp,'RIGHT',-1,0); b.value:SetPoint('CENTER',b.hp,'CENTER')
  else b.nameText:SetPoint('LEFT',4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0); b.value:SetPoint('RIGHT',-5,0) end
 end
 tp:SetSize(db.tankWidth+10,db.tankHeight+th+5)
 tank:SetShown(not previewMode); tankPreview:SetShown(not not previewMode)
 if previewMode then tankPreview.hp:SetMinMaxValues(0,1); tankPreview.hp:SetValue(.68); tankPreview.nameText:SetText('Durin’s Bane'); tankPreview.value:SetText('68%') end
 panel:SetShown(db.enabled)
 UnregisterStateDriver(tp,'visibility')
 if db.enabled and not previewMode then RegisterStateDriver(tp,'visibility','[@focus,exists] show; hide')
 else tp:SetShown(db.enabled and not not previewMode) end
 applyBlizzardFrames()
 pending=false
end
local function update(b)
 if b.forecast then b.forecast:Hide() end
 local u=b.unit; if not u or not UnitExists(u) then b.hp:SetValue(0); b.power:SetValue(0); roleIcon(b,nil); b.nameText:SetText('No target'); b.value:SetText(''); b.incoming:Hide(); if b.pred then b.pred:Hide() end; return end
 local hp,max=UnitHealth(u),UnitHealthMax(u)
 b.hp:SetMinMaxValues(0,max); b.hp:SetValue(hp)
 local power,pm=UnitPower(u),UnitPowerMax(u)
 b.power:SetMinMaxValues(0,pm); b.power:SetValue(power)
 local pt=UnitPowerType(u); local c=not secret(pt) and PowerBarColor and PowerBarColor[pt]; powerTint(b,c)
 local _,class=UnitClass(u); if not secret(class) then classTint(b,class) end
 local name=UnitName(u); local role=UnitGroupRolesAssigned and UnitGroupRolesAssigned(u)
 if not secret(name) and not secret(role) then roleIcon(b,role); b.nameText:SetText(name or '?') else roleIcon(b,nil); b.nameText:SetText(name) end
 local dead=UnitIsDeadOrGhost(u); local connected=UnitIsConnected(u)
 if not secret(connected) and connected==false then b.value:SetText('Offline')
 elseif not secret(dead) and dead then b.value:SetText('Dead')
 elseif not secret(hp) and not secret(max) and max>0 then b.value:SetText(math.floor(hp/max*100+.5)..'%')
 elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then b.value:SetFormattedText('%.0f%%',UnitHealthPercent(u,true,CurveConstants.ScaleTo100))
 else b.value:SetText('') end
 b.incoming:Hide()
 if b.pred then
  local ok,err=pcall(function()
   UnitGetDetailedHealPrediction(u,'player',b.calc)
   b.pred:ClearAllPoints(); b.pred:SetPoint('TOPLEFT',b.hp:GetStatusBarTexture(),'TOPRIGHT'); b.pred:SetSize(b.hp:GetWidth(),b.hp:GetHeight()); b.pred:SetMinMaxValues(0,b.calc:GetMaximumHealth()); local amount=b.calc:GetIncomingHeals(); b.pred:SetValue(amount); b.pred:Show()
  end)
  if not ok then b.pred:Hide(); if b.predError~=err then b.predError=err; say("Healing prediction: "..tostring(err)) end end
 end
 local inc=(not b.pred or not b.pred:IsShown()) and UnitGetIncomingHeals and UnitGetIncomingHeals(u)
 if not secret(hp) and not secret(max) and not secret(inc) and inc and inc>0 and max>0 and hp<max then
  local w=b.hp:GetWidth(); b.incoming:ClearAllPoints(); b.incoming:SetPoint('LEFT',b.hp,'LEFT',w*hp/max,0); b.incoming:SetHeight(b.hp:GetHeight()); b.incoming:SetWidth(math.max(.01,w*math.min(inc,max-hp)/max)); b.incoming:Show()
 end
 if b.forecast and not secret(name) and type(name)=="string" and not secret(dead) and not dead then
  local effects=hotForecast[name:match('^([^%-]+)') or name]; local amount=0
  if effects then for kind,e in pairs(effects) do
   local left=e.expires-GetTime()
   if left<=0 then effects[kind]=nil else amount=amount+e.amount*left/e.duration end
  end end
  if amount>0 then
   local anchor=b.pred and b.pred:IsShown() and b.pred:GetStatusBarTexture() or b.incoming:IsShown() and b.incoming or b.hp:GetStatusBarTexture()
   b.forecast:ClearAllPoints(); b.forecast:SetPoint("TOPLEFT",anchor,"TOPRIGHT"); b.forecast:SetSize(b.hp:GetWidth(),b.hp:GetHeight()); b.forecast:SetMinMaxValues(0,max); b.forecast:SetValue(amount); b.forecast:Show()
  end
 end
 local inRange=UnitInRange and UnitInRange(u); b:SetAlpha((not secret(connected) and connected==false or not secret(inRange) and inRange==false) and .5 or 1)
end
local function updateTank()
 local u=tank.unit
 if not u or not UnitExists(u) then tank.hp:SetMinMaxValues(0,1); tank.hp:SetValue(0); tank.nameText:SetText('No target'); tank.value:SetText(''); return end
 local hp,max=UnitHealth(u),UnitHealthMax(u); tank.hp:SetMinMaxValues(0,max); tank.hp:SetValue(hp); tank.nameText:SetText(UnitName(u))
 if not secret(hp) and not secret(max) and max>0 then tank.value:SetText(math.floor(hp/max*100+.5)..'%')
 elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then tank.value:SetFormattedText('%.0f%%',UnitHealthPercent(u,true,CurveConstants.ScaleTo100)) else tank.value:SetText('') end
end
function ElostirionApplySparkles()
 local getter=C_CVar and C_CVar.GetCVar or GetCVar
 local setter=C_CVar and C_CVar.SetCVar or SetCVar
 if not getter or not setter or not db then return end
 local ok,value=pcall(getter,'showQuestTrackingTooltips')
 -- Native object highlight mode, where supported by the client.
 local supported,current=pcall(getter,'outlineEngineMode')
 if supported and current~=nil then
  if db.questSparkles then
   if db.previousOutlineMode==nil then db.previousOutlineMode=current end
   pcall(setter,'outlineEngineMode','0')
  elseif db.previousOutlineMode~=nil then
   pcall(setter,'outlineEngineMode',db.previousOutlineMode)
   db.previousOutlineMode=nil
  end
 end
end
local function checkbox(parent,label,x,y,key,callback)
 local b=CreateFrame('CheckButton',nil,parent,'UICheckButtonTemplate'); b:SetPoint('TOPLEFT',x,y); b:SetChecked(db[key]); local t=font(b,'GameFontNormal'); t:SetPoint('LEFT',b,'RIGHT',2,0); t:SetText(label); b:SetScript('OnClick',function(self) if combat() then self:SetChecked(db[key]); say('Settings cannot change in combat.'); return end; db[key]=self:GetChecked() and true or false; if callback then callback() end end); return b
end
local minimapButton
local function toggleSettings()
 if settings:IsShown() then settings:Hide() else settings:Show() end
end
local function makeMinimap()
 local button=CreateFrame('Button','ElostirionMinimapButton',Minimap); minimapButton=button
 button:SetSize(32,32); button:SetFrameStrata('MEDIUM'); button:SetFrameLevel(Minimap:GetFrameLevel()+8)
 local icon=button:CreateTexture(nil,'ARTWORK'); icon:SetSize(20,20); icon:SetPoint('CENTER'); icon:SetTexture('Interface\\AddOns\\Elostirion\\Icon'); icon:SetTexCoord(.08,.92,.08,.92)
 local border=button:CreateTexture(nil,'OVERLAY'); border:SetSize(52,52); border:SetPoint('TOPLEFT'); border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
 button:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
 local function position()
  local angle=math.rad(db.minimapAngle or 225); button:ClearAllPoints(); button:SetPoint('CENTER',Minimap,'CENTER',math.cos(angle)*(Minimap:GetWidth()/2+5),math.sin(angle)*(Minimap:GetHeight()/2+5))
 end
 button:RegisterForClicks('LeftButtonUp','RightButtonUp'); button:RegisterForDrag('LeftButton'); button:SetScript('OnClick',function(_,key) if key=='RightButton' then ElostirionToggleDiscovery() else toggleSettings() end end)
 button:SetScript('OnDragStart',function(self) self.dragging=true; GameTooltip:Hide(); self:SetScript('OnUpdate',function() local x,y=GetCursorPosition(); local scale=Minimap:GetEffectiveScale(); local cx,cy=Minimap:GetCenter(); db.minimapAngle=math.deg(math.atan2(y/scale-cy,x/scale-cx)); position() end) end)
 button:SetScript('OnDragStop',function(self) self.dragging=false; self:SetScript('OnUpdate',nil) end)
 button:SetScript('OnEnter',function(self) if self.dragging then return end; GameTooltip:SetOwner(self,'ANCHOR_LEFT'); GameTooltip:AddLine('Elostirion'); GameTooltip:AddLine('Left-click: options',1,1,1); GameTooltip:AddLine('Right-click: Quest Discovery',1,1,1); GameTooltip:AddLine('Drag to reposition',.8,.8,.8); GameTooltip:Show() end)
 button:SetScript('OnLeave',function() GameTooltip:Hide() end)
 position(); button:SetShown(not db.hideMinimap)
end
local function makeSettings()
 settings=CreateFrame('Frame','ElostirionSettings',UIParent,'ButtonFrameTemplate'); settings:SetSize(780,570); settings:SetPoint('CENTER'); settings:SetFrameStrata('DIALOG'); settings:EnableMouse(true); settings:SetClampedToScreen(true); settings:Hide()
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(settings) end
 if settings.SetTitle then settings:SetTitle('Elostirion') elseif settings.TitleText then settings.TitleText:SetText('Elostirion') end
 if settings.Inset then settings.Inset:Hide() end
 settings:SetMovable(true); settings:RegisterForDrag('LeftButton'); settings:SetScript('OnDragStart',function(self) self:StartMoving() end); settings:SetScript('OnDragStop',function(self) self:StopMovingOrSizing() end)
 local nav=frame(nil,settings); nav:SetPoint('TOPLEFT',12,-35); nav:SetSize(165,485); backdrop(nav)
 local heading=font(nav,'GameFontHighlight'); heading:SetPoint('TOPLEFT',12,-12); heading:SetText('Modules')
 local pages,tabs={},{}
 local labels={'Inventory','Map','Threat','Group Frames'}
 local scroll=CreateFrame('ScrollFrame','ElostirionOptionsScroll',settings,'UIPanelScrollFrameTemplate'); scroll:SetPoint('TOPLEFT',190,-40); scroll:SetPoint('BOTTOMRIGHT',-35,48)
 local content=CreateFrame('Frame',nil,scroll); content:SetSize(545,480); scroll:SetScrollChild(content)
 local function selectTab(index)
  if CloseDropDownMenus then CloseDropDownMenus() end
  scroll:SetVerticalScroll(0)
  for i,p in ipairs(pages) do p:SetShown(i==index); tabs[i].selected:SetShown(i==index); tabs[i].label:SetTextColor(1,i==index and 1 or .82,i==index and 1 or 0) end
 end
 for i,label in ipairs(labels) do
  local index=i
  local tab=CreateFrame('Button',nil,nav); tab:SetSize(153,28); tab:SetPoint('TOPLEFT',6,-32-(i-1)*30); tabs[i]=tab
  tab.selected=tab:CreateTexture(nil,'BACKGROUND'); tab.selected:SetAllPoints(); tab.selected:SetColorTexture(.65,.48,.12,.45); tab:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight','ADD')
  tab.label=font(tab,'GameFontNormal'); tab.label:SetPoint('LEFT',10,0); tab.label:SetText(label); tab:SetScript('OnClick',function() selectTab(index) end)
  local page=CreateFrame('Frame',nil,content); page:SetAllPoints(); pages[i]=page; page:Hide()
  local title=font(page,'GameFontHighlightLarge'); title:SetPoint('TOPLEFT',20,-8); title:SetText(label)
  local line=page:CreateTexture(nil,'ARTWORK'); line:SetColorTexture(.65,.5,.3,.6); line:SetPoint('TOPLEFT',20,-30); line:SetPoint('TOPRIGHT',-10,-30); line:SetHeight(1)
 end
 checkbox(nav,'Hide minimap icon',5,-410,'hideMinimap',function() if minimapButton then minimapButton:SetShown(not db.hideMinimap) end end)
 local page=pages[4]
 checkbox(page,'Dark Warcraft appearance',14,-122,'darkWarcraft',roster)
 checkbox(page,'Enable group frames',14,-40,'enabled',roster); checkbox(page,'Lock frame positions',265,-40,'locked',roster)
 checkbox(page,'Hide Blizzard party frames',14,-78,'hideBlizzardParty',applyBlizzardFrames); checkbox(page,'Hide Blizzard raid frames',265,-78,'hideBlizzardRaid',applyBlizzardFrames)
 local hint=font(page,'GameFontHighlightSmall'); hint:SetPoint('TOPLEFT',20,-105); hint:SetText('Unlock frames, then drag the bottom-right corner to resize.')
 for i,label in ipairs(buttons) do local t=font(page,'GameFontNormal'); t:SetPoint('TOPLEFT',98+(i-1)*140,-156); t:SetText(label) end
 for r,m in ipairs(mods) do local t=font(page); t:SetPoint('TOPLEFT',18,-185-(r-1)*38); t:SetText(m=='' and 'None' or m:sub(1,-2)); for i=1,3 do local k=m..i; local d=CreateFrame('Frame','ElostirionBinding'..r..i,page,'UIDropDownMenuTemplate'); d:SetPoint('TOPLEFT',68+(i-1)*140,-175-(r-1)*38); UIDropDownMenu_SetWidth(d,112); UIDropDownMenu_SetText(d,db.bindings[k] or 'Unassigned'); selectors[k]=d
 UIDropDownMenu_Initialize(d,function() local options={'Unassigned','Target unit','Unit menu','Set Focus','Clear Focus'}; for _,s in ipairs(spells()) do options[#options+1]=s end; for _,v in ipairs(options) do local choice=v; local info=UIDropDownMenu_CreateInfo(); info.text=choice; info.checked=(db.bindings[k] or 'Unassigned')==choice; info.func=function() if combat() then say('Bindings cannot change in combat.'); return end; db.bindings[k]=choice; UIDropDownMenu_SetText(d,choice); roster() end; UIDropDownMenu_AddButton(info) end end)
 end end
 local reset=CreateFrame('Button',nil,page,'UIPanelButtonTemplate'); reset:SetSize(165,25); reset:SetPoint('BOTTOMLEFT',20,24); reset:SetText('Restore default bindings'); reset:SetScript('OnClick',function() if combat() then return end; db.bindings={['1']='Target unit',['2']='Unassigned',['3']='Unit menu'}; for k,d in pairs(selectors) do UIDropDownMenu_SetText(d,db.bindings[k] or 'Unassigned') end; roster() end)
 local testButtons={}
 for i,mode in ipairs({'off','party','raid'}) do local test=CreateFrame('Button',nil,page,'UIPanelButtonTemplate'); test:SetSize(110,25); test:SetPoint('BOTTOMLEFT',20+(i-1)*115,57); test:SetText(({off='Preview off',party='Test party',raid='Test raid'})[mode]); testButtons[mode]=test; test:SetScript('OnClick',function() if combat() then say('Test mode cannot change in combat.'); return end; previewMode=mode~='off' and mode or false; roster() end) end
 local mapPage=pages[2]
 checkbox(mapPage,'Enable map reference',14,-40,'mapEnabled')
 local sparkle=checkbox(mapPage,'Enable quest object sparkles',14,-175,'questSparkles',function()
  if ElostirionApplySparkles then ElostirionApplySparkles() end
 end)
 local mapTitle=font(mapPage,'GameFontNormalLarge'); mapTitle:SetPoint('TOPLEFT',20,-85); mapTitle:SetText('Zone reference')
 local mapInfo=font(mapPage,'GameFontHighlight'); mapInfo:SetPoint('TOPLEFT',20,-115); mapInfo:SetWidth(480); mapInfo:SetJustifyH('LEFT'); mapInfo:SetText('Displays questing levels, herbs, ores and skinning requirements alongside the world map. Gathering locations are Classic reference data.')
 checkbox(pages[1],'Enable inventory module',14,-40,'inventoryEnabled')
 ElostirionInventoryOptions(pages[1],db)
 local threat=pages[3]
 checkbox(threat,'Enable enemy nameplates',14,-40,'threatEnabled',function() ElostirionThreatRefresh() end)
 local scaleLabel=font(threat,'GameFontNormal'); scaleLabel:SetPoint('TOPLEFT',20,-95)
 local slider=CreateFrame('Slider','ElostirionThreatScale',threat,'OptionsSliderTemplate'); slider:SetPoint('TOPLEFT',20,-125); slider:SetSize(280,18); slider:SetMinMaxValues(.6,1.5); slider:SetValueStep(.05); slider:SetObeyStepOnDrag(true); slider:SetValue(db.threatScale or 1)
 scaleLabel:SetText(string.format('Scale: %.2f',slider:GetValue())); slider:SetScript('OnValueChanged',function(_,v) db.threatScale=v; scaleLabel:SetText(string.format('Scale: %.2f',v)); ElostirionThreatRefresh() end)
 local note=font(settings); note:SetPoint('BOTTOMLEFT',20,15); note:SetText('v0.6.6 | Settings saved per character')
 local close=CreateFrame('Button',nil,settings,'UIPanelButtonTemplate'); close:SetSize(90,25); close:SetPoint('BOTTOMRIGHT',-15,10); close:SetText('Close'); close:SetScript('OnClick',function() settings:Hide() end)
 if UISpecialFrames then table.insert(UISpecialFrames,'ElostirionSettings') end
 selectTab(1)
end
local function init()
 ElostirionDB=ElostirionDB or {}; db=ElostirionDB; local defaults={threatEnabled=false,threatScale=1,inventoryEnabled=true,darkWarcraft=true,darkWidth=220,darkHeight=48,darkRaidWidth=170,darkRaidHeight=40,hideMinimap=false,minimapAngle=225,enabled=true,mapEnabled=true,questSparkles=false,hideBlizzardParty=false,hideBlizzardRaid=false,locked=false,width=150,height=34,raidWidth=105,raidHeight=30,raidPos={'CENTER','CENTER',0,0},groupPos={'CENTER','CENTER',-240,0},tankWidth=180,tankHeight=34,tankPos={'CENTER','CENTER',-240,-220},bindings={['1']='Target unit',['2']='Unassigned',['3']='Unit menu'}}; for k,v in pairs(defaults) do if db[k]==nil then db[k]=v end end
 panel=frame('ElostirionGroup',UIParent); panel:SetFrameStrata('MEDIUM'); backdrop(panel); local h=frame(nil,panel); h:SetPoint('TOPLEFT',3,-3); h:SetPoint('TOPRIGHT',-3,-3); h:SetHeight(20); local t=font(h); t:SetPoint('CENTER'); t:SetText('Elostirion'); groupHeader=h; movable(panel,'groupPos',h)
 resizeHandle=CreateFrame('Button',nil,panel); resizeHandle:SetSize(14,14); resizeHandle:SetPoint('BOTTOMRIGHT',-1,1); resizeHandle:SetFrameLevel(panel:GetFrameLevel()+10); resizeHandle:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up'); resizeHandle:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight'); resizeHandle:EnableMouse(true)
 resizeHandle:SetScript('OnMouseDown',function(_,button)
  if button~='LeftButton' or db.locked or combat() then return end
  local x,y=GetCursorPosition(); local mode=layoutKey(); local count=0; for _,b in ipairs(previewMode and previews or rows) do if b:IsShown() then count=count+1 end end
  resizing={x=x,y=y,mode=mode,w=db.darkWarcraft and (mode=='raid' and db.darkRaidWidth or db.darkWidth) or (mode=='raid' and db.raidWidth or db.width),h=db.darkWarcraft and (mode=='raid' and db.darkRaidHeight or db.darkHeight) or (mode=='raid' and db.raidHeight or db.height),cols=math.max(1,math.ceil(count/5)),nr=math.max(1,math.min(5,count))}
 end)
 resizeHandle:SetScript('OnMouseUp',function() resizing=nil end)
 resizeHandle:SetScript('OnUpdate',function()
  if not resizing then return end
  if combat() or db.locked or layoutKey()~=resizing.mode or not IsMouseButtonDown('LeftButton') then resizing=nil; return end
  local x,y=GetCursorPosition(); local scale=panel:GetEffectiveScale(); local r=resizing; local wk=r.mode=='raid' and 'raidWidth' or 'width'; local hk=r.mode=='raid' and 'raidHeight' or 'height'
  if db.darkWarcraft then wk=r.mode=='raid' and 'darkRaidWidth' or 'darkWidth'; hk=r.mode=='raid' and 'darkRaidHeight' or 'darkHeight' end
  local w=math.max(db.darkWarcraft and 165 or 65,math.min(300,math.floor(r.w+(x-r.x)/scale/r.cols+.5))); local h=math.max(db.darkWarcraft and 40 or 24,math.min(90,math.floor(r.h-(y-r.y)/scale/r.nr+.5)))
  if w~=db[wk] or h~=db[hk] then db[wk]=w; db[hk]=h; roster() end
 end)
 for i=1,40 do rows[i]=unitButton(panel,'ElostirionUnit'..i) end
 for i=1,40 do previews[i]=unitButton(panel,nil,true); previews[i]:EnableMouse(false); previews[i]:Hide() end
 local tp=frame('ElostirionTank',UIParent); backdrop(tp); local th=frame(nil,tp); th:SetPoint('TOPLEFT',3,-3); th:SetPoint('TOPRIGHT',-3,-3); th:SetHeight(20); local tt=font(th); tt:SetPoint('CENTER'); tt:SetText("Focus target"); movable(tp,'tankPos',th); tank=unitButton(tp,'ElostirionTankTarget'); tank:SetPoint('TOPLEFT',5,-24)
 tankHeader=th; tp:SetFrameStrata('MEDIUM'); tankPreview=unitButton(tp,nil,true); tankPreview:EnableMouse(false)
 for _,b in ipairs({tank,tankPreview}) do b.power:Hide(); b.hp:ClearAllPoints(); b.hp:SetPoint('TOPLEFT',1,-1); b.hp:SetPoint('BOTTOMRIGHT',-1,1); b.hp:SetStatusBarColor(.58,.30,.23); b.incoming:Hide(); if b.pred then b.pred:Hide() end end
 tankResize=CreateFrame('Button',nil,tp); tankResize:SetSize(14,14); tankResize:SetPoint('BOTTOMRIGHT',-1,1); tankResize:SetFrameLevel(tp:GetFrameLevel()+10); tankResize:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up'); tankResize:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight'); tankResize:EnableMouse(true)
 tankResize:SetScript('OnMouseDown',function(_,button) if button=='LeftButton' and not db.locked and not combat() then local x,y=GetCursorPosition(); tankDrag={x=x,y=y,w=db.tankWidth,h=db.tankHeight} end end)
 tankResize:SetScript('OnMouseUp',function() tankDrag=nil end)
 tankResize:SetScript('OnUpdate',function() if not tankDrag then return end; if combat() or db.locked or not IsMouseButtonDown('LeftButton') then tankDrag=nil; return end; local x,y=GetCursorPosition(); local r=tankDrag; local scale=tp:GetEffectiveScale(); local w=math.max(65,math.min(400,math.floor(r.w+(x-r.x)/scale+.5))); local h=math.max(24,math.min(90,math.floor(r.h-(y-r.y)/scale+.5))); if w~=db.tankWidth or h~=db.tankHeight then db.tankWidth=w; db.tankHeight=h; roster() end end)

 makeSettings(); makeMinimap(); roster(); SLASH_ELOSTIRION1='/elostirion'; SLASH_ELOSTIRION2='/elo'; SlashCmdList.ELOSTIRION=function(msg) if msg=='hotdebug' then hotDebug=not hotDebug; say('HoT diagnostics '..(hotDebug and 'on' or 'off')); if hotDebug then cacheHotInfo(); for _,id in ipairs({774,1058,1430,2090,2091,3627,8910,9839,9840,9841,25299,8936,8938,8939,8940,8941,9750,9856,9857,9858}) do local ok,d=pcall(function() return C_Spell.GetSpellDescription(id) end); if ok and not secret(d) and type(d)=='string' and d~='' then print(id,hotInfo[id] and 'parsed' or 'not parsed',d) end end end; return end; if msg=='gear' then ElostirionGearDebug(); return end; if msg=='debug' then local b=rows[1]; say('player='..tostring(UnitExists('player'))..' row='..tostring(b.unit)..' shown='..tostring(b:IsShown())..' visible='..tostring(b:IsVisible())..' size='..b:GetWidth()..'x'..b:GetHeight()..' error='..tostring(lastError)); return end; if settings:IsShown() then settings:Hide() else settings:Show() end end
 local elapsed=0; E:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt; if elapsed<.15 then return end; elapsed=0; if panel:IsShown() then for _,b in ipairs(rows) do if b:IsShown() then local ok,err=pcall(update,b); if not ok and lastError~=err then lastError=err; say(err) end end end end; if tp:IsShown() and tank:IsShown() then local ok,err=pcall(updateTank); if not ok and lastError~=err then lastError=err; say(err) end end end); say('Loaded. /elo opens settings.')
end
local hotEvents=CreateFrame('Frame'); hotEvents:RegisterEvent('UNIT_SPELLCAST_SENT'); hotEvents:RegisterEvent('UNIT_SPELLCAST_SUCCEEDED'); hotEvents:RegisterEvent('PLAYER_LOGIN'); hotEvents:RegisterEvent('SPELLS_CHANGED'); hotEvents:RegisterEvent('SPELL_DATA_LOAD_RESULT'); hotEvents:RegisterEvent('PLAYER_REGEN_ENABLED'); hotEvents:SetScript('OnEvent',function(_,event,...) if event=='UNIT_SPELLCAST_SENT' or event=='UNIT_SPELLCAST_SUCCEEDED' then hotEvent(event,...) elseif event~='SPELL_DATA_LOAD_RESULT' then cacheHotInfo() end end)
E:RegisterEvent('ADDON_LOADED'); E:RegisterEvent('PLAYER_REGEN_DISABLED'); E:RegisterEvent('PLAYER_ENTERING_WORLD'); E:RegisterEvent('PLAYER_LOGIN'); E:RegisterEvent('GROUP_ROSTER_UPDATE'); E:RegisterEvent('PLAYER_REGEN_ENABLED'); E:RegisterEvent('PLAYER_ROLES_ASSIGNED'); E:SetScript('OnEvent',function(_,event) if event=='PLAYER_LOGIN' then init(); ElostirionApplySparkles() elseif db and (event=='ADDON_LOADED' or event=='PLAYER_REGEN_ENABLED') then applyBlizzardFrames(); if event=='PLAYER_REGEN_ENABLED' and pending then roster() end elseif db and event=='PLAYER_REGEN_DISABLED' then if previewMode then previewMode=false; pending=true; say('Preview will close when combat ends. Exit preview before fighting.') end elseif db and (event~='PLAYER_REGEN_ENABLED' or pending) then if event=='GROUP_ROSTER_UPDATE' then previewMode=false end; roster() end end)
