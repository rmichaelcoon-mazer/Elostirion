-- Style the native dock without replacing its message history or handlers.
local U=EvergreenUI
local driver=CreateFrame("Frame")
local saved,surfaces={},{}
local sized,queued,pending,hooked
local edges={"Background","TopLeftTexture","TopRightTexture","BottomLeftTexture",
    "BottomRightTexture","LeftTexture","RightTexture","TopTexture","BottomTexture"}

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
    if size~=15 then frame:SetFont(face,15,flags) end
    frame:SetShadowColor(0,0,0,.95)
    frame:SetShadowOffset(1,-1)
    frame:SetSpacing(1)
end

local function restore(frame,state)
    surfaces[frame](false)
    for region,shown in pairs(state.textures) do region:SetShown(shown) end
    frame:SetFont(unpack(state.font))
    frame:SetShadowColor(unpack(state.color))
    frame:SetShadowOffset(unpack(state.offset))
    frame:SetSpacing(state.spacing)
    saved[frame]=nil
end

local function schedule()
    if queued or not EvergreenDB or not EvergreenDB.readableChat then return end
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
    local primary=EvergreenDB and EvergreenDB.readableChat and dock and dock.primary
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
    if not primary then return end
    if not hooked then
        for _,name in ipairs({"FCFDock_AddChatFrame","FCFDock_RemoveChatFrame","FCF_RestorePositionAndDimensions"}) do
            if _G[name] then hooksecurefunc(name,schedule) end
        end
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
