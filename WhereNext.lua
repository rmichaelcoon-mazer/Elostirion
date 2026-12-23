-- Where Next answers "I'm out of quests here. Where do I go now?"
-- It only counts what you can comfortably do alone at the level you are right
-- now. What a zone offers a few levels later never affects the ranking. It
-- strings together stops in different zones, counting quests to hand in, quests
-- in your log and new ones, and takes the travelling off what they're worth.
-- Hunting is what's left when the quests run out, never the first suggestion.
-- Quest details come from QuestieDB and your own quest log.
local BELOW=5        -- quests further below you than this start losing experience
local LOOK=3         -- levels to look ahead for when more opens up
local STOPS=4        -- the most zones to visit in one trip
local STOPCOST=5     -- minutes that finding your way around another stop costs
local ASIDE=2        -- levels before a quest you put aside comes back
local RETRY=3        -- levels before trying a quest that wasn't offered again
-- Zones you can walk between, by area id.
local neighbours={
    {1,38},{1,51},{38,11},{38,3},{11,45},{45,267},{45,47},{267,36},{267,130},{267,47},{36,28},{130,85},{85,28},{28,139},{28,47},
    {3,51},{51,46},{46,44},{44,12},{44,10},{44,16591},{46,16591},{12,40},{12,10},{40,10},{10,33},{10,41},{41,8},{8,4},
    {14,17},{17,215},{17,331},{17,406},{17,400},{17,15},{331,406},{331,148},{331,361},{331,16},{406,405},{405,357},{357,400},
    {400,440},{440,490},{490,1377},{361,618},{361,493},{618,493},{618,616},
}
-- Boats and zeppelins: area, area, minutes including the wait, who, and what to say.
local crossings={
    {17,33,8,"AH","boat","Ratchet","Booty Bay"},
    {14,33,9,"H","zeppelin","Orgrimmar","Grom'gol"},
    {14,85,9,"H","zeppelin","Orgrimmar","the Undercity"},
    {33,85,9,"H","zeppelin","Grom'gol","the Undercity"},
    {11,15,9,"A","boat","Menethil Harbor","Theramore"},
    {11,148,9,"A","boat","Menethil Harbor","Auberdine"},
    {141,148,6,"A","boat","Rut'theran","Auberdine"},
}
-- The other side's home zones. You can go there, but you'd be hunted.
local homes={H={14,85,130,215,1497,1637,1638},A={1,12,38,40,141,148,1519,1537,1657}}
local frame,render,start
local result,selected,status

local function saved()
    EvergreenDB=EvergreenDB or {}
    EvergreenDB.whereNext=EvergreenDB.whereNext or {}
    local db=EvergreenDB.whereNext
    db.avoid=db.avoid or {}
    db.missing=db.missing or {}
    db.aside=db.aside or {}
    db.never=db.never or {}
    return db
end
local function has(mask,flag)
    return not mask or mask==0 or (flag and math.floor(mask/flag)%2==1) or false
end
local function field(key,id)
    if QuestDB[key] then return QuestDB[key](id) end
end
local function number(key,id)
    local value=field(key,id)
    return type(value)=="number" and value or 0
end
local function completed(id) return id>0 and C_QuestLog.IsQuestFlaggedCompleted(id) or false end
local function active(id) return id>0 and C_QuestLog.IsOnQuest(id) or false end

-- What has to be done before a quest is offered.
local function conditions(id)
    return {
        single=field("preQuestSingle",id) or {},group=field("preQuestGroup",id) or {},
        enabling=number("availableStartingWith",id),ends=number("availableUntilCompleted",id),
        exclusive=field("exclusiveTo",id) or {},
    }
end
local function unlocked(rules,finished)
    for _,id in ipairs(rules.group) do if id>0 and not finished(id) then return false end end
    local any,listed=false,false
    for _,id in ipairs(rules.single) do
        if id>0 then listed=true; if finished(id) or (id==rules.enabling and active(id)) then any=true end end
    end
    if listed and not any then return false end
    if rules.enabling>0 and not finished(rules.enabling) and not active(rules.enabling) then return false end
    if rules.ends>0 and finished(rules.ends) then return false end
    for _,id in ipairs(rules.exclusive) do if finished(id) or active(id) then return false end end
    return true
end

-- Let the game draw between batches, so opening the window doesn't freeze it.
local ticks=0
local function pause(now)
    ticks=ticks+1
    if (now or ticks%25==0) and coroutine.running() then coroutine.yield() end
end

local function continentOf(map)
    for _=1,10 do
        local info=map and map>0 and C_Map.GetMapInfo(map)
        if not info then return end
        if info.mapType==2 then return map,info.name end
        map=info.parentMapID
    end
end

-- The zone maps an NPC or object stands in, each with one position.
local function places(db,id,maps,into)
    into=into or {}
    for area,points in pairs(db.spawns and db.spawns(id) or {}) do
        local map,p=maps[area],points[1]
        if map and not into[map] and p and type(p[1])=="number" and p[1]>=0 then into[map]={p[1],p[2]} end
    end
    return into
end
local function isElite(npc)
    local rank=NpcDB.rank and NpcDB.rank(npc)
    return rank==1 or rank==2 or rank==3
end

