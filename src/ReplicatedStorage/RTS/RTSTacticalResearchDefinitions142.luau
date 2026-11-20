-- Tactical ammunition uses the existing research catalogue and shared Constants.
local D={}
function D.apply(C)
 C.TacticalResearch142={BurnSeconds=3,BurnDamageFraction=.45,PierceDamageFraction=.55,PierceDistance=8,PierceWidth=1.5,AIMinimumCrossbows=2,AICrowdCell=6,AICrowdThreshold=3}
 local fire=C.Upgrades.WarArrows
 fire.DisplayName="Incendiary Bolts";fire.Building="Blacksmith";fire.Buildings=nil
 fire.GoldCost=230;fire.ResearchTime=0;fire.RequiresUpgrades={"Fletching"};fire.ExcludesUpgrades={"BodkinPractice"}
 fire.Effects={};fire.Modifiers78=nil;fire.Icon78="Flame";fire.Branch78="Archery";fire.Tree78={Row=2,Column=1}
 fire.Doctrine78=true;fire.Focus={Row=2,Column=1}
 fire.Eligible="Existing and future Crossbowmen"
 fire.Description="Crossbow hits ignite one ground troop for 3 seconds, dealing 45% of the bolt's raw damage over time. Fire does not stack; another hit refreshes it. Direct-damage resistance still applies. No building, naval or air ignition. Choose this or Penetrating Bolts for the match."
 local pierce=C.Upgrades.BodkinPractice
 pierce.DisplayName="Penetrating Bolts";pierce.Building="Blacksmith";pierce.Buildings=nil
 pierce.GoldCost=230;pierce.ResearchTime=0;pierce.RequiresUpgrades={"Fletching"};pierce.ExcludesUpgrades={"WarArrows"}
 pierce.Effects={};pierce.Modifiers78=nil;pierce.Icon78="Bow";pierce.Branch78="Archery";pierce.Tree78={Row=2,Column=2}
 pierce.Doctrine78=true;pierce.Focus={Row=2,Column=2}
 pierce.Eligible="Existing and future Crossbowmen"
 pierce.Description="A Crossbow bolt can hit one additional visible ground troop up to 8 studs directly behind its first troop target, for 55% normal damage. Solid cover stops penetration. Spread out or flank to counter it. Direct-damage resistance still applies. Choose this or Incendiary Bolts for the match."
 C.SpecialistResearch.WarArrows=nil;C.SpecialistResearch.BodkinPractice=nil
 -- Common ranged training must remain reachable after either ammunition choice.
 for _,id in {"DrilledVolley","SkirmishDrill78","VolleyLine78"}do
  local r=C.Upgrades[id]
  if r then for i,need in r.RequiresUpgrades or{}do if need=="WarArrows"or need=="BodkinPractice"then r.RequiresUpgrades[i]="Fletching"end end end
 end
 local u=C.Units.Crossbowman
 u.Tooltip="Heavy-target ranged support. Choose incendiary or penetrating ammunition at the Blacksmith. Shieldmen resist direct bolts; use splash against shield walls."
 u.CounterHint="Strong: Armored cavalry and exposed heavy targets; ammunition changes the firing role\nWeakness: Flanks, longbows and splash; Shieldmen resist direct bolts"
 C.ResearchRevision142="Tactical crossbow ammunition; instant, exclusive, server-authoritative"
 C.Version="10.2.142"
end
return D
