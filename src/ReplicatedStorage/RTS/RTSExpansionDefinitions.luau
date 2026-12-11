-- Expansion catalog: no legacy price or Farm progression overrides.
local E={}
function E.apply(C)
 C.Version="10.2.52"
 C.Expansion={Tick=.25,NavalMaps={Silverlake=true,Solo_Silverlake=true,SaltwindCoast=true,SaltwindBanners=true},WaterStep=4,FlightAltitude=14,FerryCapacity=6,FerryShoreRadius=12,FerryShoreMaxHeight=2.5,FishingPerSecond=.2,FishingDamageLock=5,TrapArm=5,TrapDetection=20}
 C.Loans={Amounts={100,200,400},Interest=.25,Deadline=240,PenaltySeconds=180,CapMultiplier=.75,SuccessfulLimit=2}
 local function unit(id,d)
  d.DisplayName=d.DisplayName or id;d.AggroRange=d.AggroRange or d.AttackRange+6;d.VisionRadius=d.VisionRadius or 38
  d.CanAttackUnits=(d.AttackDamage or 0)>0;d.CanAttackBuildings=d.CanAttackBuildings==true;d.TargetLayer=d.MovementLayer
  d.CanCrossWater=true;d.Ranged=true;d.BonusDamage=d.BonusDamage or{};d.Tags=d.Tags or{};C.Units[id]=d
  C.UnitRoles[id]={Role=d.Role,StrongAgainst=d.Strength,WeakAgainst=d.Weakness};d.CounterHint="Strong: "..d.Strength.."\nWeakness: "..d.Weakness;d.Tooltip=d.Tooltip.."\n"..d.CounterHint
 end
 unit("FishingBoat",{DisplayName="Fishing Skiff",GoldCost=25,TrainTime=14,Housing=1,MaxHealth=110,WalkSpeed=10,AttackDamage=0,AttackRange=0,AttackCooldown=999,MovementLayer="Sea",CombatClass="CivilianBoat",Role="Water economy",Strength="Holding fishing shoals",Weakness="Galleys and shore fire",Tooltip="Move to a marked shoal to gather 12 gold/min. One boat per shoal; three per player. Taking damage pauses fishing for 5s."})
 unit("Ferry",{DisplayName="Troop Ferry",GoldCost=55,TrainTime=20,Housing=2,MaxHealth=240,WalkSpeed=10,AttackDamage=0,AttackRange=0,AttackCooldown=999,MovementLayer="Sea",CombatClass="Transport",Role="Flanking transport",Strength="Moving six friendly foot troops around defenses",Weakness="Galleys, shore towers; passengers die if sunk",Tooltip="Six unmounted foot troops; no Kings, siege or Beast Tamer packs. Use Board with troops and a friendly ferry selected. Board and unload beside any clear, low shore; no landing marker required. Loaded ferries cannot be sold."})
 unit("ArrowGalley",{DisplayName="Arrow Galley",GoldCost=65,TrainTime=24,Housing=3,MaxHealth=260,WalkSpeed=12,AttackDamage=18,AttackRange=24,AttackCooldown=1.7,ProjectileSpeed=85,MovementLayer="Sea",CombatClass="Naval",CanAttackBuildings=true,CanTargetSea=true,CanTargetGround=true,BuildingDamageMultiplier=.45,Role="Naval screening",Strength="Fishing boats, ferries and exposed fire barges",Weakness="Tower fire and screened fire barges",Tooltip="Direct arrow volleys. Shorter range than every defensive tower."})
 unit("FireBarge",{DisplayName="Fire Barge",GoldCost=75,TrainTime=27,Housing=3,MaxHealth=190,WalkSpeed=8,AttackDamage=26,AttackRange=16,AttackCooldown=3,ProjectileSpeed=45,SplashRadius=4,SplashDamageMultiplier=.4,DamageCategory="Splash",MovementLayer="Sea",CombatClass="Naval",CanAttackBuildings=true,CanTargetSea=true,CanTargetGround=true,BuildingDamageMultiplier=.6,Role="Naval splash",Strength="Concentrated boats and coastal infantry",Weakness="Galley kiting, spread formations and towers",Tooltip="A slow, fragile pitch launcher. Requires an escort; cannot target aircraft."})
 unit("Gryphon",{DisplayName="Gryphon Rider",GoldCost=100,TrainTime=30,Housing=3,MaxHealth=160,WalkSpeed=17,AttackDamage=20,AttackRange=14,AttackCooldown=2,ProjectileSpeed=75,MovementLayer="Air",CombatClass="Flying",CanAttackBuildings=false,CanTargetAir=true,CanTargetGround=true,Role="Air interception",Strength="Unsupported Wyverns and exposed support troops",Weakness="Skyward Towers and concentrated interceptors",Tooltip="A vulnerable interceptor, not a siege weapon. Cannot enter caves or shoot through roofs."})
 unit("Wyvern",{DisplayName="Ash Wyvern",GoldCost=130,TrainTime=36,Housing=4,MaxHealth=145,WalkSpeed=14,AttackDamage=24,AttackRange=22,AttackCooldown=3.4,ProjectileSpeed=42,SplashRadius=4,SplashDamageMultiplier=.35,DamageCategory="Splash",MovementLayer="Air",CombatClass="Flying",CanAttackBuildings=true,CanTargetGround=true,CanTargetSea=true,BuildingDamageMultiplier=.45,Role="Air formation pressure",Strength="Packed troops away from anti-air cover",Weakness="Gryphons and Skyward Towers",Tooltip="Ground/sea splash only. Fragile and expensive; cannot hit other aircraft. Covered units are protected by terrain."})
 for id,d in pairs(C.Units)do
  d.TargetLayer=d.TargetLayer or "Ground"
  if d.CanTargetGround==nil then d.CanTargetGround=d.MovementLayer~="Sea"end
  if d.CanTargetSea==nil then d.CanTargetSea=d.Ranged==true and d.TargetLayer~="Air"end
 end
 local function building(id,d)C.Buildings[id]=d;d.Factory=id;C.Features[id]=true;table.insert(C.BuildMenuOrder,id)end
 building("Dock",{DisplayName="River Dock",GoldCost=65,BuildTime=24,BuildWeight=1.5,MaxHealth=650,Size=Vector3.new(10,6,8),VisionRadius=38,Trains={"FishingBoat","Ferry","ArrowGalley","FireBarge"},NavalOnly=true,Description="Harbour for fishing, transport and combat boats. Available on Silverlake (including Solo), Saltwind Coast and Saltwind Banners. Build on a clear supported bank within 18 studs of navigable water. Two docks maximum."})
 -- Economy's Dock sits beside the basic construction options, rather than at the end of the full roster.
 local dockIndex=table.find(C.BuildMenuOrder,"Dock");if dockIndex then table.remove(C.BuildMenuOrder,dockIndex)end
 table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"BuildHut")or 2)+1,"Dock")
 building("Aviary",{DisplayName="Royal Aviary",GoldCost=100,BuildTime=32,BuildWeight=2,MaxHealth=650,Size=Vector3.new(12,11,12),VisionRadius=38,Trains={"Gryphon","Wyvern"},RequiresBuilding="Barracks",Description="Recruits Gryphon Riders and Ash Wyverns. Skyward Towers are available without this building; flying units cannot shelter in garrisons."})
 building("SkywardTower",{DisplayName="Skyward Tower",GoldCost=60,BuildTime=19,BuildWeight=1,MaxHealth=600,Size=Vector3.new(7,12,7),VisionRadius=44,AttackRange=40,Damage=38,AttackCooldown=1.8,ProjectileSpeed=110,Ranged=true,CanTargetAir=true,CanTargetGround=false,CanTargetSea=false,Description="Fires on aircraft only. Available without a Royal Aviary."})
 building("Bank",{DisplayName="Royal Bank",GoldCost=150,BuildTime=32,BuildWeight=1.5,MaxHealth=750,Size=Vector3.new(12,9,10),VisionRadius=30,Description="Borrow 100/200/400G; repay 125/250/500G within 4 minutes. Default reduces recruitment housing capacity by 25% for 3 minutes. One outstanding loan; two successful loans per match; no borrowing after a default. Destruction does not erase debt."})
 building("SnareTrap",{DisplayName="Rope Snare",GoldCost=20,BuildTime=8,BuildWeight=.25,MaxHealth=45,Size=Vector3.new(3,.4,3),VisionRadius=0,Trap=true,Description="Arms after 5s. One use: roots one ground enemy for 2s, then grants 6s control immunity. Scouts detect traps within 20; destroy revealed traps from range. Cannot trigger on boats or aircraft."})
 building("CaltropTrap",{DisplayName="Caltrop Bed",GoldCost=25,BuildTime=9,BuildWeight=.25,MaxHealth=50,Size=Vector3.new(4,.4,4),VisionRadius=0,Trap=true,Description="Arms after 5 seconds. Deals splash damage to nearby ground units once, with extra damage against cavalry. Scouts can reveal it and ranged attacks can clear it."})
 C.BuildingLimits.Bank=1;C.BuildingLimits.Dock=2;C.BuildingLimits.Aviary=2;C.BuildingLimits.SkywardTower=4;C.BuildingLimits.SnareTrap=4;C.BuildingLimits.CaltropTrap=4
 for id,height in {Dock=.325,Aviary=3,SkywardTower=3,Bank=3,SnareTrap=.06,CaltropTrap=.06}do C.Buildings[id].PlacementPivotHeight=height end
 for id,n in {FishingBoat=3,Ferry=2,ArrowGalley=3,FireBarge=2,Gryphon=5,Wyvern=3}do C.UnitLimits.Overrides[id]=n end
 for _,id in {"WallTower","Watchtower","Keep","Outpost","WizardTower"}do C.Buildings[id].CanTargetGround=true;C.Buildings[id].CanTargetSea=true;C.Buildings[id].CanTargetAir=false end
 C.Units.Bola.CanTargetSea=false;C.Units.BeastTamer.CanTargetSea=false
 -- bows, slings and spells reach fliers too; melee, siege and ships keep their own rules
 for _,id in {"Bowman","Longbowman","MountedArcher","Bola","Wizard","BeastTamer"}do C.Units[id].CanTargetAir=true end
 C.Units.Scout.Tooltip..=" Scouts reveal enemy traps within 20 studs with clear sight."
 C.Castle.CanTargetGround=true;C.Castle.CanTargetSea=true;C.Castle.CanTargetAir=false
 local research={
  ObsidianHulls={DisplayName="Obsidian Hulls",Building="Dock",GoldCost=180,ResearchTime=75,RequiresUpgrades={"HullBracing"},Effects={},Description="All your boats can sail molten lava safely. Does not protect troops on foot. Ferry passengers remain aboard until safe dry ground is available.",Eligible="All owned sea units"},
  NetWeaving={DisplayName="Woven Nets",Building="Dock",GoldCost=100,ResearchTime=50,Effects={},Description="Fishing Skiffs gather 20% faster. Shoal occupancy and three-skiff limit remain."},
  HullBracing={DisplayName="Braced Hulls",Building="Dock",GoldCost=120,ResearchTime=60,Effects={},Description="Newly recruited boats gain 15% maximum health. Does not change range, speed or passenger protection."},
  SkyHarness={DisplayName="Flight Harness",Building="Aviary",GoldCost=150,ResearchTime=65,Effects={},Description="Newly recruited flying units gain 10% maximum health. Skyward Towers remain effective counters."},
 }
 for _,u in C.Units do if u.MovementLayer=="Sea"then u.Tooltip..=" Lava requires Obsidian Hulls research at a River Dock."end end
 for id,d in pairs(research)do C.Upgrades[id]=d;table.insert(C.UpgradeOrder,id)end
 C.BuildingLevels.Bank={{Cost=100,Time=35,HP=200,Summary="+200 HP; vaulted counting chamber. Loan interest and limits do not change."}}
 C.BuildingLevels.Dock={{Cost=90,Time=35,HP=200,Production=.1,Summary="+200 HP; +10% local recruitment; timber slipway and crane."}}
 C.BuildingLevels.Aviary={{Cost=130,Time=40,HP=200,Production=.1,Summary="+200 HP; +10% local recruitment; raised nesting gallery."}}
 C.BuildingLevels.SkywardTower={{Cost=95,Time=35,HP=150,Damage=4,Summary="+150 HP and +4 anti-air damage; reinforced ballista crown."}}
 require(script.Parent.RTSNavyDefinitions).apply(C)
end
function E.canTarget(def,target)
 local layer=target:GetAttribute("RTS_TargetLayer")or "Ground"
 if layer=="Air"then return def.CanTargetAir==true end
 if layer=="Sea"then return def.CanTargetSea==true end
 return def.CanTargetGround~=false
end
function E.nearWater(map,position,radius,kind)
 local rules=require(script.Parent.RTSNavalRules)
 return rules.shoreAccess(map,position,radius,rules.dockWater(kind,true))
end
return E
