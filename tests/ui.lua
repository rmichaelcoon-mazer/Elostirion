-- Lua 5.1 smoke tests. Mock the client and LAB boundary, not secure execution.
local combat, events, buttons = true, nil, {}
local methods = {}
local function noop() end
for name in ("SetShadowOffset SetShadowColor SetRotation SetAllPoints RegisterEvent RegisterUnitEvent SetHeight SetStatusBarTexture SetStatusBarColor SetMinMaxValues SetValue SetText SetJustifyH SetWordWrap RegisterForClicks SetFont SetFontObject SetTextColor SetBackdrop SetBackdropColor SetBackdropBorderColor UnregisterAllEvents"):gmatch("%S+") do
    methods[name] = noop
end
function CreateFrame(_,name,parent,template)
    assert(not template or not template:match("^Unknown layout region"), "unexpected inherited template")
    local f = setmetatable({parent=parent,points={},width=144,height=144},{__index=methods})
    events = events or f
    return f
end
function methods:CreateFontString() return CreateFrame() end
function methods:SetScript(k,v) self[k]=v end
function methods:SetAttribute(k,v) self[k]=v end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:ClearAllPoints() self.points={} end
function methods:SetPoint(...) table.insert(self.points,{...}) end
function methods:GetNumPoints() return #self.points end
function methods:GetPoint(i) return unpack(self.points[i]) end
function methods:GetMaskTexture() return self.mask end
function methods:SetMaskTexture(m) self.mask=m end
function methods:Show() self.hidden=false end
function methods:Hide() self.hidden=true end
function methods:IsShown() return not self.hidden end
function methods:SetState(n,kind,id) assert(kind=="action"); self[n]=id end
function LibStub()
    return {CreateButton=function(_,i,name,parent,config)
        local b=CreateFrame(nil,name,parent)
        buttons[config.keyBoundTarget]=b
        return b
    end}
end
function InCombatLockdown() return combat end
function UnitAffectingCombat() return false end
function UnitExists() return true end
function UnitName(u) return u end
function UnitHealth() return 100 end
UnitPower,UnitPowerMax,UnitPowerType,UnitHealthMax=UnitHealth,UnitHealth,UnitHealth,UnitHealth
RegisterUnitWatch,UnregisterUnitWatch,RegisterStateDriver,UnregisterStateDriver=noop,noop,noop,noop
local targetPanel
function methods:AddAuraGroup(key,filter,config)
    targetPanel=self.parent
    self[key]=filter
end
methods.SetUnit=noop
methods.SetEnabled=noop
local forms={768,5487}
local active=1
function GetNumShapeshiftForms() return #forms end
function GetShapeshiftFormInfo(i) return "icon",i==active,true,forms[i] end
function methods:CreateTexture() return CreateFrame() end
function methods:SetShown(v) self.hidden=not v end
for method in ("SetTexCoord SetHighlightTexture SetColorTexture SetTexture SetDesaturated"):gmatch("%S+") do
    methods[method]=noop
end
local class="DRUID"
function UnitClass() return "Class",class end
C_ActionBar={GetOverrideBarIndex=function() return 17 end}
function GetVehicleBarIndex() return 16 end
function GetTempShapeshiftBarIndex() return 18 end
function methods:GetAttribute(key) return self[key] end
function methods:IsVisible() return self:IsShown() end
function RegisterStateDriver(frame,key,driver)
    assert(not combat)
    frame[key]=driver
    if key=="visibility" then frame:Show() end
end
SlashCmdList={}
EvergreenUILayoutDB={enabled=true,previewBars=true,compare=true}
local E={}
for file in io.lines("EvergreenUI/EvergreenUI.toc") do
    if file:match("^[%w]+%.lua$") then assert(loadfile("EvergreenUI/"..file))("EvergreenUI",E) end
end
UIParent=CreateFrame()
UIParent:SetSize(1920,1080)
Minimap=CreateFrame(nil,nil,UIParent)
Minimap:SetMaskTexture("original")
Minimap:SetPoint("TOP",UIParent,"TOP",1,2)
MinimapBorder=CreateFrame(nil,nil,Minimap)
function GetMinimapZoneText() error("injected minimap failure") end
events:OnEvent("PLAYER_LOGIN")
assert(not E.ready and not next(buttons))
combat=false
events:OnEvent("PLAYER_REGEN_ENABLED")
assert(select("#", E.Layout:Get("Actions"))==1)
assert(not pcall(E.Layout.Get,E.Layout,"Missing"))
assert(E.ready and E.modules.Minimap.failed and not E.Ownership.claims.Minimap)
assert(Minimap.parent==UIParent and Minimap.mask=="original" and Minimap:IsShown())
assert(Minimap:GetPoint(1)=="TOP" and MinimapBorder:IsShown())
for i=1,12 do
    local b=buttons["ACTIONBUTTON"..i]
    assert(b[0]==i and b.parent:IsShown())
    for page=1,12 do assert(b[page]==12*(page-1)+i) end
    assert(buttons["MULTIACTIONBAR1BUTTON"..i][0]==60+i)
