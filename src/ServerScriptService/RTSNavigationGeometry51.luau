-- Physical clearance for ground navigation, including server-private buildings.
-- Floors are sampled along a segment so ramps are not mistaken for vertical walls.
local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
local Walls=require(game.ReplicatedStorage.RTS.RTSWallRules108)
local Collision=require(script.Parent.RTSCollision)
local G={};G.__index=G
local V=Vector3.new
function G.new(o)return setmetatable({O=o,Lanes=setmetatable({},{__mode="k"}),GateFilters={},Metrics={Traces=0,Samples=0,Casts=0,FilterBuilds=0,TotalMs=0}},G)end
function G:radius(unit)
 local wanted=unit:GetAttribute("RTS_NavigationRadius99")
 if wanted then return math.max(self.O.Config.AgentRadius or 2.2,wanted)end
 local class=unit:GetAttribute("RTS_CombatClass")
 return math.max(self.O.Config.AgentRadius or 2.2,class=="Siege"and 3.4 or(class=="Cavalry"or class=="RangedCavalry")and 2.4 or 0)
end
function G:floor(at)
 local map=self.O.Map();local now=os.clock()
 if self.FloorMap~=map or now>(self.FloorUntil or 0)then
  self.FloorMap=map;self.Floors={};self.FloorUntil=now+.12
 end
 local cached=self.Floors[at]
 if cached~=nil then self.Metrics.FloorCacheHits=(self.Metrics.FloorCacheHits or 0)+1;return cached or nil end
 self.Metrics.Samples+=1
 local hit=Surface.sample(map,at,{Rise=5,Drop=24,MinimumNormal=.64})
 self.Floors[at]=hit or false
 return hit
end
-- A walkable top does not make the vertical side of that same part traversable.
-- Refine only discontinuous surface changes; ordinary floor probes keep their cheap path.
function G:transition(a,b)
 if a.Instance==b.Instance or math.abs(a.Position.Y-b.Position.Y)<=1.3 then return true end
 local lo,hi=a,b;local reference=math.max(a.Position.Y,b.Position.Y)
 self.Metrics.SurfaceTransitions=(self.Metrics.SurfaceTransitions or 0)+1
 for _=1,6 do
  local mid=(lo.Position+hi.Position)*.5
  local hit=self:floor(V(mid.X,reference,mid.Z))
  if not hit then return false,a.Position.Y>b.Position.Y and a or b end
  if hit.Instance==a.Instance then lo=hit else hi=hit end
 end
 local run=V(hi.Position.X-lo.Position.X,0,hi.Position.Z-lo.Position.Z).Magnitude
 if math.abs(hi.Position.Y-lo.Position.Y)>1.3+run*1.25 then
  return false,lo.Position.Y>hi.Position.Y and lo or hi
 end
 return true
end
function G:filters(unit,floors)
 local team=unit:GetAttribute("RTS_TeamId")or 0
 local now=os.clock();local item=self.GateFilters[team]
 if not item or now-item.At>.08 then
  local ignored={self.O.Units,self.O.Effects}
  local buildings=self.O.Buildings
  if buildings then for _,b in buildings:GetChildren()do
   if Walls.friendly(b,team)then ignored[#ignored+1]=b
   elseif b:GetAttribute("RTS_BuildingType")=="Gatehouse"and b:GetAttribute("RTS_TeamId")==team
    and b:GetAttribute("RTS_UnderConstruction")~=true and b:GetAttribute("RTS_GateMode")~="Locked"then
    local door=b:FindFirstChild("GateDoor",true);if door then ignored[#ignored+1]=door end
   end
  end end
  item={At=now,Ignored=ignored};self.GateFilters[team]=item;self.Metrics.FilterBuilds+=1
 end
 local ignored=table.clone(item.Ignored)
 for _,p in floors do ignored[#ignored+1]=p end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=ignored;params.RespectCanCollide=true;params.CollisionGroup=Collision.unitGroup(team)
 return params
end
function G:trace(unit,from,to)
 local delta=V(to.X-from.X,0,to.Z-from.Z);local distance=delta.Magnitude
 if distance<.15 then return true end
 if unit:GetAttribute("RTS_CanCrossWater")~=true and self.O.CrossesWater(from,to)then return false,false end
 local samples=math.max(1,math.ceil(distance/3.5))
 if samples>160 then return false,false end
 local previous=self:floor(from);if not previous then return false,false end
 local points={previous.Position};local floors={[previous.Instance]=true}
 local radius=self:radius(unit);local centreHeight=math.max(radius+.35,(unit:GetAttribute("RTS_NavigationHeight99")or self.O.Config.AgentHeight or 5)/2+.3)
 for i=1,samples do
  local probe=from:Lerp(to,i/samples)
  -- Follow the last support height so a rising ramp is not sampled through from underneath.
  probe=V(probe.X,math.max(probe.Y,previous.Position.Y),probe.Z)
  local nextFloor=self:floor(probe)
  if not nextFloor then return false,previous end
  local run=V(nextFloor.Position.X-previous.Position.X,0,nextFloor.Position.Z-previous.Position.Z).Magnitude
  if math.abs(nextFloor.Position.Y-previous.Position.Y)>run*1.25+1.3 then
   return false,nextFloor.Position.Y>previous.Position.Y and nextFloor or previous
  end
  local traversable,edge=self:transition(previous,nextFloor)
  if not traversable then return false,edge end
  for _,hit in {previous,nextFloor}do
   if Surface.deck(hit.Instance)then
    local p=hit.Instance
    if p:GetAttribute("RTS_BridgeWalkable")then
     local q=p.CFrame:PointToObjectSpace(hit.Position)
     -- Support the body across the narrow deck axis; ends may join an approach.
     if p.Size.X>=p.Size.Z and math.abs(q.Z)>p.Size.Z/2-radius-.1
      or p.Size.Z>p.Size.X and math.abs(q.X)>p.Size.X/2-radius-.1 then return false,false end
    end
   end
  end
  points[#points+1]=nextFloor.Position;floors[nextFloor.Instance]=true;previous=nextFloor
 end
 local list={};for p in floors do list[#list+1]=p end
 local params=self:filters(unit,list)
 for i=2,#points do
  local a=points[i-1]+V(0,centreHeight,0);local b=points[i]+V(0,centreHeight,0)
  self.Metrics.Casts+=1
  local hit=workspace:Spherecast(a,radius,b-a,params)
  if hit then return false,hit end
 end
 return true
end
local trace=G.trace
function G:trace(unit,from,to)
 local started=os.clock();self.Metrics.Traces+=1
 local clear,hit=trace(self,unit,from,to)
 self.Metrics.TotalMs+=(os.clock()-started)*1000
 return clear,hit
end
function G:lane(unit,deck,lateral,a,b)
 local key=tostring(unit:GetAttribute("RTS_TeamId"))..":"..self:radius(unit)..":"..math.round(lateral*10)
 local cache=self.Lanes[deck];if not cache then cache={};self.Lanes[deck]=cache end
 local item=cache[key]
 if item and os.clock()-item.At<.2 then return item.Clear end
 local clear=self:trace(unit,a,b);cache[key]={At=os.clock(),Clear=clear};return clear
end
return G
