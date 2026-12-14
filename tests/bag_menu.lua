unpack=unpack or table.unpack
local function noop() end
local methods={}
for k in ("SetSize SetFrameStrata SetFrameLevel SetTexture SetTexCoord SetHighlightTexture RegisterForClicks RegisterEvent"):gmatch("%S+") do methods[k]=noop end
local driver
function CreateFrame(_,name,parent)
 local f=setmetatable({parent=parent},{__index=methods})
 if name then _G[name]=f end
 return f
end
function methods:CreateTexture() return CreateFrame() end
function methods:CreateFontString() self.label=CreateFrame(); return self.label end
function methods:SetScript(key,value) self[key]=value; if key=="OnEvent" then driver=self end end
function methods:SetText(value) self.text=value end
function methods:SetFrameRef(_,f) self.ref=f end
function methods:GetFrameRef() return self.ref end
function methods:SetAttribute(_,s) self.toggle=assert((loadstring or load)("return function(self) "..s.." end"))() end
function methods:SetPoint(...) self.anchor={...} end
function methods:GetPoint() return unpack(self.anchor) end
function methods:GetNumPoints() return 1 end
function methods:ClearAllPoints() self.anchor=nil end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:GetFrameLevel() return 51 end
function methods:GetFrameStrata() return "MEDIUM" end
function methods:GetHeight() return 45 end
function methods:GetWidth() return 300 end
function methods:Hide() self.visible=false end
function methods:Show() self.visible=true end
function methods:IsShown() return self.visible end
UIParent=CreateFrame()
MicroMenuContainer=CreateFrame(nil,nil,UIParent)
BagsBar=CreateFrame(nil,nil,UIParent)
BagsBar:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",0,5)
MicroMenuContainer:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",0,6)
local combat=false
local open=false
local free=3
function InCombatLockdown() return combat end
function ToggleAllBags() open=not open end
C_Timer={After=function(_,fn) fn() end}
C_Container={GetContainerNumFreeSlots=function() return free end}
EvergreenUI={combatSurface=noop,combatText=noop}
EvergreenDB={}
dofile("BagMenu.lua")
local apply=EvergreenUI.applyBagMenu
apply()
assert(not EvergreenBagMenu)
EvergreenDB.compactBagMenu=true
MicroMenuContainer.parent=CreateFrame()
apply()
assert(not EvergreenBagMenu)
MicroMenuContainer.parent=UIParent
apply()
assert(EvergreenSatchel.label.text==15 and not EvergreenMenuDrawer.visible)
EvergreenSatchel:OnClick()
assert(open)
EvergreenSatchel:OnClick()
assert(not open)
free=2
driver:OnEvent("BAG_UPDATE_DELAYED")
assert(EvergreenSatchel.label.text==10)
combat=true
EvergreenCompass:toggle()
assert(EvergreenMenuDrawer.visible and BagsBar.parent==EvergreenMenuDrawer and MicroMenuContainer.parent==EvergreenMenuDrawer)
EvergreenDB.compactBagMenu=false
apply()
assert(EvergreenBagMenu.visible)
combat=false
driver:OnEvent("PLAYER_REGEN_ENABLED")
assert(not EvergreenMenuDrawer.visible and not EvergreenBagMenu.visible)
assert(BagsBar.parent==UIParent and BagsBar.anchor[5]==5 and MicroMenuContainer.anchor[5]==6)
print("Bag menu checks passed")
