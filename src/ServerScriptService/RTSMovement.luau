-- Bounded, cancellable navigation shared by human and AI orders.
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Geometry=require(script.Parent.RTSNavigationGeometry51)
local computingPaths=0
local Movement = {}
Movement.__index = Movement

function Movement.isFinitePosition(p)
	return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z
		and math.abs(p.X) < 100000 and math.abs(p.Y) < 10000 and math.abs(p.Z) < 100000
end

function Movement.installCollisionGroup()
 require(script.Parent.RTSCollision).install()
end
function Movement.setUnitCollision(model)
 require(script.Parent.RTSCollision).unit(model)
end

function Movement.new(options)
	local self=setmetatable({Options=options,Active=setmetatable({},{__mode="k"}),Metrics={PathComputes=0,PathComputeMs=0,Orders=0,Failed=0,StartSamples=0,StartMs=0,MaxStartMs=0}},Movement)
 self.Geometry=Geometry.new(options)
 self.WorkFrame=0;self.WorkSpent=0
 self.Queries={};self.QueryFirst=1;self.QueryLast=0
 self.StartQueries={};self.StartFirst=1;self.StartLast=0;self.StartSpent=0;self.LowServed=false
 self.BudgetConnection=RunService.Heartbeat:Connect(function()
  self.Metrics.MaxQueryFrameMs=math.max(self.Metrics.MaxQueryFrameMs or 0,self.WorkSpent*1000)
  self.WorkFrame+=1;self.WorkSpent=0;self.StartSpent=0;self.LowServed=false
 end)
 self.Passage=require(script.Parent.RTSPassageRouting101).new(self)
 self.ClampConnection=RunService.PreSimulation:Connect(function()
  for _,unit in ipairs(options.Units:GetChildren())do
   local root=unit.PrimaryPart;local hum=unit:FindFirstChildOfClass("Humanoid")
   if root and hum and not root.Anchored then
    local allowed=unit:GetAttribute("RTS_AllowedWalkSpeed")or hum.WalkSpeed
    if(unit:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()then allowed=0 end
    local v=root.AssemblyLinearVelocity;local flat=Vector3.new(v.X,0,v.Z)
    if flat.Magnitude>allowed then local clamped=flat.Magnitude>.001 and flat.Unit*allowed or Vector3.zero;root.AssemblyLinearVelocity=Vector3.new(clamped.X,v.Y,clamped.Z)end
   end
  end
 end)
 return self
end

function Movement:cancel(unit,soft)
 self.Active[unit]=nil
 self:queryHead()
 unit:SetAttribute("RTS_TravelFormation101",nil)
 if unit:GetAttribute("RTS_NavigationState")=="Moving"then unit:SetAttribute("RTS_NavigationState","Cancelled")end
 local root=unit:FindFirstChild("HumanoidRootPart");local humanoid=unit:FindFirstChildOfClass("Humanoid")
 if root and humanoid then
  if soft then humanoid:Move(Vector3.zero,false)else humanoid:MoveTo(root.Position)end
  local v=root.AssemblyLinearVelocity
  if not soft and not root.Anchored then root.AssemblyLinearVelocity=Vector3.new(0,v.Y,0)end
 end
 unit:SetAttribute("RTS_MoveRoute",nil);unit:SetAttribute("RTS_RouteIndex",nil);unit:SetAttribute("RTS_OrderDestination",nil)
end

function Movement:publish(unit,points,ticket)
 local list={}
 for i,p in ipairs(points)do if i>96 then break end;list[#list+1]={math.round(p.X*10)/10,math.round(p.Y*10)/10,math.round(p.Z*10)/10}end
 unit:SetAttribute("RTS_MoveRoute",game:GetService("HttpService"):JSONEncode(list))
 unit:SetAttribute("RTS_RouteIndex",1)
 if ticket then ticket.Route=points end
end
function Movement:valid(unit, token, ticket)
	local humanoid = unit and unit:FindFirstChildOfClass("Humanoid")
	return unit and unit.Parent and humanoid and humanoid.Health > 0
		and self.Options.TokenValid(unit, token) and (not ticket or self.Active[unit] == ticket)
end

local function flatDistance(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- FIFO admission prevents a long route from repeatedly taking the next frame's budget
-- ahead of another troop's first step. Cancelled tickets never hold a query slot.
function Movement:queryHead()
 local function prune(priority)
  local list=priority and self.StartQueries or self.Queries
  local first=priority and self.StartFirst or self.QueryFirst
  local last=priority and self.StartLast or self.QueryLast
  while first<=last do
   local entry=list[first]
   if entry and not entry.Cancelled and(not entry.Deadline or os.clock()<entry.Deadline)and self:valid(entry.Unit,entry.Token,entry.Ticket)then
    if priority then self.StartFirst=first else self.QueryFirst=first end
    return entry
   end
   list[first]=nil;first+=1
  end
  if priority then self.StartQueries={};self.StartFirst=1;self.StartLast=0
  else self.Queries={};self.QueryFirst=1;self.QueryLast=0 end
 end
 local first,route=prune(true),prune(false)
 -- Reserve admission for short first-step probes, with a route turn every third frame
 -- and a two-ms startup share. The total three-ms geometry budget is unchanged.
 if first and(not route or not(self.WorkFrame%3==0 and not self.LowServed)and self.StartSpent<.002)then return first end
 return route or first
end
function Movement:clearSegment(unit,from,to,token,ticket,queryDeadline,firstStep)
 -- Only yielding movement tasks use this budget; synchronous placement checks stay synchronous.
 if token and ticket then
  if self.Destroyed or not self:valid(unit,token,ticket)then return false end
  self:queryHead()
  local entry={Unit=unit,Token=token,Ticket=ticket,Deadline=queryDeadline,FirstStep=firstStep==true}
  if entry.FirstStep then self.StartLast+=1;self.StartQueries[self.StartLast]=entry
  else self.QueryLast+=1;self.Queries[self.QueryLast]=entry end
  self.Metrics.MaxQueuedQueries=math.max(self.Metrics.MaxQueuedQueries or 0,self.QueryLast-self.QueryFirst+1+self.StartLast-self.StartFirst+1)
  local waitAt=os.clock()
  while self:queryHead()~=entry or self.WorkSpent>=.003 do
   if self.Destroyed or not self:valid(unit,token,ticket)or(queryDeadline and os.clock()>=queryDeadline)then
    entry.Cancelled=true;self:queryHead();return false
   end
   self.Metrics.BudgetYields=(self.Metrics.BudgetYields or 0)+1
   local frame=self.WorkFrame
   repeat RunService.Heartbeat:Wait()until self.WorkFrame~=frame or self.Destroyed or not self:valid(unit,token,ticket)
  end
  if entry.FirstStep then self.StartQueries[self.StartFirst]=nil;self.StartFirst+=1
  else self.Queries[self.QueryFirst]=nil;self.QueryFirst+=1;self.LowServed=true end
  local waited=os.clock()-waitAt;ticket.BudgetWait=(ticket.BudgetWait or 0)+waited
  self.Metrics.MaxQueryWaitMs=math.max(self.Metrics.MaxQueryWaitMs or 0,waited*1000)
  if entry.FirstStep then self.Metrics.MaxFirstStepWaitMs=math.max(self.Metrics.MaxFirstStepWaitMs or 0,waited*1000)end
  if self.Destroyed or not self:valid(unit,token,ticket)or(queryDeadline and os.clock()>=queryDeadline)then self:queryHead();return false end
  local at=os.clock();local clear,hit=self.Geometry:trace(unit,from,to)
  local elapsed=os.clock()-at;self.WorkSpent+=elapsed
  if entry.FirstStep then self.StartSpent+=elapsed end
  self.Metrics.QueryCpuMs=(self.Metrics.QueryCpuMs or 0)+elapsed*1000
  return clear,hit
 end
 return self.Geometry:trace(unit,from,to)
end

local function arrived(root,humanoid,destination,tolerance)
 local vertical=math.max(4.5,humanoid.HipHeight+root.Size.Y/2+1)
 return flatDistance(root.Position,destination)<=tolerance and math.abs(root.Position.Y-destination.Y)<=vertical
end
local function reachedTarget(ticket)
 return ticket and ticket.Reached and ticket.Reached() or false
end

local function started(self,ticket)
 if ticket and not ticket.FirstMoveAt then
  ticket.FirstMoveAt=os.clock();local ms=(ticket.FirstMoveAt-ticket.StartedAt)*1000
  self.Metrics.StartSamples+=1;self.Metrics.StartMs+=ms;self.Metrics.MaxStartMs=math.max(self.Metrics.MaxStartMs,ms)
  local unit=ticket.Unit;local id=ticket.Receipt
  if unit and unit.Parent and(id==nil or unit:GetAttribute("RTS_MoveReceipt101")~=id)then
   unit:SetAttribute("RTS_MoveReceipt101",id);unit:SetAttribute("RTS_MoveStartedAt101",workspace:GetServerTimeNow())
  end
 end
end
-- Advance only over a short, physically validated prefix while a longer path is prepared.
-- The same ticket owns both phases; this creates no second movement loop.
function Movement:prime(unit,humanoid,root,destination,token,ticket)
 if not self:valid(unit,token,ticket)or reachedTarget(ticket)or flatDistance(root.Position,destination)<4
  or(unit:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()then return end
 local distance=flatDistance(root.Position,destination)
 local step=math.min(distance,math.clamp(humanoid.WalkSpeed*.45,4,10))
 local probe=root.Position:Lerp(destination,step/distance)
 local floor=self.Geometry:floor(probe)
 if floor and self:clearSegment(unit,root.Position,floor.Position,token,ticket,nil,true)then
  humanoid:MoveTo(floor.Position);started(self,ticket)
  self.Metrics.Primes=(self.Metrics.Primes or 0)+1
 end
end
function Movement:direct(unit,humanoid,root,destination,token,tolerance,ticket,deadline,repath,passThrough)
 tolerance=math.max(.2,tolerance or self.Options.Config.DirectArrivalDistance or 2)
 deadline=deadline or os.clock()+math.min(45,flatDistance(root.Position,destination)/math.max(4,humanoid.WalkSpeed)*2+5)
 local issuedAt,checkedAt=-math.huge,os.clock()
 local bestDistance,progressAt=flatDistance(root.Position,destination),os.clock()
 local function steer(now)
  local delta=Vector3.new(destination.X-root.Position.X,0,destination.Z-root.Position.Z)
  local allowed=unit:GetAttribute("RTS_AllowedWalkSpeed");if allowed then humanoid.WalkSpeed=allowed end
  local precise=delta.Magnitude<math.max(2.4,humanoid.WalkSpeed*.16)
  if now-issuedAt>=(precise and .04 or .35)then
   -- MoveTo has its own ~one-stud arrival zone. Direct steering completes tighter work/attack tolerances.
   if precise and delta.Magnitude>.01 then
    humanoid:Move(delta.Unit,false);self.Metrics.PreciseSteps=(self.Metrics.PreciseSteps or 0)+1
   else humanoid:MoveTo(destination)end
   issuedAt=now;started(self,ticket)
  end
 end
 if self:valid(unit,token,ticket)and not reachedTarget(ticket)and not arrived(root,humanoid,destination,tolerance)
  and(unit:GetAttribute("RTS_RootedUntil")or 0)<=workspace:GetServerTimeNow()then steer(os.clock())end
 while self:valid(unit,token,ticket)and os.clock()<deadline do
  RunService.Heartbeat:Wait()
  if not self:valid(unit,token,ticket)then return false end
  if reachedTarget(ticket)then humanoid:Move(Vector3.zero,false);return true end
  if arrived(root,humanoid,destination,tolerance)then
   if not passThrough then humanoid:Move(Vector3.zero,false)end
   return true
  end
  local now=os.clock()
  if repath and repath()then return false end
  if(unit:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()then
   humanoid:Move(Vector3.zero,false);progressAt=now;bestDistance=flatDistance(root.Position,destination);issuedAt=-math.huge;continue
  end
  steer(now)
  if now-checkedAt>=.35 then
   checkedAt=now
   local distance=flatDistance(root.Position,destination)
   local at=root.Position:Lerp(destination,math.min(1,math.max(5,humanoid.WalkSpeed*.45)/math.max(.01,distance)))
   if not self:clearSegment(unit,root.Position,at,token,ticket)then
    self.Metrics.Repaths=(self.Metrics.Repaths or 0)+1;return false
   end
  end
  local distance=flatDistance(root.Position,destination)
  if distance<bestDistance-.12 then bestDistance=distance;progressAt=now
  elseif now-progressAt>(self.Options.Config.StuckTimeout or 2.25)then return false end
 end
 return false
end

-- Private server geometry may not be represented by Studio's navigation mesh.
-- A bounded visibility search around physical obstacle footprints fills that gap.
function Movement:detour(unit,from,to,token,ticket)
 local wallDeadline=os.clock()+.35;local exhausted=false
 local nodes={from,to};local scores={[1]=0};local parents={};local closed={};local seen={};local checked=0
 local function hitBetween(a,b)
  local clear,hit=self:clearSegment(unit,a,b,token,ticket,wallDeadline)
  if os.clock()>=wallDeadline then exhausted=true;return false end
  if clear then return nil end
  return hit or false
 end
 local function addObstacle(hit)
  if not hit or hit==false or #nodes>=50 then return end
  local object=hit.Instance;local current=object.Parent
  while current and current~=workspace do
   if current:IsA("Model") and (current:GetAttribute("RTS_ObjectType")=="Building" or current:GetAttribute("RTS_MapBuilderObject")==true)then object=current;break end
   current=current.Parent
  end
  if seen[object]then return end;seen[object]=true
  local cf,size
  if object:IsA("Model")then cf,size=require(game.ReplicatedStorage.RTS.RTSObjectGeometry).bounds(object)else cf,size=object.CFrame,object.Size end
  local margin=self.Geometry:radius(unit)+1.2
  for _,x in ipairs({-size.X/2-margin,size.X/2+margin})do for _,z in ipairs({-size.Z/2-margin,size.Z/2+margin})do
   local p=cf:PointToWorldSpace(Vector3.new(x,0,z));p=Vector3.new(p.X,from.Y,p.Z)
   local floor=self.Geometry:floor(p)
   if floor and(unit:GetAttribute("RTS_CanCrossWater")==true or not self.Options.InWater(floor.Position,.5))then table.insert(nodes,floor.Position)end
  end end
 end
 addObstacle(hitBetween(from,to))
 if exhausted then return nil end
 local waited=ticket and(ticket.BudgetWait or 0)or 0
 local deadline=os.clock()+.06 -- Separate CPU work from deliberate yielding; wall limit includes query waits.
 for iteration=1,50 do
  if not self:valid(unit,token,ticket)or os.clock()>deadline+(ticket and(ticket.BudgetWait or 0)-waited or 0)or os.clock()>wallDeadline then return nil end
  local best,priority
  for index,score in pairs(scores)do if not closed[index]then local value=score+flatDistance(nodes[index],to);if not priority or value<priority then priority=value;best=index end end end
  if not best then return nil end
  if best==2 then
   local route={};local index=2
   while index~=1 do table.insert(route,1,nodes[index]);index=parents[index];if not index then return nil end end
   return route
  end
  closed[best]=true
  local available=#nodes
  for nextIndex=2,available do
   if nextIndex~=best and not closed[nextIndex]then
    local hit=hitBetween(nodes[best],nodes[nextIndex]);checked+=1
    if exhausted then return nil end
    if hit==nil then
     local cost=scores[best]+flatDistance(nodes[best],nodes[nextIndex])
     if not scores[nextIndex] or cost<scores[nextIndex]then scores[nextIndex]=cost;parents[nextIndex]=best end
    elseif hit~=false then addObstacle(hit)end
    if checked%32==0 then local waiting=os.clock();task.wait();deadline+=os.clock()-waiting;if not self:valid(unit,token,ticket)then return nil end end
   end
  end
  -- Newly discovered corners must also be reachable from the start and visited nodes.
  if #nodes>available then
   for index in pairs(closed)do closed[index]=nil end
  end
 end
 return nil
end


function Movement:refineWaypoints(unit,from,waypoints,token,ticket)
 local result={};local index=1;local probes=0;local deadline=os.clock()+.12
 local floor=self.Geometry:floor(from);local groundFrom=floor and floor.Position or from
 while index<=#waypoints do
  if not self:valid(unit,token,ticket)then return result end
  -- Smooth only a bounded prefix before departure. Keep the remaining native path;
  -- each segment is validated as it is followed rather than delaying the entire army.
  if os.clock()>=deadline or probes>=8 then
   for remaining=index,#waypoints do local wp=waypoints[remaining];result[#result+1]={Position=wp.Position,Action=wp.Action,Label=wp.Label,SourceIndex=remaining}end
   break
  end
  local best=index
  if waypoints[index].Action~=Enum.PathWaypointAction.Jump then
   for nextIndex=index+1,math.min(index+4,#waypoints)do
    if waypoints[nextIndex].Action==Enum.PathWaypointAction.Jump then break end
    local point=waypoints[nextIndex].Position
    if math.abs(groundFrom.Y-point.Y)>1.6 then break end
    probes+=1;if probes>8 or os.clock()>=deadline then break end
    if self:clearSegment(unit,groundFrom,point,token,ticket,deadline)then best=nextIndex else break end
   end
  end
  local wp=waypoints[best]
  result[#result+1]={Position=wp.Position,Action=wp.Action,Label=wp.Label,SourceIndex=best}
  groundFrom=wp.Position;index=best+1
  if #result%12==0 then task.wait()end
 end
 return result
end
function Movement:pathSegment(unit, humanoid, root, destination, token, tolerance, ticket, deadline, passThrough)
	local cfg = self.Options.Config
	for attempt = 1, 3 do
		if not self:valid(unit, token, ticket) or os.clock() >= deadline then return false end
		if self:clearSegment(unit, root.Position, destination,token,ticket) then
   self:publish(unit,{destination},ticket)
			if self:direct(unit, humanoid, root, destination, token, tolerance, ticket, deadline,nil,passThrough) then return true end
		end
  local queued=self.QueryLast-self.QueryFirst+1+self.StartLast-self.StartFirst+1
  local nativeFirst=attempt==1 and(queued>=8 or computingPaths>=2)
  local detour
  if nativeFirst then self.Metrics.NativeFirst=(self.Metrics.NativeFirst or 0)+1
  else detour=self:detour(unit,root.Position,destination,token,ticket)end
		if detour then
			local reached=true
   self:publish(unit,detour,ticket)
			for index,point in ipairs(detour)do
    unit:SetAttribute("RTS_RouteIndex",index)
                if reachedTarget(ticket) then break end
				if not self:direct(unit,humanoid,root,point,token,index==#detour and tolerance or 1,ticket,deadline,nil,index<#detour or passThrough)then reached=false;break end
			end
			if reached then return true end
		end
  -- Acquire the slot before allocating a Path. Cancelled waiting orders own no Path object.
  while computingPaths>=3 do
   if not self:valid(unit,token,ticket)or os.clock()>=deadline then return false end
   task.wait(.05)
  end
  if not self:valid(unit,token,ticket)or os.clock()>=deadline then return false end
  local path = PathfindingService:CreatePath({
   AgentRadius=self.Geometry:radius(unit),AgentHeight=unit:GetAttribute("RTS_NavigationHeight99")or cfg.AgentHeight,
   AgentCanJump=cfg.AgentCanJump,WaypointSpacing=cfg.WaypointSpacing,Costs=self.Options.PathCosts(unit),
  })
  computingPaths+=1;self.Metrics.PathComputes+=1;local computeAt=os.clock()
  local ok = pcall(function()path:ComputeAsync(root.Position,destination)end)
  self.Metrics.PathComputeMs+=(os.clock()-computeAt)*1000;computingPaths-=1
		if not self:valid(unit, token, ticket) then path:Destroy();return false end
		if ok and path.Status == Enum.PathStatus.Success then
			local waypoints, previous, safe = path:GetWaypoints(), root.Position, true
			for _, waypoint in ipairs(waypoints) do
				if unit:GetAttribute("RTS_CanCrossWater") ~= true
					and self.Options.CrossesWater(previous, waypoint.Position) then safe = false; break end
				previous = waypoint.Position
			end
			if safe and #waypoints > 0 then
    waypoints=self:refineWaypoints(unit,root.Position,waypoints,token,ticket)
    local routePoints={};for _,wp in ipairs(waypoints)do routePoints[#routePoints+1]=wp.Position end
    self:publish(unit,routePoints,ticket)
				local currentIndex,blocked=1,false
    local connection=path.Blocked:Connect(function(index)if index>=currentIndex then blocked=true end end)
				local reached = true
				for index, waypoint in ipairs(waypoints) do
                    if reachedTarget(ticket) then break end
					currentIndex = waypoint.SourceIndex or index
     unit:SetAttribute("RTS_RouteIndex",index)
					if blocked or not self:valid(unit, token, ticket) then reached = false; break end
					if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
					local arrival = index == #waypoints and tolerance or math.min(2, cfg.WaypointAdvanceDistance or 2)
					if not self:direct(unit, humanoid, root, waypoint.Position, token, arrival, ticket, deadline,function()return blocked end,index<#waypoints or passThrough) then reached = false; break end
				end
				connection:Disconnect()
				if reached and self:valid(unit, token, ticket)
					and (reachedTarget(ticket) or arrived(root,humanoid,destination,tolerance+0.1)) then path:Destroy();return true end
			end
		end
  path:Destroy()
		if attempt < 3 then task.wait(0.08 * attempt) end
	end
	return false
end

function Movement:bridgeRoute(unit,start,destination,token,ticket)
 local best,bestScore;local probes=0
 local function current()return not token or self:valid(unit,token,ticket)end
 local radius=self.Geometry:radius(unit)
 for _,bridge in self.Options.GetBridges()do
  if not current()then return nil end
  if not bridge.Parent or not bridge:IsA("BasePart")then continue end
  local axis=bridge.Size.X>=bridge.Size.Z and bridge.CFrame.RightVector or bridge.CFrame.LookVector
  local side=Vector3.new(-axis.Z,0,axis.X).Unit
  local half=math.max(bridge.Size.X,bridge.Size.Z)/2
  local halfWidth=math.max(0,math.min(bridge.Size.X,bridge.Size.Z)/2-radius-.35)
  local desired=math.clamp((destination-bridge.Position):Dot(side),-halfWidth,halfWidth)
  if(unit:GetAttribute("RTS_GroupSize101")or 1)>1 then
   desired=unit:GetAttribute("RTS_CombatClass")=="Siege"and 0 or((unit:GetAttribute("RTS_GroupSlot101")or 1)%2==0 and 1 or-1)*math.min(halfWidth*.55,2.25)
  end
  local approach=half+5
  -- Raised naval decks need their complete ramps, not an entry halfway up them.
  for _,p in bridge.Parent:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_WalkSurface")then
   local r=p.CFrame.RightVector;local u=p.CFrame.UpVector;local l=p.CFrame.LookVector
   local extent=(math.abs(axis:Dot(r))*p.Size.X+math.abs(axis:Dot(u))*p.Size.Y+math.abs(axis:Dot(l))*p.Size.Z)/2
   if math.abs((p.Position-bridge.Position):Dot(side))<2 then approach=math.max(approach,math.abs((p.Position-bridge.Position):Dot(axis))+extent+2)end
  end end
  local y=bridge.Position.Y+bridge.Size.Y/2
  local function onDeck(p)
   local q=bridge.CFrame:PointToObjectSpace(p)
   return math.abs(q.X)<bridge.Size.X/2+.2 and math.abs(q.Z)<bridge.Size.Z/2+.2 and p.Y>=y-.5
  end
  for _,lateral in {desired,0,-halfWidth*.5,halfWidth*.5,-halfWidth,halfWidth}do
   probes+=1
   if probes%12==0 then task.wait();if not current()then return nil end end
   local centre=bridge.Position+side*lateral
   local edgeA=Vector3.new(centre.X, y,centre.Z)-axis*(half-.5)
   local edgeB=Vector3.new(centre.X, y,centre.Z)+axis*(half-.5)
   if not self.Geometry:lane(unit,bridge,lateral,edgeA,edgeB)then continue end
   local af=self.Geometry:floor(Vector3.new(centre.X,y,centre.Z)-axis*approach)
   local bf=self.Geometry:floor(Vector3.new(centre.X,y,centre.Z)+axis*approach)
   if not af or not bf then continue end
   local a,b=af.Position,bf.Position
   local function consider(points)
    local cost=0;local previous=start
    for _,p in points do
     if self.Options.CrossesWater(previous,p)then return end
     cost+=flatDistance(previous,p);previous=p
    end
    if not bestScore or cost<bestScore then best,bestScore=points,cost end
   end
   if onDeck(start)then
    if onDeck(destination)then consider({destination})
    else consider({edgeA,a,destination});consider({edgeB,b,destination})end
   elseif onDeck(destination)then
    consider({a,edgeA,destination});consider({b,edgeB,destination})
   else
    consider({a,edgeA,edgeB,b,destination});consider({b,edgeB,edgeA,a,destination})
   end
  end
 end
 return best
end

function Movement:move(unit, destination, token, tolerance, arrivalTest, maxSeconds)
	if not Movement.isFinitePosition(destination) or not self:valid(unit, token) then return false end
	local humanoid, root = unit:FindFirstChildOfClass("Humanoid"), unit:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end
	if unit:GetAttribute("RTS_CanCrossWater") ~= true and self.Options.InWater(destination, 0.5) then
  unit:SetAttribute("RTS_Busy",false);unit:SetAttribute("RTS_NavigationState","Blocked");unit:SetAttribute("RTS_LastMoveSucceeded",false);return false
 end
 -- A broad solo arrival zone must not merge compact formation destinations.
 if tolerance==nil and(unit:GetAttribute("RTS_GroupSize101")or 1)>1 then tolerance=.3 end
 tolerance = math.clamp(tolerance or self.Options.Config.DirectArrivalDistance or 2, 0.2, 26)
	self.Metrics.Orders+=1
 local ticket = {Unit=unit,Receipt=unit:GetAttribute("RTS_ManualReceipt101"),Reached=arrivalTest,StartedAt=os.clock()}; self.Active[unit] = ticket
 unit:SetAttribute("RTS_OrderDestination",destination)
	unit:SetAttribute("RTS_Busy", true)
	unit:SetAttribute("RTS_NavigationState", "Moving")
 unit:SetAttribute("RTS_LastMoveSucceeded",nil);unit:SetAttribute("RTS_MoveFailure",nil)
	if unit:GetAttribute("RTS_UnitType") == "Trebuchet" then
		if unit:GetAttribute("RTS_Deployed")==true then
			unit:SetAttribute("RTS_Packing",true)
            unit:SetAttribute("RTS_PackStartedAt",workspace:GetServerTimeNow())
			local duration=self.Options.PackTime and self.Options.PackTime(unit)or 2
   unit:SetAttribute("RTS_PackDuration",duration)
   local deadline=os.clock()+duration
			repeat RunService.Heartbeat:Wait() until not self:valid(unit,token,ticket) or os.clock()>=deadline
			if not self:valid(unit,token,ticket) then if self.Active[unit]==ticket then self.Active[unit]=nil end;return false end
			unit:SetAttribute("RTS_Packing",false)
		end
		unit:SetAttribute("RTS_Deployed",false)
	end
	local route = { destination }
 local crosses=unit:GetAttribute("RTS_CanCrossWater")~=true and self.Options.CrossesWater(root.Position,destination)
 if crosses then
  route=self:bridgeRoute(unit,root.Position,destination,token,ticket)
  if route and(unit:GetAttribute("RTS_GroupSize101")or 1)>1 then unit:SetAttribute("RTS_TravelFormation101","Column")end
  -- pass189 route fix: no bridge crossing (e.g. lava fields with an overland way round) -> plain pathfinding.
  -- pathSegment still rejects any waypoint pair that crosses water/lava, so troops walk round, never through.
  if not route then route=self.Passage:route(unit,root.Position,destination)or{destination}end
 else route=self.Passage:route(unit,root.Position,destination)or route end
 if route and route[1]then self:prime(unit,humanoid,root,route[1],token,ticket)end
 if not self:valid(unit,token,ticket)then return false end
	local success = route ~= nil
	local deadline = os.clock() + math.min(75, flatDistance(root.Position, destination) / math.max(4, humanoid.WalkSpeed) * 3 + 15)
	if maxSeconds then deadline=math.min(deadline,os.clock()+maxSeconds) end
	for index, point in ipairs(route or {}) do
        if reachedTarget(ticket) then break end
		local arrival = index == #route and tolerance or 1.0
		if not self:pathSegment(unit, humanoid, root, point, token, arrival, ticket, deadline,index<#route) then success = false; break end
	end
	if self.Active[unit] == ticket then
		self.Active[unit] = nil
  unit:SetAttribute("RTS_TravelFormation101",nil)
  unit:SetAttribute("RTS_MoveRoute",nil);unit:SetAttribute("RTS_RouteIndex",nil);unit:SetAttribute("RTS_OrderDestination",nil)
        if root.Parent then humanoid:MoveTo(root.Position)end
		if self.Options.TokenValid(unit, token) and unit.Parent then
			unit:SetAttribute("RTS_Busy", false)
			unit:SetAttribute("RTS_NavigationState", success and "Arrived" or "Blocked")
			unit:SetAttribute("RTS_LastMoveSucceeded", success)
			if not success then
    self.Metrics.Failed+=1
    humanoid:MoveTo(root.Position);unit:SetAttribute("RTS_MoveFailure","Passage blocked or destination unreachable")
    if self.Options.OnFailure then self.Options.OnFailure(unit)end
   end
		end
	end
	return success
end

function Movement:destroy()
 self.Destroyed=true
 if self.BudgetConnection then self.BudgetConnection:Disconnect();self.BudgetConnection=nil end
 if self.ClampConnection then self.ClampConnection:Disconnect();self.ClampConnection=nil end
 local list={};for unit in self.Active do list[#list+1]=unit end
 for _,unit in list do self:cancel(unit)end
 self.Queries={};self.QueryFirst=1;self.QueryLast=0
 self.StartQueries={};self.StartFirst=1;self.StartLast=0
end
return Movement
