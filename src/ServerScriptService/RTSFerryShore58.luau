-- Marker-free ferry transfers. Server geometry, not client targets or map tags, decides access.
local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
local Shore={};Shore.__index=Shore
local V=Vector3.new
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function alive(u)return u and u.Parent and(u:GetAttribute("RTS_Health")or 0)>0 end
function Shore.new(o,nav)return setmetatable({O=o,Nav=nav},Shore)end
function Shore:context(ferry)
 self.Nav:refresh()
 local map=self.O.Map();local origin=ferry:GetPivot().Position
 local water=self.Nav:waterAt(origin,0)
 if not map or not water then return end
 local c=self.O.C.Expansion
 local waterY=water.Position.Y+water.Size.Y/2
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={map,self.O.Buildings,self.O.Castles};params.RespectCanCollide=true
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include
 overlap.FilterDescendantsInstances=params.FilterDescendantsInstances;overlap.RespectCanCollide=true
 local context={Map=map,Origin=origin,WaterY=waterY,Radius=c.FerryShoreRadius or 12,MaxHeight=c.FerryShoreMaxHeight or 2.5,Ray=params,Overlap=overlap,FloorCache={},Candidates={},Nearby={}}
 local heading=math.atan2(ferry:GetPivot().LookVector.Z,ferry:GetPivot().LookVector.X)
 for r=4,context.Radius,2 do for i=0,15 do
  local angle=heading+i*math.pi/8
  context.Candidates[#context.Candidates+1]=V(origin.X+math.cos(angle)*r,waterY,origin.Z+math.sin(angle)*r)
 end end
 for _,u in self.O.Units:GetChildren()do
  if alive(u)and u:GetAttribute("RTS_Garrisoned")~=true and not u:GetAttribute("RTS_MovementLayer")and flat(u:GetPivot().Position,origin)<=context.Radius+6 then
   context.Nearby[#context.Nearby+1]=u
  end
 end
 return context
end
function Shore:floor(context,at)
 local key=string.format("%.2f:%.2f",at.X,at.Z)
 if context.FloorCache[key]~=nil then return context.FloorCache[key]or nil end
 local hit
 if Surface.inside(context.Map,V(at.X,context.WaterY,at.Z))then
  hit=Surface.sample(context.Map,V(at.X,context.WaterY,at.Z),{Rise=context.MaxHeight+1,Drop=context.MaxHeight*2+3,MinimumNormal=.64})
  if hit then
   local water=self.Nav:waterAt(hit.Position,0)
   if math.abs(hit.Position.Y-context.WaterY)>context.MaxHeight
    or(water and hit.Position.Y<=water.Position.Y+water.Size.Y/2+.08)then hit=nil end
  end
 end
 context.FloorCache[key]=hit or false;return hit
end
function Shore:safe(unit,at,context,reserved)
 local hit=self:floor(context,at)
 if not hit then return end
 local floor=hit.Position
 if flat(floor,context.Origin)>context.Radius+.01 then return end
 local siege=(self.O.C.Units[unit:GetAttribute("RTS_UnitType")]or{}).CombatClass=="Siege"
 local root=unit.PrimaryPart
 local humanoid=unit:FindFirstChildOfClass("Humanoid")
 local body=math.max(2.2,(self.O.C.Pathfinding or{}).AgentRadius or 2.2)
 local height=(self.O.C.Pathfinding or{}).AgentHeight or 5
 local standHeight=4
 if siege and root then
  body=math.max(body,root.Size.X/2+.15,root.Size.Z/2+.15,unit:GetAttribute("RTS_NavigationRadius99")or 0)
  height=math.max(height,unit:GetAttribute("RTS_NavigationHeight99")or root.Size.Y+1)
  standHeight=root.Size.Y/2+(humanoid and humanoid.HipHeight or .2)
 end
 local support={[hit.Instance]=true}
 -- Full foot support excludes cliff edges, tiny ledges and points above deep water.
 for _,offset in {V(body*.7,0,0),V(-body*.7,0,0),V(0,0,body*.7),V(0,0,-body*.7)}do
  local edge=self:floor(context,floor+offset)
  if not edge or math.abs(edge.Position.Y-floor.Y)>1.8 then return end
  support[edge.Instance]=true
 end
 local separation=math.max(body*2,(self.O.C.TerrainControls or{}).FormationSeparation or 3.6)
 for _,other in reserved or{}do if math.abs(other.Y-(floor.Y+standHeight))<height and flat(other,floor)<separation then return end end
 for _,other in context.Nearby do
  if other~=unit and alive(other)and other:GetAttribute("RTS_Garrisoned")~=true then
   local p=other:GetPivot().Position
   if math.abs(p.Y-(floor.Y+standHeight))<height and flat(p,floor)<separation then return end
  end
 end
 for _,part in workspace:GetPartBoundsInBox(CFrame.new(floor+V(0,height/2+.18,0)),V(body*2,height-.15,body*2),context.Overlap)do
  if not support[part]then return end
 end
 -- The gangway may cross water once, but cannot leap over a second channel or a cliff.
 local distance=flat(context.Origin,floor);local previous;local reachedLand=false
 for i=1,math.max(1,math.ceil(distance/1.5))do
  local sample=self:floor(context,context.Origin:Lerp(floor,i/math.max(1,math.ceil(distance/1.5))))
  if sample then
   if previous then
    local run=flat(previous.Position,sample.Position)
    if math.abs(previous.Position.Y-sample.Position.Y)>run*1.25+1.3 then return end
   end
   previous=sample;reachedLand=true
  elseif reachedLand then return end
 end
 local a=V(context.Origin.X,context.WaterY+height/2+.3,context.Origin.Z)
 local b=floor+V(0,height/2+.3,0)
 if siege then
  if workspace:Blockcast(CFrame.new(a),V(body*2,height-.2,body*2),b-a,context.Ray)then return end
 elseif workspace:Spherecast(a,body,b-a,context.Ray)then return end
 return floor+V(0,standHeight,0)
end
function Shore:slot(unit,context,reserved,preferred)
 local candidates=context.Candidates
 if preferred then
  local at=self:safe(unit,preferred,context,reserved);if at then return at end
  candidates=table.clone(candidates)
  table.sort(candidates,function(a,b)return flat(a,preferred)<flat(b,preferred)end)
 end
 for _,candidate in candidates do
  local at=self:safe(unit,candidate,context,reserved)
  if at then return at end
 end
end
return Shore
