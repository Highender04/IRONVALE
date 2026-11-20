-- Prepares an imported stud-voxel .glb model for RTSArtistLibrary98 (edit-time tool, not used at runtime).
local M={}
function M.clean(m,glows,label)
 for _,d in ipairs(m:GetDescendants())do
  if d:IsA("PackageLink")or d:IsA("AnimationController")or d:IsA("JointInstance")or(d:IsA("Folder")and d.Name=="InitialPoses")then d:Destroy()end
 end
 local rp=m:FindFirstChild("RootPart");if rp then rp:Destroy()end
 local pl=m:FindFirstChildOfClass("PackageLink");if pl then pl:Destroy()end
 for _,p in ipairs(m:GetDescendants())do if p:IsA("BasePart")then
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  local g=p.Name:match("_(glow%d)$")
  if g=="glow3"then p.Name="TeamCloth";p.Material=Enum.Material.SmoothPlastic;p.CastShadow=true;if p:IsA("MeshPart")then p.TextureID=""end;g=nil end
  if g then p.Material=Enum.Material.Neon;p.CastShadow=false;if glows and glows[g]then p.Color=glows[g]end;if p:IsA("MeshPart")then p.TextureID=""end end
 end end
 local r=m:FindFirstChild("root")
 if r then
  local _,ry=r.CFrame:ToOrientation()
  local piv=CFrame.new(r.Position);local rot=CFrame.Angles(0,-ry,0)
  for _,p in ipairs(m:GetDescendants())do if p:IsA("BasePart")then p.CFrame=piv*rot*piv:Inverse()*p.CFrame end end
 end
 m.WorldPivot=CFrame.new((m:GetBoundingBox()).Position)
 m:SetAttribute("StudVoxelSource","LihFolk stud voxel pipeline")
 if label then m:SetAttribute("StudVoxelLabel",label)end
 local _,s=m:GetBoundingBox()
 return s
end
return M
