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
local strip,coords,cash,holder
function methods:SetScript(key,fn)
    self[key]=fn
    if key=="OnUpdate" then strip=self end
    if key=="OnEvent" and not self.parent then driver=fn end
end
function methods:CreateFontString()
    local label=CreateFrame(nil,nil,self)
    if not coords then coords=label else cash=label; holder=self end
    return label
end
function methods:GetWidth() return 208 end
function methods:SetText(t) self.text=t end
function methods:GetStringWidth() return self.width or 70 end
function methods:SetScale(scale) self.scale=scale end
function methods:IsVisible() return self.parent.visible end
local amount=123456
function GetMoney() return amount end
C_CurrencyInfo={GetCoinTextureString=function(value,size) assert(size==12); return "coins"..value end}
local pos={GetXY=function() return .524,.317 end}
C_Map={GetBestMapForUnit=function() return 1 end,GetPlayerMapPosition=function() return pos end}
local function noop() end
for key in ("RegisterEvent SetSize SetAllPoints SetWidth SetColorTexture SetPoint EnableMouse"):gmatch("%S+") do methods[key]=noop end
function InCombatLockdown() return combat end
function hooksecurefunc(_,_,fn) hook=fn end
CVarCallbackRegistry={GetCVarValueBool=function() return rotating end}
MinimapCluster={MinimapContainer=CreateFrame(),ZoneTextButton={StateTexture=CreateFrame()},UpdateMinimapConfig=noop}
local nativeCoords=CreateFrame()
nativeCoords.alpha=.75
MinimapCluster.MinimapContainer.PlayerCoords=nativeCoords
Minimap=CreateFrame(nil,nil,MinimapCluster.MinimapContainer)
Minimap.mask="circle"
MinimapZoneText=CreateFrame()
MinimapCompassTexture=CreateFrame()
MinimapCompassTexture.alpha=.8
EvergreenUI={combatText=noop,type=function(label) label:SetFont("bold") end,combatSurface=function() return noop end}
EvergreenDB={}
dofile("Minimap.lua")
local apply=EvergreenUI.applyMinimap
apply()
assert(Minimap.mask=="circle")
EvergreenDB.squareMinimap=true
apply()
assert(Minimap.mask:find("WHITE8X8") and MinimapCompassTexture.alpha==0)
assert(nativeCoords.alpha==0)
assert(coords.text=="52.4, 31.7" and cash.text=="coins123456")
pos=nil
strip:OnUpdate(.31)
assert(coords.text=="—")
pos={GetXY=function() return .1,.9 end}
strip:OnUpdate(.31)
assert(coords.text=="10.0, 90.0")
amount=99999999999
cash.width=150
strip:OnEvent("PLAYER_MONEY")
assert(cash.text=="coins99999999999" and holder.scale*150<=118)
assert(MinimapZoneText.font=="bold" and EvergreenUI.squareMapActive)
Minimap.mask="circle"
hook()
assert(Minimap.mask:find("WHITE8X8"))
rotating=true
hook()
assert(not strip:IsVisible())
assert(nativeCoords.alpha==.75)
assert(Minimap.mask=="circle" and MinimapCompassTexture.alpha==.8 and not EvergreenUI.squareMapActive)
rotating=false
hook()
combat=true
EvergreenDB.squareMinimap=false
apply()
assert(EvergreenUI.squareMapActive)
combat=false
driver(nil,"PLAYER_REGEN_ENABLED")
assert(nativeCoords.alpha==.75)
assert(Minimap.mask=="circle" and MinimapZoneText.height==12 and MinimapZoneText.font=="default")
Minimap.parent=CreateFrame()
EvergreenDB.squareMinimap=true
apply()
assert(not EvergreenUI.squareMapActive)
print("Minimap checks passed")
