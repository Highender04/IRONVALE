-- Static loading diorama, built from the same public art as the battlefield.
-- A ViewportFrame renders at the current screen resolution; no screenshot is enlarged.
local Scene={}
local V=Vector3.new
local function block(parent,name,size,at,color,material)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.Size=size;p.CFrame=CFrame.new(at)
 p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end
local function bounds(model)
 local low,high=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in model:GetDescendants()do
  if p:IsA("BasePart")and p.Transparency<.98 then
   for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
    local at=p.CFrame:PointToWorldSpace(p.Size*V(x,y,z)/2)
    low=low:Min(at);high=high:Max(at)
   end end end
  end
 end
 if low.X==math.huge then return end
 return low,high
end
function Scene.build(viewport,assets,art)
 local world=Instance.new("WorldModel");world.Name="KingdomDiorama";world.Parent=viewport
 local camera=Instance.new("Camera");camera.Name="DioramaCamera";camera.FieldOfView=36;camera.Parent=viewport;viewport.CurrentCamera=camera
 viewport.Ambient=Color3.fromRGB(190,207,226);viewport.LightColor=Color3.fromRGB(255,244,220);viewport.LightDirection=V(-.6,-1,-.5)
 local grass=Color3.fromRGB(113,151,70);local stone=Color3.fromRGB(142,151,148);local wood=Color3.fromRGB(111,66,32)
 block(world,"Meadow",V(164,8,130),V(0,-8,-18),grass)
 block(world,"River",V(184,2,100),V(0,-5,90),Color3.fromRGB(35,132,191))
 for i=1,3 do
  block(world,"Terrace",V(164-i*10,9,50-i*4),V(0,i*8-7,-44-i*9),stone)
  block(world,"TerraceGrass",V(164-i*10,.5,50-i*4),V(0,i*8-2.25,-44-i*9),grass)
 end
 local function place(key,name,at,scale,yaw)
  local template=assets:FindFirstChild(key)or art and art:FindFirstChild(key)
  if not template then return end
  local m=template:Clone();m.Name=name
  for _,d in m:GetDescendants()do
   if d:IsA("BaseScript")or d:IsA("LayerCollector")or d:IsA("Sound")or d:IsA("Highlight")or d:IsA("ParticleEmitter")or d:IsA("Trail")then d:Destroy()
   elseif d:IsA("BasePart")then d.Anchored=true;d.CanCollide=false;d.CanQuery=false;d.LocalTransparencyModifier=0 end
  end
  if m:IsA("Model")then
   m:ScaleTo(m:GetScale()*(scale or 1))
   if key=="Tree_Pine"then
    local low,high=bounds(m)
    if low then m:ScaleTo(m:GetScale()*18/(high.Y-low.Y))end
   end
   m:PivotTo(CFrame.Angles(0,yaw or 0,0)*m:GetPivot())
   local low,high=bounds(m)
   if not low then m:Destroy();return end
   m:PivotTo(m:GetPivot()+at-V((low.X+high.X)/2,low.Y,(low.Z+high.Z)/2))
  else m.CFrame=CFrame.new(at) end
  m.Parent=world
  return m
 end
 place("Castle_Castle_1","BlueKeep",V(12,22,-58),1.65)
 place("Building_Chapel_1","Chapel",V(-34,-4,-2),1.7)
 place("Building_House_1","WestCottage",V(-52,14,-48),1.45)
 place("Building_House_1","EastCottage",V(48,6,-28),1.35)
 place("Building_House_1","RiversideCottage",V(58,-4,20),1.3)
 place("Building_Market_1","VillageMarket",V(4,-4,12),1.1)
 place("Building_Dock_1","TimberPier",V(-13,-4,49),1.9,math.pi)
 place("Unit_PatrolShip_1","BlueSails",V(39,-3.5,88),2.1,-math.pi/3)
 place("Unit_Builder_1","DockWorker",V(-10,-2,38),2.2)
 place("Unit_Builder_1","Farmer",V(-29,-3,-25),2.1)
 place("Unit_Swordsman_1","BridgeGuard",V(27,-1,31),2.1)
 place("Unit_Swordsman_1","GateGuard",V(14,22,-30),2.1)
 for _,at in {V(-70,-4,-10),V(-60,5,-36),V(-73,22,-69),V(-39,22,-78),V(52,22,-75),V(68,13,-47),V(69,-4,0),V(-70,-4,21),V(70,-4,35),V(55,-4,45),V(-47,-4,31),V(30,4,-28)}do
  place("Tree_Pine","Pine",at,1.6)
 end
 -- Short masonry crossing and readable quay details in the shared block style.
 block(world,"BridgeDeck",V(12,2,34),V(29,-.4,45),stone)
 for _,x in {22,36}do
  block(world,"BridgeParapet",V(2,4,34),V(x,2.3,45),stone)
  for z=29,61,8 do block(world,"Merlon",V(2.5,2.5,3.5),V(x,5.4,z),stone)end
 end
 for z=35,68,7 do
  block(world,"QuayPile",V(1.7,8,1.7),V(-33,-2,z),wood)
 end
 for _,at in {V(-29,-1,44),V(-26,-1,44),V(-25,-1,49),V(-21,-1,53)}do
  block(world,"Cargo",V(3,3,3),at,Color3.fromRGB(162,105,43))
 end
 camera.CFrame=CFrame.lookAt(V(145,103,188),V(-4,13,2))
 return world
end
return Scene
