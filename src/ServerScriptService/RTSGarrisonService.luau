-- Owns garrison bookkeeping and bounded, collision-checked unloading.
-- Destroying shelters evacuate after their collision hull has left Workspace.
local Service = {}
Service.__index = Service

local function alive(unit)
 return unit and unit.Parent and (unit:GetAttribute("RTS_Health") or 0) > 0
end
local function disconnect(connections)
 for _,connection in connections or {} do connection:Disconnect() end
end

function Service.new(options)
 return setmetatable({
  O=options, Connections=setmetatable({}, {__mode="k"}),
  Shelters=setmetatable({}, {__mode="k"}), Pending=setmetatable({}, {__mode="k"}),
  Anchors=setmetatable({}, {__mode="k"}),AutoRetry=setmetatable({}, {__mode="k"}),Blocked=setmetatable({}, {__mode="k"}),
 }, Service)
end

function Service:anchor(building)
 local position=self.O.Position(building)
 if not position then return nil end
 local root=building:IsA("Model") and building.PrimaryPart
 -- Factory pivots can be at a tall foundation's centre. Search at its foot,
 -- retaining the actual bridge/elevated foundation height rather than map sea level.
 return root and Vector3.new(position.X,root.Position.Y-root.Size.Y/2,position.Z) or position
end

