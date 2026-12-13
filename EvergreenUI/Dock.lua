local _, E = ...
local D = {}
local special = "[vehicleui][overridebar][possessbar][shapeshift][petbattle]"
local actions = E.modules.ActionBars

-- Keep native buttons alive for Blizzard bindings. Only their presentation
-- changes. Never hide a common parent that also owns bags or the micro menu.
function D:Initialize()
    if not E.db.previewBars or E.db.compare or not actions.container or actions.failed then return end
    self.native = {}
    for row=1,#actions.bars do
        for i=1,12 do
            local button = actions:Native(row,i)
            if button and button.IsShown then
                self.native[#self.native+1] = button
            elseif row < 3 then
                print("Evergreen UI: native row unavailable. Keeping comparison layout.")
                return
            end
        end
    end
    self.pending = true
end

function D:Layout()
    if E.Layout.docked and self.changed then E.Utility:Arrange(self); return end
    if not self.pending or actions.failed then return end
    self.pending = nil
    local units = E.modules.UnitFrames
    if units.failed or not units.frames.player then return end
    self.changed = {}
    -- Native special pages take precedence even on clients exposing page IDs.
    UnregisterStateDriver(actions.container,"visibility")
    RegisterStateDriver(actions.container,"visibility",special.." hide; show")
    -- Let Blizzard update its own buttons, backgrounds and end caps under
    -- one secure visibility parent. Do not change native event registrations.
    self.gate = CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
    self.gate:SetAllPoints(UIParent)
    self.gate:Hide()
    RegisterStateDriver(self.gate,"visibility",special.." show; hide")
    self.parents = {}
    local function wrap(frame)
        if not frame or frame:GetParent() ~= UIParent then return end
        self.parents[frame] = UIParent
        frame:SetParent(self.gate)
    end
    wrap(MainActionBar)
    wrap(MultiBarBottomLeft)
    if #actions.bars == 3 then wrap(MultiBarBottomRight) end
    for _,button in ipairs(self.native) do
        local ancestor = button:GetParent()
        while ancestor and ancestor ~= UIParent and ancestor ~= self.gate do
            ancestor=ancestor:GetParent()
        end
        if ancestor ~= self.gate and button:IsShown() then
            self.changed[button] = true
            RegisterStateDriver(button,"visibility",special.." show; hide")
        end
    end
    -- Replace the native form strip only when every learned form has a button.
    local forms = E.modules.Forms
    if forms.root and not forms.failed then
        local count = GetNumShapeshiftForms()
        local complete = count > 0
        for i=1,count do
            if not forms.buttons[i] or not forms.buttons[i].spellID then complete=false end
        end
        if complete then
            local function hideForm(frame)
                if frame and frame:IsShown() then
                    self.changed[frame] = true
                    RegisterStateDriver(frame,"visibility",special.." show; hide")
                end
            end
            local strip = StanceBar or StanceBarFrame or ShapeshiftBarFrame
            if strip then
                hideForm(strip)
            else
                for i=1,count do hideForm(_G["StanceButton"..i] or _G["ShapeshiftButton"..i]) end
            end
        end
    end
    -- TargetFrame can be hidden at login and shown again by native unit events.
    -- Keep it under a hidden parent even when Blizzard calls Show().
    if TargetFrame and units.frames.target then
        E.Ownership:Suppress(TargetFrame,self)
        if ComboFrame and ComboFrame:GetParent() ~= TargetFrame then
            E.Ownership:Suppress(ComboFrame,self)
        end
    end
    if PlayerFrame and PlayerFrame.IsShown and PlayerFrame:IsShown() then
        self.changed[PlayerFrame] = true
        RegisterStateDriver(PlayerFrame,"visibility",special.." show; hide")
        self.player = units.frames.player
        UnregisterUnitWatch(self.player)
        RegisterStateDriver(self.player,"visibility",special.." hide; show")
    end
    E.Layout.docked = true
    E.Layout:Layout()
    actions:Layout()
    E.Utility:Start(self)
end

function D:Shutdown()
    self.pending = nil
    if not self.changed then return end
    for frame in pairs(self.changed) do
        UnregisterStateDriver(frame,"visibility")
        frame:Show()
    end
    self.changed = nil
    if self.gate then
        UnregisterStateDriver(self.gate,"visibility")
        for frame,parent in pairs(self.parents or {}) do frame:SetParent(parent) end
        self.gate:Hide()
        self.gate=nil
    end
    if self.player then
        UnregisterStateDriver(self.player,"visibility")
        RegisterUnitWatch(self.player)
    end
    if not actions.failed then
        UnregisterStateDriver(actions.container,"visibility")
        RegisterStateDriver(actions.container,"visibility",actions.previewVisibility)
    end
    E.Utility:Stop()
    E.Ownership:Restore(self)
    E.Layout.docked = false
    E.Layout:Layout()
end

E:Register("Dock",D)
