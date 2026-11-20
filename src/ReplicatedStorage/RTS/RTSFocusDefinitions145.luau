-- Research changes capabilities. Stable IDs preserve old references and prerequisites.
local D={}
function D.apply(C)
 C.FocusResearch145={Tick=.25,ActorsPerTick=24,MaximumExtraTargets=3,SlowMultiplier=.72,SlowImmunity=3,WardFraction=.2,WardRecovery=12,EffectBudget=18}
 local foot={"Swordsman","Bandit","Commander"};local spears={"Spearman","Halberdier"}
 local infantry={"Swordsman","Bandit","Commander","Spearman","Halberdier","Shieldman"}
 local bows={"Bowman","Longbowman"};local cavalry={"Knight","LightCavalry"}
 local defenses={"Castle","Keep","WallTower","Watchtower","SentryTower","Outpost","WizardTower","SkywardTower","LinkedWall"}
 local arrows={"Castle","Keep","WallTower","Watchtower","SentryTower","Outpost","SkywardTower"}
 local function set(id,name,kinds,effect,description,icon,buildings)
  local r=assert(C.Upgrades[id],id)
  r.DisplayName=name;r.Description=description;r.Effects={};r.Modifiers78=nil
  r.Focus145={Kinds=kinds,Buildings=buildings==true,Effect=effect};r.Icon78=icon or r.Icon78
  r.ResearchTime=0
  local names={};for _,kind in kinds do local def=C.Units[kind]or C.Buildings[kind]or(kind=="Castle"and C.Castle);names[#names+1]=kind=="@Sea"and"All boats"or kind=="@ArmedSea"and"Armed ships"or def and def.DisplayName or kind end
  r.Eligible=#names>0 and table.concat(names,", ")or nil
  if C.SpecialistResearch then C.SpecialistResearch[id]=nil end
  return r
 end
 local function hit(mode,values)
  local x={Trigger="Hit",Mode=mode,Cooldown=6,Duration=3,Fraction=.5,Radius=6,Targets=2}
  for k,v in values or{}do x[k]=v end;return x
 end
 local function ward(values)
  local x={Trigger="Defense",Mode="Ward",Cooldown=12,Duration=4,Fraction=.2}
  for k,v in values or{}do x[k]=v end;return x
 end
 local function aura(mode,values)
  local x={Trigger="Aura",Mode=mode,Cooldown=8,Radius=10,Targets=2,Fraction=.12,Duration=5}
  for k,v in values or{}do x[k]=v end;return x
 end
 set("InfantryWeapons1","Sweeping Blades",foot,hit("Cleave",{Fraction=.45,Radius=4,Targets=2}),"Sword infantry sweep two nearby ground enemies on a strike, once every 6 seconds. The sweep is splash damage; spread out to limit it.","Sword")
 set("SpearDrill","Frost-Tipped Spears",spears,hit("Frost",{Duration=1.5,MountedOnly=true,Cooldown=5}),"A spear hit chills cavalry for 1.5 seconds. A 3-second resistance window prevents permanent slowing. Attacks remain usable.","Frost")
 set("InfantryArmor1","Runic Guard",infantry,ward(),"A runic guard absorbs part of the first direct hit, up to 20% maximum HP, then needs 12 seconds to recover. Splash bypasses the guard.","Ward")
 set("TemperedSteel","Searing Edges",foot,hit("Fire",{Fraction=.65,Duration=4,Cooldown=6}),"Sword hits ignite a ground enemy for four seconds. Fire refreshes rather than stacking; splash and ordinary attacks remain separate.","Flame")
 set("ReinforcedShields","Thorned Bucklers",{"Shieldman"},{Trigger="Defense",Mode="Reflect",Fraction=.4,Cooldown=3,Radius=7},"Shieldmen return a thorn strike to a nearby melee attacker. Ranged fire and splash do not trigger retaliation; retaliation cannot trigger itself.","Leaf")
 set("PlateHarness","Guardian Formation",{"Shieldman","Commander"},aura("Ward",{Radius=6,Targets=2,Cooldown=12}),"Shieldmen and Commanders place a temporary one-hit ward on two nearby comrades. Wards do not stack or protect against splash.","Ward")
 set("PikeOrder78","Thunder Pikes",spears,hit("Lightning",{MountedOnly=true,Fraction=.5,Targets=2,Radius=6}),"Striking cavalry sends lightning to two nearby visible ground enemies. Solid cover stops the arcs. Exclusive with Reaping Blades.","Lightning")
 set("AssaultOrder78","Reaping Blades",foot,hit("Cleave",{Fraction=.7,Radius=5,Targets=3,Cooldown=8}),"A heavy sweep strikes three nearby ground enemies for splash damage, once every eight seconds. Exclusive with Thunder Pikes.","Sword")
 set("Fletching","Barbed Projectiles",{"Bowman","Longbowman","Crossbowman"},hit("Bleed",{Fraction=.45,Duration=3,Cooldown=5}),"A barbed hit causes a three-second bleed. Another application refreshes the wound; direct resistance still applies. Opens the ammunition branches.","Bow")
 set("DrilledVolley","Stormstring Longbows",{"Longbowman"},hit("Lightning",{Every=3,Fraction=.55,Targets=2,Radius=7,Cooldown=6}),"Every third eligible Longbow hit can arc to two nearby visible enemies. It does not extend the bow's initial attack range.","Lightning")
 set("SkirmishDrill78","Frost Arrows",bows,hit("Frost",{Duration=1.6,Cooldown=5}),"Bowmen and Longbowmen chill a struck ground troop. The target gains resistance afterward. Choose frost control or poison arrows for the match.","Frost")
 set("VolleyLine78","Venom Arrows",bows,hit("Poison",{Fraction=.85,Duration=4,Cooldown=5}),"Bowmen and Longbowmen poison a ground troop for four seconds. Poison refreshes without stacking. Choose this or Frost Arrows.","Poison")
 -- The proven crossbow fire/penetration handlers remain the consumers of these IDs.
 for _,id in {"WarArrows","BodkinPractice"}do C.Upgrades[id].Focus145={Capability="Crossbow142"}end
 set("HorseArmor","Runic Barding",{"Knight","LightCavalry","MountedArcher"},ward({RangedOnly=true,Cooldown=14}),"Mounted troops carry a ward against the first direct ranged hit. Splash and spear attacks bypass it; the ward needs 14 seconds to recover.","Ward")
 set("PursuitSaddles","Frost Charge",cavalry,hit("Charge",{Travel=8,Fraction=.65,Duration=1.5,Cooldown=8}),"After riding at least eight studs, the next melee hit delivers a frost charge: an extra impact and a brief chill. Repeating attack orders cannot recharge it.","Frost")
 set("BardedMounts","Crescent Lances",cavalry,hit("Cleave",{Fraction=.55,Radius=4,Targets=2,Cooldown=7}),"Cavalry lance sweeps catch two adjacent ground troops. It rewards a supported charge; spears and wide formations remain counters.","Horse")
 set("LightTack78","Glacial Spurs",cavalry,hit("Frost",{Travel=8,Duration=2,Cooldown=7}),"A moving cavalry strike leaves its ground target chilled for two seconds. It requires eight studs of real travel between triggers.","Frost")
 set("LancerOrder78","Storm Lances",cavalry,hit("Lightning",{Fraction=.55,Radius=6,Targets=2,Cooldown=8}),"Cavalry hits release short lightning chains against tightly packed ground troops. Choose this or Glacial Spurs.","Lightning")
 set("Saddlecraft","Venom Riders",{"MountedArcher"},hit("Poison",{Fraction=.8,Duration=4,Cooldown=5}),"Mounted Archers poison struck ground troops. The poison does not stack; withdrawing and cleansing can answer a raid.","Poison")
 set("SiegeEngineering","Burning Pitch",{"BatteringRam","Ballista","Catapult","Trebuchet"},hit("Fire",{BuildingOnly=true,Fraction=.6,Duration=4,Cooldown=6}),"Siege impacts leave burning pitch on the struck building. It burns for four seconds and cannot stack into an unlimited fire.","Flame")
 set("Counterweight","Earthshaker Stones",{"Catapult","Trebuchet"},hit("Quake",{Fraction=.4,Radius=7,Targets=3,Cooldown=10,Duration=1.5}),"A siege impact sends a short shockwave through up to three nearby ground troops. It deals splash damage and briefly chills their movement; cover blocks it.","Siege")
 set("FieldCrews","Siege Wards",{"BatteringRam","Ballista","Catapult","Trebuchet"},ward({Cooldown=18}),"Siege crews carry a one-hit runic ward against direct attacks. Splash bypasses it; exposed siege still needs screening.","Ward")
 set("FieldCarriages78","Smoke-Shrouded Engines",{"BatteringRam","Ballista","Catapult","Trebuchet"},ward({RangedOnly=true,Cooldown=12,Element="Smoke"}),"A smoke charge absorbs part of the first direct ranged hit and visibly dissipates. It does not hide the engine from fog-of-war or block melee.","Smoke")
 set("FortressAmmunition78","Plague Stones",{"Catapult","Trebuchet"},hit("PoisonCloud",{Fraction=.65,Duration=4,Radius=6,Targets=3,Cooldown=10}),"A siege impact poisons up to three nearby visible ground troops. The cloud cannot poison buildings, ships or aircraft.","Poison")
 set("SiegeRigging","Scorpion Rails",{"Ballista"},hit("Pierce",{Fraction=.6,Radius=12,Targets=2,Cooldown=6}),"Ballista bolts can pierce two additional visible ground troops in a narrow line behind their victim. Solid cover stops the bolt.","Siege")
 set("MasonTools","Runic Foundations",{"Builder"},aura("Foundation",{Radius=12,Targets=1,Cooldown=3,Fraction=.12}),"A working Builder inscribes a one-use ward on nearby owned construction. Each site can receive it only once; it never replaces active construction work.","Ward")
 set("MusterLogistics","Marshalling Wards",{"Barracks","ArcheryRange","Stable","SiegeWorkshop","TrebuchetWorkshop"},aura("RecruitWard",{Radius=12,Targets=2,Cooldown=5}),"Completed production buildings fit nearby troops with a short-lived one-use ward. Each troop receives the equipment only once per life.","Ward",true)
 set("SupplyDepots","Safe Houses",{"House"},aura("Cleanse",{Radius=9,Targets=2,Quiet=true}),"Houses become recovery points: two nearby troops out of combat can have research poison, fire, bleed and frost cleansed every eight seconds.","Leaf",true)
 set("CropRotation","Harvest Sanctuaries",{"Farm"},aura("Heal",{Radius=10,Targets=2,Fraction=.1,Quiet=true}),"Farms become small recovery positions, healing two nearby wounded troops out of combat every eight seconds. Base Farm income stays unchanged.","Wheat",true)
 C.Upgrades.CropRotation.Effects.FarmIncomeMultiplier=1
 set("TradeRoutes","Emergency Withdrawal",{}, {Trigger="Capability",Mode="InvestmentRefund"},"Market investments can be cancelled for the full original principal. Cancelled contracts earn no profit; maturity still pays the normal return.","Wheat")
 set("MortarBonds","Thorned Masonry",defenses,{Trigger="Defense",Mode="Reflect",Fraction=.35,Cooldown=4,Radius=7},"Fortifications retaliate against nearby melee attackers with a thorn strike. Ranged siege and splash do not trigger it.","Leaf",true)
 set("ArrowSlits","Venom Batteries",arrows,hit("Poison",{Fraction=.5,Duration=4,Cooldown=6}),"Arrow defenses poison a struck ground troop. This does not give a tower permission to attack a target it normally cannot hit.","Poison",true)
 set("RepairGuild","Wardwrights",{"Repairman"},aura("RepairWard",{Radius=9,Targets=1,Cooldown=12,Fraction=.1}),"An actively repairing Repairman can ward a nearby owned building. The ten-second damage lock, worker cap and thirty-second wall work remain unchanged.","Ward")
 set("TowerDrill","Storm Batteries",arrows,hit("Lightning",{Fraction=.45,Radius=6,Targets=2,Cooldown=8,SameLayer=true}),"Tower hits can arc to two nearby visible enemies on the same movement layer. Existing attack range and targeting permissions remain in force.","Lightning",true)
 set("SiegeBracing","Siegebreaker Runes",defenses,ward({SiegeOnly=true,Cooldown=20,Fraction=.12}),"A defensive rune absorbs part of one siege hit, then needs twenty seconds to recover. Splash bypasses the rune; a screened bombardment remains effective.","Ward",true)
 set("KeepMuster2","Sanctuary Muster",{"Keep"},aura("Heal",{Radius=18,Targets=3,Fraction=.12,Quiet=true}),"The Keep becomes an out-of-combat recovery point for three nearby troops. Retains its existing Fortified Muster health, architecture and production-support role.","Tower",true)
 set("EmberLore","Living Embers",{"Wizard"},hit("Fire",{Fraction=.55,Duration=4,Cooldown=5}),"A Wizard impact leaves a four-second flame on a struck ground troop. It is an actual burning effect rather than a cavalry damage statistic.","Flame")
 set("WideEmbers78","Wildfire Codex",{"Wizard"},hit("FireCloud",{Fraction=.6,Radius=6,Targets=3,Duration=4,Cooldown=8}),"Wizard impacts spread fire to three nearby ground troops. Choose this, Storm Codex or Winter Codex for the match.","Flame")
 set("FocusedEmbers78","Storm Codex",{"Wizard"},hit("Lightning",{Fraction=.7,Radius=8,Targets=2,Cooldown=7}),"Wizard impacts fork lightning into two nearby visible ground troops. Choose this, Wildfire Codex or Winter Codex.","Lightning")
 set("LightFingers","Poisoned Granaries",{"Thief"},hit("Sabotage",{Duration=12,Cooldown=12,BuildingOnly=true}),"After a successful theft, that Farm's harvest is interrupted for twelve seconds. Theft still needs its normal channel and shared Farm cooldown.","Poison")
 set("EscapeRoutes78","Smoke Purses",{"Thief"},hit("SelfWard",{Duration=5,Cooldown=12,BuildingOnly=true,Element="Smoke"}),"A successful theft arms a five-second smoke ward for the escaping Thief. It blocks part of one direct hit, without granting invisibility.","Smoke")
 set("SwiftHands78","Arsonist's Purse",{"Thief"},hit("Fire",{Fraction=.6,Duration=5,Cooldown=12,BuildingOnly=true}),"A successful theft also ignites the robbed Farm. Choose arson or the escaping smoke ward; Thieves still cannot attack other buildings.","Flame")
 set("FieldMedicine","Purifying Salves",{"Surgeon"},aura("Cleanse",{Radius=10,Targets=2}),"Surgeons cleanse research poison, bleed, fire and frost from two nearby comrades every eight seconds. It does not remove Bola immobilization.","Leaf")
 set("Triage78","Sanctuary Pulse",{"Surgeon"},aura("Heal",{Radius=12,Targets=3,Fraction=.15,Quiet=true}),"Surgeons release a recovery pulse for three nearby wounded allies out of combat. It cannot sustain invulnerable troops during an ongoing fight.","Ward")
 set("FieldOrderly78","Guardian Orderlies",{"Surgeon"},aura("Ward",{Radius=10,Targets=2,Cooldown=12}),"Surgeons give two nearby comrades a brief one-hit ward. This is a protection doctrine rather than a movement-speed percentage.","Ward")
 set("PackSignals","Venom Darts",{"BeastTamer"},hit("Poison",{Fraction=3,Duration=4,Cooldown=6}),"The Beast Tamer's marking dart also poisons its ground victim. Pack size, mark priority and leash rules remain unchanged.","Poison")
 set("HullBracing","Runic Hulls",{"@Sea"},ward({Cooldown=15}),"Every boat carries a temporary ward against one direct hit. It recharges in fifteen seconds, while splash and boarding pressure remain practical answers.","Ward")
 set("NetWeaving","Frost Nets",{"FishingBoat"},{Trigger="Defense",Mode="Snare",Duration=2,Cooldown=10,Radius=9},"A Fishing Skiff attacked at close range casts a frost net on the attacking ship. It slows rather than immobilizes, and does not turn skiffs into warships.","Frost")
 set("NavalFireControl76","Stormshot Doctrine",{"@ArmedSea"},hit("Lightning",{Fraction=.55,Radius=8,Targets=2,Cooldown=9,SameLayer=true}),"Armed ships release lightning chains into two nearby visible ships after a hit. Initial weapon ranges remain unchanged. Exclusive with Fleet Aegis.","Lightning")
 set("NavalHullMastery76","Fleet Aegis",{"@Sea"},aura("Ward",{Radius=10,Targets=2,Cooldown=15,SeaOnly=true}),"Ships project short-lived wards to two nearby friendly vessels. Wards never stack; spread or overwhelm the fleet. Exclusive with Stormshot Doctrine.","Ward")
 set("SkyHarness","Skyward Runes",{"Gryphon","Wyvern"},ward({RangedOnly=true,Cooldown=16}),"Flying units carry one rechargeable ward against a direct ranged hit. Splash and sustained anti-air fire remain effective.","Ward")
 set("SkyHunters78","Tempest Hunters",{"Gryphon"},hit("Lightning",{Fraction=.6,Radius=7,Targets=2,Cooldown=8,AirOnly=true,SameLayer=true}),"Gryphon hits on aircraft arc into nearby visible aircraft. It cannot use this ability to bypass ground targeting restrictions.","Lightning")
 set("ShoreRaiders78","Dragonfire Raiders",{"Wyvern"},hit("Fire",{Fraction=.7,Duration=4,Cooldown=7,GroundOrBuilding=true}),"Wyvern attacks ignite ground troops or buildings. Fire refreshes without stacking, while anti-air towers remain a counter.","Flame")
 local function add(id,name,kinds,effect,desc,branch,row,column,needs,icon,building)
  C.Upgrades[id]={DisplayName=name,Building=building or"Blacksmith",GoldCost=180,ResearchTime=0,RequiresUpgrades=needs or{},Branch78=branch,Tree78={Row=row,Column=column},Effects={}}
  C.UpgradeOrder[#C.UpgradeOrder+1]=id;set(id,name,kinds,effect,desc,icon)
 end
 add("WinterCodex145","Winter Codex",{"Wizard"},hit("FrostCloud",{Radius=6,Targets=3,Duration=2,Cooldown=8}),"Wizard impacts chill three nearby ground troops. A resistance window prevents permanent slowing. Choose one elemental Codex.","Arcana",2,3,{"EmberLore"},"Frost","Chapel")
 add("ScoutSmoke145","Scout's Smoke Satchel",{"Scout"},ward({RangedOnly=true,Cooldown=12,Element="Smoke"}),"A Scout's smoke charge absorbs part of one direct ranged hit, helping it escape. It never grants invisibility or extra vision.","Fieldcraft",5,1,{},"Smoke")
 add("BolaStorm145","Stormcord Bolas",{"Bola"},hit("Lightning",{Fraction=.5,Radius=5,Targets=2,Cooldown=8}),"A Bola hit sparks into two adjacent ground enemies. The original three-second immobilization and immunity rules remain unchanged.","Archery",5,3,{"Fletching"},"Lightning")
 add("RoyalSanctuary145","Royal Sanctuary",{"King"},aura("Ward",{Radius=12,Targets=2,Cooldown=12}),"The living King gives two nearby comrades a short-lived ward. It supplements the locked playstyle without changing the match's chosen perk.","Fieldcraft",5,2,{},"Ward")
 add("RallyCleanse145","Rallying Standard",{"Commander"},aura("Cleanse",{Radius=12,Targets=3,Cooldown=10}),"A Commander clears research poison, fire, bleed and frost from nearby comrades. It does not remove Bola immobilization or grant extra attacks.","Infantry",5,2,{"InfantryArmor1"},"Tower")
 add("HallowedHorn145","Hallowed Horn",{"Hornbearer"},aura("Cleanse",{Radius=14,Targets=3,Cooldown=8,HornOnly=true}),"Sounding the mobile horn also cleanses nearby comrades. This cannot operate while the Hornbearer occupies the defensive Warhorn.","Fieldcraft",5,3,{},"Ward")
 add("RendingFangs145","Rending Fangs",{"WarHound"},hit("Bleed",{Fraction=.7,Duration=3,Cooldown=5}),"War Hound bites leave a short bleed. Additional bites refresh rather than stacking wounds; pack control remains with the handler.","Fieldcraft",4,2,{"PackSignals"},"Sword","Stable")
 -- No stale shared percentage effect is left under a renamed technique.
 for _,id in {"RiverPatrolPlans76","NavalGunnery76","CruiserDesign76","BattleshipDesign76","ObsidianHulls"}do C.Upgrades[id].Focus145={Capability="ExistingUnlock"}end
 local codices={"WideEmbers78","FocusedEmbers78","WinterCodex145"}
 for _,id in codices do C.Upgrades[id].ExcludesUpgrades={};for _,other in codices do if other~=id then table.insert(C.Upgrades[id].ExcludesUpgrades,other)end end end
 -- Clean vertical lanes: roots, techniques, then an explicit doctrine fork.
 local lanes={
  Infantry={{"InfantryWeapons1","SpearDrill"},{"InfantryArmor1","TemperedSteel"},{"ReinforcedShields","PlateHarness"},{"PikeOrder78","AssaultOrder78"},{"RallyCleanse145"}},
  Archery={{"Fletching"},{"WarArrows","BodkinPractice"},{"DrilledVolley"},{"SkirmishDrill78","VolleyLine78"},{"BolaStorm145"}},
  Cavalry={{"HorseArmor"},{"PursuitSaddles","Saddlecraft"},{"BardedMounts"},{"LightTack78","LancerOrder78"}},
  Siege={{"SiegeEngineering","SiegeRigging"},{"Counterweight"},{"FieldCrews"},{"FieldCarriages78","FortressAmmunition78"}},
  Stewardship={{"MasonTools"},{"MusterLogistics","CropRotation"},{"SupplyDepots","TradeRoutes"}},
  Fortifications={{"MortarBonds"},{"ArrowSlits","RepairGuild"},{"TowerDrill"},{"SiegeBracing"},{"KeepMuster2"}},
  Arcana={{"EmberLore"},{"WideEmbers78","FocusedEmbers78","WinterCodex145"}},
  Fieldcraft={{"LightFingers","PackSignals","ScoutSmoke145"},{"EscapeRoutes78","SwiftHands78","RendingFangs145"}},
  Support={{"FieldMedicine"},{"Triage78","FieldOrderly78"}},
  Leadership={{"RoyalSanctuary145","HallowedHorn145","RallyCleanse145"}},
  Naval={{"RiverPatrolPlans76","HullBracing","NetWeaving"},{"NavalGunnery76","ObsidianHulls"},{"CruiserDesign76"},{"BattleshipDesign76"},{"NavalFireControl76","NavalHullMastery76"}},
  Aviation={{"SkyHarness"},{"SkyHunters78","ShoreRaiders78"}}}
 C.FocusIndex145={}
 C.ResearchBranches78.Support={Name="Support",Subtitle="Restore and protect your comrades",Icon="Ward"}
 C.ResearchBranches78.Leadership={Name="Leadership",Subtitle="The King, Commander and Hornbearer",Icon="Tower"}
 table.insert(C.ResearchBranchOrder78,9,"Support");table.insert(C.ResearchBranchOrder78,10,"Leadership")
 for branch,rows in lanes do local columns=1;for _,ids in rows do columns=math.max(columns,#ids)end
 for row,ids in rows do for col,id in ids do
  if #ids==1 then col=(columns+1)/2 end
  local r=C.Upgrades[id];r.Branch78=branch;r.Tree78={Row=row,Column=col};r.Focus={Row=row,Column=col}
 end end end
 for _,id in C.UpgradeOrder do
  local r=C.Upgrades[id];assert(r.Focus145,"Research lacks a capability: "..id)
  if r.Branch78~="Naval"and r.Branch78~="Aviation"and id~="KeepMuster2"then r.Building="Blacksmith";r.Buildings=nil end
  for _,kind in r.Focus145.Kinds or{}do C.FocusIndex145[kind]=C.FocusIndex145[kind]or{};table.insert(C.FocusIndex145[kind],id)end
 end
 C.Upgrades.RendingFangs145.Tree78={Row=3,Column=2};C.Upgrades.RendingFangs145.Focus={Row=3,Column=2}
 C.ResearchRevision145="Capability focus trees; no percentage-only research nodes"
 C.Buildings.Blacksmith.Description="Instant land-unit techniques, elemental ammunition and support doctrines. Connected focus branches show prerequisites and mutually exclusive choices."

 -- Pass146: price and interaction balance on the existing capability catalogue.
 local prices={InfantryWeapons1=60,SpearDrill=60,InfantryArmor1=75,TemperedSteel=120,ReinforcedShields=85,PlateHarness=150,PikeOrder78=140,AssaultOrder78=140,
 Fletching=60,WarArrows=120,BodkinPractice=120,DrilledVolley=145,SkirmishDrill78=110,VolleyLine78=110,BolaStorm145=100,
 HorseArmor=75,PursuitSaddles=100,Saddlecraft=100,BardedMounts=135,LightTack78=140,LancerOrder78=140,
 SiegeEngineering=100,SiegeRigging=120,Counterweight=160,FieldCrews=100,FieldCarriages78=140,FortressAmmunition78=140,
 MasonTools=75,MusterLogistics=100,CropRotation=90,SupplyDepots=100,TradeRoutes=100,
 MortarBonds=100,ArrowSlits=120,RepairGuild=100,TowerDrill=150,SiegeBracing=160,KeepMuster2=180,
 EmberLore=90,WideEmbers78=150,FocusedEmbers78=150,WinterCodex145=150,
 LightFingers=75,PackSignals=100,ScoutSmoke145=60,EscapeRoutes78=100,SwiftHands78=100,RendingFangs145=90,
 FieldMedicine=75,Triage78=130,FieldOrderly78=130,RoyalSanctuary145=100,HallowedHorn145=90,RallyCleanse145=100,
 RiverPatrolPlans76=80,HullBracing=80,NetWeaving=60,NavalGunnery76=150,ObsidianHulls=120,CruiserDesign76=240,BattleshipDesign76=350,NavalFireControl76=240,NavalHullMastery76=240,
 SkyHarness=90,SkyHunters78=160,ShoreRaiders78=160}
 for _,id in C.UpgradeOrder do assert(prices[id],"Unpriced research "..id);C.Upgrades[id].GoldCost=prices[id]end
 local function tune(id,values,description)
  local r=C.Upgrades[id];local e=assert(r.Focus145.Effect,id)
  for k,v in values do e[k]=v end
  if description then r.Description=description end
 end
 C.FocusResearch145.WardFraction=.12
 C.FocusResearch145.WardRecovery=16
 C.FocusResearch145.WardAbsorbFraction=.5
 C.FocusResearch145.RecoveryCombatLock=6
 C.FocusResearch145.RecoveryRecipientSeconds=8
 C.FocusResearch145.RecoveryMaxFraction=.12
 tune("InfantryWeapons1",{Fraction=.35,Targets=2,Cooldown=6})
 tune("TemperedSteel",{Fraction=.5,Cooldown=6})
 tune("ReinforcedShields",{Fraction=.3,Cooldown=4})
 tune("PlateHarness",{Fraction=.1,Targets=2,Cooldown=14})
 tune("PikeOrder78",{Fraction=.4,Targets=2,Cooldown=7})
 tune("AssaultOrder78",{Fraction=.55,Targets=3,Cooldown=8})
 tune("Fletching",{Fraction=.35,Cooldown=5})
 tune("DrilledVolley",{Fraction=.4,Targets=2,Cooldown=7})
 tune("VolleyLine78",{Fraction=.9,Cooldown=6})
 tune("BolaStorm145",{Fraction=.35,Targets=2,Cooldown=8})
 tune("PursuitSaddles",{Fraction=.4,Duration=1.25,Cooldown=8})
 tune("BardedMounts",{Fraction=.4,Targets=2,Cooldown=8})
 tune("LightTack78",{Mode="Charge",Fraction=.4,Travel=8,Duration=2,Cooldown=8})
 tune("LancerOrder78",{Fraction=.45,Travel=8,Targets=2,Cooldown=8})
 tune("Saddlecraft",{Fraction=.65,Cooldown=6})
 tune("SiegeEngineering",{Fraction=.45,Cooldown=8})
 tune("Counterweight",{Fraction=.25,Targets=3,Cooldown=12})
 tune("FortressAmmunition78",{Fraction=.4,Targets=2,Cooldown=10})
 tune("SiegeRigging",{Fraction=.4,Targets=2,Cooldown=8})
 tune("MasonTools",{Fraction=.08})
 tune("MusterLogistics",{Fraction=.08})
 tune("CropRotation",{Fraction=.08,Cooldown=10})
 tune("MortarBonds",{Fraction=.25,Cooldown=5})
 tune("ArrowSlits",{Fraction=.3,Cooldown=8})
 tune("RepairGuild",{Fraction=.08,Cooldown=16})
 tune("TowerDrill",{Fraction=.3,Targets=2,Cooldown=10})
 tune("SiegeBracing",{Fraction=.1,Cooldown=20})
 tune("KeepMuster2",{Fraction=.1,Cooldown=10})
 tune("EmberLore",{Fraction=.4,Cooldown=6})
 tune("WideEmbers78",{Fraction=.45,Targets=2,Cooldown=8})
 tune("FocusedEmbers78",{Fraction=.5,Targets=2,Cooldown=8})
 tune("WinterCodex145",{Targets=2,Duration=2,Cooldown=8})
 tune("PackSignals",{Fraction=2,Cooldown=6})
 tune("EscapeRoutes78",{Fraction=.12,Cooldown=16})
 tune("SwiftHands78",{Fraction=.45,Cooldown=16})
 tune("Triage78",{Fraction=.12,Cooldown=8})
 tune("FieldOrderly78",{Fraction=.1,Cooldown=14})
 tune("NavalFireControl76",{Fraction=.4,Cooldown=10})
 tune("NavalHullMastery76",{Fraction=.1,Cooldown=16})
 tune("SkyHunters78",{Fraction=.45,Cooldown=8})
 tune("ShoreRaiders78",{Fraction=.5,Cooldown=8})
 tune("RoyalSanctuary145",{Fraction=.1,Cooldown=14})
 tune("HallowedHorn145",{Cooldown=10})
 tune("RendingFangs145",{Fraction=.5,Cooldown=6})
 for _,id in C.UpgradeOrder do
  local e=C.Upgrades[id].Focus145.Effect
  if e and e.Trigger=="Defense"and e.Mode=="Ward"then e.Fraction=math.min(e.Fraction or .12,.12);e.Cooldown=math.max(e.Cooldown or 16,16)end
 end
 -- The advanced smoke ward trades general coverage for a larger ranged-hit allowance.
 C.Upgrades.FieldCarriages78.Focus145.Effect.Fraction=.18
 -- A doctrine replaces its introductory technique only for that doctrine's own roster.
 C.Upgrades.WarArrows.Focus145.Kinds={"Crossbowman"}
 C.Upgrades.BodkinPractice.Focus145.Kinds={"Crossbowman"}
 local replacements={WarArrows={"Fletching"},BodkinPractice={"Fletching"},SkirmishDrill78={"Fletching"},VolleyLine78={"Fletching"},
 AssaultOrder78={"InfantryWeapons1"},LightTack78={"PursuitSaddles"},LancerOrder78={"PursuitSaddles"},
 WideEmbers78={"EmberLore"},FocusedEmbers78={"EmberLore"},WinterCodex145={"EmberLore"},
 FieldCarriages78={"FieldCrews"}}
 C.FocusReplacedBy146={}
 for upgrade,earlier in replacements do
  C.Upgrades[upgrade].Focus145.Replaces=earlier
  for _,id in earlier do C.FocusReplacedBy146[id]=C.FocusReplacedBy146[id]or{};table.insert(C.FocusReplacedBy146[id],upgrade)end
 end
 C.Upgrades.LightTack78.RequiresUpgrades={"PursuitSaddles"}
 C.Upgrades.FieldCrews.RequiresUpgrades={"SiegeEngineering"}
 C.Upgrades.FieldCarriages78.RequiresUpgrades={"SiegeEngineering","FieldCrews"}
 C.Upgrades.FortressAmmunition78.RequiresUpgrades={"SiegeEngineering","FieldCrews"}
 local descriptions={
 InfantryWeapons1="Sword infantry sweep two nearby ground enemies, once every six seconds. The sweep is splash damage. Reaping Blades replaces this sweep for sword infantry.",
 ReinforcedShields="Shieldmen return a thorn strike to a nearby melee attacker, at most once every four seconds. Ranged attacks and splash do not trigger retaliation.",
 DrilledVolley="Every third eligible Longbow hit can arc to two nearby visible enemies, at most once every seven seconds. It does not extend initial attack range.",
 VolleyLine78="Bowmen and Longbowmen poison a ground troop for four seconds, at most once every six seconds. Replaces their Barbed Projectiles bleed. Choose this or Frost Arrows.",
 SkirmishDrill78="Bowmen and Longbowmen chill a struck ground troop for 1.6 seconds. Replaces their Barbed Projectiles bleed. A three-second resistance window prevents permanent slowing. Choose this or Venom Arrows.",
 AssaultOrder78="Sword infantry sweep three nearby ground enemies for splash damage, once every eight seconds. Replaces Sweeping Blades. Exclusive with Thunder Pikes.",
 PikeOrder78="Striking cavalry sends lightning to two nearby visible ground enemies, once every seven seconds. Cover stops the arcs. Exclusive with Reaping Blades.",
 PursuitSaddles="After eight studs of actual travel, the next cavalry melee hit delivers an extra impact and a 1.25-second chill. Eight-second cooldown; repeating orders cannot recharge it.",
 LightTack78="After eight studs of actual travel, a cavalry strike delivers an extra impact and two-second chill. Replaces Frost Charge. Eight-second cooldown. Exclusive with Storm Lances.",
 LancerOrder78="After eight studs of actual travel, a cavalry hit arcs lightning to two nearby ground troops. Replaces Frost Charge. Eight-second cooldown. Exclusive with Glacial Spurs.",
 BardedMounts="Cavalry lance sweeps catch two adjacent ground troops, once every eight seconds. Spears and wide formations remain practical counters.",
 Counterweight="Catapult and Trebuchet impacts send a splash shockwave through three nearby ground troops and briefly chill movement, once every twelve seconds. Cover blocks the shockwave.",
 SiegeRigging="Ballista bolts can pierce two additional visible ground troops in a narrow line, once every eight seconds. Cover stops the bolt.",
 FortressAmmunition78="Catapult and Trebuchet impacts poison up to three ground troops including a valid primary troop, once every ten seconds. Buildings, ships and aircraft cannot be poisoned. Exclusive with Smoke-Shrouded Engines.",
 FieldCarriages78="Siege engines gain a rechargeable ward against direct ranged fire. Replaces Siege Wards. Smoke does not grant invisibility. Exclusive with Plague Stones.",
 CropRotation="Farms heal two nearby wounded troops out of combat for 8% maximum HP, every ten seconds. Research healing requires six seconds without damage and shares an eight-second recovery limit per recipient. Farm income is unchanged.",
 SupplyDepots="Houses cleanse research poison, fire, bleed and frost from two nearby troops out of combat every eight seconds. Research recovery requires six seconds without damage.",
 MortarBonds="Fortifications retaliate against a nearby melee attacker once every five seconds. Ranged siege and splash do not trigger retaliation.",
 TowerDrill="Tower hits arc to two nearby visible enemies on the same movement layer, once every ten seconds. Existing range and targeting permissions remain unchanged.",
 KeepMuster2="The Keep heals three nearby troops out of combat for 10% maximum HP every ten seconds. Shared research recovery limits apply. Retains Fortified Muster health, architecture and production support.",
 WideEmbers78="Wizard impacts burn up to three ground troops including a valid primary troop, once every eight seconds. Replaces Living Embers. Choose Wildfire, Storm or Winter Codex.",
 FocusedEmbers78="Wizard impacts fork lightning into two nearby visible ground troops, once every eight seconds. Replaces Living Embers. Choose Storm, Wildfire or Winter Codex.",
 WinterCodex145="Wizard impacts chill up to three ground troops including a valid primary troop for two seconds, once every eight seconds. Replaces Living Embers. Choose Winter, Wildfire or Storm Codex.",
 Triage78="Surgeons restore 12% maximum HP to three nearby wounded allies every eight seconds. Research healing needs six seconds without damage and shares an eight-second recovery limit per recipient. Exclusive with Guardian Orderlies.",
 NavalFireControl76="Armed ships chain lightning into two nearby visible ships, once every ten seconds. Initial range is unchanged. Exclusive with Fleet Aegis.",
 }
 for id,text in descriptions do C.Upgrades[id].Description=text end
 for _,id in {"WarArrows","BodkinPractice"}do
  C.Upgrades[id].Description..=" Replaces Barbed Projectiles for Crossbowmen."
 end
 local wardNote=" Wards absorb at most half of one direct hit, capped by their stated maximum-HP allowance. Splash bypasses them. All research wards share at least sixteen seconds of recipient recovery."
 for _,id in C.UpgradeOrder do
  local r=C.Upgrades[id];local e=r.Focus145.Effect
  if e and(e.Mode=="Ward"or e.Mode=="Foundation"or e.Mode=="RepairWard"or e.Mode=="RecruitWard"or e.Mode=="SelfWard")then
   r.Description=r.Description:gsub("20%% maximum HP","12%% maximum HP"):gsub("twelve seconds","sixteen seconds"):gsub("12 seconds","16 seconds"):gsub("14 seconds","16 seconds"):gsub("fifteen seconds","sixteen seconds")
   r.Description..=string.format(" Ward allowance: %g%% maximum HP for %g seconds.",100*(e.Fraction or C.FocusResearch145.WardFraction),e.Duration or 5)..wardNote
  end
 end

 -- Trebuchets retain building-only targeting; these anti-troop techniques belong to Catapults.
 for _,id in {"Counterweight","FortressAmmunition78"}do
  local r=C.Upgrades[id];r.Focus145.Kinds={"Catapult"};r.Eligible="Catapult"
  r.Description=r.Description:gsub("Catapult and Trebuchet impacts","Catapult impacts")
 end
 -- Rebuild the existing index after adding retained ammunition consumers.
 C.FocusIndex145={}
 for _,id in C.UpgradeOrder do for _,kind in C.Upgrades[id].Focus145.Kinds or{}do
  C.FocusIndex145[kind]=C.FocusIndex145[kind]or{};table.insert(C.FocusIndex145[kind],id)
 end end
 C.ResearchRevision146="Affordable capability progression; doctrine replacement; bounded shared recovery"
 C.ResearchRevision147="Clear capability status and replacement feedback; existing146 balance retained"
 -- Fleet progression uses the same mutually exclusive research rules as the land trees.
 local river={"RiverScout","ArrowGalley","FireBarge","FishingBoat","Ferry"}
 local ocean={"PatrolShip","Destroyer","Cruiser","Battleship","AdmiralShip"}
 local function fleetUpgrade(id,name,cost,building,requires,excludes,kinds,eligible,effect,value,description,icon)
  C.Upgrades[id]={
   DisplayName=name, GoldCost=cost, ResearchTime=0, Building=building,
   Branch78="Naval", Tree78={Row=3,Column=1}, Icon78=icon, Navy76=true,
   RequiresUpgrades={requires}, ExcludesUpgrades=excludes, Eligible=eligible,
   Description=description, Effects={}, Focus145={Capability="ExistingUnlock"},
   Modifiers78={{Effect=effect,Units=kinds,Value=value}},
  }
  table.insert(C.UpgradeOrder,id)
  table.insert(C.ResearchModifierOrder78,id)
  table.insert(C.NavyResearchOrder76,id)
 end
 fleetUpgrade("RiverLightRigs160","Light River Rigs",70,"Dock","RiverPatrolPlans76",nil,
  river,"All River Dock vessels","MoveSpeed",1.08,"River Dock vessels sail 8% faster.","Wing")
 C.Upgrades.RiverLightRigs160.Buildings={"Dock","NavalResearch"}
 fleetUpgrade("OceanQuickfuse160","Quickfuse Crews",145,"NavalResearch","NavalGunnery76",{"OceanBluewater160"},
  ocean,"All Ocean Dockyard warships","AttackSpeed",1.08,"Ocean Dockyard warships fire 8% faster. Choosing this excludes Bluewater Rigs.","Flame")
 fleetUpgrade("OceanBluewater160","Bluewater Rigs",145,"NavalResearch","NavalGunnery76",{"OceanQuickfuse160"},
  ocean,"All Ocean Dockyard warships","MoveSpeed",1.10,"Ocean Dockyard warships sail 10% faster. Choosing this excludes Quickfuse Crews.","Wing")
 C.Units.AdmiralShip.RequiresUpgrades={"BattleshipDesign76"}
 C.Upgrades.BattleshipDesign76.Description="Unlocks Battleships and the Admiral Ship at the Ocean Dockyard, plus the final fleet doctrines."
 C.Version="10.2.148"

end
return D
