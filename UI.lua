EvergreenUI={}
local U=EvergreenUI
U.colors={window={.055,.06,.055,1},nav={.075,.085,.075,1},paper={.10,.115,.10,1},border={.48,.45,.36,1},body={.94,.94,.90},muted={.74,.77,.71},heading={.87,.85,.72},section={.87,.85,.72},link={.62,.79,.94},selected={.24,.36,.24,.85},chapter={.16,.22,.16,1},rule={.48,.45,.36,.8}}
U.face="Interface\\AddOns\\Evergreen\\Fonts\\Philosopher-Regular.ttf"
U.bold="Interface\\AddOns\\Evergreen\\Fonts\\Philosopher-Bold.ttf"
function U.type(font,size,bold)
 local old=font:GetFont()
 if not font:SetFont(bold and U.bold or U.face,math.max(size,13),"") then font:SetFont(old or STANDARD_TEXT_FONT,size,"") end
end
function U.ink(font,size,role)
 U.type(font,size,role=="heading" or role=="section"); font:SetShadowOffset(0,0)
 if role then font:SetTextColor(unpack(U.colors[role])) end
end
U.windowWidth=900
U.windowHeight=600
function U.window(frame,title)
 frame:SetSize(U.windowWidth,U.windowHeight)
 if frame.SetTitle then frame:SetTitle(title) elseif frame.TitleText then frame.TitleText:SetText(title) end
 U.surface(frame)
end
function U.surface(frame)
 local base=frame:CreateTexture(nil,"BACKGROUND",nil,0); base:SetAllPoints(); base:SetColorTexture(.055,.065,.055,1)
 local t=frame:CreateTexture(nil,"BACKGROUND",nil,1); t:SetPoint("TOPLEFT",5,-26); t:SetPoint("BOTTOMRIGHT",-5,5); t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background"); t:SetVertexColor(.52,.57,.50,1); return t
end
function U.panel(parent,x,y,w,h,paper)
 local border=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 border:SetPoint("TOPLEFT",x,y); border:SetSize(w,h)
 border:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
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


function U.button(b)
 local function texture(layer,r,g,bl,a)
  local t=b:CreateTexture(nil,layer); t:SetTexture("Interface\\TargetingFrame\\UI-StatusBar"); t:SetVertexColor(r,g,bl,a); return t
 end
 b:SetNormalTexture(texture("BACKGROUND",.35,.44,.34,1))
 b:SetPushedTexture(texture("BACKGROUND",.20,.28,.20,1))
 b:SetHighlightTexture(texture("HIGHLIGHT",.65,.72,.58,.18))
 local label=b:GetFontString()
 if label then U.ink(label,14,"body") end
end
function U.check(b)
 local n=b:GetNormalTexture()
 if n then n:SetVertexColor(.70,.76,.68) end
 local h=b:GetHighlightTexture()
 if h then h:SetVertexColor(.65,.78,.65) end
 if b.text then U.ink(b.text,14,"body") end
end
function U.dropdown(d)
 local name=d:GetName()
 if not name then return end
 for _,suffix in ipairs({"Left","Middle","Right"}) do
  local t=_G[name..suffix]; if t then t:SetVertexColor(.48,.58,.48) end
 end
 local label=_G[name.."Text"]; if label then U.ink(label,13,"body") end
end

-- Rounded combat surfaces, sized entirely by anchors so nameplate geometry
-- never needs to be read. Reuse the same textures across roster changes.
function U.combatSurface(parent,left,top,right,bottom,opacity)
 local parts={}
 local center=parent:CreateTexture(nil,"BACKGROUND")
 center:SetPoint("TOPLEFT",parent,"TOPLEFT",left,top-7)
 center:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",right,bottom+7)
 center:SetColorTexture(.07,.09,.07,opacity or .96)
 parts[1]=center
 for i,inset in ipairs({5,3,2,1,1}) do
  local start=i-1
  local finish=i==5 and 7 or i
  local a=parent:CreateTexture(nil,"BACKGROUND")
  local b=parent:CreateTexture(nil,"BACKGROUND")
  a:SetPoint("TOPLEFT",parent,"TOPLEFT",left+inset,top-start)
  a:SetPoint("TOPRIGHT",parent,"TOPRIGHT",right-inset,top-start)
  b:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",left+inset,bottom+start)
  b:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",right-inset,bottom+start)
  for _,t in ipairs({a,b}) do
   t:SetHeight(finish-start)
   t:SetColorTexture(.07,.09,.07,opacity or .96)
   parts[#parts+1]=t
  end
 end
 return function(shown)
  for _,t in ipairs(parts) do t:SetShown(shown) end
 end
end

function U.combatText(label,size,bold)
 U.type(label,size,bold)
 label:SetTextColor(.92,.89,.80)
 label:SetShadowColor(0,0,0,1)
 label:SetShadowOffset(1,-1)
end

-- Four 16px cells, ordered elite, rare, rare elite, boss.
local ranks={elite=0,rare=1,rareelite=2,worldboss=3}
function U.rankIcon(parent)
 local icon=parent:CreateTexture(nil,"OVERLAY")
 icon:SetSize(16,16)
 icon:SetTexture("Interface\\AddOns\\Evergreen\\Rank")
 icon:Hide()
 return icon
end

function U.refreshRank(icon,unit,level,name)
 local kind=UnitClassification and UnitClassification(unit)
 local cell
 if not (issecretvalue and issecretvalue(kind)) then
  cell=ranks[kind]
  -- Some dungeon bosses are reported as skull-level elites.
  if cell==0 and not (issecretvalue and issecretvalue(level)) and level==-1 then cell=3 end
 end
 if icon.rankCell==cell then return end
 icon.rankCell=cell
 if cell then
  icon:SetTexCoord(cell/4,(cell+1)/4,0,1)
  icon:Show()
 else
  icon:Hide()
 end
 if name then name:SetPoint("TOPLEFT",icon:GetParent(),"TOPLEFT",cell and 32 or 13,-4) end
end
