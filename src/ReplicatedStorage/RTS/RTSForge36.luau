-- Pass 237: the Blacksmith decides how your army fights. Every weapon group gets one damage type, your troops get one
-- kind of armour, and each can be made stronger twice. Three weapon groups with the same type make an army of that type.
-- A damage type can be swapped for gold at any time. The effects run in RTSFocusResearch145 (forge, bonus, strike).
-- The ~55 older land upgrades stay in C.Upgrades as Retired, so old ids still resolve.
local F={}
F.Order={"Blades","Bows","Horses","Siege","Towers","Armour"}
F.Slots={
 Blades={Name="Blades",Who="Swords, spears and axes",Model="blade",Classes={"HeavyInfantry","Spearman","HeavyPolearm","Raider","ShieldInfantry"}},
 Bows={Name="Bows",Who="Archers, crossbows and wizards",Model="bow",Classes={"Ranged","Mage"}},
 Horses={Name="Horses",Who="Knights and all riders",Model="horse",Classes={"Cavalry","RangedCavalry"}},
 Siege={Name="Siege",Who="Rams, catapults, ballistas and trebuchets",Model="siege",Classes={"Siege"}},
 Towers={Name="Towers",Who="Your Castle and all towers",Model="wall",Buildings={"Castle","Keep","WallTower","SentryTower","Outpost","SkywardTower"}},
 Armour={Name="Armour",Who="Every troop on foot or horse",Model="armor",Armour=true,Classes={"HeavyInfantry","Spearman","HeavyPolearm","Raider","ShieldInfantry","Ranged","Mage","Support","Handler","Cavalry","RangedCavalry"}},
}
F.Elements={"Steel","Fire","Frost","Poison","Storm","Blood"}
F.Armours={"Plate","Light","Ward","Spikes"}
-- Share = the size of the effect at strength 1.
F.Choices={
 Steel={Name="Steel",Model="cleaver",Mode="Steel",Share=.18,Color=Color3.fromRGB(190,208,226),Good="Everything. No tricks, no weakness"},
 Fire={Name="Fire",Model="fire",Mode="Fire",Share=.3,Burn=.7,Color=Color3.fromRGB(255,152,56),Good="Castles, towers and walls"},
 Frost={Name="Frost",Model="frost",Mode="Frost",Share=.35,Slow=1.5,Color=Color3.fromRGB(134,216,250),Good="Knights and troops that run away"},
 Poison={Name="Poison",Model="poison",Mode="Poison",Share=.07,Color=Color3.fromRGB(140,226,96),Good="Knights, Kings and other big troops"},
 Storm={Name="Storm",Model="storm",Mode="Lightning",Share=.35,Color=Color3.fromRGB(180,176,255),Good="Big crowds"},
 Blood={Name="Blood",Model="blood",Mode="Blood",Share=.25,Color=Color3.fromRGB(236,92,92),Good="Long fights far from home"},
 Plate={Name="Heavy plate",Model="armor3",Health=1.2,Speed=.93,Color=Color3.fromRGB(190,208,226),Good="Holding the line"},
 Light={Name="Light boots",Model="boots",Health=1.05,Speed=1.12,Color=Color3.fromRGB(232,178,62),Good="Raids and quick attacks"},
 Ward={Name="Rune shield",Model="wardshield",Health=1.08,Resist={.5,.6,.7},Color=Color3.fromRGB(120,170,255),Good="Enemies with fire, frost, poison or storm"},
 Spikes={Name="Spikes",Model="thornshield",Health=1.05,Color=Color3.fromRGB(170,180,196),Good="Swords, spears and knights"},
}
F.ChoiceCost,F.ChoiceTime=50,10
F.LevelCosts,F.LevelTimes={[2]=70,[3]=110},{[2]=15,[3]=20}
F.LevelBonus={1,1.1,1.2}  -- damage of a weapon group at each strength
F.LevelHealth={1,1.12,1.24} -- health from armour, and health of towers and walls
F.Power={1,1.4,1.8}       -- how much of Share a strength gives
F.ArmySize,F.ArmyPower=3,1.35
F.ChainSiege=.15 -- a siege shot already hits a crowd, so its lightning is smaller
F.WeaponOf,F.ArmourOf={},{}

