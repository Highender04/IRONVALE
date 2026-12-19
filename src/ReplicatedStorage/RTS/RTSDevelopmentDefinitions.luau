-- Integrated catalog. All rates are per second; durations are server seconds.
local D={}
function D.apply(C)
 C.Version="10.2.39"
 C.Economy.FarmIncome=.25;C.Economy.MarketIncome=0;C.Economy.FullIncomeMarkets=0
 C.Buildings.Farm.GoldIncome=.25
 C.Buildings.Farm.Description="15 gold/min at level I before bonuses. Claim fields, protect them from thieves, and upgrade once to level II."
 C.Buildings.Market.GoldIncome=0
 C.Buildings.Market.Description="Invest 150/300/600 gold for 3.5 minutes: principal +20% profit. Two investments total. Destruction forfeits investments; cancellation returns 50% principal."
 C.Investments={Duration=210,Profit=.20,ResearchedProfit=.25,Amounts={150,300,600},Limit=2,CancelRefund=.5}
 C.Theft={Duration=6,Cooldown=16,FarmCooldown=12,Gold=24,Damage=35,Range=4,DamageInterrupt=0}
 C.DamageCategories={Direct=true,Splash=true}
 C.Units.Shieldman.MaxHealth=240;C.Units.Shieldman.GoldCost=115;C.Units.Shieldman.Housing=2
 C.Units.Shieldman.AttackDamage=8;C.Units.Shieldman.WalkSpeed=11.5
 C.Units.Shieldman.DirectDamageTakenMultiplier=.22;C.Units.Shieldman.SplashDamageTakenMultiplier=1.5
 C.Units.Shieldman.RangedDamageTakenMultiplier=1
 C.Units.Shieldman.Tooltip="Shield wall: takes 22% ordinary direct melee/ranged damage, but 150% splash damage. Slow with low damage; spread out and protect against Wizards."
 C.UnitRoles.Shieldman={Role="Direct-damage tank",StrongAgainst="Ordinary direct melee and ranged attacks",WeakAgainst="Wizard and siege splash; flanking its protected allies"}
 C.Units.Wizard={DisplayName="Wizard",GoldCost=145,TrainTime=22,Housing=2,MaxHealth=105,WalkSpeed=12,AttackDamage=32,AttackRange=24,AttackCooldown=3, AggroRange=28,VisionRadius=36,Ranged=true,ProjectileSpeed=48,SplashRadius=6,SplashDamageMultiplier=.45,DamageCategory="Splash",CanAttackBuildings=true,CanAttackUnits=true,CanCrossWater=false,CombatClass="Mage",BonusDamage={Cavalry=12},Tags={Infantry=true,Magic=true},BuildingDamageMultiplier=.25,TargetLayer="Ground",Tooltip="Slow splash caster. Punishes packed cavalry and shield walls; fragile against archers, flanks and spread formations."}
 C.Units.Thief={DisplayName="Thief",GoldCost=85,TrainTime=16,Housing=1,MaxHealth=85,WalkSpeed=18,AttackDamage=0,AttackRange=4,AttackCooldown=16,AggroRange=0,VisionRadius=38,CanAttackUnits=false,CanAttackBuildings=true,CanCrossWater=false,CombatClass="Raider",Tags={Infantry=true},FarmOnly=true,TargetLayer="Ground",Tooltip="Right-click a visible enemy Farm. Channel 6 seconds to steal up to 24 treasury gold and damage it. Cannot attack units or other buildings; damage or orders interrupt theft."}
 C.UnitRoles.Wizard={Role="Anti-formation splash",StrongAgainst="Packed Knights, Shieldmen and heavy troops",WeakAgainst="Spread formations, archers and flanking cavalry"}
 C.UnitRoles.Thief={Role="Farm raider",StrongAgainst="Unprotected Farm economies",WeakAgainst="Any interception; taking damage interrupts theft"}
 table.insert(C.Buildings.Chapel.Trains or {}, "Wizard")
 C.Buildings.Chapel.Trains=C.Buildings.Chapel.Trains or {"Wizard"}
 table.insert(C.Buildings.Barracks.Trains,"Thief")
 C.Buildings.WizardTower={DisplayName="Wizard Tower",GoldCost=140,BuildTime=22,BuildWeight=1.5,MaxHealth=425,Size=Vector3.new(8,14,8),Factory="WizardTower",AttackRange=20,Damage=34,AttackCooldown=3.2,ProjectileSpeed=44,SplashRadius=6,SplashDamageMultiplier=.4,DamageCategory="Splash",VisionRadius=36,Description="Short-range splash against concentrated rushes. Fragile against siege and ranged focus. No garrisons."}
 C.Buildings.SpellFactory={DisplayName="Spell Foundry",GoldCost=220,BuildTime=36,BuildWeight=2,MaxHealth=650,Size=Vector3.new(14,11,12),Factory="SpellFactory",VisionRadius=38,Description="Prepare one tactical spell at a time. Target visible ground within 90 studs. One prepared charge; gold is committed on preparation."}
 table.insert(C.BuildMenuOrder,"WizardTower");table.insert(C.BuildMenuOrder,"SpellFactory")
 C.Features.WizardTower=true;C.Features.SpellFactory=true
 C.Buildings.Outpost.AttackRange=28;C.Buildings.Outpost.Damage=10;C.Buildings.Outpost.AttackCooldown=1.8;C.Buildings.Outpost.ProjectileSpeed=90
 C.Buildings.Outpost.Description="Forward vision and light arrow fire. Fragile alone; build near contested fields."
 C.Buildings.Watchtower.Damage=18;C.Buildings.WallTower.Damage=9
 C.Units.Catapult.AttackRange=math.min(C.Units.Catapult.AttackRange,38)
 C.Units.Catapult.BuildingDamageMultiplier=.45
 for _,k in {"Catapult","Trebuchet"}do C.Units[k].DamageCategory="Splash"end
 for _,v in pairs(C.Units)do v.TargetLayer=v.TargetLayer or "Ground"end
 C.Castle.Ranged=true
 for _,kind in ipairs({"Watchtower","WallTower","Keep","Outpost","WizardTower"})do C.Buildings[kind].Ranged=true end
 C.Upgrades.ReinforcedShields.Description="Foot infantry takes 10% less ordinary direct ranged damage. Splash bypasses this research."
 C.Upgrades.TradeRoutes.Effects={InvestmentProfit=.25};C.Upgrades.TradeRoutes.Description="New investments return 25% profit instead of 20%; existing contracts keep their original return."
 -- Economy research remains accessible at the Blacksmith; Markets only handle paid contracts.
 C.Upgrades.CropRotation.Building="Blacksmith";C.Upgrades.TradeRoutes.Building="Blacksmith"
 C.Upgrades.InfantryWeapons1.Focus={Column=1,Row=1};C.Upgrades.InfantryWeapons1.Eligible="Melee foot infantry"
 C.Upgrades.InfantryArmor1.Focus={Column=1,Row=2};C.Upgrades.InfantryArmor1.RequiresUpgrades={"InfantryWeapons1"};C.Upgrades.InfantryArmor1.Eligible="Foot infantry"
 C.Upgrades.ReinforcedShields.Focus={Column=1,Row=3};C.Upgrades.ReinforcedShields.RequiresUpgrades={"InfantryArmor1"};C.Upgrades.ReinforcedShields.Eligible="Foot infantry against ordinary ranged hits"
 C.Upgrades.Fletching.Focus={Column=2,Row=1};C.Upgrades.Fletching.Eligible="Ranged foot infantry"
 C.Upgrades.HorseArmor.Focus={Column=3,Row=1};C.Upgrades.HorseArmor.Eligible="Mounted troops"
 C.Upgrades.SiegeEngineering.Focus={Column=4,Row=1};C.Upgrades.SiegeEngineering.Eligible="Siege attacks against buildings"
 C.Buildings.Blacksmith.Description="An open forge workshop. Follow military research branches; reinforced levels add health and developed architecture."
 C.SpecialistResearch={
  SpearDrill={Name="Set Spears",Building="Barracks",Cost=100,Time=45,Unit="Spearman",Effect="CavalryBonus",Value=10,Description="Spearmen deal +10 damage against cavalry. Keeps the inexpensive mounted counter relevant."},
  Saddlecraft={Name="Saddlecraft",Building="Stable",Cost=150,Time=60,Class="Cavalry",Effect="MoveSpeed",Value=1.06,Description="Mounted units move 6% faster. No damage or resistance bonus."},
  BodkinPractice={Name="Measured Volley",Building="ArcheryRange",Cost=140,Time=55,Unit="Crossbowman",Effect="ArmoredBonus",Value=6,Description="Crossbowmen deal +6 to armored targets before resistance. Shieldmen retain direct resistance."},
  SiegeRigging={Name="Field Rigging",Building="SiegeWorkshop",Cost=180,Time=65,Class="Siege",Effect="MoveSpeed",Value=1.08,Description="Siege moves 8% faster; no added range or splash damage."},
  FieldMedicine={Name="Field Medicine",Building="Hospital",Cost=140,Time=60,Unit="Surgeon",Effect="Heal",Value=1.15,Description="Surgeons heal 15% faster outside combat. Combat healing lock still applies."},
  EmberLore={Name="Ember Lore",Building="Chapel",Cost=160,Time=65,Unit="Wizard",Effect="CavalryBonus",Value=8,Description="Wizard impacts deal +8 against cavalry before splash falloff; no larger radius."},
  LightFingers={Name="Light Fingers",Building="Barracks",Cost=120,Time=55,Unit="Thief",Effect="TheftGold",Value=8,Description="Thieves steal up to 8 more gold. Channel time and shared Farm cooldown remain unchanged."}
 }
 for id,x in pairs(C.SpecialistResearch)do
  C.Upgrades[id]={DisplayName=x.Name,Building=x.Building,GoldCost=x.Cost,ResearchTime=x.Time,Effects={},Description=x.Description}
  table.insert(C.UpgradeOrder,id)
 end
 C.BuildingLevels={
  Blacksmith={{Cost=180,Time=40,HP=175,Summary="+175 HP; dressed stone piers, reinforced lintel and finished armaments"},{Cost=300,Time=60,HP=250,Summary="+250 HP; ventilated clerestory and master forge masonry"}},
  Farm={{Cost=25,Time=25,HP=150,Income=25/60,Summary="25 gold/min before bonuses; timber granary and raised crop beds. Final Farm level."}},
  House={{Cost=110,Time=25,HP=175,Housing=3,Summary="+3 housing; timber upper floor"},{Cost=190,Time=40,HP=225,Housing=3,Summary="+3 housing; stone hall and dormers"}},
  Barracks={{Cost=190,Time=40,HP=250,Production=.1,Summary="+10% local recruitment; training gallery"},{Cost=320,Time=60,HP=300,Production=.1,Summary="+10% local recruitment; officers' hall"}},
  Watchtower={{Cost=160,Time=35,HP=150,Damage=3,Summary="+150 HP and +3 arrow damage; stone gallery"},{Cost=260,Time=55,HP=175,Damage=3,Summary="+175 HP and +3 arrow damage; reinforced crown"}},
  Market={{Cost=180,Time=40,HP=175,Summary="Fortified counting house; invested principal remains at risk"},{Cost=280,Time=60,HP=225,Summary="Merchant hall; investments still limited to two"}},
  SpellFactory={{Cost=220,Time=50,HP=200,Summary="Reinforced observatory; preparation 10% faster"}}
 }
 C.Spells={
  Rally={Name="Rally Standard",Cost=65,Prepare=20,Cooldown=35,Range=90,Radius=14,Duration=6,Description="Friendly ground troops gain 12% movement for 6s. Doesn't stack."},
  Cinder={Name="Cinder Warning",Cost=90,Prepare=28,Cooldown=45,Range=90,Radius=9,Delay=1.5,Damage=38,Description="A 1.5s warning precedes a modest ground splash strike. Spread or move out; buildings take no damage. Targets resist another Cinder hit for 6s."},
  Mending={Name="Mending Circle",Cost=80,Prepare=24,Cooldown=40,Range=90,Radius=12,Heal=32,Description="Restore up to 32 HP to friendly troops outside combat. No buildings or invulnerability; each troop can receive this heal only once per 8s."}
 }
 C.SpellOrder={"Rally","Cinder","Mending"}
 C.King.MaxPerks=1
 C.King.Perks.RoyalEngineers.UnlockBuilding="Warhorn"
 C.King.Perks.MusterRolls.UnlockUnit="Commander"
 C.King.Perks.RoyalEngineers.Description="Unlocks Warhorn platforms. Builders construct 20% faster near your living, deployed King."
 C.King.Perks.MusterRolls.Description="Unlocks Commanders. Recruitment is 15% faster near your living, deployed King."
 C.UnitRoles.Ballista.StrongAgainst="Single armored targets and siege; Shieldmen resist these direct bolts"
 C.Units.Ballista.Tooltip="Direct-fire siege against heavy cavalry, armored infantry and siege. Shield walls resist its bolts; vulnerable to raids and close melee."
 for id,role in pairs(C.UnitRoles)do if C.Units[id]then C.Units[id].Role=role.Role;C.Units[id].CounterHint="Strong: "..role.StrongAgainst.."\nWeakness: "..role.WeakAgainst end end
 C.Garrison.Buildings.Watchtower.Allowed="Ranged"
 C.Garrison.Buildings.Castle.Benefit="Holds up to 10 foot troops. Each one makes the Castle fire 4% faster, up to 20%. Troops inside can't attack."
 C.Garrison.Buildings.Keep.Benefit="Holds six foot troops. Each one makes the Keep fire 4% faster, up to 20%. Troops inside can't attack."
 C.Garrison.Buildings.Watchtower.Benefit="Two ordinary archers: +12% tower fire rate each. Wizards and siege excluded."
 C.Garrison.Buildings.Hospital.Benefit="Heals wounded troops inside (not siege). Healing stops while enemies are nearby."
 C.Buildings.Chapel.Description="Trains Wizards and extends your King's aura while he is alive. Wizard research is available at the Blacksmith."
end
return D
