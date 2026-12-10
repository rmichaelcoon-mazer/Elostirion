ElostirionUI={}
local U=ElostirionUI
U.colors={window={.12,.085,.06,1},nav={.10,.075,.05,1},paper={.19,.135,.09,1},border={.58,.42,.24,1},body={.94,.88,.78},muted={.79,.72,.61},heading={1,.82,.48},section={1,.79,.39},link={.62,.79,.94},selected={.65,.45,.18,.55},chapter={.29,.19,.105,1},rule={.65,.43,.21,.8}}
function U.ink(font,size,role)
 font:SetFont(STANDARD_TEXT_FONT,size,""); font:SetShadowOffset(0,0)
 if role then font:SetTextColor(unpack(U.colors[role])) end
end
function U.surface(frame)
 local t=frame:CreateTexture(nil,"BACKGROUND",nil,1); t:SetPoint("TOPLEFT",5,-26); t:SetPoint("BOTTOMRIGHT",-5,5); t:SetColorTexture(unpack(U.colors.window)); return t
end
function U.panel(parent,x,y,w,h,paper)
 local border=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 border:SetPoint("TOPLEFT",x,y); border:SetSize(w,h)
 border:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
 border:SetBackdropColor(unpack(U.colors[paper and "paper" or "nav"])); border:SetBackdropBorderColor(unpack(U.colors.border))
 return border
end
function U.pane(parent,name,x,y,w,h,paper)
 local border=U.panel(parent,x,y,w,h,paper)
 local scroll=CreateFrame("ScrollFrame",name,border,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
 local child=CreateFrame("Frame",nil,scroll); child:SetSize(w-36,1); scroll:SetScrollChild(child)
 return scroll,child
end

