-- Water identity is gameplay metadata; a cosmetic colour does not change navigation.
local N={}
function N.classify(w)
 if w:GetAttribute("RTS_Lava63")==true then return "Lava"end
 local kind=w:GetAttribute("RTS_WaterClass73")
 local liquid=w:GetAttribute("RTS_LiquidType63")
 if kind=="Ocean" or liquid=="OceanWater" or w:GetAttribute("RTS_SurfaceStyle63")=="OceanWater" then return "Ocean" end
 if liquid=="ShallowEdge75" then
  -- The pale trim painted by the archipelago flood is part of the ocean.
  local parent=w.Parent
  while parent do
   if parent:GetAttribute("RTS_LiquidLayer64") then
    if parent:GetAttribute("RTS_FloodBiome73")=="Ocean" then return "Ocean" end
    break
   end
   parent=parent.Parent
  end
 end
 return "River" -- Existing river palettes and untagged legacy water.
end
function N.dockWater(kind,forPlacement)
 if kind=="Dock" or kind=="OceanDock" then return forPlacement and "DockLiquid" or "AnyWater" end
end
function N.matchesDockWater(class,required)
 return class~=nil and (required=="DockLiquid" or class==required or (required=="AnyWater" and class~="Lava"))
end
function N.removeLegacyHarborLabels(map)
 local sites=map:FindFirstChild("NavalSites")
 if not sites then return 0 end
 local removed=0
 for _,site in sites:GetChildren() do
  if site:IsA("BasePart") and site:GetAttribute("RTS_HarborSite161")==true then
   site:Destroy()
   removed+=1
  end
 end
 return removed
end
function N.radius(d)
 return math.sqrt((d and d.NavalBeam or 2.9)^2+(d and d.NavalLength or 5.2)^2)/2+.12
end
function N.permits(w,d,allowLava)
 local class=N.classify(w)
 if class=="Lava"and not allowLava then return false end
 local depth=w:GetAttribute("RTS_LiquidDepth64")
 return not depth or depth>=math.max(1.5,(d and d.NavalDraft or .55)+.25)
end
function N.shoreAccess(map,position,radius,class)
 if not map or map:GetAttribute("RTS_NavalEnabled")~=true or not class then return false end
 radius=radius or 18
 local Surface=require(script.Parent.RTSBuildSurface)
 local reach=radius*radius
 for _,water in Surface.liquidsNear(map,position,radius) do
  if not water.Parent or math.abs(position.Y-(water.Position.Y+water.Size.Y/2))>3 then continue end
  local p=water.CFrame:PointToObjectSpace(position)
  local dx=math.max(0,math.abs(p.X)-water.Size.X/2)
  local dz=math.max(0,math.abs(p.Z)-water.Size.Z/2)
  if dx*dx+dz*dz<=reach and N.matchesDockWater(N.classify(water),class) then return true end
 end
 return false
end

return N
