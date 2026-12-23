-- Render the quest portion only. Leave Blizzard's module in charge of
-- visibility, other objective types, watch ordering and quest actions.
local U=EvergreenKit
local events=CreateFrame("Frame")
local panel,scroll,body,active,lastZone,hooked
local rows={}
local width=270
local moving=false

-- Where the tracker sits: the spot it was dragged to, or the game's own place.
-- It hangs from its top corner, so it grows downward as quests are added.
local function place()
    if moving then return end
    local spot=EvergreenDB.questTrackerPos
    panel:ClearAllPoints()
    if spot then panel:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",spot[1],spot[2])
    else panel:SetPoint("TOPRIGHT",panel:GetParent(),"TOPRIGHT",-5,0) end
end

local function stopMoving()
    if not moving then return end
    moving=false
    panel:StopMovingOrSizing()
    panel:SetUserPlaced(false)
    local left,top=panel:GetLeft(),panel:GetTop()
    if left and top then EvergreenDB.questTrackerPos={left,top} end
    U.applyQuestTracker()
end

-- Headings, quests and the empty space around them all drag the whole panel.
local function movable(region)
    region:RegisterForDrag("LeftButton")
    region:SetScript("OnDragStart",function()
        if InCombatLockdown() then return end
        moving=true
        panel:StartMoving()
    end)
    region:SetScript("OnDragStop",stopMoving)
end

function U.resetQuestTracker()
    if InCombatLockdown() or not EvergreenDB then return end
    stopMoving()
    EvergreenDB.questTrackerPos=nil
    U.applyQuestTracker()
end
local function groups(module,zone)
    local list,byName={},{}
    for _,info in ipairs(module:BuildQuestWatchInfos()) do
        local quest=info.quest
        local id=quest:GetID()
        local index=C_QuestLog.GetHeaderIndexForQuest(id)
        local header=index and C_QuestLog.GetInfo(index)
        local key=header and header.title or MISCELLANEOUS or "Other"
        if not byName[key] then
            local group={name=key}
            byName[key]=group
            table.insert(list,key==zone and 1 or #list+1,group)
        end
        table.insert(byName[key],quest)
    end
    return list
end

local function makePanel(module)
    panel=CreateFrame("Frame","EvergreenQuestTracker",module)
    panel:Hide()
    panel:SetWidth(width+20)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    movable(panel)
    panel:SetScript("OnHide",stopMoving)
    U.combatSurface(panel,0,0,0,0)
    scroll=CreateFrame("ScrollFrame",nil,panel)
    scroll:SetPoint("TOPLEFT",10,-8)
    scroll:SetPoint("BOTTOMRIGHT",-10,8)
    body=CreateFrame("Frame",nil,scroll)
    body:SetSize(width,1)
    scroll:SetScrollChild(body)
    local thumb=panel:CreateTexture(nil,"ARTWORK")
    thumb:SetWidth(3)
    thumb:SetColorTexture(unpack(U.stone.colors.edge))
    function scroll:updateThumb()
        thumb:SetShown(self.maxScroll>0)
        if self.maxScroll==0 then return end
        local area=panel:GetHeight()-16
        local length=math.max(14,area*area/(area+self.maxScroll))
        thumb:SetHeight(length)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-4,-8-(area-length)*self:GetVerticalScroll()/self.maxScroll)
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(self,delta)
        self:SetVerticalScroll(math.max(0,math.min(self.maxScroll,self:GetVerticalScroll()-delta*45)))
        self:updateThumb()
    end)
end

local function click(row,button)
    if row.zone then
        local folded=EvergreenDB.foldedQuestZones
        folded[row.zone]=not folded[row.zone] or nil
        U.applyQuestTracker()
    else
        QuestObjectiveTracker:OnBlockHeaderClick(row,button)
    end
end

local function getRow(i,y)
    local row=rows[i]
    if not row then
        row=CreateFrame("Button",nil,body)
        rows[i]=row
        row:SetWidth(width)
        row:RegisterForClicks("LeftButtonUp","RightButtonUp")
        row:SetScript("OnClick",click)
        movable(row)
        U.stone.hover(row)
        row.label=row:CreateFontString(nil,"OVERLAY","GameFontNormal")
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(true)
        row.arrow=row:CreateTexture(nil,"ARTWORK")
        row.arrow:SetSize(12,12)
        row.arrow:SetPoint("TOPLEFT",3,-7)
        row.band=U.stone.bar(row,"raised")
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT",0,-y)
    if row.item then row.item:Hide() end
    row.label:ClearAllPoints()
    row:Show()
    return row
end

