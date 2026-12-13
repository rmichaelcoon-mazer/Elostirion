local _, E = ...
local F = {buttons={}}

local function tooltip(button)
    GameTooltip:SetOwner(button,"ANCHOR_TOP")
    GameTooltip:SetShapeshift(button.index)
    GameTooltip:Show()
end

local function createButton(parent,i)
    local b = CreateFrame("CheckButton","EvergreenUIForm"..i,parent,"SecureActionButtonTemplate")
    b.index = i
    b:RegisterForClicks("AnyDown","AnyUp")
    b:SetAttribute("type","spell")
    b.icon = b:CreateTexture(nil,"ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(.06,.94,.06,.94)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    b.cooldown = CreateFrame("Cooldown",nil,b,"CooldownFrameTemplate")
    b.cooldown:SetAllPoints()
    if b.cooldown.SetHideCountdownNumbers then b.cooldown:SetHideCountdownNumbers(true) end
    -- A separate underline keeps the active form legible without relying on hue.
    b.mark = b:CreateTexture(nil,"OVERLAY")
    b.mark:SetColorTexture(1,.87,.55,1)
    b.mark:SetHeight(3)
    b.mark:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-1)
    b.mark:SetPoint("TOPRIGHT",b,"BOTTOMRIGHT",0,-1)
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end

function F:Refresh()
    for i,b in ipairs(self.buttons) do
        if b:IsShown() then
            local icon, active, usable, id = GetShapeshiftFormInfo(i)
            -- Never paint a different spell over a locked binding.
            if id == b.spellID then
                b.icon:SetTexture(icon)
                b.icon:SetDesaturated(not usable)
                b.mark:SetShown(active and true or false)
                if GetShapeshiftFormCooldown then
                    local start,duration = GetShapeshiftFormCooldown(i)
                    b.cooldown:SetCooldown(start or 0,duration or 0)
                end
            end
        end
    end
end

function F:Layout()
    if not self.root or self.failed then return end
    local n = GetNumShapeshiftForms()
    local size = math.min(36,E.Layout.buttonSize)
    local count = 0
    for i=1,math.max(n,#self.buttons) do
        local b = self.buttons[i] or createButton(self.root,i)
        self.buttons[i] = b
        local id
        if i <= n then id = select(4,GetShapeshiftFormInfo(i)) end
        b.spellID = id
        b:SetAttribute("spell",id)
        if id then
            b:SetSize(size,size)
            b:ClearAllPoints()
            b:SetPoint("LEFT",self.root,"LEFT",count*(size+5),0)
            b:Show()
            count = count + 1
        else
            b:Hide()
        end
    end
    self.root:SetSize(math.max(1,count*(size+5)-5),size)
    E.Layout:PlaceUnits()
    self:Refresh()
end

function F:Initialize()
    local actions = E.modules.ActionBars
    if actions.failed or not actions.container or not GetNumShapeshiftForms or not GetShapeshiftFormInfo then return end
    self.root = CreateFrame("Frame",nil,actions.container)
    self.root:SetPoint("BOTTOM",actions.container,"TOP",0,9)
    for _,event in ipairs({"UPDATE_SHAPESHIFT_FORMS","UPDATE_SHAPESHIFT_FORM","UPDATE_SHAPESHIFT_USABLE","UPDATE_SHAPESHIFT_COOLDOWN","PLAYER_ENTERING_WORLD"}) do
        self.root:RegisterEvent(event)
    end
    self.root:SetScript("OnEvent",function(_,event)
        if event=="UPDATE_SHAPESHIFT_FORMS" or event=="PLAYER_ENTERING_WORLD" then
            E:OutOfCombat("forms",function() self:Layout() end)
        else
            self:Refresh()
        end
    end)
end

function F:Shutdown()
    if self.root then
        self.root:UnregisterAllEvents()
        self.root:Hide()
    end
end
E:Register("Forms",F)
