-- Edit-time cleanup for imported stud-voxel UNIT models (pass189). Keeps segment names for RTSStudRoster189.
local M={}
function M.clean(m)
 for _,d in ipairs(m:GetDescendants())do
  if d:IsA("PackageLink")or d:IsA("AnimationController")or d:IsA("JointInstance")or d:IsA("Bone")or(d:IsA("Folder")and d.Name=="InitialPoses")then d:Destroy()end
 end
 local rp=m:FindFirstChild("RootPart");if rp then rp:Destroy()end
 local torso=m:FindFirstChild("Torso",true);assert(torso,"unit model needs a Torso piece")
 local _,ry=torso.CFrame:ToOrientation()
 local piv=CFrame.new(torso.Position);local rot=CFrame.Angles(0,-ry,0)
 for _,p in ipairs(m:GetDescendants())do if p:IsA("BasePart")then
  p.CFrame=piv*rot*piv:Inverse()*p.CFrame
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  local bone=p.Name:match("^(.-)_glow3$")
  if bone then p.Name=bone.."_TeamCloth";p.Material=Enum.Material.SmoothPlastic;p.TextureID=""end
 end end
 for _,p in ipairs(m:GetDescendants())do if p:IsA("BasePart")and p.Parent~=m then p.Parent=m end end
 for _,c in ipairs(m:GetChildren())do if not c:IsA("BasePart")then c:Destroy()end end
 m.WorldPivot=CFrame.new(torso.Position)
 local r=torso.CFrame:PointToObjectSpace(m.RUpperArm.Position)
 return r.X>0
end
return M
