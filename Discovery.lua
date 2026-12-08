local frame, refresh
local samples={}
local sections={"Likely available","Requires prerequisites","Availability unknown","Accepted quests","Completed quests"}
local function allows(mask, flag)
 return not mask or mask==0 or (flag and math.floor(mask/flag)%2==1)
end
local function mapMatches(map, current)
 for i=1,12 do
  if not map or map==0 then return false end
  if map==current then return true end
  local info=C_Map.GetMapInfo(map); map=info and info.parentMapID
 end
 return false
end
local function readRecords(a,z,allZones,includeAccepted,includeCompleted)
 local lib=LibQuestieDB
 if not lib or not QuestDB then return {}, "QuestieDB missing or disabled. Install the Forever edition." end
 local ok,msg=lib.RequireContract(4)
 if not ok then return {}, tostring(msg) end
 local _,_,race=UnitRace("player")
 local _,class=UnitClass("player")
 local raceMask=lib.Enum.raceMaskById[race]
 local classMask=lib.Enum.classKeys[class]
 if not raceMask or not classMask then return {}, "Unknown character race or class" end
 local current=C_Map.GetBestMapForUnit("player")
 local zoneData=lib.Support.Get("ZoneDB").private.areaIdToUiMapId
 local maps=type(zoneData)=="string" and assert(loadstring(zoneData))() or zoneData
 if not allZones and (not current or type(maps)~="table") then return {}, "Current zone unavailable; select All zones" end
 local function inZone(area)
  return maps and mapMatches(maps[area],current)
 end
 local function field(key,id)
  if QuestDB[key] then return QuestDB[key](id) end
 end
 local function describe(id)
  local names={}
  local start=QuestDB.startedBy(id) or {}
  for _,entry in ipairs({{start[1],NpcDB},{start[2],ObjectDB},{start[3],ItemDB}}) do
   for _,sid in ipairs(entry[1] or {}) do
    if entry[2] then
     local name=entry[2].name(sid) or tostring(sid)
     local places={}
     if entry[2].spawns then
      for area,points in pairs(entry[2].spawns(sid) or {}) do
       local map=maps and maps[area]
       local info=map and C_Map.GetMapInfo(map)
       local p=points[1]
       if info and p and p[1] and p[2] and p[1]>=0 and p[1]<=100 and p[2]>=0 and p[2]<=100 then
        places[#places+1]=string.format("%s %.1f, %.1f",info.name,p[1],p[2])
       end
      end
     end
     table.sort(places)
     names[#names+1]=name..(#places>0 and (" ("..places[1]..")") or "")
    end
   end
  end
  return (QuestDB.name(id) or ("Quest "..id)).." - "..(#names>0 and table.concat(names,", ") or "Starter unknown")
 end
 local function availability(id)
  local lines,unknown,blocked={},false,false
  local function add(t) lines[#lines+1]=t end
  local function done(q) return q>0 and C_QuestLog.IsQuestFlaggedCompleted(q) end
  local function active(q) return q>0 and C_QuestLog.IsOnQuest(q) end
  local function chain(q,depth,seen)
   if depth>5 or seen[q] then return end
   seen[q]=true
   add(string.rep("  ",depth)..describe(q))
   for _,key in ipairs({"preQuestGroup","preQuestSingle"}) do
    local list=field(key,q) or {}
    local satisfied=false
    if key=="preQuestSingle" then for _,p in ipairs(list) do if done(p) then satisfied=true end end end
    if not satisfied then
     for _,p in ipairs(list) do if p>0 and not done(p) then chain(p,depth+1,seen) end end
    end
   end
  end
  local minimum=QuestDB.requiredLevel(id) or 0
  if minimum>UnitLevel("player") then blocked=true; add("Requires level "..minimum) end
  local group=field("preQuestGroup",id) or {}
  local single=field("preQuestSingle",id) or {}
  local enabling=field("availableStartingWith",id) or 0
  local seen={[id]=true}
  for _,p in ipairs(group) do
   if p>0 and not done(p) then blocked=true; add("Required quest:"); chain(p,0,seen)
   elseif p<=0 then unknown=true end
  end
  local any=false
  for _,p in ipairs(single) do if done(p) or (p==enabling and active(p)) then any=true end end
  if #single>0 and not any then
   blocked=true; add("Complete one of:")
   for _,p in ipairs(single) do if p>0 then chain(p,0,seen) else unknown=true end end
  end
  if enabling>0 and not done(enabling) and not active(enabling) then
   blocked=true; add("Accept or complete:"); chain(enabling,0,seen)
  end
  local untilId=field("availableUntilCompleted",id) or 0
  if done(untilId) then return "Availability unknown", "May no longer be available after: "..describe(untilId) end
  for _,p in ipairs(field("exclusiveTo",id) or {}) do
   if done(p) or active(p) then return "Availability unknown","Conflicting quest: "..describe(p) end
  end
  for _,key in ipairs({"requiredSkill","requiredMinRep","requiredMaxRep","requiredSourceItems","parentQuest","breadcrumbForQuestId"}) do
   local v=field(key,id)
   if v and v~=0 then unknown=true; add("Additional condition: "..key) end
  end
  if blocked then return "Requires prerequisites",table.concat(lines,"\n") end
  if unknown then return "Availability unknown",table.concat(lines,"\n") end
  return "Likely available","No known unmet prerequisites; server availability not verified."
 end
 local result={}
 for _,id in ipairs(QuestDB.GetAllIds()) do
  local level=QuestDB.questLevel(id)
  local accepted=level and level>=a and level<=z and C_QuestLog.IsOnQuest(id)
  local completed=level and level>=a and level<=z and C_QuestLog.IsQuestFlaggedCompleted(id)
  if level and level>=a and level<=z and (not accepted or includeAccepted) and (accepted or not completed or includeCompleted)
   and allows(QuestDB.requiredRaces(id),raceMask) and allows(QuestDB.requiredClasses(id),classMask) then
   local name=QuestDB.name(id)
   local start=QuestDB.startedBy(id) or {}
   local names={}
   local localStarter=false
   local hasStarterLocation=false
   for _,entry in ipairs({{start[1],NpcDB},{start[2],ObjectDB},{start[3],ItemDB}}) do
    for _,sid in ipairs(entry[1] or {}) do
     if entry[2] then
      names[#names+1]=entry[2].name(sid) or tostring(sid)
      if entry[2].spawns then
       for area in pairs(entry[2].spawns(sid) or {}) do
        hasStarterLocation=true
        if inZone(area) then localStarter=true end
       end
      end
     end
    end
   end
   if allZones or localStarter or (not hasStarterLocation and inZone(QuestDB.zoneOrSort(id))) then
   local section,detail
   if accepted then section,detail="Accepted quests","Already in quest log"
   elseif completed then section,detail="Completed quests","Previously completed"
   else section,detail=availability(id) end
   result[#result+1]={id=id,section=section,locked=section=="Requires prerequisites",level=level,title=name or tostring(id),place=#names>0 and table.concat(names,", ") or "Starter unknown",detail=describe(id).."\n"..detail.."\nQuest ID: "..id}
   end
  end
 end
 table.sort(result,function(x,y) if x.level==y.level then return x.title<y.title end return x.level<y.level end)
 return result,"Availability estimated from database; not server verified"
end
local function label(parent,style,x,y,value)
 local t=parent:CreateFontString(nil,"OVERLAY",style or "GameFontNormal")
 t:SetPoint("TOPLEFT",x,y); t:SetText(value); return t
end
local function make()
 frame=CreateFrame("Frame","ElostirionDiscovery",UIParent,"ButtonFrameTemplate")
 frame:SetSize(680,530); frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:EnableMouse(true)
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
 if frame.Inset then frame.Inset:Hide() end
 if frame.SetTitle then frame:SetTitle("Elostirion | Quest Discovery") elseif frame.TitleText then frame.TitleText:SetText("Elostirion | Quest Discovery") end
 frame:SetMovable(true); frame:RegisterForDrag("LeftButton"); frame:SetScript("OnDragStart",frame.StartMoving); frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
 tinsert(UISpecialFrames,"ElostirionDiscovery")
 local location=label(frame,"GameFontNormalLarge",20,-36,"")
 local status=label(frame,"GameFontHighlightSmall",20,-59,"Database preview")
 label(frame,"GameFontNormal",20,-89,"Quest levels")
 local function edit(x)
  local e=CreateFrame("EditBox",nil,frame,"InputBoxTemplate"); e:SetSize(45,24); e:SetPoint("TOPLEFT",x,-83); e:SetAutoFocus(false); e:SetNumeric(true); e:SetMaxLetters(2)
  e:SetScript("OnEnterPressed",function(self) self:ClearFocus(); refresh() end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusLost",function() if refresh then refresh() end end); return e
 end
 local low,high=edit(108),edit(177); label(frame,"GameFontHighlight",158,-89,"to")
 local function button(x,w,name,fn)
  local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate"); b:SetSize(w,24); b:SetPoint("TOPLEFT",x,-83); b:SetText(name); b:SetScript("OnClick",fn)
 end
 button(240,95,"My level",function() local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2)); refresh() end)
 button(340,95,"Include low",function() low:SetNumber(1); refresh() end)
 local function check(x,name,y)
  local b=CreateFrame("CheckButton",nil,frame,"UICheckButtonTemplate"); b:SetPoint("TOPLEFT",x,y or -111); b:SetChecked(false); label(b,"GameFontHighlight",30,-8,name); b:SetScript("OnClick",function() refresh() end); return b
 end
 local solo=check(16,"Solo only (next release)"); solo:SetChecked(false); solo:Disable(); local locked=check(265,"Include locked quests"); locked:SetChecked(true)
 local allZones=check(16,"All zones",-140)
 local accepted=check(190,"Include accepted",-140)
 local completed=check(390,"Include completed",-140)
 local scroll=CreateFrame("ScrollFrame","ElostirionDiscoveryScroll",frame,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",20,-180); scroll:SetPoint("BOTTOMRIGHT",-35,35)
 local child=CreateFrame("Frame",nil,scroll); child:SetSize(610,1); scroll:SetScrollChild(child)
 local rows,expanded,collapsed={},{},{}
 local function row(i)
  if rows[i] then return rows[i] end
  local b=CreateFrame("Button",nil,child); b:SetWidth(610); b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  b.title=label(b,"GameFontNormal",8,-5,""); b.sub=label(b,"GameFontHighlightSmall",24,-24,""); b.sub:SetWidth(570); b.sub:SetJustifyH("LEFT")
  rows[i]=b; return b
 end
 refresh=function()
  location:SetText((GetZoneText() or "Unknown zone").."  |  Level "..UnitLevel("player"))
  for _,b in ipairs(rows) do b:Hide() end
  local a,z=low:GetNumber(),high:GetNumber(); local y,i=0,0
  local ok,records,message=pcall(readRecords,a,z,allZones:GetChecked(),accepted:GetChecked(),completed:GetChecked())
  samples=ok and records or {}; status:SetText(ok and message or ("Database error: "..tostring(records)))
  for _,section in ipairs(sections) do
   local matching={}
   for _,q in ipairs(samples) do if q.section==section and q.level>=a and q.level<=z and (not solo:GetChecked() or not q.group) and (not q.locked or locked:GetChecked()) then matching[#matching+1]=q end end
   if section=="Likely available" or section=="Availability unknown" or (section=="Requires prerequisites" and locked:GetChecked()) or (section=="Accepted quests" and accepted:GetChecked()) or (section=="Completed quests" and completed:GetChecked()) then
   i=i+1; local b=row(i); b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,-y); b:SetHeight(28); b.title:SetText((collapsed[section] and "+ " or "- ")..section.." ("..#matching..")"); b.sub:SetText(""); b:SetScript("OnClick",function() collapsed[section]=not collapsed[section]; refresh() end); b:Show(); y=y+28
   if not collapsed[section] then
    for _,q in ipairs(matching) do
     i=i+1; local r=row(i); local h=46
     r:ClearAllPoints(); r:SetPoint("TOPLEFT",0,-y); r.title:SetText("    ["..q.level.."] "..q.title); r.sub:SetText(q.place..(expanded[q.id] and ("\n"..q.detail) or "")); h=math.max(46,30+r.sub:GetStringHeight()); r:SetHeight(h); r:SetScript("OnClick",function() expanded[q.id]=not expanded[q.id]; refresh() end); r:Show(); y=y+h
    end
   end
  end
  end
  child:SetHeight(math.max(y,1))
 end
 local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2))
 frame:RegisterEvent("QUEST_LOG_UPDATE")
 frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
 frame:RegisterEvent("PLAYER_LEVEL_UP")
 frame:SetScript("OnEvent",function(self) if self:IsShown() then refresh() end end)
 frame:SetScript("OnShow",refresh); frame:Hide()
end
function ElostirionToggleDiscovery()
 if not frame then make() end
 if frame:IsShown() then frame:Hide() else frame:Show() end
end
SLASH_ELOSTIRIONDISCOVERY1="/eloquests"
SlashCmdList.ELOSTIRIONDISCOVERY=ElostirionToggleDiscovery
