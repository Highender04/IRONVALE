-- Local editor overlays. Never changes authored collision, visibility or gameplay rules.
local M={};M.__index=M
local V=Vector3.new
function M.new()
 return setmetatable({Parts={},Marks={},LastScan=0,Mode="Off"},M)
end
function M:clear()
 if self.Root then self.Root:Destroy();self.Root=nil end;self.Marks={}
end
function M:bind(map)
 if self.Map==map then return end
 self:clear();if self.Add then self.Add:Disconnect();self.Remove:Disconnect()end;self.Map=map;self.LastScan=0
 if map then self.Add=map.DescendantAdded:Connect(function()self.LastScan=0 end);self.Remove=map.DescendantRemoving:Connect(function()self.LastScan=0 end)end
end
function M:boxes(map,boxes)
 self:clear();if not map or not map.Parent then return end
 local root=Instance.new("Folder");root.Name="IronvaleLocalPlan67";root.Archivable=false;root.Parent=game.CoreGui;self.Root=root
 local interval=math.max(1,math.ceil(#boxes/128))
 for i=1,#boxes,interval do
  local b=boxes[i];local mark=Instance.new("BoxHandleAdornment");mark.Name="Plan";mark.Adornee=map.Ground;mark.Size=V(math.max(.1,b.Size.X),.22,math.max(.1,b.Size.Z))
  mark.CFrame=map.Ground.CFrame:ToObjectSpace(b.Pose);mark.AlwaysOnTop=true;mark.ZIndex=4;mark.Transparency=.62;mark.Color3=b.Valid==false and Color3.fromRGB(220,91,75)or Color3.fromRGB(145,197,158);mark.Parent=root
 end
end
function M:update(map,point,mode)
 if not map or not point or mode=="Off"or game.RunService:IsRunning()then self:clear();return end
 self:bind(map)
 if self.Mode~=mode then self.Mode=mode;self.LastScan=0 end
 if os.clock()-self.LastScan>1 then self.LastScan=os.clock();self.Parts={}
  for _,p in map:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.99 then
   local liquid=p:GetAttribute("RTS_MapObjectType")=="Water";local build=p:GetAttribute("RTS_BuildableSurface")==true or p==map.Ground
   local walk=p:GetAttribute("RTS_WalkSurface")==true or p:GetAttribute("RTS_BridgeWalkable")==true
   if liquid or build or walk or(mode=="Collision"and p.CanCollide)then self.Parts[#self.Parts+1]={Part=p,Liquid=liquid,Build=build,Walk=walk}end
  end end
 end
 local boxes={}
 for _,r in self.Parts do
  local p=r.Part;if not p.Parent then continue end
  if (V(p.Position.X,0,p.Position.Z)-V(point.X,0,point.Z)).Magnitude>96+math.max(p.Size.X,p.Size.Z)/2 then continue end
  local size=V(p.Size.X,.08,p.Size.Z);local cf=p.CFrame*CFrame.new(0,p.Size.Y/2+.06,0)
  if size.X>64 or size.Z>64 then
   local q=p.CFrame:PointToObjectSpace(point)
   q=V(math.clamp(math.round(q.X/8)*8,-math.max(0,p.Size.X/2-16),math.max(0,p.Size.X/2-16)),p.Size.Y/2+.06,math.clamp(math.round(q.Z/8)*8,-math.max(0,p.Size.Z/2-16),math.max(0,p.Size.Z/2-16)))
   cf=p.CFrame*CFrame.new(q);size=V(math.min(32,p.Size.X),.08,math.min(32,p.Size.Z))
  end
  boxes[#boxes+1]={Pose=cf,Size=size,Color=r.Liquid and Color3.fromRGB(79,163,210)or r.Build and Color3.fromRGB(99,188,119)or r.Walk and Color3.fromRGB(221,184,91)or Color3.fromRGB(210,97,76)}
  if #boxes>=192 then break end
 end
 if not self.Root then local f=Instance.new("Folder");f.Name="IronvaleLocalSurfaces67";f.Archivable=false;f.Parent=game.CoreGui;self.Root=f end
 for i,b in boxes do
  local mark=self.Marks[i];if not mark then mark=Instance.new("BoxHandleAdornment");mark.Name="Surface";mark.AlwaysOnTop=false;mark.ZIndex=1;mark.Transparency=.55;mark.Parent=self.Root;self.Marks[i]=mark end
  mark.Adornee=map.Ground;mark.Size=b.Size;mark.CFrame=map.Ground.CFrame:ToObjectSpace(b.Pose);mark.Color3=b.Color;mark.Visible=true
 end
 for i=#boxes+1,#self.Marks do self.Marks[i].Visible=false end
end
function M:Destroy()self:clear();if self.Add then self.Add:Disconnect();self.Remove:Disconnect()end;self.Map=nil;self.Parts={}end
return M
