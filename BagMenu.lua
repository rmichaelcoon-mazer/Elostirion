local U=EvergreenKit
local driver=CreateFrame("Frame")
local bar,drawer,stash,list,slots,pending,moving
-- Only the buttons this client actually has are listed.
local entries={
    {"CharacterMicroButton","Character"},
    {"SpellbookMicroButton","Spellbook"},
    {"PlayerSpellsMicroButton","Spells & Talents"},
    {"TalentMicroButton","Talents"},
    {"ProfessionMicroButton","Professions"},
    {"QuestLogMicroButton","Quest Log"},
    {"SocialsMicroButton","Social"},
    {"GuildMicroButton","Guild"},
    {"WorldMapMicroButton","World Map"},
    {"LFDMicroButton","Group Finder"},
    {"LFGMicroButton","Looking for Group"},
    {"AchievementMicroButton","Achievements"},
    {"CollectionsMicroButton","Collections"},
    {"HelpMicroButton","Help"},
    {"MainMenuMicroButton","Game Menu"},
}

-- Open the menu away from the nearest screen edge so it never covers the icons.
local function placeDrawer()
    if InCombatLockdown() or not bar.GetCenter then return end
    local x,y=bar:GetCenter()
    if not x then return end
    local below=y>UIParent:GetHeight()/2
    local side=x<UIParent:GetWidth()/2 and "LEFT" or "RIGHT"
    drawer:ClearAllPoints()
    drawer:SetPoint((below and "TOP" or "BOTTOM")..side,bar,(below and "BOTTOM" or "TOP")..side,0,below and -6 or 6)
end

local function stopMoving()
    if not moving then return end
    moving=false
    bar:StopMovingOrSizing()
    local point,_,relative,x,y=bar:GetPoint()
    EvergreenDB.bagMenuPos={point,relative,x,y}
    placeDrawer()
end

local function movable(b)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function()
        if InCombatLockdown() then return end
        moving=true
        GameTooltip:Hide()
        bar:StartMoving()
    end)
    b:SetScript("OnDragStop",stopMoving)
end

local function buildList()
    local count=0
    for _,entry in ipairs(entries) do
        local target=_G[entry[1]]
        if target then
            local b=CreateFrame("Button",nil,list,"SecureActionButtonTemplate")
            b:SetSize(170,24)
            b:SetPoint("TOPLEFT",list,"TOPLEFT",0,-count*24)
            b:RegisterForClicks("LeftButtonUp")
            b:SetAttribute("useOnKeyDown",false)
            b:SetAttribute("type","click")
            b:SetAttribute("clickbutton",target)
            U.stone.hover(b)
            local text=b:CreateFontString(nil,"OVERLAY","GameFontNormal")
            U.combatText(text,15)
            text:SetPoint("LEFT",b,"LEFT",10,0)
            text:SetText(entry[2])
            count=count+1
        end
    end
    return count*24
end
local saved={}
local function refresh()
    local free=0
    for bag=0,NUM_BAG_SLOTS or 4 do
        free=free+(C_Container.GetContainerNumFreeSlots(bag) or 0)
    end
    slots:SetText(free)
end

