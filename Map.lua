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
 panel=CreateFrame('Frame','EvergreenMapReference',WorldMapFrame,BackdropTemplateMixin and 'BackdropTemplate' or nil)
 panel:SetSize(WIDTH,420); panel:SetFrameStrata(WorldMapFrame:GetFrameStrata()); panel:SetFrameLevel(WorldMapFrame:GetFrameLevel()+1); panel:EnableMouse(false)
 local bg=panel:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.075,.065,.055,.98)
 if panel.SetBackdrop then panel:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=14}) end
 panel.title=panel:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); panel.title:SetPoint('TOPLEFT',12,-12); panel.title:SetWidth(WIDTH-24); panel.title:SetJustifyH('LEFT')
 EvergreenUI.type(panel.title,16,true)
 panel.lines={}
 for i=1,30 do
  local r=CreateFrame('Frame',nil,panel); r:SetSize(WIDTH-24,20)
  r.icon=r:CreateTexture(nil,'ARTWORK'); r.icon:SetSize(16,16); r.icon:SetPoint('LEFT',0,0)
  r.label=r:CreateFontString(nil,'OVERLAY','GameFontHighlight'); r.label:SetPoint('LEFT',0,0); r.label:SetJustifyH('LEFT'); r.label:SetShadowOffset(1,-1)
  r.skill=r:CreateFontString(nil,'OVERLAY','GameFontHighlight'); r.skill:SetPoint('RIGHT',0,0); r.skill:SetShadowOffset(1,-1)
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
  EvergreenUI.type(r.label,14,heading); EvergreenUI.type(r.skill,14,heading)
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
 if not map or not map:IsVisible() or not EvergreenDB or EvergreenDB.mapEnabled==false then if panel then panel:Hide() end; lastMap=nil; return end
 if not map.GetMapID or not C_Map or not C_Map.GetMapInfo then return end
 local id=map:GetMapID(); local info=id and C_Map.GetMapInfo(id)
 if not panel then makePanel() end
 if panel:GetFrameStrata()~=map:GetFrameStrata() then panel:SetFrameStrata(map:GetFrameStrata()) end
 if panel:GetFrameLevel()~=map:GetFrameLevel()+1 then panel:SetFrameLevel(map:GetFrameLevel()+1) end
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
