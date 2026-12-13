local _, E = ...
local A = { bars = {} }
local prefixes = {"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton"}
A.prefixes = prefixes
local specs = {
    { binding = "ACTIONBUTTON", page = 1, paged = true },
    { binding = "MULTIACTIONBAR1BUTTON", page = 6 },
}
-- Build the complete driver before lockdown. Special page IDs vary by client.
local function resolvePage(name)
    local fn = (C_ActionBar and C_ActionBar[name]) or _G[name]
    if type(fn) ~= "function" then return end
    local ok, page = pcall(fn)
    if ok and type(page) == "number" and page > 0 and page <= 32 and page == math.floor(page) then
        return page
    end
end

function A:Paging()
    local rules, pages, visibility = {}, {}, {}
    local function rule(condition, page)
        if page then pages[page] = true end
        rules[#rules+1] = condition.." "..(page or 1)
        visibility[#visibility+1] = condition..(page and " show" or " hide")
    end
    rule("[overridebar]",resolvePage("GetOverrideBarIndex"))
    local vehicle = resolvePage("GetVehicleBarIndex")
    rule("[vehicleui]",vehicle)
    rule("[possessbar]",vehicle)
    rule("[shapeshift]",resolvePage("GetTempShapeshiftBarIndex"))
    for page=2,6 do rule("[bar:"..page.."]",page) end
    local _, class = UnitClass("player")
    if class == "DRUID" then
        -- Prowl can retain the Cat bonus index while using its own action slots.
        rule("[bonusbar:1,stealth]",8)
    end
    for bonus=1,5 do rule("[bonusbar:"..bonus.."]",6+bonus) end
    for page=1,12 do pages[page] = true end
    return table.concat(rules,"; ").."; 1", pages, table.concat(visibility,"; ").."; show"
end

-- Compare the live, resolved slots without touching bindings or protected state.
local function readable(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == "number"
end
function A:Check()
    if self.failed or not self.container then return "Action preview inactive." end
    if not self.container:IsVisible() then return "Preview hidden. Native actions are active." end
    local matched, unknown, mismatched, first = 0, 0, 0
    for row, header in ipairs(self.bars) do
        for i, button in ipairs(header.buttons) do
            local native = _G[prefixes[row]..i]
            local expected = native and native.action
            local actual = button:GetAttribute("action")
            if not readable(expected) or not readable(actual) then
                unknown = unknown + 1
            elseif expected == actual then
                matched = matched + 1
            else
                mismatched = mismatched + 1
                first = first or (" Row %d button %d uses %d, native uses %d."):format(row,i,actual,expected)
            end
        end
    end
    return ("%d slots match, %d differ, %d unavailable."):format(matched,mismatched,unknown)..(first or "")
end

function A:Initialize()
    if not E.db.previewBars then return end
    local lab = LibStub and LibStub("LibActionButton-1.0", true)
    if not lab then print("Evergreen UI: action library unavailable; native bars retained."); return end
    E.Ownership:Claim("ActionBars", self)
    local region = E.Layout:Get("Actions")
    local driver, pages, visibility = self:Paging()
    self.container = CreateFrame("Frame","EvergreenUIActionGroup",region,"SecureHandlerStateTemplate")
    self.container:SetAllPoints()
    self.container:Hide()
    -- Only mirror the extra native row when it is enabled and complete.
    local extra = MultiBarBottomRight or MultiBarBottomRightButton1
    if extra and extra:IsVisible() and not E.db.compare then
        local complete = true
        for i=1,12 do
            local native = _G[prefixes[3]..i]
            if not native or not native.IsShown then complete = false end
        end
        if complete then specs[3] = {binding="MULTIACTIONBAR2BUTTON",page=5} end
    end
    for row, spec in ipairs(specs) do
        local header = CreateFrame("Frame", "EvergreenUIActionBar"..row, self.container, "SecureHandlerStateTemplate")
        self.bars[row] = header
        header:Hide()
        header.buttons = {}
        header:SetAttribute("_onstate-page", [[ self:ChildUpdate("state", newstate) ]])
        for i=1,12 do
            local b = lab:CreateButton(i, "EvergreenUIAction"..row.."Button"..i, header, {showGrid=true,keyBoundTarget=spec.binding..i})
            b:SetState(0,"action",(spec.page-1)*12+i)
            if spec.paged then
                for page in pairs(pages) do b:SetState(page,"action",(page-1)*12+i) end
            end
            header.buttons[i] = b
        end
        if spec.paged then
            RegisterStateDriver(header,"page",driver)
        end
    end
    self.previewVisibility = visibility
    RegisterStateDriver(self.container,"visibility",visibility)

end
function A:Shutdown()
    if E.modules.Dock then E.modules.Dock:Shutdown() end
    if self.container then
        self.container:Hide()
        UnregisterStateDriver(self.container,"visibility")
    end
    for _, header in ipairs(self.bars) do
        header:Hide()
        if header == self.bars[1] then UnregisterStateDriver(header,"page") end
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
