-- Imported Ironbolt Tower geometry with a grounded body and a yaw-only visual turret.
local Tower={}
local art=script.Parent:WaitForChild("IronboltTowerMesh185")
local V,C=Vector3.new,CFrame.new

function Tower.build(model,ground,teamColor)
 local root=model.PrimaryPart
 root.Transparency=1
 local shape=art:Clone()
 shape:PivotTo(ground)
 shape.Parent=model

 local pivot=Instance.new("Attachment")
 pivot.Name="RTS_IronboltPivot185"
 pivot.Position=root.CFrame:PointToObjectSpace(ground:PointToWorldSpace(V(0,art:GetAttribute("PivotHeight"),0)))
 pivot.Parent=root
 local rail=Instance.new("Attachment")
 rail.Name="RTS_IronboltRail185"
 rail.Position=root.CFrame:PointToObjectSpace(ground:PointToWorldSpace(V(0,art:GetAttribute("RailHeight"),0)))
 rail.Parent=root

 -- stud-voxel art (pass 189): tint every team-cloth piece; legacy rim kept for old art
 local rim=shape:FindFirstChild("Cylinder.005")
 if rim then rim.Color=teamColor:Lerp(Color3.fromRGB(98,110,118),.32)end
 for _,p in shape:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("IronboltTeam189")then p.Color=teamColor end end
end

function Tower.muzzle(model,targetPosition)
 local root=model.PrimaryPart
 local rail=root and root:FindFirstChild("RTS_IronboltRail185")
 if not rail then return root and root.Position end
 local at=rail.WorldPosition
 local dir=targetPosition and (targetPosition-at)*V(1,0,1) or root.CFrame.LookVector*V(1,0,1)
 if dir.Magnitude<.1 then return at end
 return at+dir.Unit*math.min(art:GetAttribute("RailMuzzle"),dir.Magnitude*.68)
end

function Tower.aim(model,direction)
 local root=model.PrimaryPart
 local pivot=root and root:FindFirstChild("RTS_IronboltPivot185")
 local mechanism=model:FindFirstChild("IronboltMechanism185",true)
 if pivot and mechanism and direction.Magnitude>.01 then
  local at=pivot.WorldPosition
  mechanism:PivotTo(CFrame.lookAt(at,at+direction))
 end
end

function Tower.reload(model,readyAt)
 local mechanism=model:FindFirstChild("IronboltMechanism185",true)
 local bolt=mechanism and mechanism:FindFirstChild("Loaded ironbolt")
 if not bolt then return end
 local delay=math.max(0,readyAt-workspace:GetServerTimeNow()-.28)
 bolt.LocalTransparencyModifier=delay>0 and 1 or 0
 -- pass 189: the turret kicks back when it fires, then rolls forward again
 if delay>0 and mechanism:GetAttribute("RTS_Recoil189")~=readyAt then
  mechanism:SetAttribute("RTS_Recoil189",readyAt)
  task.spawn(function()
   local applied=0;local t0=os.clock()
   while mechanism.Parent do
    local u=(os.clock()-t0)/.45;if u>=1 then break end
    local off=(u<.12 and u/.12 or (1-(u-.12)/.88)^2)*.55
    mechanism:PivotTo(mechanism:GetPivot()*CFrame.new(0,0,off-applied));applied=off
    game:GetService("RunService").Heartbeat:Wait()
   end
   if mechanism.Parent and applied~=0 then mechanism:PivotTo(mechanism:GetPivot()*CFrame.new(0,0,-applied))end
  end)
 end
 if delay>0 then task.delay(delay,function()
  if bolt.Parent and model:GetAttribute("RTS_IronboltReloadAt185")==readyAt then bolt.LocalTransparencyModifier=0 end
 end)end
end

return Tower