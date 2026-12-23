-- Loads the whole addon against a stand-in for the game and logs in with settings
-- saved by different versions. Run from the repository root: lua5.1 tests/saved_settings.lua
local handlers={}
local function widget()
 local w={}
 return setmetatable(w,{__index=function(t,key)
  if type(key)~="string" then return nil end
  if key=="text" or key=="Text" or key=="Left" or key=="Middle" or key=="Right" or key=="Button" then local child=widget(); rawset(t,key,child); return child end
  if key=="SetScript" or key=="HookScript" then
   return function(self,event,fn) if event=="OnEvent" and fn then handlers[#handlers+1]={frame=self,fn=fn} end end
  end
  if key=="GetText" or key=="GetName" then return function() return "" end end
  if key=="GetFont" then return function() return "font",12,"" end end
  if key=="GetParent" then return function() return widget() end end
  if key:match("^Get") then return function() return 1 end end
  if key:match("^Create") then return function() return widget() end end
  if key:match("^Is") then return function() return false end end
  if key:match("^%u") then return function() end end
 end})
end
local function login(saved)
 handlers={}
 local env=setmetatable({},{__index=function(_,key)
  if key=="EvergreenUI" or key=="EvergreenDB" or key=="EvergreenAbilityDB" or key:match("^Evergreen") or key:match("^LibQuestie") then return nil end
  if _G[key]~=nil then return _G[key] end
  if key:match("^UIDropDownMenu_") or key=="print" then return function() end end
  if key=="UIParent" or key=="Minimap" or key=="GameTooltip" or key:match("Frame$") then return widget() end
 end})
 env._G=env
 env.CreateFrame=function(_,name,parent)
  local w=widget()
  w.GetParent=function() return parent or widget() end
  if name then w.GetName=function() return name end end
  if name then
   env[name]=w
   for _,part in ipairs({"Left","Middle","Right","Text","Button"}) do env[name..part]=w[part] end
  end
  return w
 end
 env.hooksecurefunc=function() end
 env.InCombatLockdown=function() return false end
 env.UnitClass=function() return "Druid","DRUID",11 end
 env.UnitName=function() return "Test" end
 env.UnitExists=function() return false end
 env.UnitLevel=function() return 20 end
 env.IsInRaid=function() return false end
 env.IsInGroup=function() return false end
 env.GetNumGroupMembers=function() return 0 end
 env.print=function() end
 env.SlashCmdList={}
 env.UISpecialFrames={}
 env.C_AddOns={GetAddOnMetadata=function() return "test" end,IsAddOnLoaded=function() return false end}
 env.C_Timer={After=function() end,NewTicker=function() return widget() end}
 env.STANDARD_TEXT_FONT="font"
 env.RegisterStateDriver=function() end
 env.UnregisterStateDriver=function() end
 env.GetCVar=function() return "1" end
 env.SetCVar=function() end
 
 env.CreateColor=function() return widget() end
 env.wipe=function(t) for k in pairs(t) do t[k]=nil end; return t end
 env.date=os.date; env.time=os.time; env.GetTime=os.clock
 if saved then
  local chunk=assert(loadstring(saved)); setfenv(chunk,env); chunk()
 end
 for line in io.lines("Evergreen.toc") do
  local file=line:gsub("\r",""):match("^([%w_]+%.lua)$")
  if file then local chunk=assert(loadfile(file)); setfenv(chunk,env); chunk() end
 end
 local errors={}
 for _,h in ipairs(handlers) do
  local ok,err=pcall(h.fn,h.frame,"PLAYER_LOGIN")
  if not ok then errors[#errors+1]=err end
 end
 return env.EvergreenDB,errors,env
end
local cases={
 {"new character",nil,true},
 {"Elostirion, moved by the updater","EvergreenDB={enabled=true,mapEnabled=true,questSparkles=false,inventoryScale='11:4',gearMode='dungeon',bankCounts={[2589]=40}}",true},
 {"1.0.3, as it came","EvergreenDB={enabled=false,nameplatesEnabled=false,questSparkles=true,frameWidths101=true,inventoryScale='11:4',gearMode='dungeon',bankCounts={[2589]=40}}",true},
 {"1.0.3 with group frames turned on","EvergreenDB={enabled=true,nameplatesEnabled=false,frameWidths101=true}",false},
 {"1.0.3 with nameplates turned on","EvergreenDB={enabled=false,nameplatesEnabled=true,frameWidths101=true}",false},
 {"2.0 build","EvergreenDB={enabled=true,replacePlayerFrame=true,squareMinimap=true,frameWidths101=true}",false},
 {"2.0 build, nothing turned on","EvergreenDB={enabled=false,replacePlayerFrame=false,frameWidths101=true}",false},
 {"dev.55, normal look off","EvergreenDB={enabled=false,replacePlayerFrame=false,normalLook=false}",false},
 {"dev.55, normal look on","EvergreenDB={enabled=false,replacePlayerFrame=false,normalLook=true}",true},
}
for _,case in ipairs(cases) do
 local db,errors,env=login(case[2])
 assert(not errors[1],case[1]..": "..tostring(errors[1]))
 assert(db and db.normalLook==case[3],case[1]..": normal look is "..tostring(db and db.normalLook))
 if case[2] and case[2]:find("bankCounts") then
  assert(db.bankCounts[2589]==40 and db.inventoryScale=="11:4" and db.gearMode=="dungeon",case[1]..": lost settings")
  assert(env.EvergreenWeights[db.inventoryScale],case[1]..": the chosen specialization is gone")
 end
 if db.normalLook then for key in pairs(env.EvergreenKit.lookKeys) do assert(not env.EvergreenKit.look(key),case[1]..": "..key) end end
end
print("Saved settings checks passed")
