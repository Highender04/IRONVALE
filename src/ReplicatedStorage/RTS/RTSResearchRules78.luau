-- Shared research eligibility, bounded modifiers and accurate numeric effect summaries.
local R={}
function R.timeLabel(seconds)return (seconds or 0)<=0 and"Instant"or tostring(seconds).."s"end
local cache=setmetatable({},{__mode="k"})
function R.supports(r,kind)return r and(r.Building==kind or table.find(r.Buildings or{},kind)~=nil)end
function R.allowed(C,id,has,pending)
 local r=C.Upgrades[id];if not r or r.Retired then return false,"Unknown research."end
 if has(id)then return false,"Completed"end
 for _,need in r.RequiresUpgrades or{}do if not has(need)then return false,"Requires "..C.Upgrades[need].DisplayName end end
 if r.RequiresAny then
  local any=false;for _,need in r.RequiresAny do if has(need)then any=true;break end end
  if not any then return false,"Choose a type first"end
 end
 for _,other in r.ExcludesUpgrades or{}do
  if has(other)then return false,"Excluded by "..C.Upgrades[other].DisplayName end
  if pending and pending(other)then return false,"Conflicting doctrine is researching; cancel it first."end
 end
 if pending and pending(id)then return false,"Already researching"end
 return true,"Available"
