local frame, refresh, openClassQuests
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
local function zoneMaps()
 local lib=LibQuestieDB
 if not lib then return {},{} end
 local db=lib.Support.Get("ZoneDB")
 local function decode(v) return type(v)=="string" and assert(loadstring(v))() or v or {} end
 local maps={}
 for area,map in pairs(decode(db.private.areaIdToUiMapId)) do maps[area]=map end
 for area,map in pairs(decode(db.private.areaIdToUiMapIdOverride)) do maps[area]=map end
 local names={}
 for key,area in pairs(db.zoneIDs or {}) do
  if type(key)=="string" and type(area)=="number" then
   local name=key:lower():gsub("_"," "):gsub("(%a)([%w']*)",function(a,b) return a:upper()..b end)
   if not names[area] or name<names[area] then names[area]=name end
  end
 end
 return maps,names
end
local function dungeonAreas()
 local lib=LibQuestieDB
 if not lib then return {} end
 local db=lib.Support.Get("ZoneDB")
 local result={}
 -- Explicit Classic/Forever five-player locations, not the shared instance catalog.
 local entries={
  {"Ragefire Chasm","RAGEFIRE_CHASM"},{"Wailing Caverns","WAILING_CAVERNS"},
  {"The Deadmines","THE_DEADMINES"},{"Shadowfang Keep","SHADOWFANG_KEEP"},
  {"Blackfathom Deeps","BLACKFATHOM_DEEPS"},{"The Stockade","THE_STOCKADE"},
  {"Gnomeregan","GNOMEREGAN"},{"Razorfen Kraul","RAZORFEN_KRAUL"},
  {"Scarlet Monastery","SCARLET_MONASTERY"},{"Razorfen Downs","RAZORFEN_DOWNS"},
  {"Uldaman","ULDAMAN"},{"Zul'Farrak","ZUL_FARRAK","ZULFARRAK"},
  {"Maraudon","MARAUDON"},{"Sunken Temple","THE_TEMPLE_OF_ATAL_HAKKAR","SUNKEN_TEMPLE","TEMPLE_OF_ATAL_HAKKAR"},
  {"Blackrock Depths","BLACKROCK_DEPTHS"},{"Blackrock Spire","BLACKROCK_SPIRE"},
  {"Dire Maul","DIRE_MAUL"},{"Scholomance","SCHOLOMANCE"},{"Stratholme","STRATHOLME"},
  {"Ruins of Lordaeron","RUINS_OF_LORDAERON"},{"The Hall of Thanes","THE_HALL_OF_THANES"},
  {"City of Dalaran","CITY_OF_DALARAN"}
 }
 for _,entry in ipairs(entries) do
  for i=2,#entry do local area=db.zoneIDs[entry[i]]; if area then result[area]=entry[1]; break end end
 end
 return result