-- Where a quest's work happens, whether it can be done alone, and how tough its
-- enemies are: the lowest and highest level you can't avoid fighting.
local function objectives(id,maps)
    local where,elite,low,high={},false,0,0
    local droppers,known={},{}
    local simple=true
    -- Any one of these enemies will do, so the easiest one counts.
    local function fight(list)
        local best,top,seen,easiest
        for _,npc in ipairs(list) do
            if NpcDB.Exists(npc) then
                seen=true
                places(NpcDB,npc,maps,where)
                if not isElite(npc) then
                    local first=NpcDB.minLevel(npc) or 0
                    if not best or first<best then best,top,easiest=first,NpcDB.maxLevel(npc) or first,npc end
                end
            end
        end
        if best then low,high=math.max(low,best),math.max(high,top) end
        return seen,best~=nil,easiest
    end
    local data=field("objectives",id) or {}
    for _,entry in ipairs(data[1] or {}) do
        simple=false
        local seen,easy=fight({entry[1]})
        if seen and not easy then elite=true end
    end
    for _,entry in ipairs(data[2] or {}) do
        simple=false
        if ObjectDB.Exists(entry[1]) then places(ObjectDB,entry[1],maps,where) end
    end
    for _,entry in ipairs(data[3] or {}) do
        simple=false
        if ItemDB.Exists(entry[1]) then
            local free=#(ItemDB.vendors and ItemDB.vendors(entry[1]) or {})>0
            for _,object in ipairs(ItemDB.objectDrops and ItemDB.objectDrops(entry[1]) or {}) do
                if ObjectDB.Exists(object) then free=true; places(ObjectDB,object,maps,where) end
            end
            local drops=ItemDB.npcDrops and ItemDB.npcDrops(entry[1]) or {}
            if free then
                for _,npc in ipairs(drops) do if NpcDB.Exists(npc) then places(NpcDB,npc,maps,where) end end
            else
                local seen,easy,npc=fight(drops)
                if seen and not easy then elite=true end
                local name=npc and NpcDB.name(npc)
                if name and not known[name] then known[name]=true; droppers[#droppers+1]=name end
            end
        end
    end
    for _,entry in ipairs(data[5] or {}) do
        simple=false
        local seen,easy=fight(entry[1] or {})
        if seen and not easy then elite=true end
    end
    if data[4] or #(data[6] or {})>0 or field("triggerEnd",id) then simple=false end
    return where,elite,low,high,simple,droppers
end
-- Can someone of this level do it alone without fighting uphill?
local function comfortable(q,level)
    if q.needs>level then return false end
    if q.simple then return q.level<=level+LOOK+1 end  -- only talking or delivering
    -- A quest already in your log may be a stretch. It gets marked as one.
    if q.mine and q.level<=level+2 and q.high>0 and q.low<=level+1 then return true end
    if q.level>level+1 then return false end
    if q.high>0 then return q.low<=level and (q.level<=level or q.high<=level) end
    return q.level<=level
end
local function people(key,id,maps)
    local list=field(key,id) or {}
    local where,first={},nil
    for i,db in ipairs({NpcDB,ObjectDB}) do
        for _,sid in ipairs(list[i] or {}) do
            if db.Exists(sid) then
                local own=places(db,sid,maps)
                for map,p in pairs(own) do
                    if not where[map] then where[map]={x=p[1],y=p[2],name=db.name(sid) or "Unknown"} end
                end
                first=first or db.name(sid)
            end
        end
    end
    return where,first
end

local function stretch(q,level) return not q.simple and (q.level>level+1 or q.high>level+1) end
local function reward(id,data)
    return type(data[id])=="table" and type(data[id][2])=="number" and data[id][2] or 0
end
local function touches(places,set)
    if not next(places) then return true end
    for map in pairs(places) do if set[map] then return true end end
    return false
end

-- Quests that only make sense together, such as the chapters of one book: the
-- quest that collects them, and the ones that hand out what it collects.
local function together(id)
    local whole=id
    local function feeds(parent,child)
        for _,entry in ipairs((field("objectives",parent) or {})[3] or {}) do
            for _,q in ipairs(ItemDB.Exists(entry[1]) and ItemDB.questRewards and ItemDB.questRewards(entry[1]) or {}) do
                if q==child then return true end
            end
        end
    end
    local parent=number("parentQuest",id)
    if parent>0 and QuestDB.Exists(parent) and feeds(parent,id) then whole=parent end
    local set={whole}
    for _,child in ipairs(field("childQuests",whole) or {}) do
        if QuestDB.Exists(child) then set[#set+1]=child end
    end
    return set
end
local function search()
    local lib=LibQuestieDB
    if not lib or not QuestDB then return nil,"Where Next needs the QuestieDB addon. Install it and turn it on, then try again." end
    local ok,message=lib.RequireContract(4)
    if not ok then return nil,tostring(message) end
    local db=saved()
    local level=UnitLevel("player")
    local _,_,race=UnitRace("player")
    local _,class=UnitClass("player")
    race=lib.Enum.raceMaskById[race]
    class=lib.Enum.classKeys[class]
    if not race or not class then return nil,"Evergreen doesn't recognise this character's race or class." end
    local maps=EvergreenZoneMaps()
    local xpData=lib.Support.Get("QuestXP")
    xpData=xpData and xpData.db or {}
    local lists=EvergreenQuestLists
    local quests={}
    local seen={}
    for _,id in ipairs(QuestDB.GetAllIds()) do
        pause()
        local mine=active(id)
        local questLevel=number("questLevel",id)
        local flags,skill,rep=number("questFlags",id),field("requiredSkill",id),field("requiredMinRep",id)
        local parent,missing,aside=number("parentQuest",id),db.missing[id],db.aside[id]
        -- Once you have the quest this one leads to, there's no reason to go back.
        local crumb,nextOne=number("breadcrumbForQuestId",id),number("nextQuestInChain",id)
        local passed=active(crumb) or completed(crumb) or active(nextOne) or completed(nextOne)
        if questLevel>=level-BELOW and questLevel<=level+LOOK+1 and (mine or not lists.group[id])
         and (mine or not passed and not lists.hidden[id] and not completed(id) and number("requiredLevel",id)<=level+LOOK
          and has(field("requiredRaces",id),race) and has(field("requiredClasses",id),class)
          and number("specialFlags",id)%2==0                  -- repeatable
          and math.floor(flags/4096)%2==0 and math.floor(flags/8192)%2==0 and math.floor(flags/32768)%2==0 -- daily, PvP, weekly
          and number("zoneOrSort",id)~=-25                    -- battlegrounds
          and not (type(skill)=="table" and (skill[1] or 0)>0)
          and not (type(rep)=="table" and (rep[1] or 0)>0)
          and (parent==0 or active(parent))
          and not (missing and level<missing+RETRY)) then
            local from=people("startedBy",id,maps)
            local work,elite,low,high,simple,droppers=objectives(id,maps)
            if mine or next(from) and not elite then
                local q={id=id,name=QuestDB.name(id) or "Unknown quest",level=questLevel,needs=number("requiredLevel",id),
                    low=low,high=high,simple=simple,xp=reward(id,xpData),mine=mine,from=from,work=work,droppers=droppers,area=work,
                    -- Left out by choice. Still counted when working out what those choices cost.
                    off=db.never[id]~=nil or aside~=nil and level<aside.level+ASIDE,
                    back=people("finishedBy",id,maps),rules=conditions(id)}
                if mine then
                    -- Nothing left to do but talk to someone, however far away.
                    q.ready=simple or C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) or false
                    if q.ready then q.work={}; q.simple=true end
                    q.from=next(q.work) and q.work or q.back
                    if (elite or lists.group[id]) and not q.ready then q=nil end
                end
                if q then
                    quests[#quests+1]=q
                    for map in pairs(q.from) do seen[map]=true end
                end
            end
        end
    end
    local hostile={}
    for _,area in ipairs(homes[UnitFactionGroup("player")=="Horde" and "A" or "H"]) do
        if maps[area] then hostile[maps[area]]=true end
    end
    local zones,everywhere={},{}
    for map in pairs(seen) do
        local info=C_Map.GetMapInfo(map)
        if info and info.mapType==3 and not hostile[map] then
            local z={map=map,name=info.name,beside={}}
            z.continent,z.continentName=continentOf(map)
            everywhere[#everywhere+1]=z
            if not db.avoid[map] then zones[map]=z end
        end
    end
    local beside={}
    for _,pair in ipairs(neighbours) do
        local a,b=maps[pair[1]],maps[pair[2]]
        if a and b and not db.avoid[a] and not db.avoid[b] then
            beside[a]=beside[a] or {}; beside[b]=beside[b] or {}
            beside[a][b]=true; beside[b][a]=true
        end
    end
    local side=UnitFactionGroup("player")=="Horde" and "H" or "A"
    local here=C_Map.GetBestMapForUnit("player")
    local boats={}
    for _,c in ipairs(crossings) do
        if maps[c[1]] and maps[c[2]] and c[4]:find(side,1,true) then
            boats[#boats+1]={a=maps[c[1]],b=maps[c[2]],minutes=c[3],ride=c[5],from=c[6],to=c[7]}
        end
    end
    -- Rough minutes between two zones: walk next door, fly further, sail across.
    local land={}
    local function continent(map)
        if land[map]==nil then land[map]=continentOf(map) or false end
        return land[map]
    end
    local function overland(a,b)
        if a==b then return 0 end
        if beside[a] and beside[a][b] then return 4 end
        return 10
    end
    local known={}
    local function travel(a,b)
        if not a or a==b then return 0 end
        known[a]=known[a] or {}
        local found=known[a][b]
        if not found then
            if continent(a) and continent(a)==continent(b) then found={overland(a,b)}
            else found={30} end
            for _,boat in ipairs(boats) do
                for _,way in ipairs({{boat.a,boat.b,boat.from,boat.to},{boat.b,boat.a,boat.to,boat.from}}) do
                    if continent(a)==continent(way[1]) and continent(way[2])==continent(b) then
                        local minutes=overland(a,way[1])+boat.minutes+overland(way[2],b)
                        if minutes<found[1] then found={minutes,"Take the "..boat.ride.." from "..way[3].." to "..way[4]..".",{boat.a,boat.b}} end
                    end
                end
            end
            known[a][b]=found
        end
        return found[1],found[2],found[3]
    end
    -- Experience a minute of hunting would earn, so a trip has to beat that.
    local function pace(at) return .9*(45+5*at) end
    -- Everything worth doing on a trip through these zones. The work itself may
    -- also be just over the border.
    local whole=UnitXPMax("player") or 0
    if whole<=0 then whole=math.huge end
    local suited={}
    local function trip(stops,at,all)
        pause(true)
        local key=all and -at or at
        if not suited[key] then
            suited[key]={}
            -- Errands above your level only count where you have other business.
            -- On their own they'd send you somewhere everything can kill you.
            local fits,safe={},{}
            for _,q in ipairs(quests) do
                if next(q.from) and (all or not q.off) and comfortable(q,at) then
                    fits[#fits+1]=q
                    if q.mine or q.level<=at+1 then for map in pairs(q.from) do safe[map]=true end end
                end
            end
            for _,q in ipairs(fits) do
                local fine=q.mine or q.level<=at+1
                for map in pairs(q.from) do fine=fine or safe[map] end
                if fine then suited[key][#suited[key]+1]=q end
            end
        end
        local stay,reach={},{}
        for _,z in ipairs(stops) do
            stay[z.map]=true; reach[z.map]=true
            for other in pairs(beside[z.map] or {}) do reach[other]=true end
        end
        local fits,done,list,xp,hard={},{},{},0,0
        local function finished(id) return done[id] or completed(id) end
        local function take(q,now)
            done[q.id]=true
            local tough=stretch(q,at)
            if tough then hard=hard+q.xp else xp=xp+q.xp end
            local map
            for _,z in ipairs(stops) do if q.from[z.map] then map=z.map; break end end
            local spot
            if map then spot=q.from[map]
            else
                -- The work is over the border; list it under the zone beside it.
                for _,z in ipairs(stops) do
                    for other,p in pairs(q.from) do if not spot and beside[z.map] and beside[z.map][other] then map,spot=z.map,p; spot.map=other end end
                end
            end
            local elsewhere
            if next(q.back) and not q.back[map] then for _,z in ipairs(stops) do if q.back[z.map] then elsewhere=z; break end end end
            list[#list+1]={quest=q,map=map,at=spot.map or map,x=spot.x or spot[1],y=spot.y or spot[2],name=spot.name,now=now,tough=tough,to=elsewhere}
        end
        for _,q in ipairs(suited[key]) do
            if touches(q.work,reach) and touches(q.back,stay) and touches(q.from,q.mine and not q.ready and reach or stay) then
                if q.mine then take(q) else fits[#fits+1]=q end
            end
        end
        local again=true
        while again do
            again=false
            for _,q in ipairs(fits) do
                if not done[q.id] and unlocked(q.rules,finished) then take(q,unlocked(q.rules,completed)); again=true end
            end
        end
        local count=0
        for _,e in ipairs(list) do if not e.tough then count=count+1 end end
        return {stops=stops,list=list,count=count,hard=#list-count,xp=xp,worth=math.min(whole,xp+.5*hard)}
    end
    -- The quickest order to visit the stops in, collecting before delivering.
    local function arrange(t,at)
        local best,order
        local function try(list,left,minutes,last)
            if #left==0 then
                local place,wrong={},0
                for i,z in ipairs(list) do place[z.map]=i end
                for _,e in ipairs(t.list) do if e.to and place[e.to.map]<place[e.map] then wrong=wrong+1 end end
                local cost=minutes+12*wrong
                if not best or cost<best then best=cost; order={}; for i,z in ipairs(list) do order[i]=z end end
                return
            end
            for i=1,#left do
                local z=table.remove(left,i)
                list[#list+1]=z
                try(list,left,minutes+travel(last,z.map),z.map)
                list[#list]=nil
                table.insert(left,i,z)
            end
        end
        local left={}
        for i,z in ipairs(t.stops) do left[i]=z end
        try({},left,0,here)
        t.stops=order; t.minutes=best
        t.value=t.worth-pace(at)*(best+STOPCOST*#order)
        return t
    end
    -- The best trips right now, best first. Each starts from one zone and adds
    -- others for as long as they earn more than the travelling costs.
    local function best(at)
        local list,seeds={},{}
        for _,z in pairs(zones) do list[#list+1]=z end
        table.sort(list,function(a,b) return a.map<b.map end)
        for _,z in ipairs(list) do
            local t=arrange(trip({z},at),at)
            if t.worth>0 then seeds[#seeds+1]=t end
        end
        local function better(a,b)
            if a.value~=b.value then return a.value>b.value end
            return a.stops[1].map<b.stops[1].map
        end
        table.sort(seeds,better)
        local found={}
        for i=1,math.min(#seeds,8) do
            local t=seeds[i]
            -- A port you pass through anyway can be one stop more.
            local ports={}
            while #t.stops<=STOPS do
                if #t.stops==STOPS then
                    local last=here
                    for _,stop in ipairs(t.stops) do
                        local _,_,docks=travel(last,stop.map)
                        for _,map in ipairs(docks or {}) do ports[map]=true end
                        last=stop.map
                    end
                end
                local pick
                for _,z in ipairs(list) do
                    local inside=#t.stops==STOPS and not ports[z.map]
                    for _,stop in ipairs(t.stops) do if stop==z then inside=true end end
                    if not inside then
                        local stops={}
                        for n,stop in ipairs(t.stops) do stops[n]=stop end
                        stops[#stops+1]=z
                        local longer=trip(stops,at)
                        -- Each stop has to add something of its own.
                        if longer.worth>t.worth then
                            arrange(longer,at)
                            if longer.value>t.value and (not pick or better(longer,pick)) then pick=longer end
                        end
                    end
                end
                if not pick then break end
                t=pick
            end
            found[#found+1]=t
        end
        table.sort(found,better)
        -- Don't show the same zones twice under different names.
        local shown,result={},{}
        for _,t in ipairs(found) do
            local new=0
            for _,z in ipairs(t.stops) do if not shown[z.map] then new=new+1 end end
            if #result==0 or new>=#t.stops/2 then
                for _,z in ipairs(t.stops) do shown[z.map]=true end
                t.here=t.stops[1].map==here
                result[#result+1]=t
            end
        end
        return result
    end
    local answer={level=level,trips=best(level)}
    local allowed={}
    for _,z in pairs(zones) do allowed[#allowed+1]=z end
    -- Every quest there is right now, with and without the player's own choices.
    answer.left=trip(allowed,level).xp
    answer.could=trip(everywhere,level,true).xp
    answer.picky=next(db.avoid)~=nil
    for _,q in ipairs(quests) do if q.off then answer.picky=true end end
    -- What's left in the zone you're in, wherever it has to be handed in.
    local home=here
    while home and not seen[home] do
        local info=C_Map.GetMapInfo(home)
        if not info or info.mapType<=3 or not info.parentMapID then break end
        home=info.parentMapID
    end
    local place=home and C_Map.GetMapInfo(home)
    if place and place.mapType==3 then
        local left,done={},{}
        local function finished(id) return done[id] or completed(id) end
        local again=true
        while again do
            again=false
            for _,q in ipairs(quests) do
                if not q.off and not done[q.id] and q.from[home] and comfortable(q,level)
                 and (q.mine or unlocked(q.rules,finished)) then
                    done[q.id]=true; again=true
                    left[#left+1]={quest=q,now=q.mine or unlocked(q.rules,completed),spot=q.from[home]}
                end
            end
        end
        table.sort(left,function(a,b)
            if a.now~=b.now then return a.now end
            if a.quest.level~=b.quest.level then return a.quest.level<b.quest.level end
            return a.quest.id<b.quest.id
        end)
        local now=0
        for _,e in ipairs(left) do if e.now then now=now+1 end end
        answer.leaving={map=home,name=place.name,left=left,now=now}
    end
    answer.need=math.max(0,(UnitXPMax("player") or 0)-(UnitXP("player") or 0))
    answer.capped=level>=(GetMaxPlayerLevel and GetMaxPlayerLevel() or 60)
    answer.rested=GetXPExhaustion and GetXPExhaustion() or 0
    local top=answer.trips[1]
    -- Not enough quests to level: look for when that changes, and for something
    -- to hunt in the meantime.
    if not answer.capped and (not top or top.xp<answer.need) then
        for step=1,LOOK do
            local later
            for _,z in pairs(zones) do
                local t=trip({z},level+step)
                if not later or t.count>later.count or t.count==later.count and z.map<later.stops[1].map then later=t end
            end
            if later and later.count>=8 and later.count>=1.5*(top and top.count or 0) then
                answer.opens={level=level+step,trip=later}; break
            end
        end
    end
    local prey={}
    for _,id in ipairs(NpcDB.GetAllIds()) do
        pause()
        local low,high=NpcDB.minLevel(id) or 0,NpcDB.maxLevel(id) or 0
        if low>=level-3 and high<=level and high>0 and (NpcDB.rank(id) or 0)==0 then
            local friend=NpcDB.friendlyToFaction(id)
            if not (type(friend)=="string" and friend:find(side,1,true)) then
                for area,points in pairs(NpcDB.spawns(id) or {}) do
                    local map=maps[area]
                    if map and #points>=15 and (not prey[map] or #points>prey[map].count) then
                        prey[map]={count=#points,name=NpcDB.name(id),low=low,high=high,x=points[1][1],y=points[1][2]}
                    end
                end
            end
        end
    end
    answer.prey=prey
    answer.here=here
    answer.travel=travel
    return answer
end

local function title(t)
    local names={}
    for i,z in ipairs(t.stops) do names[i]=z.name end
    return table.concat(names,", then ")
end
local function percent(xp,need) return math.floor(math.min(1,need>0 and xp/need or 1)*100+.5) end
local function innkeeper(map,near)
    local side=UnitFactionGroup("player")=="Horde" and "H" or "A"
    local maps=EvergreenZoneMaps()
    local best,distance
    for _,inn in ipairs(EvergreenQuestLists.inns) do
        if maps[inn[1]]==map and inn[2]:find(side,1,true) then
            local dx,dy=inn[4]-(near and near.x or 50),inn[5]-(near and near.y or 50)
            local d=dx*dx+dy*dy
            if not distance or d<distance then best,distance=inn,d end
        end
    end
    return best
end
local function count(n,one,many) return n.." "..(n==1 and one or many) end

-- What you actually do, in the game's own words and without the padding. Quest
-- names are easy to forget; "kill the ogres in Arathi" is not.
local function plain(q)
    if EvergreenQuestNotes[q.id] then return EvergreenQuestNotes[q.id] end
    local text=field("objectivesText",q.id)
    if type(text)=="table" then text=table.concat(text," ") end
    if type(text)~="string" or text=="" then
        local _,target=next(q.back)
        return target and target.name and "Go and see "..target.name or q.name
    end
    text=text:gsub("%s+"," "):gsub(",? ?<name>",""):gsub("^%s+",""):gsub("%s+$","")
    local wanted=text:match("^[^%.]- wants you to (.+)$") or text:match("^[^%.]- wants (.+)$")
    if wanted and text:find(" wants you to ",1,true) then text=wanted elseif wanted then text="Get "..wanted end
    -- Going back to whoever asked is a given.
    for _,tail in ipairs({",? and then return to .*$",",? and then return .*$",",? then return to .*$",",? and return to .*$",",? then return .*$",",? and report back to .*$",",? and return them to .*$",",? and return it to .*$"}) do
        text=text:gsub(tail,"")
    end
    text=text:gsub("%.$","")
    -- "Find the hunters' camp" means little until you know whose camp it is.
    local near=EvergreenQuestLists.near[q.id]
    if near and not text:find(near,1,true) then text=text..". It's where "..near.." is" end
    return text:sub(1,1):upper()..text:sub(2)
end
-- Where a quest sits in its story, what's in the way and whether it's worth your
-- while, in plain sentences. Anything it says is done, your character's record shows.
-- Lines starting with |Heloquest: are other quests in the story.
local function story(id)
    local lines={}
    local function add(text) lines[#lines+1]=text end
    local function known(list)
        local result={}
        for _,p in ipairs(list or {}) do if p>0 and QuestDB.Exists(p) then result[#result+1]=p end end
        return result
    end
    local function text(q) return plain({id=q,name=QuestDB.name(q) or "Unknown quest",back={}}) end
    local function link(q) add("|Heloquest:"..q.."|h"..text(q).."|h") end
    local level=UnitLevel("player")
    -- The quests that come first. Any one of "single" will do; all of "group" are needed.
    local function before(q)
        local list=known(field("preQuestGroup",q))
        if #list>0 then return list,true end
        list=known(field("preQuestSingle",q))
        local enabling=number("availableStartingWith",q)
        if #list==0 and enabling>0 and QuestDB.Exists(enabling) then list={enabling} end
        return list,false
    end
    -- Back to the start of the story, as long as there's only one way it can have gone.
    local steps,seen,sure={id},{[id]=true},true
    while true do
        local list=before(steps[1])
        local previous
        if #list==1 then previous=list[1]
        elseif #list==0 then
            -- An optional lead-in only counts as a step if you took it.
            for _,p in ipairs(known(field("breadcrumbs",steps[1]))) do if completed(p) or active(p) then previous=p end end
        else sure=false end
        if not previous or seen[previous] or #steps>30 then break end
        seen[previous]=true; table.insert(steps,1,previous)
    end
    local at=#steps
    local optional
    while #steps<60 do
        local last=steps[#steps]
        local following=number("nextQuestInChain",last)
        if following==0 or seen[following] or not QuestDB.Exists(following) or EvergreenQuestLists.hidden[following] then break end
        local needs
        for _,p in ipairs((before(following))) do if p==last then needs=true end end
        if number("breadcrumbForQuestId",last)==following then
            needs=true
            if last==id then optional=true end
        end
        if not needs then break end
        seen[following]=true; steps[#steps+1]=following
    end
    -- The lowest level, from yours up, at which someone could do it alone.
    local maps=EvergreenZoneMaps()
    local function suits(q,mine)
        local _,elite,low,high,simple=objectives(q,maps)
        if elite or EvergreenQuestLists.group[q] then return end
        local entry={level=number("questLevel",q),needs=number("requiredLevel",q),low=low,high=high,simple=simple,mine=mine}
        for try=level,level+40 do if comfortable(entry,try) then return try,stretch(entry,try) end end
    end
    if #steps>1 then
        if sure then add((active(id) and "You're on step " or "This is step ")..at.." of "..#steps..".")
        elseif at>1 or #steps>at then add("This is part of a longer story.") end
    elseif sure then add("This one stands on its own. Nothing leads to it or follows it.") end
    local behind=steps[at-1]
    if behind and completed(behind) then add("You've already done the step before this:"); link(behind) end
    local blocks={}
    -- What's in the way: the earliest thing not done yet.
    if not active(id) and not completed(id) then
        local list,all=before(id)
        local open,finished={},false
        blocks=open
        for _,p in ipairs(list) do
            if completed(p) or p==number("availableStartingWith",id) and active(p) then finished=true else open[#open+1]=p end
        end
        if #open>0 and (all or not finished) then
            if #open>1 then
                add(all and "You can't start this yet. These all come first:" or "You can't start this yet. Any one of these opens it:")
                for _,p in ipairs(open) do link(p) end
            else
                local first,count=open[1],1
                for i=1,at-1 do if not completed(steps[i]) then first=steps[i]; count=at-i; break end end
                add("You can't start this yet. "..(count==1 and "One step comes first" or count.." steps come first")..(active(first) and ", and you're on it now:" or count==1 and ":" or ", starting with:"))
                link(first)
                for i=1,at-1 do
                    if not completed(steps[i]) and not suits(steps[i]) then add("Part of the way there needs a group."); break end
                end
            end
            open.blocked=true
        end
        if number("requiredLevel",id)>level then add("Nobody will offer it to you before level "..number("requiredLevel",id)..".") end
    end
    if not completed(id) then
        local fits,tough=suits(id,active(id))
        local worth=number("questLevel",id)
        if not fits then add("It needs a group, so it's not one to do alone.")
        elseif active(id) and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) then add("It's done. You only have to hand it in.")
        elseif fits>level then add("It's too tough to do alone comfortably at level "..level..". Better at around "..fits..".")
        elseif worth<level-BELOW then add("It's well below you now, so it won't give much experience.")
        elseif tough then add("You can do it now, but it's a stretch: some of the enemies are above you.")
        else add((blocks.blocked and "Once it opens up, it's" or "It's").." worth doing at level "..level..".") end
    end
    local after=steps[at+1]
    if after and not completed(after) then
        add("What comes next:"); link(after)
        local fits=suits(after)
        if not fits then add("That one needs a group.")
        elseif fits>level then add("That one is better at around level "..fits..".") end
        if optional then add("You can skip this one and go straight to that.") end
    end
    return lines,plain({id=id,name=QuestDB.name(id) or "Unknown quest",back={}})
end
EvergreenQuestStory=story
local function origin(q,map)
    local parts={}
    if #q.droppers>0 and #q.droppers<=3 then parts[1]="Dropped by "..table.concat(q.droppers,", ") end
    if next(q.area) and not q.area[map] then
        local names={}
        for other in pairs(q.area) do local info=C_Map.GetMapInfo(other); if info then names[#names+1]=info.name end end
        table.sort(names)
        if #names>0 and #names<=2 then parts[#parts+1]=(#parts>0 and "in " or "Done in ")..table.concat(names," and ") end
    end
    return table.concat(parts," ")
end

-- What it takes to finish the level when quests can't: who's to blame, and how
-- many enemies of your own level make up the rest.
local function shortfall()
    local need,level=result.need,result.level
    if result.capped or result.left>=need then return end
    local gap=need-result.left
    -- Rested experience pays double until it runs out, so half of it is a bonus.
    local kills=math.ceil((gap-math.min(result.rested/2,gap/2))/(45+5*level))
    local grind="about "..kills.." level "..level.." "..(kills==1 and "mob" or "mobs")
    local rested=result.rested>0 and ", counting your rested experience" or ""
    if result.picky and result.could>=need then
        return "Yeah, you've gotten so picky that quests can't get you to level "..(level+1).." anymore. Do everything that's left and you'll still need to kill "..grind.." to make up the rest"..rested..". Or forgive something: it's all under Quests in Evergreen's settings."
    end
    return "There aren't enough quests at your level to reach level "..(level+1).." right now, and that's not your fault"
        ..(result.picky and ". It would be true even without the ones you've ruled out" or "")
        ..". Do everything that's left and you'll still need to kill "..grind.." to make up the rest"..rested.."."
end
-- Everything the right-hand side says about a trip, as a list of lines.
-- Kept apart from the window so it can be read and checked on its own.
local function compass(x,y)
    local up=y<38 and "north" or y>62 and "south" or ""
    local across=x<38 and "west" or x>62 and "east" or ""
    if up=="" and across=="" then return "in the middle of the zone" end
    return "in the "..up..across
end
local function leaving(home)
    local lines={}
    local function add(kind,text) lines[#lines+1]={kind=kind,text=text}; return lines[#lines] end
    if #home.left==0 then
        add("text","You've done everything here that you can do alone at level "..result.level..". You're not leaving anything behind.")
        return lines
    end
    add("text",(home.now==1 and "There is 1 thing" or "There are "..home.now.." things").." here you can still do alone at level "..result.level..(#home.left>home.now and ", and "..(#home.left-home.now).." more that open up as you go." or "."))
    local headed
    for i,e in ipairs(home.left) do
        if i==1 and e.now then add("heading","Ready now") end
        if not e.now and not headed then add("heading","These follow on from the ones above"); headed=true end
        local q,spot=e.quest,e.spot
        local line=add("quest",(stretch(q,result.level) and "Tougher: " or "")..plain(q))
        line.quest,line.map,line.x,line.y=q,spot.map or home.map,spot.x or spot[1],spot.y or spot[2]
        local from=q.ready and "" or origin(q,home.map)
        local who=q.ready and "Ready to hand in to "..(spot.name or "someone here")..", "..compass(line.x,line.y) or q.mine and "In your log"
            or spot.name and "Starts at "..spot.name..", "..compass(line.x,line.y) or "Starts "..compass(line.x,line.y)
        line.note=who..".  "..(from~="" and from..".  " or "").."Quest: "..q.name.." ("..q.level..")"
    end
    return lines
end
local function describe(t)
    local lines={}
    local function add(kind,text,map,x,y) lines[#lines+1]={kind=kind,text=text,map=map,x=x,y=y} end
    local need,level=result.need,result.level
    if result.capped then add("text",count(t.count,"quest","quests").." you can do alone.")
    else add("text",count(t.count,"quest","quests").." you can do alone at level "..level..", worth "..percent(t.xp,need).."% of what you need for level "..(level+1)..".") end
    if t.hard>0 then add("text",count(t.hard,"more is","more are").." in your log but tougher, with some enemies above you. They're marked below.") end
    local gap=shortfall()
    if gap then add("text",gap)
    elseif not result.capped and t.xp<need then add("text","It won't finish the level on its own, but there are enough other quests to do that. Look again when you're done.") end
    local last=t.stops[#t.stops]
    local before=result.here
    for i,z in ipairs(t.stops) do
        local _,boat=result.travel(before,z.map)
        add("heading",(#t.stops>1 and i..". " or "")..z.name..(z.map==result.here and " (you're here)" or ""))
        lines[#lines].zone=z
        if boat then add("small",boat) end
        before=z.map
        local some={}
        for _,e in ipairs(t.list) do if e.map==z.map then some[#some+1]=e end end
        -- What's in your log first, then what's on offer, then what follows on.
        local function rank(e) return e.tough and 5 or e.quest.ready and 1 or e.quest.mine and 2 or e.now and 3 or 4 end
        table.sort(some,function(a,b)
            local x,y=rank(a),rank(b)
            if x~=y then return x<y end
            if a.quest.level~=b.quest.level then return a.quest.level<b.quest.level end
            return a.quest.id<b.quest.id
        end)
        for n,e in ipairs(some) do
            if n>12 then add("small","And "..(#some-12).." more."); break end
            local q=e.quest
            local _,target=next(q.back)
            local note=q.ready and "ready to hand in"..(target and target.name and " to "..target.name or "") or q.mine and "in your log" or not e.now and "after an earlier one" or "from "..(e.name or "someone in this zone")
            add("quest",(e.tough and "Tougher: " or "")..plain(q),e.at,e.x,e.y)
            local from=q.ready and "" or origin(q,e.map)
            local line=lines[#lines]
            line.quest=q
            line.note=(from~="" and from..".  " or "").."Quest: "..q.name.." ("..q.level.."), "..note..(e.to and ", hand in at "..e.to.name or "")
        end
    end
    if gap then
        add("heading","Where to hunt for the rest")
        local prey,map
        for i=#t.stops,1,-1 do if not prey then map=t.stops[i].map; prey=result.prey[map] end end
        if prey then add("quest","Good to hunt: "..prey.name.." ("..(prey.low==prey.high and prey.low or prey.low.."-"..prey.high)..")",map,prey.x,prey.y) end
        if result.left<need and result.rested<=0 then add("text","Log out at an inn when you can: rested experience doubles what each kill gives.") end
        if result.opens then
            add("text","More opens up at level "..result.opens.level..": "..title(result.opens.trip).." has "..result.opens.trip.count.." quests for you then.")
        end
    end
    local inn=innkeeper(last.map)
    if inn then
        add("heading","Set your hearthstone")
        add("quest",inn[3],EvergreenZoneMaps()[inn[1]],inn[4],inn[5])
        add("small",#t.stops>1 and "Do this at the last stop, so a short session can start and end there." or "Then a short session can start and end here.")
    end
    return lines
end

local function make()
    local stone=EvergreenKit.stone
    frame=CreateFrame("Frame","EvergreenWhereNext",UIParent,"ButtonFrameTemplate")
    frame:SetPoint("CENTER"); frame:SetFrameStrata("MEDIUM"); frame:SetToplevel(true); frame:SetClampedToScreen(true); frame:EnableMouse(true)
    if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
    if frame.Inset then frame.Inset:Hide() end
    EvergreenKit.window(frame,"Where Next")
    frame:SetMovable(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",frame.StartMoving)
    frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
    tinsert(UISpecialFrames,"EvergreenWhereNext")
    local _,left=EvergreenKit.pane(frame,"EvergreenWhereNextZones",20,-40,290,505)
    local rightScroll,right=EvergreenKit.pane(frame,"EvergreenWhereNextDetail",325,-40,555,505)
    EvergreenKit.divider(frame,318,-45,495)
    local function pool(parent,width)
        local rows,used={},0
        local list={}
        function list.reset() for _,row in ipairs(rows) do row:Hide() end; used=0; list.y=6 end
        function list.add(text,size,color,action,bar,tip,zone)
            used=used+1
            local row=rows[used]
            if not row then
                row=CreateFrame("Button",nil,parent)
                row:RegisterForClicks("LeftButtonUp","RightButtonUp")
                row.heading=stone.bar(row,"raised"); row.chosen=stone.bar(row,"chosen")
                row.text=row:CreateFontString(nil,"OVERLAY","GameFontHighlight")
                row.text:SetPoint("TOPLEFT",8,-5); row.text:SetWidth(width-16)
                row.text:SetJustifyH("LEFT"); row.text:SetWordWrap(true)
                stone.hover(row)
                row:HookScript("OnEnter",function(self)
                    if not self.tip and not self.zone then return end
                    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
                    if self.zone then
                        GameTooltip:SetText(self.zone.name)
                        GameTooltip:AddLine("Right-click to never suggest this zone again.",1,1,1,true)
                        GameTooltip:Show()
                        return
                    end
                    GameTooltip:SetText(QuestDB.name(self.tip) or "Quest")
                    for _,text in ipairs((story(self.tip))) do
                        local other=text:match("^|Heloquest:%d+|h(.-)|h$")
                        GameTooltip:AddLine(other or text,other and .72 or 1,other and .68 or 1,other and .56 or 1,true)
                    end
                    GameTooltip:Show()
                end)
                row:HookScript("OnLeave",function(self) if self.tip or self.zone then GameTooltip:Hide() end end)
                rows[used]=row
            end
            EvergreenKit.ink(row.text,size,color)
            row.text:SetText(text); row.tip=tip; row.zone=zone
            row.heading:SetShown(bar=="raised"); row.chosen:SetShown(bar=="chosen")
            row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-list.y)
            row:SetSize(width,math.max(24,row.text:GetStringHeight()+11))
            row:SetScript("OnClick",action); row:EnableMouse(action~=nil)
            row:Show()
            list.y=list.y+row:GetHeight()
            parent:SetHeight(list.y+10)
        end
        return list
    end
    local zones,detail=pool(left,254),pool(right,519)
    local function bottom(x,width,text,action)
        local b=stone.button(frame,width,26,text)
        b:SetPoint("BOTTOMLEFT",x,20); b:SetScript("OnClick",action)
        return b
    end
    bottom(28,150,"Browse all quests",function() frame:Hide(); EvergreenOpenQuestList(true) end)
    bottom(188,110,"Look again",function() start() end)
    -- The zone just ruled out, so a slip can be undone on the spot.
    local ruled
    local menu=CreateFrame("Frame","EvergreenWhereNextMenu",frame,"UIDropDownMenuTemplate")
    local function never(id)
        local text=plain({id=id,name=QuestDB.name(id) or "Unknown quest",back={}})
        local set=together(id)
        for _,q in ipairs(set) do
            saved().never[q]={set=set[1],name=QuestDB.name(set[1]) or "Unknown quest"}
            saved().aside[q]=nil
        end
        ruled={quest=set[1],text=text}
        start()
    end
    local function ask(quest)
        UIDropDownMenu_Initialize(menu,function(_,depth)
            if depth and depth~=1 then return end
            local function choice(text,action)
                local info=UIDropDownMenu_CreateInfo()
                info.text=text; info.notCheckable=true
                if action then info.func=action else info.isTitle=true end
                UIDropDownMenu_AddButton(info,1)
            end
            choice(quest.name)
            choice("Not now (back in "..ASIDE.." levels)",function() saved().aside[quest.id]={level=result.level,name=quest.name}; start() end)
            choice(#together(quest.id)>1 and "Never suggest this again, or the quests that go with it" or "Never suggest this again",function() never(quest.id) end)
            choice("Cancel",function() end)
        end,"MENU")
        ToggleDropDownMenu(1,nil,menu,"cursor",0,0)
    end
    local shown
    render=function()
        zones.reset(); detail.reset()
        if not result then
            detail.add(status or "Looking through the quests...",16,"body")
            return
        end
        local db=saved()
        local open=result.trips
        local found
        for _,t in ipairs(open) do if t==selected then found=true end end
        if selected and selected==result.leaving then found=true end
        if not found then selected=open[1] end
        if ruled and (ruled.map and db.avoid[ruled.map] or ruled.quest and db.never[ruled.quest]) then
            zones.add((ruled.name and ruled.name.." won't be suggested again." or "Never again: "..ruled.text..".").." Click here to undo.",14,"link",function()
                local last=ruled
                ruled=nil
                if last.map then db.avoid[last.map]=nil; start() else EvergreenBringBackQuest(last.quest) end
            end)
        end
        local home=result.leaving
        if home then
            zones.add("Before you leave "..home.name.."\n"..(#home.left==0 and "Nothing left behind" or count(#home.left,"thing","things").." still to do"),14,"body",function() selected=home; render() end,selected==home and "chosen" or nil)
        end
        for i,t in ipairs(open) do
            if i==1 then zones.add("Best pick",14,"heading",nil,"raised") elseif i==2 then zones.add("Or try",14,"heading",nil,"raised") end
            if i>5 then break end
            zones.add(title(t).."\n"..count(t.count,"quest","quests")..(result.capped and "" or " now, "..percent(t.xp,result.need).."% of what you need"),14,"body",function() selected=t; render() end,t==selected and "chosen" or nil)
        end
        local aside={}
        for id,entry in pairs(db.aside) do
            if result.level<entry.level+ASIDE and not completed(id) then aside[#aside+1]={id=id,name=entry.name} end
        end
        table.sort(aside,function(a,b) return a.id<b.id end)
        if #aside>0 then
            zones.add("Not now (click to undo)",14,"heading",nil,"raised")
            for _,entry in ipairs(aside) do zones.add(entry.name,14,"muted",function() db.aside[entry.id]=nil; start() end) end
        end
        if not selected then
            detail.add("There are no quests for you to do alone right now",19,"heading")
            detail.add("At level "..result.level.." nothing that's left suits you."..(result.opens and " More opens up at level "..result.opens.level..": "..title(result.opens.trip).." has "..result.opens.trip.count.." quests for you then." or "").."",14,"body")
            local gap=shortfall()
            if gap then detail.add(gap,14,"body") end
            return
        end
        local z=selected
        local before=z==home
        detail.add(before and "Before you leave "..z.name or (z.here and #z.stops==1 and "Stay in " or z.here and "Start here: " or "Go to ")..title(z),21,"heading")
        for _,line in ipairs(before and leaving(z) or describe(z)) do
            if line.kind=="heading" then
                local zone=line.zone
                detail.add(line.text,15,"heading",zone and function(_,button)
                    if button~="RightButton" then return end
                    saved().avoid[zone.map]=zone.name; ruled=zone; selected=nil; start()
                end or nil,"raised",nil,zone)
            elseif line.kind=="quest" then
                local text=line.text
                local tip=line.quest and line.quest.id
                if line.note then text=text.."\n|cffb8ab8f"..line.note.."|r" end
                detail.add(text,14,"link",function(_,button)
                    if button=="RightButton" and line.quest then
                        ask(line.quest)
                    elseif button~="RightButton" then EvergreenShowReferenceLocation(line.map,line.x,line.y) end
                end,nil,tip)
            else detail.add(line.text,line.kind=="small" and 13 or 15,line.kind=="small" and "muted" or "body") end
        end
        detail.add("Point at a quest to see where it is in its story. Click it to see it on the map. Right-click it to put it off or never see it again."..(before and "" or " Right-click a zone's name to never suggest it again."),13,"muted")
        if shown~=z then rightScroll:SetVerticalScroll(0); shown=z end
    end
    local job
    start=function()
        local before=selected and selected.left~=nil
        local keep=selected and selected.stops and selected.stops[1].map
        result,status=nil,nil
        job=coroutine.create(search)
        render()
        frame:SetScript("OnUpdate",function(self)
            local stop=GetTimePreciseSec()+.008
            repeat
                local ok,value,message=coroutine.resume(job)
                if not ok or coroutine.status(job)=="dead" then
                    self:SetScript("OnUpdate",nil)
                    if not ok then status="Something went wrong while looking: "..tostring(value)
                    else
                        result,status=value,message
                        selected=nil
                        if result and before then selected=result.leaving
                        elseif result and keep then for _,t in ipairs(result.trips) do if t.stops[1].map==keep then selected=t end end end
                    end
                    render()
                    return
                end
            until GetTimePreciseSec()>=stop
        end)
    end
    frame:SetScript("OnShow",function(self) self:Raise(); selected=nil; ruled=nil; start() end)
    frame:Hide()
end
function EvergreenToggleDiscovery()
    if not frame then make() end
    if frame:IsShown() then frame:Hide() else frame:Show() end
end
-- For the settings page: the zones you've ruled out, and bringing one back.
function EvergreenRuledOutZones()
    local list={}
    for map,name in pairs(saved().avoid) do list[#list+1]={map=map,name=name} end
    table.sort(list,function(a,b) return a.name<b.name end)
    return list
end
function EvergreenBringBackZone(map)
    saved().avoid[map]=nil
    if frame and frame:IsShown() then start() end
end
-- The same for quests. Ones that belong together are listed once.
function EvergreenRuledOutQuests()
    local list,seen={},{}
    for id,entry in pairs(saved().never) do
        local first=entry.set or id
        if not seen[first] and not completed(first) then
            seen[first]=true
            local text=QuestDB and QuestDB.Exists(first) and plain({id=first,name=entry.name,back={}}) or entry.name
            list[#list+1]={id=first,name=entry.name,text=text}
        end
    end
    table.sort(list,function(a,b) return a.text<b.text end)
    return list
end
function EvergreenBringBackQuest(first)
    local never=saved().never
    for id,entry in pairs(never) do if id==first or entry.set==first then never[id]=nil end end
    if frame and frame:IsShown() then start() end
end
SLASH_EVERGREENWHERENEXT1="/egnext"
SlashCmdList.EVERGREENWHERENEXT=EvergreenToggleDiscovery

-- When a quest giver doesn't offer a quest we expected, stop suggesting it for a
-- few levels. If they offer it later, it counts again.
local function visit(offered)
    if not (LibQuestieDB and QuestDB and NpcDB) then return end
    local guid=UnitGUID("npc")
    if not guid or (issecretvalue and issecretvalue(guid)) then return end
    local kind,_,_,_,_,npc=strsplit("-",guid)
    npc=tonumber(npc)
    if (kind~="Creature" and kind~="Vehicle") or not npc or not NpcDB.Exists(npc) then return end
    local missing=saved().missing
    local level=UnitLevel("player")
    for _,id in ipairs(NpcDB.questStarts and NpcDB.questStarts(npc) or {}) do
        if offered[id] then missing[id]=nil
        elseif not active(id) and not completed(id) and number("requiredLevel",id)<=level
         and unlocked(conditions(id),completed) then missing[id]=level end
    end
end
local watcher=CreateFrame("Frame")
watcher:RegisterEvent("GOSSIP_SHOW")
watcher:SetScript("OnEvent",function()
    if not (C_GossipInfo and C_GossipInfo.GetAvailableQuests) then return end
    local offered={}
    for _,quest in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
        if quest.questID then
            if issecretvalue and issecretvalue(quest.questID) then return end
            offered[quest.questID]=true
        end
    end
    visit(offered)
end)
