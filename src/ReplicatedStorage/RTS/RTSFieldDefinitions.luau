-- Final 10.2.47 owner requirements. Internal income is gold/second; all displayed income is per minute.
local D={}
function D.apply(C)
 C.Version="10.2.47"
 C.Economy.StartingGold=100;C.SingleplayerAI.StartingGold=100
 C.Economy.DisplayUnit="Minute";C.Economy.CastleIncome=20/60;C.Castle.GoldIncome=20/60
 C.Economy.KeepIncome=20/60;C.Buildings.Keep.GoldIncome=20/60
 C.Economy.FullYieldFarms=3;C.Economy.FarmDiminishing=.35
 -- Exact owner values: 15/min at level I, chosen 25/min at level II; no third tier.
 C.Economy.FarmIncome=15/60;C.Buildings.Farm.GoldIncome=15/60
 C.Buildings.Farm.MaxLevel=2
 C.BuildingPrices={Farm=10,WallTower=20,BuildHut=35,House=60,Stable=40,Barracks=45,Watchtower=60,SiegeWorkshop=120,Hospital=125,SpellFactory=130,Market=150,Outpost=150,Armory=175}
 for id,cost in C.BuildingPrices do C.Buildings[id].GoldCost=cost end
 C.Units.Bowman.DisplayName="Archer";C.Buildings.BuildHut.DisplayName="Builder Hut"
 C.Walls={MaxRise=24,MaxSlope=1.2,SectionLength=2.8,ManualPlayerLinks=true}
 C.Buildings.Gatehouse.Description="30 gold. Insert into a straight allied wall on supported level ground. Auto, Hold Open or Locked; open gates also admit enemies."
 C.Buildings.WallTower.Description="Select a Tower, then Shift-click another and choose Connect wall. Maximum 38 studs, two links per Tower. Walls rise with terrain; use intermediate Towers on steep slopes."
 C.Buildings.WallTower.DisplayName="Tower";C.Buildings.SpellFactory.DisplayName="Spell Maker"
 local other={ArcheryRange=45,Chapel=65,WizardTower=70,Blacksmith=80,Keep=180,Gatehouse=30,TrebuchetWorkshop=150,TrainingYard=75,StableYard=80,Warhorn=100,Well=45}
 for id,cost in other do C.Buildings[id].GoldCost=cost end
 -- Restore the requested light-foot raider without changing the established Thief role.
 C.Units.Bandit={DisplayName="Bandit",GoldCost=25,TrainTime=11,Housing=1,MaxHealth=135,WalkSpeed=17,AttackDamage=16,AttackRange=4,AttackCooldown=1.1,AggroRange=20,VisionRadius=36,CanAttackBuildings=true,CanAttackUnits=true,CanCrossWater=false,CombatClass="Raider",Tags={Infantry=true},BuildingDamageMultiplier=.8,TargetLayer="Ground",Role="Light raider",Tooltip="Fast light-foot raider for exposed workers and farms. Low durability; swords, arrows and protected defenses stop raids."}
 C.UnitRoles.Bandit={Role="Light raider",StrongAgainst="Exposed workers and unsupported Farms",WeakAgainst="Swordsmen, ranged focus and defenses"}
 C.Units.Bandit.CounterHint=C.UnitRoles.Bandit.StrongAgainst.."; counter: "..C.UnitRoles.Bandit.WeakAgainst
 if not table.find(C.Castle.Trains,"Bandit")then table.insert(C.Castle.Trains,"Bandit")end
 if not table.find(C.Buildings.Barracks.Trains,"Bandit")then table.insert(C.Buildings.Barracks.Trains,"Bandit")end
 C.UnitPrices={Builder=10,Bowman=20,Swordsman=15,Bandit=25,Repairman=30,Shieldman=15,Spearman=20,Knight=25,Longbowman=35,Crossbowman=40,Wizard=60}
 for id,cost in C.UnitPrices do if C.Units[id]then C.Units[id].GoldCost=cost end end
 for id,cost in {Scout=15,Commander=45,Hornbearer=45,Bola=25,Thief=30,BatteringRam=70,Catapult=90,Ballista=100,Trebuchet=130,BeastTamer=90}do if C.Units[id]then C.Units[id].GoldCost=cost end end
 C.BuildingLimits={Keep=1,Warhorn=1,Outpost=1}
 C.Buildings.Keep.Description="One Keep per player, including construction. Forward muster support, shelter and 20 gold/min. Your Castle remains the victory objective."
 C.Buildings.Farm.Description="Any player may build on any empty Farm plot. The Farm and its income belong to its builder. 15 / 25 gold/min before bonuses; maximum level 2. First three Farms have full yield, then diminishing returns."
 C.Buildings.WallTower.Damage=24;C.Buildings.WallTower.AttackCooldown=1.6;C.Buildings.WallTower.AttackRange=40
 C.Buildings.Watchtower.Damage=32;C.Buildings.Watchtower.AttackRange=40
 C.Buildings.Keep.AttackRange=40;C.Castle.AttackRange=40
 C.Buildings.WizardTower.AttackRange=38
 C.Units.Trebuchet.AttackRange=43;C.Units.Trebuchet.AggroRange=47
 C.Units.Trebuchet.Tooltip="Deployed siege: range 43, 7.5% beyond a Tower. 180 base building damage, six-second reload; minimum range 18. Protect it from raids."
 C.Buildings.Outpost.AttackRange=40;C.Buildings.Outpost.Damage=30;C.Buildings.Outpost.AttackCooldown=1.6;C.Buildings.Outpost.MaxHealth=1500
 C.Buildings.Outpost.VisionRadius=46;C.Buildings.Outpost.Size=Vector3.new(16,13,16)
 C.Buildings.Outpost.GuardHousing=5;C.Buildings.Outpost.BuildTime=35
 C.Outpost={Kinds={"Knight","Knight","Bowman"},RespawnSeconds=15,Leash=26,ThreatRadius=24,ReturnRadius=3,GuardHousing=5,Limit=C.BuildingLimits.Outpost}
 C.Buildings.Outpost.Description="Patrol tower with a ballista that fires at ground troops and boats. Maintains two Knights and one Archer, replacing each loss after 15s. Guards defend within 26 studs and cannot join armies. Reserves 5 housing, two Knight slots and one Archer slot, including losses. Limit: "..C.BuildingLimits.Outpost.." per player, including construction. High ground improves vision only."
 C.HighGroundVision={MinimumHeight=5,PerStud=2,MaximumBonus=20,SampleRadius=28}
 C.Avatar.MinWalkSpeed=10;C.Avatar.MaxWalkSpeed=180;C.Avatar.Step=2
 C.Avatar.ValidationGrace=1.25;C.Avatar.ValidationBurst=12
 C.Avatar.MaxSampleGap=4;C.Avatar.SafeGroundSeconds=.2;C.Avatar.SustainedViolations=3
 C.BuildingLevels.Farm={{Cost=25,Time=25,HP=150,Income=25/60,Summary="25 gold/min before bonuses; +150 HP, timber granary and raised crop beds. Final Farm level."}}
 C.Upgrades.CropRotation.Building="Blacksmith";C.Upgrades.CropRotation.Focus={Column=5,Row=2}
 C.Upgrades.CropRotation.RequiresUpgrades={"MasonTools"};C.Upgrades.CropRotation.Eligible="Farm income before kingdom yield"
 C.Upgrades.TradeRoutes.Building="Blacksmith";C.Upgrades.TradeRoutes.Focus={Column=5,Row=3}
 C.Upgrades.TradeRoutes.RequiresUpgrades={"CropRotation"};C.Upgrades.TradeRoutes.Eligible="New Market investments"
 C.Upgrades.CropRotation.Effects.FarmIncomeMultiplier=1.2
 C.Upgrades.CropRotation.Description="Farms earn 20% more before kingdom yield. Level I becomes 18 gold/min; level II becomes 30."
 C.BuildingLevels.House[1].Cost=60
 C.Buildings.SpellFactory.Description="Prepare one of eight tactical spells. Target visible ground within the chosen spell\'s 80–90 stud range. One charge per Maker; eight seconds between casts per player. Gold is committed on preparation."
 C.Buildings.Market.Description="Invest 150, 300, or 600 gold for 3½ minutes to earn 20% profit before playstyle bonuses. Up to two active investments. Emergency Withdrawal refunds the full principal when you cancel."
 C.Spells.Lightning={Name="Lightning Strike",Cost=55,Prepare=18,Cooldown=40,Range=80,Radius=6,Delay=.9,Damage=85,Description="0.9s warning, then 85 splash damage in a small area. Move out or spread; never targets buildings."}
 C.Spells.HealingAura={Name="Healing Aura",Cost=45,Prepare=16,Cooldown=45,Range=80,Radius=12,Duration=8,HealPerSecond=6,Description="An eight-second allied healing zone: 6 HP/s, halved while under fire. Overlapping zones do not add healing. No buildings."}
 C.Spells.BattleCry={Name="Battle Cry",Cost=50,Prepare=18,Cooldown=55,Range=80,Radius=15,Duration=8,DamageMultiplier=1.12,Description="Allied combat troops gain 12% damage for 8s. Replaces a weaker field-horn buff; multiple cries never stack."}
 C.Spells.Meteor={Name="Meteor Strike",Cost=100,Prepare=32,Cooldown=90,Range=80,Radius=11,Delay=2.5,Damage=140,BuildingDamage=70,Description="2.5s visible warning. Impact deals up to 140 splash damage, falling to 35% at the edge; buildings take 70. Leave the warning zone."}
 C.Spells.FrostNova={Name="Frost Nova",Cost=40,Prepare=16,Cooldown=40,Range=80,Radius=13,Duration=5,SlowMultiplier=.7,Description="Enemy ground troops move 30% slower for 5s. Attacks still work; repeated Nova refreshes, never stacks or permanently roots."}
 for _,id in {"Lightning","HealingAura","BattleCry","Meteor","FrostNova"}do if not table.find(C.SpellOrder,id)then table.insert(C.SpellOrder,id)end end
end
return D

