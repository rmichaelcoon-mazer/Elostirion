local E = CreateFrame('Frame')
local db, panel, settings, tank, pending
local rows, selectors, previews = {}, {}, {}
local previewMode=false
local previewRaidSize=40
local activeLayout, groupHeader, resizeHandle, resizing
local function layoutKey() return (previewMode=="raid" or (not previewMode and IsInRaid and IsInRaid())) and "raid" or "party" end
local tankHeader, tankResize, tankPreview, tankDrag
local lastError
local configureAuras, configureHots, previewEffects
local function secret(v) return issecretvalue and issecretvalue(v) end
local mods = {'','shift-','ctrl-','alt-'}
-- Saved slots use left/middle/right order. WoW numbers right before middle.
local buttons = {'Left','Middle','Right','Mouse 4','Mouse 5'}
local buttonNumbers = {1,3,2,4,5}
local function combat() return InCombatLockdown and InCombatLockdown() end
local function say(s) print('|cffd8bd80Evergreen:|r '..s) end
local function font(parent, size)
 local f=parent:CreateFontString(nil,'OVERLAY',size or 'GameFontNormalSmall'); local _,n=f:GetFont(); EvergreenKit.type(f,n or 12); f:SetTextColor(unpack(EvergreenKit.colors.body)); return f
end
local function backdrop(f)
 f.stone=EvergreenKit.combatSurface(f,0,0,0,0)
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
  b.hp:SetStatusBarColor(.23,.58,.41)
  b.classIcon:Hide()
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
 if b==tank or b==tankPreview then return end
 b.nameText:ClearAllPoints(); b.nameText:SetPoint('LEFT',b.role:IsShown() and 19 or 4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0)
end
local function unitButton(parent,name,fake)
 local b=CreateFrame('Button',name,parent,not fake and 'SecureActionButtonTemplate' or nil); b:RegisterForClicks('AnyUp'); if not fake then b:SetAttribute('useOnKeyDown',false) end; b:SetFrameLevel(parent:GetFrameLevel()+2)
 b.bg=b:CreateTexture(nil,"BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(.025,.025,.025,1)
 b.hp=bar(b,.32,.40,.34); b.hp:SetPoint('TOPLEFT',1,-1); b.hp:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,9); b.hp:SetFrameLevel(b:GetFrameLevel()+1); local empty=b.hp:CreateTexture(nil,'BACKGROUND'); empty:SetAllPoints(); empty:SetColorTexture(.19,.18,.17,1); b.healthTrack=empty
 b.incoming=b.hp:CreateTexture(nil,'ARTWORK'); b.incoming:SetColorTexture(.35,.85,1,.95); b.incoming:Hide()
 b.power=bar(b,.2,.45,.95); b.power:SetPoint('BOTTOMLEFT',1,1); b.power:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,1); b.power:SetHeight(7); b.power:SetFrameLevel(b:GetFrameLevel()+2); local emptyPower=b.power:CreateTexture(nil,'BACKGROUND'); emptyPower:SetAllPoints(); emptyPower:SetColorTexture(.14,.14,.14,1)
 b.labels=CreateFrame("Frame",nil,b); b.labels:SetAllPoints(b.hp); b.labels:SetFrameLevel(b:GetFrameLevel()+5); b.labels:EnableMouse(false)
 b.nameText=font(b.labels,"GameFontHighlight"); b.nameText:SetPoint('LEFT',4,0); b.nameText:SetJustifyH('LEFT')
 b.value=font(b.labels,'GameFontHighlightSmall'); b.value:SetPoint('RIGHT',-5,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-5,0); b.nameText:SetWordWrap(false); b.nameText:SetTextColor(1,1,1); b.value:SetTextColor(1,1,1)
 for _,label in ipairs({b.nameText,b.value}) do
  local face,size=label:GetFont(); if face then EvergreenKit.type(label,math.max(size+2,12)) end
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
 b.classIcon=b:CreateTexture(nil,'ARTWORK'); b.classIcon:SetTexture('Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES'); b.classIcon:Hide()
 return b
end
local partyIconSize=18
local partyIconInset=10
local partyIconTop=6
local partyMinHeight=74
local function anchorDispel(b,a)
 a:ClearAllPoints()
 if b.partyEffects then
  a:SetPoint('BOTTOMRIGHT',b,'TOPRIGHT',-partyIconInset,-partyIconTop-partyIconSize)
 else
  a:SetPoint('TOPRIGHT',b,'TOPRIGHT',-2,-2)
 end
end
local function anchorHots(b,a)
 a:ClearAllPoints()
 if b.partyEffects then
  a:SetPoint('BOTTOMLEFT',b,'TOPLEFT',partyIconInset,-partyIconTop-partyIconSize)
 else
  a:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3,b.dark and 2 or 9)
 end
end
local function setSlab(b,shown)
 if shown and not b.slab then b.slab=EvergreenKit.combatSurface(b,0,0,0,0) end
 if b.slab then b.slab(shown) end
