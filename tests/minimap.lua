unpack=unpack or table.unpack
local methods={}
local driver,hook,combat,rotating
function CreateFrame(_,_,parent)
    return setmetatable({parent=parent,alpha=1,visible=true,height=12},{__index=methods})
end
function methods:GetParent() return self.parent end
function methods:GetAlpha() return self.alpha end
function methods:SetAlpha(a) self.alpha=a end
function methods:GetHeight() return self.height end
function methods:SetHeight(h) self.height=h end
function methods:GetFont() return "default",12,"" end
function methods:SetFont(name) self.font=name end
function methods:SetMaskTexture(mask) self.mask=mask end
function methods:GetMaskTexture() return self.mask end
function methods:Show() self.visible=true end
function methods:Hide() self.visible=false end
function methods:CreateTexture() return CreateFrame() end
function methods:SetScript(_,fn) driver=fn end
local function noop() end
for key in ("RegisterEvent SetAllPoints SetWidth SetColorTexture SetPoint EnableMouse"):gmatch("%S+") do methods[key]=noop end
function InCombatLockdown() return combat end
function hooksecurefunc(_,_,fn) hook=fn end
CVarCallbackRegistry={GetCVarValueBool=function() return rotating end}
MinimapCluster={MinimapContainer=CreateFrame(),ZoneTextButton={StateTexture=CreateFrame()},UpdateMinimapConfig=noop}
Minimap=CreateFrame(nil,nil,MinimapCluster.MinimapContainer)
Minimap.mask="circle"
MinimapZoneText=CreateFrame()
MinimapCompassTexture=CreateFrame()
MinimapCompassTexture.alpha=.8
EvergreenUI={type=function(label) label:SetFont("bold") end,combatSurface=function() return noop end}
EvergreenDB={}
dofile("Minimap.lua")
local apply=EvergreenUI.applyMinimap
apply()
assert(Minimap.mask=="circle")
EvergreenDB.squareMinimap=true
apply()
assert(Minimap.mask:find("WHITE8X8") and MinimapCompassTexture.alpha==0)
assert(MinimapZoneText.font=="bold" and EvergreenUI.squareMapActive)
Minimap.mask="circle"
hook()
assert(Minimap.mask:find("WHITE8X8"))
rotating=true
hook()
assert(Minimap.mask=="circle" and MinimapCompassTexture.alpha==.8 and not EvergreenUI.squareMapActive)
rotating=false
hook()
combat=true
EvergreenDB.squareMinimap=false
apply()
assert(EvergreenUI.squareMapActive)
combat=false
driver(nil,"PLAYER_REGEN_ENABLED")
assert(Minimap.mask=="circle" and MinimapZoneText.height==12 and MinimapZoneText.font=="default")
Minimap.parent=CreateFrame()
EvergreenDB.squareMinimap=true
apply()
assert(not EvergreenUI.squareMapActive)
print("Minimap checks passed")
