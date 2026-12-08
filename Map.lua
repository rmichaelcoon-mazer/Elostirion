-- Classic reference data; not verified against Forever live spawns.
local zones = {
 [1411]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50}},ore={{"Copper",1}}},
 [1412]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15}},ore={{"Copper",1}}},
 [1413]={level="10-25",skin="Approx. 1–125",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1416]={level="30-40",skin="Approx. 150–200",herbs={{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Wintersbite",195}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1417]={level="30-40",skin="Approx. 150–200",herbs={{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Ghost Mushroom",245}},ore={{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Lesser Bloodstone",75}}},
 [1418]={level="35-45",skin="Approx. 175–225",herbs={{"Wild Steelbloom",115},{"Kingsblood",125},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Firebloom",205},{"Purple Lotus",210}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1419]={level="45-55",skin="Approx. 225–275",herbs={{"Firebloom",205},{"Arthas' Tears",220},{"Sungrass",230},{"Gromsblood",250}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1420]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15}},ore={{"Copper",1}}},
 [1421]={level="10-20",skin="Approx. 1–100",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Grave Moss",120},{"Liferoot",150}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1422]={level="51-58",skin="Approx. 255–290",herbs={{"Arthas' Tears",220},{"Sungrass",230},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280},{"Plaguebloom",285}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1423]={level="53-60",skin="Approx. 265–300",herbs={{"Grave Moss",120},{"Arthas' Tears",220},{"Sungrass",230},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280},{"Plaguebloom",285},{"Black Lotus",300}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1424]={level="20-30",skin="Approx. 100–150",herbs={{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1425]={level="40-50",skin="Approx. 200–250",herbs={{"Stranglekelp",85},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Purple Lotus",210},{"Sungrass",230},{"Ghost Mushroom",245},{"Golden Sansam",260}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1426]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15}},ore={{"Copper",1}}},
 [1427]={level="43-50",skin="Approx. 215–250",herbs={{"Firebloom",205}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Dark Iron",230},{"Small Thorium",245}}},
 [1428]={level="50-58",skin="Approx. 250–290",herbs={{"Sungrass",230},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280},{"Black Lotus",300}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Dark Iron",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1429]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15}},ore={{"Copper",1}}},
 [1430]={level="55-60",skin="Approx. 275–300",herbs={{"Sungrass",230},{"Blindweed",235}},ore={{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1431]={level="18-30",skin="Approx. 40–150",herbs={{"Mageroyal",50},{"Briarthorn",70},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155}}},
 [1432]={level="10-20",skin="Approx. 1–100",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Bruiseweed",100}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1433]={level="15-25",skin="Approx. 25–125",herbs={{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Bruiseweed",100}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1434]={level="30-45",skin="Approx. 150–225",herbs={{"Stranglekelp",85},{"Wild Steelbloom",115},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Purple Lotus",210}},ore={{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1435]={level="35-45",skin="Approx. 175–225",herbs={{"Stranglekelp",85},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Blindweed",235}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1436]={level="10-20",skin="Approx. 1–100",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Grave Moss",120}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1437]={level="20-30",skin="Approx. 100–150",herbs={{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125},{"Liferoot",150}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Incendicite",65}}},
 [1438]={level="1-10",skin="Approx. 1–50",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50}},ore={}},
 [1439]={level="10-20",skin="Approx. 1–100",herbs={{"Peacebloom",1},{"Silverleaf",1},{"Earthroot",15},{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100}},ore={{"Copper",1},{"Tin",65},{"Silver",75}}},
 [1440]={level="18-30",skin="Approx. 40–150",herbs={{"Mageroyal",50},{"Briarthorn",70},{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Kingsblood",125},{"Purple Lotus",210},{"Gromsblood",250}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155}}},
 [1441]={level="25-35",skin="Approx. 125–175",herbs={{"Bruiseweed",100},{"Wild Steelbloom",115},{"Kingsblood",125}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1442]={level="15-27",skin="Approx. 25–135",herbs={{"Mageroyal",50},{"Briarthorn",70},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Kingsblood",125}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1443]={level="30-40",skin="Approx. 150–200",herbs={{"Stranglekelp",85},{"Bruiseweed",100},{"Wild Steelbloom",115},{"Grave Moss",120},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Ghost Mushroom",245},{"Gromsblood",250}},ore={{"Copper",1},{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1444]={level="40-50",skin="Approx. 200–250",herbs={{"Stranglekelp",85},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185},{"Purple Lotus",210},{"Sungrass",230},{"Golden Sansam",260}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1445]={level="35-45",skin="Approx. 175–225",herbs={{"Stranglekelp",85},{"Wild Steelbloom",115},{"Kingsblood",125},{"Liferoot",150},{"Fadeleaf",160},{"Goldthorn",170},{"Khadgar's Whisker",185}},ore={{"Tin",65},{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230}}},
 [1446]={level="40-50",skin="Approx. 200–250",herbs={{"Stranglekelp",85},{"Firebloom",205},{"Purple Lotus",210},{"Mountain Silversage",280}},ore={{"Silver",75},{"Iron",125},{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1447]={level="45-55",skin="Approx. 225–275",herbs={{"Stranglekelp",85},{"Purple Lotus",210},{"Sungrass",230},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1448]={level="48-55",skin="Approx. 240–275",herbs={{"Arthas' Tears",220},{"Gromsblood",250},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280},{"Plaguebloom",285}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245}}},
 [1449]={level="48-55",skin="Approx. 240–275",herbs={{"Sungrass",230},{"Blindweed",235},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1450]={level="10-60",skin="Not available",herbs={},ore={}},
 [1451]={level="55-60",skin="Approx. 275–300",herbs={{"Sungrass",230},{"Golden Sansam",260},{"Dreamfoil",270},{"Mountain Silversage",280},{"Black Lotus",300}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
 [1452]={level="53-60",skin="Approx. 265–300",herbs={{"Mountain Silversage",280},{"Icecap",290},{"Black Lotus",300}},ore={{"Gold",155},{"Mithril",175},{"Truesilver",230},{"Small Thorium",245},{"Rich Thorium",275}}},
}
local names={["Durotar"]=1411,["Mulgore"]=1412,["The Barrens"]=1413,["Alterac Mountains"]=1416,["Arathi Highlands"]=1417,["Badlands"]=1418,["Blasted Lands"]=1419,["Tirisfal Glades"]=1420,["Silverpine Forest"]=1421,["Western Plaguelands"]=1422,["Eastern Plaguelands"]=1423,["Hillsbrad Foothills"]=1424,["The Hinterlands"]=1425,["Dun Morogh"]=1426,["Searing Gorge"]=1427,["Burning Steppes"]=1428,["Elwynn Forest"]=1429,["Deadwind Pass"]=1430,["Duskwood"]=1431,["Loch Modan"]=1432,["Redridge Mountains"]=1433,["Stranglethorn Vale"]=1434,["Swamp of Sorrows"]=1435,["Westfall"]=1436,["Wetlands"]=1437,["Teldrassil"]=1438,["Darkshore"]=1439,["Ashenvale"]=1440,["Thousand Needles"]=1441,["Stonetalon Mountains"]=1442,["Desolace"]=1443,["Feralas"]=1444,["Dustwallow Marsh"]=1445,["Tanaris"]=1446,["Azshara"]=1447,["Felwood"]=1448,["Un'Goro Crater"]=1449,["Moonglade"]=1450,["Silithus"]=1451,["Winterspring"]=1452}
local panel,lastMap
local WIDTH=260
local items={["Peacebloom"]=2447,["Silverleaf"]=765,["Earthroot"]=2449,["Mageroyal"]=785,["Briarthorn"]=2450,["Stranglekelp"]=3820,["Bruiseweed"]=2453,["Wild Steelbloom"]=3355,["Grave Moss"]=3369,["Kingsblood"]=3356,["Liferoot"]=3357,["Fadeleaf"]=3818,["Goldthorn"]=3821,["Khadgar's Whisker"]=3358,["Wintersbite"]=3819,["Firebloom"]=4625,["Purple Lotus"]=8831,["Arthas' Tears"]=8836,["Sungrass"]=8838,["Blindweed"]=8839,["Ghost Mushroom"]=8845,["Gromsblood"]=8846,["Golden Sansam"]=13464,["Dreamfoil"]=13463,["Mountain Silversage"]=13465,["Plaguebloom"]=13466,["Icecap"]=13467,["Black Lotus"]=13468,["Copper"]=2770,["Tin"]=2771,["Silver"]=2775,["Iron"]=2772,["Gold"]=2776,["Mithril"]=3858,["Truesilver"]=7911,["Dark Iron"]=11370,["Small Thorium"]=10620,["Rich Thorium"]=10620,["Incendicite"]=3340,["Lesser Bloodstone"]=4278}
local function makePanel()
 panel=CreateFrame('Frame','ElostirionMapReference',UIParent,BackdropTemplateMixin and 'BackdropTemplate' or nil)
 panel:SetSize(WIDTH,420); panel:SetFrameStrata('DIALOG'); panel:EnableMouse(false)
 local bg=panel:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.075,.065,.055,.98)
 if panel.SetBackdrop then panel:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=14}) end
 panel.title=panel:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); panel.title:SetPoint('TOPLEFT',12,-12); panel.title:SetWidth(WIDTH-24); panel.title:SetJustifyH('LEFT')
 panel.lines={}
 for i=1,30 do
  local r=CreateFrame('Frame',nil,panel); r:SetSize(WIDTH-24,20)
  r.icon=r:CreateTexture(nil,'ARTWORK'); r.icon:SetSize(16,16); r.icon:SetPoint('LEFT',0,0)
  r.label=r:CreateFontString(nil,'OVERLAY','GameFontHighlight'); r.label:SetPoint('LEFT',0,0); r.label:SetJustifyH('LEFT'); r.label:SetFont(STANDARD_TEXT_FONT,14,''); r.label:SetShadowOffset(1,-1)
  r.skill=r:CreateFontString(nil,'OVERLAY','GameFontHighlight'); r.skill:SetPoint('RIGHT',0,0); r.skill:SetFont(STANDARD_TEXT_FONT,14,''); r.skill:SetShadowOffset(1,-1)
  r.rule=r:CreateTexture(nil,'ARTWORK'); r.rule:SetColorTexture(.45,.36,.22,.8); r.rule:SetHeight(1); r.rule:SetPoint('TOPLEFT',0,0); r.rule:SetPoint('TOPRIGHT',0,0)
  panel.lines[i]=r
 end
 panel:Hide()
end
local function render(id,info)
 local z=zones[id] or (info and zones[names[info.name]])
 panel.title:SetText(info and info.name or 'World map')
 local n,y=0,40
 local function add(label,skill,kind)
  n=n+1; local r=panel.lines[n]; local heading=kind=='heading'; local item=kind=='item'; local foot=kind=='foot'
  if heading then y=y+5 end
  r:ClearAllPoints(); r:SetPoint('TOPLEFT',panel,'TOPLEFT',12,-y); r:Show()
  r.label:ClearAllPoints(); r.label:SetPoint('LEFT',item and 23 or 0,heading and -2 or 0)
  r.label:SetText(label); r.label:SetTextColor(heading and 1 or foot and .65 or .94,heading and .79 or foot and .65 or .91,heading and .38 or foot and .65 or .84)
  r.skill:SetText(skill or ''); r.skill:SetTextColor(.86,.80,.67)
  r.rule:SetShown(heading); r.icon:SetShown(item)
  if item then local itemID=items[label]; local texture=itemID and (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID) or GetItemIcon and GetItemIcon(itemID)); r.icon:SetTexture(texture or 'Interface\\Icons\\INV_Misc_QuestionMark') end
  y=y+(heading and 24 or 20)
 end
 if z then
  add('Questing: '..z.level)
  add('Herbalism','Skill','heading'); if #z.herbs==0 then add('No reference entries') end; for _,v in ipairs(z.herbs) do add(v[1],v[2],'item') end
  add('Mining','Skill','heading'); if #z.ore==0 then add('No reference entries') end; for _,v in ipairs(z.ore) do add(v[1],v[2],'item') end
  add('Skinning',nil,'heading'); add(z.skin); add('Classic reference data',nil,'foot')
 else add('No zone reference available.'); add('Select a questing zone.',nil,'foot') end
 for i=n+1,#panel.lines do panel.lines[i]:Hide() end
 panel:SetHeight(y+10)
end
local elapsed=0
local driver=CreateFrame('Frame')
driver:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt; if elapsed<.2 then return end; elapsed=0
 local map=WorldMapFrame
 if not map or not map:IsVisible() or not ElostirionDB or ElostirionDB.mapEnabled==false then if panel then panel:Hide() end; lastMap=nil; return end
 if not map.GetMapID or not C_Map or not C_Map.GetMapInfo then return end
 local id=map:GetMapID(); local info=id and C_Map.GetMapInfo(id)
 if not panel then makePanel() end
 if lastMap~=id or not panel:IsShown() then render(id,info); lastMap=id end
 -- Prefer an external side; do not overlay a maximized map.
 local right,left=map:GetRight(),map:GetLeft(); local scale=map:GetEffectiveScale()/UIParent:GetEffectiveScale()
 local roomRight=right and UIParent:GetWidth()-right*scale or 0
 local roomLeft=left and left*scale or 0
 panel:ClearAllPoints()
 if roomRight>=WIDTH+6 then panel:SetPoint('TOPLEFT',map,'TOPRIGHT',6,0)
 elseif roomLeft>=WIDTH+6 then panel:SetPoint('TOPRIGHT',map,'TOPLEFT',-6,0)
 else panel:Hide(); return end
 panel:Show()
end)

-- Landmark overlay: native map data, no guessed coordinates.
-- Classic reference coordinates; verify against Forever in game.
local landmarkReference={
 [1413]={
  {'The Crossroads',.515,.303,'flight','Horde flight master'},
  {'Ratchet',.631,.372,'flight','Neutral flight master'},
  {'Camp Taurajo',.445,.591,'flight','Horde flight master'},
  {'Wailing Caverns',.459,.358,'dungeon','Dungeon entrance (Classic reference)'},
  {'Ratchet docks',.637,.386,'transport','Boat to Booty Bay (Classic reference)'},
 }
}
local landmarkPins={}
local landmarkKey
local landmarkDiagnostic='Not refreshed'
SLASH_ELOSTIRIONMAPDEBUG1='/elomap'
SlashCmdList.ELOSTIRIONMAPDEBUG=function() print('Elostirion map: '..landmarkDiagnostic) end
local function clearLandmarks()
 for _,p in ipairs(landmarkPins) do p:Hide() end
end
local function landmarkRefresh()
 local map=WorldMapFrame
 local db=ElostirionDB
 if not map or not map:IsVisible() or not db or not map.GetMapID then clearLandmarks(); landmarkKey=nil; return end
 local id=map:GetMapID()
 local canvas=map.GetCanvas and map:GetCanvas() or map.ScrollContainer and map.ScrollContainer.Child
 if not canvas or not id then landmarkDiagnostic='Missing canvas or map ID'; return end
 local key=tostring(id)..':'..tostring(db.mapFlights~=false)..':'..tostring(db.mapDungeons~=false)..':'..tostring(db.mapTransport~=false)
 if key==landmarkKey then return end
 landmarkKey=key; clearLandmarks()
 local count=0
 local faction=UnitFactionGroup('player')
 local placed={}
 local function add(name,pos,kind,detail)
  if not pos or not pos.x or not pos.y or pos.x<0 or pos.x>1 or pos.y<0 or pos.y>1 then return end
  for _,v in ipairs(placed) do if v.kind==kind and ((v.x-pos.x)^2+(v.y-pos.y)^2)<.000225 then return end end
  placed[#placed+1]={kind=kind,x=pos.x,y=pos.y}
  count=count+1
  local p=landmarkPins[count]
  if not p then
   p=CreateFrame('Button',nil,canvas); p:SetSize(18,18); p:SetFrameLevel(canvas:GetFrameLevel()+15)
   p.icon=p:CreateTexture(nil,'ARTWORK'); p.icon:SetAllPoints()
   p:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText(self.landmarkName); GameTooltip:AddLine(self.landmarkDetail,1,1,1,true); GameTooltip:Show() end)
   p:SetScript('OnLeave',function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
   landmarkPins[count]=p
  end
  p.landmarkName=name or kind; p.landmarkDetail=detail or kind
  p.icon:SetTexture(({flight='Interface\\Icons\\Ability_Mount_Wyvern_01',dungeon='Interface\\Icons\\INV_Misc_Key_03',transport='Interface\\Icons\\INV_Misc_Toy_07'})[kind])
  p.x,p.y=pos.x,pos.y
  p:ClearAllPoints(); p:SetPoint('CENTER',canvas,'TOPLEFT',p.x*canvas:GetWidth(),-p.y*canvas:GetHeight()); p:Show()
 end
 local info=C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
 local refs=landmarkReference[id] or (info and landmarkReference[names[info.name]])
 for _,v in ipairs(refs or {}) do
  if (v[4]=='flight' and db.mapFlights~=false) or (v[4]=='dungeon' and db.mapDungeons~=false) or (v[4]=='transport' and db.mapTransport~=false) then
   if v[4]~='flight' or (not v[5]:find('Horde',1,true) or faction=='Horde') and (not v[5]:find('Alliance',1,true) or faction=='Alliance') then add(v[1],{x=v[2],y=v[3]},v[4],v[5]) end
  end
 end
 local nativeOK,nativeError=pcall(function()
 if db.mapFlights~=false and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
  local ok,nodes=pcall(C_TaxiMap.GetTaxiNodesForMap,id)
  if ok and type(nodes)=='table' then for _,node in pairs(nodes) do
   local atlas=(node.atlasName or ''):lower()
   local side=node.faction or node.factionGroup
   local opposite=(faction=='Horde' and (side=='Alliance' or atlas:find('alliance',1,true))) or (faction=='Alliance' and (side=='Horde' or atlas:find('horde',1,true)))
   local identified=side=='Horde' or side=='Alliance' or side=='Neutral' or atlas:find('horde',1,true) or atlas:find('alliance',1,true) or atlas:find('neutral',1,true)
   -- Unknown faction nodes are omitted rather than showing potentially hostile masters.
   if not opposite and identified then add(node.name,node.position,'flight','Flight master') end
  end end
 end
 if db.mapDungeons~=false and C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
  local ok,entries=pcall(C_EncounterJournal.GetDungeonEntrancesForMap,id)
  if ok and type(entries)=='table' then for _,entry in pairs(entries) do add(entry.name,entry.position,'dungeon','Dungeon or raid entrance') end end
 end
 if C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap and C_AreaPoiInfo.GetAreaPOIInfo then
  local ok,ids=pcall(C_AreaPoiInfo.GetAreaPOIForMap,id)
  if ok and type(ids)=='table' then for _,poiID in ipairs(ids) do
   local success,poi=pcall(C_AreaPoiInfo.GetAreaPOIInfo,id,poiID)
   if success and poi then
    local atlas=(poi.atlasName or ''):lower()
    if db.mapTransport~=false and (atlas:find('boat',1,true) or atlas:find('zeppelin',1,true) or atlas:find('transport',1,true) or atlas:find('ferry',1,true)) then add(poi.name,poi.position,'transport',poi.description or 'Transport departure') end
   end
  end end
 end
 end)
 landmarkDiagnostic='Map '..tostring(id)..', pins '..count..', canvas '..math.floor(canvas:GetWidth())..' x '..math.floor(canvas:GetHeight())
 if not nativeOK then print('Elostirion native landmarks: '..tostring(nativeError)) end

end
local landmarkDriver=CreateFrame('Frame')
local landmarkElapsed=0
landmarkDriver:SetScript('OnUpdate',function(_,dt)
 landmarkElapsed=landmarkElapsed+dt; if landmarkElapsed<.25 then return end; landmarkElapsed=0
 local ok,err=pcall(landmarkRefresh)
 if not ok then landmarkDiagnostic=tostring(err); print('Elostirion landmarks: '..tostring(err)); return end
 local canvas=WorldMapFrame and (WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas() or WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child)
 if canvas then for _,p in ipairs(landmarkPins) do if p:IsShown() then p:ClearAllPoints(); p:SetPoint('CENTER',canvas,'TOPLEFT',p.x*canvas:GetWidth(),-p.y*canvas:GetHeight()) end end end
end)