function F.choices(slot)return F.Slots[slot].Armour and F.Armours or F.Elements end
function F.id(slot,choice)return"Forge"..slot..choice end -- choice = a damage type or armour, or 2 / 3 for the strength
function F.choice(slot,has)for _,c in F.choices(slot)do if has(F.id(slot,c))then return c end end;return nil end
function F.level(slot,has)
 if not F.choice(slot,has)then return 0 end
 return has(F.id(slot,3))and 3 or has(F.id(slot,2))and 2 or 1
end
-- The damage type that three or more weapon groups share (nil when mixed), and how many groups have the most common one.
function F.army(has)
 local n,best,most={},nil,0
 for _,slot in F.Order do local c=not F.Slots[slot].Armour and F.choice(slot,has)
  if c then n[c]=(n[c]or 0)+1;if n[c]>most then best,most=c,n[c]end end
 end
 return most>=F.ArmySize and best or nil,most,best
end
function F.power(slot,has,choice)
 choice=choice or F.choice(slot,has);if not choice then return 0 end
 return F.Power[math.max(1,F.level(slot,has))]*(not F.Slots[slot].Armour and F.army(has)==choice and F.ArmyPower or 1)
end
-- What a choice does, with the numbers it has right now.
function F.text(slot,choice,power,level)
 local d=F.Choices[choice]
 local function pct(x)return math.floor(x*100+.5).."%"end
 if choice=="Steel"then return"Every hit does +"..pct(d.Share*power).." damage."
 elseif choice=="Fire"then return"Buildings take +"..pct(d.Share*power).." damage. Troops you hit burn for 3 seconds."
 elseif choice=="Frost"then return string.format("Slows troops for %.1f seconds. Slowed troops take +%s damage.",d.Slow*power,pct(d.Share*power))
 elseif choice=="Poison"then return"Troops lose "..pct(d.Share*power).." of their full health over 4 seconds."
 elseif choice=="Storm"then return"Every 3 seconds lightning jumps to 3 more enemies for "..pct((slot=="Siege"and F.ChainSiege or d.Share)*power).." of the hit."
 elseif choice=="Blood"then return(slot=="Towers"and"Towers repair themselves by "or"Your troops heal ")..pct(d.Share*power).." of the damage they do."
 elseif choice=="Plate"then return"+20% health, but troops walk 7% slower."
 elseif choice=="Light"then return"Troops walk 12% faster. +5% health."
 elseif choice=="Ward"then return"Fire, frost, poison and storm hurt you "..pct(d.Resist[math.max(1,level or 1)]).." less. +8% health."
 else return"Attackers with melee weapons take a quarter of their hit back. +5% health."end
end
function F.levelText(slot,level)
 local b=math.floor((F.LevelBonus[level]-1)*100+.5);local h=math.floor((F.LevelHealth[level]-1)*100+.5)
 if slot=="Armour"then return"+"..h.."% health"end
 return"+"..b.."% damage"..(slot=="Towers"and", +"..h.."% health"or"").." and a stronger effect"