function Service:count(building)
 local set=self.O.ByBuilding[building]
 local count=0
 for unit in set or {} do
  if alive(unit) and unit:GetAttribute("RTS_Garrisoned")==true and self.O.ByUnit[unit]==building then
   count+=1
  elseif self.O.ByUnit[unit]==building then
   self:detach(unit)
  else
   set[unit]=nil
  end
 end
 if building.Parent then
  building:SetAttribute("RTS_GarrisonCount",count)
  local occupants={}
  for unit in set or{}do if alive(unit)and self.O.ByUnit[unit]==building then occupants[#occupants+1]={Id=unit:GetAttribute("RTS_NetworkId"),Kind=unit:GetAttribute("RTS_UnitType")}end end
  table.sort(occupants,function(a,b)return tostring(a.Id)<tostring(b.Id)end)
  building:SetAttribute("RTS_GarrisonOccupants115",#occupants>0 and game.HttpService:JSONEncode(occupants)or nil)
 end
 return count
end

function Service:syncUnloadStatus(building)
 if not building or not building.Parent then return end
 local blocked=0
 for unit in self.O.ByBuilding[building]or{}do
  if self.Blocked[unit]and alive(unit)and self.O.ByUnit[unit]==building then blocked+=1 end
 end
 building:SetAttribute("RTS_UnloadStatus",blocked>0 and("Exit blocked · "..blocked.." inside; clear space and unload again.")or nil)
end

function Service:detach(unit)
 local building=self.O.ByUnit[unit]
 self.O.ByUnit[unit]=nil
 self.Anchors[unit]=nil;self.AutoRetry[unit]=nil;self.Blocked[unit]=nil
 disconnect(self.Connections[unit]);self.Connections[unit]=nil
 if unit.Parent then unit:SetAttribute("RTS_Garrisoned",false) end
 local set=building and self.O.ByBuilding[building]
 if set then
  set[unit]=nil
  local count=0
  for other in set do
   if alive(other) and other:GetAttribute("RTS_Garrisoned")==true then count+=1 end
  end
  if building.Parent then building:SetAttribute("RTS_GarrisonCount",count);self:count(building);self:syncUnloadStatus(building) end
  if next(set)==nil then
   self.O.ByBuilding[building]=nil
   disconnect(self.Shelters[building]);self.Shelters[building]=nil
  end
 end
end

function Service:attach(unit,building)
 self:detach(unit)
 local set=self.O.ByBuilding[building]
 if not set then set=setmetatable({}, {__mode="k"});self.O.ByBuilding[building]=set end
 self.O.ByUnit[unit]=building;set[unit]=true
 self.Anchors[unit]=self:anchor(building)
 unit:SetAttribute("RTS_Garrisoned",true)
 self.Connections[unit]={
  unit.Destroying:Connect(function() self:detach(unit) end),
  unit:GetAttributeChangedSignal("RTS_Health"):Connect(function()
   if (unit:GetAttribute("RTS_Health") or 0)<=0 then self:detach(unit) end
  end),
 }
 -- Includes Castles and any future eligible shelter, even outside ordinary construction.
 if not self.Shelters[building] then
  self.Shelters[building]={building.Destroying:Connect(function() self:release(building,true) end)}
 end
 self:count(building)
end

function Service:occupied(except)
 local positions={};local planner=self.O.Planner()
 for _,other in self.O.Units:GetChildren() do
  if other~=except and alive(other) and other:GetAttribute("RTS_Garrisoned")~=true then
   local position=self.O.Position(other)
   if position then positions[#positions+1]={Position=position-Vector3.new(0,self.O.Config.HeightOffset,0),Radius=planner and planner.bodyRadius and planner:bodyRadius(other)or 1.8}end
  end
 end
 return positions
end

function Service:destination(unit,origin)
 local planner=self.O.Planner()
 if not origin or not planner then return nil end
 local config=self.O.Config
 local occupied=self:occupied(unit)
 local remaining=config.MaxSurfaceProbes
 local function try(anchor)
  if remaining<=0 then return nil end
  local positions,details=planner:plan({unit},anchor,function() return Vector3.zero end,{
   ReservedPositions=occupied, MaxSurfaceProbes=remaining,
   Accept=self.O.ClearExit and function(point)return self.O.ClearExit(self.O.ByUnit[unit],origin,point)end,
  })
  remaining-=details.Probes or 0
  return positions[1]
 end
 local position=try(origin)
 if position then return position end
 for _,radius in config.SearchRadii do
  for i=0,config.Directions-1 do
   if remaining<=0 then return nil end
   local angle=i/config.Directions*math.pi*2
   position=try(origin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius))
   if position then return position end
  end
 end
 return nil
end

function Service:exit(unit,origin,removed,automatic)
 if automatic and(self.AutoRetry[unit]or 0)>os.clock()then return false end
 if not unit or not unit.Parent or unit:GetAttribute("RTS_Garrisoned")~=true then return false end
 if not alive(unit) then self:detach(unit);return false end
 local building=self.O.ByUnit[unit]
 -- A normal unload cannot race an already scheduled shelter evacuation.
 if building and self.Pending[building] and not removed then return false end
 origin=origin or self.Anchors[unit] or (building and self:anchor(building)) or self.O.Position(unit)
 local destination=self:destination(unit,origin)
 if not destination then
  if not removed and building and building.Parent then
   self.Blocked[unit]=true;self:syncUnloadStatus(building)
   self.AutoRetry[unit]=os.clock()+2
   return false
  end
  -- Bounded failure rule: no hidden, invulnerable survivors if no legal ground
  -- remains after destruction. Ordinary blocked unloading never destroys troops.
  self:detach(unit)
  self.O.Lost(unit)
  unit:Destroy()
  return false
 end
 self.O.Stop(unit)
 local root=unit:FindFirstChild("HumanoidRootPart")
 -- Move the still-hidden anchored body first; never restore collision inside a building.
 unit:PivotTo(CFrame.new(destination+Vector3.new(0,self.O.Config.HeightOffset,0)))
 self:detach(unit)
 self.O.Hide(unit,false)
 unit:SetAttribute("RTS_Busy",false)
 if root and root:IsA("BasePart") then
  root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
  root.Anchored=false
  pcall(function() root:SetNetworkOwner(nil) end)
  local humanoid=unit:FindFirstChildOfClass("Humanoid")
  if humanoid then humanoid:MoveTo(root.Position) end
 end
 self:syncUnloadStatus(building)
 return true
end

function Service:release(building,destroying)
 local set=self.O.ByBuilding[building]
 if not set then return true end
 if self.Pending[building] then return false end
 local release={}
 for unit in set do release[#release+1]=unit end
 if not destroying then
  for _,unit in release do self:exit(unit) end
  -- Failed exits retain both maps and occupancy so the player can retry.
  return self:count(building)==0
 end
 local job={Epoch=self.O.Epoch(),Origin=self:anchor(building)}
 self.Pending[building]=job
 task.defer(function()
  -- Reset invalidates deferred jobs before a new battlefield can exist.
  if self.Pending[building]~=job then return end
  if self.O.Epoch()~=job.Epoch then
   for _,unit in release do
    if self.O.ByUnit[unit]==building then self:detach(unit);if unit.Parent then unit:Destroy() end end
   end
  else
   for _,unit in release do
    if self.O.ByUnit[unit]==building then self:exit(unit,job.Origin,true) end
   end
  end
  self.Pending[building]=nil
 end)
end

function Service:reset()
 for _,connections in self.Connections do disconnect(connections) end
 for _,connections in self.Shelters do disconnect(connections) end
 table.clear(self.Connections);table.clear(self.Shelters)
 table.clear(self.Pending);table.clear(self.Anchors);table.clear(self.AutoRetry);table.clear(self.Blocked)
end
return Service
