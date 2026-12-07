-- Original heuristic models; not simulation-derived. Units are item-stat units.
local models={
 melee={Strength=1,Agility=.65,Ap=.5,MeleeDps=7,HitRating=1.2,CritRating=1.1,HasteRating=.9,ExpertiseRating=1,ArmorPenetration=.5},
 rogue={Strength=.5,Agility=1,Ap=.5,MeleeDps=7,HitRating=1.3,CritRating=1.1,HasteRating=1,ExpertiseRating=1,ArmorPenetration=.6},
 ranged={Agility=1,Intellect=.25,Rap=.5,Ap=.15,RangedDps=7,HitRating=1.2,CritRating=1.1,HasteRating=.8,ArmorPenetration=.5},
 caster={Intellect=.65,Spirit=.2,SpellDamage=1,SpellHitRating=1.4,SpellCritRating=.8,SpellHasteRating=1,SpellPenetration=.1},
 healer={Intellect=1,Spirit=.8,Healing=1.3,SpellDamage=.15,Mp5=2,SpellCritRating=.7,SpellHasteRating=.8},
 tank={Strength=.7,Agility=.8,Ap=.35,MeleeDps=4,HitRating=.8,ExpertiseRating=.8,DefenseRating=1.2,DodgeRating=1.3,ParryRating=1.1,BlockRating=.9,BlockValue=.3,Armor=.08},
 bear={Strength=.7,Agility=1,Ap=.35,FeralAp=.35,MeleeDps=4,HitRating=.8,ExpertiseRating=.8,DefenseRating=.6,DodgeRating=1.3,Armor=.1}
}
local roles={
 {11,1,"Balance","caster",{Spirit=.5}}, {11,2,"Feral (Damage)","rogue",{Strength=1,FeralAp=.5}}, {11,3,"Feral (Tank)","bear",{}}, {11,4,"Restoration","healer",{Spirit=1}},
 {3,1,"Beast Mastery","ranged",{HasteRating=1}}, {3,2,"Marksmanship","ranged",{Rap=.65}}, {3,3,"Survival","ranged",{Agility=1.2}},
 {8,1,"Arcane","caster",{Intellect=1,Mp5=.8}}, {8,2,"Fire","caster",{SpellCritRating=1.2}}, {8,3,"Frost","caster",{SpellCritRating=.9}},
 {2,1,"Holy","healer",{SpellCritRating=1.1,Spirit=.3}}, {2,2,"Protection","tank",{SpellDamage=.6,Intellect=.4}}, {2,3,"Retribution","melee",{SpellDamage=.3,Intellect=.3}},
 {5,1,"Discipline","healer",{Intellect=1.1}}, {5,2,"Holy","healer",{Spirit=1}}, {5,3,"Shadow","caster",{Spirit=.6}},
 {4,1,"Assassination","rogue",{HasteRating=1.1}}, {4,2,"Combat","rogue",{ExpertiseRating=1.2}}, {4,3,"Subtlety","rogue",{CritRating=1.3}},
 {7,1,"Elemental","caster",{SpellCritRating=1.1}}, {7,2,"Enhancement","melee",{Agility=.8,SpellDamage=.35,Intellect=.4}}, {7,3,"Restoration","healer",{Mp5=2.4}},
 {9,1,"Affliction","caster",{SpellCritRating=.5}}, {9,2,"Demonology","caster",{Stamina=.4}}, {9,3,"Destruction","caster",{SpellCritRating=1.2}},
 {1,1,"Arms","melee",{ArmorPenetration=.8}}, {1,2,"Fury","melee",{CritRating=1.3}}, {1,3,"Protection","tank",{}}
}
ElostirionWeights={}
for _,r in ipairs(roles) do
 local profiles={}
 for _,mode in ipairs({"solo","dungeon","raid"}) do
  local w={}
  for k,v in pairs(models[r[4]]) do w[k]=v end
  for k,v in pairs(r[5]) do w[k]=v end
  local tank=r[4]=="tank" or r[4]=="bear"
  local healer=r[4]=="healer"
  local mana=healer or r[4]=="caster" or r[1]==2 or r[1]==3 or r[1]==7
  w.Stamina=(w.Stamina or 0)+(tank and 1 or (mode=="solo" and .6 or mode=="dungeon" and .3 or .15))
  if tank then
   local defense=mode=="solo" and .55 or mode=="dungeon" and 1 or 1.25
   for _,k in ipairs({"Armor","DefenseRating","DodgeRating","ParryRating","BlockRating","BlockValue"}) do if w[k] then w[k]=w[k]*defense end end
   w.MeleeDps=mode=="solo" and 7 or mode=="dungeon" and 5 or 4
  elseif not healer then
   local accuracy=mode=="solo" and .65 or mode=="dungeon" and .85 or 1
   for _,k in ipairs({"HitRating","SpellHitRating","ExpertiseRating"}) do if w[k] then w[k]=w[k]*accuracy end end
  elseif mode=="solo" then
   w.SpellDamage=1.2; w.Healing=.4; w.SpellHitRating=.7
  end
  if mana then
   w.Spirit=(w.Spirit or .1)+(mode=="solo" and .35 or 0)
   w.Mp5=w.Mp5 or (mode=="solo" and 1 or .7)
   w.Mana=(w.Intellect or 0)/15
  end
  w.Health=w.Stamina/10
  w.Armor=w.Armor or (mode=="solo" and .025 or .01)
  w.Hp5=mode=="solo" and .5 or .1
  profiles[mode]=w
 end
 ElostirionWeights[r[1]..":"..r[2]]={class=r[1],id=r[2],name=r[3],profiles=profiles,weights=profiles.solo}
end
