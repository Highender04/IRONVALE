-- Island/harbor support keeps inherited liquid navigation volumes below new dry decks.
-- Only maps containing these new assets are watched. Existing water visuals stay intact.
local P={};local watched=setmetatable({},{__mode="k"})
local function pirate(part,map)
 local root=part
 while root and root~=map do if root:GetAttribute("RTS_PirateAsset75")then return true end;root=root.Parent end
 return false
end
local function refresh(map)
 if not map or not map.Parent or game.RunService:IsRunning()then return end
 local floors={};local navigation={}
 for _,p in map:GetDescendants()do if p:IsA("BasePart")then
  if p:GetAttribute("RTS_WalkSurface")==true and pirate(p,map)then floors[#floors+1]=p end
  if(p.Name=="LiquidNavigation"or p.Name=="WaterNavigation")and p.Parent:IsA("BasePart")and p.Parent:GetAttribute("RTS_MapObjectType")=="Water"then navigation[#navigation+1]=p end
 end end
 if #floors==0 then
  for _,nav in navigation do
   local h=nav:GetAttribute("RTS_PirateNavHeight75");local offset=nav:GetAttribute("RTS_PirateNavOffset75")
   if h and offset then
    local water=nav.Parent;local y=water.Position.Y+water.Size.Y/2+offset
    nav.Size=Vector3.new(nav.Size.X,h,nav.Size.Z);nav.CFrame=CFrame.new(nav.Position.X,y,nav.Position.Z)*nav.CFrame.Rotation
    nav:SetAttribute("RTS_PirateNavHeight75",nil);nav:SetAttribute("RTS_PirateNavOffset75",nil)
   end
  end
  return
 end
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=floors;ray.RespectCanCollide=true
 for i,nav in navigation do
  if not nav.Parent or not nav.Parent:IsA("BasePart")then continue end
  local water=nav.Parent;local surface=water.Position.Y+water.Size.Y/2
  local h=nav:GetAttribute("RTS_PirateNavHeight75")or nav.Size.Y
  local offset=nav:GetAttribute("RTS_PirateNavOffset75")or(nav.Position.Y-surface)
  local bottom=surface+offset-h/2;local top=bottom+h;local cut
  local hit=workspace:Raycast(Vector3.new(nav.Position.X,surface+100,nav.Position.Z),Vector3.new(0,-100,0),ray)
  if hit and hit.Normal.Y>.65 and hit.Position.Y>surface+.1 and hit.Position.Y<top+.2 then cut=math.max(bottom+.05,hit.Position.Y-.12)end
  if cut then
   nav:SetAttribute("RTS_PirateNavHeight75",h);nav:SetAttribute("RTS_PirateNavOffset75",offset)
   nav.Size=Vector3.new(nav.Size.X,cut-bottom,nav.Size.Z);nav.CFrame=CFrame.new(nav.Position.X,(bottom+cut)/2,nav.Position.Z)*nav.CFrame.Rotation
  elseif nav:GetAttribute("RTS_PirateNavHeight75")then
   nav.Size=Vector3.new(nav.Size.X,h,nav.Size.Z);nav.CFrame=CFrame.new(nav.Position.X,bottom+h/2,nav.Position.Z)*nav.CFrame.Rotation
   nav:SetAttribute("RTS_PirateNavHeight75",nil);nav:SetAttribute("RTS_PirateNavOffset75",nil)
  end
  if i%300==0 then task.wait()end
 end
 local surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface);surface.invalidate(map)
end
function P.refresh(map)
 local record=watched[map];if record and record.Busy then record.Again=true;return end
 if record then record.Busy=true end
 local ok,err=pcall(refresh,map)
 if record then record.Busy=false;if record.Again then record.Again=false;task.defer(P.refresh,map)end end
 if not ok then warn("[IRONVALE COASTAL] Navigation refresh: "..tostring(err))end
end
function P.watch(map)
 if watched[map]then return end
 local record={Connections={},Parts=setmetatable({},{__mode="k"}),Queued=false};watched[map]=record
 local function queue()
  if record.Queued then return end;record.Queued=true
  task.delay(.15,function()record.Queued=false;if map.Parent and not game.RunService:IsRunning()then P.refresh(map)end end)
 end
 local function bind(p)
  if p:IsA("BasePart")and p:GetAttribute("RTS_WalkSurface")==true and pirate(p,map)and not record.Parts[p]then
   record.Parts[p]=true
   record.Connections[#record.Connections+1]=p:GetPropertyChangedSignal("CFrame"):Connect(queue)
   record.Connections[#record.Connections+1]=p:GetPropertyChangedSignal("Size"):Connect(queue)
  end
 end
 for _,p in map:GetDescendants()do bind(p)end
 record.Connections[#record.Connections+1]=map.DescendantAdded:Connect(function(p)bind(p);if pirate(p,map)then queue()end end)
 record.Connections[#record.Connections+1]=map.DescendantRemoving:Connect(function(p)if record.Parts[p]or p:GetAttribute("RTS_PirateAsset75")then queue()end end)
 record.Connections[#record.Connections+1]=map.AncestryChanged:Connect(function()
  if not map.Parent then for _,c in record.Connections do c:Disconnect()end;watched[map]=nil end
 end)
end
function P.placed(map)P.watch(map);P.refresh(map)end
return P
