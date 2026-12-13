local combat=false
local methods={}
local created={}
function CreateFrame(_,name,parent)
 local f=setmetatable({parent=parent},{__index=methods})
 if name then _G[name]=f end
 table.insert(created,f)
 return f
end
for k in ("SetSize SetMovable SetClampedToScreen SetAttribute RegisterForClicks RegisterForDrag SetHeight SetStatusBarTexture SetAllPoints SetColorTexture SetStatusBarColor SetText SetTextColor SetJustifyH SetWordWrap RegisterUnitEvent RegisterEvent SetMinMaxValues SetValue"):gmatch("%S+") do methods[k]=function() end end
function methods:SetScript(k,v) self[k]=v end
function methods:SetPoint(...) self.anchor={...} end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:GetHeight() return 1080 end
function methods:GetWidth() return 1920 end
function methods:GetCenter() return 780,330 end
function methods:StartMoving() self.drag=true end
function methods:StopMovingOrSizing() self.drag=false end
function methods:Show() self.visible=true end
function methods:Hide() self.visible=false end
function methods:SetShown(v) self.visible=v end
function methods:IsShown() return self.visible end
function methods:CreateFontString() return CreateFrame() end
methods.CreateTexture=methods.CreateFontString
function InCombatLockdown() return combat end
UnitAffectingCombat=InCombatLockdown
function UnitName() return "Aiwendil" end
function UnitHealth() return 50 end
UnitHealthMax,UnitPower,UnitPowerMax,UnitPowerType=UnitHealth,UnitHealth,UnitHealth,UnitHealth
UIParent=CreateFrame()
PlayerFrame=CreateFrame(nil,nil,UIParent)
TargetFrame=CreateFrame(nil,nil,UIParent)
EvergreenUI={combatText=function() end,combatSurface=function() end}
EvergreenDB={}
local function login()
 local n=#created
 dofile("PersonalFrames.lua")
 created[n+1]:OnEvent("PLAYER_ENTERING_WORLD")
 return created[n+1]
end
local driver=login()
for pass=1,2 do
 local dock=CreateFrame()
 if pass==2 then
  EvergreenUIPlayer=CreateFrame(nil,nil,dock)
  EvergreenUITarget=CreateFrame(nil,nil,dock)
 end
 for _,flags in ipairs({{false,false},{true,false},{true,true},{false,true},{false,false}}) do
  EvergreenDB.hideTargetFrame,EvergreenDB.replacePlayerFrame=unpack(flags)
  EvergreenUI.applyPersonalFrames()
  assert((TargetFrame.parent~=UIParent)==flags[1])
  assert((PlayerFrame.parent~=UIParent)==flags[2])
  if pass==2 then
   assert((EvergreenUITarget.parent~=dock)==flags[1])
   assert((EvergreenUIPlayer.parent~=dock)==flags[2])
  end
 end
end
EvergreenDB.replacePlayerFrame=true
EvergreenUI.applyPersonalFrames()
local f=EvergreenPersonalPlayer
f:OnDragStart()
assert(f.drag)
f:OnDragStop()
assert(EvergreenDB.personalPosition[1]==-180 and EvergreenDB.personalPosition[2]==-210)
combat=true
f:OnDragStart()
assert(not f.drag)
EvergreenDB.replacePlayerFrame=false
EvergreenUI.applyPersonalFrames()
assert(f.visible)
combat=false
driver:OnEvent("PLAYER_REGEN_ENABLED")
assert(not f.visible and PlayerFrame.parent==UIParent)
EvergreenDB.replacePlayerFrame=true
login()
assert(EvergreenPersonalPlayer.anchor[4]==-180 and EvergreenPersonalPlayer.anchor[5]==-210)
print("Personal frame checks passed")
