-- Shared presentation and targeting contract. Gameplay magnitudes remain in Constants.Spells.
local R={GlobalCooldown=8}
R.Order={"Rally","Cinder","Mending","Lightning","HealingAura","BattleCry","Meteor","FrostNova","SiegeBreaker"}
R.Meta={
 Rally={Role="Move allies",Targets="Allied ground troops",Color=Color3.fromRGB(229,191,105),Hint="Catch a retreat or move reinforcements. Affects troops inside the circle when cast."},
 Cinder={Role="Area strike",Targets="Enemy ground troops",Color=Color3.fromRGB(240,139,75),Hint="Enemies can escape the warning. Buildings are not damaged; recently hit troops resist another Cinder."},
 Mending={Role="Recovery",Targets="Allied ground troops",Color=Color3.fromRGB(119,211,160),Hint="Heals troops that have avoided damage for 5 seconds. No buildings; each troop has an 8-second recovery lock."},
 Lightning={Role="Quick strike",Targets="Enemy ground troops",Color=Color3.fromRGB(206,228,255),Hint="A quick, small strike. Enemies can move out of the warning; buildings are not damaged."},
 HealingAura={Role="Healing ground",Targets="Allied ground troops",Color=Color3.fromRGB(92,205,153),Hint="Troops must remain in the zone. Healing is halved under fire; overlapping zones do not stack."},
 BattleCry={Role="Army damage",Targets="Allied combat troops",Color=Color3.fromRGB(240,181,103),Hint="Affects troops inside the circle when cast. Stronger than the field horn; the bonuses do not add together."},
 Meteor={Role="Delayed bombardment",Targets="Enemy ground troops and buildings",Color=Color3.fromRGB(248,121,73),Hint="A long warning gives enemies time to escape. Damage falls toward the edge of the circle."},
 SiegeBreaker={Role="Anti-siege",Targets="Enemy siege engines",Color=Color3.fromRGB(255,222,140),Hint="Very slow: the lance takes 5 seconds to fall, so siege that moves at once can escape. Other troops take only a scratch."},
 FrostNova={Role="Slow enemies",Targets="Enemy ground troops",Color=Color3.fromRGB(125,213,242),Hint="Slows movement, not attacks. Repeated Novas refresh the effect without stacking the slow."},
}
function R.finite(v)
 return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z and math.abs(v.X)<1e7 and math.abs(v.Y)<1e7 and math.abs(v.Z)<1e7
end
function R.distance(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function R.target(def,origin,pos,onMap,see,ground)
 if not R.finite(pos)then return false,"Aim at supported ground."end
 if not onMap(pos)then return false,"Choose a point on the battlefield."end
 if R.distance(origin,pos)>def.Range then return false,"Outside this Maker's cast range."end
 if not see(pos)then return false,"You need vision of this ground."end
 local at=ground(pos)
 if not R.finite(at)or math.abs(at.Y-pos.Y)>10 then return false,"Choose supported dry ground."end
 if R.distance(origin,at)>def.Range or not onMap(at)then return false,"Outside this Maker's cast range."end
 if not see(at)then return false,"You need vision of this ground."end
 return true,"Ready to cast",at
end
function R.details(C,id)
 local d=C.Spells[id];if not d then return ""end
 local m=R.Meta[id];local lines={m.Targets.." · "..d.Radius.." stud radius"}
 if d.SiegeDamage then lines[#lines+1]=string.format("%g damage to siege · %g to other troops",d.SiegeDamage,d.Damage or 0)
 elseif d.Damage then lines[#lines+1]=string.format("Up to %g damage%s",d.Damage,d.BuildingDamage and(" · "..d.BuildingDamage.." vs buildings")or"")end
 if d.Heal then lines[#lines+1]=string.format("Restore up to %g HP",d.Heal)end
 if d.HealPerSecond then lines[#lines+1]=string.format("%g HP/s · %gs zone",d.HealPerSecond,d.Duration)end
 if id=="Rally"then lines[#lines+1]="Movement boost · "..d.Duration.."s"end
 if id=="BattleCry"then lines[#lines+1]=string.format("%g%% damage boost · %gs",((d.DamageMultiplier or 1)-1)*100,d.Duration)end
 if id=="FrostNova"then lines[#lines+1]=string.format("%g%% slow · %gs",(1-d.SlowMultiplier)*100,d.Duration)end
 lines[#lines+1]=string.format("%gG · %gs base preparation · %gs cooldown",d.Cost,d.Prepare,d.Cooldown)
 if d.Delay then lines[#lines+1]=string.format("%gs warning before impact",d.Delay)end
 return table.concat(lines,"\n")
end
function R.state(b,t)
 local id=b:GetAttribute("RTS_PreparedSpell");local ready=b:GetAttribute("RTS_SpellReadyAt")or 0
 if id then return t<ready and"Preparing"or"Ready",id,math.max(0,ready-t)end
 local cd=b:GetAttribute("RTS_SpellCooldownUntil")or 0
 return cd>t and"Recovering"or"Idle",nil,math.max(0,cd-t)
end
return R