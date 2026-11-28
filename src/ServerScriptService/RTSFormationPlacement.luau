-- Server-owned formation destinations on actual standing surfaces, with a bounded per-order budget.
local Planner={}
Planner.__index=Planner
function Planner.new(options)return setmetatable({Options=options},Planner)end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function Planner:bodyRadius(unit)
 return require(game.ReplicatedStorage.RTS.RTSTroopSpacing123).radius(self.Options.Config,unit)
end
function Planner:plan(units,anchor,offset,options)
 options=options or {}
 local ground,indices,special={},{},{}
 for i,u in units do if u:GetAttribute("RTS_MovementLayer")then special[#special+1]={Index=i,Unit=u}else ground[#ground+1]=u;indices[#indices+1]=i end end
 if #special>0 then
  local result,details={}, {Failed=0,Shifted=0}
  if #ground>0 then local positions,stats=self:plan(ground,anchor,offset,options);details=stats;for i,at in positions do result[indices[i]]=at end end
  for i,v in special do
   if not options.Valid or options.Valid(v.Unit)then
    local p=anchor+Vector3.new((i-1)%3*5,0,math.floor((i-1)/3)*5);result[v.Index]=p
    if options.OnReady then options.OnReady(v.Unit,p,v.Index)end
   end
  end
  return result,details
 end
 local o=self.Options;local c=o.Config
 local map=o.Map();if not map or not map.Parent then return {},{Failed=#units}end
 local team=units[1]and units[1]:GetAttribute("RTS_TeamId")or 0
 local group=require(script.Parent.RTSCollision).unitGroup(team)
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.CollisionGroup=group
 ray.FilterDescendantsInstances={map,o.Buildings,o.Castles};ray.RespectCanCollide=true
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include
 overlap.FilterDescendantsInstances=ray.FilterDescendantsInstances;overlap.RespectCanCollide=true;overlap.MaxParts=0;overlap.CollisionGroup=group
 local budget=math.min(c.MaxSurfaceProbes,math.max(48,#units*c.SurfaceProbesPerUnit))
 budget=math.max(0,math.min(budget,options.MaxSurfaceProbes or budget))
 local used=0;local probes={};local reserved={};local positions={};local shifted,failed=0,0
 local planAt=os.clock();local sliceAt=planAt;local activeCpu,slices,peak=0,0,0
 local function cooperate()
  local elapsed=os.clock()-sliceAt
  if options.Yield and elapsed>.002 then activeCpu+=elapsed;peak=math.max(peak,elapsed);slices+=1;task.wait();sliceAt=os.clock()end
 end
 local radius=o.Radius
 local height=o.Height
 local function bodyRadius(unit)return self:bodyRadius(unit)end
 local maxRadius=c.FormationSeparation/2
 for _,unit in units do maxRadius=math.max(maxRadius,bodyRadius(unit))end
 local function stand(at,swims,body)
  body=math.max(radius,body or radius)
  local key=string.format("%.2f:%.2f:%.2f:%s",at.X,at.Y,at.Z,tostring(swims)..":"..tostring(body))
  if probes[key]~=nil then return probes[key]or nil end
  if used>=budget then return nil end
  local p
  if o.InBounds(at)and(swims or not o.InWater(at,body*.65))then
   cooperate();used+=1
   local hit=workspace:Raycast(at+Vector3.new(0,c.ProbeRise,0),Vector3.new(0,-c.ProbeRise-c.MaxHeightDifference-1,0),ray)
   if hit and hit.Normal.Y>=math.cos(math.rad(c.MaxSlopeDegrees))and math.abs(hit.Position.Y-anchor.Y)<=c.MaxHeightDifference then
    local part=hit.Instance
    -- Only authored standing surfaces qualify; roofs and steep scarps cannot be rally targets.
    local walkable=part==map:FindFirstChild("Ground")or part:GetAttribute("RTS_WalkSurface")==true
     or part:GetAttribute("RTS_BridgeWalkable")==true or part.Name=="ApproachRamp"or part.Name=="StoneAbutment"
    if walkable then
     local atFloor=hit.Position
     local box=CFrame.new(atFloor+Vector3.new(0,height/2+.18,0));local blocked=false
     for _,other in workspace:GetPartBoundsInBox(box,Vector3.new(body*2,height-.15,body*2),overlap)do
      if other~=part then blocked=true;break end
     end
     if not blocked then p=atFloor end
    end
   end
  end
  probes[key]=p or false;return p
 end
 local function cell(p)return math.floor(p.X/c.FormationSeparation),math.floor(p.Z/c.FormationSeparation)end
 local function free(p,body)
  body=body or c.FormationSeparation/2
  if options.Accept and not options.Accept(p)then return false end
  local x,z=cell(p)
  local extent=math.ceil((body+maxRadius)/c.FormationSeparation)
  for dx=-extent,extent do for dz=-extent,extent do
   for _,q in reserved[(x+dx+32768)*65536+(z+dz+32768)]or{}do if math.abs(p.Y-q.Position.Y)<height and flat(p,q.Position)<math.max(c.FormationSeparation,body+q.Radius) then return false end end
  end end
  return true
 end
 local function reserve(p,body)
  maxRadius=math.max(maxRadius,body or c.FormationSeparation/2)
  local x,z=cell(p);local key=(x+32768)*65536+(z+32768)
  reserved[key]=reserved[key]or{};table.insert(reserved[key],{Position=p,Radius=body or c.FormationSeparation/2})
 end
 for _,p in options.ReservedPositions or {} do if typeof(p)=="Vector3"then reserve(p)else reserve(p.Position,p.Radius)end end
 -- Leave room for settled friendly troops outside this order; never inspect hidden enemies.
 if o.Units and units[1]then
  local selected={};for _,u in units do selected[u]=true end
  local team=units[1]:GetAttribute("RTS_TeamId");local count=0
  for _,u in o.Units:GetChildren()do
   if not selected[u]and u:IsA("Model")and u.PrimaryPart and u:GetAttribute("RTS_TeamId")==team and u:GetAttribute("RTS_Garrisoned")~=true and not u:GetAttribute("RTS_MovementLayer")and u:GetAttribute("RTS_Busy")~=true and(u:GetAttribute("RTS_Health")or 0)>0 then
    local at=u:GetPivot().Position;if flat(at,anchor)<35 then reserve(at,bodyRadius(u));count+=1;if count>=64 then break end end
   end
  end
 end
 local function connected(a,b,unit)
  if o.Connected then return o.Connected(unit,a,b)end
  local from=a+Vector3.new(0,height*.55,0);local to=b+Vector3.new(0,height*.55,0)
  return workspace:Raycast(from,to-from,ray)==nil
 end
 local base=stand(anchor,false)
 if not base then
  for _,distance in {c.FormationSpacing,c.FormationSpacing*2}do
   for i=0,7 do local angle=i*math.pi/4;local p=stand(anchor+Vector3.new(math.cos(angle)*distance,0,math.sin(angle)*distance),false)
    if p then base=p;break end
   end
   if base then break end
  end
 end
 if not base then return {},{Failed=#units,Probes=used,Adjusted=0}end
 local spacing=c.FormationSpacing
 local rings=math.ceil(math.sqrt(#units))+2
 local pool={base}
 for r=1,rings do
  local count=math.max(6,math.floor(2*math.pi*r*spacing/c.FormationSeparation))
  for i=0,count-1 do
  local angle=i/count*math.pi*2
  pool[#pool+1]=base+Vector3.new(math.cos(angle)*r*spacing,0,math.sin(angle)*r*spacing)
 end end
 local nextFallback={} -- Large bodies cannot consume the small troops' fallback search.
 -- Commander ranks use fixed destinations. Match nearby troops only among unassigned slots.
 local preferred = options.PreferredPositions
 local desiredSlots, assigned, placementOrder = {}, {}, {}
 local freeSlots = #units
 if preferred then
  local byRank = {{}, {}, {}, {}, {}}
  for index, unit in units do
   local slot = preferred[unit]
   if slot then
    desiredSlots[index] = slot.Position
    assigned[index] = true
    freeSlots -= 1
    table.insert(byRank[slot.Rank], index)
   end
  end
  for _, rank in byRank do
   for _, index in rank do table.insert(placementOrder, index) end
  end
  for index = 1, #units do
   if not assigned[index] then table.insert(placementOrder, index) end
  end
 else
  for index = 1, #units do placementOrder[index] = index end
 end
 for slot=1,freeSlots do
  cooperate()
  local best,cost
  for index,unit in units do if not assigned[index]then
   local goal=anchor+offset(slot,freeSlots,unit:GetAttribute("RTS_Formation"))
   local root=unit.PrimaryPart;local at=root and root.Position or anchor
   local d=(Vector2.new(at.X-goal.X,at.Z-goal.Z)).Magnitude
   if not cost or d<cost then best,cost=index,d end
  end end
  if best then assigned[best]=true;desiredSlots[best]=anchor+offset(slot,freeSlots,units[best]:GetAttribute("RTS_Formation"))end
 end
 for _, index in placementOrder do
  local unit = units[index]
  cooperate()
  if options.Valid and not options.Valid(unit)then continue end
  local body=bodyRadius(unit)
  local clearance=math.max(radius,body,o.ClearanceRadius and o.ClearanceRadius(unit)or 0)
  local desired=desiredSlots[index]or(anchor+offset(index,#units,unit:GetAttribute("RTS_Formation")))
  local p=stand(desired,unit:GetAttribute("RTS_CanCrossWater")==true,clearance)
  if not p or not free(p,body)or not connected(base,p,unit)then
   p=nil
   -- Fallback slots fill outward from the rally point; preferred valid slots keep their formation.
   local poolKey=tostring(body)..":"..tostring(clearance)..":"..tostring(unit:GetAttribute("RTS_CanCrossWater")==true)
   local cursor=nextFallback[poolKey]or 1
   while cursor<=#pool and used<budget do
    local candidate=pool[cursor];cursor+=1;nextFallback[poolKey]=cursor
    if cursor%16==0 then cooperate();if options.Valid and not options.Valid(unit)then break end end
    if free(candidate,body)then
     local possible=stand(candidate,unit:GetAttribute("RTS_CanCrossWater")==true,clearance)
     if possible and free(possible,body)and connected(base,possible,unit)then p=possible;break end
    end
   end
  end
  if p and(not options.Valid or options.Valid(unit))then
   positions[index]=p;reserve(p,body);if flat(p,desired)>.5 then shifted+=1 end
   if options.OnReady then options.OnReady(unit,p,index)end
  elseif not options.Valid or options.Valid(unit)then failed+=1 end
 end
 local tail=os.clock()-sliceAt;activeCpu+=tail;peak=math.max(peak,tail)
 return positions,{Adjusted=shifted,Failed=failed,Probes=used,CpuMs=activeCpu*1000,ElapsedMs=(os.clock()-planAt)*1000,Slices=slices,MaxSliceMs=peak*1000}
end
return Planner