local function button(name,x,width,left,tip,template)
    local b=CreateFrame("Button",name,bar,template)
    b:SetPoint("LEFT",bar,"LEFT",x,0)
    b:SetSize(width,50)
    U.combatSurface(b,0,0,0,0)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("LEFT",6,0)
    icon:SetSize(38,38)
    icon:SetTexture("Interface\\AddOns\\Evergreen\\BagMenu.tga")
    icon:SetTexCoord(left,left+.5,0,1)
    U.stone.hover(b)
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText(tip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end

local function create()
    bar=CreateFrame("Frame","EvergreenBagMenu",UIParent)
    bar:SetFrameStrata("MEDIUM")
    local p=EvergreenDB.bagMenuPos or {"BOTTOMRIGHT","BOTTOMRIGHT",-10,10}
    bar:SetPoint(p[1],UIParent,p[2],p[3],p[4])
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    bar:SetSize(141,50)
    local bag=button("EvergreenSatchel",0,85,0,"Open or close all bags • Drag to move")
    movable(bag)
    bag:SetScript("OnClick",function() ToggleAllBags() end)
    slots=bag:CreateFontString(nil,"OVERLAY","GameFontNormal")
    U.combatText(slots,16)
    slots:SetPoint("CENTER",bag,"LEFT",63,0)
    drawer=CreateFrame("Frame","EvergreenMenuDrawer",UIParent,"SecureHandlerBaseTemplate")
    drawer:SetFrameStrata("HIGH")
    drawer:SetPoint("BOTTOMRIGHT",bar,"TOPRIGHT",0,6)
    drawer:SetClampedToScreen(true)
    drawer:Hide()
    U.combatSurface(drawer,0,0,0,0)
    stash=CreateFrame("Frame",nil,drawer)
    stash:Hide()
    list=CreateFrame("Frame",nil,drawer)
    list:SetPoint("TOPLEFT",drawer,"TOPLEFT",10,-10)
    list:SetSize(170,1)
    list.height=buildList()
    local menu=button("EvergreenCompass",91,50,.5,"Menu and equipped bags • Drag to move","SecureHandlerClickTemplate")
    movable(menu)
    menu:SetFrameRef("drawer",drawer)
    menu:SetAttribute("_onclick",[[
        local drawer=self:GetFrameRef("drawer")
        if drawer:IsShown() then drawer:Hide() else drawer:Show() end
    ]])
end

local function move(frame,parent,y)
    if not saved[frame] then
        local points={}
        for i=1,frame:GetNumPoints() do points[i]={frame:GetPoint(i)} end
        saved[frame]={parent=frame:GetParent(),points=points,level=frame:GetFrameLevel(),strata=frame:GetFrameStrata()}
    end
    frame:SetParent(parent)
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMRIGHT",drawer,"BOTTOMRIGHT",-10,y)
end

local function restore()
    if not bar then return end
    drawer:Hide()
    bar:Hide()
    for frame,state in pairs(saved) do
        frame:ClearAllPoints()
        frame:SetParent(state.parent)
        frame:SetFrameStrata(state.strata)
        frame:SetFrameLevel(state.level)
        for _,point in ipairs(state.points) do frame:SetPoint(unpack(point,1,5)) end
        saved[frame]=nil
    end
end

function U.applyBagMenu()
    if InCombatLockdown() then pending=true; return end
    pending=false
    if not U.look("compactBagMenu") or not MicroMenuContainer or not BagsBar
        or not ToggleAllBags or not C_Container or not C_Container.GetContainerNumFreeSlots then
        restore()
        return
    end
    -- The optional map drawer already provides both functions.
    local parent=MicroMenuContainer:GetParent()
    if parent~=UIParent and parent~=drawer and parent~=stash then return end
    if not bar then create() end
    local bagHeight=math.max(45,BagsBar:GetHeight())
    drawer:SetSize(math.max(190,BagsBar:GetWidth()+20),list.height+bagHeight+26)
    move(BagsBar,drawer,10)
    move(MicroMenuContainer,stash,10)
    refresh()
    bar:Show()
    placeDrawer()
end

-- Hide the "unspent talent points" reminder while the compact menu is on.
local function isTalentTip(info,region)
    local name=region and region.GetName and region:GetName()
    return U.look("compactBagMenu") and name and name:find("MicroButton")
        and info and type(info.text)=="string" and info.text:lower():find("talent")
end
if HelpTip and hooksecurefunc then
    hooksecurefunc(HelpTip,"Show",function(self,parent,info,region)
        if isTalentTip(info,region or parent) then self:Hide(parent,info.text) end
    end)
end
local function hideOldAlert()
    local alert=TalentMicroButtonAlert
    if alert and U.look("compactBagMenu") then alert:Hide() end
end

-- The game sometimes takes its frames back; put the compact menu back again.
local waited=0
driver:SetScript("OnUpdate",function(_,elapsed)
    waited=waited+elapsed
    if waited<1 then return end
    waited=0
    hideOldAlert()
    if moving or InCombatLockdown() or not U.look("compactBagMenu") then return end
    if not bar or not bar:IsShown() or BagsBar:GetParent()~=drawer or MicroMenuContainer:GetParent()~=stash then
        U.applyBagMenu()
    end
end)

driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("BAG_UPDATE_DELAYED")
driver:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_DISABLED" then
        stopMoving()
    elseif event=="BAG_UPDATE_DELAYED" then
        if bar and bar:IsShown() then refresh() end
    elseif event=="PLAYER_ENTERING_WORLD" or pending then
        C_Timer.After(0,U.applyBagMenu)
    end
end)


