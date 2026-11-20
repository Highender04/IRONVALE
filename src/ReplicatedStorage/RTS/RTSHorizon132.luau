-- Client-only sea and narrow coastal skirts. Never participate in gameplay queries.
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Environment=require(script.Parent:WaitForChild("RTSEnvironment134"))
local Scenic=require(script.Parent:WaitForChild("RTSScenicWorld135"))
local Landscape=require(script.Parent:WaitForChild("RTSConnectedLandscape154"))
local B={};B.__index=B
local TILE=2048
function B.subtract(a,h)
 local x0,x1,z0,z1=math.max(a[1],h[1]),math.min(a[2],h[2]),math.max(a[3],h[3]),math.min(a[4],h[4])
 if x0>=x1 or z0>=z1 then return{a}end
 local r={}
 if a[1]<x0 then r[#r+1]={a[1],x0,a[3],a[4]}end
 if x1<a[2]then r[#r+1]={x1,a[2],a[3],a[4]}end
 if a[3]<z0 then r[#r+1]={x0,x1,a[3],z0}end
 if z1<a[4]then r[#r+1]={x0,x1,z1,a[4]}end
 return r
end
local function bounds(frame,p)
 local cf=frame:ToObjectSpace(p.CFrame);local s=p.Size*.5
 local x=math.abs(cf.RightVector.X)*s.X+math.abs(cf.UpVector.X)*s.Y+math.abs(cf.LookVector.X)*s.Z
 local z=math.abs(cf.RightVector.Z)*s.X+math.abs(cf.UpVector.Z)*s.Y+math.abs(cf.LookVector.Z)*s.Z
 local y=math.abs(cf.RightVector.Y)*s.X+math.abs(cf.UpVector.Y)*s.Y+math.abs(cf.LookVector.Y)*s.Z
 return{cf.X-x,cf.X+x,cf.Z-z,cf.Z+z},cf.Y+y
end
local function ordinaryWater(p)
 local kind=tostring(p:GetAttribute("RTS_LiquidType63")or""):lower()
 return p:GetAttribute("RTS_MapObjectType")=="Water"and not p:GetAttribute("RTS_Lava63")and not(kind:find("lava")or kind:find("acid")or kind:find("poison"))and p.Color.B>p.Color.R*.9
end
function B:spec(root)
 local g=root and root:FindFirstChild("Ground");if not g or not g:IsA("BasePart")then return end
 local frame=g.CFrame*CFrame.new(0,g.Size.Y/2,0)
 local halfX,halfZ=g.Size.X/2,g.Size.Z/2
 local profile=Environment.Profiles[Environment.profileKey(root)]
 local spec={Ground=g,Frame=frame,Height=-7.5,Color=Environment.waterColor(profile.Sea),WaterEdges={},Width=g.Size.X,Depth=g.Size.Z,Texture="rbxassetid://5722422984",TileU=32,TileV=32,TextureTransparency=.99}
 local snowy=root:GetAttribute("RTS_MapName")=="Snowy Valley"
 if root:GetAttribute("RTS_RuntimeBattlefield")==true or root:GetAttribute("RTS_HorizonLandscape154") or snowy then
  spec.Landscape=Landscape.configure(root,frame,snowy and "Glacier" or nil)
  return spec.Landscape and spec or nil
 end
 local groups={};local index=0
 -- Inland lakes never select the ocean height/texture. Streaming updates are debounced.
 for _,p in root:GetDescendants()do
  index+=1;if index%400==0 then task.wait()end
  if p:IsA("BasePart")and ordinaryWater(p)then
   local rect,top=bounds(frame,p)
   local overlaps=rect[1]<=halfX+.05 and rect[2]>=-halfX-.05 and rect[3]<=halfZ+.05 and rect[4]>=-halfZ-.05
   local edge=rect[1]<=-halfX+.05 or rect[2]>=halfX-.05 or rect[3]<=-halfZ+.05 or rect[4]>=halfZ-.05
   if overlaps and edge then
    spec.WaterEdges[#spec.WaterEdges+1]=rect
    local key=math.floor(top*10+.5);local group=groups[key]
    if not group then group={Weight=0,Part=p,Top=top};groups[key]=group end
    group.Weight+=math.max(.1,math.min(rect[2],halfX)-math.max(rect[1],-halfX))*math.max(.1,math.min(rect[4],halfZ)-math.max(rect[3],-halfZ))
   end
  end
 end
 local best for _,group in groups do if not best or group.Weight>best.Weight then best=group end end
 if best then
  local water=best.Part;spec.Color=water.Material==Enum.Material.Neon and water.Color or Environment.waterColor(water.Color);spec.Height=best.Top-.012;spec.BoundaryWater=true
  for _,t in water:GetChildren()do if t:IsA("Texture")and t.Face==Enum.NormalId.Top and t.Texture~=""then
   spec.AnimatedWater=t.Name=="QuietWater140";spec.Texture=t.Texture;spec.TileU=math.max(t.StudsPerTileU,.1);spec.TileV=math.max(t.StudsPerTileV,.1);spec.TextureTransparency=t.Transparency
   break
  end end
 end
 spec.ShoreColor=g.Color:Lerp(Color3.fromRGB(105,109,106),.48)
 spec.ShoreMaterial=Enum.Material.Rock
 if g.Material==Enum.Material.Snow or g.Material==Enum.Material.Glacier or g.Material==Enum.Material.Ice then
  spec.ShoreColor=g.Color:Lerp(Color3.fromRGB(116,145,160),.35);spec.ShoreMaterial=Enum.Material.Slate
 elseif g.Material==Enum.Material.Sand or g.Material==Enum.Material.Sandstone then
  spec.ShoreColor=g.Color;spec.ShoreMaterial=Enum.Material.Sandstone
 end
 return spec
end
local function cutInterval(intervals,h0,h1)
 local result={}
 for _,s in intervals do
  if h1<=s[1]or h0>=s[2]then result[#result+1]=s
  else if h0>s[1]then result[#result+1]={s[1],h0}end if h1<s[2]then result[#result+1]={h1,s[2]}end end
 end
 return result
end
function B.shoreSegments(spec)
 -- Only close land boundaries. Never draw a rock skirt across an authored water exit.
 if spec.Height>=-.12 then return{}end
 local result={};local x,z=spec.Width/2,spec.Depth/2
 local edges={
  {Axis=1,Value=-z,Min=-x,Max=x,Out=Vector3.new(0,0,-1)},
  {Axis=1,Value=z,Min=-x,Max=x,Out=Vector3.new(0,0,1)},
  {Axis=2,Value=-x,Min=-z,Max=z,Out=Vector3.new(-1,0,0)},
  {Axis=2,Value=x,Min=-z,Max=z,Out=Vector3.new(1,0,0)},
 }
 local step=math.max(40,math.max(spec.Width,spec.Depth)/12)
 for _,edge in edges do
  local intervals={{edge.Min,edge.Max}}
  for _,w in spec.WaterEdges do
   local crossing=edge.Axis==1 and w[3]<=edge.Value+.05 and w[4]>=edge.Value-.05 or edge.Axis==2 and w[1]<=edge.Value+.05 and w[2]>=edge.Value-.05
   if crossing then intervals=cutInterval(intervals,edge.Axis==1 and w[1]or w[3],edge.Axis==1 and w[2]or w[4])end
  end
  for _,s in intervals do
   local count=math.ceil((s[2]-s[1])/step)
   for i=1,count do
    local lo=s[1]+(i-1)*(s[2]-s[1])/count;local hi=s[1]+i*(s[2]-s[1])/count
    if hi-lo>.1 then
     local middle=(hi+lo)/2;local depth=1.8;local bottom=spec.Height-.25;local top=-.025;local height=top-bottom
     local pos=edge.Axis==1 and Vector3.new(middle,(top+bottom)/2,edge.Value)or Vector3.new(edge.Value,(top+bottom)/2,middle)
     pos+=edge.Out*depth/2
     local back=-edge.Out;local right=Vector3.yAxis:Cross(back)
     result[#result+1]={Size=Vector3.new(hi-lo,height,depth),CFrame=spec.Frame*CFrame.fromMatrix(pos,right,Vector3.yAxis,back)}
    end
   end
  end
 end
 return result
end
function B.new()
 local f=Instance.new("Folder");f.Name="IronvaleHorizon132";f.Parent=workspace
 local self=setmetatable({Folder=f,Parts={},Shores={},Next=0,Connections={},Serial=0,Dirty=true},B)
 self.Connection=Run.Heartbeat:Connect(function()self:update()end)
 return self
end
function B:watch(root,ground)
 for _,c in self.Connections do c:Disconnect()end table.clear(self.Connections)
 self.Root=root;self.Ground=ground;self.Spec=nil;self.Key=nil;self.Dirty=true;self.Serial+=1
 local function dirty()self.Dirty=true;self.RefreshAt=os.clock()+.5 end
 self.Connections[#self.Connections+1]=root:GetAttributeChangedSignal("RTS_Biome"):Connect(dirty)
 self.Connections[#self.Connections+1]=root:GetAttributeChangedSignal("RTS_HorizonLandscape154"):Connect(dirty)
 self.Connections[#self.Connections+1]=root:GetAttributeChangedSignal("RTS_LandscapeProfile158"):Connect(dirty)
 for _,k in {"CFrame","Size","Color","Material"}do self.Connections[#self.Connections+1]=ground:GetPropertyChangedSignal(k):Connect(dirty)end
 local function relevantPart(p)
  if p:IsA("BasePart") and (p:GetAttribute("RTS_MapObjectType")=="Water" or (root:GetAttribute("RTS_HorizonLandscape154") and p:GetAttribute("RTS_WalkSurface")==true)) then dirty() end
 end
 self.Connections[#self.Connections+1]=root.DescendantAdded:Connect(relevantPart)
 self.Connections[#self.Connections+1]=root.DescendantRemoving:Connect(relevantPart)
end
function B:request(root)
 if self.Pending then return end self.Pending=true;self.Dirty=false
 local serial=self.Serial
 task.spawn(function()
  local ok,spec=pcall(function()
   if self.StyledRoot~=root then
    local styled=Scenic.style(root)
    if self.Destroyed or serial~=self.Serial or root~=self.Root then Scenic.restore(styled);return end
    Scenic.restore(self.Styled);self.StyledRoot=root;self.Styled=styled
   end
   -- Read the visible water after its reversible finish, so the external sea
   -- and an uncustomized authored water exit use exactly the same colour.
   return self:spec(root)
  end)
  if not self.Destroyed and serial==self.Serial and root==self.Root then
   if ok and spec then self.Spec=spec;self.Key=nil;self:shore(spec)
   else self.Dirty=true;self.RefreshAt=os.clock()+2 end
  end
  self.Pending=false
 end)
end
function B:part(index,shore)
 local pool=shore and self.Shores or self.Parts
 local p=pool[index];if p then return p end
 p=Instance.new(shore and"WedgePart"or"Part");p.Name=shore and"CoastalRock"or"DistantSea"
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Material=shore and Enum.Material.SmoothPlastic or Enum.Material.Neon;p.Reflectance=0;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=self.Folder
 pool[index]=p;return p
end
function B:farSea(spec)
 -- Four mesh-scaled, untextured underlays extend beyond the finite detail pool.
 -- The centre hole preserves authored land/lakes even when sea level is high.
 self.FarSea=self.FarSea or{}
 local hole={-spec.Width/2,spec.Width/2,-spec.Depth/2,spec.Depth/2}
 for i,r in B.subtract({-100000,100000,-100000,100000},hole)do
  local p=self.FarSea[i]
  if not p then
   p=Instance.new("Part");p.Name="Far sea underlay140";p.Size=Vector3.one;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Material=Enum.Material.Neon;p:SetAttribute("RTS_DecorativeOnly140",true)
   local mesh=Instance.new("BlockMesh");mesh.Parent=p;p.Parent=self.Folder;self.FarSea[i]=p
  end
  p.Transparency=0;p.Color=spec.Color;p.Reflectance=0
  p.CFrame=spec.Frame*CFrame.new(0,spec.Height-.08,0)
  p:FindFirstChildOfClass("BlockMesh").Offset=Vector3.new((r[1]+r[2])/2,0,(r[3]+r[4])/2)
  p:FindFirstChildOfClass("BlockMesh").Scale=Vector3.new(r[2]-r[1],.02,r[4]-r[3])
 end
end
function B:shore(spec)
 if self.Scenery then self.Scenery:Destroy()end
 if spec.Landscape then
  self:hide()
  self.Scenery=Landscape.build(self.Folder,spec,script.Parent:FindFirstChild("RTSEnvironmentArt135"))
 else
  self:farSea(spec)
  self.Scenery=Scenic.build(self.Folder,spec,B.shoreSegments(spec))
 end
 -- pass 189: stud-voxel finish for the generated horizon
 local scenery=self.Scenery
 task.spawn(function()pcall(function()require(script.Parent.RTSStudHorizon189).apply(scenery)end)end)
end
function B:hide()
 for _,p in self.FarSea or{}do p.Transparency=1 end
 for _,p in self.Parts do p.Transparency=1 end for _,p in self.Shores do p.Transparency=1 end
end
function B:update()
 if os.clock()<self.Next then return end;self.Next=os.clock()+.25
 local player=Players.LocalPlayer;if not player then return end
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 local battle=phase=="Playing"or phase=="Results"
 local root=workspace:FindFirstChild(battle and"RTSMap"or"RTSLobby")
 local camera=workspace.CurrentCamera;if not camera then return end
 local ground=root and root:FindFirstChild("Ground")
 if not ground or not ground:IsA("BasePart")then
  self:hide();if self.Scenery then self.Scenery:Destroy();self.Scenery=nil end;Scenic.restore(self.Styled);self.Styled=nil;self.StyledRoot=nil;if self.Root then for _,c in self.Connections do c:Disconnect()end table.clear(self.Connections);self.Serial+=1;self.Root=nil;self.Spec=nil end;return
 end
 if root~=self.Root or ground~=self.Ground then self:hide();if self.Scenery then self.Scenery:Destroy();self.Scenery=nil end;self:watch(root,ground)end
 if self.Dirty and os.clock()>=(self.RefreshAt or 0)then self:request(root)end
 local spec=self.Spec;if not spec then return end
 local quality=player:GetAttribute("RTS_Quality")or"High";local reduced=player:GetAttribute("RTS_ReducedMotion")==true
 Scenic.step(self.Styled,camera,quality,reduced,os.clock())
 if spec.Landscape then return end
 if spec.AnimatedWater then for _,p in self.Parts do local t=p:FindFirstChildOfClass("Texture");if t and p.Transparency==0 then
  local q=spec.Frame:PointToObjectSpace(p.Position)
  local time=quality~="Low"and not reduced and os.clock()or 0
  t.OffsetStudsU=(q.X-p.Size.X/2+time*.18)%spec.TileU;t.OffsetStudsV=(q.Z-p.Size.Z/2+time*.07)%spec.TileV
 end end end
 local localCamera=spec.Frame:PointToObjectSpace(camera.CFrame.Position)
 local cx,cz=math.floor(localCamera.X/TILE+.5)*TILE,math.floor(localCamera.Z/TILE+.5)*TILE
 local key=cx..":"..cz;if self.Key==key then return end;self.Key=key
 local h={-ground.Size.X/2,ground.Size.X/2,-ground.Size.Z/2,ground.Size.Z/2}
 local used=0
 -- At least 4096 studs past the camera; no visible edge within the 560-stud camera limit.
 for ix=-2,2 do for iz=-2,2 do
  local x,z=cx+ix*TILE,cz+iz*TILE
  for _,rect in B.subtract({x-TILE/2,x+TILE/2,z-TILE/2,z+TILE/2},h)do
   local width,depth=rect[2]-rect[1],rect[4]-rect[3]
   if width<.02 or depth<.02 then continue end
   used+=1;local p=self:part(used);p.Transparency=0;p.Color=spec.Color
   -- A thick tile exposes a dark vertical rim on the distant horizon.
   -- A thin cosmetic surface keeps the same top height without that stripe.
   p.Size=Vector3.new(width,.05,depth)
   p.CFrame=spec.Frame*CFrame.new((rect[1]+rect[2])/2,spec.Height-.025,(rect[3]+rect[4])/2)
   local texture=p:FindFirstChildOfClass("Texture")
   if spec.Texture then
    if not texture then texture=Instance.new("Texture");texture.Face=Enum.NormalId.Top;texture.Parent=p end
    texture.Texture=spec.Texture;texture.StudsPerTileU=spec.TileU;texture.StudsPerTileV=spec.TileV;texture.Transparency=spec.TextureTransparency
    texture.OffsetStudsU=(rect[1])%spec.TileU;texture.OffsetStudsV=(rect[3])%spec.TileV
   elseif texture then texture:Destroy()end
  end
 end end
 for i=used+1,#self.Parts do self.Parts[i].Transparency=1 end
end
function B:destroy()
 self.Destroyed=true;self.Serial+=1;self.Connection:Disconnect();Scenic.restore(self.Styled)
 for _,c in self.Connections do c:Disconnect()end self.Folder:Destroy()
end
return B