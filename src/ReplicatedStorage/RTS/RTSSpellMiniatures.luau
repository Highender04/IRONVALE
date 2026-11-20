-- Original miniature objects for the existing spell icon vocabulary. No asset download or animation loop.
local Mini={}
local V=Vector3.new;local CF=CFrame.new
local gold=Color3.fromRGB(186,147,75);local iron=Color3.fromRGB(66,77,84);local wood=Color3.fromRGB(113,77,47)
local function part(parent,name,size,cf,color,material,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 p.Shape=shape or Enum.PartType.Block;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
local function rod(parent,name,a,b,width,color,mat)
 return part(parent,name,V(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,mat)
end
local function ring(parent,radius,y,color,count)
 for i=0,(count or 8)-1 do
  local a=i/(count or 8)*math.pi*2;local b=(i+1)/(count or 8)*math.pi*2
  rod(parent,"EngravedRing",V(math.cos(a)*radius,y,math.sin(a)*radius),V(math.cos(b)*radius,y,math.sin(b)*radius),.10,color,Enum.Material.Metal)
 end
end
local function crystal(parent,at,color,scale)
 for i=0,3 do
  local p=Instance.new("WedgePart");p.Name="CutCrystal";p.Size=V(.55,.95,.55)*scale
  p.CFrame=CF(at)*CFrame.Angles(0,i*math.pi/2,0);p.Color=color:Lerp(Color3.new(1,1,1),i*.05)
  p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Parent=parent
 end
end
function Mini.mount(frame,id)
 local view=Instance.new("ViewportFrame");view.Name="SpellIllustration";view.Size=UDim2.fromScale(1,1);view.BackgroundTransparency=1;view.ZIndex=frame.ZIndex+1
 view.Ambient=Color3.fromRGB(173,176,183);view.LightColor=Color3.fromRGB(255,234,192);view.LightDirection=V(-.5,-1,-.6);view.Active=false;view.Parent=frame
 local world=Instance.new("WorldModel");world.Parent=view
 local camera=Instance.new("Camera");camera.FieldOfView=34;camera.CFrame=CFrame.lookAt(V(0,1.6,-7.6),V(0,0,0));camera.Parent=view;view.CurrentCamera=camera
 local base=part(world,"IronMedallion",V(.16,3.6,3.6),CF(0,0,.38)*CFrame.Angles(0,math.pi/2,0),iron,Enum.Material.Metal,Enum.PartType.Cylinder)
 -- Subjects sit forward of the dark medallion, with broad silhouettes that survive a48px thumbnail.
 if id=="Rally"then
  rod(world,"StandardPole",V(-.65,-1.25,-.25),V(-.65,1.4,-.25),.13,gold,Enum.Material.Metal)
  part(world,"RoyalStandard",V(1.6,1.35,.13),CF(.12,.62,-.25),Color3.fromRGB(211,171,75),Enum.Material.Fabric)
  part(world,"StandardCrossV",V(.16,.72,.08),CF(.05,.65,-.36),iron)
  part(world,"StandardCrossH",V(.65,.16,.08),CF(.05,.65,-.36),iron)
  part(world,"Finial",V(.3,.3,.3),CF(-.65,1.5,-.25),gold,Enum.Material.Metal,Enum.PartType.Ball)
 elseif id=="BattleCry"then
  for i=0,4 do
   local x=-.9+i*.37;local r=.13+i*.07
   part(world,"BrassHorn",V(.42,r*2,r*2),CF(x,-.08+math.sin(i*.3)*.22,-.35)*CFrame.Angles(0,0,.18),gold,Enum.Material.Metal,Enum.PartType.Cylinder)
  end
  part(world,"HornBell",V(.12,1.05,1.05),CF(.8,.1,-.35),gold,Enum.Material.Metal,Enum.PartType.Cylinder)
  rod(world,"LeatherSling",V(-.75,-.2,-.2),V(.5,-.75,-.2),.1,wood)
  for i=1,3 do rod(world,"SoundRay",V(.8,.4+i*.17,-.65),V(1.1,.5+i*.23,-.65),.08,Color3.fromRGB(245,209,133))end
 elseif id=="Mending"then
  part(world,"Parchment",V(1.9,2.1,.15),CF(0,0,-.3)*CFrame.Angles(0,0,-.16),Color3.fromRGB(218,201,151),Enum.Material.Fabric)
  for _,y in {-1.05,1.05}do part(world,"ScrollRoll",V(2.1,.24,.24),CF(0,y,-.35)*CFrame.Angles(0,0,-.16),gold,Enum.Material.Wood)end
  part(world,"HealingSealV",V(.34,1.1,.14),CF(0,0,-.47),Color3.fromRGB(88,167,126))
  part(world,"HealingSealH",V(1.1,.34,.14),CF(0,0,-.47),Color3.fromRGB(88,167,126))
 elseif id=="HealingAura"then
  part(world,"VerdantStone",V(1.05,1.05,1.05),CF(0,.1,-.35),Color3.fromRGB(111,215,158),Enum.Material.Neon,Enum.PartType.Ball)
  for i=0,5 do
   local a=i*math.pi/3;local leaf=part(world,"HerbalLeaf",V(.42,.9,.19),CF(math.cos(a)*.96,math.sin(a)*.96,-.4)*CFrame.Angles(0,0,a-math.pi/2),Color3.fromRGB(92,157,117),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  end
 elseif id=="Lightning"then
  rod(world,"StormStaff",V(-.65,-1.35,-.3),V(.1,.55,-.3),.16,wood,Enum.Material.Wood)
  crystal(world,V(.15,.75,-.4),Color3.fromRGB(122,160,198),.8)
  local points={V(.8,1.45,-.7),V(.15,.35,-.7),V(.75,.45,-.7),V(.0,-1.1,-.7)}
  for i=1,3 do rod(world,"LightningBolt",points[i],points[i+1],.19,Color3.fromRGB(226,239,255),Enum.Material.Neon)end
 elseif id=="Meteor"then
  part(world,"FallingStone",V(1.35,1.35,1.15),CF(.35,-.45,-.3)*CFrame.Angles(.4,.3,.4),Color3.fromRGB(91,83,81),Enum.Material.Slate,Enum.PartType.Ball)
  for i=1,3 do
   local offset=(i-2)*.36;rod(world,"FireTrail",V(-1.1+offset,1.3,-.3),V(.15+offset,-.35,-.3),.20,Color3.fromRGB(237,140+i*18,67),Enum.Material.Neon)
  end
  part(world,"HotCore",V(.48,.48,.35),CF(.4,-.48,-.9),Color3.fromRGB(255,183,73),Enum.Material.Neon,Enum.PartType.Ball)
 elseif id=="FrostNova"then
  crystal(world,V(0,0,-.25),Color3.fromRGB(141,218,242),1.4)
  for i=0,5 do
   local a=i*math.pi/3;rod(world,"FrostRay",V(math.cos(a)*.7,math.sin(a)*.7,-.55),V(math.cos(a)*1.28,math.sin(a)*1.28,-.55),.12,Color3.fromRGB(181,233,246))
  end
 else
  rod(world,"TorchShaft",V(-.4,-1.3,-.25),V(-.1,.5,-.25),.22,wood,Enum.Material.Wood)
  part(world,"TorchBasket",V(.95,.45,.65),CF(-.1,.5,-.3),iron,Enum.Material.Metal)
  for i=1,3 do crystal(world,V((i-2)*.3,.95+(i==2 and .2 or 0),-.38),Color3.fromRGB(239,139+i*18,61),.65)end
 end
 return view
end
return Mini

