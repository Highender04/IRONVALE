-- Pass 190: readable counters. Same matching as RTSCombatRules.baseDamage (class or tag bonus).
local M={}
M.Short={Cavalry="Cavalry",RangedCavalry="Horse archers",Spearman="Spearmen",HeavyPolearm="Halberds",Worker="Workers",
 Armored="Armor",Building="Buildings",Infantry="Infantry",Siege="Siege",Mage="Mages",Magic="Mages",Ranged="Archers",
 ShieldInfantry="Shields",Navy="Ships",Naval="Ships",Air="Flyers",Flyer="Flyers",Handler="Handlers",Beast="Beasts"}
function M.bonus(def,targetDef)
 if not def or not targetDef then return 0 end
 local b=def.BonusDamage or{}
 local v=b[targetDef.CombatClass]or 0
 for tag in pairs(targetDef.Tags or{})do v=math.max(v,b[tag]or 0)end
 return v
end
-- a hit "counters" when the bonus is a real share of the attack
function M.isCounter(def,targetDef)
 local v=M.bonus(def,targetDef)
 return v>0 and v>=math.max(.5,(def.AttackDamage or 0)*.12)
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
