-- Lua 5.1 smoke tests. Mock the client and LAB boundary, not secure execution.
local combat, events, buttons = true, nil, {}
local methods = {}
local function noop() end
for name in ("SetAllPoints RegisterEvent RegisterUnitEvent SetHeight SetStatusBarTexture SetStatusBarColor SetMinMaxValues SetValue SetText SetJustifyH SetWordWrap RegisterForClicks SetFont SetFontObject SetTextColor SetBackdrop SetBackdropColor SetBackdropBorderColor UnregisterAllEvents"):gmatch("%S+") do
    methods[name] = noop
end
function CreateFrame(_,name,parent)
    local f = setmetatable({parent=parent,points={},width=144,height=144},{__index=methods})
    events = events or f
    return f
end
function methods:CreateFontString() return CreateFrame() end
function methods:SetScript(k,v) self[k]=v end
function methods:SetAttribute(k,v) self[k]=v end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:ClearAllPoints() self.points={} end
function methods:SetPoint(...) table.insert(self.points,{...}) end
function methods:GetNumPoints() return #self.points end
function methods:GetPoint(i) return unpack(self.points[i]) end
function methods:GetMaskTexture() return self.mask end
function methods:SetMaskTexture(m) self.mask=m end
function methods:Show() self.hidden=false end
function methods:Hide() self.hidden=true end
function methods:IsShown() return not self.hidden end
function methods:SetState(n,kind,id) assert(kind=="action"); self[n]=id end
function LibStub()
    return {CreateButton=function(_,i,name,parent,config)
        local b=CreateFrame(nil,name,parent)
        buttons[config.keyBoundTarget]=b
        return b
    end}
end
function InCombatLockdown() return combat end
function UnitExists() return true end
function UnitName(u) return u end
function UnitHealth() return 100 end
UnitPower,UnitPowerMax,UnitPowerType,UnitHealthMax=UnitHealth,UnitHealth,UnitHealth,UnitHealth
RegisterUnitWatch,UnregisterUnitWatch,RegisterStateDriver,UnregisterStateDriver=noop,noop,noop,noop
SlashCmdList={}
EvergreenUILayoutDB={enabled=true,previewBars=true}
local E={}
for file in io.lines("EvergreenUI/EvergreenUI.toc") do
    if file:match("^[%w]+%.lua$") then assert(loadfile("EvergreenUI/"..file))("EvergreenUI",E) end
end
UIParent=CreateFrame()
UIParent:SetSize(1920,1080)
Minimap=CreateFrame(nil,nil,UIParent)
Minimap:SetMaskTexture("original")
Minimap:SetPoint("TOP",UIParent,"TOP",1,2)
MinimapBorder=CreateFrame(nil,nil,Minimap)
function GetMinimapZoneText() error("injected minimap failure") end
events:OnEvent("PLAYER_LOGIN")
assert(not E.ready and not next(buttons))
combat=false
events:OnEvent("PLAYER_REGEN_ENABLED")
assert(E.ready and E.modules.Minimap.failed and not E.Ownership.claims.Minimap)
assert(Minimap.parent==UIParent and Minimap.mask=="original" and Minimap:IsShown())
assert(Minimap:GetPoint(1)=="TOP" and MinimapBorder:IsShown())
for i=1,12 do
    local b=buttons["ACTIONBUTTON"..i]
    assert(b[0]==i and b.parent:IsShown())
    for page=1,12 do assert(b[page]==12*(page-1)+i) end
    assert(buttons["MULTIACTIONBAR1BUTTON"..i][0]==60+i)
end
assert(not E.modules.UnitFrames.failed and E.modules.UnitFrames.frames.target.unit=="target")
combat=true
UIParent:SetSize(960,720)
events:OnEvent("UI_SCALE_CHANGED")
assert(E.Layout.buttonSize==42)
combat=false
events:OnEvent("PLAYER_REGEN_ENABLED")
assert(E.Layout.buttonSize==35 and buttons.ACTIONBUTTON1.width==35)
print("UI smoke checks passed")
