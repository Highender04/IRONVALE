-- Mountains are natural barriers: on every match clone, each blocking rock piece of a Mountain gets a tall
-- invisible solid core that pathfinding never crosses (label SnowMountain157, cost math.huge in RTSServer).
-- Started on Snowy Valley (pass 157); now every map. Walkable plateau tops (RTS_WalkSurface) stay walkable, and
-- each core sits inside its own piece, so the open gaps between separate peaks (passes) stay usable.
local Barriers={}
local V=Vector3.new
Barriers.MinFootprint=3 -- studs; smaller rocks are scenery, not walls

function Barriers.apply(map)
 local static=map:FindFirstChild("Static")or map
 local existing=static:FindFirstChild("SnowMountainCores157")
 if existing then return existing end
 local root=Instance.new("Folder")
 root.Name="SnowMountainCores157"
 for _,mountain in static:GetChildren() do
  if mountain:GetAttribute("RTS_MapObjectType")~="Mountain" then continue end
  for _,piece in mountain:GetDescendants() do
   -- visual-only rock (CanCollide off) counts too: it is still meant to block
   if not piece:IsA("BasePart") or piece:GetAttribute("RTS_BlocksGroundUnits")~=true
    or piece:GetAttribute("RTS_WalkSurface")==true or math.min(piece.Size.X,piece.Size.Z)<Barriers.MinFootprint then continue end
   -- Keep the core within each rock piece. Using the whole mountain's bounding
   -- box would seal off the open passage between separate peaks.
   local fraction=piece.Size.Y<6 and .48 or .68
   local base=piece.Position.Y-piece.Size.Y/2-.35
   local top=piece.Position.Y+piece.Size.Y/2+6
   local core=Instance.new("Part")
   core.Name="Mountain core · "..piece.Name
   core.Size=V(piece.Size.X*fraction,top-base,piece.Size.Z*fraction)
   core.CFrame=CFrame.new(piece.Position.X,(top+base)/2,piece.Position.Z)*piece.CFrame.Rotation
   core.Transparency=1
   core.CastShadow=false
   core.Anchored=true
   core.CanCollide=true
   core.CanQuery=true
   core.CanTouch=false
   core:SetAttribute("RTS_BlocksGroundUnits",true)
   core:SetAttribute("RTS_NoBuild",true)
   core:SetAttribute("RTS_MountainCore157",true)
   local modifier=Instance.new("PathfindingModifier")
   modifier.Label="SnowMountain157"
   modifier.PassThrough=false
   modifier.Parent=core
   core.Parent=root
  end
 end
 root.Parent=static
 return root
end

return Barriers 