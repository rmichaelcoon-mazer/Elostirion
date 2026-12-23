-- Style the native dock without replacing its message history or handlers.
local U=EvergreenKit
local driver=CreateFrame("Frame")
local saved,surfaces={},{}
local sized,queued,pending,hooked
local edges={"Background","TopLeftTexture","TopRightTexture","BottomLeftTexture",
    "BottomRightTexture","LeftTexture","RightTexture","TopTexture","BottomTexture"}

local tabs={}
local function selectTab(tab,selected)
    local skin=tabs[tab]
    if not skin or not skin.original then return end
    U.type(skin.text,14)
    -- Gold text marks the open tab. The line is only for tabs with their own colour.
    skin.rule:SetShown(selected and tab.selectedColorTable~=nil)
    if not tab.selectedColorTable then
        if selected then skin.text:SetTextColor(unpack(U.stone.colors.gold))
        else skin.text:SetTextColor(unpack(U.stone.colors.muted)) end
    end
end

local function styleTab(frame,state)
    local tab=_G[frame:GetName().."Tab"]
    if not tab or not tab.Text then return end
    local skin=tabs[tab]
    if not skin then
        skin={text=tab.Text,back=U.combatSurface(tab,1,-3,-1,2,.94)}
        tabs[tab]=skin
        local rule=tab:CreateTexture(nil,"ARTWORK")
        rule:SetColorTexture(unpack(U.stone.colors.gold))
        rule:SetHeight(2)
        rule:SetPoint("BOTTOMLEFT",8,3)
        rule:SetPoint("BOTTOMRIGHT",-8,3)
        skin.rule=rule
    end
    state.tab=tab
    if not skin.original then
        skin.original={height=skin.text:GetHeight(),point={skin.text:GetPoint(1)},font={skin.text:GetFont()},color={skin.text:GetTextColor()},alpha={}}
        for _,side in ipairs({"Left","Middle","Right"}) do
            for _,prefix in ipairs({"","Active","Highlight"}) do
                local art=tab[prefix..side]
                if art then
                    skin.original.alpha[art]=art:GetAlpha()
                    art:SetAlpha(prefix=="Highlight" and .28 or 0)
                end
            end
        end
    end
    skin.back(true)
    skin.text:SetHeight(18)
    skin.text:ClearAllPoints()
    skin.text:SetPoint("CENTER",tab,"CENTER",0,0)
    selectTab(tab,GENERAL_CHAT_DOCK.selected==frame)
end

local function restoreTab(tab)
    local skin=tabs[tab]
    if not skin or not skin.original then return end
    local old=skin.original
    skin.original=nil
    skin.back(false)
    skin.rule:Hide()
    skin.text:SetHeight(old.height)
    skin.text:ClearAllPoints()
    skin.text:SetPoint(unpack(old.point,1,5))
    skin.text:SetFont(unpack(old.font))
    skin.text:SetTextColor(unpack(old.color))
    for art,alpha in pairs(old.alpha) do art:SetAlpha(alpha) end
end

local function style(frame)
    local face,size,flags=frame:GetFont()
    if not face then return end
    local state=saved[frame]
    if not state then
        state={font={face,size,flags},color={frame:GetShadowColor()},
            offset={frame:GetShadowOffset()},spacing=frame:GetSpacing(),textures={}}
        saved[frame]=state
        for _,suffix in ipairs(edges) do
            local region=_G[frame:GetName()..suffix]
            if region then state.textures[region]=region:IsShown() end
        end
    end
    for region in pairs(state.textures) do region:Hide() end
    if not surfaces[frame] then
        surfaces[frame]=U.combatSurface(frame,-8,6,19,-7,.84)
    end
    surfaces[frame](true)
    styleTab(frame,state)
    if face~=U.face or size~=15 then
        frame:SetFont(U.face,15,"")
        local loaded,height=frame:GetFont()
        if not loaded or height~=15 then frame:SetFont(state.font[1],15,state.font[3]) end
    end
    frame:SetShadowColor(0,0,0,.95)
    frame:SetShadowOffset(1,-1)
    frame:SetSpacing(1)
end

local function restore(frame,state)
    restoreTab(state.tab)
    surfaces[frame](false)
    for region,shown in pairs(state.textures) do region:SetShown(shown) end
    frame:SetFont(unpack(state.font))
    frame:SetShadowColor(unpack(state.color))
    frame:SetShadowOffset(unpack(state.offset))
    frame:SetSpacing(state.spacing)
    saved[frame]=nil
end

local function schedule()
    if queued or not U.look("readableChat") then return end
    queued=true
    C_Timer.After(0,function()
        queued=false
        U.applyChat()
    end)
end

function U.applyChat()
    if InCombatLockdown() then pending=true; return end
    pending=false
    local dock=GENERAL_CHAT_DOCK
    local primary=U.look("readableChat") and dock and dock.primary
    local wanted={}
    if primary then
        wanted[primary]=true
        for _,frame in pairs(FCFDock_GetChatFrames(dock)) do wanted[frame]=true end
    end
    for frame,state in pairs(saved) do
        if not wanted[frame] then restore(frame,state) end
    end
    if sized and sized.frame~=primary then
        sized.frame:SetSize(sized.width,sized.height)
        sized=nil
    end
    if not primary then
        if hooked and FCF_DockUpdate then FCF_DockUpdate() end
        return
    end
    if not hooked then
        for _,name in ipairs({"FCFDock_AddChatFrame","FCFDock_RemoveChatFrame","FCF_RestorePositionAndDimensions"}) do
            if _G[name] then hooksecurefunc(name,schedule) end
        end
        if FCFTab_UpdateColors then hooksecurefunc("FCFTab_UpdateColors",selectTab) end
        hooked=true
    end
    for frame in pairs(wanted) do style(frame) end
    if not saved[primary] then return end
    if not sized then
        sized={frame=primary,width=primary:GetWidth(),height=primary:GetHeight()}
    end
    local line=primary.CalculateLineSpacing and primary:CalculateLineSpacing()
    if not line or line<=0 then line=17 end
    local height=math.ceil(14*(line+1))
    local width=math.max(sized.width,math.min(440,UIParent:GetWidth()*.35))
    primary:SetSize(width,height)
    if FCF_DockUpdate then FCF_DockUpdate() end
end

driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("UI_SCALE_CHANGED")
driver:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_ENABLED" then
        if pending then U.applyChat() end
    else
        schedule()
    end
end)
