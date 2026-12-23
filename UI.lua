-- Everything Evergreen's files share. The separate addon called EvergreenUI may use
-- a global of its own name, so that name is only lent out, never relied on.
EvergreenKit={}
local U=EvergreenKit
if EvergreenUI==nil then EvergreenUI=U end

-- Every option that changes how the game itself looks. "Keep the normal WoW look"
-- turns all of them off without forgetting them. Ask U.look(key), never the saved
-- setting, before touching anything that belongs to the game.
U.lookKeys={}
for _,key in ipairs({"squareMinimap","readableChat","compactBagMenu","movableBags","zoneQuestTracker",
 "replaceTargetFrame","hideTargetFrame","replacePlayerFrame","nameplatesEnabled","enabled","darkWarcraft",
 "locked","hideBlizzardParty","hideBlizzardRaid","mapEnabled","questSparkles"}) do U.lookKeys[key]=true end
function U.look(key)
 local db=EvergreenDB
 return db and not db.normalLook and db[key]==true or false
end

-- Game settings that Evergreen changes. The player's own value is kept in "slot"
-- and put back when the option goes off, and at logout, because the game can share
-- these settings between characters and keeps them after an addon is removed.
local lent={}
local function read(name)
 local get=C_CVar and C_CVar.GetCVar or GetCVar
 local ok,value=pcall(get,name)
 return ok and value or nil
end
local function write(name,value) pcall(C_CVar and C_CVar.SetCVar or SetCVar,name,value) end
function U.lendSetting(name,slot,value)
 local db,current=EvergreenDB,read(name)
 if not db or current==nil then return end
 if value then
  if current~=value or db[slot]==nil then db[slot]=current end
  lent[name]=slot
  write(name,value)
 elseif db[slot]~=nil then
  write(name,db[slot])
  db[slot]=nil
  lent[name]=nil
 end
end
local goodbye=CreateFrame("Frame")
goodbye:RegisterEvent("PLAYER_LOGOUT")
goodbye:SetScript("OnEvent",function()
 -- The saved value stays, so the next login can still undo the change.
 for name,slot in pairs(lent) do if EvergreenDB[slot]~=nil then write(name,EvergreenDB[slot]) end end
end)

-- Move one of the game's frames under a hidden parent and back. Changing parent can
-- also change a frame's layer, so that is put back too.
function U.stow(frame,hidden)
 local state={parent=frame:GetParent() or UIParent,strata=frame:GetFrameStrata(),level=frame:GetFrameLevel()}
 frame:SetParent(hidden)
 return state
end
function U.unstow(frame,state)
 frame:SetParent(state.parent)
 frame:SetFrameStrata(state.strata)
 frame:SetFrameLevel(state.level)
end
-- Shapes and artwork live in Stone.lua. These helpers pass older code on to it.
U.colors={body={.93,.90,.82},muted={.72,.67,.56},heading={1,.82,0},section={1,.82,0},link={.62,.79,.94}}
-- One typeface everywhere: the one the game itself is using.
U.face=GameFontNormal and GameFontNormal:GetFont() or STANDARD_TEXT_FONT
function U.type(font,size)
 local old=font:GetFont()
 if not font:SetFont(U.face,math.max(size,13),"") then font:SetFont(old or STANDARD_TEXT_FONT,size,"") end
end
function U.ink(font,size,role)
 U.type(font,size); font:SetShadowColor(0,0,0,1); font:SetShadowOffset(1,-1)
 if role then font:SetTextColor(unpack(U.colors[role])) end
end
U.windowWidth=900
U.windowHeight=600
function U.window(frame,title)
 frame:SetSize(U.windowWidth,U.windowHeight)
 -- Put away the grey frame that comes with the game's window template.
 for _,part in ipairs({"NineSlice","Bg","TopTileStreaks","TitleContainer","PortraitContainer"}) do
  if frame[part] then frame[part]:SetAlpha(0) end
 end
 U.stone.window(frame,title)
 if frame.CloseButton then U.stone.close(frame.CloseButton) end
end
-- A scrolling column. Columns share the window's stone and have no box of their own.
function U.pane(parent,name,x,y,w,h)
 local border=CreateFrame("Frame",nil,parent)
 border:SetPoint("TOPLEFT",x,y); border:SetSize(w,h)
 local scroll=CreateFrame("ScrollFrame",name,border,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",8,-8); scroll:SetPoint("BOTTOMRIGHT",-28,8)
 local child=CreateFrame("Frame",nil,scroll); child:SetSize(w-36,1); scroll:SetScrollChild(child)
 return scroll,child
end

-- Panels on the main screen. Returns a function that shows or hides the panel.
function U.combatSurface(parent,left,top,right,bottom,opacity)
 return U.stone.panel(parent,left,top,right,bottom,opacity)
end

function U.combatText(label,size,heading)
 U.type(label,size)
 label:SetTextColor(unpack(U.colors[heading and "heading" or "body"]))
 label:SetShadowColor(0,0,0,1)
 label:SetShadowOffset(1,-1)
end

-- The gold line between two columns.
function U.divider(parent,x,top,height)
 local line=U.stone.rule(parent)
 line:SetWidth(1); line:SetPoint("TOPLEFT",x,top); line:SetHeight(height)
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
