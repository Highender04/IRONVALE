-- Small shared courtyard, separate from the preserved map editor and live battle map.
local World={}
World.Spawn=CFrame.new(0,5,-1200)
function World.build()
 local root=Instance.new("Model");root.Name="RTSLobby"
 local function part(name,size,pos,color,material)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=pos+Vector3.new(0,0,-1200);p.Color=color;p.Material=material or Enum.Material.Cobblestone;p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=root;return p
 end
 local stone=Color3.fromRGB(130,139,143);local timber=Color3.fromRGB(99,71,46);local gold=Color3.fromRGB(207,171,91)
 part("Courtyard",Vector3.new(148,3,148),Vector3.new(0,-1.5,0),Color3.fromRGB(107,113,102),Enum.Material.Cobblestone)
 for _,x in {-68,68}do part("SideWall",Vector3.new(5,10,138),Vector3.new(x,5,0),stone,Enum.Material.Brick)end
 part("NorthWall",Vector3.new(138,10,5),Vector3.new(0,5,-68),stone,Enum.Material.Brick)
 part("SouthWall",Vector3.new(138,10,5),Vector3.new(0,5,68),stone,Enum.Material.Brick)
 part("Crossway",Vector3.new(22,.12,125),Vector3.new(0,.06,0),Color3.fromRGB(156,145,125),Enum.Material.Pavement)
 part("Crossway",Vector3.new(125,.12,22),Vector3.new(0,.06,0),Color3.fromRGB(156,145,125),Enum.Material.Pavement)
 local spawn=Instance.new("SpawnLocation");spawn.Name="CourtyardSpawn";spawn.Size=Vector3.new(8,.2,8);spawn.CFrame=CFrame.new(0,.1,-1200);spawn.Transparency=1;spawn.CanCollide=false;spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Parent=root
 local function sign(anchor,title,detail)
  local board=Instance.new("BillboardGui");board.Name="Standard";board.Size=UDim2.fromScale(20,5);board.StudsOffset=Vector3.new(0,8,0);board.MaxDistance=100;board.AlwaysOnTop=false;board.Parent=anchor
  local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundColor3=Color3.fromRGB(30,40,45);text.BackgroundTransparency=.1;text.TextColor3=gold;text.Font=Enum.Font.FredokaOne;text.TextScaled=true;text.Text=title.."\n"..detail;text.TextWrapped=true;text.Parent=board
 end
 for _,center in {Vector3.new(-42,0,-42),Vector3.new(42,0,-42),Vector3.new(42,0,42),Vector3.new(-42,0,42)} do
  for _,dx in {-8,8}do
   part("GatePier",Vector3.new(5,16,7),center+Vector3.new(dx,8,0),stone,Enum.Material.Brick)
   part("Coping",Vector3.new(6,1,8),center+Vector3.new(dx,16.5,0),stone)
  end
  part("OpenArch",Vector3.new(21,3,7),center+Vector3.new(0,15,0),stone,Enum.Material.Brick)
 end
 -- Established stone/timber materials, warm lanterns and restrained planting.
 for _,x in {-25,25}do for _,z in {-15,15}do
  part("Bench",Vector3.new(11,1.2,3),Vector3.new(x,2,z),timber,Enum.Material.WoodPlanks)
  for _,dx in {-4,4}do part("BenchLeg",Vector3.new(1,2,2),Vector3.new(x+dx,1,z),timber,Enum.Material.Wood)end
 end end
 for _,x in {-60,60}do for _,z in {-60,0,60}do
  part("LanternPost",Vector3.new(.8,8,.8),Vector3.new(x,4,z),timber,Enum.Material.Wood)
  local lamp=part("Lantern",Vector3.new(1.8,2,1.8),Vector3.new(x,8,z),gold,Enum.Material.Neon)
  local light=Instance.new("PointLight");light.Color=Color3.fromRGB(255,206,135);light.Brightness=.7;light.Range=15;light.Parent=lamp
 end end
 local board=part("WelcomeStone",Vector3.new(12,6,2),Vector3.new(0,3,-60),stone,Enum.Material.Brick);sign(board,"IRONVALE","Gather your allies.")
 
 -- Background citadel is presentation-only; stone arches frame the walking courtyard.
 local grass=Color3.fromRGB(74,88,61);local dark=Color3.fromRGB(85,90,83)
 part("CitadelGround",Vector3.new(500,6,500),Vector3.new(0,-6,0),grass,Enum.Material.Grass)
 part("CitadelTerrace",Vector3.new(114,12,66),Vector3.new(27,3,-109),dark,Enum.Material.Rock)
 local function tower(x,z,h)
  part("CitadelTower",Vector3.new(15,h,15),Vector3.new(x,h/2+9,z),stone,Enum.Material.Brick)
  part("CitadelCrown",Vector3.new(18,2,18),Vector3.new(x,h+9,z),stone,Enum.Material.Cobblestone)
  for _,n in {-6,0,6}do
   for _,s in {-1,1}do
    part("Merlon",Vector3.new(3,4,3),Vector3.new(x+n,h+12,z+s*7),stone,Enum.Material.Brick)
    if n==0 then continue end
    part("Merlon",Vector3.new(3,4,3),Vector3.new(x+s*7,h+12,z),stone,Enum.Material.Brick)
   end
  end
  part("ArrowSlit",Vector3.new(1.2,4,.2),Vector3.new(x,h*.65+9,z+7.6),Color3.fromRGB(30,34,31),Enum.Material.SmoothPlastic)
  part("CitadelBanner",Vector3.new(4,11,.18),Vector3.new(x+3,h*.48+9,z+7.7),Color3.fromRGB(67,94,112),Enum.Material.Fabric)
 end
 for _,x in {-16,62}do tower(x,-96,32);tower(x,-130,27)end
 part("CitadelCurtain",Vector3.new(70,22,6),Vector3.new(23,20,-102),stone,Enum.Material.Brick)
 part("GreatKeep",Vector3.new(34,42,26),Vector3.new(24,30,-125),stone,Enum.Material.Brick)
 part("KeepCornice",Vector3.new(38,3,30),Vector3.new(24,52,-125),stone,Enum.Material.Cobblestone)
 for x=8,40,8 do
  part("KeepMerlon",Vector3.new(4,5,5),Vector3.new(x,56,-111),stone,Enum.Material.Brick)
  part("KeepWindow",Vector3.new(2,5,.3),Vector3.new(x,38,-111.8),Color3.fromRGB(35,40,37),Enum.Material.SmoothPlastic)
 end
 -- Gate recess and doors sit in front of the curtain wall, clear of the courtyard walkways.
 part("GateRecess",Vector3.new(13,17,.3),Vector3.new(23,17.5,-98.7),Color3.fromRGB(30,32,29),Enum.Material.SmoothPlastic)
 for _,x in {19.8,26.2}do part("GreatDoor",Vector3.new(5.8,14,.4),Vector3.new(x,16,-98.4),timber,Enum.Material.WoodPlanks)end
 for _,x in {12,34}do
  local fire=part("Brazier",Vector3.new(2,2,2),Vector3.new(x,15,-98),gold,Enum.Material.Neon)
  local light=Instance.new("PointLight");light.Color=Color3.fromRGB(255,179,87);light.Range=20;light.Brightness=1.3;light.Parent=fire
 end
 for i=1,16 do
  local x=(i%2==0 and 1 or-1)*(85+(i%4)*18);local z=-70-math.floor(i/2)*20
  part("PineTrunk",Vector3.new(2,14,2),Vector3.new(x,6,z),timber,Enum.Material.Wood)
  for j=0,2 do
   local p=part("PineCrown",Vector3.new(12-j*3,6,12-j*3),Vector3.new(x,12+j*4,z),Color3.fromRGB(42+j*6,65+j*6,46),Enum.Material.Grass)
   p.Shape=Enum.PartType.Ball
  end
 end
 root:SetAttribute("UIRevision","74-default");root.WorldPivot=CFrame.new(0,0,-1200);return root
end
return World