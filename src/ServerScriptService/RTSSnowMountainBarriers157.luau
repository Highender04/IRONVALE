-- Rebuild narrow solid cores from the authored peak pieces on each Snowy Valley
-- match clone. The open gap between pass summits and the plateaus stay usable.
local Barriers={}
local peaks={TwinPeaks72=true,AlpineNeedle72=true,MountainPass72=true,SerratedRidge72=true}
local V=Vector3.new

function Barriers.apply(map)
 if map:GetAttribute("RTS_MapName")~="Snowy Valley" then return nil end
 local static=map:FindFirstChild("Static")
 if not static then return nil end
 local existing=static:FindFirstChild("SnowMountainCores157")
 if existing then return existing end
 local root=Instance.new("Folder")
 root.Name="SnowMountainCores157"
 for _,mountain in static:GetChildren() do
  if mountain:GetAttribute("RTS_MapObjectType")~="Mountain" or not peaks[mountain:GetAttribute("RTS_EditorAsset57")] then continue end
  for _,piece in mountain:GetDescendants() do
   if not piece:IsA("BasePart") or not piece.CanCollide or piece:GetAttribute("RTS_BlocksGroundUnits")~=true
    or piece:GetAttribute("RTS_WalkSurface")==true then continue end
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