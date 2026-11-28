-- Horizontal centre-to-centre ranges shared by server checks and every selected-object circle.
local R={}
function R.position(x)if typeof(x)=="Vector3"then return x end;return x:IsA("Model")and x:GetPivot().Position or x.Position end
function R.distance(a,b)local p,q=R.position(a),R.position(b);return Vector2.new(p.X-q.X,p.Z-q.Z).Magnitude end
function R.inAttackRange(source,target,radius)return R.distance(source,target)<=radius+.001 end
function R.definition(C,o)
 local unit=o:GetAttribute("RTS_UnitType");if unit then return C.Units[unit],true end
 local kind=o:GetAttribute("RTS_BuildingType");return kind=="Castle"and C.Castle or C.Buildings[kind],false
end
function R.unitAttack(C,def,has)
 local radius=def and def.AttackRange or 0
 if def and def.Ranged and def.CombatClass=="Ranged"and has and has("Fletching")then
  radius+=C.Upgrades.Fletching.Effects.RangedAttackRangeBonus or 0
 end
 -- Trebuchets and Battleships can bombard beyond ordinary towers in their own domains.
 if def and def.Ranged and def~=C.Units.Trebuchet and def~=C.Units.Battleship then
  radius=math.min(radius,C.Buildings.WallTower.AttackRange-1)
 end
 return radius
end
function R.attack(C,o,has)
 if o:GetAttribute("RTS_UnderConstruction")==true or o:GetAttribute("RTS_Garrisoned")==true or(o:GetAttribute("RTS_Health")or 1)<=0 then return 0 end
 local d,unit=R.definition(C,o)
 if unit then return d and d.Ranged and R.unitAttack(C,d,has)or 0 end
 return o:GetAttribute("RTS_EffectiveRange")or(d and d.AttackRange)or 0
end
function R.vision(C,o)
 if o:GetAttribute("RTS_UnderConstruction")==true or o:GetAttribute("RTS_Garrisoned")==true or(o:GetAttribute("RTS_Health")or 1)<=0 then return 0 end
 local d,unit=R.definition(C,o)
 return o:GetAttribute("RTS_EffectiveVision")or o:GetAttribute("RTS_VisionRadius")or(d and d.VisionRadius)or(unit and C.FogOfWar.DefaultUnitVision or C.FogOfWar.DefaultBuildingVision)or 38
end
function R.support(C,o,context)
 local result={}
 if o:GetAttribute("RTS_UnderConstruction")==true or o:GetAttribute("RTS_Garrisoned")==true or(o:GetAttribute("RTS_Health")or 1)<=0 then return result end
 local kind=o:GetAttribute("RTS_UnitType")or o:GetAttribute("RTS_BuildingType")
 local radius,label
 if kind=="King"then radius=context and context.KingAura or C.King.AuraRadius;label="Aura"
 elseif kind=="Builder"then
  result[#result+1]={Key="Support",Radius=C.Building.BuildRange,Label="Build"}
  result[#result+1]={Key="Repair",Radius=C.Repair.Range,Label="Repair"}
 elseif kind=="Repairman"then radius=C.Repair.Range;label="Repair"
 elseif kind=="Hornbearer"then radius=C.Army.HornRadius;label="Horn"
 elseif kind=="Warhorn"then radius=C.Army.WarhornRadius;label=o:GetAttribute("RTS_HornActive")==true and"Defense"or"Silent"
 elseif kind=="Dock"and C.Buildings.Dock.ShipRepairRadius then
  result[#result+1]={Key="Repair",Radius=C.Buildings.Dock.ShipRepairRadius,Label="Ship repair"}
 elseif kind=="Well"then radius=C.Buildings.Well.HealingRadius;label="Healing"
 elseif kind=="Keep"or kind=="TrainingYard"or kind=="StableYard"then radius=C.Buildings[kind].Radius;label="Muster"end
 if radius and radius>0 then result[#result+1]={Key=kind=="Repairman"and"Repair"or"Support",Radius=radius,Label=label}end
 return result
end
return R
