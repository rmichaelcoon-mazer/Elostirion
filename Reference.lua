local frame, refresh, selected
local capturing=false
local trainerOpen=false
local function catalogue()
 ElostirionAbilityDB=ElostirionAbilityDB or {}
 local _,class=UnitClass("player")
 ElostirionAbilityDB[class]=ElostirionAbilityDB[class] or {}
 return ElostirionAbilityDB[class]
end
local function capture()
 if capturing or not trainerOpen or not C_Trainer or not Enum.TrainerType or C_Trainer.GetTrainerType()~=Enum.TrainerType.General then return end
 -- Confirm the NPC is a class trainer, not a riding or weapon trainer.
 local guid=UnitGUID("npc") or UnitGUID("target")
 local id=guid and tonumber((select(6,strsplit("-",guid))))
 local title=id and NpcDB and NpcDB.subName(id)
 if type(title)~="string" or not title:lower():find(UnitClass("player"):lower(),1,true) or not title:lower():find("trainer",1,true) then return end
 if not GetTrainerServiceTypeFilter or not SetTrainerServiceTypeFilter or not GetNumTrainerServices then return end
 capturing=true
 local filters={}
 local ok,err=pcall(function()
  for _,kind in ipairs({"available","unavailable","used"}) do
   filters[kind]=GetTrainerServiceTypeFilter(kind) and true or false
   if not filters[kind] then SetTrainerServiceTypeFilter(kind,true) end
  end
  local db=catalogue()
  for i=1,GetNumTrainerServices() do
   local name,rank,status,_,extraRank=GetTrainerServiceInfo(i)
   local nativeIcon
   if type(status)=="number" then nativeIcon=status; status=rank; rank=extraRank end
   if type(name)=="string" and (status=="available" or status=="unavailable" or status=="used") then
    local level=GetTrainerServiceLevelReq(i)
    local icon=nativeIcon or (GetTrainerServiceIcon and GetTrainerServiceIcon(i))
    local cost=GetTrainerServiceCost(i)
    local key=name.."|"..(rank or "")
    db[key]={name=name,rank=rank or "",level=level or 0,icon=icon,cost=cost}
    ElostirionDB.abilityStatus=ElostirionDB.abilityStatus or {}
    ElostirionDB.abilityStatus[key]={status=status,level=UnitLevel("player")}
   end
  end
 end)
 for kind,was in pairs(filters) do pcall(SetTrainerServiceTypeFilter,kind,was) end
 capturing=false
 if not ok then print("Elostirion trainer capture: "..tostring(err)) end
 if frame and frame:IsShown() and selected=="__abilities" and refresh then refresh() end