-- Let the combined bag window be dragged by its top bar.
local RIM=6 -- how far the bronze frame sits outside the game's bag window
local bagHandle
local function placeBags()
    local window,p=ContainerFrameCombinedBags,U.look("movableBags") and EvergreenDB.bagWindowPos
    if not window or not p then return end
    window:ClearAllPoints()
    window:SetPoint(p[1],UIParent,p[2],p[3],p[4])
end

local function setupBagWindow()
    local window=ContainerFrameCombinedBags
    if not window then return end
    if not U.look("movableBags") then
        if bagHandle and bagHandle:IsShown() then
            bagHandle:Hide()
            window:SetClampedToScreen(bagHandle.clamped)
            window:SetMovable(bagHandle.movable)
        end
        return
    end
    if bagHandle then
        bagHandle:Show()
        window:SetMovable(true)
        window:SetClampedToScreen(true)
        return
    end
    bagHandle=CreateFrame("Frame",nil,window)
    -- Leaves the bag's portrait menu and close button clickable.
    bagHandle:SetPoint("TOPLEFT",window,"TOPLEFT",60,RIM+11)
    bagHandle:SetPoint("TOPRIGHT",window,"TOPRIGHT",-30,RIM+11)
    bagHandle:SetHeight(41)
    bagHandle:SetFrameLevel(window:GetFrameLevel()+20)
    bagHandle:EnableMouse(true)
    bagHandle.movable=window:IsMovable()
    bagHandle.clamped=window:IsClampedToScreen()
    bagHandle:RegisterForDrag("LeftButton")
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    local dragging=false
    local function stop()
        if not dragging then return end
        dragging=false
        window:StopMovingOrSizing()
        window:SetUserPlaced(false)
        local point,_,relative,x,y=window:GetPoint()
        EvergreenDB.bagWindowPos={point,relative,x,y}
    end
    bagHandle:SetScript("OnDragStart",function()
        dragging=true
        window:StartMoving()
    end)
    bagHandle:SetScript("OnDragStop",stop)
    bagHandle:SetScript("OnHide",stop)
    -- The game re-docks bags whenever they open, so put ours back afterwards.
    if UpdateContainerFrameAnchors then
        hooksecurefunc("UpdateContainerFrameAnchors",function()
            if not dragging then placeBags() end
        end)
    end
    window:HookScript("OnShow",placeBags)
    placeBags()
end

-- Make the combined bag and reagent bag read as one stone window. The game's
-- own item slots stay where they belong, so using items still works.
local GAP=12
local looked=false
local background,gold
local faded={} -- the bag window's own artwork and how visible it was
local insets

local function refreshGold()
    if not gold or not GetMoney then return end
    local format=C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString or GetMoneyString
    local copper=GetMoney()
    gold:SetText(format and format(copper) or string.format("%dg %ds %dc",math.floor(copper/10000),math.floor(copper/100)%100,copper%100))
end

local function fade(region)
    if not region or not region.SetAlpha then return end
    if faded[region]==nil then faded[region]=region:GetAlpha() end
    region:SetAlpha(0)
end

local function hideChrome(window)
    fade(window.NineSlice)
    fade(window.Bg)
    fade(window.TopTileStreaks)
    fade(window.TitleContainer)
    if window.MoneyFrame then fade(window.MoneyFrame.Border) end
end