end
function R.modifier(C,has,def,effect)
 if not def or def.NoResearchUpgrades then return 1 end
 local byC=cache[C];if not byC then byC=setmetatable({},{__mode="k"});cache[C]=byC end
 local byDef=byC[def];if not byDef then byDef={};byC[def]=byDef end
 local entries=byDef[effect]
 if not entries then
  entries={};byDef[effect]=entries
  local kind;for id,d in C.Units do if d==def then kind=id;break end end
  for _,id in C.ResearchModifierOrder78 or{}do for _,m in C.Upgrades[id].Modifiers78 or{}do
   if m.Effect==effect and((m.Units and table.find(m.Units,kind))or m.Group==def.CombatClass)then entries[#entries+1]={Id=id,Spec=m}end
  end end
 end
 local value=1
 for _,entry in entries do if has(entry.Id)then value*=entry.Spec.Value end end
 -- Research never bypasses movement caps, targeting permissions, cooldown gates or unit caps.
 return math.clamp(value,.5,1.6)
end
local labels={MeleeDamageMultiplier="Melee infantry damage",InfantryHealthMultiplier="Infantry health",InfantryRangedDamageTakenMultiplier="Infantry ranged damage taken",RangedAttackRangeBonus="Foot ranged attack range (tower cap applies)",FootRangedDamageMultiplier="Foot ranged damage",FootRangedAttackSpeed="Foot ranged attack rate",CavalryHealthMultiplier="Cavalry health",CavalryMeleeDamage="Melee cavalry damage",SiegeBuildingDamageMultiplier="Siege building damage",SiegeSetupMultiplier="Siege setup time",BuildSpeed="Construction rate",ProductionSpeed="Production rate",HouseCapacity="Housing per House",FarmIncomeMultiplier="Farm yield before kingdom diminishing returns",InvestmentProfit="Investment profit",DefenseHealth="Defense health",TowerDamage="Tower damage",TowerFireRate="Tower attack rate",RepairEfficiency="Repair efficiency",DefenseSiegeTaken="Defense siege damage taken",NavalDamageMultiplier="Armed ship damage",NavalHealthMultiplier="Sea unit health"}
local modLabels={Damage="Damage",MaxHealth="Maximum health",MoveSpeed="Movement speed",AttackSpeed="Attack rate",BuildingDamage="Damage to buildings",AirDamage="Damage to air",GroundDamage="Damage to ground",CavalryDamage="Damage to cavalry",SplashRadius="Splash radius",TheftDuration="Theft channel time",Heal="Healing rate"}
function R.effects(C,id)
 local r=C.Upgrades[id];local rows={}
 if r.Focus145 then return r.Description end
 for key,value in r.Effects or{}do
  local label=labels[key]or key
  local amount
  if key=="RangedAttackRangeBonus"then amount="+"..value.." studs"
  elseif key=="HouseCapacity"then amount="+"..value
  elseif key=="InvestmentProfit"then amount=string.format("%g%% total profit",value*100)
  else amount=string.format("%g%% of base",value*100)end
  rows[#rows+1]=label..": "..amount
 end
 local s=C.SpecialistResearch and C.SpecialistResearch[id]
 if s then
  local names={CavalryBonus="Extra damage versus cavalry",ArmoredBonus="Extra damage versus armor",TheftGold="Extra gold per completed theft",MarkSeconds="Extra seconds on Beast Tamer marks",MoveSpeed="Movement rate",Heal="Healing rate"}
  rows[#rows+1]=(names[s.Effect]or s.Effect)..": "..((s.Effect=="MoveSpeed"or s.Effect=="Heal")and string.format("%g%% of base",s.Value*100)or("+"..s.Value))
 end
 for _,m in r.Modifiers78 or{}do
  local who=m.Units and table.concat(m.Units,", ")or m.Group
  rows[#rows+1]=who.." · "..(modLabels[m.Effect]or m.Effect)..string.format(" %+.0f%%",(m.Value-1)*100)
 end
 table.sort(rows)
 if #rows==0 then return r.Description end
 return table.concat(rows,"\n")
end
function R.preview(C,has,kind,base)
 if not base then return nil end
 local q=table.clone(base);local d=C.Units[kind];if d.NoResearchUpgrades then return q end;local class=d.CombatClass
 local E=require(script.Parent.RTSGameplayRules)
 local infantry=class=="HeavyInfantry"or class=="ShieldInfantry"or class=="Spearman"or class=="HeavyPolearm"or class=="Ranged"
 if infantry and has("InfantryArmor1")then q.MaxHealth*=E.effect(C,has,"InfantryHealthMultiplier",1)end
 if(class=="Cavalry"or class=="RangedCavalry")and has("HorseArmor")then q.MaxHealth*=E.effect(C,has,"CavalryHealthMultiplier",1)end
 if d.MovementLayer=="Sea"then q.MaxHealth*=E.effect(C,has,"NavalHealthMultiplier",1)end
 q.MaxHealth=math.floor(q.MaxHealth*R.modifier(C,has,d,"MaxHealth")+.5)
 if infantry and not d.Ranged and has("InfantryWeapons1")then q.AttackDamage*=E.effect(C,has,"MeleeDamageMultiplier",1)end
 if class=="Ranged"then q.AttackDamage*=E.effect(C,has,"FootRangedDamageMultiplier",1)end
 if(class=="Cavalry"or class=="RangedCavalry")and not d.Ranged then q.AttackDamage*=E.effect(C,has,"CavalryMeleeDamage",1)end
 if d.MovementLayer=="Sea"then q.AttackDamage*=E.effect(C,has,"NavalDamageMultiplier",1)end
 q.AttackDamage*=R.modifier(C,has,d,"Damage")
 q.WalkSpeed*=R.modifier(C,has,d,"MoveSpeed")
 for id,r in C.SpecialistResearch do if r.Effect=="MoveSpeed"and has(id)and(d==C.Units[r.Unit]or r.Class and(class==r.Class or r.Class=="Cavalry"and class=="RangedCavalry"))then q.WalkSpeed*=r.Value end end
 q.SplashRadius*=R.modifier(C,has,d,"SplashRadius")
 q.AttackRange=require(script.Parent.RTSRangeRules).unitAttack(C,d,has)
 q.AttackCooldown=(d.AttackCooldown or 1)/(R.modifier(C,has,d,"AttackSpeed")*(class=="Ranged"and E.effect(C,has,"FootRangedAttackSpeed",1)or 1))
 return q
end
return R