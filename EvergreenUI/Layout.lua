local _, E = ...
local L = {}
E.Layout = L
L.regions = {}
function L:Initialize()
    self.root = CreateFrame("Frame", "EvergreenUIRoot", UIParent)
    self.root:SetAllPoints(UIParent)
    for _, name in ipairs({"Actions","Player","Target","Chat","Group","Tracker","Map","Utility"}) do
        self.regions[name] = CreateFrame("Frame", nil, self.root)
    end
end
function L:Layout()
    local w,h = UIParent:GetWidth(), UIParent:GetHeight()
    local margin = 16
    local button = math.max(30, math.min(42, math.floor((w-2*margin)/24)-3))
    local split = #E.modules.ActionBars.bars == 3
    local actionWidth = (split and 18 or 12)*(button+3)-3+(split and 9 or 0)
    local rows = 2
    local actionHeight = rows*(button+3)-3
    local side = math.min(340, math.floor(w*.24))
    local function place(name, point, x,y,width,height)
        local f = self.regions[name]
        f:ClearAllPoints()
        f:SetPoint(point,self.root,point,x,y)
        f:SetSize(math.max(1,width),math.max(1,height))
    end
    local base = E.db.previewBars and (self.docked and 16 or 142) or margin
    place("Actions","BOTTOM",0,base,actionWidth,actionHeight)
    self:PlaceUnits()
    place("Chat","BOTTOMLEFT",margin,base+actionHeight+102,side,math.min(200,h*.25))
    place("Map","TOPRIGHT",-margin,-margin,206,206)
    place("Tracker","TOPRIGHT",-margin,-margin-290,side,math.min(360,h*.36))
    place("Group","BOTTOM",0,base+actionHeight+58,math.min(w-2*side-4*margin,720),math.min(220,h*.26))
    place("Utility","BOTTOMRIGHT",-margin,margin,side,actionHeight)
    self.buttonSize = button
end
function L:PlaceUnits()
    local actions = self.regions.Actions
    local forms = E.modules.Forms.root
    local clearance = (forms and forms:GetWidth() or 0)/2+30
    local gap = math.max(clearance,math.min(218,math.floor(actions:GetWidth()*.26)))
    local width = math.min(260,math.floor(UIParent:GetWidth()/2-gap-20))
    local y = 12
    if width < 190 then
        gap,width,y = 12,math.min(240,math.floor(UIParent:GetWidth()/2)-30),55
    end
    for _,name in ipairs({"Player","Target"}) do
        local f = self.regions[name]
        local left = name=="Player"
        f:ClearAllPoints()
        f:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT",actions,"TOP",left and -gap or gap,y)
        f:SetSize(width,44)
    end
end

function L:Get(name)
    local region = self.regions[name]
    assert(region, "Unknown layout region: "..name)
    return region
end
E:Register("Layout", L)