-- The reagent slots are our own buttons inside the combined window, built on
-- the game's bag slot template. A second window could slip behind the first.
local holder,hidden
local reagentSlots={}

local function reagentBag()
    return Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 5
end

local function updateSlot(slot)
    local bag,id=reagentBag(),slot:GetID()
    local info=C_Container.GetContainerItemInfo(bag,id)
    slot.hasItem=info~=nil
    slot.readable=info and info.isReadable
    SetItemButtonTexture(slot,info and info.iconFileID)
    SetItemButtonCount(slot,info and info.stackCount or 0)
    SetItemButtonDesaturated(slot,info and info.isLocked)
    SetItemButtonQuality(slot,info and info.quality,info and info.hyperlink)
    if slot.Cooldown and CooldownFrame_Set and C_Container.GetContainerItemCooldown then
        CooldownFrame_Set(slot.Cooldown,C_Container.GetContainerItemCooldown(bag,id))
    end
    if slot.NewItemTexture then slot.NewItemTexture:Hide() end
    if slot.BattlepayItemTexture then slot.BattlepayItemTexture:Hide() end
end

local function updateSlots()
    for _,slot in ipairs(reagentSlots) do
        if slot:IsShown() then updateSlot(slot) end
    end
end

local function makeSlots(window,count)
    if not holder then
        holder=CreateFrame("Frame",nil,window)
        holder:SetAllPoints(window)
        holder:SetID(reagentBag()) -- the slot template reads its bag from here
    end
    for i=#reagentSlots+1,count do
        local slot=CreateFrame("ItemButton","EvergreenReagentSlot"..i,holder,"ContainerFrameItemButtonTemplate")
        slot:SetID(i)
        reagentSlots[i]=slot
    end
    for i,slot in ipairs(reagentSlots) do slot:SetShown(i<=count) end
end

-- Keep the game's separate reagent window out of sight. Its frames are reused
-- for other bags, so give one back as soon as it is assigned elsewhere.
local function hideGameReagents(release)
    if not hidden then
        if release then return end
        hidden=CreateFrame("Frame")
        hidden:Hide()
    end
    for i=1,13 do
        local f=_G["ContainerFrame"..i]
        if f then
            local id=f.GetBagID and f:GetBagID() or f:GetID()
            if id==reagentBag() and not release then
                if f:GetParent()~=hidden then f.evergreenHome=U.stow(f,hidden) end
            elseif f:GetParent()==hidden then
                U.unstow(f,f.evergreenHome)
            end
        end
    end
end

-- Highest slot top and lowest slot bottom inside a bag window.
local function slotEdges(window)
    if not window.EnumerateValidItems then return end
    local top,bottom
    for _,slot in window:EnumerateValidItems() do
        local t,b=slot:GetTop(),slot:GetBottom()
        if t and (not top or t>top) then top=t end
        if b and (not bottom or b<bottom) then bottom=b end
    end
    return top,bottom
end

