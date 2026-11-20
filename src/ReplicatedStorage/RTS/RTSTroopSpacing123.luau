-- Personal troop spacing is independent of clearance from terrain and structures.
local S={}
function S.radius(config,unit)
 config=config or{};local r=config.FormationBodyRadii or{}
 local class,size
 if typeof(unit)=="Instance"then class=unit:GetAttribute("RTS_CombatClass");size=unit:GetAttribute("RTS_BodySize99")
 elseif type(unit)=="table"then class=unit.CombatClass;size=unit.BodySize end
 if class=="Siege"then
  local radius=r.Siege or 3.4
  if typeof(size)=="Vector3"then radius=math.max(radius,math.max(size.X,size.Z)*.5+.1)end
  return math.max(.5,radius)
 end
 return math.max(.35,(class=="Cavalry"or class=="RangedCavalry")and(r.Mounted or 1.45)or(r.Foot or .85))
end
function S.distance(config,a,b)
 return math.max(config and config.FormationSeparation or 1.7,a+b)
end
return S