-- Local Studio scenery for the active canvas. Camera children are excluded
-- from map selection, placement rays, Workshop saves and recovery copies.
local RTS=game.ReplicatedStorage.RTS
local Landscape=require(RTS.RTSConnectedLandscape154)
local Preview={}
Preview.__index=Preview

function Preview.new()
 return setmetatable({},Preview)
end

function Preview:clear()
 if self.Root then self.Root:Destroy();self.Root=nil end
 self.Map=nil
 self.Frame=nil
 self.Size=nil
 self.Theme=nil
 if self.Change then self.Change:Disconnect();self.Change=nil end
 if self.Remove then self.Remove:Disconnect();self.Remove=nil end
 self.Dirty=false
end

function Preview:update(map,camera)
 local ground=map and map:FindFirstChild("Ground")
 local theme=map and table.concat({map:GetAttribute("RTS_HorizonLandscape154") or "",map:GetAttribute("RTS_LandscapeProfile158") or "",map:GetAttribute("RTS_Biome") or ""},":")
 local snowy=map and map:GetAttribute("RTS_MapName")=="Snowy Valley"
 if not camera or not ground or not ground:IsA("BasePart")
  or (camera.CFrame.Position-ground.Position).Magnitude>1550 then
  self:clear()
  return
 end
 if self.Map==map and self.Frame==ground.CFrame and self.Size==ground.Size
  and self.Theme==theme and not self.Dirty and self.Root and self.Root.Parent==camera then return end
 self:clear()
 local frame=ground.CFrame*CFrame.new(0,ground.Size.Y/2,0)
 local data=Landscape.configure(map,frame,snowy and "Glacier" or nil)
 if not data then return end
 local container=Instance.new("Folder")
 container.Name="IronvaleWorkshopLandscape157"
 container.Archivable=false
 Landscape.build(container,{Landscape=data,Width=ground.Size.X,Depth=ground.Size.Z,PreviewExtent=3200},
  RTS:FindFirstChild("RTSEnvironmentArt135"))
 container.Parent=camera
 self.Root=container
 self.Map=map
 self.Frame=ground.CFrame
 self.Size=ground.Size
 self.Theme=theme
 local function changed(p)
  if p:IsA("BasePart") and p:GetAttribute("RTS_MapObjectType")=="Water" then self.Dirty=true end
 end
 self.Change=map.DescendantAdded:Connect(changed)
 self.Remove=map.DescendantRemoving:Connect(changed)
end

function Preview:Destroy()
 self:clear()
end

return Preview 