-- Left edge of each column of slots in the combined bag.
local function columns(window)
    local seen,lefts,size={},{}
    for _,slot in window:EnumerateValidItems() do
        local left=slot:GetLeft()
        if left and not seen[math.floor(left+.5)] then
            seen[math.floor(left+.5)]=true
            lefts[#lefts+1]=left
            size=slot:GetWidth()
        end
    end
    table.sort(lefts)
    return lefts,size
end

local function dockReagents()
    local window=ContainerFrameCombinedBags
    if not window or not U.look("compactBagMenu") then return end
    if not insets then insets={window:GetClampRectInsets()} end
    if not next(faded) then hideChrome(window) end
    if background then
        background:Show()
    else
        -- A separate frame on a lower layer, so the background can never be
        -- drawn over the reagent slots, even when a click raises the bag.
        background=CreateFrame("Frame",nil,window)
        background:SetFrameStrata("LOW")
        U.stone.window(background,"Bags")
        -- Our own gold line. The game lays out bag slots from its gold frame,
        -- so that frame must never be moved.
        gold=window:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        gold:Hide()
    end
    local money=window.MoneyFrame
    hideGameReagents()
    local count=window:IsShown() and C_Container.GetContainerNumSlots(reagentBag()) or 0
    local lefts,size,mainBottom
    if count>0 and window.EnumerateValidItems then
        lefts,size=columns(window)
        local _,bottom=slotEdges(window)
        mainBottom=bottom
    end
    background:ClearAllPoints()
    background:SetPoint("TOPLEFT",window,"TOPLEFT",-RIM,RIM)
    if not mainBottom or #lefts==0 or not window:GetBottom() or not window:GetLeft() then
        gold:Hide()
        if holder then makeSlots(window,0) end
        if money then money:SetAlpha(1) end
        background:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",RIM,-RIM)
        window:SetClampRectInsets(-RIM,RIM,RIM+11,-RIM)
        return
    end
    makeSlots(window,count)

    local top=mainBottom-window:GetBottom()-GAP -- first reagent row, from the window's bottom
    local pitch=lefts[2] and lefts[2]-lefts[1] or size+5
    for i=1,count do
        local slot=reagentSlots[i]
        local column,row=(i-1)%#lefts,math.floor((i-1)/#lefts)
        slot:ClearAllPoints()
        slot:SetPoint("TOPLEFT",window,"BOTTOMLEFT",lefts[column+1]-window:GetLeft(),top-row*pitch)
        updateSlot(slot)
    end

    local rows=math.max(1,math.ceil(count/#lefts))
    local extra=(rows-1)*pitch+size-top+30
    fade(money)
    gold:ClearAllPoints()
    gold:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-12,9-extra)
    refreshGold()
    gold:Show()
    background:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",RIM,-extra-RIM)
    window:SetClampRectInsets(-RIM,RIM,RIM+11,-extra-RIM)
end

-- Give the bag window back exactly as the game draws it.
local function undock()
    local window=ContainerFrameCombinedBags
    if not background or not next(faded) then return end
    background:Hide()
    gold:Hide()
    if holder then makeSlots(window,0) end
    for region,alpha in pairs(faded) do region:SetAlpha(alpha) end
    wipe(faded)
    if window.MoneyFrame then window.MoneyFrame:SetAlpha(1) end
    hideGameReagents(true)
    window:SetClampRectInsets(unpack(insets,1,4))
end

-- Bags lay out their slots a moment after opening.
local function dockSoon()
    dockReagents()
    C_Timer.After(0,dockReagents)
end

local function setupLook()
    if looked or not ContainerFrameCombinedBags then return end
    looked=true
    if UpdateContainerFrameAnchors then hooksecurefunc("UpdateContainerFrameAnchors",dockSoon) end
    ContainerFrameCombinedBags:HookScript("OnShow",dockSoon)
    dockReagents()
end

-- After an option changes. Open bags are closed, so that the game puts them back in
-- its own place the next time they open.
function U.applyBagWindow()
    local window=ContainerFrameCombinedBags
    if not window then return end
    setupBagWindow()
    if U.look("compactBagMenu") then dockReagents() else undock() end
    if window:IsShown() and CloseAllBags then CloseAllBags() end
end

local bagWindowEvents=CreateFrame("Frame")
bagWindowEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
bagWindowEvents:RegisterEvent("PLAYER_MONEY")
bagWindowEvents:RegisterEvent("BAG_UPDATE_DELAYED")
bagWindowEvents:RegisterEvent("ITEM_LOCK_CHANGED")
bagWindowEvents:RegisterEvent("BAG_UPDATE_COOLDOWN")
bagWindowEvents:SetScript("OnEvent",function(_,event)
    if not U.look("compactBagMenu") and event~="PLAYER_ENTERING_WORLD" then return end
    if event=="PLAYER_MONEY" then refreshGold(); return end
    if event=="ITEM_LOCK_CHANGED" or event=="BAG_UPDATE_COOLDOWN" then updateSlots(); return end
    if event=="BAG_UPDATE_DELAYED" then
        if looked then dockSoon() end
        return
    end
    C_Timer.After(0,function() setupBagWindow(); setupLook() end)
end)
