-- Pass 236: the Blacksmith forges six kinds of gear, three plain levels each, then one of two masteries.
-- Replaces the ~55 "every N seconds" land upgrades (kept in C.Upgrades as Retired, so old ids still resolve).
local F={}
local foot={"HeavyInfantry","Spearman","HeavyPolearm","Raider","ShieldInfantry"}
local shots={"Ranged","Mage"}
local horses={"Cavalry","RangedCavalry"}
local allFoot={"HeavyInfantry","Spearman","HeavyPolearm","Raider","ShieldInfantry","Ranged","Mage","Support","Handler"}
local towers={"Castle","Keep","WallTower","SentryTower","Outpost","SkywardTower"}
local roman={"I","II","III"}
F.Times={10,15,20};F.MasteryTime=20;F.MasteryCost=140
-- Totals[level] = the bonus a player has at that level (not added on top of the level before).
F.Order={"Blades","Bows","Armour","Horses","Siege","Walls"}
F.Tracks={
 Blades={Name="Blades",Who="Foot soldiers with swords, spears and axes",Model="blade",Costs={40,70,110},Classes=foot,
  Stats={{Effect="Damage",Label="damage",Totals={1.15,1.3,1.45}}},
  Masteries={
   {Id="ForgeSearingEdges",Name="Searing Edges",Model="fireblade",Text="Hits set enemies and buildings on fire for 4 seconds.",Effect={Trigger="Hit",Mode="Fire",Fraction=.5,Duration=4,Cooldown=6}},
   {Id="ForgeReapingAxes",Name="Reaping Axes",Model="cleaver",Text="Every 8 seconds a wide swing hits 3 more enemies.",Effect={Trigger="Hit",Mode="Cleave",Fraction=.55,Radius=5,Targets=3,Cooldown=8}}}},
 Bows={Name="Bows",Who="Archers, crossbows and wizards",Model="bow",Costs={40,70,110},Classes=shots,
  Stats={{Effect="Damage",Label="damage",Totals={1.15,1.3,1.45}}},
  Masteries={
   {Id="ForgeFrostTips",Name="Frost Tips",Model="frostarrows",Text="Hits slow enemies for 1.6 seconds.",Effect={Trigger="Hit",Mode="Frost",Duration=1.6,Cooldown=5}},
   {Id="ForgeVenomTips",Name="Venom Tips",Model="venomarrows",Text="Hits poison enemies for 4 seconds.",Effect={Trigger="Hit",Mode="Poison",Fraction=.9,Duration=4,Cooldown=6}}}},
 Armour={Name="Armour",Who="Everyone who fights on foot",Model="armor",Costs={50,85,130},Classes=allFoot,
  Stats={{Effect="MaxHealth",Label="health",Totals={1.15,1.3,1.45}}},
  Masteries={
   {Id="ForgeWardedPlate",Name="Warded Plate",Model="wardshield",Text="Blocks up to half of a hit, once every 16 seconds.",Effect={Trigger="Defense",Mode="Ward",Fraction=.12,Duration=4,Cooldown=16}},
   {Id="ForgeThornPlate",Name="Spiked Plate",Model="thornshield",Text="Melee attackers take a quarter of their hit back.",Effect={Trigger="Defense",Mode="Reflect",Fraction=.25,Radius=7,Cooldown=4}}}},
 Horses={Name="Horses",Who="Knights and all riders",Model="horse",Costs={50,90,135},Classes=horses,
  Stats={{Effect="Damage",Label="damage",Totals={1.1,1.2,1.3}},{Effect="MaxHealth",Label="health",Totals={1.1,1.2,1.3}}},
  Masteries={
   {Id="ForgeFrostCharge",Name="Frost Charge",Model="frostcharge",Text="After a run-up, the next hit is harder and slows.",Effect={Trigger="Hit",Mode="Charge",Travel=8,Fraction=.4,Duration=2,Cooldown=8}},
   {Id="ForgeStormLances",Name="Storm Lances",Model="stormlance",Text="After a run-up, lightning jumps to 2 more enemies.",Effect={Trigger="Hit",Mode="Lightning",Travel=8,Fraction=.45,Radius=6,Targets=2,Cooldown=8}}}},
 Siege={Name="Siege",Who="Rams, catapults, ballistas and trebuchets",Model="siege",Costs={45,75,115},Classes={"Siege"},
  Stats={{Effect="BuildingDamage",Label="damage to buildings",Totals={1.15,1.3,1.45}}},
  Masteries={
   {Id="ForgeBurningPitch",Name="Burning Pitch",Model="pitch",Text="Buildings you hit burn for 4 seconds.",Effect={Trigger="Hit",Mode="Fire",BuildingOnly=true,Fraction=.45,Duration=4,Cooldown=8}},
   {Id="ForgeEarthshaker",Name="Earthshaker",Model="quake",Text="Every 12 seconds a hit shakes 3 nearby troops.",Effect={Trigger="Hit",Mode="Quake",Fraction=.25,Radius=7,Targets=3,Duration=1.5,Cooldown=12}}}},
 Walls={Name="Walls",Who="Walls, towers and your Castle",Model="wall",Costs={50,85,130},
  Stats={{Key="DefenseHealth",Label="wall and tower health",Totals={1.12,1.24,1.36}},{Key="TowerDamage",Label="tower damage",Totals={1.1,1.2,1.3}}},
  Masteries={
   {Id="ForgeStormTowers",Name="Storm Towers",Model="stormtower",Text="Every 10 seconds tower shots jump to 2 more enemies.",Effect={Trigger="Hit",Mode="Lightning",Fraction=.3,Radius=6,Targets=2,Cooldown=10,SameLayer=true}},
   {Id="ForgeVenomTowers",Name="Venom Towers",Model="venomtower",Text="Tower shots poison enemies for 4 seconds.",Effect={Trigger="Hit",Mode="Poison",Fraction=.3,Duration=4,Cooldown=8}}}},
}
function F.id(track,level)return "Forge"..track..level end
function F.level(track,has)local n=0;for i=1,3 do if has(F.id(track,i))then n=i end end;return n end
function F.mastery(track,has)for _,m in F.Tracks[track].Masteries do if has(m.Id)then return m end end end
-- "+15% damage" lines for a level.
function F.effectLines(track,level)
 local lines={}
 for _,s in F.Tracks[track].Stats do lines[#lines+1]=string.format("+%d%% %s",math.floor((s.Totals[level]-1)*100+.5),s.Label)end
 return lines
end
function F.apply(C)
 local kept={}
 for _,id in C.UpgradeOrder do local r=C.Upgrades[id]
  if r.Building=="Blacksmith"then r.Retired=true;r.Building=nil;r.Buildings=nil else kept[#kept+1]=id end
 end
 C.UpgradeOrder=kept
 local mods={};for _,id in C.ResearchModifierOrder78 do if not C.Upgrades[id].Retired then mods[#mods+1]=id end end;C.ResearchModifierOrder78=mods
 for id in C.SpecialistResearch do if C.Upgrades[id]and C.Upgrades[id].Retired then C.SpecialistResearch[id]=nil end end
 local function add(id,r)r.Building="Blacksmith";r.Branch78="Forge";r.Tree78={Row=1,Column=1};C.Upgrades[id]=r;table.insert(C.UpgradeOrder,id)end
 for _,track in F.Order do local t=F.Tracks[track]
  for level=1,3 do
   local id,mod,effects=F.id(track,level),nil,{}
   for _,s in t.Stats do
    -- Levels multiply in the engine, so each one holds only the step from the level before.
    local step=s.Totals[level]/(s.Totals[level-1]or 1)
    if s.Key then effects[s.Key]=step
    else mod=mod or{};for _,class in t.Classes do mod[#mod+1]={Effect=s.Effect,Group=class,Value=step}end end
   end
   add(id,{DisplayName=t.Name.." "..roman[level],GoldCost=t.Costs[level],ResearchTime=F.Times[level],Effects=effects,Modifiers78=mod,
    RequiresUpgrades=level>1 and{F.id(track,level-1)}or{},Eligible=t.Who,Description=table.concat(F.effectLines(track,level),", ")..". "..t.Who..".",Focus145={Capability="Forge"}})
   if mod then table.insert(C.ResearchModifierOrder78,id)end
  end
  local kinds={}
  if t.Classes then for kind,d in C.Units do if table.find(t.Classes,d.CombatClass)and not d.MovementLayer and not d.NoResearchUpgrades then kinds[#kinds+1]=kind end end;table.sort(kinds)else kinds=towers end
  for i,m in t.Masteries do
   add(m.Id,{DisplayName=m.Name,GoldCost=F.MasteryCost,ResearchTime=F.MasteryTime,Effects={},RequiresUpgrades={F.id(track,3)},ExcludesUpgrades={t.Masteries[3-i].Id},
    Eligible=t.Who,Description=m.Text.." "..t.Who..".",Focus145={Kinds=kinds,Buildings=t.Classes==nil,Effect=m.Effect}})
  end
 end
 C.FocusIndex145={}
 for _,id in C.UpgradeOrder do for _,kind in C.Upgrades[id].Focus145 and C.Upgrades[id].Focus145.Kinds or{}do
  C.FocusIndex145[kind]=C.FocusIndex145[kind]or{};table.insert(C.FocusIndex145[kind],id)
 end end
 C.Buildings.Blacksmith.Description="Forge better weapons and armour for your whole army. Pick what to upgrade: blades, bows, armour, horses, siege or walls."
 C.Units.Crossbowman.Tooltip="Deals bonus damage to exposed armored troops. Deals normal damage to Shieldmen. Upgrade Bows at the Blacksmith."
end
-- Army strength grows with damage x health and with the square of numbers, so a bonus b is worth sqrt(b)-1 more troops.
-- Payback = the army value (gold) at which the upgrade beats spending the same gold on more troops.
function F.payback(track,level)
 local t=F.Tracks[track];local power=1
 for _,s in t.Stats do power*=s.Totals[level]/(s.Totals[level-1]or 1)end
 return t.Costs[level]/(math.sqrt(power)-1)
end
function F.test()
 local C=require(script.Parent.Constants);local R=require(script.Parent.RTSResearchRules78);local E=require(script.Parent.RTSGameplayRules)
 local owned={};local function has(id)return owned[id]==true end
 for _,track in F.Order do
  local last=0
  for level=1,3 do
   local p=F.payback(track,level)
   assert(p>last and p>=350 and p<=2500,track..level.." pays back at "..math.floor(p));last=p
   assert(R.allowed(C,F.id(track,level),has),track..level.." is not next");owned[F.id(track,level)]=true
  end
  local m=F.Tracks[track].Masteries
  assert(R.allowed(C,m[1].Id,has)and R.allowed(C,m[2].Id,has));owned[m[1].Id]=true
  assert(not R.allowed(C,m[2].Id,has),"both masteries of "..track)
  assert(F.level(track,has)==3 and F.mastery(track,has)==m[1])
 end
 local U=C.Units
 assert(math.abs(R.modifier(C,has,U.Swordsman,"Damage")-1.45)<1e-6 and math.abs(R.modifier(C,has,U.Knight,"MaxHealth")-1.3)<1e-6)
 assert(math.abs(R.modifier(C,has,U.Catapult,"BuildingDamage")-1.45)<1e-6 and R.modifier(C,has,U.Catapult,"Damage")==1)
 assert(math.abs(E.effect(C,has,"DefenseHealth",1)-1.36)<1e-6 and math.abs(E.effect(C,has,"TowerDamage",1)-1.3)<1e-6)
 assert(not R.allowed(C,"InfantryWeapons1",has)and not R.supports(C.Upgrades.InfantryWeapons1,"Blacksmith"),"old upgrades cannot be bought")
 for _,id in C.UpgradeOrder do for _,need in C.Upgrades[id].RequiresUpgrades or{}do assert(table.find(C.UpgradeOrder,need),id.." needs retired "..need)end end
 assert(table.find(C.UpgradeOrder,"KeepMuster2")and table.find(C.FocusIndex145.Swordsman,"ForgeSearingEdges")and table.find(C.FocusIndex145.Castle,"ForgeStormTowers"))
 return "RTSForge36: 6 tracks, balance and rules passed"
end
return F
