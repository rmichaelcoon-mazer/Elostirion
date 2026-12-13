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
    local flank = math.min(275, math.floor((w-actionWidth)/2)-margin-14)
    local inset = (w-actionWidth)/2-14-flank
    local unitY = base+math.floor((actionHeight-64)/2)
    if self.docked then unitY = 64 end
    if flank < 180 or not self.docked then
        flank, inset, unitY = side, margin, base+actionHeight+14
        if self.docked then unitY = math.max(154,unitY) end
    end
    place("Actions","BOTTOM",0,base,actionWidth,actionHeight)
    place("Player","BOTTOMLEFT",inset,unitY,flank,64)
    place("Target","BOTTOMRIGHT",-inset,unitY,flank,64)
    place("Chat","BOTTOMLEFT",margin,base+actionHeight+102,side,math.min(200,h*.25))
    place("Map","TOPRIGHT",-margin,-margin,180,180)
    place("Tracker","TOPRIGHT",-margin,-margin-238,side,math.min(360,h*.36))
    place("Group","BOTTOM",0,base+actionHeight+58,math.min(w-2*side-4*margin,720),math.min(220,h*.26))
    place("Utility","BOTTOMRIGHT",-margin,margin,side,actionHeight)
    self.buttonSize = button
end
function L:Get(name)
    local region = self.regions[name]
    assert(region, "Unknown layout region: "..name)
    return region
end
E:Register("Layout", L)
