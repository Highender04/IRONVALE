local T=require(script.Parent.RTSTerritory)
local V={};V.__index=V
function V.new(o)
 local self=setmetatable({O=o},V)
 task.spawn(function()while o.Gui.Parent do
  task.wait(1);local map=o.Map();local team=o.Player:GetAttribute("RTS_TeamId")
  if map~=self.Map or team~=self.Team then self.Map=map;self.Team=team;self:build()end
  if self.Folder then for _,p in ipairs(self.Folder:GetChildren())do if p:IsA("BasePart")then p.Transparency=o.Playing()and .7 or 1 end end end
 end;if self.Folder then self.Folder:Destroy()end end)
 return self
end
function V:build()
 if self.Folder then self.Folder:Destroy()end
 local a,b=T.boundary(self.Map);if not a then return end
 local f=Instance.new("Folder");f.Name="RTSHomeVisionBoundary";f.Parent=workspace;self.Folder=f
 local length=(b-a).Magnitude;local n=math.ceil(length/14)
 for i=1,n do
  local p=Instance.new("Part");p.Name="HomeVisionFrontier";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Material=Enum.Material.SmoothPlastic;p.Color=Color3.fromRGB(144,186,179);p.Transparency=.7;p.Size=Vector3.new(.24,.08,length/n*.45)
  local at=a:Lerp(b,(i-.5)/n)+Vector3.new(0,.22,0);p.CFrame=CFrame.lookAt(at,b+Vector3.new(0,.22,0));p.Parent=f
 end
end
function V.decorate(terrain,map,team,toMap)
 local bounds=T.layout(map);if not bounds then return end
 local g=bounds.Ground
 for x=0,11 do for z=0,11 do
  local p=g.CFrame:PointToWorldSpace(Vector3.new((x+.5)/12*g.Size.X-g.Size.X/2,g.Size.Y/2,(z+.5)/12*g.Size.Z-g.Size.Z/2))
  if T.contains(map,team,p)then local mx,my=toMap(p);local f=Instance.new("Frame");f.Name="AlwaysVisibleHome";f.BackgroundColor3=Color3.fromRGB(127,183,180);f.BackgroundTransparency=.83;f.BorderSizePixel=0;f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(mx,my);f.Size=UDim2.fromScale(1/12,1/12);f.ZIndex=301;f.Parent=terrain end
 end end
 local a,b=T.boundary(map);if a then
  local ax,ay=toMap(a);local bx,by=toMap(b)
  local function update()
   local size=terrain.AbsoluteSize;local dx,dy=(bx-ax)*size.X,(by-ay)*size.Y
   local line=terrain:FindFirstChild("HomeFrontier")
   if not line then line=Instance.new("Frame");line.Name="HomeFrontier";line.BorderSizePixel=0;line.AnchorPoint=Vector2.new(.5,.5);line.BackgroundColor3=Color3.fromRGB(178,211,201);line.ZIndex=304;line.Parent=terrain end
   line.Position=UDim2.fromScale((ax+bx)/2,(ay+by)/2);line.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),1);line.Rotation=math.deg(math.atan2(dy,dx))
  end
  update();terrain:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
 end
 local label=Instance.new("TextLabel");label.Name="HomeVisionLegend";label.Text="HOME HALF · ALWAYS VISIBLE";label.Size=UDim2.new(1,0,0,16);label.Position=UDim2.new(0,0,1,-16);label.BackgroundColor3=Color3.fromRGB(19,23,24);label.BackgroundTransparency=.2;label.TextColor3=Color3.fromRGB(203,218,201);label.Font=Enum.Font.BuilderSansBold;label.TextSize=8;label.BorderSizePixel=0;label.ZIndex=305;label.Parent=terrain
end
return V
