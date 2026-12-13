local _, E = ...
local U = {}
E.Utility = U

local function place(owner,button,side,x,y)
    E.Ownership:Capture(button,owner)
    button:ClearAllPoints()
    button:SetPoint(side,UIParent,side,x,y)
end

function U:Arrange(owner)
    local room = (UIParent:GetWidth()-E.Layout:Get("Actions"):GetWidth())/2-24
    local y = room < 340 and 16+E.Layout:Get("Actions"):GetHeight()+5 or 4
    local x=10
    local menu = MICRO_BUTTONS or {"CharacterMicroButton","SpellbookMicroButton",
        "TalentMicroButton","AchievementMicroButton","QuestLogMicroButton",
        "GuildMicroButton","LFDMicroButton","CollectionsMicroButton",
        "MainMenuMicroButton","HelpMicroButton"}
    for _,key in ipairs(menu) do
        local b = key
        if type(key)=="string" then b=_G[key] end
        if b and b:IsShown() then
            place(owner,b,"BOTTOMLEFT",x,y)
            x=x+b:GetWidth()+1
        end
    end
    x=-10
    for _,key in ipairs({"MainMenuBarBackpackButton","CharacterBag0Slot",
        "CharacterBag1Slot","CharacterBag2Slot","CharacterBag3Slot","KeyRingButton"}) do
        local b = _G[key]
        if b and b:IsShown() then
            place(owner,b,"BOTTOMRIGHT",x,y)
            x=x-b:GetWidth()-2
        end
    end
end

function U:Start(owner)
    -- Remove only artwork. Native buttons keep their scripts and key bindings.
    local function hide(t)
        if t and t.Hide and t.GetNumPoints then
            E.Ownership:Capture(t,owner)
            t:Hide()
        end
    end
    local function artwork(frame)
        if not frame or not frame.GetRegions then return end
        for _,r in ipairs({frame:GetRegions()}) do
            if r:IsObjectType("Texture") then hide(r) end
        end
    end
    for _,name in ipairs({"MainMenuBar","MainMenuBarArtFrame","MainMenuBarArtFrameBackground",
        "MainMenuBarBothEndCaps","MainMenuBarEndCaps","MainActionBar","MainMenuBarArtFrameOverlay"}) do
        local frame = _G[name]
        artwork(frame)
        if frame then
            artwork(frame.EndCaps)
            artwork(frame.Background)
            hide(frame.LeftEndCap)
            hide(frame.RightEndCap)
        end
    end
    for i=0,3 do hide(_G["MainMenuBarTexture"..i]) end
    hide(MainMenuBarMaxLevelBar)
    if UnitXP and UnitXPMax then
        local xp = CreateFrame("StatusBar",nil,E.Layout:Get("Actions"))
        self.xp=xp
        xp:SetPoint("TOPLEFT",E.Layout:Get("Actions"),"BOTTOMLEFT",0,-4)
        xp:SetPoint("TOPRIGHT",E.Layout:Get("Actions"),"BOTTOMRIGHT",0,-4)
        xp:SetHeight(5)
        xp:SetStatusBarTexture(E.Theme.status)
        xp:SetStatusBarColor(.54,.42,.83)
        local bg=xp:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.08,.07,.12,.95)
        local function update()
            local max=UnitXPMax("player")
            xp:SetShown(max>0)
            if max>0 then
                xp:SetMinMaxValues(0,max)
                xp:SetValue(UnitXP("player"))
            end
        end
        xp:RegisterEvent("PLAYER_XP_UPDATE")
        xp:RegisterEvent("PLAYER_ENTERING_WORLD")
        xp:RegisterEvent("PLAYER_LEVEL_UP")
        xp:SetScript("OnEvent",update)
        update()
        hide(MainMenuExpBar)
        hide(MainMenuBarExpBar)
    end
    self:Arrange(owner)
end

function U:Stop()
    if self.xp then self.xp:UnregisterAllEvents(); self.xp:Hide() end
end
