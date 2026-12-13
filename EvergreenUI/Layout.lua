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
    local actionWidth = 12*(button+3)-3
    local actionHeight = 2*(button+3)-3
    local side = math.min(340, math.floor(w*.24))
    local function place(name, point, x,y,width,height)
        local f = self.regions[name]
        f:ClearAllPoints()
        f:SetPoint(point,self.root,point,x,y)
        f:SetSize(math.max(1,width),math.max(1,height))
    end
    local base = E.db.previewBars and 142 or margin
    place("Actions","BOTTOM",0,base,actionWidth,actionHeight)
    place("Player","BOTTOMLEFT",margin,base+actionHeight+22,side,64)
    place("Target","BOTTOMRIGHT",-margin,base+actionHeight+22,side,64)
    place("Chat","BOTTOMLEFT",margin,base+actionHeight+102,side,math.min(200,h*.25))
    place("Map","TOPRIGHT",-margin,-margin,180,180)
    place("Tracker","TOPRIGHT",-margin,-margin-212,side,math.min(360,h*.36))
    place("Group","BOTTOM",0,base+actionHeight+24,math.min(w-2*side-4*margin,720),math.min(220,h*.26))
    place("Utility","BOTTOMRIGHT",-margin,margin,side,actionHeight)
    self.buttonSize = button
end
function L:Get(name) return assert(self.regions[name], "Unknown layout region: "..name) end
E:Register("Layout", L)
