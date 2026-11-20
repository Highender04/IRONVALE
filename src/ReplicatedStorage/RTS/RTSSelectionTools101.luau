-- Selection policy is shared by shortcuts, touch controls and the existing army roster.
local S={}
function S.available(u,owner)
 return typeof(u)=="Instance"and u:IsA("Model")and u.Parent~=nil
  and u:GetAttribute("RTS_OwnerUserId")==owner and u:GetAttribute("RTS_ObjectType")=="Unit"
  and(u:GetAttribute("RTS_Health")or 0)>0 and u:GetAttribute("RTS_Garrisoned")~=true
  and u:GetAttribute("RTS_OutpostGuard")~=true
end
function S.matches(C,u,filter)
 local kind=u:GetAttribute("RTS_UnitType");local d=C.Units[kind]or{}
 if filter=="Combat"then return kind~="King"and not d.Companion and not d.CanBuild and d.CanAttackUnits==true
  and(d.AttackDamage or 0)>0 and(d.CombatClass~="Support"or kind=="Commander")end
 if filter=="Workers"then return d.CanBuild==true or kind=="Builder"end
 if filter=="Support"then return kind~="King"and not d.Companion and(d.CombatClass=="Support"or kind=="Commander")end
 if filter=="WithoutWorkers"then return not S.matches(C,u,"Workers")end
 if filter=="WithoutSupport"then return not S.matches(C,u,"Support")end
 if filter=="WithoutKing"then return kind~="King"end
 if filter=="Infantry"then return ({Infantry=true,HeavyInfantry=true,ShieldInfantry=true,Spearman=true,HeavyPolearm=true})[d.CombatClass]==true end
 if filter=="Cavalry"then return d.CombatClass=="Cavalry"or d.CombatClass=="MountedArcher"or d.CombatClass=="RangedCavalry"end
 if filter=="Ranged"then return (d.AttackRange or 0)>10 and d.CombatClass~="Siege"and S.matches(C,u,"Combat")end
 if filter=="Siege"then return d.CombatClass=="Siege"end
 if filter=="Idle"or filter=="IdleCombat"or filter=="IdleWorkers"then
  if u:GetAttribute("RTS_Busy")==true or u:GetAttribute("RTS_Garrisoned")==true or u:GetAttribute("RTS_OutpostGuard")==true
   or u:GetAttribute("RTS_Stance")=="Hold"or u:GetAttribute("RTS_DeliberateDefense115")==true or u:GetAttribute("RTS_GuardTarget115")
   or u:GetAttribute("RTS_Constructing")==true or u:GetAttribute("RTS_Repairing")==true or u:GetAttribute("RTS_ReinforcementStatus")
   or(u:GetAttribute("RTS_QueuedOrderCount101")or 0)>0 or u:GetAttribute("RTS_CommanderId")or d.Companion or kind=="King"then return false end
  if filter=="IdleWorkers"then return kind=="Builder"end
  return S.matches(C,u,"Combat")
 end
 if filter=="Wounded"then return(u:GetAttribute("RTS_Health")or 0)<(u:GetAttribute("RTS_MaxHealth")or 1)*.75 end
 return true
end
function S.filter(C,list,filter,owner)
 local result,seen={},{}
 for _,u in list or{}do if S.available(u,owner)and S.matches(C,u,filter)and not seen[u]then seen[u]=true;result[#result+1]=u end end
 return result
end
function S.toggle(C,list,unit,owner)
 local result=S.filter(C,list,"All",owner);local index=table.find(result,unit)
 if index then table.remove(result,index)elseif S.available(unit,owner)then result[#result+1]=unit end
 return result
end
local function hidden(part)
 return part.Transparency>=.98 or part.LocalTransparencyModifier>=.98
end

-- Pointer targeting follows the rendered building. Physical collision and placement use their own queries.
function S.pointerHit(world,origin,displacement,params,resolve)
 local hit=world:Raycast(origin,displacement,params)
 for _=1,16 do
  if not hit or not hidden(hit.Instance) then return hit end
  local model=resolve(hit.Instance)
  if model and model:IsA("Model") and model:GetAttribute("RTS_BuildingType")
   and hit.Instance:GetAttribute("RTS_BuildingSelectionSurface")==true then return hit end
  if not model or not model:IsA("Model") then
   params:AddToFilter({hit.Instance})
   hit=world:Raycast(origin,displacement,params)
   continue
  end
  local invisible={}
  for _,part in model:GetDescendants() do
   if part:IsA("BasePart") and hidden(part) and part:GetAttribute("RTS_BuildingSelectionSurface")~=true then table.insert(invisible,part) end
  end
  params:AddToFilter(invisible)
  hit=world:Raycast(origin,displacement,params)
 end
 return nil
end
-- A few screen pixels keep small, visible troops usable at strategic zoom.
-- Each sample still hits actual visible geometry and respects intervening scenery.
function S.pointerObject(camera,point,world,makeParams,resolve,screenCoordinates,centralRay)
 local function rayAt(at)
  if screenCoordinates then return camera:ScreenPointToRay(at.X,at.Y) end
  return camera:ViewportPointToRay(at.X,at.Y)
 end
 local ray=centralRay or rayAt(point)
 local hit=S.pointerHit(world,ray.Origin,ray.Direction*2500,makeParams(),resolve)
 if hit and resolve(hit.Instance) then return hit,ray end
 local nearest
 for _,offset in {Vector2.new(0,-4),Vector2.new(4,0),Vector2.new(0,4),Vector2.new(-4,0),
  Vector2.new(-3,-3),Vector2.new(3,-3),Vector2.new(3,3),Vector2.new(-3,3)} do
  local sample=rayAt(point+offset)
  local candidate=S.pointerHit(world,sample.Origin,sample.Direction*2500,makeParams(),resolve)
  if candidate and resolve(candidate.Instance) and (not nearest or candidate.Distance<nearest.Distance) then nearest=candidate end
 end
 return nearest or hit,ray
end

local liquidCache=setmetatable({},{__mode="k"})
function S.commandSurface(world,map,origin,direction)
 if not map or not map.Parent then return nil end
 local surface=require(script.Parent.RTSBuildSurface).raycast(map,origin,direction,{World=world})
 local params=liquidCache[map]
 if not params then
  local water={}
  for _,part in map:GetDescendants() do
   if part:IsA("BasePart") and part:GetAttribute("RTS_MapObjectType")=="Water" then water[#water+1]=part end
  end
  params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances=water
  params.IgnoreWater=false
  liquidCache[map]=params
 end
 local liquid=world:Raycast(origin,direction,params)
 if liquid and (not surface or liquid.Distance<surface.Distance) then return liquid end
 return surface
end

return S