end
local function styleRow(b,dark,raid,width,height)
 b.dark=dark; b.raid=raid; b.partyEffects=dark and not raid
 local left=b.partyEffects and 10 or (dark and 5 or 1)
 local right=b.partyEffects and 10 or (dark and 86 or 1)
 -- Reserve a separate effect lane inside the row footprint.
 b.hp:ClearAllPoints(); b.hp:SetPoint('TOPLEFT',left,b.partyEffects and -45 or (dark and -5 or -1)); b.hp:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-right,b.partyEffects and 14 or (dark and 10 or 9))
 local bottom=b.partyEffects and 6 or 2
 b.power:ClearAllPoints(); b.power:SetPoint('BOTTOMLEFT',left,bottom); b.power:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-right,bottom); b.power:SetHeight(dark and 5 or 7)
 local tex=dark and 'Interface\\TargetingFrame\\UI-StatusBar' or 'Interface\\Buttons\\WHITE8X8'
 b.hp:SetStatusBarTexture(tex); b.power:SetStatusBarTexture(tex)
 b.classIcon:Hide()
 setSlab(b,dark and raid); b.bg:SetShown(not dark)
 if b.partyEffects and not b.surface then
  b.surface=EvergreenKit.combatSurface(b,0,-2,0,0)
  b.nameSize=select(2,b.nameText:GetFont()) or 13
  b.valueSize=select(2,b.value:GetFont()) or 13
 end
 if b.surface then b.surface(b.partyEffects) end
 b.labels:ClearAllPoints()
 if b.partyEffects then
  b.labels:SetPoint("TOPLEFT",b,"TOPLEFT",7,-25)
  b.labels:SetPoint("TOPRIGHT",b,"TOPRIGHT",-7,-25)
  b.labels:SetHeight(18)
  b.healthTrack:SetColorTexture(unpack(EvergreenKit.stone.colors.track))
  EvergreenKit.combatText(b.nameText,15)
  EvergreenKit.combatText(b.value,14)
 else
  b.labels:SetAllPoints(b.hp)
  b.healthTrack:SetColorTexture(.19,.18,.17,1)
  if b.surface then
   EvergreenKit.type(b.nameText,b.nameSize); EvergreenKit.type(b.value,b.valueSize)
   b.nameText:SetTextColor(1,1,1); b.value:SetTextColor(1,1,1)
  end
 end
 b.nameText:ClearAllPoints(); b.value:ClearAllPoints(); b.role:ClearAllPoints()
 if dark then
  b.nameText:SetPoint('LEFT',4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0)
  b.value:SetPoint('RIGHT',-5,0); b.role:SetPoint('LEFT',3,0)
 else
  b.nameText:SetPoint('LEFT',4,0); b.nameText:SetPoint('RIGHT',b.value,'LEFT',-4,0); b.value:SetPoint('RIGHT',-5,0); b.role:SetPoint('LEFT',3,0)
 end
 if b.auras then anchorDispel(b,b.auras) end
 if b.hots then anchorHots(b,b.hots) end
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
   anchorDispel(b,c); c:SetFrameLevel(b:GetFrameLevel()+10)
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
local partyIDs={}; for id in pairs(hotIDs) do partyIDs[id]=true end
local druidBuffIDs={}
for _,id in ipairs({1126,5232,6756,5234,8907,9884,9885,21849,21850,467,782,1075,8914,9756,9910}) do druidBuffIDs[id]=true end
for _,id in ipairs({1243,1244,1245,2791,10937,10938,21562,21564,1459,1460,1461,10156,10157,23028}) do partyIDs[id]=true end
configureHots=function(b,u)
 if not u then if b.hots then b.hots:Hide() end; return end
 local ok,err=pcall(function()
  local mode=b.partyEffects and 'party' or (b.dark and 'raid' or 'compact')
  local size=mode=='party' and partyIconSize or (mode=='raid' and 20 or 16)
  b.hotContainers=b.hotContainers or {}
  if b.hots then b.hots:Hide() end
  local c=b.hotContainers[mode]
  if not c then
   c=CreateFrame('AuraContainer',nil,b,'CustomAuraContainerTemplate'); b.hotContainers[mode]=c; c:Hide()
   c:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3,b.dark and 2 or 9); c:SetFrameLevel(b:GetFrameLevel()+12)
   if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
   if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
   if c.SetFlowLayoutAnchorPoint then c:SetFlowLayoutAnchorPoint(mode=='party' and 'BOTTOMLEFT' or 'BOTTOMRIGHT') end
   if c.SetFlowLayoutGrowthDirection and AnchorUtil and AnchorUtil.FlowDirection then c:SetFlowLayoutGrowthDirection(mode=='party' and AnchorUtil.FlowDirection.Right or AnchorUtil.FlowDirection.Left,AnchorUtil.FlowDirection.Up) end
  end
  b.hots=c; anchorHots(b,c)
  c:SetUnit(u)
  if not c.eloReady then
   local function initializeIcon(btn)
    btn:SetSize(size,size)
    if btn.SetMouseClickEnabled then btn:SetMouseClickEnabled(false) end
    if btn.SetMouseMotionEnabled then btn:SetMouseMotionEnabled(false) end
    if not btn.eloHotIcon then btn.eloHotIcon=btn:CreateTexture(nil,'ARTWORK'); btn.eloHotIcon:SetAllPoints() end
    btn:SetIcon(btn.eloHotIcon)
    if btn.SetDurationCooldown and not btn.eloHotCD then
     local cd=CreateFrame('Cooldown',nil,btn,'CooldownFrameTemplate'); cd:SetAllPoints(btn); cd:SetReverse(true); cd:SetDrawEdge(false); if cd.SetDrawSwipe then cd:SetDrawSwipe(true) end; if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
     btn:SetDurationCooldown(cd); btn.eloHotCD=cd
    end
   end
   local function addGroup(key,filter,ids,limit)
    c:AddAuraGroup(key,filter,{
     maxFrameCount=limit,
     layout={elementWidth=size,elementHeight=size,elementSpacing=1,lineSpacing=1,groupSpacing=1},
     candidateFilters={includeSpellIDs=ids},initializeFrame=initializeIcon
    })
   end
   -- Keep two separate slots for Wild and Thorns from any caster.
   if mode=='party' then addGroup('eloDruidBuffs','HELPFUL',druidBuffIDs,2) end
   addGroup('eloHot','HELPFUL|PLAYER',mode=='party' and partyIDs or hotIDs,4)
   c.eloReady=true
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
   local cd=CreateFrame('Cooldown',nil,f,'CooldownFrameTemplate'); cd:SetAllPoints(); cd:SetReverse(true); cd:SetDrawEdge(false); if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end; f.cd=cd; b.previewHots[j]=f
  end
 end
 for j,f in ipairs(b.previewHots) do local size=b.partyEffects and partyIconSize or (b.dark and 20 or 16); f:SetSize(size,size); f:ClearAllPoints(); if b.partyEffects then f:SetPoint('TOPLEFT',b,'TOPLEFT',partyIconInset+(j-1)*(size+1),-partyIconTop) else f:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-3-(j-1)*(size+1),b.dark and 2 or 9) end; if i%3==2 and j==1 or i%5==3 then f:Show(); f.cd:SetCooldown(GetTime()-j*3,15) else f:Hide() end end
 b.incoming:Hide(); if i%3==2 and h<1 then local w=b.hp:GetWidth(); b.incoming:ClearAllPoints(); b.incoming:SetPoint('LEFT',b.hp,'LEFT',w*h,0); b.incoming:SetHeight(b.hp:GetHeight()); b.incoming:SetWidth(w*math.min(.22,1-h)); b.incoming:Show() end
 for j,t in ipairs(b.icons) do t:Hide(); if i%5==3 and j<=2 then t:ClearAllPoints(); local size=b.partyEffects and partyIconSize or 15; t:SetSize(size,size); t:SetPoint('TOPRIGHT',b,'TOPRIGHT',b.partyEffects and (-partyIconInset-(j-1)*(size+2)) or (-3-(j-1)*16),b.partyEffects and -partyIconTop or -2); t:SetTexture(j==1 and 'Interface\\Icons\\Spell_Shadow_CurseOfTounges' or 'Interface\\Icons\\Spell_Nature_NullifyDisease'); t:Show() end end
