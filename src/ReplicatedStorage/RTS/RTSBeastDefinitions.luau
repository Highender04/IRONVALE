-- Housing is reserved by the handler for the whole pack, not again by its companions.
local D={}
function D.apply(C)
 C.Version="10.2.44"
 C.Beasts={Count=2,MarkSeconds=8,Leash=42,FollowDistance=6,Tick=.35,RetrySeconds=1.5}
 C.Units.BeastTamer={DisplayName="Beast Tamer",Role="Marked-target pursuit",CombatClass="Handler",MaxHealth=130,GoldCost=230,Housing=3,Companions={WarHound=2},TrainTime=28,WalkSpeed=13,AttackDamage=4,AttackCooldown=3,AttackRange=22,AggroRange=26,VisionRadius=36,Ranged=true,ProjectileSpeed=85,CanAttackUnits=true,CanAttackBuildings=false,CanTargetAir=false,TargetLayer="Ground",CanCrossWater=false,BonusDamage={},RequiresBuilding="ArcheryRange",NoGarrison=true,
  Tooltip="Stable + Archery Range. Arrives with two War Hounds; the whole pack uses 3 housing. Blowdarts mark one visible ground enemy for 8 seconds. Hounds pursue within 42 studs. Move or Stop recalls them. Lost hounds are not replaced.",
  CounterHint="Focus the fragile handler to dismiss his pack. Infantry screens, splash and ranged focus counter hounds. Cannot raid buildings or attack air."}
 C.Units.WarHound={DisplayName="War Hound",Role="Beast Tamer companion",CombatClass="Beast",MaxHealth=85,GoldCost=0,Housing=0,TrainTime=0,WalkSpeed=16.5,AttackDamage=11,AttackCooldown=1.15,AttackRange=3.2,AggroRange=0,VisionRadius=18,Ranged=false,CanAttackUnits=true,CanAttackBuildings=false,CanTargetAir=false,TargetLayer="Ground",CanCrossWater=false,BonusDamage={},Companion=true,NoGarrison=true,CanSell=false,
  Tooltip="Included in the handler's 3 housing. Follows its Beast Tamer and pursues his marked enemy. Orders given to a hound control its handler. No free replacements.",CounterHint="Vulnerable to infantry screens, splash and focused arrows. Retires when its handler dies or is disbanded."}
 C.UnitLimits.Overrides.BeastTamer=4;C.UnitLimits.Overrides.WarHound=8
 table.insert(C.Buildings.Stable.Trains,"BeastTamer")
 C.Buildings.Stable.Description="Trains scouts, cavalry and Beast Tamers. Tamers require a completed Archery Range and arrive with two hounds."
 C.SpecialistResearch.PackSignals={Name="Pack Signals",Cost=180,Time=60,Building="Stable",Unit="BeastTamer",Effect="MarkSeconds",Value=2,Description="Blowdart marks last 10 seconds instead of 8. Leash, sight checks, damage and pack size stay unchanged."}
 C.Upgrades.PackSignals={DisplayName="Pack Signals",GoldCost=180,ResearchTime=60,Building="Stable",Effects={},Description=C.SpecialistResearch.PackSignals.Description}
 table.insert(C.UpgradeOrder,"PackSignals")
 C.UnitRoles.BeastTamer={Role="Marked-target pursuit",StrongAgainst="Exposed ground support and isolated troops",WeakAgainst="Focus fire on handler, infantry screens and splash"}
 C.UnitRoles.WarHound={Role="Handler companion",StrongAgainst="Marked isolated ground troops",WeakAgainst="Infantry, splash and ranged focus; handler death"}
end
return D
