-- Edit-time (pass 190): turns raw stud-unit imports (same humanoid rig as the human roster) into model-skin
-- library pieces in ReplicatedStorage.RTS.StudSkins190. Calibrated through a fresh import of the human
-- Swordsman (import pivot = rig origin) onto the already-calibrated StudVoxel_Swordsman.
local M={}
function M.build(rawFolder,refName,names)
 local RS=game.ReplicatedStorage.RTS
 local L=game.ServerStorage.RTSStudUnits189.StudVoxel_Swordsman
 local smooth=RS.RTSSmoothPaint190.Value
 local ua=RS.RTSUnitArt:Clone();ua.Name="UA_C";ua.Parent=RS
 local sr=RS.RTSStudRoster189:Clone();sr.Name="SR_C";sr.Parent=RS
 local UA,SR=require(ua),require(sr)
 local m=Instance.new("Model");m.Parent=workspace
 local p0=Instance.new("Part");p0.Anchored=true;p0.Size=Vector3.new(1,1,1);p0.CFrame=CFrame.new(0,5000,0);p0.Parent=m;m.PrimaryPart=p0
 UA.rebuild(m,"Swordsman",1)
 local map=SR.rigMap(m)
 local libT=L.Torso
 local libTorsoWorld=map.Torso.CFrame*libT:GetAttribute("RTS_StudOffset189")
 local ref=rawFolder[refName]
 local refRaw=ref:FindFirstChild("Torso",true)
 local refT=ref:GetPivot():ToObjectSpace(refRaw.CFrame)
 local k=libT.Size.X/refRaw.Size.X
 local out=RS:FindFirstChild("StudSkins190")or Instance.new("Folder");out.Name="StudSkins190";out.Parent=RS
 local rep={}
 for _,name in ipairs(names)do
  local raw=rawFolder[name];local pv=raw:GetPivot()
  local old=out:FindFirstChild("StudVoxel_"..name);if old then old:Destroy()end
  local model=Instance.new("Model");model.Name="StudVoxel_"..name
  local n=0
  for _,p in ipairs(raw:GetDescendants())do if p:IsA("MeshPart")then
   local rel=refT:Inverse()*pv:ToObjectSpace(p.CFrame)
   local world=libTorsoWorld*CFrame.new(rel.Position*k)*rel.Rotation
   local c=p:Clone();for _,ch in ipairs(c:GetChildren())do ch:Destroy()end
   c.Size=p.Size*k;c.CFrame=world
   local base=p.Name:match("^(.-)_glow3$")
   if base then c.Name=base.."_TeamCloth";c.Material=Enum.Material.SmoothPlastic;c.TextureID=""
   else c.TextureID=smooth;c.Material=libT.Material end
   c.Anchored=true;c.CanCollide=false;c.CanQuery=false;c.CanTouch=false
   local key=c.Name:match("^([^_]+)");local anchor=map[key]
   if anchor then c:SetAttribute("RTS_StudKey189",key);c:SetAttribute("RTS_StudOffset189",anchor.CFrame:ToObjectSpace(world));n+=1 end
   c.Parent=model
  end end
  model.WorldPivot=CFrame.new((model:GetBoundingBox()).Position)
  model.Parent=out
  rep[#rep+1]=name.." "..n.."/"..#model:GetChildren()
 end
 m:Destroy();ua:Destroy();sr:Destroy()
 return table.concat(rep,"\n")
end
return M