end
local function readRecords(a,z,selectedZone,includeAccepted,includeCompleted,classOnly,includePvP,includeRepeatable)
 local lib=LibQuestieDB
 if not lib or not QuestDB then return {}, "QuestieDB missing or disabled. Install the Forever edition." end
 local ok,msg=lib.RequireContract(4)
 if not ok then return {}, tostring(msg) end
 local _,_,race=UnitRace("player")
 local _,class=UnitClass("player")
 local raceMask=lib.Enum.raceMaskById[race]
 local classMask=lib.Enum.classKeys[class]
 if not raceMask or not classMask then return {}, "Unknown character race or class" end
 local allZones=selectedZone=="all"
 local current=type(selectedZone)=="number" and selectedZone or C_Map.GetBestMapForUnit("player")
 local multi=type(selectedZone)=="table"
 local maps,areaNames=zoneMaps()
 if not allZones and not multi and (not current or type(maps)~="table") then return {}, "Current zone unavailable; select All zones" end
 local function inZone(area)
  if multi then
   if selectedZone.dungeon then return false end
   for map in pairs(selectedZone) do if mapMatches(maps[area],map) then return true end end
   return false
  end
  return maps and mapMatches(maps[area],current)
 end
 local function field(key,id)
  if QuestDB[key] then return QuestDB[key](id) end
 end
 -- Quest flags and battleground categories are available without loading quest data.
 local battlegrounds={[2597]=true,[3277]=true,[3358]=true}
 local function isRepeatable(id)
  local special=field("specialFlags",id)
  local flags=field("questFlags",id)
  -- QuestieDB special flag 1 is repeatable; quest flags 4096/32768 are daily/weekly.
  return (type(special)=="number" and special%2==1)
   or (type(flags)=="number" and (math.floor(flags/4096)%2==1 or math.floor(flags/32768)%2==1))
 end
 local function isPvP(id)
  local flags=field("questFlags",id)
  if type(flags)=="number" and math.floor(flags/8192)%2==1 then return true end
  local area=field("zoneOrSort",id)
  if area==-25 or battlegrounds[area] then return true end
  local tag=C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(id)
  return tag and tag.tagID==41 or false
 end
 local dungeon=type(selectedZone)=="table" and selectedZone.dungeon
 local function dungeonMatch(id)
  if not dungeon then return false end
  local function areaMatch(area)
   return area==dungeon or (maps[dungeon] and mapMatches(maps[area],maps[dungeon]))
  end
  local function entity(db,sid)
   if db.zoneID and areaMatch(db.zoneID(sid)) then return true end
   for area in pairs(db.spawns and db.spawns(sid) or {}) do if areaMatch(area) then return true end end
   return false
  end
  local function item(sid,seen,depth)
   if seen[sid] or depth>5 then return false end
   seen[sid]=true
   for _,pair in ipairs({{"npcDrops",NpcDB},{"objectDrops",ObjectDB},{"vendors",NpcDB}}) do
    for _,source in ipairs(ItemDB[pair[1]] and ItemDB[pair[1]](sid) or {}) do if entity(pair[2],source) then return true end end
   end
   for _,source in ipairs(ItemDB.itemDrops and ItemDB.itemDrops(sid) or {}) do if item(source,seen,depth+1) then return true end end
   return false
  end
  if areaMatch(field("zoneOrSort",id)) then return true end
  for _,key in ipairs({"startedBy","finishedBy","objectives"}) do
   local data=field(key,id) or {}
   for _,pair in ipairs({{1,NpcDB},{2,ObjectDB},{3,ItemDB}}) do
    if key~="finishedBy" or pair[1]~=3 then
     for _,entry in ipairs(data[pair[1]] or {}) do
      local sid=key=="objectives" and entry[1] or entry
      if type(sid)=="number" then
       if pair[2]==ItemDB then if item(sid,{},0) then return true end
       elseif entity(pair[2],sid) then return true end
      end
     end
    end
   end
   if key=="objectives" then for _,entry in ipairs(data[5] or {}) do for _,sid in ipairs(entry[1] or {}) do if entity(NpcDB,sid) then return true end end end end
  end
  return false
 end
 local function locationOf(db,id)
  local places={}
  if db.spawns then
   for area,points in pairs(db.spawns(id) or {}) do
    local map=maps and maps[area]
    local info=map and C_Map.GetMapInfo(map)
    local p=points[1]
    if info and p and p[1] and p[2] and p[1]>=0 and p[1]<=100 and p[2]>=0 and p[2]<=100 then
     places[#places+1]=string.format("%s (%.1f, %.1f)",info.name,p[1],p[2])
    elseif info then places[#places+1]=info.name
    elseif areaNames[area] then places[#places+1]=areaNames[area] end
   end
  end
  if #places==0 and db.zoneID then
   local area=db.zoneID(id)
   local map=area and maps and maps[area]
   local info=map and C_Map.GetMapInfo(map)
   if info then places[1]=info.name elseif area and areaNames[area] then places[1]=areaNames[area] end
  end
  table.sort(places)
  return places[1] or "Location unknown"
 end
 local function itemSources(id,indent,seen,depth)
  if seen[id] or depth>3 then return {} end
  seen[id]=true
  local lines={}
  for _,entry in ipairs({{"npcDrops",NpcDB,"Dropped by: "},{"objectDrops",ObjectDB,"Found in: "},{"vendors",NpcDB,"Sold by: "}}) do
   local getter=ItemDB[entry[1]]
   local ids=getter and getter(id) or {}
   for i,sid in ipairs(ids) do
    if i>5 then lines[#lines+1]=indent.."Additional sources: "..(#ids-5); break end
    local rank=entry[2]==NpcDB and NpcDB.rank and NpcDB.rank(sid)
    local tag=(rank==1 or rank==2 or rank==3) and " (elite/boss)" or ""
    lines[#lines+1]=indent..entry[3]..(entry[2].name(sid) or "Unknown source")..tag
    lines[#lines+1]=indent.."  "..locationOf(entry[2],sid)
   end
  end
  for i,sid in ipairs(ItemDB.itemDrops and ItemDB.itemDrops(id) or {}) do
   if i>5 then break end
   lines[#lines+1]=indent.."Contained in: "..(ItemDB.name(sid) or "Unknown item")
   for _,line in ipairs(itemSources(sid,indent.."  ",seen,depth+1)) do lines[#lines+1]=line end
  end
  for i,qid in ipairs(ItemDB.questRewards and ItemDB.questRewards(id) or {}) do
   if i>5 then break end
   lines[#lines+1]=indent.."Reward from: "..(QuestDB.name(qid) or "Unknown quest")
  end
  if #lines==0 then lines[1]=indent.."Item source unknown" end
  return lines
 end
 local function objectiveDetails(id)
  local objectives,locations={},{}
  local function add(list,value) if type(value)=="string" and value~="" then list[#list+1]=value end end
  local raw=field("objectivesText",id)
  if type(raw)=="string" then add(objectives,raw) elseif type(raw)=="table" then for _,v in ipairs(raw) do add(objectives,v) end end
  local obj=field("objectives",id) or {}
  local function entity(db,sid)
   local name=db.name(sid) or "Unknown target"
   local places={}
   for area,points in pairs(db.spawns and db.spawns(sid) or {}) do
    local map=maps[area]; local info=map and C_Map.GetMapInfo(map)
    local zone=info and info.name or areaNames[area]
    if zone then
     local coords={}
     for _,p in ipairs(points) do
      if type(p)=="table" and type(p[1])=="number" and type(p[2])=="number" and p[1]>=0 and p[1]<=100 and p[2]>=0 and p[2]<=100 then
       coords[#coords+1]=string.format("%.1f, %.1f",p[1],p[2]); if #coords>=3 then break end
      end
     end
     places[#places+1]=zone..(#coords>0 and (" ("..table.concat(coords,"; ")..")") or "")
    end
   end
   table.sort(places)
   add(locations,name)
   if #places==0 then add(locations,"  "..locationOf(db,sid)) else for _,p in ipairs(places) do add(locations,"  "..p) end end
  end
  local seen={}
  local hasText=#objectives>0
  for _,pair in ipairs({{1,NpcDB},{2,ObjectDB},{3,ItemDB}}) do
   for _,entry in ipairs(obj[pair[1]] or {}) do
    local sid=entry[1]
    if type(sid)=="number" then
     local name=pair[2].name(sid) or "Unknown target"
     if not hasText then add(objectives,type(entry[2])=="string" and entry[2] or name) end
     if pair[2]==ItemDB then
      add(locations,name)
      for _,line in ipairs(itemSources(sid,"  ",{},0)) do add(locations,line) end
     else entity(pair[2],sid) end
    end
   end
  end
  for _,entry in ipairs(obj[5] or {}) do
   for _,sid in ipairs(entry[1] or {}) do if not seen[sid] then seen[sid]=true; entity(NpcDB,sid) end end
  end
  return table.concat(objectives,"\n"),table.concat(locations,"\n")
 end
 local function questTitle(id)
  local level=QuestDB.questLevel(id)
  return (level and level>0 and ("["..level.."] ") or "")..(QuestDB.name(id) or "Unknown quest")
 end
 local function describe(id,indent,withTitle)
  indent=indent or ""
  local lines={}
  if withTitle then lines[#lines+1]=indent.."|Heloquest:"..id.."|h"..questTitle(id).."|h"; indent=indent.."  " end
  local start=QuestDB.startedBy(id) or {}
  local found=false
  for _,entry in ipairs({{start[1],NpcDB},{start[2],ObjectDB},{start[3],ItemDB}}) do
   for _,sid in ipairs(entry[1] or {}) do
    if entry[2] then
     found=true
     lines[#lines+1]=indent..(entry[2]==ItemDB and "Requires item: " or "Started by: ")..(entry[2].name(sid) or "Unknown starter")
     if entry[2]==ItemDB then
      for _,line in ipairs(itemSources(sid,indent.."  ",{},0)) do lines[#lines+1]=line end
     else lines[#lines+1]=indent..locationOf(entry[2],sid) end
    end
   end
  end
  if not found then lines[#lines+1]=indent.."Starter unknown" end
  return table.concat(lines,"\n")
 end
 local professionRanks={}
 local professionsKnown=false
 if GetProfessions and GetProfessionInfo then
  for _,index in pairs({GetProfessions()}) do
   local name,_,rank,_,_,_,line=GetProfessionInfo(index)
   if name and type(rank)=="number" and type(line)=="number" then
    professionRanks[line]=rank; professionsKnown=true
   end
  end
 end
 local function availability(id)
  local lines,unknown,blocked={},false,false
  local function add(t) lines[#lines+1]=t end
  local function done(q) return q>0 and C_QuestLog.IsQuestFlaggedCompleted(q) end
  local function active(q) return q>0 and C_QuestLog.IsOnQuest(q) end
  local function chain(q,depth,seen)
   if depth>5 or seen[q] then return end
   seen[q]=true
   local indent=string.rep("  ",depth)
   if active(q) then
    add(indent.."|Heloquest:"..q.."|h"..questTitle(q).."|h")
    add(indent.."  |cff85b8efAlready in your quest log|r")
    if C_QuestLog.IsComplete and C_QuestLog.IsComplete(q) then
     add(indent.."  Ready to turn in.")
    else
     add(indent.."  Complete and turn in this quest.")
    end
    return
   end
   add(describe(q,indent,true))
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
   elseif p<=0 then unknown=true; add("An additional quest condition could not be interpreted.") end
  end
  local any=false
  for _,p in ipairs(single) do if done(p) or (p==enabling and active(p)) then any=true end end
  if #single>0 and not any then
   blocked=true; add(#single==1 and "Required quest:" or "Complete one of:")
   for _,p in ipairs(single) do if p>0 then chain(p,0,seen) else unknown=true; add("An alternative quest condition could not be interpreted.") end end
  end
  if enabling>0 and not done(enabling) and not active(enabling) then
   blocked=true; add("Accept or complete:"); chain(enabling,0,seen)
  end
  local untilId=field("availableUntilCompleted",id) or 0
  if done(untilId) then return "Availability unknown", "May no longer be available after: ".."\n"..describe(untilId,"",true) end
  for _,p in ipairs(field("exclusiveTo",id) or {}) do
   if done(p) or active(p) then return "Availability unknown","May no longer be obtainable. "..(done(p) and "Already completed: " or "Currently accepted: ")..questTitle(p) end
  end
  local skills={[164]="Blacksmithing",[165]="Leatherworking",[171]="Alchemy",[182]="Herbalism",[185]="Cooking",[186]="Mining",[197]="Tailoring",[202]="Engineering",[333]="Enchanting",[356]="Fishing",[393]="Skinning",[129]="First Aid",[755]="Jewelcrafting",[773]="Inscription",[633]="Lockpicking"}
  local function skillRank(skill)
   if professionRanks[skill]~=nil then return professionRanks[skill],skills[skill] end
   if professionsKnown and skills[skill] and skill~=633 then return 0,skills[skill] end
   if GetNumSkillLines and GetSkillLineInfo and skills[skill] then
    for i=1,GetNumSkillLines() do
     local name,header,_,rank=GetSkillLineInfo(i)
     if not header and name==skills[skill] then return rank,name end
    end
   end
  end
  local skill=field("requiredSkill",id)
  if type(skill)=="table" and skill[1] and skill[1]>0 then
   local rank,name=skillRank(skill[1])
   local need=skill[2] or 0
   local msg="Requires "..(name or skills[skill[1]] or "profession skill").." ("..need..")"
   if rank then
    if rank==0 then blocked=true; add(msg.." - profession not learned") elseif rank<need then blocked=true; add(msg.." - you have "..rank) end
   else unknown=true; add(msg.." - your skill could not be confirmed") end
  end
  local function standing(value)
   local names={{42000,"Exalted"},{21000,"Revered"},{9000,"Honored"},{3000,"Friendly"},{0,"Neutral"},{-3000,"Unfriendly"},{-6000,"Hostile"},{-42000,"Hated"}}
   for _,entry in ipairs(names) do if value>=entry[1] then return value==entry[1] and entry[2] or (entry[2].." ("..value.." reputation)") end end
   return tostring(value).." reputation"
  end
  for _,key in ipairs({"requiredMinRep","requiredMaxRep"}) do
   local rep=field(key,id)
   if type(rep)=="table" and rep[1] and rep[1]>0 and rep[2] then
    local name,value
    if C_Reputation and C_Reputation.GetFactionDataByID then
     local data=C_Reputation.GetFactionDataByID(rep[1])
     if data then name,value=data.name,data.currentStanding end
    elseif GetFactionInfoByID then
     local n,_,_,_,_,v=GetFactionInfoByID(rep[1]); name,value=n,v
    end
    local minimum=key=="requiredMinRep"
    local msg=(minimum and "Requires at least " or "Requires reputation no higher than ")..standing(rep[2]).." with "..(name or "an unconfirmed faction")
    if type(value)=="number" then
     if (minimum and value<rep[2]) or (not minimum and value>rep[2]) then blocked=true; add(msg) end
    else unknown=true; add(msg.." - your standing could not be confirmed") end
   end
  end
  for _,sid in ipairs(field("requiredSourceItems",id) or {}) do
   local count=GetItemCount and GetItemCount(sid)
   if not count or count==0 then
    if count then blocked=true else unknown=true end
    add("Requires item: "..(ItemDB.name(sid) or "Unknown item"))
    for _,line in ipairs(itemSources(sid,"  ",{},0)) do add(line) end
   end
  end
  local parent=field("parentQuest",id)
  if parent and parent>0 then add("Part of: "..questTitle(parent)) end
  local breadcrumb=field("breadcrumbForQuestId",id)
  if breadcrumb and breadcrumb>0 then add("Introductory quest leading to: "..questTitle(breadcrumb)) end
  if blocked then return "Requires prerequisites",table.concat(lines,"\n") end
  if unknown then return "Availability unknown",#lines>0 and table.concat(lines,"\n") or "An additional quest condition could not be interpreted." end
  return "Likely available",table.concat(lines,"\n")
 end
 -- 0 = no known group obstacle, 1 = uncertain, 2 = group obstacle.
 local instances={}
 local zoneDB=lib.Support.Get("ZoneDB")
 for _,area in pairs(zoneDB.instanceIdToAreaId or {}) do instances[area]=true end
 local function areaGroup(area)
  if not area or area<=0 then return false end
  if instances[area] then return true end
  local map=maps[area]
  local info=map and C_Map.GetMapInfo(map)
  return info and info.mapType==4 or false
 end
 local function entityRisk(db,id,combat)
  local rank=combat and db==NpcDB and NpcDB.rank(id)
  if rank==1 or rank==2 or rank==3 then return 2 end
  local outdoor,indoor=false,false
  for area,points in pairs(db.spawns and db.spawns(id) or {}) do
   local dungeon=areaGroup(area)
   for _,p in ipairs(points) do if p[1]==-1 and p[2]==-1 then dungeon=true end end
   if dungeon then indoor=true else outdoor=true end
  end
  if outdoor then return combat and rank==nil and 1 or 0 end
  if indoor or (db.zoneID and areaGroup(db.zoneID(id))) then return 2 end
  return 1
 end
 local function itemRisk(id,seen,depth)
  if depth>8 or seen[id] then return 1 end
  seen[id]=true
  local best,found=2,false
  for _,entry in ipairs({{"npcDrops",NpcDB,true},{"objectDrops",ObjectDB,false},{"vendors",NpcDB,false}}) do
   for _,sid in ipairs(ItemDB[entry[1]] and ItemDB[entry[1]](id) or {}) do
    found=true; best=math.min(best,entityRisk(entry[2],sid,entry[3]))
   end
  end
  for _,sid in ipairs(ItemDB.itemDrops and ItemDB.itemDrops(id) or {}) do
   found=true; best=math.min(best,itemRisk(sid,seen,depth+1))
  end
  if #(ItemDB.questRewards and ItemDB.questRewards(id) or {})>0 then found=true; best=math.min(best,1) end
  seen[id]=nil
  return found and best or 1
 end
 local function questRisk(id,seen,depth)
  if id<=0 or depth>20 or seen[id] then return 1 end
  if C_QuestLog.IsQuestFlaggedCompleted(id) then return 0 end
  if not QuestDB.Exists(id) then return 1 end
  if C_QuestLog.IsOnQuest(id) and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) then return 0 end
  seen[id]=true
  local risk=areaGroup(field("zoneOrSort",id)) and 2 or 0
  local function add(v) risk=math.max(risk,v) end
  local active=C_QuestLog.IsOnQuest(id)
  if not active then
   local start=field("startedBy",id) or {}
   local best,found=2,false
   for _,entry in ipairs({{start[1],NpcDB},{start[2],ObjectDB},{start[3],ItemDB}}) do
    for _,sid in ipairs(entry[1] or {}) do
     found=true
     best=math.min(best,entry[2]==ItemDB and itemRisk(sid,{},0) or entityRisk(entry[2],sid,false))
    end
   end
   add(found and best or 1)
   for _,p in ipairs(field("preQuestGroup",id) or {}) do add(questRisk(p,seen,depth+1)) end
   local alternatives=field("preQuestSingle",id) or {}
   if #alternatives>0 then
    local best=2
    local enabling=field("availableStartingWith",id)
    for _,p in ipairs(alternatives) do
     local v=(p==enabling and p>0 and C_QuestLog.IsOnQuest(p)) and 0 or questRisk(p,seen,depth+1)
     best=math.min(best,v)
    end
    add(best)
   end
   local enabling=field("availableStartingWith",id)
   if enabling and enabling>0 and not C_QuestLog.IsOnQuest(enabling) then add(questRisk(enabling,seen,depth+1)) end
   for _,sid in ipairs(field("requiredSourceItems",id) or {}) do add(itemRisk(sid,{},0)) end
  end
  local obj=field("objectives",id) or {}
  for _,entry in ipairs(obj[1] or {}) do add(entityRisk(NpcDB,entry[1],true)) end
  for _,entry in ipairs(obj[2] or {}) do add(entityRisk(ObjectDB,entry[1],false)) end
  for _,entry in ipairs(obj[3] or {}) do add(itemRisk(entry[1],{},0)) end
  for _,entry in ipairs(obj[5] or {}) do
   local best=2
   for _,sid in ipairs(entry[1] or {}) do best=math.min(best,entityRisk(NpcDB,sid,true)) end
   add(#(entry[1] or {})>0 and best or 1)
  end
  if obj[4] or #(obj[6] or {})>0 or field("triggerEnd",id) or #(field("extraObjectives",id) or {})>0 then add(1) end
  local finish=field("finishedBy",id) or {}
  local best,found=2,false
  for _,entry in ipairs({{finish[1],NpcDB},{finish[2],ObjectDB}}) do
   for _,sid in ipairs(entry[1] or {}) do found=true; best=math.min(best,entityRisk(entry[2],sid,false)) end
  end
  if found then add(best) else add(1) end
  seen[id]=nil
  return risk
 end
 local function record(id)
  if not QuestDB.Exists(id) then return end
  local section,detail
  if C_QuestLog.IsOnQuest(id) then section,detail="Accepted quests","Already in quest log"
  elseif C_QuestLog.IsQuestFlaggedCompleted(id) then section,detail="Completed quests","Previously completed"
  else section,detail=availability(id) end
  local risk=questRisk(id,{},0)
  local related,seen={},{}
  for _,key in ipairs({"preQuestGroup","preQuestSingle","availableStartingWith","parentQuest","breadcrumbForQuestId","nextQuestInChain"}) do
   local ids=field(key,id)
   if type(ids)=="number" then ids={ids} end
   if type(ids)=="table" then for _,qid in ipairs(ids) do
    if type(qid)=="number" and qid>0 and qid~=id and not seen[qid] and QuestDB.Exists(qid) then
     seen[qid]=true; related[#related+1]={id=qid,title=questTitle(qid),kind=key}
    end
   end end
  end
  return {id=id,risk=risk,section=section,locked=section=="Requires prerequisites",level=QuestDB.questLevel(id) or 0,title=QuestDB.name(id) or "Unknown quest",detail=describe(id),requirements=detail,soloNote=risk==2 and "Known elite, dungeon or group obstacle" or risk==1 and "Solo suitability unknown" or "",related=related,loadObjectives=function() return objectiveDetails(id) end}
 end
 local result={}
 for _,id in ipairs(QuestDB.GetAllIds()) do
  local requiredClass=QuestDB.requiredClasses(id)
  local level=(not classOnly or requiredClass==classMask) and QuestDB.questLevel(id)
  local accepted=level and level>=a and level<=z and C_QuestLog.IsOnQuest(id)
  local completed=level and level>=a and level<=z and C_QuestLog.IsQuestFlaggedCompleted(id)
  if level and level>=a and level<=z and (not accepted or includeAccepted) and (accepted or not completed or includeCompleted)
   and (includeRepeatable or not isRepeatable(id)) and (includePvP or not isPvP(id)) and allows(QuestDB.requiredRaces(id),raceMask) and allows(requiredClass,classMask) then
   if allZones then result[#result+1]=record(id) else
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
   if (dungeon and dungeonMatch(id)) or (not dungeon and (allZones or localStarter or (not hasStarterLocation and inZone(QuestDB.zoneOrSort(id))))) then
   result[#result+1]=record(id)
   end
   end
  end
 end
 table.sort(result,function(x,y) if x.level==y.level then return x.title<y.title end return x.level<y.level end)
 return result,#result.." quests found",record
end
local function questXPForDisplay(id)
 if C_QuestLog.IsOnQuest(id) and C_QuestLog.GetQuestRewardXP then
  local ok,xp=pcall(C_QuestLog.GetQuestRewardXP,id)
  if ok and type(xp)=="number" and xp>0 then return xp,"XP" end
 end
 local lib=LibQuestieDB
 if not lib or not lib.Support then return end
 local ok,data=pcall(lib.Support.Get,"QuestXP")
 local entry=ok and data and data.db and data.db[id]
 if type(entry)=="table" and type(entry[2])=="number" and entry[2]>0 then
  return entry[2],"base XP"
 end
end
local marker
local function showQuestLocation(map,x,y)
 if not WorldMapFrame then return end
 if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
 WorldMapFrame:SetMapID(map)
 local canvas=WorldMapFrame.GetCanvasContainer and WorldMapFrame:GetCanvasContainer()
 if not canvas then return end
 if not marker then
  marker=CreateFrame("Frame",nil,canvas)
  marker:SetSize(20,20); marker:SetFrameLevel(canvas:GetFrameLevel()+50)
  local t=marker:CreateTexture(nil,"OVERLAY"); t:SetAllPoints(); t:SetTexture("Interface\\Buttons\\WHITE8X8"); t:SetVertexColor(1,.8,.2,1); t:SetRotation(math.pi/4); t:SetSize(12,12); t:ClearAllPoints(); t:SetPoint("CENTER")
  WorldMapFrame:HookScript("OnHide",function() marker:Hide() end)
 end
 marker.map=map; marker.x=x; marker.y=y
 marker:SetScript("OnUpdate",function(self)
  if WorldMapFrame:GetMapID()~=self.map then self:Hide(); return end
  self:ClearAllPoints(); self:SetPoint("CENTER",canvas,"TOPLEFT",canvas:GetWidth()*self.x/100,-canvas:GetHeight()*self.y/100)
 end)
 marker:Show()
 if WorldMapFrame.Raise then WorldMapFrame:Raise() end
end
EvergreenShowReferenceLocation=showQuestLocation
local function label(parent,style,x,y,value)
 local t=parent:CreateFontString(nil,"OVERLAY",style or "GameFontNormal")
 EvergreenUI.type(t,14,style=="GameFontNormalLarge")
 t:SetPoint("TOPLEFT",x,y); t:SetText(value); return t
end
local function make()
 EvergreenDB=EvergreenDB or {}; EvergreenDB.discovery=EvergreenDB.discovery or {}
 local prefs=EvergreenDB.discovery
 local save
 frame=CreateFrame("Frame","EvergreenDiscovery",UIParent,"ButtonFrameTemplate")
 frame:SetSize(EvergreenUI.windowWidth,EvergreenUI.windowHeight); frame:SetPoint("CENTER"); frame:SetFrameStrata("MEDIUM"); frame:SetToplevel(true); frame:SetClampedToScreen(true); frame:EnableMouse(true)
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
 if frame.Inset then frame.Inset:Hide() end
 EvergreenUI.window(frame,"Evergreen | Quest Discovery")
 if frame.SetTitle then frame:SetTitle("Evergreen | Quest Discovery") elseif frame.TitleText then frame.TitleText:SetText("Evergreen | Quest Discovery") end
 frame:SetMovable(true); frame:RegisterForDrag("LeftButton"); frame:SetScript("OnMouseDown",function(self) self:Raise() end); frame:SetScript("OnDragStart",function(self) self:Raise(); self:StartMoving() end); frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); if save then save() end end)
 tinsert(UISpecialFrames,"EvergreenDiscovery")
 local location=label(frame,"GameFontNormalLarge",20,-36,""); location:Hide()
 local status=label(frame,"GameFontHighlightSmall",720,-83,"")
 local help=CreateFrame("Button",nil,frame); help:SetSize(22,22); help:SetPoint("TOPRIGHT",-15,-35); help:SetNormalFontObject("GameFontNormal"); help:SetText("?")
 help:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Quest Discovery"); GameTooltip:AddLine("Availability and solo suitability are estimated from QuestieDB and your character. Server-specific conditions may be missing.",1,1,1,true); GameTooltip:Show() end)
 help:SetScript("OnLeave",function() GameTooltip:Hide() end)
 label(frame,"GameFontNormal",365,-43,"Levels")
 local function edit(x)
  local e=CreateFrame("EditBox",nil,frame,"InputBoxTemplate"); e:SetSize(45,24); e:SetPoint("TOPLEFT",x,-37); e:SetAutoFocus(false); e:SetNumeric(true); e:SetMaxLetters(2)
  e:SetScript("OnEnterPressed",function(self) self:ClearFocus(); refresh() end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusLost",function() if refresh then refresh() end end); return e
 end
 local low,high=edit(420),edit(485); label(frame,"GameFontHighlight",468,-43,"to")
 local function button(x,w,name,fn)
  local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate"); b:SetSize(w,24); b:SetPoint("TOPLEFT",x,-37); b:SetText(name); b:SetScript("OnClick",fn)
 end
 button(540,95,"My level",function() local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2)); refresh() end)
 button(640,95,"Include low",function() low:SetNumber(1); refresh() end)
 local classOnly=false
 local classSnapshot,restoreClassSearch
 -- Keep the existing checkbutton state objects for refresh and persistence.
 local state=CreateFrame("Frame",nil,frame); state:Hide()
 local function check()
  local b=CreateFrame("CheckButton",nil,state,"UICheckButtonTemplate")
  b:SetChecked(false); return b
 end
 local solo,locked,accepted,completed,pvp,repeatable,classFilter=check(),check(),check(),check(),check(),check(),check()
 local filters=CreateFrame("Frame","EvergreenDiscoveryFiltersDropdown",frame,"UIDropDownMenuTemplate")
 filters:SetPoint("TOPLEFT",550,-74)
 UIDropDownMenu_SetWidth(filters,120)
 UIDropDownMenu_SetText(filters,"Filters")
 UIDropDownMenu_Initialize(filters,function(_,level)
  if level~=1 then return end
  local function heading(name)
   local info=UIDropDownMenu_CreateInfo()
   info.text=name; info.isTitle=true; info.notCheckable=true
   UIDropDownMenu_AddButton(info,level)
  end
  local function option(name,b)
   local info=UIDropDownMenu_CreateInfo()
   info.text=name; info.isNotRadio=true; info.keepShownOnClick=true
   info.checked=function() return b:GetChecked() end
   info.disabled=not b:IsEnabled()
   info.func=function()
    b:SetChecked(not b:GetChecked())
    if b==classFilter then
     classOnly=b:GetChecked()
     if not classOnly and restoreClassSearch then restoreClassSearch() end
    end
    refresh()
   end
   UIDropDownMenu_AddButton(info,level)
  end
  heading("Quest type")
  option("Solo only",solo); option("Class quests only",classFilter)
  option("Include PvP quests",pvp); option("Include repeatable quests",repeatable)
  heading("Quest status")
  option("Include locked quests",locked); option("Include accepted",accepted); option("Include completed",completed)
 end)
 local selectedZone="current"
 local selectedMaps={}
 if prefs.zone=="all" then selectedZone="all"
 elseif prefs.zone=="dungeon" and dungeonAreas()[prefs.dungeon] then selectedZone={dungeon=prefs.dungeon}
 elseif prefs.zone=="maps" and type(prefs.maps)=="table" then
  for map,enabled in pairs(prefs.maps) do if type(map)=="number" and enabled and C_Map.GetMapInfo(map) then selectedMaps[map]=true end end
  if next(selectedMaps) then selectedZone=selectedMaps end
 end
 local function zoneSummary()
  local names={}
  for map in pairs(selectedMaps) do local info=C_Map.GetMapInfo(map); names[#names+1]=info and info.name or tostring(map) end
  table.sort(names)
  if #names==0 then return "Current zone (automatic)" end
  if #names==1 then return names[1] end
  return #names.." zones selected"
 end
 label(frame,"GameFontNormal",20,-43,"Zone")
 local dropdown=CreateFrame("Frame","EvergreenDiscoveryZoneDropdown",frame,"UIDropDownMenuTemplate")
 dropdown:SetPoint("TOPLEFT",55,-33)
 UIDropDownMenu_SetWidth(dropdown,240)
 UIDropDownMenu_SetText(dropdown,selectedZone=="all" and "All zones" or (type(selectedZone)=="table" and selectedZone.dungeon and dungeonAreas()[selectedZone.dungeon]) or zoneSummary())
 UIDropDownMenu_Initialize(dropdown,function(self,level)
  local function add(name,value)
   local info=UIDropDownMenu_CreateInfo()
   info.text=name; info.checked=selectedZone==value
   info.func=function() selectedMaps={}; selectedZone=value; UIDropDownMenu_SetText(dropdown,name); CloseDropDownMenus(); refresh() end
   UIDropDownMenu_AddButton(info,level)
  end
  if level==1 then
   add("Current zone (automatic)","current"); add("All zones","all")
   local maps=zoneMaps()
   local groups={}
   local seen={}
   for _,map in pairs(maps) do
    if map>0 and not seen[map] then
     seen[map]=true
     local info=C_Map.GetMapInfo(map)
     if info and info.mapType==3 then
      local parent=C_Map.GetMapInfo(info.parentMapID)
      local group=parent and parent.name or "Other zones"
      groups[group]=groups[group] or {}
      groups[group][#groups[group]+1]={name=info.name,id=map}
     end
    end
   end
   for area,name in pairs(dungeonAreas()) do
    local group=name:sub(1,1):upper()<="M" and "Dungeons (A-M)" or "Dungeons (N-Z)"
    groups[group]=groups[group] or {}; groups[group][#groups[group]+1]={name=name,id=area,dungeon=true}
   end
   local names={}
   for name in pairs(groups) do names[#names+1]=name end
   table.sort(names)
   for _,name in ipairs(names) do
    table.sort(groups[name],function(a,b) return a.name<b.name end)
    local info=UIDropDownMenu_CreateInfo()
    info.text=name; info.notCheckable=true; info.hasArrow=true; info.value=groups[name]
    UIDropDownMenu_AddButton(info,level)
   end
  elseif level==2 and type(UIDROPDOWNMENU_MENU_VALUE)=="table" then
   for _,zone in ipairs(UIDROPDOWNMENU_MENU_VALUE) do
    local map,name=zone.id,zone.name
    local info=UIDropDownMenu_CreateInfo()
    info.text=name; info.isNotRadio=true; info.keepShownOnClick=true
    info.checked=function() return zone.dungeon and type(selectedZone)=="table" and selectedZone.dungeon==map or (not zone.dungeon and selectedMaps[map]==true) end
    info.func=function()
     if zone.dungeon then
      selectedMaps={}; selectedZone={dungeon=map}; solo:SetChecked(false); UIDropDownMenu_SetText(dropdown,name); CloseDropDownMenus(); refresh(); return
     end
     selectedMaps[map]=not selectedMaps[map] or nil
     selectedZone=next(selectedMaps) and selectedMaps or "current"
     UIDropDownMenu_SetText(dropdown,zoneSummary())
     refresh()
    end
    UIDropDownMenu_AddButton(info,level)
   end
  end
 end)
 local zoneHelp=CreateFrame("Button",nil,frame); zoneHelp:SetSize(285,24); zoneHelp:SetPoint("TOPLEFT",350,-174); zoneHelp:SetNormalFontObject("GameFontHighlightSmall"); zoneHelp:SetText("Select one or more zones")
 zoneHelp:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Selected zones"); if type(selectedZone)=="table" then local names={}; for map in pairs(selectedMaps) do local info=C_Map.GetMapInfo(map); names[#names+1]=info and info.name or tostring(map) end; table.sort(names); for _,name in ipairs(names) do GameTooltip:AddLine(name,1,1,1) end else GameTooltip:AddLine(selectedZone=="all" and "All zones" or "Current zone (automatic)",1,1,1) end; GameTooltip:Show() end)
 zoneHelp:SetScript("OnLeave",function() GameTooltip:Hide() end); zoneHelp:Hide()
 local rule=frame:CreateTexture(nil,"ARTWORK"); rule:SetColorTexture(.65,.43,.21,.8); rule:SetPoint("TOPLEFT",20,-117); rule:SetPoint("TOPRIGHT",-20,-117); rule:SetHeight(1)
 local function pane(name,x,y,w,h,paper) return EvergreenUI.pane(frame,name,x,y,w,h,paper) end
 local scroll,child=pane("EvergreenDiscoveryScroll",20,-127,350,438)
 local detailScroll,detailChild=pane("EvergreenDiscoveryDetailScroll",380,-127,500,438,true)
 local heading=label(detailChild,"GameFontNormalLarge",12,-12,"Select a quest")
 local function ink(font,size)
  EvergreenUI.ink(font,size)
 end
 EvergreenUI.type(heading,19,true)
 heading:SetTextColor(1,.82,.48); heading:SetWidth(448); heading:SetJustifyH("LEFT")
 local category=label(detailChild,"GameFontHighlightSmall",8,-38,"")
 ink(category,12); category:SetTextColor(unpack(EvergreenUI.colors.muted)); category:SetWidth(448); category:SetJustifyH("LEFT")
 local body=label(detailChild,"GameFontHighlight",8,-62,"")
 local lines={}
 body:Hide()
 local function renderLines(value,onQuest)
  for _,row in ipairs(lines) do row:Hide() end
  local maps=zoneMaps(); local byName={}
  for _,map in pairs(maps) do local info=C_Map.GetMapInfo(map); if info then byName[info.name]=map end end
  local y,n=0,0
  local function add(value,action,indent)
   n=n+1; local row=lines[n]
   if not row then
    row=CreateFrame("Button",nil,detailChild)
    row.text=row:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    ink(row.text,14); row.text:SetJustifyH("LEFT"); row.text:SetJustifyV("TOP"); row.text:SetWordWrap(true)
    row.text:SetPoint("TOPLEFT"); row.text:SetPoint("TOPRIGHT")
    lines[n]=row
   end
   row:ClearAllPoints(); row:SetPoint("TOPLEFT",body,"TOPLEFT",indent or 0,-y)
   row:SetWidth(448-(indent or 0)); row.text:SetText(value)
   row.text:SetTextColor(unpack(EvergreenUI.colors.body))
   row:SetHeight(math.max(16,row.text:GetStringHeight()))
   row:EnableMouse(action~=nil); row:SetScript("OnClick",action)
   row:SetScript("OnEnter",action and function(self) self.text:SetTextColor(1,1,1) end or nil)
   row:SetScript("OnLeave",action and function(self) self.text:SetTextColor(unpack(EvergreenUI.colors.link)) end or nil)
   if action then row.text:SetTextColor(unpack(EvergreenUI.colors.link)) end
   row:Show(); y=y+row:GetHeight()+7
  end
  for line in (value.."\n"):gmatch("(.-)\n") do
   local indent,id,caption=line:match("^(%s*)|Heloquest:(%d+)|h(.-)|h$")
   if id then
    local target=tonumber(id); add(caption,function() onQuest(target) end,#indent*4)
   else
    local zone,coords=line:match("^%s*(.-)%s+%(([%d%.%,%;%s]+)%)$")
    local map=zone and byName[zone]
    if map then
     for x,ycoord in coords:gmatch("(%d+%.?%d*),%s*(%d+%.?%d*)") do
      local mx,my=tonumber(x),tonumber(ycoord)
      add(zone.." ("..x..", "..ycoord..")",function() showQuestLocation(map,mx,my) end,8)
     end
    elseif line=="" then y=y+8
    else add(line,nil,0) end
   end
  end
  return y
 end
 ink(body,14); body:SetTextColor(unpack(EvergreenUI.colors.body)); body:SetWidth(448); body:SetJustifyH("LEFT"); body:SetJustifyV("TOP")
 if body.SetSpacing then body:SetSpacing(7) end
 local search=CreateFrame("EditBox",nil,frame,"InputBoxTemplate"); search:SetSize(260,24); search:SetPoint("TOPLEFT",80,-78); search:SetTextInsets(8,25,0,0); search:SetAutoFocus(false)
 label(frame,"GameFontNormal",20,-83,"Search")
 local sortMode=(prefs.sort=="Name" or prefs.sort=="XP") and prefs.sort or "Level"
 local ascending=prefs.ascending~=false
 local sortMenu=CreateFrame("Frame","EvergreenDiscoverySortDropdown",frame,"UIDropDownMenuTemplate")
 sortMenu:SetPoint("TOPLEFT",390,-74); UIDropDownMenu_SetWidth(sortMenu,125)
 local function sortCaption() return sortMode..(ascending and " (Asc)" or " (Desc)") end
 UIDropDownMenu_SetText(sortMenu,sortCaption())
 local render
 UIDropDownMenu_Initialize(sortMenu,function(_,level)
  for _,mode in ipairs({"Level","Name","XP"}) do
   for _,asc in ipairs({true,false}) do
    local info=UIDropDownMenu_CreateInfo()
    info.text=mode..(asc and " (Asc)" or " (Desc)")
    info.checked=sortMode==mode and ascending==asc
    info.func=function()
     sortMode=mode; ascending=asc; UIDropDownMenu_SetText(sortMenu,sortCaption())
     CloseDropDownMenus(); if render then render() end
    end
    UIDropDownMenu_AddButton(info,level)
   end
  end
 end)
 label(frame,"GameFontNormal",355,-83,"Sort")
 local clear=CreateFrame("Button",nil,search)
 clear:SetSize(20,20); clear:SetPoint("RIGHT",search,"RIGHT",-3,0)
 clear:SetNormalFontObject("GameFontHighlight"); clear:SetText("X")
 clear:SetScript("OnClick",function() search:SetText(""); search:ClearFocus() end)
 search:SetScript("OnTextChanged",function() if render then render() end end); search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
 local rows,collapsed={},type(prefs.collapsed)=="table" and prefs.collapsed or {} 
 local selectedId
 local history,relatedButtons={},{}
 local currentDetail,lookup
 local back=CreateFrame("Button",nil,detailChild,"UIPanelButtonTemplate"); back:SetSize(75,22); back:SetPoint("TOPRIGHT",-8,-4); back:SetText("Back"); back:Hide()
 heading:SetWidth(355)
 local showDetail
 showDetail=function(q,reset)
  currentDetail=q
  back:SetShown(#history>0)
  for _,b in ipairs(relatedButtons) do b:Hide() end
  heading:SetText(q and ("["..q.level.."] "..q.title) or "Select a quest")
  local xp,xpLabel
  if q then xp,xpLabel=questXPForDisplay(q.id) end
  category:SetText(q and (q.section..(xp and ("  |  "..xp.." "..xpLabel) or "")) or "")
  local parts={}
  local function section(title,value)
   if value and value~="" then parts[#parts+1]="|cffe8bd78"..title.."|r\n"..value:gsub("|cffffd36a","|cffe8bd78"):gsub("|cff85b8ef","|cff9fc8ef") end
  end
  if q then
   section("Quest giver",q.detail)
   local ok,objectives,locations=pcall(q.loadObjectives)
   if ok then section("Objectives",objectives); section("Objective locations",locations) end
   section(q.locked and "Prerequisites" or "Availability details",q.requirements)
   section("Group requirements",q.soloNote)
  end
  if q and q.related and #q.related>0 then
   local related={}
   for _,rel in ipairs(q.related) do
    local prefix=({preQuestGroup="Required: ",preQuestSingle="Prerequisite: ",availableStartingWith="Starts with: ",parentQuest="Parent: ",breadcrumbForQuestId="Leads to: ",nextQuestInChain="Next: "})[rel.kind] or ""
    related[#related+1]="|Heloquest:"..rel.id.."|h"..prefix..rel.title.."|h"
   end
   section("Related quests",table.concat(related,"\n"))
  end
  category:ClearAllPoints(); category:SetPoint("TOPLEFT",heading,"BOTTOMLEFT",0,-10)
  body:ClearAllPoints(); body:SetPoint("TOPLEFT",category,"BOTTOMLEFT",0,-18)
  local height=renderLines(q and table.concat(parts,"\n\n") or "Choose a quest from the list to see its details.",function(id)
   if not lookup then return end
   local ok,target=pcall(lookup,id)
   if ok and target then history[#history+1]={quest=currentDetail,scroll=detailScroll:GetVerticalScroll()}; showDetail(target,true) end
  end)
  detailChild:SetHeight(math.max(350,heading:GetStringHeight()+category:GetStringHeight()+55+height))
  if reset then detailScroll:SetVerticalScroll(0) end
 end
 back:SetScript("OnClick",function() local prev=table.remove(history); if prev then showDetail(prev.quest,true); detailScroll:SetVerticalScroll(prev.scroll) end end)
 local function row(i)
  if rows[i] then return rows[i] end
  local b=CreateFrame("Button",nil,child); b:SetWidth(314)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  b.chapter=b:CreateTexture(nil,"BACKGROUND"); b.chapter:SetAllPoints(); b.chapter:SetColorTexture(unpack(EvergreenUI.colors.chapter)); b.chapter:Hide()
  b.selected=b:CreateTexture(nil,"BACKGROUND"); b.selected:SetAllPoints(); b.selected:SetColorTexture(unpack(EvergreenUI.colors.selected)); b.selected:Hide()
  b.title=label(b,"GameFontNormal",8,-5,""); b.title:SetWidth(298); b.title:SetJustifyH("LEFT"); b.title:SetWordWrap(true)
  rows[i]=b; return b
 end
 render=function()
  if save then save() end
  local y,i=0,0
  local visible,first,chosen={}
  local query=search:GetText():lower(); local count=0; local xpCache={}
  local function matches(q)
   if query=="" then return true end
   if (q.title.." "..(q.detail or "")):lower():find(query,1,true) then return true end
   local ok,obj,loc=pcall(q.loadObjectives); return ok and ((obj or "").." "..(loc or "")):lower():find(query,1,true)~=nil
  end
  local function xp(q) if xpCache[q.id]==nil then xpCache[q.id]=questXPForDisplay(q.id) or -1 end; return xpCache[q.id] end
  local function compare(a,b)
   local x,y
   if sortMode=="Name" then x,y=a.title:lower(),b.title:lower() elseif sortMode=="XP" then x,y=xp(a),xp(b); if x==-1 or y==-1 then if x~=y then return y==-1 end end else x,y=a.level,b.level end
   if x==y then if a.title==b.title then return a.id<b.id end; return a.title<b.title end
   if ascending then return x<y else return x>y end
  end
  for _,section in ipairs(sections) do
   local matching={}
   for _,q in ipairs(samples) do if q.section==section and (not solo:GetChecked() or q.risk==0) and (not q.locked or locked:GetChecked()) and matches(q) then matching[#matching+1]=q end end
   table.sort(matching,compare); count=count+#matching
   if section=="Likely available" or section=="Availability unknown" or (section=="Requires prerequisites" and locked:GetChecked()) or (section=="Accepted quests" and accepted:GetChecked()) or (section=="Completed quests" and completed:GetChecked()) then
    i=i+1; local b=row(i); b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,-y); b:SetHeight(28); b.title:SetText((collapsed[section] and "+ " or "- ")..section.." ("..#matching..")"); b.chapter:Show(); EvergreenUI.type(b.title,14,true); b.title:SetTextColor(1,.79,.39); b.selected:Hide(); b:SetScript("OnClick",function() collapsed[section]=not collapsed[section]; render() end); b:Show(); y=y+28
    if not collapsed[section] then
     for _,q in ipairs(matching) do
      i=i+1; local r=row(i)
      r.chapter:Hide(); EvergreenUI.type(r.title,14); r.title:SetTextColor(.96,.89,.75); r:ClearAllPoints(); r:SetPoint("TOPLEFT",0,-y); r.title:SetText("    ["..q.level.."] "..q.title)
      local h=math.max(28,r.title:GetStringHeight()+12); r:SetHeight(h)
      r:SetScript("OnClick",function() history={}; selectedId=q.id; for _,entry in ipairs(visible) do entry.row.selected:SetShown(entry.quest.id==selectedId) end; showDetail(q,true) end)
      visible[#visible+1]={row=r,quest=q}; first=first or q
      if q.id==selectedId then chosen=q end
      r:Show(); y=y+h
     end
    end
   end
  end
  for j=i+1,#rows do rows[j]:Hide() end
  local previous=selectedId
  chosen=chosen or first; selectedId=chosen and chosen.id
  for _,entry in ipairs(visible) do entry.row.selected:SetShown(entry.quest.id==selectedId) end
  child:SetHeight(math.max(y,1)); status:SetText(count.." quests found")
  if #history>0 and currentDetail and lookup then
   local ok,target=pcall(lookup,currentDetail.id)
   if ok and target then showDetail(target,false) else history={}; showDetail(chosen,true) end
  else showDetail(chosen,previous~=selectedId) end
 end
 refresh=function()
  local dungeon=type(selectedZone)=="table" and selectedZone.dungeon
  if dungeon then solo:SetChecked(false); solo:Disable() else solo:Enable() end
  location:SetText((GetZoneText() or "Unknown zone").."  |  Level "..UnitLevel("player"))
  local a,z=low:GetNumber(),high:GetNumber()
  local ok,records,message,resolver=pcall(readRecords,a,z,selectedZone,accepted:GetChecked(),completed:GetChecked(),classOnly,pvp:GetChecked(),repeatable:GetChecked())
  lookup=ok and resolver or nil
  samples=ok and records or {}; status:SetText(ok and message or ("Database error: "..tostring(records)))
  if ok then render() else render(); status:SetText("Database error"); print("Evergreen: "..tostring(records)) end
 end
 local l=UnitLevel("player")
 low:SetNumber(type(prefs.low)=="number" and math.max(1,math.min(60,prefs.low)) or math.max(1,l-5))
 high:SetNumber(type(prefs.high)=="number" and math.max(1,math.min(60,prefs.high)) or math.min(60,l+2))
 solo:SetChecked(prefs.solo==true); locked:SetChecked(prefs.locked~=false)
 accepted:SetChecked(prefs.accepted==true); completed:SetChecked(prefs.completed==true); pvp:SetChecked(prefs.pvp==true); repeatable:SetChecked(prefs.repeatable==true)
 if type(prefs.x)=="number" and type(prefs.y)=="number" then
  frame:ClearAllPoints(); frame:SetPoint("CENTER",UIParent,"CENTER",prefs.x,prefs.y)
 end
 save=function()
  if classSnapshot then return end
  prefs.low=low:GetNumber(); prefs.high=high:GetNumber()
  prefs.solo=solo:GetChecked() and true or false; prefs.locked=locked:GetChecked() and true or false
  prefs.accepted=accepted:GetChecked() and true or false; prefs.completed=completed:GetChecked() and true or false
  prefs.pvp=pvp:GetChecked() and true or false
  prefs.repeatable=repeatable:GetChecked() and true or false
  prefs.sort=sortMode; prefs.ascending=ascending; prefs.collapsed=collapsed
  prefs.dungeon=nil; prefs.maps=nil
  if type(selectedZone)=="table" then
   if selectedZone.dungeon then prefs.zone="dungeon"; prefs.dungeon=selectedZone.dungeon
   else prefs.zone="maps"; prefs.maps={}; for map in pairs(selectedMaps) do prefs.maps[map]=true end end
  else prefs.zone=selectedZone end
  local x,y=frame:GetCenter(); local ux,uy=UIParent:GetCenter()
  if x and y and ux and uy then prefs.x=x-ux; prefs.y=y-uy end
 end
 restoreClassSearch=function()
  local s=classSnapshot
  if not s then return end
  classSnapshot=nil
  selectedZone=s.zone; selectedMaps=s.maps
  low:SetNumber(s.low); high:SetNumber(s.high)
  solo:SetChecked(s.solo); accepted:SetChecked(s.accepted); completed:SetChecked(s.completed); locked:SetChecked(s.locked); pvp:SetChecked(s.pvp); repeatable:SetChecked(s.repeatable)
  UIDropDownMenu_SetText(dropdown,s.zone=="all" and "All zones" or (type(s.zone)=="table" and s.zone.dungeon and dungeonAreas()[s.zone.dungeon]) or zoneSummary())
  search:SetText(s.search)
 end
 openClassQuests=function()
  if not classSnapshot then
   save()
   classSnapshot={zone=selectedZone,maps=selectedMaps,low=low:GetNumber(),high=high:GetNumber(),solo=solo:GetChecked(),accepted=accepted:GetChecked(),completed=completed:GetChecked(),locked=locked:GetChecked(),pvp=pvp:GetChecked(),repeatable=repeatable:GetChecked(),search=search:GetText()}
  end
  classOnly=true; classFilter:SetChecked(true); selectedZone="all"; selectedMaps={}; UIDropDownMenu_SetText(dropdown,"All zones")
  local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2)); solo:SetChecked(false); accepted:SetChecked(true); completed:SetChecked(true); search:SetText("")
  if frame:IsShown() then frame:Raise(); refresh() else frame:Show() end
 end
 frame:SetScript("OnHide",function() CloseDropDownMenus(); classOnly=false; classFilter:SetChecked(false); restoreClassSearch(); save(); search:SetText(""); search:ClearFocus(); history={}; selectedId=nil; currentDetail=nil end)
 frame:RegisterEvent("QUEST_LOG_UPDATE")
 pcall(frame.RegisterEvent,frame,"SKILL_LINES_CHANGED")
 pcall(frame.RegisterEvent,frame,"TRADE_SKILL_LIST_UPDATE")
 frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
 frame:RegisterEvent("PLAYER_LEVEL_UP")
 frame:SetScript("OnEvent",function(self) if self:IsShown() then refresh() end end)
 frame:SetScript("OnShow",function() frame:Raise(); refresh() end); frame:Hide()
end
function EvergreenToggleDiscovery()
 if not frame then make() end
 if frame:IsShown() then frame:Hide() else frame:Show() end
end
function EvergreenOpenClassQuests()
 if not frame then make() end
 openClassQuests()
end
SLASH_EVERGREENDISCOVERY1="/egquests"
SlashCmdList.EVERGREENDISCOVERY=EvergreenToggleDiscovery
