-- Render the quest portion only. Leave Blizzard's module in charge of
-- visibility, other objective types, watch ordering and quest actions.
local U=EvergreenUI
local events=CreateFrame("Frame")
local panel,scroll,body,active,lastZone,hooked
local rows={}
local width=270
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
    panel:SetPoint("TOPRIGHT",module,"TOPRIGHT",-5,0)
    panel:SetWidth(width+20)
    U.combatSurface(panel,0,0,0,0)
    scroll=CreateFrame("ScrollFrame",nil,panel)
    scroll:SetPoint("TOPLEFT",10,-8)
    scroll:SetPoint("BOTTOMRIGHT",-10,8)
    body=CreateFrame("Frame",nil,scroll)
    body:SetSize(width,1)
    scroll:SetScrollChild(body)
    local thumb=panel:CreateTexture(nil,"ARTWORK")
    thumb:SetWidth(3)
    thumb:SetColorTexture(.73,.78,.62,.85)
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
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        row.label=row:CreateFontString(nil,"OVERLAY","GameFontNormal")
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(true)
        row.arrow=row:CreateTexture(nil,"ARTWORK")
        row.arrow:SetSize(12,12)
        row.arrow:SetPoint("TOPLEFT",3,-7)
        row.band=row:CreateTexture(nil,"BACKGROUND")
        row.band:SetAllPoints()
        row.band:SetColorTexture(.22,.33,.26,.65)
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
    local lines={"|cffffd585"..SetQuestTitleLevelAndDifficultyColor(id,title).."|r"}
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

local function restore(module)
    if not active then return end
    active=false
    panel:Hide()
    module.Header:Show()
    module.ContentsFrame:SetShown(not module:IsCollapsed())
    module:ClearHeightModifier("Evergreen")
    if panel.hidHeader then ObjectiveTrackerFrame.Header:Show(); panel.hidHeader=nil end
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
    if not EvergreenDB.zoneQuestTracker then restore(module); return end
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
    local cap=math.min(module.availableHeight or 450,UIParent:GetHeight()*.52)
    if cap<60 then restore(module); return end
    draw(list,math.floor(cap))
    active=true
    module.Header:Hide()
    module.ContentsFrame:Hide()
    module:SetHeightModifier("Evergreen",panel:GetHeight()-module.contentsHeight)
    local root=ObjectiveTrackerFrame
    local alone=module.parentContainer==root or not module.parentContainer
    for _,other in ipairs(root.modules) do
        if other~=module and other:IsShown() then alone=false; break end
    end
    if alone and root.Header:IsShown() then root.Header:Hide(); panel.hidHeader=true
    elseif not alone and panel.hidHeader then root.Header:Show(); panel.hidHeader=nil end
    panel:Show()
end

for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","QUEST_LOG_UPDATE","QUEST_WATCH_LIST_CHANGED","QUEST_WATCH_UPDATE","PLAYER_MONEY"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent",function()
    if EvergreenDB and EvergreenDB.zoneQuestTracker then schedule() end
end)
