-- Naval roster extends the established expansion definitions and production queues.
local N={}
function N.apply(C)
 local function vessel(id,name,class,cost,time,housing,hp,speed,damage,range,cooldown,beam,length,height,role,strong,weak)
  local d=C.Units[id]or{};C.Units[id]=d
  for k,v in {DisplayName=name,NavalClass=class,Category="Navy",GoldCost=cost,TrainTime=time,Housing=housing,MaxHealth=hp,WalkSpeed=speed,AttackDamage=damage,AttackRange=range,AttackCooldown=cooldown,AggroRange=range+6,VisionRadius=math.max(38,range+8),MovementLayer="Sea",TargetLayer="Sea",CombatClass=damage>0 and"Naval"or id=="Ferry"and"Transport"or"CivilianBoat",CanCrossWater=true,Ranged=true,CanAttackUnits=damage>0,CanAttackBuildings=damage>0,CanTargetSea=damage>0,CanTargetGround=damage>0,CanTargetAir=false,ProjectileSpeed=100,BuildingDamageMultiplier=class=="Ocean"and .65 or .45,NavalBeam=beam,NavalLength=length,NavalClearance=height,NavalDraft=class=="Ocean"and 1.2 or .55,Role=role,Strength=strong,Weakness=weak}do d[k]=v end
  d.BonusDamage={};d.Tags={Navy=true};d.SplashRadius=nil;d.SplashDamageMultiplier=nil;d.DamageCategory=nil
  d.NavalWeapon=damage>0 and(id=="RiverScout"or id=="ArrowGalley")and"Bolt"or damage>0 and"Cannon"or nil
  d.Tooltip=role..". Strong: "..strong..". Weakness: "..weak..". ".."Sails rivers, lakes and oceans. The entire hull needs enough clearance and depth. Lava requires Obsidian Hulls."
  d.CounterHint="Strong: "..strong.."\nWeakness: "..weak
  C.UnitRoles[id]={Role=role,StrongAgainst=strong,WeakAgainst=weak}
 end
 vessel("FishingBoat","River Fishing Skiff","River",25,14,1,100,10,0,0,999,2.2,3.8,2.3,"Fishing economy","Unoccupied fishing shoals","Any armed ship")
 vessel("RiverScout","River Scout","River",35,12,1,90,16,6,17,1.8,2.0,3.4,2.3,"Fast reconnaissance","Finding routes and spotting fleets","Patrol boats and towers")
 C.Units.RiverScout.VisionRadius=58
 vessel("ArrowGalley","River Patrol Boat","River",65,22,2,180,12,15,23,1.6,2.6,4.4,3.0,"River escort","Scouts, fishing boats and transports","Gunboats and shore defenses")
 vessel("FireBarge","River Gunboat","River",100,29,3,240,8.5,30,28,2.8,2.9,5.0,2.8,"Heavy river support","Grouped river boats and shore infantry","Fast flanking boats and ocean ships")
 C.Units.FireBarge.SplashRadius=3;C.Units.FireBarge.SplashDamageMultiplier=.4;C.Units.FireBarge.DamageCategory="Splash"
 vessel("Ferry","River Transport","River",60,20,2,220,11,0,0,999,2.9,5.2,2.5,"Six-troop transport","Moving foot troops around defenses","Escort required; passengers die if sunk")
 C.Units.Ferry.TransportCapacity=C.Expansion.FerryCapacity
 vessel("PatrolShip","Patrol Ship","Ocean",150,30,3,420,15,24,30,1.5,5,10,5.3,"Ocean reconnaissance and escort","Small vessels and transports","Destroyers and focused fire")
 vessel("Destroyer","Destroyer","Ocean",280,40,4,720,12,48,35,2,6.5,14,6.3,"Balanced ocean combat","Patrol ships and exposed cruisers","Battleships and shore batteries")
 vessel("Cruiser","Cruiser","Ocean",460,55,5,1100,9,80,39,2.8,8.5,19,7.4,"Fleet fire support","Grouped fleets and coastal positions","Destroyer flanks and battleships")
 C.Units.Cruiser.SplashRadius=4.5;C.Units.Cruiser.SplashDamageMultiplier=.45;C.Units.Cruiser.DamageCategory="Splash"
 vessel("Battleship","Battleship","Ocean",750,75,7,1900,6.5,140,43,4,10.5,25,8.6,"Heavy coastal bombardment","Fortifications and slow fleets","Very costly; slow turns and vulnerable flanks")
 C.Units.Battleship.SplashRadius=5.5;C.Units.Battleship.SplashDamageMultiplier=.4;C.Units.Battleship.DamageCategory="Splash"
 local dock=C.Buildings.Dock
 dock.Category="Navy";dock.Trains={"RiverScout","FishingBoat","ArrowGalley","FireBarge","Ferry"};dock.NavalClass="River"
 dock.Description="Produces compact boats and six-troop transports. Build on a low, clear river, lake, ocean or lava shore. Launching into lava requires Obsidian Hulls. Two River Docks maximum."
 C.Buildings.OceanDock={DisplayName="Ocean Dock",Category="Navy",Factory="OceanDock",GoldCost=160,BuildTime=40,BuildWeight=2,MaxHealth=950,Size=Vector3.new(16,7,12),PlacementPivotHeight=.325,VisionRadius=44,NavalOnly=true,NavalClass="Ocean",Trains={"PatrolShip","Destroyer","Cruiser","Battleship"},Description="A timber-and-stone dockyard for support boats and warships. Build on a low, supported shore by water or lava. Each ship needs enough room and depth to launch. Lava launches require Obsidian Hulls. Two maximum."}
 C.Features.OceanDock=true;C.BuildingLimits.OceanDock=2
 if not table.find(C.BuildMenuOrder,"OceanDock")then table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"Dock")or #C.BuildMenuOrder)+1,"OceanDock")end
 C.BuildingLevels.OceanDock={{Cost=160,Time=45,HP=300,Production=.1,Summary="+300 HP and +10% local ship production; reinforced harbour crane."}}
 for id,n in {RiverScout=5,FishingBoat=3,Ferry=2,ArrowGalley=5,FireBarge=3,PatrolShip=5,Destroyer=4,Cruiser=3,Battleship=2}do C.UnitLimits.Overrides[id]=n end
 for _,id in {"ObsidianHulls","HullBracing"}do C.Upgrades[id].Buildings={"Dock","OceanDock"}end
end
return N