local function questRow(row,quest)
    local id=quest:GetID()
    row.id,row.zone=id,nil
    row.arrow:Hide()
    row.band:Hide()
    local index=quest:GetQuestLogIndex()
    local complete=quest:IsComplete()
    local item=index and QuestUtil.QuestShowsItemByIndex(index,complete)
    if item then
        if not row.item then
            row.item=CreateFrame("Button",nil,row,"QuestObjectiveItemButtonTemplate")
            row.item:SetPoint("TOPRIGHT",-5,-4)
        end
        row.item:SetUp(index)
        row.item:Show()
    end
    local tag=QuestObjectiveTracker:GetQuestTagText(id)
    local title=quest.title or C_QuestLog.GetTitleForQuestID(id) or "..."
    if tag then title=title.." "..tag end
    local lines={"|cffffd100"..SetQuestTitleLevelAndDifficultyColor(id,title).."|r"}
    if C_QuestLog.IsFailed(id) then
        lines[2]="|cffff9988"..(FAILED or "Failed").."|r"
    elseif complete then
        lines[2]="|cffb3ecc3"..(QUEST_WATCH_QUEST_READY or "Ready to turn in").."|r"
    elseif index then
        for n=1,GetNumQuestLeaderBoards(index) or 0 do
            local text,_,done=GetQuestLogLeaderBoard(n,index)
            if text then lines[#lines+1]=(done and "  |cffb3ecc3+ " or "  - ")..text.."|r" end
        end
        if quest.requiredMoney and quest.requiredMoney>GetMoney() then
            lines[#lines+1]=GetMoneyString(GetMoney()).." / "..GetMoneyString(quest.requiredMoney)
        end
    end
    U.combatText(row.label,14)
    row.label:SetPoint("TOPLEFT",5,-4)
    row.label:SetWidth(width-(item and 47 or 10))
    row.label:SetText(table.concat(lines,"\n"))
    return math.max(item and 38 or 24,math.ceil(row.label:GetStringHeight())+10)
end

local function draw(list,cap)
    local count,y=0,0
    for _,group in ipairs(list) do
        local folded=EvergreenDB.foldedQuestZones[group.name]
        count=count+1
        local row=getRow(count,y)
        row.zone,row.id=group.name,nil
        row.band:Show()
        row.arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
        row.arrow:SetRotation(folded and 0 or -math.pi/2)
        row.arrow:Show()
        U.combatText(row.label,15,true)
        row.label:SetPoint("TOPLEFT",21,-5)
        row.label:SetWidth(width-25)
        row.label:SetText(group.name.."  ("..#group..")")
        local height=math.max(26,math.ceil(row.label:GetStringHeight())+10)
        row:SetHeight(height)
        y=y+height+2
        if not folded then
            for _,quest in ipairs(group) do
                count=count+1
                row=getRow(count,y)
                height=questRow(row,quest)
                row:SetHeight(height)
                y=y+height
            end
        end
    end
    for i=count+1,#rows do rows[i]:Hide() end
    body:SetHeight(y)
    panel:SetHeight(math.min(cap,y+16))
    scroll.maxScroll=math.max(0,y+16-cap)
    scroll:SetVerticalScroll(math.min(scroll.maxScroll,scroll:GetVerticalScroll()))
    scroll:updateThumb()
end

-- The game shows its "All Objectives" bar again on every tracker update, even
-- when the quest list itself has not changed, so hide it each time it is shown.
-- A collapsed tracker keeps the bar, because it is the only way to expand it.
local headerHooked
local function wantsHeader()
    return not U.look("zoneQuestTracker") or ObjectiveTrackerFrame:IsCollapsed()
end

local function updateHeader()
    local root=ObjectiveTrackerFrame
    if not root or not root.Header then return end
    if not headerHooked then
        if not U.look("zoneQuestTracker") then return end
        headerHooked=true
        hooksecurefunc(root.Header,"Show",function(header)
            if not wantsHeader() then header:Hide() end
        end)
    end
    root.Header:SetShown(wantsHeader() and (not root.ShouldShowHeader or root:ShouldShowHeader()))
end

local function restore(module)
    if not active then return end
    active=false
    panel:Hide()
    module.Header:Show()
    module.ContentsFrame:SetShown(not module:IsCollapsed())
    module:ClearHeightModifier("Evergreen")
end

local function schedule()
    events:SetScript("OnUpdate",function(self)
        self:SetScript("OnUpdate",nil)
        U.applyQuestTracker()
    end)
end

function U.applyQuestTracker()
    local module=QuestObjectiveTracker
    if not module or not EvergreenDB then return end
    updateHeader()
    if not U.look("zoneQuestTracker") then restore(module); return end
    if not hooked then
        hooksecurefunc(module,"EndLayout",schedule)
        hooked=true
    end
    local zone=GetRealZoneText()
    local db=EvergreenDB
    db.foldedQuestZones=db.foldedQuestZones or {}
    if zone and zone~="" and lastZone~=zone then
        if lastZone then db.foldedQuestZones[zone]=nil end
        lastZone=zone
        if scroll then scroll:SetVerticalScroll(0) end
    end
    -- Leave special offer/turn-in blocks and collapsed native controls intact.
    if not module:IsShown() or module:IsCollapsed() or GetNumAutoQuestPopUps()>0 then
        restore(module)
        return
    end
    local list=groups(module,zone)
    if #list==0 then restore(module); return end
    if not panel then makePanel(module) end
    local moved=EvergreenDB.questTrackerPos or moving
    local cap=UIParent:GetHeight()*.52
    if not moved then cap=math.min(cap,module.availableHeight or 450) end
    if cap<60 then restore(module); return end
    draw(list,math.floor(cap))
    place()
    active=true
    module.Header:Hide()
    module.ContentsFrame:Hide()
    -- Once moved, it leaves almost no gap in the game's own tracker.
    module:SetHeightModifier("Evergreen",(moved and 1 or panel:GetHeight())-module.contentsHeight)
    panel:Show()
end

for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","QUEST_LOG_UPDATE","QUEST_WATCH_LIST_CHANGED","QUEST_WATCH_UPDATE","PLAYER_MONEY"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent",function()
    if U.look("zoneQuestTracker") then schedule() end
end)