end
assert(not E.modules.UnitFrames.failed and E.modules.UnitFrames.frames.target.unit=="target")
combat=true
UIParent:SetSize(960,720)
events:OnEvent("UI_SCALE_CHANGED")
assert(E.Layout.buttonSize==42)
combat=false
events:OnEvent("PLAYER_REGEN_ENABLED")
assert(E.Layout.buttonSize==35 and buttons.ACTIONBUTTON1.width==35)
local A=E.modules.ActionBars
local primary=A.bars[1]
-- Evaluate the ordered subset of macro conditions generated by Paging.
local function selectState(driver,flags)
    for clause in driver:gmatch("[^;]+") do
        local conditions,value=clause:match("%[([^%]]+)%]%s+(%w+)")
        if not conditions then return clause:match("%w+") end
        local valid=true
        for flag in conditions:gmatch("[^,]+") do
            if not flags[flag] then valid=false end
        end
        if valid then return value end
    end
end
local function transition(flags,page)
    assert(selectState(A.container.visibility,flags)=="show")
    local state=selectState(primary.page,flags)
    assert(tonumber(state)==page)
    for i,b in ipairs(primary.buttons) do
        b.action=b[tonumber(state)]
        assert(b.action==(page-1)*12+i)
        _G["ActionButton"..i]={action=b.action}
        A.bars[2].buttons[i].action=60+i
        _G["MultiBarBottomLeftButton"..i]={action=60+i}
    end
    assert(A:Check()=="24 slots match, 0 differ, 0 unavailable.")
end
combat=true
transition({},1)
transition({["bonusbar:1"]=true},7)
transition({["bonusbar:1"]=true,stealth=true},7)
for i=1,12 do assert(primary.buttons[i].action==72+i) end
transition({["bonusbar:1"]=true},7)
transition({["bonusbar:2"]=true},8)
transition({["bonusbar:3"]=true},9)
transition({["bonusbar:3"]=true,["bar:4"]=true},4)
transition({["bar:2"]=true,vehicleui=true},16)
transition({possessbar=true},16)
transition({overridebar=true,vehicleui=true},17)
transition({shapeshift=true},18)
transition({},1)
local F=E.modules.Forms
assert(not F.failed and F.buttons[1].spell==768 and F.buttons[2].spell==5487)
assert(F.buttons[1].mark:IsShown() and not F.buttons[2].mark:IsShown())
active=2
F.root:OnEvent("UPDATE_SHAPESHIFT_FORM")
assert(not F.buttons[1].mark:IsShown() and F.buttons[2].mark:IsShown())
forms={5487}
F.root:OnEvent("UPDATE_SHAPESHIFT_FORMS")
assert(F.buttons[1].spell==768)
combat=false
events:OnEvent("PLAYER_REGEN_ENABLED")
assert(F.buttons[1].spell==5487 and not F.buttons[2]:IsShown() and not F.buttons[2].spell)
ActionButton1.action=73
ActionButton2=nil
assert(A:Check():find("22 slots match, 1 differ, 1 unavailable.",1,true))
combat=false
class="ROGUE"
GetVehicleBarIndex=nil
C_ActionBar.GetOverrideBarIndex=function() error("unavailable") end
GetTempShapeshiftBarIndex=function() return 0 end
local driver,_,visibility=A:Paging()
assert(selectState(driver,{["bonusbar:1"]=true,stealth=true})=="7")
for _,mode in ipairs({"vehicleui","possessbar","overridebar","shapeshift"}) do
    assert(selectState(visibility,{[mode]=true})=="hide")
end
assert(selectState(visibility,{})=="show")
-- Simulate the native rows after the standalone comparison tests.
for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton"}) do
    for i=1,12 do _G[prefix..i]=CreateFrame() end
end
function UnitCastingInfo() return "Test",nil,nil,1000,3000 end
function UnitChannelInfo() end
function GetTime() return 2 end
local n=3
function GetComboPoints(unit,target)
    assert(unit=="player" and target=="target")
    return n
