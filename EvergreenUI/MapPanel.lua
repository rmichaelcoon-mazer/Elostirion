local _, E = ...
local P = {}

local function coordinates()
    local id = C_Map.GetBestMapForUnit("player")
    local pos = id and C_Map.GetPlayerMapPosition(id,"player")
    if not pos then return "—" end
    local x,y = pos:GetXY()
    if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return "—" end
    if not x or not y then return "—" end
    return ("%.1f, %.1f"):format(x*100,y*100)
end

function P:Position()
    local ok,value = pcall(coordinates)
    self.coords:SetText(ok and value or "—")
end

function P:Refresh()
    local free = 0
    for bag=0,NUM_BAG_SLOTS or 4 do
        local slots = C_Container.GetContainerNumFreeSlots(bag)
        free = free + (slots or 0)
    end
    self.space:SetText(("Bags · %d free"):format(free))
    local money = GetMoney()
    self.cash:SetText(("%dg %02ds %02dc"):format(math.floor(money/10000),math.floor(money/100)%100,money%100))
    self.zone:SetText(GetMinimapZoneText() or "")
    self:Position()
end

-- Move the tracking holder intact so its dropdown retains its native parent.
-- The addon compartment normally follows the calendar, so give it a separate
-- anchor at the edge of the map instead of letting it cover the tracker.
function P:MapControls()
    local function attach(frame,anchor,x,y)
        if not frame then return end
        E.Ownership:Capture(frame,self)
        frame:SetParent(self.panel)
        frame:ClearAllPoints()
        frame:SetPoint("CENTER",self.panel,anchor,x,y)
    end
    attach(MinimapCluster and MinimapCluster.Tracking,"BOTTOMRIGHT",-51,16)
    attach(GameTimeFrame,"BOTTOMRIGHT",-20,16)
    if GameTimeFrame and AddonCompartmentFrame then
        attach(AddonCompartmentFrame,"TOPRIGHT",-16,20)
    end
end

function P:Arrange()
    self:MapControls()
    for _,f in ipairs({MicroMenuContainer,BagsBar}) do
        E.Ownership:Capture(f,self)
        f:SetParent(self.drawer)
        f:ClearAllPoints()
        f:SetPoint("BOTTOMRIGHT",self.drawer,"BOTTOMRIGHT",-9,f==BagsBar and 9 or 58)
    end
end

function P:Initialize()
    local map=E.modules.Minimap
    if not map.shell or map.failed or not E.db.previewBars or E.db.compare then return end
    if not (MicroMenuContainer and BagsBar and C_Container and C_Container.GetContainerNumFreeSlots
        and (ToggleAllBags or ToggleBackpack)) then return end
    local root=CreateFrame("Frame",nil,map.shell)
    self.root=root
    root:SetFrameStrata("HIGH")
    root:SetPoint("TOPLEFT",map.shell,"BOTTOMLEFT",0,3)
    root:SetPoint("TOPRIGHT",map.shell,"BOTTOMRIGHT",0,3)
    root:SetHeight(66)
    local panel=E.Theme:Panel(root)
    self.panel=panel
    panel:SetBackdropColor(.055,.075,.06,1)
    self.coords=E.Theme:Text(panel,13)
    self.coords:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-10,-6)
    self.zone=E.Theme:Text(panel,14,true)
    self.zone:SetPoint("TOPLEFT",panel,"TOPLEFT",10,-6)
    self.zone:SetPoint("RIGHT",self.coords,"LEFT",-6,0)
    self.zone:SetJustifyH("LEFT")
    self.zone:SetWordWrap(false)
    self.cash=E.Theme:Text(panel,13)
    self.cash:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",10,6)
    self.cash:SetTextColor(1,.81,.43)

    local bags=CreateFrame("Button",nil,panel)
    bags:SetPoint("LEFT",panel,"LEFT",6,3)
    bags:SetSize(133,19)
    bags:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
    self.space=E.Theme:Text(bags,14)
    self.space:SetPoint("LEFT",bags,"LEFT",4,0)
    bags:SetScript("OnClick",function()
        if ToggleAllBags then ToggleAllBags() else ToggleBackpack() end
    end)
    self.bags=bags
    local menu=CreateFrame("Button",nil,panel,"SecureHandlerClickTemplate")
    menu:SetPoint("RIGHT",panel,"RIGHT",-5,3)
    menu:SetSize(61,18)
    menu:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
    local label=E.Theme:Text(menu,15)
    label:SetPoint("CENTER")
    label:SetText("Menu")
    local drawer=CreateFrame("Frame",nil,UIParent,"SecureHandlerBaseTemplate")
    self.drawer=drawer
    drawer:SetFrameStrata("HIGH")
    drawer:SetSize(math.max(350,MicroMenuContainer:GetWidth()+20,BagsBar:GetWidth()+20),108)
    drawer:SetPoint("BOTTOMRIGHT",root,"BOTTOMLEFT",-6,0)
    drawer:Hide()
    local back=drawer:CreateTexture(nil,"BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(.05,.07,.055,.97)
    menu:RegisterForClicks("LeftButtonUp")
    menu:SetFrameRef("drawer",drawer)
    menu:SetAttribute("_onclick", [[
        local drawer = self:GetFrameRef("drawer")
        if drawer:IsShown() then drawer:Hide() else drawer:Show() end
    ]])
    self.menu=menu
    self:Refresh()
    for _,event in ipairs({"PLAYER_MONEY","BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD",
        "ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA"}) do root:RegisterEvent(event) end
    root:SetScript("OnEvent",function(_,event)
        self:Refresh()
        if event=="PLAYER_ENTERING_WORLD" then
            E:OutOfCombat("mapPanel",function() if self.active then self:Arrange() end end)
        end
    end)
    local elapsed=0
    root:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.3 then elapsed=0; self:Position() end
    end)
end

function P:Layout()
    if not self.root then return end
    if not E.Layout.docked then
        self:Shutdown()
        E.Ownership:Restore(self)
        return
    end
    self:Arrange()
    self.active=true
    E.modules.Minimap.zone:Hide()
end

function P:Shutdown()
    self.active=false
    if self.root then self.root:UnregisterAllEvents(); self.root:Hide() end
    if self.drawer then self.drawer:Hide() end
    if E.modules.Minimap.zone then E.modules.Minimap.zone:Show() end
end
E:Register("MapPanel",P)
