local frame, refresh
local selected
local professions={"Alchemy","Blacksmithing","Enchanting","Engineering","Herbalism","Leatherworking","Mining","Skinning","Tailoring","Cooking","First Aid","Fishing","Jewelcrafting","Inscription"}
local function choices()
 local class=UnitClass("player")
 local result={class}
 for _,name in ipairs(professions) do result[#result+1]=name end
 return result
end
local function records(subject)
 local lib=LibQuestieDB
 if not lib or not NpcDB then return {}, "QuestieDB unavailable." end
 local zone=lib.Support.Get("ZoneDB")
 local function decode(v) return type(v)=="string" and assert(loadstring(v))() or v or {} end
 local maps={}
 for k,v in pairs(decode(zone.private.areaIdToUiMapId)) do maps[k]=v end
 for k,v in pairs(decode(zone.private.areaIdToUiMapIdOverride)) do maps[k]=v end
 local faction=UnitFactionGroup("player")=="Horde" and "H" or "A"
 local result={}
 local current=C_Map.GetBestMapForUnit("player")
 for _,id in ipairs(NpcDB.GetAllIds()) do
  local title=NpcDB.subName(id)
  if type(title)=="string" and title:lower():find(subject:lower(),1,true) and title:lower():find("trainer",1,true) then
   local friendly=NpcDB.friendlyToFaction(id)
   if friendly==faction or friendly=="AH" then
    for area,points in pairs(NpcDB.spawns(id) or {}) do
     local map=maps[area]
     local info=map and C_Map.GetMapInfo(map)
     if info then
      for _,p in ipairs(points) do
       if type(p[1])=="number" and type(p[2])=="number" and p[1]>=0 and p[1]<=100 and p[2]>=0 and p[2]<=100 then
        result[#result+1]={name=NpcDB.name(id) or "Unknown",title=title,zone=info.name,map=map,x=p[1],y=p[2]}; break
       end
      end
     end
    end
   end
  end
 end
 table.sort(result,function(a,b)
  if (a.map==current)~=(b.map==current) then return a.map==current end
  if a.zone~=b.zone then return a.zone<b.zone end
  return a.name<b.name
 end)
 return result
end
local function make()
 local db=ElostirionDB
 db.reference=db.reference or {}
 local prefs=db.reference
 frame=CreateFrame("Frame","ElostirionReference",UIParent,"ButtonFrameTemplate")
 frame:SetSize(740,530); frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:EnableMouse(true)
 if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
 if frame.SetTitle then frame:SetTitle("Elostirion | Character Reference") end
 frame:SetMovable(true); frame:RegisterForDrag("LeftButton")
 frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
 frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); local p,_,r,x,y=self:GetPoint(); prefs.position={p,r,x,y} end)
 if prefs.position then local p=prefs.position; frame:ClearAllPoints(); frame:SetPoint(p[1],UIParent,p[2],p[3],p[4]) end
 local heading=frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
 heading:SetPoint("TOPLEFT",20,-38); heading:SetText(UnitName("player").." | "..UnitClass("player").." | Trainers")
 local dropdown=CreateFrame("Frame","ElostirionReferenceSubject",frame,"UIDropDownMenuTemplate")
 dropdown:SetPoint("TOPLEFT",5,-60); UIDropDownMenu_SetWidth(dropdown,200)
 local status=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 status:SetPoint("TOPLEFT",20,-103); status:SetWidth(680); status:SetJustifyH("LEFT")
 local scroll=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate")
 scroll:SetPoint("TOPLEFT",20,-130); scroll:SetPoint("BOTTOMRIGHT",-35,20)
 local content=CreateFrame("Frame",nil,scroll); content:SetSize(680,1); scroll:SetScrollChild(content)
 local rows={}
 selected=prefs.subject or UnitClass("player")
 refresh=function()
  for _,row in ipairs(rows) do row:Hide() end
  UIDropDownMenu_SetText(dropdown,selected)
  local ok,data,err=pcall(records,selected)
  if not ok then status:SetText("Trainer data unavailable: "..tostring(data)); return end
  status:SetText(err or (#data.." locations | Current zone first | Click a location to open map"))
  for i,v in ipairs(data) do
   local row=rows[i]
   if not row then
    row=CreateFrame("Button",nil,content); row:SetSize(675,38)
    row:SetPoint("TOPLEFT",0,-(i-1)*40)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    row.name=row:CreateFontString(nil,"OVERLAY","GameFontNormal"); row.name:SetPoint("TOPLEFT",5,-3)
    row.detail=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.detail:SetPoint("BOTTOMLEFT",5,4)
    rows[i]=row
   end
   row.name:SetText(v.name.."  |  "..v.title)
   row.detail:SetText(string.format("%s (%.1f, %.1f)",v.zone,v.x,v.y))
   local location=v
   row:SetScript("OnClick",function() if ElostirionShowReferenceLocation then ElostirionShowReferenceLocation(location.map,location.x,location.y) end end)
   row:Show()
  end
  content:SetHeight(math.max(1,#data*40)); scroll:SetVerticalScroll(0)
 end
 UIDropDownMenu_Initialize(dropdown,function()
  for _,name in ipairs(choices()) do local choice=name; local info=UIDropDownMenu_CreateInfo(); info.text=choice; info.checked=selected==choice; info.func=function() selected=choice; prefs.subject=choice; refresh() end; UIDropDownMenu_AddButton(info) end
 end)
 frame:Hide()
end
function ElostirionToggleReference()
 if not frame then make() end
 if frame:IsShown() then frame:Hide() else frame:Show(); refresh() end
end
