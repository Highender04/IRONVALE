-- Bounded server-owned navigation for water/air. Ground pathfinding is untouched.
local Rules=require(game.ReplicatedStorage.RTS.RTSNavalRules)
local N={};N.__index=N
local V=Vector3.new
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function N.new(o)return setmetatable({O=o,Tickets=setmetatable({},{__mode="k"}),Map=nil,Water={},AirHeights={}},N)end
function N:refresh()
 local map=self.O.Map();if self.Map==map then return end
 self.Map=map;self.Water={};self.WaterGrid={};self.AirHeights={}
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then
  self.Water[#self.Water+1]=p
  local rx=math.abs(p.CFrame.RightVector.X)*p.Size.X/2+math.abs(p.CFrame.LookVector.X)*p.Size.Z/2
  local rz=math.abs(p.CFrame.RightVector.Z)*p.Size.X/2+math.abs(p.CFrame.LookVector.Z)*p.Size.Z/2
  for x=math.floor((p.Position.X-rx)/16),math.floor((p.Position.X+rx)/16)do for z=math.floor((p.Position.Z-rz)/16),math.floor((p.Position.Z+rz)/16)do
   local key=x..":"..z;self.WaterGrid[key]=self.WaterGrid[key]or{};table.insert(self.WaterGrid[key],p)
  end end
 end end
 self.Ground=map:FindFirstChild("Ground")
 self.BasinRay=nil
 local ground=self.Ground
 if ground and ground:IsA("UnionOperation") and ground:GetAttribute("RTS_BasinCarved74")==true then
  local cf,half=ground.CFrame,ground.Size/2
  self.BasinTop=cf.Y+math.abs(cf.RightVector.Y)*half.X+math.abs(cf.UpVector.Y)*half.Y+math.abs(cf.LookVector.Y)*half.Z
  self.BasinRay=RaycastParams.new()
  self.BasinRay.FilterType=Enum.RaycastFilterType.Include
  self.BasinRay.FilterDescendantsInstances={ground}
  self.BasinRay.RespectCanCollide=true
 end
 self.FlightY=(self.Ground and self.Ground.Position.Y+self.Ground.Size.Y/2 or 0)+(map:GetAttribute("RTS_TerrainHeight")or 14)+self.O.C.Expansion.FlightAltitude
 self.Ray=RaycastParams.new();self.Ray.FilterType=Enum.RaycastFilterType.Include;self.Ray.FilterDescendantsInstances={map};self.Ray.RespectCanCollide=true
 self.Overlap=OverlapParams.new();self.Overlap.FilterType=Enum.RaycastFilterType.Include;self.Overlap.FilterDescendantsInstances={map,self.O.Buildings,self.O.Castles};self.Overlap.RespectCanCollide=true
end
function N:inside(p,margin)
 local g=self.Ground;if not g then return false end
 local at=g.CFrame:PointToObjectSpace(p);local edge=margin or 3;return math.abs(at.X)<g.Size.X/2-edge and math.abs(at.Z)<g.Size.Z/2-edge
end
function N:waterAt(p,margin,profile)
 self:refresh();margin=margin or 2.5
 local function containing(at)
  local best,distance
  for _,w in self.WaterGrid[math.floor(at.X/16)..":"..math.floor(at.Z/16)]or{}do local q=w.CFrame:PointToObjectSpace(at)
   if math.abs(q.X)<=w.Size.X/2+.001 and math.abs(q.Z)<=w.Size.Z/2+.001 then
    local delta=math.abs(at.Y-(w.Position.Y+w.Size.Y/2));if not distance or delta<distance-.001 or(math.abs(delta-distance)<.001 and(Rules.classify(w)=="Lava"or(Rules.classify(w)=="Ocean"and Rules.classify(best)=="River")))then best=w;distance=delta end
   end
  end
 return best
 end
 local centre=containing(p);if not centre then return end
 local function supported(at)
  local edge=containing(at)
  if not edge or math.abs((edge.Position.Y+edge.Size.Y/2)-(centre.Position.Y+centre.Size.Y/2))>.2 then return false end
  if profile and not Rules.permits(edge,profile,true)then return false end
  if Rules.classify(edge)=="Lava"then centre=edge end
  return true
 end
 if profile and not Rules.permits(centre,profile,true)then return end
 if margin>0 then
  -- Check the waterline clearance across neighboring water tiles.
  for i=0,15 do local a=i*math.pi/8;if not supported(p+V(math.cos(a)*margin,0,math.sin(a)*margin))then return end end
  for x=-margin,margin,2 do for z=-margin,margin,2 do
   if x*x+z*z<=margin*margin and not supported(p+V(x,0,z))then return end
  end end
 end
 return centre
end

-- Waterline beam is the shared navigation footprint for launch, sailing and turning.
local function sailingRadius(profile)return (profile and profile.NavalBeam or 2.9)/2+.12 end
function N:footprint(p,profile,heading,waterClass)
 local centre=self:waterAt(p,sailingRadius(profile),profile)
 if not centre or(waterClass and not Rules.matchesDockWater(Rules.classify(centre),waterClass))then return end
 return centre
end
function N:turn(layer,at,from,to,allowLava,profile)
 return layer~="Sea"or self:point(layer,at,allowLava,profile,to)~=nil
end
local function harborPart(part)
 local parent=part.Parent
 while parent do
  local kind=parent:GetAttribute("RTS_BuildingType")
  if kind then return kind=="Dock"or kind=="OceanDock"end
  parent=parent.Parent
 end
 return false
end
local function bridgePart(part,map)
 local at=part
 while at and at~=map do
  if at:GetAttribute("RTS_BridgeWalkable")==true or at:GetAttribute("RTS_MapObjectType")=="Bridge"then return true end
  at=at.Parent
 end
 return false
end
function N:point(layer,p,allowLava,profile,heading,waterClass)
 self:refresh();local radius=layer=="Sea"and Rules.radius(profile)or 2
 if not self:inside(p,layer=="Sea"and 0 or radius)then return end
 local y
 if layer=="Sea"then local water=self:footprint(p,profile,heading,waterClass);if water and water:GetAttribute("RTS_LiquidDepth64")and water.Size.Y<1.5 then return end;if not water or(water:GetAttribute("RTS_Lava63")and not allowLava)then return end;y=water.Position.Y+water.Size.Y/2+.55
  if math.abs(y-p.Y)>2.6 then return end
 else
  y=self.FlightY -- fixed cruise plane avoids snapping vertically at cliff and cave boundaries
 end
 local result=V(p.X,y,p.Z)
 local diameter=sailingRadius(profile)*2
 -- Sea collision follows the waterline; mast/sail height never gates a passage.
 local size=layer=="Sea"and V(diameter,.5,diameter)or V(4,4,4)
 local queryCF=CFrame.new(result+V(0,layer=="Sea"and -.30 or 0,0))
 if layer=="Sea"and heading and heading.Magnitude>.001 then queryCF=CFrame.lookAt(queryCF.Position,queryCF.Position+V(heading.X,0,heading.Z))end
 -- Authored bridges remain walkable above and navigable on the water below.
 local world=self.O.World or workspace
 for _,part in world:GetPartBoundsInBox(queryCF,size,self.Overlap)do
  if not part.CanCollide or part.Transparency>=1 then continue end
  -- Pier geometry extends over the berth. The real dry bank still blocks sailing.
  if layer=="Sea"and(harborPart(part)or bridgePart(part,self.Map))then continue end
  if layer=="Sea" and part==self.Ground and self.BasinRay then
   -- A carved ground union overlaps its basin in broad-phase bounds.
   local lift=math.max(1,self.BasinTop-queryCF.Y+size.Y/2+1)
   if not world:Blockcast(queryCF+V(0,lift,0),size,V(0,-lift,0),self.BasinRay) then continue end
  end
  return
 end
 return result
end
function N:nearest(layer,p,radius,accept,allowLava,profile,heading)
 local function candidate(at)
  if layer=="Sea" then
   local water=self:waterAt(at,0)
   if not water then return end
   at=V(at.X,water.Position.Y+water.Size.Y/2+.55,at.Z)
  end
  local exact=self:point(layer,at,allowLava,profile,heading)
  if exact and(not accept or accept(exact))then return exact end
  if layer=="Sea" then
   for i=0,7 do local a=i*math.pi/4
    local q=self:point(layer,at,allowLava,profile,V(math.cos(a),0,math.sin(a)))
    if q and(not accept or accept(q))then return q end
   end
  end
 end
 local exact=candidate(p);if exact then return exact end
 local limit=radius or 20
 for step=4,math.ceil(limit/4)*4,4 do local r=math.min(step,limit)
  for i=0,15 do local a=i*math.pi/8;local q=candidate(p+V(math.cos(a)*r,0,math.sin(a)*r));if q then return q end end
 end
end

function N:route(layer,start,goal,valid,allowLava,profile,startHeading,ignoreUnit)
 local step=layer=="Sea"and 2 or 8
 local function clear(at,heading)
  local point=self:point(layer,at,allowLava,profile,heading)
  if not point then return end
  if layer=="Sea"and ignoreUnit and not self:clearUnits(point,profile,ignoreUnit,heading)then return end
  return point
 end
 local forward=V(goal.X-start.X,0,goal.Z-start.Z);if forward.Magnitude<.001 then forward=startHeading or V(0,0,-1)end;forward=forward.Unit
 local direct=self:turn(layer,start,startHeading or forward,forward,allowLava,profile);local samples=math.max(1,math.ceil(flat(start,goal)/(layer=="Sea" and 1.5 or 3)))
 for i=1,samples do
  if valid and not valid()then return end
  if not clear(start:Lerp(goal,i/samples),forward)then direct=false;break end
  if i%32==0 then task.wait()end
 end
 if direct and(layer~="Sea"or math.abs(start.Y-goal.Y)<.21)then return {start,goal}end
 local function key(x,z)return x..":"..z end
 local function coords(p)return math.floor(p.X/step+.5),math.floor(p.Z/step+.5)end
 local sx,sz=coords(start);local gx,gz=coords(goal)
 local nodes,queue,head={},{{sx,sz}},1;nodes[key(sx,sz)]={Point=start,Heading=startHeading or forward}
 local finish
 while head<=#queue and head<=6000 do
  if valid and not valid()then return end
  local item=queue[head];head+=1;local x,z=item[1],item[2];local k=key(x,z);local node=nodes[k]
  if math.abs(x-gx)+math.abs(z-gz)<=1 and flat(node.Point,goal)<=step*1.7 and(layer~="Sea"or math.abs(node.Point.Y-goal.Y)<.21)and self:turn(layer,node.Point,node.Heading,goal-node.Point,allowLava,profile)and clear(node.Point:Lerp(goal,.5),goal-node.Point)and clear(goal,goal-node.Point)then finish=k;break end
  local directions=layer=="Sea" and {{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}} or {{1,0},{-1,0},{0,1},{0,-1}}
  for _,d in directions do
   local nx,nz=x+d[1],z+d[2];local nk=key(nx,nz)
   if not nodes[nk]then
    local heading=V(nx*step-node.Point.X,0,nz*step-node.Point.Z);local p=clear(V(nx*step,start.Y,nz*step),heading)
    if p and(layer~="Sea"or math.abs(p.Y-node.Point.Y)<.21)and self:turn(layer,node.Point,node.Heading,heading,allowLava,profile)and clear(node.Point:Lerp(p,.5),heading)then nodes[nk]={Point=p,Previous=k,Heading=heading};queue[#queue+1]={nx,nz}end
   end
  end
  if head%160==0 then task.wait()end
 end
 if not finish then
  return
 end
 local reverse={goal};while finish do local n=nodes[finish];reverse[#reverse+1]=n.Point;finish=n.Previous end
 local result={};for i=#reverse,1,-1 do result[#result+1]=reverse[i]end;return result
end
-- A launch must offer a real exit, including the hull orientation used by production.
function N:launch(position,radius,profile,waterClass,checkUnits)
 if not Rules.shoreAccess(self.O.Map(),position,radius,waterClass) then return end
 local function valid(p,heading)
  local water=self:waterAt(p,0)
  if not water or not Rules.matchesDockWater(Rules.classify(water),waterClass) then return end
  local surface=water.Position.Y+water.Size.Y/2
  if math.abs(position.Y-surface)>3 then return end
  return self:point("Sea",V(p.X,surface+.55,p.Z),waterClass=="Lava",profile,heading,waterClass)
 end
 for distance=2,radius,2 do
  for spoke=0,15 do
   local angle=spoke*math.pi/8
   local outward=V(math.cos(angle),0,math.sin(angle))
   local candidate=position+outward*distance
   for _,turn in {0,math.pi/4,-math.pi/4,math.pi/2,-math.pi/2} do
    local a=angle+turn
    local heading=V(math.cos(a),0,math.sin(a))
    local at=valid(candidate,heading)
    if not at then continue end
    local clear=true
    for step=0,3 do
     local nextAt=valid(at+heading*step*1.5,heading)
     if not nextAt or math.abs(nextAt.Y-at.Y)>.21
      or (checkUnits and not self:clearUnits(nextAt,profile,nil,heading)) then
      clear=false;break
     end
    end
    if clear then return at,heading end
   end
  end
 end
end

function N:clearUnits(at,profile,ignore,heading)
 local radius=sailingRadius(profile)
 for _,other in self.O.Units:GetChildren()do
  if other~=ignore and other.PrimaryPart and(other:GetAttribute("RTS_Health")or 0)>0 and other:GetAttribute("RTS_TargetLayer")=="Sea"then
   local d=self.O.C.Units[other:GetAttribute("RTS_UnitType")]
   local root=other.PrimaryPart
   if math.abs(root.Position.Y-at.Y)<3 and flat(root.Position,at)<radius+sailingRadius(d)then
    local origin=ignore and ignore.PrimaryPart
    if not origin or flat(root.Position,at)<=flat(root.Position,origin.Position)+.001 then return false end
   end
  end
 end
 return true
end
function N:move(unit,destination,token,tolerance,arrival,timeout)
 local d=self.O.C.Units[unit:GetAttribute("RTS_UnitType")];if not d or not d.MovementLayer then return false end
 local ticket=(self.Tickets[unit]or 0)+1;self.Tickets[unit]=ticket
 local epoch=self.O.Epoch();local root=unit.PrimaryPart
 local function valid()return root and unit.Parent and(unit:GetAttribute("RTS_Health")or 0)>0 and self.Tickets[unit]==ticket and self.O.Valid(unit,token)and epoch==self.O.Epoch()and self.O.Playing()end
 local owner=self.O.Owner(unit);local allowLava=owner and self.O.HasUpgrade(owner,"ObsidianHulls")or false
 unit:SetAttribute("RTS_LavaSailing63",allowLava)
 local heading=V(destination.X-root.Position.X,0,destination.Z-root.Position.Z);if heading.Magnitude<.001 then heading=root.CFrame.LookVector end
 local goal=self:nearest(d.MovementLayer,destination,20,function(at)return d.MovementLayer~="Sea"or self:clearUnits(at,d,unit,heading)end,allowLava,d,heading)
 if not goal or not valid()then unit:SetAttribute("RTS_NavigationState","No safe route");return false end
 local start=root.Position
 local startHeading=root.CFrame.LookVector
 if d.MovementLayer=="Sea" and not self:point("Sea",start,allowLava,d,startHeading) then
  -- Older exits spawned a default heading. Reorient only on the current water tile.
  local aligned=V(goal.X-start.X,0,goal.Z-start.Z)
  if aligned.Magnitude>.01 and self:point("Sea",start,allowLava,d,aligned) and self:clearUnits(start,d,unit,aligned) then
   startHeading=aligned.Unit
   unit:PivotTo(CFrame.lookAt(start,start+startHeading))
  end
 end
 local route=self:route(d.MovementLayer,start,goal,valid,allowLava,d,startHeading,unit)
 if not route or not valid()then if unit.Parent then unit:SetAttribute("RTS_NavigationState","Route blocked")end;return false end
 local encoded={};for _,p in route do encoded[#encoded+1]={p.X,p.Y,p.Z}end
 unit:SetAttribute("RTS_MoveRoute",game.HttpService:JSONEncode(encoded));unit:SetAttribute("RTS_OrderDestination",goal);unit:SetAttribute("RTS_Busy",true);unit:SetAttribute("RTS_NavigationState","Moving")
 local deadline=os.clock()+math.min(timeout or 90,flat(start,goal)/math.max(1,d.WalkSpeed)*2+10)
 local index,last=1,os.clock();local success=false;local retries=0;local waitingSince
 local waypointTolerance=d.MovementLayer=="Sea" and .18 or 1.3
 while valid()and os.clock()<deadline do
  task.wait(.05);if not valid()then break end
  if arrival and arrival()then success=true;break end
  local current=root.Position;local target=route[index]
  if flat(current,target)<(index==#route and(tolerance or 1.2)or waypointTolerance)then index+=1;if index>#route then success=true;break end;target=route[index]end
  local now=os.clock();local dt=math.clamp(now-last,0,.1);last=now
  local speed=self.O.Speed(unit,d)
  local delta=V(target.X-current.X,0,target.Z-current.Z)
  local distance=math.min(delta.Magnitude,speed*dt)
  if distance>.001 then
   local nextAt=current+delta.Unit*distance
   local safe=self:point(d.MovementLayer,nextAt,allowLava,d,delta.Unit)
   if safe and not self:turn(d.MovementLayer,current,root.CFrame.LookVector,delta.Unit,allowLava,d)then safe=nil end
   if safe and d.MovementLayer=="Sea"and math.abs(safe.Y-current.Y)>.21 then safe=nil end
   if not safe then
    retries+=1;if retries>2 then unit:SetAttribute("RTS_NavigationState","Route obstructed; choose a clear destination");break end
    task.wait(.25);if not valid()then break end
    local replacement=self:route(d.MovementLayer,current,goal,valid,allowLava,d,root.CFrame.LookVector,unit)
    if not replacement then break end;route=replacement;index=1;last=os.clock();continue
   end
   if d.MovementLayer=="Sea"and not self:clearUnits(safe,d,unit,delta.Unit)then
    unit:SetAttribute("RTS_NavigationState","Waiting for channel clearance")
    waitingSince=waitingSince or os.clock()
    if os.clock()-waitingSince>.65 then
     local replacement=self:route(d.MovementLayer,current,goal,valid,allowLava,d,root.CFrame.LookVector,unit)
     if replacement then route=replacement;index=1 end
     waitingSince=os.clock()
    end
    last=os.clock();continue
   end
   waitingSince=nil
   if d.MovementLayer=="Sea"and require(script.Parent.RTSHarborChain).blocks(self.O,unit,current,safe)then
    unit:SetAttribute("RTS_NavigationState","Blocked by an enemy Harbor Chain");break
   end
   unit:SetAttribute("RTS_NavigationState","Moving")
   unit:PivotTo(CFrame.lookAt(safe,safe+delta.Unit))
  end
  unit:SetAttribute("RTS_RouteIndex",index)
 end
 if self.Tickets[unit]==ticket and unit.Parent then
  unit:SetAttribute("RTS_Busy",false);unit:SetAttribute("RTS_LastMoveSucceeded",success)
  unit:SetAttribute("RTS_NavigationState",success and"Arrived"or"Route interrupted");unit:SetAttribute("RTS_MoveRoute",nil)
 end
 return success
end
return N
