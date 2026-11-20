-- Reference balance 105. Numbers transcribed from the live Medieval Strategy 421P encyclopedia.
-- IRONVALE uses five world studs per reference distance unit (existing Archer range25 / reference5).
-- Only verified direct equivalents claim parity. Unique systems retain their roles on a 1/10 HP scale.
-- This runs BEFORE Balance Workshop overrides, so the editor remains the final source of configured values.
local D={}
local units={["Builder"]={["MaxHealth"]=10,["AttackDamage"]=0,["WalkSpeed"]=11.5,["CanAttackUnits"]=false,["CanAttackBuildings"]=false},["Swordsman"]={["MaxHealth"]=15,["AttackDamage"]=2,["AttackCooldown"]=1.5,["WalkSpeed"]=13.5},["Bowman"]={["MaxHealth"]=13,["AttackDamage"]=1,["AttackCooldown"]=1,["WalkSpeed"]=11.5},["Spearman"]={["MaxHealth"]=15,["AttackDamage"]=1,["AttackCooldown"]=1,["WalkSpeed"]=13},["Crossbowman"]={["MaxHealth"]=15,["AttackDamage"]=4,["AttackCooldown"]=2,["WalkSpeed"]=11.5},["Longbowman"]={["MaxHealth"]=15,["AttackDamage"]=2.5,["AttackCooldown"]=3,["WalkSpeed"]=11.5},["Wizard"]={["MaxHealth"]=20,["AttackDamage"]=4,["AttackCooldown"]=2,["WalkSpeed"]=11.5},["Shieldman"]={["MaxHealth"]=50,["AttackDamage"]=0,["WalkSpeed"]=14,["CanAttackUnits"]=false,["CanAttackBuildings"]=false},["King"]={["MaxHealth"]=60,["AttackDamage"]=0,["AttackCooldown"]=1,["WalkSpeed"]=12,["CanAttackUnits"]=false,["CanAttackBuildings"]=false},["Repairman"]={["MaxHealth"]=20,["WalkSpeed"]=11.5},["Knight"]={["MaxHealth"]=30,["AttackDamage"]=2.5,["AttackCooldown"]=1.5},["Ballista"]={["MaxHealth"]=30,["AttackDamage"]=15,["AttackCooldown"]=3,["WalkSpeed"]=6.5},["Catapult"]={["MaxHealth"]=30,["AttackDamage"]=8,["AttackCooldown"]=3,["WalkSpeed"]=6.5},["Trebuchet"]={["MaxHealth"]=50,["AttackDamage"]=30,["AttackCooldown"]=6,["WalkSpeed"]=6.5},["BatteringRam"]={["MaxHealth"]=240,["AttackDamage"]=10,["AttackCooldown"]=5,["WalkSpeed"]=6.5},["Thief"]={["MaxHealth"]=13,["WalkSpeed"]=17.5}}
local buildings={["Castle"]={["MaxHealth"]=250,["Damage"]=10,["AttackCooldown"]=1.5},["WallTower"]={["MaxHealth"]=100,["WallMaxHealth"]=100,["Damage"]=1,["AttackCooldown"]=1.5},["Watchtower"]={["MaxHealth"]=50,["Damage"]=8,["AttackCooldown"]=2},["Outpost"]={["MaxHealth"]=200,["Damage"]=10,["AttackCooldown"]=1.5},["Barracks"]={["MaxHealth"]=35},["House"]={["MaxHealth"]=35}}
local function scaled(t,keys,factor)
 for _,key in keys do if type(t[key])=="number"then t[key]*=factor end end
