-- 10.2.40 balance and shared capabilities. All ordinary income is gold/second.
local G={}
function G.apply(C)
 C.TerrainControls.FormationBodyRadii={Foot=1.8,Mounted=2.4,Siege=3.4}
 C.Pathfinding.DirectArrivalDistance=.85
 C.Version="10.2.40";C.Economy.StartingGold=500;C.SingleplayerAI.StartingGold=500;C.Economy.CastleIncome=1.2;C.Castle.GoldIncome=1.2
 C.Economy.FullYieldFarms=3;C.Economy.FarmDiminishing=.14
 local prices={Farm=155,House=110,BuildHut=125,Market=210,Well=125,Barracks=190,ArcheryRange=220,Stable=260,Blacksmith=240,Armory=340,SiegeWorkshop=340,TrebuchetWorkshop=440,Hospital=240,Chapel=250,Watchtower=210,WallTower=110,Gatehouse=180,Keep=460,Outpost=100,TrainingYard=220,StableYard=240,Warhorn=270,WizardTower=220,SpellFactory=300}
 for id,price in pairs(prices)do if C.Buildings[id]then C.Buildings[id].GoldCost=math.max(price,C.Buildings[id].GoldCost+15)end end
 C.Buildings.Farm.Description="15 / 25 gold/min before bonuses and kingdom yield. Maximum level 2."
 C.Building.QueueLimit=nil;if C.Production then C.Production.QueueLimit=nil end
 C.Repair={DamageLock=10,BuilderRate=5,RepairmanRate=8,GoldPerHP=.08,MaxWorkers=2,WallSeconds=30,Range=7,AutoRadius=28}
 C.Units.Builder.CanRepair=false -- pass 201: repairs belong to the Repairman; Builders only construct
 C.Units.Repairman.RepairPerSecond=8;C.Units.Repairman.RepairRange=7;C.Units.Repairman.AutoRepairRadius=28;C.Units.Repairman.RepairGoldPerHealth=.08
 C.Units.Builder.Tooltip="Builds farms, houses and every other structure. Cannot repair: train a Repairman at the Castle or a Keep for that."
 C.Garrison.Exit={SearchRadii={12,20,28,36},Directions=8,MaxSurfaceProbes=192,HeightOffset=3}
 C.Units.Repairman.Tooltip="Repairs friendly buildings after 10 seconds without damage: 8 HP/s at 0.08 gold/HP. Four Repairmen maximum. Linked walls need 30 active seconds; extra workers cannot accelerate them."
 C.Selling={Refund=.5,DamageLock=10};C.Avatar.MinWalkSpeed=10;C.Avatar.MaxWalkSpeed=28;C.Avatar.DefaultWalkSpeed=18;C.Avatar.Step=1
 for id,u in pairs(C.Units)do if id~="King"then u.TrainTime=math.max(6,math.floor(u.TrainTime*.85+.5))end end
 C.Units.Longbowman.AttackRange=30;C.Units.Bowman.AttackRange=25;C.Units.Crossbowman.AttackRange=24
 C.Units.MountedArcher.AttackRange=23;C.Units.Catapult.AttackRange=33;C.Units.Ballista.AttackRange=34
 C.Units.Trebuchet.AttackRange=62;C.Units.Trebuchet.AggroRange=66;C.Units.Trebuchet.AttackDamage=35;C.Units.Trebuchet.BonusDamage={Building=145}
 C.Units.Trebuchet.SplashRadius=5;C.Units.Trebuchet.SplashDamageMultiplier=.4;C.Units.Trebuchet.AttackCooldown=6;C.Units.Trebuchet.ProjectileSpeed=48
 C.Units.Trebuchet.Tooltip="Deployed bombardment: 180 base building damage, range62, six-second reload. Cannot directly target troops; minimum range18. Protect from raids."
 local ranges={Outpost=38,WizardTower=38,WallTower=40,Watchtower=42,Keep=44}
 for id,range in pairs(ranges)do C.Buildings[id].AttackRange=range end
 C.Castle.AttackRange=44
 C.Buildings.WizardTower.MaxHealth=300;C.Buildings.WizardTower.Damage=38;C.Buildings.WizardTower.AttackCooldown=2.8
 C.Buildings.WizardTower.Description="300HP splash defense.38 range,38 damage,2.8s reload. Outranges ordinary troops; fragile against Trebuchets and coordinated attacks."
 C.Formations.Spread={Columns=5,SpacingMultiplier=1.65,Description="Loose ranks reduce splash losses; require a wide approach."}
 C.Formations.Box.Description="Compact balanced block; vulnerable to splash."
 C.Formations.Line.Description="Broad frontage and ranged fire; needs room."
 C.Formations.Column.Description="Narrow travel formation for bridges and gates."
 C.FormationOrder={"Box","Line","Column","Spread"}
 C.Minimap.Enabled=false
 C.ResearchBranches={"INFANTRY","ARCHERY","CAVALRY","SIEGE","ECONOMY","DEFENSE"}
 local function research(id,name,cost,time,requires,effects,col,row,eligible,description)
  C.Upgrades[id]={DisplayName=name,GoldCost=cost,ResearchTime=time,Building="Blacksmith",RequiresUpgrades=requires,Effects=effects,Focus={Column=col,Row=row},Eligible=eligible,Description=description}
  table.insert(C.UpgradeOrder,id)
 end
 research("TemperedSteel","Tempered Steel",300,75,{"InfantryWeapons1"},{MeleeDamageMultiplier=1.18},1,4,"Melee foot infantry","+18% melee damage, stacking with Infantry Weapons I (+27% total).")
 research("PlateHarness","Plate Harness",460,100,{"InfantryArmor1","TemperedSteel"},{InfantryHealthMultiplier=1.2},1,5,"Foot infantry","+20% infantry health, stacking with Infantry Armor I (+30% total). Splash remains a practical answer to shields.")
 research("WarArrows","War Arrows",230,65,{"Fletching"},{FootRangedDamageMultiplier=1.15},2,2,"Bowmen, Crossbowmen and Longbowmen","+15% direct ranged foot damage; no added range or Wizard splash.")
 research("DrilledVolley","Drilled Volley",380,85,{"WarArrows"},{FootRangedAttackSpeed=1.12},2,3,"Ranged foot infantry","+12% foot-archer fire rate. No movement, range or splash bonus.")
 research("PursuitSaddles","Pursuit Saddles",250,65,{"HorseArmor"},{CavalryMeleeDamage=1.12},3,2,"Melee cavalry","+12% melee cavalry damage. Spears retain their cavalry bonus.")
 research("BardedMounts","Barded Mounts",430,95,{"PursuitSaddles"},{CavalryHealthMultiplier=1.22},3,3,"Mounted troops","+22% mounted health, stacking with Horse Armor; no splash resistance.")
 research("Counterweight","Counterweight",430,95,{"SiegeEngineering"},{SiegeBuildingDamageMultiplier=1.3},4,2,"Siege against buildings","+30% siege damage to buildings, stacking with Siege Engineering; no range increase.")
 research("FieldCrews","Field Crews",330,85,{"Counterweight"},{SiegeSetupMultiplier=.7},4,3,"Trebuchets","30% quicker deployment and packing. Raids and minimum range still apply.")
 research("MasonTools","Mason Tools",180,55,{}, {BuildSpeed=1.15},5,1,"Builders","+15% construction speed, including automatic assistance; does not increase the worker cap.")
 research("MusterLogistics","Muster Logistics",300,75,{"MasonTools"},{ProductionSpeed=1.12},5,4,"Recruitment buildings","+12% recruitment speed. Gold, housing and unit limits still apply.")
 research("SupplyDepots","Supply Depots",480,100,{"MusterLogistics"},{HouseCapacity=2},5,5,"Completed Houses","Each completed House supports two extra housing. Existing and future Houses benefit.")
 research("MortarBonds","Mortar Bonds",240,65,{}, {DefenseHealth=1.18},6,1,"Defensive structures","+18% maximum defensive building health, preserving health percentage. Wizard Towers remain300HP.")
 research("ArrowSlits","Arrow Slits",300,75,{"MortarBonds"},{TowerDamage=1.15},6,2,"Arrow defenses","+15% arrow-building damage; excludes Wizard splash.")
 research("TowerDrill","Tower Drill",420,90,{"ArrowSlits"},{TowerFireRate=1.12},6,3,"Defensive weapons","+12% defensive fire rate. Garrison support stays capped.")
 research("RepairGuild","Repair Guild",280,70,{"MortarBonds"},{RepairEfficiency=1.2},6,4,"Builders and Repairmen","+20% ordinary repair rate; two workers maximum. Ten-second lock and30-second wall duration stay unchanged.")
 research("SiegeBracing","Siege Bracing",550,110,{"MortarBonds","TowerDrill"},{DefenseSiegeTaken=.85},6,5,"Defensive buildings","15% less siege damage. Trebuchets still outrange defenses; total resistance is bounded.")
end
return G
