-- Exercise the actual aura group registration without a game client.
local file=assert(io.open("Core.lua"))
local source=file:read("*a")
file:close()
local section=assert(source:match("(local hotRanks=.-)previewEffects=function"))
local configure=assert((loadstring or load)("local configureHots,partyIconSize=nil,18; "..section.." return configureHots"))()
local function noop() end
function CreateFrame()
 local c={groups={},SetPoint=noop,SetFrameLevel=noop,Hide=noop,Show=noop,SetEnabled=noop}
 function c:SetUnit(unit) self.unit=unit end
 function c:AddAuraGroup(key,filter,opts)
  assert(not self.groups[key])
  self.groups[key]={filter=filter,ids=opts.candidateFilters.includeSpellIDs,limit=opts.maxFrameCount}
 end
 return c
end
anchorHots=noop
local row={partyEffects=true,dark=true,GetFrameLevel=function() return 1 end}
for _,unit in ipairs({"player","party1","party2","party3","party4"}) do
 configure(row,unit)
 assert(row.hots.unit==unit)
 local g=row.hots.groups
 local buffs,own=g.eloDruidBuffs,g.eloHot
 assert(buffs.filter=="HELPFUL" and buffs.limit==2)
 assert(own.filter=="HELPFUL|PLAYER" and own.limit==4)
 for _,id in ipairs({1126,5232,6756,5234,8907,9884,9885,21849,21850,467,782,1075,8914,9756,9910}) do
  assert(buffs.ids[id] and not own.ids[id])
 end
 for _,id in ipairs({774,8936,1243,1459}) do assert(own.ids[id] and not buffs.ids[id]) end
end
row.partyEffects=false
configure(row,"raid1")
assert(not row.hots.groups.eloDruidBuffs and row.hots.groups.eloHot.ids[774])
print("Party buff filters passed")