end
local roman={"I","II","III"}
function F.apply(C)
 local kept={}
 for _,id in C.UpgradeOrder do local r=C.Upgrades[id]
  if r.Building=="Blacksmith"then r.Retired=true;r.Building=nil;r.Buildings=nil else kept[#kept+1]=id end
 end
 C.UpgradeOrder=kept
 local mods={};for _,id in C.ResearchModifierOrder78 do if not C.Upgrades[id].Retired then mods[#mods+1]=id end end;C.ResearchModifierOrder78=mods
 for id in C.SpecialistResearch do if C.Upgrades[id]and C.Upgrades[id].Retired then C.SpecialistResearch[id]=nil end end
 local function add(id,r)
  r.Building="Blacksmith";r.Branch78="Forge";r.Tree78={Row=1,Column=1};r.Effects=r.Effects or{};C.Upgrades[id]=r;table.insert(C.UpgradeOrder,id)
  if r.Modifiers78 then table.insert(C.ResearchModifierOrder78,id)end
 end
 local function each(slot,...) -- one modifier per troop class
  local list={};for _,m in{...}do for _,class in F.Slots[slot].Classes do list[#list+1]={Effect=m[1],Group=class,Value=m[2]}end end;return list
 end
 for _,slot in F.Order do local s=F.Slots[slot]
  local kinds=s.Buildings and table.clone(s.Buildings)or{}
  if s.Classes then for kind,d in C.Units do if table.find(s.Classes,d.CombatClass)and not d.MovementLayer and not d.NoResearchUpgrades then kinds[#kinds+1]=kind end end;table.sort(kinds)end
  for _,kind in kinds do if s.Armour then F.ArmourOf[kind]=true else F.WeaponOf[kind]=slot end end
  local ids={};for _,choice in F.choices(slot)do ids[#ids+1]=F.id(slot,choice)end
  for i,choice in F.choices(slot)do local d=F.Choices[choice]
   local others=table.clone(ids);table.remove(others,i)
   local effect=not s.Armour and{Trigger="Hit",Mode=d.Mode,Forge=true,Cooldown=choice=="Storm"and 3 or 0,Fraction=choice=="Storm"and(slot=="Siege"and F.ChainSiege or d.Share)or nil,Radius=6,Targets=3}
    or choice=="Spikes"and{Trigger="Defense",Mode="Reflect",Fraction=.25,Radius=7,Cooldown=2}or nil
   add(ids[i],{DisplayName=s.Name..": "..d.Name,GoldCost=F.ChoiceCost,ResearchTime=F.ChoiceTime,RequiresUpgrades={},Swaps=others,Forge={Slot=slot,Choice=choice},Eligible=s.Who,
    Description=F.text(slot,choice,1,1),Modifiers78=s.Armour and each(slot,{"MaxHealth",d.Health},{"MoveSpeed",d.Speed or 1})or nil,Focus145={Kinds=kinds,Buildings=s.Buildings~=nil,Effect=effect}})
  end
  for level=2,3 do
   -- Levels multiply in the engine, so each one holds only the step from the level before.
   local b,h=F.LevelBonus[level]/F.LevelBonus[level-1],F.LevelHealth[level]/F.LevelHealth[level-1]
   add(F.id(slot,level),{DisplayName=s.Name.." "..roman[level],GoldCost=F.LevelCosts[level],ResearchTime=F.LevelTimes[level],Eligible=s.Who,Forge={Slot=slot,Level=level},
    RequiresUpgrades=level==3 and{F.id(slot,2)}or{},RequiresAny=ids,Description=F.levelText(slot,level)..". "..s.Who..".",Focus145={Capability="Forge"},
    Effects=slot=="Towers"and{DefenseHealth=h,TowerDamage=b}or{},Modifiers78=s.Armour and each(slot,{"MaxHealth",h})or s.Classes and each(slot,{"Damage",b})or nil})
  end
 end
 C.FocusIndex145={}
 for _,id in C.UpgradeOrder do for _,kind in C.Upgrades[id].Focus145 and C.Upgrades[id].Focus145.Kinds or{}do
  C.FocusIndex145[kind]=C.FocusIndex145[kind]or{};table.insert(C.FocusIndex145[kind],id)
 end end
 C.Buildings.Blacksmith.Description="Decide how your army fights. Give each group of troops a damage type: steel, fire, frost, poison, storm or blood. Then pick your armour."
 C.Units.Crossbowman.Tooltip="Deals bonus damage to exposed armored troops. Deals normal damage to Shieldmen. Choose what your Bows do at the Blacksmith."
end
-- Bots play one damage type all match, with the armour that fits it. They never pay to swap.
local botArmour={Steel="Plate",Fire="Plate",Frost="Light",Poison="Light",Storm="Ward",Blood="Spikes"}
function F.botWants(r,has,style)
 local f=r.Forge
 if not f or not f.Choice then return true end
 return F.choice(f.Slot,has)==nil and f.Choice==(F.Slots[f.Slot].Armour and botArmour[style]or style)
end
-- Army strength grows with damage x health and with the square of numbers, so a bonus b is worth sqrt(b)-1 more troops.
-- Payback = the army value (gold) at which Steel at this strength beats spending the same gold on more troops.
function F.payback(level)
 local function strength(l)return l==0 and 1 or F.LevelBonus[l]*(1+F.Choices.Steel.Share*F.Power[l])end
 return(level==1 and F.ChoiceCost or F.LevelCosts[level])/(math.sqrt(strength(level)/strength(level-1))-1)
end
function F.test()
 local C=require(script.Parent.Constants);local R=require(script.Parent.RTSResearchRules78);local E=require(script.Parent.RTSGameplayRules)
 local owned={};local function has(id)return owned[id]==true end
 local function buy(id)assert(R.allowed(C,id,has),id.." cannot be bought");for _,o in C.Upgrades[id].Swaps or{}do owned[o]=nil end;owned[id]=true end
 local function near(a,b)return math.abs(a-b)<1e-6 end
 local last=0;for level=1,3 do local p=F.payback(level);assert(p>last and p>=350 and p<=2500,"strength "..level.." pays back at "..math.floor(p));last=p end
 assert(not R.allowed(C,"ForgeBlades2",has),"strength needs a damage type first")
 for _,slot in F.Order do for _,c in F.choices(slot)do assert(F.Choices[c]and #F.text(slot,c,1,1)>10);buy(F.id(slot,c));assert(F.choice(slot,has)==c,"swap "..slot..c)end end
 for _,slot in{"Blades","Bows","Siege"}do buy(F.id(slot,"Fire"))end
 assert(F.army(has)==nil or F.army(has)=="Fire");assert(F.army(has)=="Fire"and near(F.power("Blades",has),1.35)and near(F.power("Horses",has),1))
 buy("ForgeBlades2");buy("ForgeBlades3");assert(F.level("Blades",has)==3 and near(F.power("Blades",has),1.8*1.35))
 buy("ForgeBladesFrost");assert(F.level("Blades",has)==3 and F.army(has)==nil,"a swap keeps the strength and breaks up the army")
 buy("ForgeArmourPlate");buy("ForgeArmour2");buy("ForgeArmour3");buy("ForgeTowers2");buy("ForgeTowers3")
 local U=C.Units
 assert(near(R.modifier(C,has,U.Swordsman,"Damage"),1.2)and near(R.modifier(C,has,U.Knight,"MaxHealth"),1.2*1.24)and near(R.modifier(C,has,U.Knight,"MoveSpeed"),.93))
 assert(near(E.effect(C,has,"DefenseHealth",1),1.24)and near(E.effect(C,has,"TowerDamage",1),1.2))
 -- the strongest possible weapon stays under a doubled hit
 assert(1.2*(1+F.Choices.Steel.Share*1.8*F.ArmyPower)<2)
 assert(F.WeaponOf.Swordsman=="Blades"and F.WeaponOf.Catapult=="Siege"and F.WeaponOf.Castle=="Towers"and F.ArmourOf.Knight and not F.ArmourOf.Catapult)
 local none=function()return false end
 assert(F.botWants(C.Upgrades.ForgeBladesFire,none,"Fire")and not F.botWants(C.Upgrades.ForgeBladesFrost,none,"Fire")and not F.botWants(C.Upgrades.ForgeBladesFire,has,"Fire"))
 assert(not R.allowed(C,"InfantryWeapons1",has)and not R.supports(C.Upgrades.InfantryWeapons1,"Blacksmith"),"old upgrades cannot be bought")
 for _,id in C.UpgradeOrder do for _,need in C.Upgrades[id].RequiresUpgrades or{}do assert(table.find(C.UpgradeOrder,need),id.." needs retired "..need)end end
 assert(table.find(C.UpgradeOrder,"KeepMuster2")and table.find(C.FocusIndex145.Castle,"ForgeTowersStorm"))
 return"RTSForge36: 6 slots, damage types, swaps, armies and balance passed"
end
return F