end
local function bind(b)
 b:SetAttribute('checkselfcast',false); b:SetAttribute('checkfocuscast',false)
 for _,m in ipairs(mods) do for i=1,#buttons do
  local k=m..i; local v=db.bindings[k]; local n=buttonNumbers[i]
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
     local ok,state=pcall(EvergreenKit.stow,f,hiddenParent)
     if ok then originalParents[f]=state else say('Could not hide '..name..': '..tostring(state)) end
    elseif not hide and originalParents[f] then
     local ok,err=pcall(EvergreenKit.unstow,f,originalParents[f])
     if ok then originalParents[f]=nil else say('Could not restore '..name..': '..tostring(err)) end
    end
   end
  end
 end
 apply(party,EvergreenKit.look('enabled') and db.hideBlizzardParty)
 apply(raid,EvergreenKit.look('enabled') and db.hideBlizzardRaid)
end

local function roster()
 if combat() then pending=true; return end
 local mode=layoutKey(); local raid=mode=='raid'; local width=raid and db.raidWidth or db.width; local height=raid and db.raidHeight or db.height; local dark=db.darkWarcraft; if dark then width=raid and db.darkRaidWidth or db.darkWidth; height=raid and math.max(44,db.darkRaidHeight) or math.max(partyMinHeight,db.darkHeight); if not raid then width=math.max(210,width) end end
 if activeLayout~=mode then local p=db[raid and 'raidPos' or 'groupPos']; panel:ClearAllPoints(); panel:SetPoint(p[1],UIParent,p[2],p[3],p[4]); activeLayout=mode end
 local top=db.locked and 4 or 24; groupHeader:SetShown(not db.locked); local clearPanel=db.locked or (dark and not raid); panel.stone(not clearPanel)
 local units={}; if IsInRaid and IsInRaid() then for i=1,GetNumGroupMembers() do units[#units+1]='raid'..i end else units[1]='player'; for i=1,4 do if UnitExists('party'..i) then units[#units+1]='party'..i end end end
 local types=dispelTypes()
 if previewMode then units={} end
 for i,b in ipairs(rows) do local u=units[i]; b.unit=u; b:SetAttribute('unit',u); bind(b); b:ClearAllPoints(); local col=math.floor((i-1)/5); local row=(i-1)%5; b:SetPoint('TOPLEFT',panel,'TOPLEFT',5+col*(width+7),-top-row*(height+1)); b:SetSize(width,height); styleRow(b,dark,raid,width,height); if u then b.nameText:SetText(UnitName(u) or u); b.hp:SetValue(1); b:Show() else b:Hide() end; configureAuras(b,u,types); configureHots(b,u) end
 for i,b in ipairs(previews) do
  local col=math.floor((i-1)/5); local row=(i-1)%5
  b:ClearAllPoints(); b:SetPoint('TOPLEFT',panel,'TOPLEFT',5+col*(width+7),-top-row*(height+1)); b:SetSize(width,height); styleRow(b,dark,raid,width,height)
  if previewMode and i<=(raid and previewRaidSize or 5) then
   local cast={{'Boromir','WARRIOR','RAGE','T'},{'Elrond','PRIEST','MANA','H'},{'Legolas','HUNTER','MANA',''},{'Mithrandir','MAGE','MANA',''},{'Gimli','WARRIOR','RAGE',''},{'Glorfindel','PALADIN','MANA','T'},{'Aiwendil','DRUID','MANA','H'},{'Beorn','DRUID','ENERGY',''},{'Beren','ROGUE','ENERGY',''},{'Alatar','MAGE','MANA',''},{'Hurin','WARRIOR','RAGE','T'},{'Melian','PRIEST','MANA','H'},{'Mablung','HUNTER','MANA',''},{'Pallando','MAGE','MANA',''},{'Turin','WARRIOR','RAGE',''},{'Ecthelion','WARRIOR','RAGE','T'},{'Galadriel','PRIEST','MANA','H'},{'Beleg','HUNTER','MANA',''},{'Luthien','MAGE','MANA',''},{'Frodo','ROGUE','ENERGY',''},{'Fingolfin','WARRIOR','RAGE','T'},{'Idril','PRIEST','MANA','H'},{'Haldir','HUNTER','MANA',''},{'Curunir','MAGE','MANA',''},{'Samwise','ROGUE','ENERGY',''},{'Elendil','PALADIN','MANA','T'},{'Arwen','PRIEST','MANA','H'},{'Faramir','HUNTER','MANA',''},{'Finrod','PALADIN','MANA',''},{'Peregrin','ROGUE','ENERGY',''},{'Thorin','WARRIOR','RAGE','T'},{'Este','PRIEST','MANA','H'},{'Bard','HUNTER','MANA',''},{'Feanor','MAGE','MANA',''},{'Meriadoc','ROGUE','ENERGY',''},{'Aragorn','PALADIN','MANA','T'},{'Yavanna','DRUID','MANA','H'},{'Orophin','HUNTER','MANA',''},{'Sauron','WARLOCK','MANA',''},{'Snaga','ROGUE','ENERGY',''}}; local p=cast[i]; local health={1,.62,.84,.37,.93,.76,.45,.98}; local j=(i-1)%8+1; classTint(b,p[2]); local color=PowerBarColor and PowerBarColor[p[3]]; powerTint(b,color); roleIcon(b,p[4]); b.nameText:SetText(p[1]); b.value:SetText(math.floor(health[j]*100)..'%'); b.hp:SetValue(health[j]); b.power:SetValue(({.8,.4,.65,.9,.55})[(i-1)%5+1]); b:Show(); previewEffects(b,i,health[j])
  else b:Hide() end
 end
 local count=previewMode and (raid and previewRaidSize or 5) or #units
 local cols=math.max(1,math.ceil(count/5)); local nr=math.max(1,math.min(5,count)); panel:SetSize(cols*width+(cols-1)*7+10,nr*height+(nr-1)+top+5); resizeHandle:SetShown(not db.locked)
 local tp=tank:GetParent(); local th=db.locked and 4 or 24
 tankHeader:SetShown(not db.locked); tankResize:SetShown(not db.locked)
 tp.stone(not db.locked)
 tank.unit='focustarget'; tank:SetAttribute('unit',tank.unit)
 tank:SetAttribute('type1','target'); tank:SetAttribute('helpbutton1','target1'); tank:SetAttribute('harmbutton1','target1'); tank:SetAttribute('type-target1','target')
 for _,b in ipairs({tank,tankPreview}) do b:ClearAllPoints(); b:SetPoint('TOPLEFT',5,-th); b:SetSize(db.tankWidth,db.tankHeight)
  setSlab(b,dark); b.bg:SetShown(not dark); b.classIcon:Hide(); b.role:Hide(); b.power:Hide()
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
 panel:SetShown(EvergreenKit.look('enabled'))
 UnregisterStateDriver(tp,'visibility')
 if EvergreenKit.look('enabled') and not previewMode then RegisterStateDriver(tp,'visibility','[@focus,exists] show; hide')
 else tp:SetShown(EvergreenKit.look('enabled') and not not previewMode) end
 applyBlizzardFrames()
 pending=false
end
local function update(b)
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
 local inRange=UnitInRange and UnitInRange(u); b:SetAlpha((not secret(connected) and connected==false or not secret(inRange) and inRange==false) and .5 or 1)
end
local function updateTank()
 local u=tank.unit
 if not u or not UnitExists(u) then tank.hp:SetMinMaxValues(0,1); tank.hp:SetValue(0); tank.nameText:SetText('No target'); tank.value:SetText(''); return end
 local hp,max=UnitHealth(u),UnitHealthMax(u); tank.hp:SetMinMaxValues(0,max); tank.hp:SetValue(hp); tank.nameText:SetText(UnitName(u))
 if not secret(hp) and not secret(max) and max>0 then tank.value:SetText(math.floor(hp/max*100+.5)..'%')
 elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then tank.value:SetFormattedText('%.0f%%',UnitHealthPercent(u,true,CurveConstants.ScaleTo100)) else tank.value:SetText('') end
end
-- The game marks quest objects with an outline. Mode 0 swaps it for sparkles.
function EvergreenApplySparkles()
 EvergreenKit.lendSetting('outlineEngineMode','previousOutlineMode',EvergreenKit.look('questSparkles') and '0' or nil)
end
-- Options that change the game's own look are greyed out while the normal look is on.
local lookOptions,lookNotes={},{}
local function refreshLookOptions()
 local open=not db.normalLook
 for _,b in ipairs(lookOptions) do b:SetEnabled(open); b:SetAlpha(open and 1 or .4) end
 for _,note in ipairs(lookNotes) do note:SetShown(not open) end
end
local function applyNormalLook()
 refreshLookOptions()
 roster()
 EvergreenKit.applyPersonalFrames()
 EvergreenKit.applyMinimap()
 EvergreenKit.applyChat()
 EvergreenKit.applyBagMenu()
 EvergreenKit.applyBagWindow()
 EvergreenKit.applyQuestTracker()
 EvergreenApplySparkles()
 EvergreenRefreshNameplates()
end
local function checkbox(parent,label,x,y,key,callback)
 local b=CreateFrame('CheckButton',nil,parent,'UICheckButtonTemplate'); b:SetPoint('TOPLEFT',x,y); b:SetChecked(db[key]); local t=font(b,'GameFontNormal'); EvergreenKit.stone.check(b,t); t:SetText(label); b:SetScript('OnClick',function(self) if combat() then self:SetChecked(db[key]); say('Settings cannot change in combat.'); return end; db[key]=self:GetChecked() and true or false; if callback then callback() end end)
 if EvergreenKit.lookKeys[key] then lookOptions[#lookOptions+1]=b end
 return b
end
local minimapButton
local function toggleSettings()
 if settings:IsShown() then settings:Hide() else settings:Show() end
end
local function makeMinimap()
 local button=CreateFrame('Button','EvergreenMinimapButton',Minimap); minimapButton=button
 button:SetSize(32,32); button:SetFrameStrata('MEDIUM'); button:SetFrameLevel(Minimap:GetFrameLevel()+8)
 local icon=button:CreateTexture(nil,'ARTWORK'); icon:SetSize(20,20); icon:SetPoint('CENTER'); icon:SetTexture('Interface\\AddOns\\Evergreen\\Icon'); icon:SetTexCoord(.08,.92,.08,.92)
 local border=button:CreateTexture(nil,'OVERLAY'); border:SetSize(52,52); border:SetPoint('TOPLEFT'); border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
 button:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
 local function position()
  local angle=math.rad(db.minimapAngle or 225)
  local x,y=math.cos(angle),math.sin(angle)
  local scale=EvergreenKit.squareMapActive and math.max(math.abs(x),math.abs(y)) or 1
  local dx,dy=x/scale*(Minimap:GetWidth()/2+5),y/scale*(Minimap:GetHeight()/2+5)
  -- Reserve the lower edge for coordinates and money.
  if EvergreenKit.squareMapActive and dy < -Minimap:GetHeight()/2+16 then
   dx=(x<0 and -1 or 1)*(Minimap:GetWidth()/2+5)
   dy=-Minimap:GetHeight()/2+16
  end
  button:ClearAllPoints()
  button:SetPoint('CENTER',Minimap,'CENTER',dx,dy)
 end
 button:RegisterForClicks('LeftButtonUp','RightButtonUp'); button:RegisterForDrag('LeftButton'); button:SetScript('OnClick',function(_,key) if key=='RightButton' then EvergreenToggleReference() elseif IsShiftKeyDown() then EvergreenToggleDiscovery() else toggleSettings() end end)
 button:SetScript('OnDragStart',function(self) self.dragging=true; GameTooltip:Hide(); self:SetScript('OnUpdate',function() local x,y=GetCursorPosition(); local scale=Minimap:GetEffectiveScale(); local cx,cy=Minimap:GetCenter(); db.minimapAngle=math.deg(math.atan2(y/scale-cy,x/scale-cx)); position() end) end)
 button:SetScript('OnDragStop',function(self) self.dragging=false; self:SetScript('OnUpdate',nil) end)
 button:SetScript('OnEnter',function(self) if self.dragging then return end; GameTooltip:SetOwner(self,'ANCHOR_LEFT'); GameTooltip:AddLine('Evergreen'); GameTooltip:AddLine('Left-click: options',1,1,1); GameTooltip:AddLine('Right-click: Character Reference',1,1,1); GameTooltip:AddLine('Shift + Left-click: Where Next',1,1,1); GameTooltip:AddLine('Drag to reposition',.8,.8,.8); GameTooltip:Show() end)
 button:SetScript('OnLeave',function() GameTooltip:Hide() end)
 EvergreenKit.positionMapButton=position
 position(); button:SetShown(not db.hideMinimap)
end
local function makeSettings()
 settings=frame('EvergreenSettings',UIParent); settings:SetSize(EvergreenKit.windowWidth,EvergreenKit.windowHeight); settings:SetPoint('CENTER'); settings:SetFrameStrata('DIALOG'); settings:EnableMouse(true); settings:SetClampedToScreen(true); settings:Hide()
 settings:SetMovable(true); settings:RegisterForDrag('LeftButton'); settings:SetScript('OnDragStart',function(self) self:StartMoving() end); settings:SetScript('OnDragStop',function(self) self:StopMovingOrSizing() end)
 local stone=EvergreenKit.stone
 local body=stone.window(settings,'Evergreen')
 local nav=CreateFrame('Frame',nil,body); nav:SetPoint('TOPLEFT',24,-44); nav:SetSize(176,490)
 local divider=stone.rule(body); divider:SetWidth(1); divider:SetPoint('TOPLEFT',212,-44); divider:SetPoint('BOTTOMLEFT',212,58)
 local pages,tabs={},{}
 local labels={'Inventory','Maps','Group frames','Nameplates','Chat','Unit frames','HUD & layout','Quests','Economy','Overview'}
 local order={10,6,3,4,7,5,2,8,1,9}
 local navY={[10]=-22,[6]=-86,[3]=-114,[4]=-142,[7]=-170,[5]=-198,[2]=-262,[8]=-290,[1]=-318,[9]=-346}
 for _,entry in ipairs({{'GENERAL',-4},{'INTERFACE',-68},{'ADVENTURING',-244}}) do local t=font(nav,'GameFontNormalSmall'); t:SetPoint('TOPLEFT',10,entry[2]); t:SetText(entry[1]); stone.text(t,'section') end
 local scroll=CreateFrame('ScrollFrame','EvergreenOptionsScroll',body,'UIPanelScrollFrameTemplate'); scroll.scrollBarHideable=true; scroll:SetPoint('TOPLEFT',226,-44); scroll:SetPoint('BOTTOMRIGHT',-46,58)
 local content=CreateFrame('Frame',nil,scroll); content:SetSize(628,490); scroll:SetScrollChild(content)
 local function selectTab(index)
  if CloseDropDownMenus then CloseDropDownMenus() end
  content:SetHeight(index==3 and 640 or 490)
  scroll:SetVerticalScroll(0)
  for i,p in ipairs(pages) do p:SetShown(i==index); tabs[i].selected:SetShown(i==index); tabs[i].label:SetTextColor(unpack(stone.colors[i==index and 'gold' or 'text'])) end
 end
 for _,i in ipairs(order) do
  local label=labels[i]
  local index=i
  local tab=CreateFrame('Button',nil,nav); tab:SetSize(176,26); tab:SetPoint('TOPLEFT',0,navY[i]); tabs[i]=tab
  tab.selected=stone.bar(tab,'chosen'); stone.hover(tab)
  tab.label=font(tab,'GameFontNormal'); tab.label:SetPoint('LEFT',10,0); tab.label:SetText(label); stone.text(tab.label,'body'); tab:SetScript('OnClick',function() selectTab(index) end)
  local page=CreateFrame('Frame',nil,content); page:SetAllPoints(); pages[i]=page; page:Hide()
  local title=font(page,'GameFontHighlightLarge'); title:SetPoint('TOPLEFT',16,-4); title:SetText(label); stone.text(title,'title')
  local line=stone.rule(page); line:SetPoint('TOPLEFT',16,-28); line:SetPoint('TOPRIGHT',-4,-28); line:SetHeight(1)
  if ({[2]=true,[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true})[i] then
   local note=font(page,'GameFontHighlightSmall'); note:SetPoint('TOPRIGHT',-8,-9); note:SetText('Greyed out by "Keep the normal WoW look", under Overview'); stone.text(note,'small')
   lookNotes[#lookNotes+1]=note
  end
 end
 checkbox(pages[7],'Hide minimap icon',12,-106,'hideMinimap',function() if minimapButton then minimapButton:SetShown(not db.hideMinimap) end end)
 local page=pages[3]
 checkbox(page,'Dark Warcraft appearance',12,-106,'darkWarcraft',roster)
 checkbox(page,'Enable group frames',12,-42,'enabled',roster); checkbox(page,'Lock frame positions',320,-42,'locked',roster)
 checkbox(page,'Hide Blizzard party frames',12,-74,'hideBlizzardParty',applyBlizzardFrames); checkbox(page,'Hide Blizzard raid frames',320,-74,'hideBlizzardRaid',applyBlizzardFrames)
 local hint=font(page,'GameFontHighlightSmall'); hint:SetPoint('TOPLEFT',16,-142); hint:SetText('Unlock frames, then drag the bottom-right corner to resize.'); stone.text(hint,'small')
 local clicks=font(page,'GameFontNormal'); clicks:SetPoint('TOPLEFT',16,-176); clicks:SetText('What each mouse button does'); stone.text(clicks,'label')
 local function bindingGrid(first,last,top)
  for i=first,last do
   local title=font(page,'GameFontNormal')
   title:SetPoint('TOPLEFT',94+(i-first)*176,top)
   title:SetText(buttons[i])
   stone.text(title,'small')
  end
  for r,m in ipairs(mods) do
   local y=top-18-(r-1)*32
   local label=font(page)
   label:SetPoint('LEFT',page,'TOPLEFT',16,y-13)
   label:SetText(({'No key','Shift','Ctrl','Alt'})[r])
   stone.text(label,'body')
   for i=first,last do
    local k=m..i
    local d=CreateFrame('Frame','EvergreenBinding'..r..i,page,'UIDropDownMenuTemplate')
    d:SetPoint('TOPLEFT',73+(i-first)*176,y)
    UIDropDownMenu_SetWidth(d,142)
    UIDropDownMenu_SetText(d,db.bindings[k] or 'Unassigned')
    selectors[k]=d
    stone.dropdown(d)
    UIDropDownMenu_Initialize(d,function()
     local options={'Unassigned','Target unit','Unit menu','Set Focus','Clear Focus'}
     for _,spell in ipairs(spells()) do options[#options+1]=spell end
     for _,v in ipairs(options) do
      local choice=v
      local info=UIDropDownMenu_CreateInfo()
      info.text=choice
      info.checked=(db.bindings[k] or 'Unassigned')==choice
      info.func=function()
       if combat() then say('Bindings cannot change in combat.'); return end
       db.bindings[k]=choice
       UIDropDownMenu_SetText(d,choice)
       roster()
      end
      UIDropDownMenu_AddButton(info)
     end
    end)
   end
  end
 end
 bindingGrid(1,3,-202)
 bindingGrid(4,#buttons,-362)
 local reset=stone.button(page,200,26,'Restore default bindings'); reset:SetPoint('TOPLEFT',16,-580); reset:SetScript('OnClick',function() if combat() then return end; db.bindings={['1']='Target unit',['2']='Unassigned',['3']='Unit menu'}; for k,d in pairs(selectors) do UIDropDownMenu_SetText(d,db.bindings[k] or 'Unassigned') end; roster() end)
 local previewLabel=font(page,'GameFontNormal'); previewLabel:SetPoint('LEFT',page,'TOPLEFT',16,-545); previewLabel:SetText('Preview size'); stone.text(previewLabel,'body')
 local pd=CreateFrame('Frame','EvergreenPreviewSize',page,'UIDropDownMenuTemplate'); pd:SetPoint('TOPLEFT',105,-532); UIDropDownMenu_SetWidth(pd,155); UIDropDownMenu_SetText(pd,'Preview off'); stone.dropdown(pd)
 UIDropDownMenu_Initialize(pd,function()
  for _,n in ipairs({0,5,10,15,20,25,40}) do
   local size=n; local label=size==0 and 'Preview off' or (size==5 and 'Party (5)' or 'Raid ('..size..')')
   local info=UIDropDownMenu_CreateInfo(); info.text=label; info.checked=(size==0 and not previewMode) or (size==5 and previewMode=='party') or (size>5 and previewMode=='raid' and previewRaidSize==size)
   info.func=function() if combat() then say('Test mode cannot change in combat.'); return end; previewMode=size==0 and false or (size==5 and 'party' or 'raid'); if size==0 then previewMode=false end; if size>5 then previewRaidSize=size end; UIDropDownMenu_SetText(pd,label); roster() end
   UIDropDownMenu_AddButton(info)
  end
 end)
 local mapPage=pages[2]
 checkbox(mapPage,'Enable map reference',12,-42,'mapEnabled')
 local sparkle=checkbox(pages[8],'Enable quest object sparkles',12,-42,'questSparkles',function()
  if EvergreenApplySparkles then EvergreenApplySparkles() end
 end)
 checkbox(pages[8],'Evergreen quest tracker',12,-74,'zoneQuestTracker',EvergreenKit.applyQuestTracker)
 checkbox(pages[7],'Square Evergreen minimap',12,-42,'squareMinimap',EvergreenKit.applyMinimap)
 local mapTitle=font(mapPage,'GameFontNormalLarge'); mapTitle:SetPoint('TOPLEFT',16,-88); mapTitle:SetText('Zone reference'); stone.text(mapTitle,'label')
 local mapInfo=font(mapPage,'GameFontHighlight'); stone.text(mapInfo,'body'); mapInfo:SetPoint('TOPLEFT',16,-110); mapInfo:SetWidth(580); mapInfo:SetJustifyH('LEFT'); mapInfo:SetText('Displays questing levels, herbs, ores and skinning requirements alongside the world map. Gathering locations are Classic reference data.')
 checkbox(pages[1],'Enable inventory module',12,-42,'inventoryEnabled')
 EvergreenInventoryOptions(pages[1],db,pages[9])
 checkbox(pages[5],'Readable chat',12,-42,'readableChat',EvergreenKit.applyChat)
 checkbox(pages[7],'Compact bags and menu',12,-74,'compactBagMenu',function() EvergreenKit.applyBagMenu(); EvergreenKit.applyBagWindow() end)
 checkbox(pages[7],'Drag the bag window by its top edge',12,-138,'movableBags',EvergreenKit.applyBagWindow)
 checkbox(pages[4],'Enable nameplates',12,-42,'nameplatesEnabled',function() if EvergreenRefreshNameplates then EvergreenRefreshNameplates() end end)
 local hideTarget,replaceTarget
 local function selectTargetMode(key,other,button)
  if db[key] then db[other]=false; button:SetChecked(false) end
  EvergreenKit.applyPersonalFrames()
 end
 hideTarget=checkbox(pages[6],'Hide target frame',12,-42,'hideTargetFrame',function() selectTargetMode('hideTargetFrame','replaceTargetFrame',replaceTarget) end)
 replaceTarget=checkbox(pages[6],'Replace target frame',320,-42,'replaceTargetFrame',function() selectTargetMode('replaceTargetFrame','hideTargetFrame',hideTarget) end)
 checkbox(pages[6],'Replace player frame',12,-74,'replacePlayerFrame',EvergreenKit.applyPersonalFrames)
 local hint=font(pages[6],'GameFontHighlightSmall')
 stone.text(hint,'small'); hint:SetPoint('TOPLEFT',pages[6],'TOPLEFT',16,-112)
 hint:SetText('Left-drag either replacement frame outside combat to move it.')
 local note=font(body); stone.text(note,'small'); note:SetPoint('BOTTOMLEFT',30,28); note:SetText('v'..(C_AddOns.GetAddOnMetadata('Evergreen','Version') or '?')..' | Settings saved per character')
 local close=CreateFrame('Button',nil,body,'UIPanelCloseButton'); stone.close(close); close:SetScript('OnClick',function() settings:Hide() end)
 if UISpecialFrames then table.insert(UISpecialFrames,'EvergreenSettings') end
 local overview=pages[10]
 local intro=font(overview,'GameFontHighlight'); stone.text(intro,'body'); intro:SetPoint('TOPLEFT',16,-44); intro:SetWidth(580); intro:SetJustifyH('LEFT'); intro:SetText('Your adventuring companion. Choose the features you want without replacing the rest of your interface.')
 checkbox(overview,'Keep the normal WoW look',12,-88,'normalLook',applyNormalLook)
 local lookHint=font(overview,'GameFontHighlightSmall'); stone.text(lookHint,'small'); lookHint:SetPoint('TOPLEFT',42,-116); lookHint:SetWidth(554); lookHint:SetJustifyH('LEFT')
 lookHint:SetText('Leaves the map, bags, chat, health bars and quest tracker the way the game draws them. Where Next, gear comparison, bank counts and the other tooltip help stay on. Turn it off and your own choices come back.')
 local function shortcut(parent,title,description,y,action)
  local b=stone.button(parent,220,28,title); b:SetPoint('TOPLEFT',16,y); b:SetScript('OnClick',action)
  local t=font(parent,'GameFontHighlightSmall'); t:SetPoint('TOPLEFT',16,y-34); t:SetText(description); stone.text(t,'small')
 end
 shortcut(overview,'Where Next','Out of quests? Find a zone worth moving to.',-172,function() settings:Hide(); EvergreenToggleDiscovery() end)
 shortcut(overview,'Character Reference','Explore trainers and class quests.',-242,function() settings:Hide(); EvergreenToggleReference() end)
 shortcut(pages[8],'Open Quest Discovery','Find quests by zone, level and type.',-122,function() settings:Hide(); EvergreenOpenQuestList() end)
 shortcut(pages[8],'Reset tracker position','Drag the quest tracker to move it. This puts it back where it started.',-192,function() EvergreenKit.resetQuestTracker() end)
 -- Zones and quests ruled out in Where Next. Click one to bring it back.
 local ruledPage=pages[8]
 local ruledTitle=font(ruledPage,'GameFontNormal'); ruledTitle:SetPoint('TOPLEFT',16,-262); ruledTitle:SetText('What Where Next never suggests'); stone.text(ruledTitle,'label')
 local ruledHint=font(ruledPage,'GameFontHighlightSmall'); ruledHint:SetPoint('TOPLEFT',16,-282); ruledHint:SetWidth(580); ruledHint:SetJustifyH('LEFT'); stone.text(ruledHint,'small')
 local ruledZones,ruledQuests={},{}
 local showRuled
 showRuled=function()
  local places,quests=EvergreenRuledOutZones(),EvergreenRuledOutQuests()
  ruledHint:SetText(#places+#quests==0 and "Nothing yet. To rule something out, right-click a zone's name or a quest in Where Next." or 'Click a zone or quest to bring it back.')
  local y=304
  for i,zone in ipairs(places) do
   local b=ruledZones[i]
   if not b then
    b=stone.button(ruledPage,190,26,'')
    b:SetPoint('TOPLEFT',16+((i-1)%3)*200,-y-math.floor((i-1)/3)*32)
    b:SetScript('OnClick',function(self) EvergreenBringBackZone(self.zone); showRuled() end)
    ruledZones[i]=b
   end
   b.zone=zone.map; b:SetText(zone.name); b:Show()
  end
  for i=#places+1,#ruledZones do ruledZones[i]:Hide() end
  y=y+math.ceil(#places/3)*32+(#places>0 and 6 or 0)
  for i,quest in ipairs(quests) do
   local b=ruledQuests[i]
   if not b then
    b=CreateFrame('Button',nil,ruledPage); stone.hover(b)
    b.label=font(b,'GameFontHighlight'); b.label:SetPoint('TOPLEFT',6,-4); b.label:SetWidth(576); b.label:SetJustifyH('LEFT'); b.label:SetWordWrap(true); stone.text(b.label,'body')
    b:SetScript('OnClick',function(self) EvergreenBringBackQuest(self.quest); showRuled() end)
    ruledQuests[i]=b
   end
   b.quest=quest.id
   b.label:SetText(quest.text..(quest.text~=quest.name and '  |cffb8ab8f'..quest.name..'|r' or ''))
   b:SetSize(588,b.label:GetStringHeight()+9); b:ClearAllPoints(); b:SetPoint('TOPLEFT',16,-y); b:Show()
   y=y+b:GetHeight()+2
  end
  for i=#quests+1,#ruledQuests do ruledQuests[i]:Hide() end
  content:SetHeight(math.max(490,y+20))
 end
 ruledPage:SetScript('OnShow',showRuled)
 refreshLookOptions()
 selectTab(10)
end
local function init()
 EvergreenDB=EvergreenDB or {}; db=EvergreenDB
 -- New characters start with the game looking normal, and so do characters coming
 -- from a version before 2.0, which had none of the new looks. Every 2.0 build saves
 -- replacePlayerFrame, so characters that have it keep the look they had. So does an
 -- older character that turned on nameplates, or group frames in 1.0.1 or later.
 -- (Before 1.0 group frames were on by default, so they say nothing about choice.)
 if db.normalLook==nil then
  local chose=db.nameplatesEnabled or (db.enabled and db.frameWidths101)
  db.normalLook=db.replacePlayerFrame==nil and not chose
 end
 local defaults={movableBags=true,squareMinimap=false,readableChat=false,compactBagMenu=false,zoneQuestTracker=false,replaceTargetFrame=false,hideTargetFrame=false,replacePlayerFrame=false,nameplatesEnabled=false,inventoryEnabled=true,darkWarcraft=true,darkWidth=260,darkHeight=48,darkRaidWidth=200,darkRaidHeight=40,hideMinimap=false,minimapAngle=225,enabled=false,mapEnabled=true,questSparkles=true,hideBlizzardParty=false,hideBlizzardRaid=false,locked=false,width=150,height=34,raidWidth=105,raidHeight=30,raidPos={'CENTER','CENTER',0,0},groupPos={'CENTER','CENTER',-240,0},tankWidth=180,tankHeight=34,tankPos={'CENTER','CENTER',-240,-220},bindings={['1']='Target unit',['2']='Unassigned',['3']='Unit menu'}}; for k,v in pairs(defaults) do if db[k]==nil then db[k]=v end end
 if not db.frameWidths101 then
  if db.darkWidth==220 then db.darkWidth=260 end
  if db.darkRaidWidth==170 then db.darkRaidWidth=200 end
  db.frameWidths101=true
 end
 panel=frame('EvergreenGroup',UIParent); panel:SetFrameStrata('MEDIUM'); backdrop(panel); local h=frame(nil,panel); h:SetPoint('TOPLEFT',3,-3); h:SetPoint('TOPRIGHT',-3,-3); h:SetHeight(20); local t=font(h); t:SetPoint('CENTER'); t:SetText('Evergreen'); groupHeader=h; movable(panel,'groupPos',h)
 resizeHandle=CreateFrame('Button',nil,panel); resizeHandle:SetSize(14,14); resizeHandle:SetPoint('BOTTOMRIGHT',-1,1); resizeHandle:SetFrameLevel(panel:GetFrameLevel()+10); resizeHandle:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up'); resizeHandle:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight'); resizeHandle:EnableMouse(true)
 resizeHandle:SetScript('OnMouseDown',function(_,button)
  if button~='LeftButton' or db.locked or combat() then return end
  local x,y=GetCursorPosition(); local mode=layoutKey(); local count=0; for _,b in ipairs(previewMode and previews or rows) do if b:IsShown() then count=count+1 end end
  resizing={x=x,y=y,mode=mode,w=db.darkWarcraft and (mode=='raid' and db.darkRaidWidth or db.darkWidth) or (mode=='raid' and db.raidWidth or db.width),h=db.darkWarcraft and (mode=='raid' and db.darkRaidHeight or math.max(partyMinHeight,db.darkHeight)) or (mode=='raid' and db.raidHeight or db.height),cols=math.max(1,math.ceil(count/5)),nr=math.max(1,math.min(5,count))}
 end)
 resizeHandle:SetScript('OnMouseUp',function() resizing=nil end)
 resizeHandle:SetScript('OnUpdate',function()
  if not resizing then return end
  if combat() or db.locked or layoutKey()~=resizing.mode or not IsMouseButtonDown('LeftButton') then resizing=nil; return end
  local x,y=GetCursorPosition(); local scale=panel:GetEffectiveScale(); local r=resizing; local wk=r.mode=='raid' and 'raidWidth' or 'width'; local hk=r.mode=='raid' and 'raidHeight' or 'height'
  if db.darkWarcraft then wk=r.mode=='raid' and 'darkRaidWidth' or 'darkWidth'; hk=r.mode=='raid' and 'darkRaidHeight' or 'darkHeight' end
  local w=math.max(db.darkWarcraft and 165 or 65,math.min(300,math.floor(r.w+(x-r.x)/scale/r.cols+.5))); local h=math.max(db.darkWarcraft and (r.mode=="raid" and 40 or partyMinHeight) or 24,math.min(90,math.floor(r.h-(y-r.y)/scale/r.nr+.5)))
  if w~=db[wk] or h~=db[hk] then db[wk]=w; db[hk]=h; roster() end
 end)
 for i=1,40 do rows[i]=unitButton(panel,'EvergreenUnit'..i) end
 for i=1,40 do previews[i]=unitButton(panel,nil,true); previews[i]:EnableMouse(false); previews[i]:Hide() end
 local tp=frame('EvergreenTank',UIParent); backdrop(tp); local th=frame(nil,tp); th:SetPoint('TOPLEFT',3,-3); th:SetPoint('TOPRIGHT',-3,-3); th:SetHeight(20); local tt=font(th); tt:SetPoint('CENTER'); tt:SetText("Focus target"); movable(tp,'tankPos',th); tank=unitButton(tp,'EvergreenTankTarget'); tank:SetPoint('TOPLEFT',5,-24)
 tankHeader=th; tp:SetFrameStrata('MEDIUM'); tankPreview=unitButton(tp,nil,true); tankPreview:EnableMouse(false)
 for _,b in ipairs({tank,tankPreview}) do b.power:Hide(); b.hp:ClearAllPoints(); b.hp:SetPoint('TOPLEFT',1,-1); b.hp:SetPoint('BOTTOMRIGHT',-1,1); b.hp:SetStatusBarColor(.58,.30,.23); b.incoming:Hide(); if b.pred then b.pred:Hide() end end
 tankResize=CreateFrame('Button',nil,tp); tankResize:SetSize(14,14); tankResize:SetPoint('BOTTOMRIGHT',-1,1); tankResize:SetFrameLevel(tp:GetFrameLevel()+10); tankResize:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up'); tankResize:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight'); tankResize:EnableMouse(true)
 tankResize:SetScript('OnMouseDown',function(_,button) if button=='LeftButton' and not db.locked and not combat() then local x,y=GetCursorPosition(); tankDrag={x=x,y=y,w=db.tankWidth,h=db.tankHeight} end end)
 tankResize:SetScript('OnMouseUp',function() tankDrag=nil end)
 tankResize:SetScript('OnUpdate',function() if not tankDrag then return end; if combat() or db.locked or not IsMouseButtonDown('LeftButton') then tankDrag=nil; return end; local x,y=GetCursorPosition(); local r=tankDrag; local scale=tp:GetEffectiveScale(); local w=math.max(65,math.min(400,math.floor(r.w+(x-r.x)/scale+.5))); local h=math.max(24,math.min(90,math.floor(r.h-(y-r.y)/scale+.5))); if w~=db.tankWidth or h~=db.tankHeight then db.tankWidth=w; db.tankHeight=h; roster() end end)

 makeSettings(); makeMinimap(); roster(); SLASH_EVERGREEN1='/evergreen'; SLASH_EVERGREEN2='/eg'; SlashCmdList.EVERGREEN=function(msg) if msg=='gear' then EvergreenGearDebug(); return end; if msg=='debug' then local b=rows[1]; say('player='..tostring(UnitExists('player'))..' row='..tostring(b.unit)..' shown='..tostring(b:IsShown())..' visible='..tostring(b:IsVisible())..' size='..b:GetWidth()..'x'..b:GetHeight()..' error='..tostring(lastError)); return end; if settings:IsShown() then settings:Hide() else settings:Show() end end
 local elapsed=0; E:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt; if elapsed<.15 then return end; elapsed=0; if panel:IsShown() then for _,b in ipairs(rows) do if b:IsShown() then local ok,err=pcall(update,b); if not ok and lastError~=err then lastError=err; say(err) end end end end; if tp:IsShown() and tank:IsShown() then local ok,err=pcall(updateTank); if not ok and lastError~=err then lastError=err; say(err) end end end); say('Loaded. /eg opens settings.')
end
E:RegisterEvent('ADDON_LOADED'); E:RegisterEvent('PLAYER_REGEN_DISABLED'); E:RegisterEvent('PLAYER_ENTERING_WORLD'); E:RegisterEvent('PLAYER_LOGIN'); E:RegisterEvent('GROUP_ROSTER_UPDATE'); E:RegisterEvent('PLAYER_REGEN_ENABLED'); E:RegisterEvent('PLAYER_ROLES_ASSIGNED'); E:SetScript('OnEvent',function(_,event) if event=='PLAYER_LOGIN' then init(); EvergreenApplySparkles() elseif db and (event=='ADDON_LOADED' or event=='PLAYER_REGEN_ENABLED') then applyBlizzardFrames(); if event=='PLAYER_REGEN_ENABLED' and pending then roster() end elseif db and event=='PLAYER_REGEN_DISABLED' then if previewMode then previewMode=false; pending=true; say('Preview will close when combat ends. Exit preview before fighting.') end elseif db and (event~='PLAYER_REGEN_ENABLED' or pending) then if event=='GROUP_ROSTER_UPDATE' then previewMode=false end; roster() end end)
