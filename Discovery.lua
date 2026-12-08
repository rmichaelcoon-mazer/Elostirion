-- Standalone Quest Discovery interface. Sample records only until database integration.
local frame, refresh
local samples={
 {section="Available here",level=24,title="Example local quest",place="Current zone",detail="Quest giver and location will appear here."},
 {section="Available here",level=26,title="Example group quest",place="Current zone",group=true,detail="Requires a group."},
 {section="Adventures starting here",level=27,title="Example breadcrumb",place="Current zone > neighboring zone",detail="Pick up this quest before traveling."},
 {section="Nearby opportunities",level=25,title="Example neighboring quest",place="Neighboring zone",detail="Quest giver and location will appear here."},
 {section="Unlockable chains",level=27,title="Example locked quest chain",place="Neighboring zone",locked=true,detail="1. Level 16 starter (available)\n2. Level 22 follow-up\n3. Level 27 destination quest"}
}
local sections={"Available here","Adventures starting here","Nearby opportunities","Unlockable chains"}
local function label(parent,style,x,y,value)
 local t=parent:CreateFontString(nil,"OVERLAY",style or "GameFontNormal")
 t:SetPoint("TOPLEFT",x,y); t:SetText(value); return t
end
local function make()
 frame=CreateFrame("Frame","ElostirionDiscovery",UIParent,"ButtonFrameTemplate")
 frame:SetSize(680,530); frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:EnableMouse(true)
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
 if frame.Inset then frame.Inset:Hide() end
 if frame.SetTitle then frame:SetTitle("Elostirion | Quest Discovery") elseif frame.TitleText then frame.TitleText:SetText("Elostirion | Quest Discovery") end
 frame:SetMovable(true); frame:RegisterForDrag("LeftButton"); frame:SetScript("OnDragStart",frame.StartMoving); frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
 tinsert(UISpecialFrames,"ElostirionDiscovery")
 local location=label(frame,"GameFontNormalLarge",20,-36,"")
 label(frame,"GameFontHighlightSmall",20,-59,"INTERFACE PREVIEW - sample quests, not live availability")
 label(frame,"GameFontNormal",20,-89,"Quest levels")
 local function edit(x)
  local e=CreateFrame("EditBox",nil,frame,"InputBoxTemplate"); e:SetSize(45,24); e:SetPoint("TOPLEFT",x,-83); e:SetAutoFocus(false); e:SetNumeric(true); e:SetMaxLetters(2)
  e:SetScript("OnEnterPressed",function(self) self:ClearFocus(); refresh() end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusLost",function() if refresh then refresh() end end); return e
 end
 local low,high=edit(108),edit(177); label(frame,"GameFontHighlight",158,-89,"to")
 local function button(x,w,name,fn)
  local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate"); b:SetSize(w,24); b:SetPoint("TOPLEFT",x,-83); b:SetText(name); b:SetScript("OnClick",fn)
 end
 button(240,95,"My level",function() local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2)); refresh() end)
 button(340,95,"Include low",function() low:SetNumber(1); refresh() end)
 local function check(x,name)
  local b=CreateFrame("CheckButton",nil,frame,"UICheckButtonTemplate"); b:SetPoint("TOPLEFT",x,-111); b:SetChecked(true); label(b,"GameFontHighlight",30,-8,name); b:SetScript("OnClick",function() refresh() end); return b
 end
 local solo=check(16,"Solo only"); local locked=check(165,"Include unlockable chains")
 local scroll=CreateFrame("ScrollFrame","ElostirionDiscoveryScroll",frame,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",20,-150); scroll:SetPoint("BOTTOMRIGHT",-35,35)
 local child=CreateFrame("Frame",nil,scroll); child:SetSize(610,1); scroll:SetScrollChild(child)
 local rows,expanded,collapsed={},{},{}
 local function row(i)
  if rows[i] then return rows[i] end
  local b=CreateFrame("Button",nil,child); b:SetWidth(610); b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  b.title=label(b,"GameFontNormal",8,-5,""); b.sub=label(b,"GameFontHighlightSmall",24,-24,""); b.sub:SetWidth(570); b.sub:SetJustifyH("LEFT")
  rows[i]=b; return b
 end
 refresh=function()
  location:SetText((GetZoneText() or "Unknown zone").."  |  Level "..UnitLevel("player"))
  for _,b in ipairs(rows) do b:Hide() end
  local a,z=low:GetNumber(),high:GetNumber(); local y,i=0,0
  for _,section in ipairs(sections) do
   local matching={}
   for _,q in ipairs(samples) do if q.section==section and q.level>=a and q.level<=z and (not solo:GetChecked() or not q.group) and (not q.locked or locked:GetChecked()) then matching[#matching+1]=q end end
   i=i+1; local b=row(i); b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,-y); b:SetHeight(28); b.title:SetText((collapsed[section] and "+ " or "- ")..section.." ("..#matching..")"); b.sub:SetText(""); b:SetScript("OnClick",function() collapsed[section]=not collapsed[section]; refresh() end); b:Show(); y=y+28
   if not collapsed[section] then
    for _,q in ipairs(matching) do
     i=i+1; local r=row(i); local h=expanded[q] and (q.locked and 100 or 68) or 46
     r:ClearAllPoints(); r:SetPoint("TOPLEFT",0,-y); r:SetHeight(h); r.title:SetText("    ["..q.level.."] "..q.title); r.sub:SetText(q.place..(expanded[q] and ("\n"..q.detail) or "")); r:SetScript("OnClick",function() expanded[q]=not expanded[q]; refresh() end); r:Show(); y=y+h
    end
   end
  end
  child:SetHeight(math.max(y,1))
 end
 local l=UnitLevel("player"); low:SetNumber(math.max(1,l-5)); high:SetNumber(math.min(60,l+2))
 frame:SetScript("OnShow",refresh); frame:Hide()
end
function ElostirionToggleDiscovery()
 if not frame then make() end
 if frame:IsShown() then frame:Hide() else frame:Show() end
end
SLASH_ELOSTIRIONDISCOVERY1="/eloquests"
SlashCmdList.ELOSTIRIONDISCOVERY=ElostirionToggleDiscovery
