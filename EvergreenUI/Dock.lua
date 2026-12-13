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
    for _,button in ipairs(self.native) do
        if button:IsShown() then
            self.changed[button] = true
            RegisterStateDriver(button,"visibility",special.." show; hide")
        end
    end
    -- Hide the row container as well when its buttons are created after login.
    if #actions.bars == 3 and MultiBarBottomRight and MultiBarBottomRight.IsShown then
        self.extra = MultiBarBottomRight
        self.extraShown = self.extra:IsShown()
        RegisterStateDriver(self.extra,"visibility",special.." show; hide")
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
    -- Suppress decorative end caps only, leaving XP, bags and menus usable.
    local art = MainMenuBarArtFrame
    local main = MainActionBar
    local function trim(texture)
        if texture and texture.GetNumPoints and texture.Hide then
            E.Ownership:Capture(texture,self)
            texture:Hide()
        end
    end
    trim(MainMenuBarLeftEndCap)
    trim(MainMenuBarRightEndCap)
    if art then
        trim(art.LeftEndCap)
        trim(art.RightEndCap)
    end
    if main then
        local caps = main.EndCaps
        if caps then
            trim(caps.LeftEndCap)
            trim(caps.RightEndCap)
        end
        trim(main.LeftEndCap)
        trim(main.RightEndCap)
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
    if self.extra then
        UnregisterStateDriver(self.extra,"visibility")
        self.extra:SetShown(self.extraShown)
        self.extra=nil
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
