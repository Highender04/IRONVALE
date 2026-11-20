-- Cosmetic fish only. Shared server time makes the shoal swim consistently for every observer.
local Fish={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function part(m,name,size,cf,color,shape)
 local p=Instance.new(shape=='Tail'and'WedgePart'or'Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 if shape=='Body'then p.Shape=Enum.PartType.Ball end
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=m;return p
end
function Fish.make(parent)
 local shoal=Instance.new('Model');shoal.Name='FishingShoal107';local fish={}
 for i=1,4 do
  local m=Instance.new('Model');m.Name='SwimmingFish'..i
  local color=i%2==0 and Color3.fromRGB(167,184,161)or Color3.fromRGB(190,166,107)
  m.PrimaryPart=part(m,'FishBody',V(.45,.28,1.25),C(),color,'Body')
  part(m,'FishTail',V(.52,.12,.45),C(0,0,.7)*A(0,math.pi,0),color:Lerp(Color3.fromRGB(73,104,112),.45),'Tail')
  part(m,'DorsalFin',V(.08,.28,.45),C(0,.18,.08),Color3.fromRGB(78,104,108),'Tail')
  for _,s in {-1,1}do part(m,'Eye',V(.055,.065,.065),C(s*.205,.05,-.36),Color3.fromRGB(28,39,41),'Body')end
  m.Parent=shoal;fish[#fish+1]=m
 end
 shoal.Parent=parent;return {Model=shoal,Fish=fish}
end
function Fish.pose(record,cf,size,time,seed)
 for i,m in record.Fish do
  local t=time*.48+(seed or 0)+i*1.8
  local x=math.cos(t)*(size.X*.28);local z=math.sin(t)*(size.Z*.26)
  local at=cf:PointToWorldSpace(V(x,.14+math.sin(t*2+i)*.035,z))
  local tangent=cf:VectorToWorldSpace(V(-math.sin(t)*size.X,0,math.cos(t)*size.Z))
  m:PivotTo(CFrame.lookAt(at,at+tangent)*A(0,math.sin(time*2.4+i)*.065,0))
 end
end
function Fish.bind(map)
 local state={Records={},Map=map}
 local folder=Instance.new('Folder');folder.Name='RTSFishingVisuals107';folder.Parent=workspace;state.Folder=folder
 local function add(p)
  if p:IsA('BasePart')and p:GetAttribute('RTS_FishingSpot')and not state.Records[p]then
   local r=Fish.make(folder);r.Seed=p.Position.X*.013+p.Position.Z*.017;state.Records[p]=r
  end
 end
 for _,p in map:GetDescendants()do add(p)end
 state.Connection=map.DescendantAdded:Connect(add)
 function state:render()
  local time=workspace:GetServerTimeNow()
  for spot,r in self.Records do if spot:IsDescendantOf(map)then
   Fish.pose(r,spot.CFrame,spot.Size,time,r.Seed)
  else r.Model:Destroy();self.Records[spot]=nil end end
 end
 function state:destroy()self.Connection:Disconnect();self.Folder:Destroy();table.clear(self.Records)end
 state:render();return state
end
return Fish
