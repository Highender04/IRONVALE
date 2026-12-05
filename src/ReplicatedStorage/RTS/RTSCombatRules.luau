-- Shared counter arithmetic; the server supplies authoritative targets and modifiers.
local Rules = {}
function Rules.isNeutralShieldMatchup(def, targetDef)
 return def.NeutralDirectAgainstShields == true and targetDef ~= nil and targetDef.CombatClass == "ShieldInfantry"
end

function Rules.attackBonus(def, targetDef, targetClass, isBuilding)
 if Rules.isNeutralShieldMatchup(def, targetDef) then return 0 end
 local bonuses = def.BonusDamage or {}
 local bonus = bonuses[targetClass] or (isBuilding and bonuses.Building) or 0
 for tag in pairs(targetDef and targetDef.Tags or {}) do
  bonus = math.max(bonus, bonuses[tag] or 0)
 end
 return bonus
end

function Rules.baseDamage(def, targetDef, targetClass, isBuilding)
 local amount = (def.AttackDamage or 0) + Rules.attackBonus(def, targetDef, targetClass, isBuilding)
 if isBuilding then amount*=def.BuildingDamageMultiplier or 1 end
 return math.max(0,amount)
end
function Rules.rangedTakenMultiplier(def,targetDef)
 -- siege ignores arrow armour; the War Wagon fires its passengers' arrows, so it does not
 if not def.Ranged or(def.CombatClass=="Siege"and not def.WagonCapacity)or not targetDef then return 1 end
 if def.PiercesSiegeArmor and targetDef.CombatClass=="Siege"then return 1 end
 local resistance=1-(targetDef.RangedDamageTakenMultiplier or 1)
 local penetration=targetDef.CombatClass=="ShieldInfantry" and (def.ShieldPenetration or 0) or 0
 return 1-resistance*(1-math.clamp(penetration,0,1))
end
function Rules.marketIncome()return 0 end
function Rules.takenMultiplier(def,targetDef,category,primaryProjectile)
 if not targetDef then return 1 end
 if category=="Splash"then return targetDef.SplashDamageTakenMultiplier or 1 end
 -- Only the bolt's primary impact bypasses the shield. Research ticks and secondary hits retain resistance.
 if category == "Direct" and primaryProjectile and Rules.isNeutralShieldMatchup(def, targetDef) then return 1 end
 if targetDef.DirectDamageTakenMultiplier then return targetDef.DirectDamageTakenMultiplier end
 return Rules.rangedTakenMultiplier(def,targetDef)
end
return Rules
