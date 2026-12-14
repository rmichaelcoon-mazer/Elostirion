local _, E = ...
local U = {}
E.Utility = U

local function place(owner,button,side,x,y)
    E.Ownership:Capture(button,owner)
    button:ClearAllPoints()
    button:SetPoint(side,UIParent,side,x,y)
end

function U:Arrange(owner)
    if EvergreenMenuDrawer and BagsBar and BagsBar:GetParent()==EvergreenMenuDrawer then return end
    if E.modules.MapPanel.root and not E.modules.MapPanel.failed then return end
    local room = (UIParent:GetWidth()-E.Layout:Get("Actions"):GetWidth())/2-24
    local y = room < 340 and 16+E.Layout:Get("Actions"):GetHeight()+5 or 4
    -- Their children are laid out by Blizzard whenever availability changes.
    if MicroMenuContainer then place(owner,MicroMenuContainer,"BOTTOMLEFT",10,y+4) end
    if BagsBar then place(owner,BagsBar,"BOTTOMRIGHT",-10,y+4) end
end

function U:Start(owner)
    self.owner=owner
    self.art={}
    local function mute(region)
        if not region then return end
        self.art[region]=region:GetAlpha()
        region:SetAlpha(0)
    end
    if MicroMenu then
        mute(MicroMenu.BackgroundArt)
        mute(MicroMenu.BorderArt)
    end
    if BagsBar then mute(BagsBar.BorderArt) end
    -- Edit Mode can apply its saved positions after PLAYER_LOGIN.
    local watcher=CreateFrame("Frame")
    self.watcher=watcher
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:SetScript("OnEvent",function()
        E:OutOfCombat("utility",function()
            if self.owner==owner then self:Arrange(owner) end
        end)
    end)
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
        if C_Reputation and C_Reputation.GetWatchedFactionData then
            local rep=CreateFrame("StatusBar",nil,E.Layout:Get("Actions"))
            self.rep=rep
            rep:SetPoint("TOPLEFT",xp,"BOTTOMLEFT",0,-2)
            rep:SetPoint("TOPRIGHT",xp,"BOTTOMRIGHT",0,-2)
            rep:SetHeight(3)
            rep:SetStatusBarTexture(E.Theme.status)
            rep:SetStatusBarColor(.38,.78,.63)
            local function reputation()
                local f=C_Reputation.GetWatchedFactionData()
                if not f or not f.currentStanding or not f.currentReactionThreshold
                    or not f.nextReactionThreshold or f.nextReactionThreshold<=f.currentReactionThreshold then
                    rep:Hide()
                    return
                end
                rep:SetMinMaxValues(f.currentReactionThreshold,f.nextReactionThreshold)
                rep:SetValue(f.currentStanding)
                rep:Show()
            end
            rep:RegisterEvent("UPDATE_FACTION")
            rep:RegisterEvent("PLAYER_ENTERING_WORLD")
            rep:SetScript("OnEvent",reputation)
            reputation()
        end
        -- The tracking manager owns reputation and other tracking bars too.
        -- Keep their events running and restore them in comparison mode.
        if StatusTrackingBarManager then
            E.Ownership:Suppress(StatusTrackingBarManager,owner)
        end
    end
    self:Arrange(owner)
end

function U:Stop()
    self.owner=nil
    if self.watcher then self.watcher:UnregisterAllEvents() end
    for region,alpha in pairs(self.art or {}) do region:SetAlpha(alpha) end
    if self.rep then self.rep:UnregisterAllEvents(); self.rep:Hide() end
    if self.xp then self.xp:UnregisterAllEvents(); self.xp:Hide() end
end
