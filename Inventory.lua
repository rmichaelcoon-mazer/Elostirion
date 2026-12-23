-- Evergreen: standalone gear scoring.
local function scales()
 local list={}; local _,_,class=UnitClass('player')
 for key,s in pairs(EvergreenWeights) do
  if s.class==class then list[#list+1]={key=key,name=s.name,id=s.id} end
 end
 table.sort(list,function(a,b) return a.id<b.id end); return list
end
function EvergreenInventoryOptions(page,db,economy)
 economy=economy or page
 local label=page:CreateFontString(nil,'ARTWORK','GameFontNormal'); label:SetPoint('TOPLEFT',16,-88); label:SetText('Specialization'); local stone=EvergreenKit.stone; stone.text(label,'label')
 local activity=page:CreateFontString(nil,'ARTWORK','GameFontNormal'); activity:SetPoint('TOPLEFT',324,-88); activity:SetText('Activity'); stone.text(activity,'label')
 local d=CreateFrame('Frame','EvergreenInventoryScale',page,'UIDropDownMenuTemplate'); d:SetPoint('TOPLEFT',-1,-106); UIDropDownMenu_SetWidth(d,260); stone.dropdown(d)
 local hint=page:CreateFontString(nil,'ARTWORK','GameFontHighlight'); hint:SetPoint('TOPLEFT',16,-280); hint:SetWidth(580); hint:SetJustifyH('LEFT'); stone.text(hint,'small')
 local function refresh()
  local list=scales(); local selected
  for _,s in ipairs(list) do if s.key==db.inventoryScale then selected=s end end
  UIDropDownMenu_SetText(d,selected and selected.name or 'Select specialization')
  hint:SetText(#list==0 and 'No specialization profiles available.' or 'Evergreen gear profiles (provisional estimates). Compares supported base stats with equipped gear. Includes jewelry and weapon comparisons; special effects are not scored.')
 end
 UIDropDownMenu_Initialize(d,function()
  for _,s in ipairs(scales()) do local choice=s; local info=UIDropDownMenu_CreateInfo(); info.text=choice.name; info.checked=db.inventoryScale==choice.key; info.func=function() db.inventoryScale=choice.key; refresh() end; UIDropDownMenu_AddButton(info) end
 end)
 local q=CreateFrame('CheckButton',nil,page,'UICheckButtonTemplate'); q:SetPoint('TOPLEFT',12,-144); q.text:SetText('Show quest reward comparisons'); stone.check(q,q.text); q:SetChecked(db.questGear~=false); q:SetScript('OnClick',function(self) db.questGear=self:GetChecked() and true or false end)
 local mode=CreateFrame('Frame','EvergreenGearMode',page,'UIDropDownMenuTemplate'); mode:SetPoint('TOPLEFT',307,-106); UIDropDownMenu_SetWidth(mode,260); stone.dropdown(mode)
 local modes={solo='Solo Leveling',dungeon='Dungeon',raid='Raid'}
 local function syncMode() UIDropDownMenu_SetText(mode,modes[db.gearMode] or modes.solo) end
 UIDropDownMenu_Initialize(mode,function()
  for _,key in ipairs({'solo','dungeon','raid'}) do local choice=key; local info=UIDropDownMenu_CreateInfo(); info.text=modes[choice]; info.checked=(db.gearMode or 'solo')==choice; info.func=function() db.gearMode=choice; syncMode() end; UIDropDownMenu_AddButton(info) end
 end)
 page:HookScript('OnShow',syncMode); syncMode()
 local function merchantOption(label,key,y,default,parent)
  parent=parent or page
  local c=CreateFrame('CheckButton',nil,parent,'UICheckButtonTemplate'); c:SetPoint('TOPLEFT',12,y); c.text:SetText(label); stone.check(c,c.text)
  local function sync() c:SetChecked(db[key]==nil and default or db[key]==true) end
  c:SetScript('OnClick',function(self) db[key]=self:GetChecked() and true or false; if key=='knownRecipes' and EvergreenRefreshRecipeMarks then EvergreenRefreshRecipeMarks() end end); parent:HookScript('OnShow',sync); sync()
 end
 merchantOption('Automatically sell gray-quality items','autoJunk',-42,false,economy)
 merchantOption('Automatically repair equipment','autoRepair',-74,false,economy)
 merchantOption('Show owned item counts','ownedCounts',-176,true)
 merchantOption('Show low durability warnings','durabilityWarnings',-106,true,economy)
 merchantOption('Show known recipe indicators','knownRecipes',-208,true)
 merchantOption('Show quest item drop rates','questDropRates',-240,true)

 page:HookScript('OnShow',function() q:SetChecked(db.questGear~=false); refresh() end); refresh()
end
local slots={INVTYPE_HEAD=1,INVTYPE_NECK=2,INVTYPE_SHOULDER=3,INVTYPE_CHEST=5,INVTYPE_ROBE=5,INVTYPE_WAIST=6,INVTYPE_LEGS=7,INVTYPE_FEET=8,INVTYPE_WRIST=9,INVTYPE_HAND=10,INVTYPE_CLOAK=15}
local statKeys={STR='Strength',AGI='Agility',STA='Stamina',INT='Intellect',SPI='Spirit',HEALTH='Health',MANA='Mana',ARMOR='Armor',ATTACK_POWER='Ap',RANGED_ATTACK_POWER='Rap',FERAL_ATTACK_POWER='FeralAp',HEALING_DONE='Healing',SPELL_HEALING_DONE='Healing',SPELL_DAMAGE_DONE='SpellDamage',MANA_REGENERATION='Mp5',HEALTH_REGEN='Hp5',DEFENSE_SKILL_RATING='DefenseRating',DODGE_RATING='DodgeRating',PARRY_RATING='ParryRating',BLOCK_RATING='BlockRating',BLOCK_VALUE='BlockValue',RESILIENCE_RATING='ResilienceRating',EXPERTISE_RATING='ExpertiseRating',ARMOR_PENETRATION_RATING='ArmorPenetration',SPELL_PENETRATION='SpellPenetration',FIRE_RESISTANCE='FireResist',FROST_RESISTANCE='FrostResist',NATURE_RESISTANCE='NatureResist',SHADOW_RESISTANCE='ShadowResist',ARCANE_RESISTANCE='ArcaneResist'}
-- Full stat names and legacy aliases returned by the client.
local aliases={STRENGTH='Strength',AGILITY='Agility',STAMINA='Stamina',INTELLECT='Intellect',SPIRIT='Spirit',RESISTANCE0_NAME='Armor',RESISTANCE1_NAME='HolyResist',RESISTANCE2_NAME='FireResist',RESISTANCE3_NAME='NatureResist',RESISTANCE4_NAME='FrostResist',RESISTANCE5_NAME='ShadowResist',RESISTANCE6_NAME='ArcaneResist',MANA_REGEN='Mp5',HEALTH_REGENERATION='Hp5',DEFENSE_RATING='DefenseRating',SPELL_HIT_RATING='SpellHitRating',SPELL_CRIT_RATING='SpellCritRating',SPELL_HASTE_RATING='SpellHasteRating',HIT_SPELL_RATING='SpellHitRating',CRIT_SPELL_RATING='SpellCritRating',HASTE_SPELL_RATING='SpellHasteRating',ALL_RESISTANCE='AllResist'}
for k,v in pairs(aliases) do statKeys[k]=v end
local busy=false
local lastReport
local function score(link,w)
 local getter=C_Item and C_Item.GetItemStats or GetItemStats
 if not getter then return nil,{'Item stat API unavailable'} end
 local base=link:gsub('(item:%d+:)[^:]*:', function(prefix) return prefix..'0:' end,1)
 local stats=getter(base); if not stats then return nil,{'No stats returned'} end
 local total,seen,report=0,true,{}
 local combined,heal,damage
 for raw,v in pairs(stats) do
  local k=raw:gsub('^ITEM_MOD_',''):gsub('_SHORT$','')
  local key=statKeys[k]; local weight=key and w[key]
  if k=='SPELL_POWER' then combined=v
  elseif key=='Healing' then heal=math.max(heal or 0,v)
  elseif key=='SpellDamage' then damage=math.max(damage or 0,v)
  elseif k=='HIT_RATING' or k=='CRIT_RATING' or k=='HASTE_RATING' then
   local stem=k=='HIT_RATING' and 'Hit' or k=='CRIT_RATING' and 'Crit' or 'Haste'
   weight=math.max(w[stem..'Rating'] or 0,w['Spell'..stem..'Rating'] or 0)
  end
  if type(v)=='number' then
   if k=='SPELL_POWER' or key=='Healing' or key=='SpellDamage' then
    report[#report+1]=raw..' = '..v..' (spell bonus; resolved below)'
   elseif weight then total=total+v*weight; seen=true; report[#report+1]=string.format('%s = %g x %g = %.3f',raw,v,weight,v*weight)
   else report[#report+1]=raw..' = '..v..' (unweighted or unmapped)' end
  end
 end
 if combined or heal or damage then
  local h=math.max(combined or 0,heal or 0); local d=math.max(combined or 0,damage or 0)
  local contribution=math.max(h*(w.Healing or 0),d*(w.SpellDamage or 0))
  total=total+contribution; seen=true
  report[#report+1]=string.format('Spell bonus: healing %g, damage %g => %.3f (no double counting)',h,d,contribution)
 end
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 local _,_,_,_,_,_,_,_,loc=info(link)
 local ranged=loc=='INVTYPE_RANGED' or loc=='INVTYPE_RANGEDRIGHT' or loc=='INVTYPE_THROWN'
 local melee=loc=='INVTYPE_WEAPON' or loc=='INVTYPE_WEAPONMAINHAND' or loc=='INVTYPE_WEAPONOFFHAND' or loc=='INVTYPE_2HWEAPON'
 if ranged or melee then
  local dps,lo,hi
  if C_Item and C_Item.GetItemDamage then
   local ok,a,b=pcall(C_Item.GetItemDamage,link); if ok and type(a)=='number' and type(b)=='number' then lo,hi=a,b end
  end
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
   local ok,data=pcall(C_TooltipInfo.GetHyperlink,link)
   if ok and data and data.lines then for _,line in ipairs(data.lines) do
    local t=line.leftText or ''
    local a,b=t:match('(%d+%.?%d*)%s*%-%s*(%d+%.?%d*)%s+.-[Dd]amage')
    if a then lo,hi=tonumber(a),tonumber(b) end
    local n=t:match('(%d+%.?%d*)%s+damage per second'); if n then dps=tonumber(n) end
   end end
  end
  local dw=w[ranged and 'RangedDps' or 'MeleeDps'] or 0
  if dw~=0 and not dps then return nil,{'Weapon DPS unavailable; comparison withheld'} end
  if dps then total=total+dps*dw; report[#report+1]=string.format('Weapon DPS: %g x %g',dps,dw) end
  if melee then
   if ((w.MeleeMinDamage or 0)~=0 or (w.MeleeMaxDamage or 0)~=0) and not (lo and hi) then return nil,{'Weapon damage range unavailable'} end
   total=total+(lo or 0)*(w.MeleeMinDamage or 0)+(hi or 0)*(w.MeleeMaxDamage or 0)
  end
 end
 table.sort(report)
 report[#report+1]=string.format('Total: %.3f',total)
 if seen then return total,report end
 return nil,report
end
function EvergreenGearDebug()
 if not lastReport then print('Evergreen: hover over a supported item first.'); return end
 for _,line in ipairs(lastReport) do print(line) end
end
local function annotate(tip,quest,questLink)
 local db=EvergreenDB
 if not db or not db.inventoryEnabled or (quest and db.questGear==false) then return end
 local scale=EvergreenWeights[db.inventoryScale or '']; local _,_,class=UnitClass('player')
 local _,link
 if tip.GetItem then _,link=tip:GetItem() elseif TooltipUtil then _,link=TooltipUtil.GetDisplayedItem(tip) end
 link=questLink or link
 if not link then return end
 local getter=C_Item and C_Item.GetItemInfo or GetItemInfo
 local _,_,_,_,_,_,_,_,loc,_,_,classID,subclassID=getter(link)
 if loc and loc~='' and (not scale or scale.class~=class) then tip:AddLine('Evergreen - Select a specialization in /eg',1,.82,0); tip:Show(); return end
 local slot=slots[loc]
 local candidates={}
 local function add(label,ids) candidates[#candidates+1]={label=label,ids=ids} end
 local function itemLoc(item) if not item then return nil end; local _,_,_,_,_,_,_,_,l=getter(item); return l end
 local main=GetInventoryItemLink('player',16)
 local two=itemLoc(main)=='INVTYPE_2HWEAPON'
 if slot then add('',{slot})
 elseif loc=='INVTYPE_FINGER' then add('Ring 1',{11}); add('Ring 2',{12})
 elseif loc=='INVTYPE_TRINKET' then add('Trinket 1',{13}); add('Trinket 2',{14})
 elseif loc=='INVTYPE_2HWEAPON' then add('Weapon set',{16,17})
 elseif loc=='INVTYPE_WEAPON' or loc=='INVTYPE_WEAPONMAINHAND' then add(two and 'Main hand (replaces 2H)' or 'Main hand',{16})
  if loc=='INVTYPE_WEAPON' and not two and CanDualWield and CanDualWield() then add('Off hand',{17}) end
 elseif loc=='INVTYPE_WEAPONOFFHAND' or loc=='INVTYPE_SHIELD' or loc=='INVTYPE_HOLDABLE' then
  if two then return end; add('Off hand',{17})
 elseif loc=='INVTYPE_RANGED' or loc=='INVTYPE_RANGEDRIGHT' or loc=='INVTYPE_THROWN' or loc=='INVTYPE_RELIC' then add('Ranged',{18})
 else return end
 local maxArmor=({WARRIOR=4,PALADIN=4,HUNTER=3,ROGUE=2,PRIEST=1,SHAMAN=3,MAGE=1,WARLOCK=1,DRUID=2})[class]
 if UnitLevel('player')<40 and maxArmor and maxArmor>=3 then maxArmor=maxArmor-1 end
 if classID==4 and loc~='INVTYPE_CLOAK' and subclassID and subclassID>=1 and subclassID<=4 and maxArmor and subclassID>maxArmor then return end
 if C_Item and C_Item.IsEquippableItem and not C_Item.IsEquippableItem(link) then return end
 local unique, effects, restricted=false,false,false
 local name=tip:GetName()
 if name then for i=1,tip:NumLines() do
  local line=_G[name..'TextLeft'..i]; local t=line and line:GetText() or ''
  if t:find('Unique%-Equipped') then unique=true end
  if t:find('^Use:') or t:find('^Chance on hit:') or (t:find('^Equip:') and not t:find('^Equip: Increases damage and healing done by magical spells')) then effects=true end
  if t:find('^Classes:') then local localized=UnitClass('player'); if localized and not t:find(localized,1,true) then restricted=true end end
 end end
 if restricted then return end
 local value,details=score(link,(scale.profiles[db.gearMode or 'solo'] or scale.weights))
 lastReport={'Evergreen - '..scale.name,'Hovered: '..link}
 for _,line in ipairs(details) do lastReport[#lastReport+1]=line end
 tip:AddLine('Evergreen - '..scale.name,1,.82,0)
 if not value then tip:AddLine('Score unavailable (see /eg gear)',.85,.85,.85); tip:Show(); return end
 for _,c in ipairs(candidates) do
  local base,valid,occupied,same=0,true,false,false
  for _,id in ipairs(c.ids) do
   local equipped=GetInventoryItemLink('player',id)
   if equipped then
    occupied=true; if equipped==link then same=true end
    local v,report=score(equipped,(scale.profiles[db.gearMode or 'solo'] or scale.weights))
    lastReport[#lastReport+1]='Equipped: '..equipped
    for _,line in ipairs(report) do lastReport[#lastReport+1]=line end
    if v==nil then valid=false else base=base+v end
   end
  end
  local text,r,g,b
  local blocked=false
  if unique then local id=link:match('item:(%d+)'); for _,other in ipairs({11,12,13,14,16,17}) do local replacing=false; for _,x in ipairs(c.ids) do if x==other then replacing=true end end; local e=GetInventoryItemLink('player',other); if not replacing and e and id and e:match('item:(%d+)')==id then blocked=true end end end
  local delta=value-base; local pct=base>0 and delta/base*100 or nil
  if blocked then text='Unique-equipped conflict'; r,g,b=1,.78,.45
  elseif same then text=string.format('Equipped score: %.3f',value); r,g,b=.85,.85,.85
  elseif not valid then text='Comparison unavailable'; r,g,b=.85,.85,.85
  elseif not occupied then text=string.format('Empty slot: %.2f score',value); r,g,b=.6,.8,1
  elseif math.abs(delta)<.000001 then text='Equal score'; r,g,b=.85,.85,.85
  elseif delta>0 then text=pct and string.format('+%.1f%% upgrade (%+.2f points)',pct,delta) or string.format('Upgrade (%+.2f points)',delta); r,g,b=.55,.8,1
  else text=pct and string.format('%.1f%% downgrade (%+.2f points)',pct,delta) or string.format('Downgrade (%+.2f points)',delta); r,g,b=1,.78,.45 end
  tip:AddLine((c.label~='' and c.label..': ' or '')..text,r,g,b)
 end
 if effects or loc=='INVTYPE_TRINKET' then tip:AddLine('Passive stats only; effects not scored',.7,.7,.7) end
 tip:Show()
end
local function update(tip,quest,questLink)
 if busy or not tip then return end
 -- Avoid duplicate lines when tooltip setters call one another.
 local name=tip:GetName(); if name then for i=1,tip:NumLines() do local line=_G[name..'TextLeft'..i]; local t=line and line:GetText(); if t and (t:find('Evergreen - ',1,true)==1 or t:find('Owned: ',1,true)==1) then return end end end
 busy=true; local ok,err=pcall(function() annotate(tip,quest,questLink); EvergreenOwnedTooltip(tip,questLink) end); busy=false; if not ok then lastReport={"Evergreen scoring error: "..tostring(err)} end
end
local f=CreateFrame('Frame'); f:RegisterEvent('PLAYER_LOGIN'); f:SetScript('OnEvent',function()
 for _,tip in ipairs({GameTooltip,ItemRefTooltip}) do
  for _,method in ipairs({'SetBagItem','SetInventoryItem','SetHyperlink','SetItemByID','SetMerchantItem','SetQuestItem','SetQuestLogItem','SetLootItem','SetLootRollItem','SetItemKey','SetAuctionItem','SetAuctionSellItem'}) do
   if tip[method] then local quest=method=='SetQuestItem' or method=='SetQuestLogItem'; local setter=method; hooksecurefunc(tip,method,function(self,kind,index,questID)
    local link
    if quest then
     local getter=setter=='SetQuestLogItem' and GetQuestLogItemLink or GetQuestItemLink
     if getter then local ok,result=pcall(getter,kind,index,questID); if ok then link=result end end
     if not link and setter=='SetQuestLogItem' and C_QuestLog and C_QuestLog.GetQuestRewardItemLink and questID then
      local ok,result=pcall(C_QuestLog.GetQuestRewardItemLink,questID,index); if ok then link=result end
     end
    end
    update(self,quest,link)
   end) end
  end
 end
end)

local function moneyText(n)
 return string.format('%dg %ds %dc',math.floor(n/10000),math.floor(n/100)%100,n%100)
end
local merchant=CreateFrame('Frame'); merchant:RegisterEvent('MERCHANT_SHOW'); merchant:RegisterEvent('MERCHANT_CLOSED')
local generation=0
merchant:SetScript('OnEvent',function(self,event)
 generation=generation+1; local token=generation
 if event~='MERCHANT_SHOW' then return end
 local db=EvergreenDB; if not db or not db.inventoryEnabled then return end
 if db.autoRepair and CanMerchantRepair and CanMerchantRepair() then
  local cost,needed=GetRepairAllCost()
  if needed and cost>0 and GetMoney()>=cost then
   local before=GetMoney(); RepairAllItems(false)
   C_Timer.After(.3,function() if token==generation then local paid=before-GetMoney(); if paid>0 then print('Evergreen: Repaired equipment for '..moneyText(paid)..'.') end end end)
  end
 end
 if not db.autoJunk or not C_Container then return end
 local queue={}; local count,total=0,0
 for bag=0,NUM_BAG_SLOTS or 4 do
  for slot=1,C_Container.GetContainerNumSlots(bag) do
   local info=C_Container.GetContainerItemInfo(bag,slot)
   if info and info.quality==0 and not info.isLocked and not info.hasNoValue and info.hyperlink then queue[#queue+1]={bag,slot,info.hyperlink} end
  end
 end
 local function step()
  if token~=generation or not MerchantFrame or not MerchantFrame:IsShown() or not db.inventoryEnabled or not db.autoJunk then return end
  local entry=table.remove(queue,1)
  if not entry then if count>0 then print('Evergreen: Sold '..count..' junk items for '..moneyText(total)..'.') end; return end
  local bag,slot,link=unpack(entry); local info=C_Container.GetContainerItemInfo(bag,slot)
  if info and info.hyperlink==link and info.quality==0 and not info.isLocked and not info.hasNoValue then
   local getter=C_Item and C_Item.GetItemInfo or GetItemInfo
   local _,_,_,_,_,_,_,_,_,_,price=getter(link)
   if type(price)=='number' and price>0 and not (CursorHasItem and CursorHasItem()) then
    local before=GetMoney(); local quantity=info.stackCount or 1
    C_Container.UseContainerItem(bag,slot)
    C_Timer.After(.3,function()
     if token~=generation then return end
     local gain=GetMoney()-before
     if gain>0 then count=count+quantity; total=total+gain end
     step()
    end); return
   end
  end
  C_Timer.After(.05,step)
 end
 C_Timer.After(.5,step)
end)


-- Counts use the native bag count and a per-character bank snapshot.
local function itemID(link) return link and tonumber(link:match('item:(%d+)')) end
function EvergreenOwnedTooltip(tip,link)
 local db=EvergreenDB
 if not db or not db.inventoryEnabled or db.ownedCounts==false then return end
 if not link and tip.GetItem then local _,l=tip:GetItem(); link=l end
 local id=itemID(link); if not id then return end
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 if not count then return end
 local bags=count(id,false,false) or 0
 local bank=db.bankCounts and (db.bankCounts[id] or 0)
 if bank~=nil then tip:AddLine(string.format('Owned: %d bags / %d bank (last visit) / %d total',bags,bank,bags+bank),.85,.85,.85)
 else tip:AddLine(string.format('Owned: %d bags (bank not recorded)',bags),.85,.85,.85) end
 tip:Show()
end
local bankOpen=false
local function snapshotBank()
 local db=EvergreenDB; if not db or not C_Container then return end
 local counts={}; local function scan(bag)
  for slot=1,C_Container.GetContainerNumSlots(bag) do
   local info=C_Container.GetContainerItemInfo(bag,slot)
   if info and info.itemID then counts[info.itemID]=(counts[info.itemID] or 0)+(info.stackCount or 1) end
  end
 end
 scan(-1)
 for bag=(NUM_BAG_SLOTS or 4)+1,(NUM_BAG_SLOTS or 4)+(NUM_BANKBAGSLOTS or 7) do scan(bag) end
 db.bankCounts=counts
end
local warned={}
local function durability()
 local db=EvergreenDB; if not db or not db.inventoryEnabled or db.durabilityWarnings==false then return end
 for slot=1,19 do
  local current,max=GetInventoryItemDurability(slot); local link=GetInventoryItemLink('player',slot)
  if current and max and max>0 and current/max<=.2 then
   if warned[slot]~=link and link then print('Evergreen: '..link..' is at '..math.floor(current/max*100)..'% durability.'); warned[slot]=link end
  else warned[slot]=nil end
 end
end
local events=CreateFrame('Frame')
for _,event in ipairs({'PLAYER_LOGIN','BANKFRAME_OPENED','BANKFRAME_CLOSED','BAG_UPDATE_DELAYED','PLAYERBANKSLOTS_CHANGED','UPDATE_INVENTORY_DURABILITY','PLAYER_EQUIPMENT_CHANGED'}) do events:RegisterEvent(event) end
events:SetScript('OnEvent',function(_,event)
 if event=='BANKFRAME_OPENED' then bankOpen=true; snapshotBank()
 elseif event=='BANKFRAME_CLOSED' then bankOpen=false
 elseif bankOpen and (event=='BAG_UPDATE_DELAYED' or event=='PLAYERBANKSLOTS_CHANGED') then snapshotBank() end
 if event=='PLAYER_LOGIN' or event=='UPDATE_INVENTORY_DURABILITY' or event=='PLAYER_EQUIPMENT_CHANGED' then durability() end
end)

-- Quest item drop estimates from the installed Forever QuestieDB support data.
local dropTables
local function decodeDrops(raw)
 if type(raw)=="table" then return raw end
 if type(raw)~="string" then return {} end
 local fn=loadstring(raw)
 if not fn then return {} end
 local ok,value=pcall(fn)
 return ok and type(value)=="table" and value or {}
end
local function getDropTables()
 if dropTables then return dropTables end
 local lib=LibQuestieDB
 if not lib and GetLibQuestieDB then lib=GetLibQuestieDB(6,"Evergreen") end
 if not lib or not lib.Support then return end
 local data=lib.Support.Get("QuestieClassicItemDrops")
 if not data then return end
 local corrections=lib.Support.Get("QuestieItemDropCorrections") or {}
 local keys=lib.Support.Get("DropDB") or {}
 dropTables={wow=decodeDrops(data.wowheadData),private=decodeDrops(data.cmangosData),manual=corrections.Era or {},keys=keys.correctionKeys or {}}
 return dropTables
end
local function dropRate(item,npc)
 local d=getDropTables()
 if not d then return end
 local function value(t) return t[item] and t[item][npc] end
 local function valid(v) return type(v)=="number" and v>=0 and v<=100 end
 local m,w,p=value(d.manual),value(d.wow),value(d.private)
 if valid(m) then return m end
 if m==d.keys.WOWHEAD and m~=nil and valid(w) then return w end
 if m==d.keys.PSERVER and m~=nil and valid(p) then return p end
 if valid(p) then return p end
 if valid(w) then return w end
end
local function questDropTooltip(tip,unit)
 local db=EvergreenDB
 if not db or not db.inventoryEnabled or db.questDropRates==false or not QuestDB or not ItemDB then return end
 if not unit and tip.GetUnit then local _,token=tip:GetUnit(); unit=token end
 if not unit then return end
 local guid=UnitGUID(unit)
 if not guid or (issecretvalue and issecretvalue(guid)) then return end
 local kind,_,_,_,_,npc=strsplit("-",guid)
 if kind~="Creature" and kind~="Vehicle" then return end
 npc=tonumber(npc); if not npc then return end
 local lines,seen={},{}
 for i=1,C_QuestLog.GetNumQuestLogEntries() do
  local info=C_QuestLog.GetInfo(i)
  if info and not info.isHeader and info.questID and not C_QuestLog.IsComplete(info.questID) then
   local q=info.questID
   local objectives=QuestDB.objectives(q) or {}
   local live=C_QuestLog.GetQuestObjectives(q) or {}
   for _,entry in ipairs(objectives[3] or {}) do
    local item=entry[1]
    local name=ItemDB.name(item)
    if name and not seen[item] then
     local source=false
     for _,id in ipairs(ItemDB.npcDrops(item) or {}) do if id==npc then source=true; break end end
     if source then
      for _,obj in ipairs(live) do
       if obj.type=="item" and not obj.finished and type(obj.text)=="string" and obj.text:find(name,1,true) then
        local progress=""
        if type(obj.numFulfilled)=="number" and type(obj.numRequired)=="number" then progress=string.format(" (%d/%d)",obj.numFulfilled,obj.numRequired) end
        local rate=dropRate(item,npc)
        local rateText=rate and ("~"..string.format("%.2f",rate):gsub("0+$",""):gsub("%.$","").."%") or ""
        lines[#lines+1]={name..progress,rateText}; seen[item]=true; break
       end
      end
     end
    end
   end
  end
 end
 if #lines==0 then return end
 local tipName=tip:GetName()
 if tipName then
  for i=1,tip:NumLines() do
   local line=_G[tipName.."TextLeft"..i]
   local txt=line and line:GetText()
   if txt and not (issecretvalue and issecretvalue(txt)) and txt=="Quest item drops" then return end
  end
 end
 tip:AddLine(" ")
 tip:AddLine("Quest item drops",1,.82,.35)
 for _,line in ipairs(lines) do tip:AddDoubleLine(line[1],line[2],1,1,1,1,.82,.35) end
 tip:Show()
end
local dropEvent=CreateFrame("Frame")
dropEvent:RegisterEvent("PLAYER_LOGIN")
dropEvent:SetScript("OnEvent",function()
 if TooltipDataProcessor and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit,function(tip)
   if tip==GameTooltip then pcall(questDropTooltip,tip) end
  end)
 elseif GameTooltip.SetUnit then
  hooksecurefunc(GameTooltip,"SetUnit",function(tip,unit) pcall(questDropTooltip,tip,unit) end)
 end
end)

-- Merchant recipe markers use the native learned-spell tooltip line.
local recipeScan=CreateFrame("GameTooltip","EvergreenRecipeScan",UIParent,"GameTooltipTemplate")
local recipeMarks={}
local function refreshRecipeMarks()
 for _,mark in pairs(recipeMarks) do mark:Hide() end
 local db=EvergreenDB
 if not db or not db.inventoryEnabled or db.knownRecipes==false or not MerchantFrame or not MerchantFrame:IsShown() or MerchantFrame.selectedTab==2 then return end
 local perPage=MERCHANT_ITEMS_PER_PAGE or 10
 local page=MerchantFrame.page or 1
 for i=1,perPage do
  local button=_G["MerchantItem"..i.."ItemButton"]
  local index=(page-1)*perPage+i
  if button and button:IsVisible() and index<=GetMerchantNumItems() then
   recipeScan:SetOwner(UIParent,"ANCHOR_NONE")
   recipeScan:ClearLines()
   recipeScan:SetMerchantItem(index)
   local known=false
   for j=1,recipeScan:NumLines() do
    local line=_G["EvergreenRecipeScanTextLeft"..j]
    local value=line and line:GetText()
    if value and (value==(ITEM_SPELL_KNOWN or "Already known") or value=="Already known") then known=true; break end
   end
   recipeScan:Hide()
   if known then
    local mark=recipeMarks[i]
    if not mark then
     mark=CreateFrame("Frame",nil,button)
     mark:SetFrameStrata("TOOLTIP")
     mark:SetFrameLevel(button:GetFrameLevel()+20)
     mark:SetSize(18,18)
     mark:SetPoint("TOPRIGHT",button,"TOPRIGHT",2,2)
     mark:EnableMouse(false)
     local bg=mark:CreateTexture(nil,"BACKGROUND")
     bg:SetAllPoints()
     bg:SetColorTexture(.04,.04,.04,.95)
     local short=mark:CreateTexture(nil,"OVERLAY")
     short:SetColorTexture(1,1,1,1)
     short:SetSize(3,7)
     short:SetPoint("CENTER",mark,"CENTER",-3,-2)
     short:SetRotation(math.rad(45))
     local long=mark:CreateTexture(nil,"OVERLAY")
     long:SetColorTexture(1,1,1,1)
     long:SetSize(3,12)
     long:SetPoint("CENTER",mark,"CENTER",2,1)
     long:SetRotation(math.rad(-40))
     recipeMarks[i]=mark
    end
    mark:Show()
   end
  end
 end
end
local pendingRecipeRefresh=false
local function queueRecipeRefresh()
 if pendingRecipeRefresh then return end
 pendingRecipeRefresh=true
 C_Timer.After(0,function()
  pendingRecipeRefresh=false
  pcall(refreshRecipeMarks)
  recipeScan:Hide()
 end)
end
local recipeEvents=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","SPELLS_CHANGED","GET_ITEM_INFO_RECEIVED"}) do recipeEvents:RegisterEvent(event) end
recipeEvents:SetScript("OnEvent",function(_,event)
 if event=="PLAYER_LOGIN" then
  for _,name in ipairs({"MerchantFrame_Update","MerchantFrame_UpdateMerchantInfo","MerchantFrame_UpdateBuybackInfo"}) do
   if type(_G[name])=="function" then hooksecurefunc(name,queueRecipeRefresh) end
  end
 end
 queueRecipeRefresh()
end)

EvergreenRefreshRecipeMarks=queueRecipeRefresh

-- Temporary explicit merchant diagnostic; does not alter merchant items.
SLASH_EGRECIPESCAN1="/egrecipe"
SlashCmdList.EGRECIPESCAN=function()
 local ok,err=pcall(function()
  local db=EvergreenDB or {}
  print("Elo recipe: inventory="..tostring(db.inventoryEnabled).." enabled="..tostring(db.knownRecipes))
  if not MerchantFrame or not MerchantFrame:IsShown() then print("Open a merchant first."); return end
  print("Merchant: tab="..tostring(MerchantFrame.selectedTab).." page="..tostring(MerchantFrame.page).." count="..tostring(GetMerchantNumItems()))
  for i=1,math.min(2,GetMerchantNumItems()) do
   local row=_G["MerchantItem"..i]
   local button=_G["MerchantItem"..i.."ItemButton"]
   print("Slot "..i..": row="..tostring(row~=nil).." button="..tostring(button~=nil).." visible="..tostring(button and button:IsVisible()))
   recipeScan:SetOwner(UIParent,"ANCHOR_NONE")
   recipeScan:ClearLines()
   recipeScan:SetMerchantItem(((MerchantFrame.page or 1)-1)*(MERCHANT_ITEMS_PER_PAGE or 10)+i)
   print("Scan lines: "..recipeScan:NumLines())
   for j=1,recipeScan:NumLines() do
    local line=_G["EvergreenRecipeScanTextLeft"..j]
    print(j..": "..tostring(line and line:GetText()))
   end
   recipeScan:Hide()
   print("Marker: "..tostring(recipeMarks[i] and recipeMarks[i]:IsShown()))
  end
  local success,why=pcall(refreshRecipeMarks)
  print("Refresh: "..tostring(success).." "..tostring(why or ""))
 end)
 recipeScan:Hide()
 if not ok then print("Elo recipe error: "..tostring(err)) end
end