end
local events=CreateFrame("Frame")
events:RegisterEvent("TRAINER_SERVICE_INFO_NAME_UPDATE"); events:RegisterEvent("TRAINER_SHOW"); events:RegisterEvent("TRAINER_CLOSED"); events:RegisterEvent("TRAINER_UPDATE")
local queued,quiet=false,0
events:SetScript("OnEvent",function(_,event)
 if event=="TRAINER_CLOSED" then trainerOpen=false; return end
 if event=="TRAINER_SHOW" then trainerOpen=true; quiet=0 end
 if capturing or queued or not trainerOpen or GetTime()<quiet then return end
 queued=true
 C_Timer.After(.2,function() queued=false; if trainerOpen then capture(); quiet=GetTime()+1 end end)
end)
local function abilityRows()
 local result={}
 local known=ElostirionDB.abilityStatus or {}
 for key,v in pairs(catalogue()) do
  local state=known[key]
  local group
  if state and state.status=="used" then group=3
  elseif v.level>UnitLevel("player") then group=2
  elseif state and state.status=="available" and state.level==UnitLevel("player") then group=1
  else group=4 end
  result[#result+1]={name=v.name,rank=v.rank,level=v.level,icon=v.icon,group=group}
 end
 table.sort(result,function(a,b) if a.group~=b.group then return a.group<b.group end; if a.level~=b.level then return a.level<b.level end; if a.name~=b.name then return a.name<b.name end; return a.rank<b.rank end)
 return result
end
local professions={"Alchemy","Blacksmithing","Enchanting","Engineering","Herbalism","Leatherworking","Mining","Skinning","Tailoring","Cooking","First Aid","Fishing","Jewelcrafting","Inscription"}
local function choices()
 local class=UnitClass("player")
 local result={class}
 for _,name in ipairs(professions) do result[#result+1]=name end
 return result
end
local aliases={Alchemy={"alchemist"},Blacksmithing={"blacksmith"},Enchanting={"enchanter"},Engineering={"engineer"},Herbalism={"herbalist"},Leatherworking={"leatherworker"},Mining={"miner"},Skinning={"skinner"},Tailoring={"tailor"},Cooking={"cook","chef"},["First Aid"]={"physician","medic"},Fishing={"fisherman","angler"},Jewelcrafting={"jewelcrafter"},Inscription={"scribe"}}
local function trainerMatches(id,title,subject)
 if type(title)~="string" then return false end
 local t=title:lower()
 local flags=NpcDB.npcFlags and NpcDB.npcFlags(id)
 local flag=LibQuestieDB.Enum.npcFlags and LibQuestieDB.Enum.npcFlags.TRAINER
 local isTrainer=t:find("trainer",1,true) or (type(flags)=="number" and type(flag)=="number" and flag>0 and math.floor(flags/flag)%2==1)
 if not isTrainer then return false end
 if t:find(subject:lower(),1,true) then return true end
 for _,alias in ipairs(aliases[subject] or {}) do if t:find(alias,1,true) then return true end end
 return false
end
local function records(subject)
 local lib=LibQuestieDB
 if not lib or not NpcDB then return {}, "QuestieDB unavailable." end
 local zone=lib.Support.Get("ZoneDB")
 local function decode(v) return type(v)=="string" and assert(loadstring(v))() or v or {} end
 local maps={}
 for k,v in pairs(decode(zone.private.areaIdToUiMapId)) do maps[k]=v end
 for k,v in pairs(decode(zone.private.areaIdToUiMapIdOverride)) do maps[k]=v end
 local faction=UnitFactionGroup("player")=="Horde" and "H" or "A"
 local result={}
 local current=C_Map.GetBestMapForUnit("player")
 local function world(map,x,y)
  if not C_Map.GetWorldPosFromMapPos or not CreateVector2D then return end
  local ok,continent,pos=pcall(C_Map.GetWorldPosFromMapPos,map,CreateVector2D(x,y))
  if ok and pos then return continent,pos.x,pos.y end
 end
 local continent,px,py
 if current then local p=C_Map.GetPlayerMapPosition(current,"player"); if p then continent,px,py=world(current,p.x,p.y) end end
 local distances={}
 local function distance(map,x,y)
  local c,wx,wy=world(map,x/100,y/100)
  if c and c==continent and px and py and wx and wy then return math.sqrt((wx-px)^2+(wy-py)^2) end
 end
 for _,id in ipairs(NpcDB.GetAllIds()) do
  local title=NpcDB.subName(id)
  if trainerMatches(id,title,subject) then
   local friendly=NpcDB.friendlyToFaction(id)
   if friendly==faction or friendly=="AH" then
    for area,points in pairs(NpcDB.spawns(id) or {}) do
     local map=maps[area]
     local info=map and C_Map.GetMapInfo(map)
     if info then
      for _,p in ipairs(points) do
       if type(p[1])=="number" and type(p[2])=="number" and p[1]>=0 and p[1]<=100 and p[2]>=0 and p[2]<=100 then
        local d=distance(map,p[1],p[2])
        if d and (not distances[map] or d<distances[map]) then distances[map]=d end
        result[#result+1]={name=NpcDB.name(id) or "Unknown",title=title,zone=info.name,map=map,x=p[1],y=p[2],distance=d}; break
       end
      end
     end
    end
   end
  end
 end
 table.sort(result,function(a,b)
  if (a.map==current)~=(b.map==current) then return a.map==current end
  if a.map~=b.map then
   local da,db=distances[a.map] or math.huge,distances[b.map] or math.huge
   if da~=db then return da<db end
   if a.zone~=b.zone then return a.zone<b.zone end
   return a.map<b.map
  end
  if (a.distance or math.huge)~=(b.distance or math.huge) then return (a.distance or math.huge)<(b.distance or math.huge) end
  return a.name<b.name
 end)
 return result
end
local function make()
 local db=ElostirionDB
 db.reference=db.reference or {}
 local prefs=db.reference
 frame=CreateFrame("Frame","ElostirionReference",UIParent,"ButtonFrameTemplate")
 frame:SetSize(740,530); frame:SetPoint("CENTER"); frame:SetFrameStrata("MEDIUM"); frame:SetToplevel(true); frame:SetClampedToScreen(true); frame:EnableMouse(true)
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
 if frame.Inset then frame.Inset:Hide() end
 local surface=frame:CreateTexture(nil,"BACKGROUND",nil,1); surface:SetPoint("TOPLEFT",5,-26); surface:SetPoint("BOTTOMRIGHT",-5,5); surface:SetColorTexture(.12,.085,.06,1)
 tinsert(UISpecialFrames,"ElostirionReference")
 if frame.SetTitle then frame:SetTitle("Elostirion | Character Reference") end
 frame:SetMovable(true); frame:RegisterForDrag("LeftButton")
 frame:SetScript("OnDragStart",function(self) self:Raise(); self:StartMoving() end)
 frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); local p,_,r,x,y=self:GetPoint(); prefs.position={p,r,x,y} end)
 if prefs.position then local p=prefs.position; frame:ClearAllPoints(); frame:SetPoint(p[1],UIParent,p[2],p[3],p[4]) end
 local heading=frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
 heading:SetPoint("TOPLEFT",20,-38); heading:SetText(UnitName("player").." | "..UnitClass("player").." | Trainers")
 local function pane(x,y,w,h,paper)
  local border=CreateFrame("Frame",nil,frame,"BackdropTemplate")
  border:SetPoint("TOPLEFT",x,y); border:SetSize(w,h)
  border:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
  border:SetBackdropColor(paper and .19 or .10,paper and .135 or .075,paper and .09 or .05,1); border:SetBackdropBorderColor(.58,.42,.24,1)
  local scroll=CreateFrame("ScrollFrame",nil,border,"UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
  local child=CreateFrame("Frame",nil,scroll); child:SetSize(w-36,1); scroll:SetScrollChild(child)
  return scroll,child
 end
 local navScroll,nav=pane(15,-65,190,445,false)
 local status=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 status:SetPoint("TOPLEFT",220,-67); status:SetWidth(490); status:SetJustifyH("LEFT")
 local function column(parent,x,y,w,value)
  local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); t:SetPoint("TOPLEFT",x,y); t:SetWidth(w); t:SetJustifyH("LEFT"); t:SetText(value); t:SetFont(STANDARD_TEXT_FONT,14,""); t:SetShadowOffset(0,0); return t
 end
 local overview=column(frame,220,-88,490,"")
 overview:SetTextColor(.94,.88,.78)
 local nextRank=column(frame,220,-109,490,"")
 nextRank:SetTextColor(.79,.72,.61)
 local col1=column(frame,228,-139,190,"Trainer"); local col2=column(frame,420,-139,165,"Title"); local col3=column(frame,590,-139,110,"Coordinates")
 local scroll,content=pane(215,-159,510,351,true)
 local ranks={[75]={"Apprentice","Journeyman",50},[150]={"Journeyman","Expert",125},[225]={"Expert","Artisan",200},[300]={"Artisan"}}
 local rows,buttons={},{}
 local class=UnitClass("player")
 selected=class
 local otherExpanded=false
 local function learned()
  local known={}
  if GetProfessions and GetProfessionInfo then
   local a,b,c,d,e,f=GetProfessions()
   for _,id in pairs({a,b,c,d,e,f}) do local name,_,rank,cap=GetProfessionInfo(id); if name then known[name]={rank=rank,cap=cap} end end
  end
  if GetNumSkillLines and GetSkillLineInfo then
   for i=1,GetNumSkillLines() do
    local name,header,_,rank,_,_,cap=GetSkillLineInfo(i)
    if name and not header and (rank or 0)>0 then known[name]={rank=rank,cap=cap} end
   end
  end
  return known
 end
 local function buildNav()
  for _,b in ipairs(buttons) do b:Hide() end
  local n,y=0,8
  local function entry(label,choice,action,header)
   n=n+1
   local b=buttons[n]
   if not b then
    b=CreateFrame("Button",nil,nav); b:SetSize(150,24)
    b.bg=b:CreateTexture(nil,"BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(.65,.48,.12,.4)
    b.label=column(b,7,-3,140,"")
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    buttons[n]=b
   end
   b:ClearAllPoints(); b:SetPoint("TOPLEFT",4,-y); y=y+25
   b.label:SetFont(STANDARD_TEXT_FONT,header and 12 or 14,""); b.label:SetWordWrap(false); b.label:SetText(label); b.label:SetTextColor(1,header and .82 or 1,header and .3 or 1)
   b.bg:SetShown(choice~=nil and choice==selected)
   b:SetScript("OnClick",action or function() selected=choice; refresh() end)
   b:EnableMouse(not header or action~=nil); b:Show()
  end
  local known=learned()
  entry("Class",nil,nil,true); entry(class,class)
  entry("Abilities","__abilities")
  entry("Class quests",nil,function() if ElostirionOpenClassQuests then ElostirionOpenClassQuests() end end)
  y=y+6; entry("Professions",nil,nil,true)
  local count=0
  for _,name in ipairs(professions) do if known[name] then entry(name,name); count=count+1 end end
  if count==0 then entry("None detected",nil,nil,true) end
  y=y+6; entry(otherExpanded and "- Other professions" or "+ Other professions",nil,function() otherExpanded=not otherExpanded; buildNav() end,true)
  if otherExpanded then for _,name in ipairs(professions) do if not known[name] then entry(name,name) end end end
  nav:SetHeight(math.max(429,y+5))
 end
 refresh=function()
  buildNav()
  for _,row in ipairs(rows) do row:Hide() end
  overview:SetText(""); nextRank:SetText("")
  local abilities=selected=="__abilities"
  col1:SetText(abilities and "Ability" or "Trainer"); col2:SetText(abilities and "Rank" or "Title"); col3:SetText(abilities and "Level" or "Coordinates")
  local ok,data,err=pcall(abilities and abilityRows or records,selected)
  if not ok then status:SetText("Trainer data unavailable: "..tostring(data)); return end
  local skill=learned()[selected]
  local progress=skill and skill.rank and skill.cap and (" ("..skill.rank.."/"..skill.cap..")") or ""
  status:SetText(err or (selected.." | "..#data.." locations | Click to open map"))
  if abilities then
   status:SetText(class.." | "..#data.." recorded abilities")
   overview:SetText(#data==0 and "Visit a class trainer to populate this list." or "Trainer catalogue | Level "..UnitLevel("player"))
   nextRank:SetText(#data==0 and "Information is saved automatically." or "Training status reflects your last trainer visit.")
  elseif skill and skill.rank and skill.cap then
   local rank=ranks[skill.cap]
   overview:SetText((rank and rank[1] or "Current skill")..progress)
   if rank and rank[2] then
    local need=rank[3]
    nextRank:SetText("Next: "..rank[2].." at "..need.." skill | "..(skill.rank>=need and "Skill requirement met" or ((need-skill.rank).." skill needed")))
   elseif rank then nextRank:SetText("Classic maximum training rank")
   else nextRank:SetText("Next rank requirements unknown") end
  elseif selected==class then
   overview:SetText("Level "..UnitLevel("player").." "..class)
   nextRank:SetText("Class trainers")
  else
   overview:SetText("Profession not learned")
   nextRank:SetText("Visit a trainer to learn this profession")
  end
  local index,y,last=0,0,nil
  local function rowAt()
   index=index+1
   local row=rows[index]
   if not row then
    row=CreateFrame("Button",nil,content); row:SetSize(474,26)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    row.name=column(row,5,-4,185,"")
    row.detail=column(row,192,-4,165,"")
    row.coords=column(row,362,-4,110,"")
    row.band=row:CreateTexture(nil,"BACKGROUND"); row.band:SetAllPoints(); row.band:SetColorTexture(.35,.25,.12,.5)
    rows[index]=row
   end
   row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-y); row:SetHeight(26); y=y+27
   row:Show(); return row
  end
  for _,v in ipairs(data) do
   local section=abilities and v.group or v.map
   if section~=last then
    local row=rowAt(); last=section
    row.name:SetText(abilities and ({"Available at last visit","Upcoming levels","Learned at last visit","Check with trainer"})[v.group] or v.zone); row.name:SetTextColor(1,.82,.3)
    row.detail:SetText(""); row.coords:SetText(""); row.band:Show(); row:EnableMouse(false); row:SetScript("OnClick",nil)
   end
   local row=rowAt()
   row.name:SetText(v.name); row.name:SetTextColor(.94,.88,.78)
   if abilities then
    row.detail:SetText(v.rank); row.coords:SetText(v.level>0 and tostring(v.level) or "-"); row.band:Hide(); row:EnableMouse(false); row:SetScript("OnClick",nil)
    local h=math.max(26,row.name:GetStringHeight()+8,row.detail:GetStringHeight()+8); row:SetHeight(h); y=y+h-26
   else
   local rank=v.title:match("Junior") or v.title:match("Senior") or v.title:match("Apprentice") or v.title:match("Journeyman") or v.title:match("Expert") or v.title:match("Artisan") or v.title:match("Master")
   row.detail:SetText(rank or (v.title:lower()==(selected.." Trainer"):lower() and "" or v.title))
   row.detail:SetTextColor(.79,.72,.61)
   row.coords:SetText(string.format("%.1f, %.1f",v.x,v.y)); row.coords:SetTextColor(.62,.79,.94)
   local height=math.max(26,row.name:GetStringHeight()+8,row.detail:GetStringHeight()+8,row.coords:GetStringHeight()+8)
   row:SetHeight(height); y=y+height-26
   row.band:Hide(); row:EnableMouse(true)
   local location=v
   row:SetScript("OnClick",function() if ElostirionShowReferenceLocation then ElostirionShowReferenceLocation(location.map,location.x,location.y) end end)
   end
  end
  content:SetHeight(math.max(1,y)); scroll:SetVerticalScroll(0)
 end
 frame:Hide()
end
function ElostirionToggleReference()
 if not frame then make() end
 if frame:IsShown() then frame:Hide() else frame:Show(); refresh() end
end