end
function D.apply(C)
 if C.ReferenceBalance105 then return end
 C.ReferenceBalance105={Version="421P",Date="2026-10-29",WorldScale=5,ExtensionHealthScale=.1,TimingStatus="Attack intervals verified. Opening queues observed without frame-precise timing; construction, full recruitment and research parity remain unverified."}
 for _,u in C.Units do
  scaled(u,{"MaxHealth","AttackDamage","HealPerSecond","RepairPerSecond"},.1)
  for key,value in u.BonusDamage or {} do u.BonusDamage[key]=value*.1 end
 end
 for _,b in C.Buildings do scaled(b,{"MaxHealth","WallMaxHealth","Damage","HealPerSecond","HealingPerSecond"},.1)end
 scaled(C.Castle,{"MaxHealth","Damage"},.1)
 for id,values in units do local u=assert(C.Units[id],id)for key,value in values do u[key]=value end end
 for id,values in buildings do local b=id=="Castle"and C.Castle or assert(C.Buildings[id],id)for key,value in values do b[key]=value end end
 -- These reference siege attacks already express their building damage; do not add the old large flat siege bonuses.
 C.Units.Trebuchet.BonusDamage={};C.Units.Trebuchet.BuildingDamageMultiplier=1
 C.Units.BatteringRam.BonusDamage={};C.Units.BatteringRam.BuildingDamageMultiplier=1
 -- The cavalry Knight keeps its established mounted travel speed; the reference Knight is unmounted.
 -- Bandit remains a fighting raider; the reference's non-combat Bandit maps to our Thief.
 C.Units.Bandit.MaxHealth=13
 C.Buildings.LinkedWall.MaxHealth=C.Buildings.WallTower.WallMaxHealth
 for _,levels in C.BuildingLevels do for _,level in levels do
  scaled(level,{"HP","Damage"},.1)
  level.Summary=string.format("+%g HP%s; %s",level.HP or 0,level.Damage and string.format(", +%g damage",level.Damage)or"",level.Income and string.format("%g gold/min; final level",level.Income*60)or level.Production and string.format("+%g%% recruitment; developed level-II architecture",level.Production*100)or level.Housing and string.format("+%g housing; developed level-II architecture",level.Housing)or"Developed level-II architecture")
 end end
 for _,spell in C.Spells do scaled(spell,{"Damage","BuildingDamage","Heal","HealPerSecond"},.1)end
 C.Spells.Lightning.Description="0.9s warning, then 8.5 splash damage in a small area. Spread or move; no building damage."
 C.Spells.Meteor.Description="2.5s warning. Up to 14 splash damage, falling to 35% at the edge; buildings take 7. Leave the warning zone."
 C.Spells.HealingAura.Description="Eight-second allied healing zone: 0.6 HP/s, halved under fire. Overlapping zones do not add healing; no buildings."
 C.Spells.Mending.Description="Restore up to 3.2 HP to friendly troops outside combat. No buildings; each troop resists another heal for 8s."
 C.Repair.BuilderRate=.5;C.Repair.RepairmanRate=1;C.Repair.GoldPerHP=.8
 C.Units.Repairman.RepairPerSecond=1;C.Units.Repairman.RepairGoldPerHealth=.8
 C.Units.Repairman.Tooltip="Repairs at 1 HP/s for 0.8 gold/HP after 10 seconds without damage. Four maximum. Linked walls require 30 active seconds; workers cannot accelerate them."
 C.Units.Builder.Tooltip="Constructs nearby eligible sites and repairs at 0.5 HP/s after 10 seconds without damage. Construction26, repair7 studs; respects deliberate orders."
 C.Theft.Damage*=.1
 C.Buildings.Keep.MusterHealthBonus=50
 C.Upgrades.KeepMuster2.Description="Keep gains 50 maximum health, a reinforced upper storey, and improves nearby production support from +15% to +25%."
 for id,r in C.SpecialistResearch do
  if r.Effect=="CavalryBonus"or r.Effect=="ArmoredBonus"then r.Value*=.1
   r.Description=string.format("+%g damage against %s before resistance; existing counters remain.",r.Value,r.Effect=="CavalryBonus"and"cavalry"or"armored targets")
   if C.Upgrades[id]then C.Upgrades[id].Description=r.Description end
  end
 end
 C.Expansion.TrapDamage=1.8;C.Expansion.TrapCavalryBonus=1.5
 C.Expansion.LavaBoatDamagePerSecond=4;C.Expansion.LavaGroundDamagePerSecond=3
 C.Units.Shieldman.Tooltip="Passive shield carrier: 50 HP; takes 22% direct melee/ranged damage and 150% splash. Cannot attack. Protect from Wizards and splash siege."
 C.Units.Shieldman.Role="Passive direct-damage tank";C.UnitRoles.Shieldman.Role=C.Units.Shieldman.Role
 C.Units.King.Tooltip="Non-attacking royal support.60 HP; keep him alive and deployed to activate your chosen covenant's aura."
 C.Units.Trebuchet.Tooltip="Deployed building-only siege.50 HP,30 base building damage,6s reload; range43, minimum18. Protect from raids."
 C.Units.BatteringRam.Tooltip="Durable close-range building-only siege.240 HP,10 base damage every5s. Slow and vulnerable without an escort."
 C.Buildings.WizardTower.Description=string.format("%g HP splash defense: %g damage every%gs; range%g. Fragile against siege and coordinated attacks.",C.Buildings.WizardTower.MaxHealth,C.Buildings.WizardTower.Damage,C.Buildings.WizardTower.AttackCooldown,C.Buildings.WizardTower.AttackRange)
 C.Upgrades.MortarBonds.Description="+18% maximum defensive health, preserving health percentage. Wizard Towers retain their configured base health."
 C.Version="10.2.105"
end
return D
