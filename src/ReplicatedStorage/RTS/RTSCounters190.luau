-- Counter feedback and AI share the combat rules for shield matchups.
local Combat = require(script.Parent.RTSCombatRules)
local M={}
M.Short={Cavalry="Cavalry",RangedCavalry="Horse archers",Spearman="Spearmen",HeavyPolearm="Halberds",Worker="Workers",
 Armored="Armor",Building="Buildings",Infantry="Infantry",Siege="Siege",Mage="Mages",Magic="Mages",Ranged="Archers",
 ShieldInfantry="Shields",Navy="Ships",Naval="Ships",Air="Flyers",Flyer="Flyers",Handler="Handlers",Beast="Beasts"}
function M.bonus(def,targetDef)
 if not def or not targetDef then return 0 end
 return Combat.attackBonus(def, targetDef, targetDef.CombatClass, false)
end

function M.isCounter(def, targetDef, category)
 if not def or not targetDef then return false end
 local damage = def.AttackDamage or 0
 if damage <= 0 then return false end

 local bonus = M.bonus(def, targetDef)
 if targetDef.CombatClass == "ShieldInfantry" then
  category = category or def.DamageCategory or "Direct"
  local multiplier = Combat.takenMultiplier(def, targetDef, category, category == "Direct")
  if category == "Splash" and multiplier > 1 then return true end
  bonus = (damage + bonus) * multiplier - damage
 end
 return bonus >= math.max(.5, damage * .12)
end
function M.beats(def)
 local list={}
 for k,v in pairs(def and def.BonusDamage or{})do if v>0 and k~="Worker"and k~="Building"then list[#list+1]={M.Short[k]or k,v}end end
 table.sort(list,function(a,b)return a[2]>b[2]end)
 local names={};local seen={}
 for _,e in ipairs(list)do if not seen[e[1]]then seen[e[1]]=true;names[#names+1]=e[1]end;if #names>=2 then break end end
 return #names>0 and("Beats "..table.concat(names,", "))or nil
end
return M
