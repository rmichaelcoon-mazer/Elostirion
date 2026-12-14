unpack=unpack or table.unpack
local methods={}
local hooks={}
local combat=false
function InCombatLockdown() return combat end
function hooksecurefunc(name,fn) hooks[name]=fn end
function FCFDock_AddChatFrame() end
function FCFDock_RemoveChatFrame() end
function FCFDock_GetChatFrames(dock) return dock.frames end
C_Timer={After=function(_,fn) fn() end}
function CreateFrame(_,name)
    return setmetatable({name=name,width=396,height=140,font={"chat",12,""},spacing=0,
        offset={0,0},color={0,0,0,1},visible=true},{__index=methods})
end
function methods:RegisterEvent() end
function methods:SetScript(k,fn) self[k]=fn end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:GetName() return self.name end
function methods:GetFont() return unpack(self.font) end
function methods:SetFont(...) self.font={...} end
function methods:GetSpacing() return self.spacing end
function methods:SetSpacing(v) self.spacing=v end
function methods:GetShadowColor() return unpack(self.color) end
function methods:SetShadowColor(...) self.color={...} end
function methods:GetShadowOffset() return unpack(self.offset) end
function methods:SetShadowOffset(...) self.offset={...} end
function methods:CalculateLineSpacing() return self.line end
function methods:IsShown() return self.visible end
function methods:SetShown(v) self.visible=v end
function methods:Hide() self.visible=false end
UIParent=CreateFrame()
UIParent.width=1920
local main,tab=CreateFrame(nil,"ChatFrame1"),CreateFrame(nil,"ChatFrame2")
ChatFrame1Background=CreateFrame()
ChatFrame1LeftTexture=CreateFrame()
ChatFrame1LeftTexture:Hide()
GENERAL_CHAT_DOCK={primary=main,frames={main,tab}}
EvergreenDB={}
EvergreenUI={combatSurface=function(frame,_,_,_,_,alpha)
    assert((alpha==.84 or alpha==.94) and not frame.created)
    frame.created=true
    return function(v) frame.back=v end
end}
EvergreenUI.face="Philosopher"
function EvergreenUI.type(label,size,bold) label:SetFont(bold and "Bold" or EvergreenUI.face,size,"") end
function methods:CreateTexture() self.rule=CreateFrame(); return self.rule end
function methods:GetTextColor() return 1,1,1,1 end
function methods:SetTextColor(...) self.ink={...} end
function methods:SetColorTexture() end
function methods:SetHeight(v) self.height=v end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint() return "CENTER",self,"CENTER",0,-5 end
function methods:ClearAllPoints() self.point=nil end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha or 1 end
function FCFTab_UpdateColors() end
local function button()
    local b=CreateFrame()
    b.Text=CreateFrame()
    b.Text.height=8
    b.ActiveLeft=CreateFrame()
    return b
end
ChatFrame1Tab,ChatFrame2Tab=button(),button()
GENERAL_CHAT_DOCK.selected=main
dofile("Chat.lua")
local apply=EvergreenUI.applyChat
apply()
assert(not main.back)
EvergreenDB.readableChat=true
for _,line in ipairs({15,16.5,17,18,19}) do
    main.line=line
    apply()
    assert(math.floor(main.height/(line+main.spacing))==14 and main.width==440)
end
assert(main.back and tab.back and tab.font[2]==15 and not ChatFrame1Background.visible)
assert(main.font[1]=="Philosopher" and ChatFrame1Tab.Text.font[2]==14)
assert(ChatFrame1Tab.Text.font[1]=="Bold" and ChatFrame2Tab.Text.font[1]=="Philosopher")
assert(ChatFrame1Tab.rule.visible and not ChatFrame2Tab.rule.visible)
hooks.FCFTab_UpdateColors(ChatFrame1Tab,false)
hooks.FCFTab_UpdateColors(ChatFrame2Tab,true)
assert(ChatFrame2Tab.Text.font[1]=="Bold" and ChatFrame1Tab.Text.font[1]=="Philosopher")
assert(not ChatFrame1Tab.rule.visible and ChatFrame2Tab.rule.visible)
GENERAL_CHAT_DOCK.frames[2]=nil
hooks.FCFDock_RemoveChatFrame()
assert(not ChatFrame2Tab.back and not ChatFrame2Tab.rule.visible and ChatFrame2Tab.ActiveLeft.alpha==1)
assert(ChatFrame2Tab.Text.height==8 and ChatFrame2Tab.Text.point[5]==-5)
assert(not tab.back and tab.font[2]==12 and main.back)
combat=true
EvergreenDB.readableChat=false
apply()
assert(main.back)
combat=false
apply()
assert(not main.back and main.height==140 and main.width==396 and main.font[2]==12)
assert(main.spacing==0 and main.offset[1]==0 and ChatFrame1Background.visible and not ChatFrame1LeftTexture.visible)
EvergreenDB.readableChat=true
apply()
assert(main.back)
print("Chat checks passed")
