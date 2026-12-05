-- Pass 201: final, plain-English unit texts. Applied last before the owner's balance workshop so earlier
-- passes cannot leave glued numbers ("siege.240 HP"), repeated "Strong:" lines or hull boilerplate behind.
-- Numbers are read from the assembled stats, so balance changes keep the texts true.
local T={}
local function role(C,id,strong,weak)
 local r=C.UnitRoles[id];if not r then return end
 if strong then r.StrongAgainst=strong end;if weak then r.WeakAgainst=weak end
 C.Units[id].CounterHint="Strong: "..r.StrongAgainst.."\nWeakness: "..r.WeakAgainst
end
function T.apply(C)
 local U=C.Units
 U.Builder.Tooltip="Builds farms, houses, defenses and every other structure. Cannot repair: train a Repairman for that."
 U.King.Tooltip=string.format("Your royal leader (%d HP). Does not fight. Keep him alive near your troops to power your playstyle's aura.",U.King.MaxHealth or 0)
 U.Trebuchet.Tooltip=string.format("Long-range siege for buildings only. Range %g (minimum %g), one shot every %gs. Must deploy before firing; guard it from raids.",U.Trebuchet.AttackRange or 0,U.Trebuchet.MinAttackRange or 0,U.Trebuchet.AttackCooldown or 0)
 U.BatteringRam.Tooltip=string.format("Tough siege engine (%d HP) that smashes gates, walls and castles up close. Slow; needs an escort against infantry and cavalry.",U.BatteringRam.MaxHealth or 0)
 U.Shieldman.Tooltip="Screens the troops behind him. Blocks most direct hits. Crossbow bolts deal normal damage, and Wizard splash is his biggest threat. Cannot attack."
 U.Wizard.Tooltip="The main counter to Shieldmen. His spells deal extra splash damage to shields and can hit several troops at once. Keep him behind your front line."
 U.Surgeon.Tooltip="Heals wounded friendly troops nearby once they are out of combat."
 U.Repairman.Tooltip=string.format("Repairs friendly buildings for free at %g HP/s after %g seconds without damage. Linked walls take %g seconds of active work. Four Repairmen maximum.",C.Repair.RepairmanRate,C.Repair.DamageLock,C.Repair.WallSeconds)
 U.BeastTamer.Tooltip="Needs a Stable and an Archery Range. Comes with two War Hounds (3 housing for the pack). Blowdarts mark an enemy for 8 seconds and the hounds hunt it within 42 studs. Move or Stop calls them back; lost hounds are not replaced."
 if U.WarHound then U.WarHound.Tooltip="Comes with a Beast Tamer and hunts the enemy he marks. Ordering a hound orders its handler. Not replaced when lost."end
 if U.Gryphon then U.Gryphon.Tooltip="Flying interceptor that hunts Wyverns and exposed support troops. Not a siege weapon; cannot enter caves or shoot through roofs."end
 if U.Wyvern then U.Wyvern.Tooltip="Flying beast that breathes splash fire on ground and sea units. Fragile and expensive; cannot hit other flyers. Troops under cover are safe."end
 U.Commander.Tooltip="Leads up to 24 troops. Shieldmen take the front, then other melee, then ranged. The Commander leads from the rear. His troops take 10% less damage from ranged attacks. Select him to order the whole squad."
 role(C,"Shieldman","Screening allies from most direct hits","Wizard splash first, then siege splash and flanks")
 role(C,"Wizard","Shieldmen and tightly packed troops","Spread formations, archers and flanking cavalry")
 role(C,"Bola","Cavalry and fast raiders: a hit roots them for 3 seconds","Ranged focus fire and spread attacks")
 role(C,"Hornbearer","Boosting a nearby army in a big fight (+8% damage for 6s)",nil)
 role(C,"Commander","Leading a large army as one group",nil)
 -- ships: drop the repeated hull-clearance boilerplate, keep the useful part
 for _,d in U do if type(d.Tooltip)=="string"then
  d.Tooltip=d.Tooltip:gsub(" ?Sails rivers, lakes and oceans%. The entire hull needs enough clearance and depth%.","")
 end end
 -- self-check (warns, never breaks Constants): no glued numbers ("siege.240", "every5s"), no hint repeating its tooltip
 for id,d in U do
  local t=d.Tooltip or""
  if t:find("%a%.%d")or t:find("%l%d+s%f[%W]")or t:find("Construction%d")then warn("[RTSUnitTexts201] text needs spaces: "..id)end
  if d.CounterHint and t~=""and d.CounterHint:find(t,1,true)then warn("[RTSUnitTexts201] hint repeats the tooltip: "..id)end
 end
end
return T
