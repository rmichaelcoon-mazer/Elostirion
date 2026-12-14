local rows,methods={},{}
local function noop() end
for key in ("SetWidth SetSize SetPoint SetAllPoints EnableMouseWheel SetScrollChild RegisterForClicks SetHighlightTexture SetJustifyH SetWordWrap SetColorTexture ClearAllPoints SetTexture SetRotation RegisterEvent"):gmatch("%S+") do methods[key]=noop end
function CreateFrame(kind,name,parent,template)
    local f=setmetatable({visible=true,offset=0},{__index=methods})
    if name then _G[name]=f end
    if kind=="Button" and not template then table.insert(rows,f) end
    return f
end
function methods:CreateFontString() return CreateFrame() end
methods.CreateTexture=methods.CreateFontString
function methods:SetScript(k,v) self[k]=v end
function methods:Show() self.visible=true end
function methods:Hide() self.visible=false end
function methods:SetShown(v) self.visible=v end
function methods:IsShown() return self.visible end
function methods:SetHeight(v) self.height=v end
function methods:GetHeight() return self.height or 1080 end
function methods:GetStringHeight() return 18 end
function methods:SetText(t) self.text=t end
function methods:SetVerticalScroll(n) self.offset=n end
function methods:GetVerticalScroll() return self.offset end
function methods:SetUp(index) self.index=index end
UIParent=CreateFrame()
EvergreenUI={combatText=noop,combatSurface=noop}
EvergreenDB={zoneQuestTracker=true,foldedQuestZones={Barrens=true}}
local zone,popup="Barrens",0
function GetRealZoneText() return zone end
function GetNumAutoQuestPopUps() return popup end
function hooksecurefunc(_,key,fn) assert(key=="EndLayout") end
function GetNumQuestLeaderBoards() return 1 end
function GetQuestLogLeaderBoard() return "Horns 2/5" end
function SetQuestTitleLevelAndDifficultyColor(_,s) return s end
QuestUtil={QuestShowsItemByIndex=function(i) return i==2 end}
C_QuestLog={GetHeaderIndexForQuest=function(id) return id==1 and 1 or 2 end,
    GetInfo=function(i) return {title=i==1 and "Ashenvale" or "Barrens"} end,IsFailed=noop}
local watches={}
for i=1,3 do
    local function index() return i end
    watches[i]={quest={GetID=index,GetQuestLogIndex=index,IsComplete=noop,title="Quest "..i}}
end
local m=CreateFrame()
QuestObjectiveTracker=m
ObjectiveTrackerFrame={Header=CreateFrame(),modules={m}}
m.Header,m.ContentsFrame=CreateFrame(),CreateFrame()
m.GetQuestTagText,m.IsCollapsed=noop,noop
function m:BuildQuestWatchInfos() return watches end
function m:SetHeightModifier(_,v) self.mod=v end
function m:ClearHeightModifier() self.mod=nil end
function m:OnBlockHeaderClick(row,button) self.clicked={row.id,button} end
m.availableHeight,m.contentsHeight=120,100
dofile("QuestTracker.lua")
local refresh=EvergreenUI.applyQuestTracker
refresh()
assert(rows[1].label.text=="Barrens  (2)" and rows[2].zone=="Ashenvale")
rows[1]:OnClick("LeftButton")
assert(rows[2].item.index==2 and rows[2].label.text:find("Horns"))
assert(EvergreenQuestTracker.height==120 and not m.Header.visible)
rows[2]:OnClick("RightButton")
assert(m.clicked[1]==2 and m.clicked[2]=="RightButton")
rows[4]:OnClick("LeftButton")
refresh()
assert(EvergreenDB.foldedQuestZones.Ashenvale and not rows[5].visible)
zone="Ashenvale"
refresh()
assert(rows[1].zone==zone and rows[2].id==1 and not rows[2].item.visible)
popup=1
refresh()
assert(m.Header.visible and m.ContentsFrame.visible and ObjectiveTrackerFrame.Header.visible)
popup=0
refresh()
EvergreenDB.zoneQuestTracker=false
refresh()
assert(not EvergreenQuestTracker.visible and m.Header.visible and not m.mod)
print("Quest tracker checks passed")