end
local player=E.modules.UnitFrames.frames.player
assert(not player.combat:IsShown())
player:OnEvent("PLAYER_REGEN_DISABLED")
assert(player.combat:IsShown())
player:OnEvent("UNIT_HEALTH")
assert(player.combat:IsShown())
player:OnEvent("PLAYER_REGEN_ENABLED")
assert(not player.combat:IsShown())
for _,v in ipairs({0,1,2,3,4,5,0}) do
    n=v
    targetPanel:OnEvent("UNIT_POWER_FREQUENT")
    for i,pip in ipairs(targetPanel.points) do
        assert(pip.fill:IsShown()==(i<=v))
        assert(pip.rim:IsShown()==(v>0))
    end
end
n=3
targetPanel:OnEvent("COMBO_TARGET_CHANGED")
assert(targetPanel.points[3].fill:IsShown())
n=0
targetPanel:OnEvent("PLAYER_TARGET_CHANGED")
assert(not targetPanel.points[1].fill:IsShown())
local left,right=E.Layout:Get("Player"),E.Layout:Get("Target")
assert(left.points[1][4]==-right.points[1][4])
assert(right.points[1][4]>=math.min(218,math.floor(E.Layout:Get("Actions").width*.26)))
assert(right.points[1][4]+right.width+13<=UIParent.width/2)
assert(right.points[1][4]>=E.modules.Forms.root.width/2+18)
assert(left.points[1][2]==E.Layout:Get("Actions") and left.height==44)
targetPanel:OnShow()
assert(targetPanel.cast:IsShown())
function UnitCastingInfo() end
targetPanel:OnUpdate(.1)
assert(not targetPanel.cast:IsShown())
E.db.compare=false
PlayerFrame=CreateFrame()
StanceBarFrame=CreateFrame()
TargetFrame=CreateFrame(nil,nil,UIParent)
TargetFrame:Hide()
local dock=E.modules.Dock
dock:Initialize()
dock:Layout()
assert(E.Layout.docked and E.Layout:Get("Actions").points[1][5]==16)
assert(ActionButton1.visibility:find("show; hide",1,true))
assert(MultiBarBottomLeftButton12.visibility==ActionButton1.visibility)
assert(A.container.visibility:find("hide; show",1,true))
TargetFrame:Show()
assert(TargetFrame:GetParent()==E.Ownership.hidden and not E.Ownership.hidden:IsShown())
assert(StanceBarFrame.visibility==ActionButton1.visibility)
assert(PlayerFrame.visibility==ActionButton1.visibility)
dock:Shutdown()
assert(TargetFrame:GetParent()==UIParent and not TargetFrame:IsShown())
assert(not E.Layout.docked and E.Layout:Get("Actions").points[1][5]==142)
assert(A.container.visibility==A.previewVisibility)
E.db.compare=true
dock:Initialize()
dock:Layout()
assert(not E.Layout.docked)
E.db.compare=false
MicroMenuContainer=CreateFrame(nil,nil,UIParent)
BagsBar=CreateFrame(nil,nil,UIParent)
MainActionBar=CreateFrame(nil,nil,UIParent)
MainActionBar.EndCaps=CreateFrame(nil,nil,MainActionBar)
ActionButton1:SetParent(MainActionBar)
StatusTrackingBarManager=CreateFrame(nil,nil,UIParent)
MainMenuBarBackpackButton=CreateFrame(nil,nil,UIParent)
MainMenuBarTexture0=CreateFrame(nil,nil,UIParent)
MainMenuExpBar=CreateFrame(nil,nil,UIParent)
local watched
C_Reputation={GetWatchedFactionData=function() return watched end}
function UnitXPMax() return 100 end
function UnitXP() return 50 end
MultiBarBottomRight=CreateFrame()
MultiBarBottomRight:Hide()
for i=1,12 do _G["MultiBarBottomRightButton"..i]=CreateFrame() end
A.bars={}
A:Initialize()
dock:Initialize()
dock:Layout()
assert(MicroMenuContainer:GetPoint(1)=="BOTTOMLEFT")
assert(BagsBar:GetPoint(1)=="BOTTOMRIGHT")
assert(not E.Utility.rep:IsShown())
watched={currentStanding=750,currentReactionThreshold=0,nextReactionThreshold=3000}
E.Utility.rep:OnEvent("UPDATE_FACTION")
assert(E.Utility.rep:IsShown())
MainActionBar:Show()
MainActionBar.EndCaps:Show()
StatusTrackingBarManager:Show()
assert(MainActionBar:GetParent()==dock.gate and dock.gate.visibility:find("show; hide",1,true))
assert(StatusTrackingBarManager:GetParent()==E.Ownership.hidden and E.Utility.xp:IsShown())
assert(#A.bars==3 and MultiBarBottomRightButton12.visibility==dock.gate.visibility)
for i=1,12 do assert(buttons["MULTIACTIONBAR2BUTTON"..i][0]==48+i) end
assert(E.Layout:Get("Actions").height==2*(E.Layout.buttonSize+3)-3)
local pitch=E.Layout.buttonSize+3
assert(A.bars[3].points[1][4]==12*pitch+9)
for i,b in ipairs(A.bars[3].buttons) do
    assert(b.points[1][4]==((i-1)%6)*pitch)
    assert(b.points[1][5]==(i<=6 and pitch or 0))
end
assert(E.Layout:Get("Actions").width==18*pitch+6)
MultiBarBottomRight.actionButtons={MultiBarBottomRightButton1}
MultiBarBottomRightButton1=nil
assert(A:Native(3,1)==MultiBarBottomRight.actionButtons[1])
for i=1,12 do
    A:Native(3,i).action=48+i
    A:Native(2,i).action=60+i
    A:Native(1,i).action=i
    for _,bar in ipairs(A.bars) do bar.buttons[i].action=bar.buttons[i][0] end
end
assert(A:Check()=="36 slots match, 0 differ, 0 unavailable.")
dock:Shutdown()
assert(not MultiBarBottomRight:IsShown())
assert(MainActionBar:GetParent()==UIParent and StatusTrackingBarManager:GetParent()==UIParent and not E.Utility.xp:IsShown())
function methods:SetText(value) self.text=value end
methods.SetFrameStrata=noop
function methods:SetFrameRef(k,v) self[k]=v end
function methods:GetFrameRef(k) return self[k] end
function GetMinimapZoneText() return "Barrens" end
function GetMoney() return 20304 end
local opened=false
function ToggleAllBags() opened=true end
C_Container={GetContainerNumFreeSlots=function(i) return i,0 end}
C_Map={GetBestMapForUnit=function() return 1 end,GetPlayerMapPosition=function()
    return {GetXY=function() return .125,.75 end}
end}
local map=E.modules.Minimap
map.failed=false
map:Initialize()
MinimapCluster=CreateFrame(nil,nil,UIParent)
MinimapCluster.Tracking=CreateFrame(nil,nil,MinimapCluster)
MinimapCluster.Tracking.Button=CreateFrame(nil,nil,MinimapCluster.Tracking)
GameTimeFrame=CreateFrame(nil,nil,MinimapCluster)
AddonCompartmentFrame=CreateFrame(nil,nil,MinimapCluster)
GameTimeFrame:SetPoint("TOP",MinimapCluster,"TOP",0,0)
local panel=E.modules.MapPanel
panel:Initialize()
dock:Initialize()
dock:Layout()
panel:Layout()
assert(GameTimeFrame.parent==panel.panel and MinimapCluster.Tracking.parent==panel.panel)
assert(MinimapCluster.Tracking.Button.parent==MinimapCluster.Tracking)
assert(GameTimeFrame.points[1][4]~=MinimapCluster.Tracking.points[1][4])
assert(AddonCompartmentFrame.points[1][3]=="TOPRIGHT")
panel.root:OnEvent("PLAYER_ENTERING_WORLD")
assert(GameTimeFrame:GetNumPoints()==1)
assert(panel.active and not map.zone:IsShown())
assert(panel.coords.text=="12.5, 75.0" and panel.space.text=="Bags · 10 free")
assert(panel.cash.text=="2g 03s 04c")
panel.bags:OnClick()
assert(opened and MicroMenuContainer.parent==panel.drawer and BagsBar.parent==panel.drawer)
local toggle=assert(loadstring("return function(self) "..panel.menu._onclick.." end"))()
toggle(panel.menu)
assert(panel.drawer:IsShown())
toggle(panel.menu)
assert(not panel.drawer:IsShown())
C_Map.GetBestMapForUnit=function() return nil end
panel:Position()
assert(panel.coords.text=="—")
panel:Shutdown()
E.Ownership:Restore(panel)
assert(GameTimeFrame.parent==MinimapCluster and GameTimeFrame:GetPoint(1)=="TOP")
assert(MinimapCluster.Tracking.parent==MinimapCluster and AddonCompartmentFrame.parent==MinimapCluster)
assert(MicroMenuContainer.parent==UIParent and BagsBar.parent==UIParent)
print("UI smoke checks passed")
