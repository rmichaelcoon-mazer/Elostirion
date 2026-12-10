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

-- Skin only controls created by Elostirion; retain native input and menu behavior.
local function flat(parent,layer,color)
 local t=parent:CreateTexture(nil,layer); t:SetColorTexture(unpack(color)); return t
end
local function outline(frame,bg)
 for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
  local edge=flat(frame,"OVERLAY",U.colors.border)
  if side=="TOP" or side=="BOTTOM" then
   edge:SetPoint(side.."LEFT",bg,side.."LEFT",0,0); edge:SetPoint(side.."RIGHT",bg,side.."RIGHT",0,0); edge:SetHeight(1)
  else
   edge:SetPoint("TOP"..side,bg,"TOP"..side,0,0); edge:SetPoint("BOTTOM"..side,bg,"BOTTOM"..side,0,0); edge:SetWidth(1)
  end
 end
end
local function plate(frame,anchor,x,y)
 local bg=flat(frame,"BACKGROUND",U.colors.nav)
 bg:SetPoint("TOPLEFT",anchor or frame,"TOPLEFT",x or 0,y or 0)
 bg:SetPoint("BOTTOMRIGHT",anchor or frame,"BOTTOMRIGHT",-(x or 0),-(y or 0))
 outline(frame,bg)
 return bg
end
local function hideTexture(t) if t and t.SetAlpha then t:SetAlpha(0) end end
function U.control(kind,name,parent,template)
 local f=CreateFrame(kind,name,parent,template)
 if template=="UIDropDownMenuTemplate" then
  local left=f.Left or _G[name.."Left"]; local middle=f.Middle or _G[name.."Middle"]; local right=f.Right or _G[name.."Right"]
  local button=f.Button or _G[name.."Button"]; local label=f.Text or _G[name.."Text"]
  hideTexture(left); hideTexture(middle); hideTexture(right)
  if left and right then
   local bg=flat(f,"BACKGROUND",U.colors.nav); bg:SetPoint("LEFT",left,"LEFT",16,0); bg:SetPoint("RIGHT",button or right,"RIGHT",3,0); bg:SetHeight(24); outline(f,bg)
  end
  if label then U.ink(label,12,"body"); label:ClearAllPoints(); label:SetPoint("LEFT",left or f,"LEFT",23,0); if button then label:SetPoint("RIGHT",button,"LEFT",-4,0) end; label:SetJustifyH("LEFT") end
  if button then
   hideTexture(button:GetNormalTexture()); hideTexture(button:GetPushedTexture()); hideTexture(button:GetDisabledTexture()); hideTexture(button:GetHighlightTexture())
   local arrow=button:CreateFontString(nil,"OVERLAY","GameFontNormal"); arrow:SetPoint("CENTER",0,1); arrow:SetText("v"); U.ink(arrow,12,"heading")
  end
 elseif template=="UIPanelButtonTemplate" then
  hideTexture(f:GetNormalTexture()); hideTexture(f:GetPushedTexture()); hideTexture(f:GetDisabledTexture()); hideTexture(f:GetHighlightTexture())
  local bg=plate(f)
  local label=f:GetFontString(); if label then U.ink(label,12,"body") end
  f:HookScript("OnEnter",function() bg:SetColorTexture(unpack(U.colors.chapter)) end)
  f:HookScript("OnLeave",function() bg:SetColorTexture(unpack(U.colors.nav)) end)
  f:HookScript("OnMouseDown",function() bg:SetColorTexture(unpack(U.colors.selected)) end)
  f:HookScript("OnMouseUp",function() bg:SetColorTexture(unpack(U.colors.chapter)) end)
 elseif template=="InputBoxTemplate" then
  for _,region in ipairs({f:GetRegions()}) do if region:GetObjectType()=="Texture" then hideTexture(region) end end
  plate(f); f:SetTextInsets(5,5,0,0); f:SetTextColor(unpack(U.colors.body))
 elseif template=="UICheckButtonTemplate" then
  hideTexture(f:GetNormalTexture()); hideTexture(f:GetPushedTexture()); hideTexture(f:GetHighlightTexture())
  plate(f,nil,6,-6)
  local check=f:GetCheckedTexture(); if check then check:SetVertexColor(1,.82,.48) end
  if f.text then U.ink(f.text,12,"body") end
 end
 return f
end
