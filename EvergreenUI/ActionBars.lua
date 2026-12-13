local _, E = ...
local A = { bars = {} }
local specs = {
    { binding = "ACTIONBUTTON", page = 1, paged = true },
    { binding = "MULTIACTIONBAR1BUTTON", page = 6 },
}
function A:Initialize()
    if not E.db.previewBars then return end
    local lab = LibStub and LibStub("LibActionButton-1.0", true)
    if not lab then print("Evergreen UI: action library unavailable; native bars retained."); return end
    E.Ownership:Claim("ActionBars", self)
    local region = E.Layout:Get("Actions")
    for row, spec in ipairs(specs) do
        local header = CreateFrame("Frame", "EvergreenUIActionBar"..row, region, "SecureHandlerStateTemplate")
        self.bars[row] = header
        header:Hide()
        header.buttons = {}
        header:SetAttribute("_onstate-page", [[ self:ChildUpdate("state", newstate) ]])
        for i=1,12 do
            local b = lab:CreateButton(i, "EvergreenUIAction"..row.."Button"..i, header, {keyBoundTarget=spec.binding..i})
            b:SetState(0,"action",(spec.page-1)*12+i)
            if spec.paged then
                for page=1,12 do b:SetState(page,"action",(page-1)*12+i) end
            end
            header.buttons[i] = b
        end
        if spec.paged then
            RegisterStateDriver(header,"page","[bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; [bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; 1")
        end
    end
    -- Native bars retain all bindings and special action modes during preview.
end
function A:Shutdown()
    for _, header in ipairs(self.bars) do
        header:Hide()
        UnregisterStateDriver(header,"page")
    end
end
function A:Layout()
    local size = E.Layout.buttonSize
    for row, header in ipairs(self.bars) do
        header:ClearAllPoints()
        header:SetPoint("BOTTOMLEFT", E.Layout:Get("Actions"), "BOTTOMLEFT",0,(row-1)*(size+3))
        header:SetSize(12*(size+3)-3,size)
        for i,b in ipairs(header.buttons) do
            b:ClearAllPoints()
            b:SetPoint("LEFT",header,"LEFT",(i-1)*(size+3),0)
            b:SetSize(size,size)
        end
        header:Show()
    end
end
E:Register("ActionBars", A)
