-- Pass 189 route fix. RTSServer's water test (pointInsideWater) checks only the flat XZ footprint of every
-- authored water/lava part, so a route over a sunken pool is rejected even on a cliff above it. Roblox pathfinding
-- did not know about those footprints (pools sit below the walk surface), kept proposing such routes and orders
-- failed with "Route blocked". This builds one tall, invisible PathfindingModifier("Water") volume per liquid part so
-- the navmesh avoids exactly what the movement code forbids. Volumes live outside the map: no gameplay raycasts hit them.
local RunService=game:GetService("RunService")
local folder=Instance.new("Folder");folder.Name="LiquidAvoid189";folder.Parent=workspace
local current
local function build(map)
 folder:ClearAllChildren()
 if not map or not map.Parent then return end
 local n=0
 for i,p in ipairs(map:GetDescendants())do
  if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then
   local v=Instance.new("Part");v.Name="LiquidAvoid";v.Anchored=true;v.CanCollide=false;v.CanQuery=true;v.CanTouch=false
   v.Transparency=1;v.CastShadow=false;v.Locked=true
   v.Size=Vector3.new(p.Size.X+1.5,80,p.Size.Z+1.5);v.CFrame=CFrame.new(p.Position.X,p.Position.Y+30,p.Position.Z)*p.CFrame.Rotation
   local m=Instance.new("PathfindingModifier");m.Label="Water";m.Parent=v
   v.Parent=folder;n+=1
  end
  if i%500==0 then task.wait()end
 end
 folder:SetAttribute("Volumes",n)
end
while true do
 local map=workspace:FindFirstChild("RTSMap")
 local key=map and(map:GetAttribute("RTS_MapName")or"?")..tostring(map)
 if key~=current then current=key;task.wait(1);build(workspace:FindFirstChild("RTSMap"))end
 task.wait(1)
end
