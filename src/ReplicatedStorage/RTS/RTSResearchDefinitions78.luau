-- Additive research expansion. Stable legacy IDs retain saved references and real consumers.
local M={}
function M.apply(C)
 C.ResearchBranchOrder78={"Infantry","Archery","Cavalry","Siege","Stewardship","Fortifications","Arcana","Fieldcraft","Naval","Aviation"}
 C.ResearchBranches78={
 Infantry={Name="Infantry",Subtitle="Hold the line or break it",Icon="Sword"},
 Archery={Name="Archery",Subtitle="Positioning and sustained fire",Icon="Bow"},
 Cavalry={Name="Cavalry",Subtitle="Raiding or committed charges",Icon="Horse"},
 Siege={Name="Siege",Subtitle="Transport versus bombardment",Icon="Siege"},
 Stewardship={Name="Stewardship",Subtitle="Build, supply and reinvest",Icon="Wheat"},
 Fortifications={Name="Fortifications",Subtitle="Invest in positions worth holding",Icon="Tower"},
 Arcana={Name="Arcana",Subtitle="Concentration versus coverage",Icon="Flame"},
 Fieldcraft={Name="Fieldcraft",Subtitle="Raids, packs and medical support",Icon="Leaf"},
 Naval={Name="Naval",Subtitle="Ship designs and fleet doctrine",Icon="Anchor"},
 Aviation={Name="Aviation",Subtitle="Aerial interception and shore pressure",Icon="Wing"}}
 local layout={
 Infantry={{"InfantryWeapons1","SpearDrill"},{"InfantryArmor1","TemperedSteel"},{"ReinforcedShields","PlateHarness"},{"PikeOrder78","AssaultOrder78"}},
 Archery={{"Fletching"},{"WarArrows"},{"DrilledVolley"},{"SkirmishDrill78","VolleyLine78"},{"BodkinPractice"}},
 Cavalry={{"HorseArmor"},{"PursuitSaddles"},{"BardedMounts"},{"LightTack78","LancerOrder78"},{"Saddlecraft"}},
 Siege={{"SiegeEngineering"},{"Counterweight"},{"FieldCrews"},{"FieldCarriages78","FortressAmmunition78"},{"SiegeRigging"}},
 Stewardship={{"MasonTools"},{"MusterLogistics","CropRotation"},{"SupplyDepots","TradeRoutes"}},
 Fortifications={{"MortarBonds"},{"ArrowSlits","RepairGuild"},{"TowerDrill"},{"SiegeBracing"},{"KeepMuster2"}},
 Arcana={{"EmberLore"},{"WideEmbers78","FocusedEmbers78"}},
 Fieldcraft={{"LightFingers","FieldMedicine"},{"EscapeRoutes78","SwiftHands78"},{"Triage78","FieldOrderly78"},{"PackSignals"}},
 Naval={{"RiverPatrolPlans76","HullBracing","NetWeaving"},{"NavalGunnery76","ObsidianHulls"},{"CruiserDesign76"},{"BattleshipDesign76"},{"NavalFireControl76","NavalHullMastery76"}},
 Aviation={{"SkyHarness"},{"SkyHunters78","ShoreRaiders78"}}}
 local function add(id,name,building,cost,time,needs,description,mods)
  assert(not C.Upgrades[id],"Research ID collision "..id)
  C.Upgrades[id]={DisplayName=name,Building=building,GoldCost=cost,ResearchTime=time,RequiresUpgrades=needs,Description=description,Modifiers78=mods,Effects={},New78=true}
  table.insert(C.UpgradeOrder,id)
 end
 local function mod(units,effect,value)return{Units=units,Effect=effect,Value=value}end
 add("PikeOrder78","Pike Companies","Barracks",180,60,{"SpearDrill","InfantryArmor1"},"Commit your Spearmen to cavalry interception. Their anti-cavalry damage improves, but slower marches make flanking a real threat.",{mod({"Spearman"},"CavalryDamage",1.22),mod({"Spearman"},"MoveSpeed",.92)})
 add("AssaultOrder78","Assault Companies","Barracks",180,60,{"InfantryArmor1"},"Commit Swordsmen and Bandits to breaking screens. Higher damage comes at the cost of durability.",{mod({"Swordsman","Bandit"},"Damage",1.16),mod({"Swordsman","Bandit"},"MaxHealth",.92)})
 add("SkirmishDrill78","Skirmisher's Drill","ArcheryRange",200,65,{"WarArrows"},"Foot archers reposition faster, but lighter arrows reduce damage. Tower range hierarchy is unchanged.",{mod({"Bowman","Longbowman","Crossbowman"},"MoveSpeed",1.10),mod({"Bowman","Longbowman","Crossbowman"},"Damage",.92)})
 add("VolleyLine78","Anchored Volleys","ArcheryRange",200,65,{"WarArrows"},"Foot archers hit harder but march slower. Protect the firing line; range stays unchanged.",{mod({"Bowman","Longbowman","Crossbowman"},"Damage",1.12),mod({"Bowman","Longbowman","Crossbowman"},"MoveSpeed",.92)})
 add("LightTack78","Light Tack","Stable",220,70,{"HorseArmor"},"Melee cavalry gain mobility at the cost of health. Spears and interception still punish an unsupported raid.",{mod({"Knight","LightCavalry"},"MoveSpeed",1.10),mod({"Knight","LightCavalry"},"MaxHealth",.92)})
 add("LancerOrder78","Lancer Companies","Stable",220,70,{"PursuitSaddles"},"Melee cavalry hit harder but move slower. This does not remove their Spearman weakness.",{mod({"Knight","LightCavalry"},"Damage",1.14),mod({"Knight","LightCavalry"},"MoveSpeed",.92)})
 add("FieldCarriages78","Field Carriages","SiegeWorkshop",250,80,{"SiegeEngineering"},"Lighter siege frames travel faster but lose durability. Screening matters more.",{ {Group="Siege",Effect="MoveSpeed",Value=1.14},{Group="Siege",Effect="MaxHealth",Value=.90}})
 add("FortressAmmunition78","Fortress Ammunition","SiegeWorkshop",250,80,{"Counterweight"},"Heavier siege ammunition increases building damage but slows reloading. Unit damage and range are unchanged.",{{Group="Siege",Effect="BuildingDamage",Value=1.15},{Group="Siege",Effect="AttackSpeed",Value=.88}})
 add("WideEmbers78","Scattering Embers","Chapel",230,75,{"EmberLore"},"Wizard impacts cover more ground with less damage per target. Spread formations and ranged focus fire remain counters.",{mod({"Wizard"},"SplashRadius",1.25),mod({"Wizard"},"Damage",.88)})
 add("FocusedEmbers78","Focused Embers","Chapel",230,75,{"EmberLore"},"Wizard impacts hit harder over a smaller area. Spreading troops limits their value.",{mod({"Wizard"},"Damage",1.15),mod({"Wizard"},"SplashRadius",.80)})
 add("EscapeRoutes78","Escape Routes","Barracks",150,50,{"LightFingers"},"Thieves run faster but become more fragile. They still cannot attack units or ordinary buildings.",{mod({"Thief"},"MoveSpeed",1.12),mod({"Thief"},"MaxHealth",.85)})
 add("SwiftHands78","Swift Hands","Barracks",150,50,{"LightFingers"},"Thieves complete stealing actions faster, with slower movement as the tradeoff. Payout, cooldown and interruption rules stay intact.",{mod({"Thief"},"TheftDuration",.80),mod({"Thief"},"MoveSpeed",.94)})
 add("Triage78","Triage Stations","Hospital",200,65,{"FieldMedicine"},"Surgeons heal more per second but move slower. Combat healing locks and garrison restrictions remain.",{mod({"Surgeon"},"Heal",1.18),mod({"Surgeon"},"MoveSpeed",.92)})
 add("FieldOrderly78","Mobile Orderlies","Hospital",200,65,{"FieldMedicine"},"Surgeons reposition faster with lower healing throughput. A choice for mobile armies.",{mod({"Surgeon"},"MoveSpeed",1.12),mod({"Surgeon"},"Heal",.92)})
 add("SkyHunters78","Sky Hunters","Aviary",240,75,{"SkyHarness"},"Gryphons specialize in intercepting air targets. Damage to ground units is reduced. Anti-air structures remain effective.",{mod({"Gryphon"},"AirDamage",1.18),mod({"Gryphon"},"GroundDamage",.90)})
 add("ShoreRaiders78","Shore Raiders","Aviary",240,75,{"SkyHarness"},"Wyverns gain building damage but lose health. This does not change their targeting or make them safe from anti-air.",{mod({"Wyvern"},"BuildingDamage",1.16),mod({"Wyvern"},"MaxHealth",.90)})
 local pairsList={{"PikeOrder78","AssaultOrder78"},{"SkirmishDrill78","VolleyLine78"},{"LightTack78","LancerOrder78"},{"FieldCarriages78","FortressAmmunition78"},{"WideEmbers78","FocusedEmbers78"},{"EscapeRoutes78","SwiftHands78"},{"Triage78","FieldOrderly78"},{"SkyHunters78","ShoreRaiders78"}}
 for _,pair in pairsList do for i,id in pair do C.Upgrades[id].ExcludesUpgrades={pair[3-i]};C.Upgrades[id].Doctrine78=true end end
 C.ResearchModifierOrder78={}
 for branch,rows in layout do
  for row,ids in rows do for column,id in ids do local d=C.Upgrades[id]
   if d then d.Branch78=branch;d.Tree78={Row=row,Column=column};d.Icon78=C.ResearchBranches78[branch].Icon end
  end end
 end
 for _,id in C.UpgradeOrder do local d=C.Upgrades[id]
  assert(d.Branch78,"Research missing branch "..id)
  if d.Modifiers78 then table.insert(C.ResearchModifierOrder78,id)end
 end
 -- This is one match-long doctrine choice per pair, not persistent power progression.
 C.Research.DoctrineConfirmation78=true
end
return M