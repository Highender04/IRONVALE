-- Retired Brainrot Bundle building set (origin/claude/brainrot-skins c747487), kept for reference; the live pack uses brainrot_buildings.lua.
-- Builds the Brainrot building skins into ReplicatedStorage.RTS.StudSkins190 as StudVoxel_Brainrot<Kind> for every
-- building type the skin selector knows (RTSCosmetics189.KindOrder.Buildings). RTSSkinView189 fits each model to the
-- building's footprint and recolours every "TeamCloth" part to the owner's team. Front = -Z.
-- Original designs: every building is a snack, animal or object with a face (toast on sneakers, a shark barracks,
-- a frog stable, a burger forge, a pickle tower, a TV keep, a pineapple chapel...).
-- Run in Studio (Edit): require(<module with this source>).buildAll()   (or .build("House"))
-- Studio content: the owner saves the place to keep it.
local B={}
local rgb=Color3.fromRGB
local M=Enum.Material
local C,V=CFrame.new,Vector3.new
local pink,mint,cream,brown,gold=rgb(240,128,190),rgb(110,214,196),rgb(248,244,236),rgb(166,98,44),rgb(255,206,60)
local toast,foam,shark,lilac,lemon=rgb(240,200,120),rgb(196,150,104),rgb(92,132,176),rgb(180,150,236),rgb(255,236,120)
local team=rgb(56,88,123)

local orange,green,pickle,yellow,black,white=rgb(242,128,36),rgb(96,176,72),rgb(90,130,40),rgb(255,220,70),rgb(16,16,20),rgb(255,255,255)

local function kit(m)
 local k={}
 function k.add(name,size,cf,color,material,shape)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or M.SmoothPlastic
  if shape then p.Shape=shape end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Parent=m;return p
 end
 local ball=Enum.PartType.Ball
 -- two cross-eyed googly eyes on a front face at z (front = -Z), centred at x,y
 function k.eyes(x,y,z,s)
  for _,side in {-1,1}do
   k.add("EyeWhite",V(s,s,s),C(x+side*s*.62,y,z),white,nil,ball)
   k.add("Pupil",V(s*.42,s*.42,s*.42),C(x+side*s*.4,y-s*.1,z-s*.42),black,nil,ball)
  end
 end
 function k.eye(x,y,z,s) -- one big eye
  k.add("EyeWhite",V(s,s,s),C(x,y,z),white,nil,ball);k.add("Pupil",V(s*.42,s*.42,s*.42),C(x+s*.1,y+s*.08,z-s*.42),black,nil,ball)
 end
 function k.shades(x,y,z,s)
  for _,side in {-1,1}do k.add("Shade",V(s*1.2,s*.7,.4),C(x+side*s*.7,y,z),black)end
  k.add("ShadeBridge",V(s*2.9,s*.16,.42),C(x,y+s*.24,z),gold,M.Metal)
 end
 function k.brows(x,y,z,s)
  for _,side in {-1,1}do k.add("Brow",V(s*1.1,s*.22,.4),C(x+side*s*.65,y,z)*CFrame.Angles(0,0,math.rad(side*14)),rgb(60,40,30))end
 end
 function k.grin(x,y,z,w)
  k.add("Mouth",V(w,w*.3,.4),C(x,y,z),rgb(150,30,44))
  local n=math.max(3,math.floor(w/1.4))
  for i=1,n do k.add("Tooth",V(w/n*.7,w*.12,.3),C(x-w/2+(i-.5)*w/n,y+w*.1,z-.2),white)end
 end
 function k.tongue(x,y,z,w) -- hangs out of a mouth at (x,y,z)
  k.add("Tongue",V(w*.35,w*.08,w*.4),C(x,y-w*.08,z-w*.18)*CFrame.Angles(math.rad(35),0,0),rgb(240,100,140))
 end
 function k.sneaker(x,y,z,s,color) -- standing on y, toe towards -Z
  k.add("Sole",V(s*.8,s*.25,s*1.5),C(x,y+s*.125,z-s*.2),white)
  k.add("Sneaker",V(s*.75,s*.55,s*1.05),C(x,y+s*.5,z),color or pink)
  k.add("Toe",V(s*.7,s*.35,s*.4),C(x,y+s*.42,z-s*.75),white)
  for i=0,1 do k.add("Lace",V(s*.6,s*.08,s*.1),C(x,y+s*.6+i*s*.12,z-s*.53+i*s*.12),white)end
 end
 function k.legs(xs,z,y0,y1,s,color) -- legs from y0 to y1, sneakers on y0
  for _,x in xs do k.add("Leg",V(s*.35,y1-y0,s*.35),C(x,(y0+y1)/2,z),color or cream);k.sneaker(x,y0,z,s)end
 end
 function k.drips(x0,x1,y,z,color) -- paint drips running down a front face
  for x=x0,x1,3.2 do local h=1+((x*7)%5)*.5;k.add("Drip",V(1,h,.3),C(x,y-h/2,z),color or pink)end
 end
 function k.cup(x,y,z,s) -- cappuccino cup standing on y
  k.add("Cup",V(s,s*.8,s),C(x,y+s*.4,z),cream)
  k.add("CupStripe",V(s*1.03,s*.14,s*1.03),C(x,y+s*.25,z),mint)
  k.add("Foam",V(s*.9,s*.14,s*.9),C(x,y+s*.83,z),foam)
  k.add("CupHandle",V(s*.16,s*.46,s*.36),C(x+s*.58,y+s*.42,z),cream)
 end
 function k.fin(x,y,z,s)
  k.add("SharkFin",V(s*.2,s,s*1.1),C(x,y+s/2,z),shark)
  k.add("SharkFinTip",V(s*.2,s*.5,s*.55),C(x,y+s*1.2,z+s*.3),shark)
 end
 function k.duck(x,y,z,s) -- rubber duck sitting on y
  k.add("Duck",V(s,s*.6,s*.8),C(x,y+s*.3,z),yellow);k.add("DuckHead",V(s*.6,s*.6,s*.6),C(x,y+s*.85,z-s*.15),yellow)
  k.add("Beak",V(s*.35,s*.12,s*.3),C(x,y+s*.78,z-s*.55),orange)
  for _,side in {-1,1}do k.add("DuckEye",V(s*.18,s*.18,s*.18),C(x+side*s*.14,y+s*.98,z-s*.44),black,nil,ball)end
 end
 function k.flag(x,y,z,s)
  k.add("FlagPole",V(s*.08,s,s*.08),C(x,y+s/2,z),rgb(70,60,50),M.Wood)
  k.add("Flag_TeamCloth",V(s*.04,s*.4,s*.6),C(x,y+s*.78,z+s*.3),team,M.Fabric)
 end
 function k.plinth(w,d,color)k.add("Plinth",V(w,1,d),C(0,.5,0),color or rgb(120,190,96),M.Grass)end
 return k
end

local kinds={}
kinds.Castle=function(k) -- big sunglasses face, a tongue-out gate and four different snack towers
 k.plinth(40,40)
 for _,s in {-1,1}do
  k.add("Wall",V(34,7,2.4),C(0,4.5,s*17),mint);k.add("Wall",V(2.4,7,34),C(s*17,4.5,0),mint)
  for i=-3,3 do k.add("ToastMerlon",V(2.6,2.4,2.8),C(i*4.6,9.2,s*17),toast);k.add("ToastMerlon",V(2.8,2.4,2.6),C(s*17,9.2,i*4.6),toast)end
 end
 k.drips(-14,14,8,-18.3)
 k.grin(0,4.2,-18.4,8);k.tongue(0,2.8,-18.6,8);k.eyes(0,9.6,-18.6,2.2)
 -- banana tower
 k.add("Banana",V(6,14,6),C(-17,8,-17),yellow);k.add("BananaTop",V(4.6,5,4.6),C(-17,17,-16)*CFrame.Angles(math.rad(-15),0,0),yellow)
 k.add("BananaTip",V(1.6,1.6,1.6),C(-17,20,-15),rgb(90,60,30));k.eye(-17,11,-20.3,3.4)
 -- traffic-cone tower
 k.add("ConeBase",V(8,1,8),C(17,1.5,-17),rgb(40,40,44))
 for i,w in {6.6,5.6,4.6,3.6,2.6}do k.add("Cone",V(w,3.2,w),C(17,3.6+(i-1)*3.2,-17),i%2==0 and white or orange)end
 k.eyes(17,9,-20.2,2)
 -- pickle tower
 k.add("Pickle",V(6,18,6),C(-17,10,17),pickle)
 for _,d in {{-3,6},{3,12},{-3,15}}do k.add("Bump",V(1.6,1.6,1.6),C(-17+d[1],d[2],17-2),rgb(130,170,60),nil,Enum.PartType.Ball)end
 -- cappuccino tower
 k.add("Tower",V(6.5,12,6.5),C(17,7,17),pink);k.cup(17,13,17,7)
 for _,p in {{-17,21.5,-17},{17,18.6,-17},{-17,19,17},{17,19.6,17}}do k.flag(p[1],p[2],p[3],6)end
 -- the keep is one big face
 k.add("Keep",V(16,16,14),C(0,9,2),pink);k.add("KeepRoof",V(17,1.4,15),C(0,17.7,2),mint)
 k.shades(0,12.6,-5.3,3);k.brows(0,15,-5.2,3);k.grin(0,7,-5.2,9);k.tongue(0,5.8,-5.4,9)
 k.fin(0,18.4,4,6)
 k.add("Crown",V(6,2,6),C(-5,19.4,0),gold,M.Metal)
 for _,s in {-1,1}do k.add("Banner_TeamCloth",V(3,5,.3),C(s*9,5,-18.4),team,M.Fabric)end
end
kinds.House=function(k) -- a slice of toast walking on sneakers, sipping a cappuccino
 k.plinth(20,18)
 k.legs({-3.5,3.5},0,1,6,3.6)
 k.add("Crust",V(16,15,9),C(0,13.5,0),brown);k.add("Toast",V(14,13,9.4),C(0,13,0),toast)
 k.add("CrustTop",V(17,4,9),C(0,21.5,0),brown);k.add("Butter",V(5,.6,4),C(0,23.8,0),lemon)
 k.shades(0,16,-4.9,2.4);k.grin(0,11,-4.9,6);k.tongue(0,10,-5.1,6)
 for _,s in {-1,1}do k.add("Arm",V(1,7,1),C(s*9,12,-1)*CFrame.Angles(0,0,math.rad(s*30)),brown)end
 k.cup(11.5,14.5,-1.5,3);k.flag(6.5,23.5,2,5)
end
kinds.Barracks=function(k) -- a shark on four sneakers, the door is its mouth
 k.plinth(30,20)
 k.add("SharkBody",V(24,10,14),C(0,10,1),shark);k.add("Belly",V(20,4,.4),C(0,7,-6.2),rgb(238,242,246))
 k.add("Tail",V(2,9,6),C(0,12,10)*CFrame.Angles(math.rad(20),0,0),shark)
 k.grin(0,8,-6.4,14);k.eyes(0,13.2,-6.4,3.2);k.brows(0,15.6,-6.3,3)
 k.fin(0,15,1,8)
 for _,x in {-8,8}do for _,z in {-3,5}do k.add("Leg",V(1.4,4,1.4),C(x,3,z),cream);k.sneaker(x,1,z,3,z<0 and pink or mint)end end
 for _,s in {-1,1}do k.add("Banner_TeamCloth",V(.3,5,3),C(s*12.2,10,0),team,M.Fabric)end
end
kinds.Farm=function(k) -- googly coffee beans, a soda-can silo on legs and a banana scarecrow
 k.plinth(34,34,rgb(140,190,90))
 for r=-2,2 do k.add("Row",V(30,.6,2.4),C(0,1.3,r*5.6),rgb(110,80,52),M.Ground)
  for i=-3,3 do k.add("Bean",V(1.6,1.2,2.2),C(i*4,2,r*5.6),rgb(90,56,30),nil,Enum.PartType.Ball)
   if (i+r)%2==0 then k.add("BeanEye",V(.6,.6,.6),C(i*4,2.5,r*5.6-1),white,nil,Enum.PartType.Ball)end
  end
 end
 k.legs({9,13},11,1,5,2.6)
 k.add("Can",V(8,12,8),C(11,11,11),pink);k.add("CanTop",V(7.4,.6,7.4),C(11,17.3,11),rgb(200,204,210),M.Metal)
 k.add("CanBand",V(8.2,2,8.2),C(11,8,11),lemon);k.add("Straw",V(.6,6,.6),C(12,20,12)*CFrame.Angles(0,0,math.rad(15)),mint)
 k.eyes(11,13.4,6.8,2.2);k.grin(11,10,6.8,4);k.tongue(11,9.2,6.8,4)
 k.add("Stick",V(.6,6,.6),C(-11,4,-11),brown,M.Wood);k.add("Banana",V(2.6,5,2.6),C(-11,9,-11),yellow)
 k.shades(-11,9.6,-12.4,.8);k.flag(-13,1,13,7)
end
kinds.Watchtower=function(k) -- a giant pickle on sneakers wearing a cappuccino lookout
 k.plinth(14,14)
 k.legs({-2.2,2.2},0,1,5,3)
 k.add("Pickle",V(8,30,8),C(0,20,0),pickle)
 for _,d in {{-4,9},{4,14},{-4,22},{4,30},{0,26}}do k.add("Bump",V(2,2,2),C(d[1],d[2],-3.6),rgb(130,170,60),nil,Enum.PartType.Ball)end
 k.eyes(0,28,-4.4,2.6);k.grin(0,22,-4.2,5);k.tongue(0,21,-4.4,5)
 k.cup(0,35,0,10);k.flag(0,43.4,0,8)
end
kinds.ArcheryRange=function(k) -- targets are giant googly eyes, the hut is a rubber duck
 k.plinth(32,26)
 k.duck(-9,1,7,10)
 for i,x in {-6,2,10}do
  k.add("Post",V(.6,6,.6),C(x,4,-6),brown,M.Wood)
  k.add("TargetWhite",V(.6,5,5),C(x,7,-6)*CFrame.Angles(0,math.rad(90),0),white,nil,Enum.PartType.Cylinder)
  k.add("TargetPupil",V(.7,2.2,2.2),C(x+(i-2)*.5,6.8,-6.4)*CFrame.Angles(0,math.rad(90),0),black,nil,Enum.PartType.Cylinder)
  for _,s in {-1,1}do k.add("Lash",V(.3,1.4,.3),C(x+s*1.4,9.8,-6)*CFrame.Angles(0,0,math.rad(-s*25)),black)end
  k.sneaker(x,1,-6,1.6,i==2 and mint or pink)
 end
 k.flag(-13,1,-10,7)
end
kinds.Stable=function(k) -- a frog barn whose tongue is the ramp
 k.plinth(28,22,rgb(90,170,120))
 k.add("Frog",V(22,10,16),C(0,6,0),green);k.add("Mouth",V(20,.6,.4),C(0,5,-8.2),rgb(60,110,40))
 k.add("TongueRamp",V(6,.5,8),C(0,3,-11)*CFrame.Angles(math.rad(-22),0,0),rgb(240,100,140))
 for _,s in {-1,1}do
  k.add("FrogEye",V(6,6,6),C(s*6,12.5,-4),white,nil,Enum.PartType.Ball);k.add("Pupil",V(2.6,2.6,2.6),C(s*5.4,12.8,-6.6),black,nil,Enum.PartType.Ball)
  k.add("Cheek",V(3,1.6,.4),C(s*8,7.4,-8.2),rgb(240,140,170))
 end
 for _,d in {{-8,4},{3,5},{8,-2}}do k.add("Spot",V(3,.4,3),C(d[1],11.1,d[2]),rgb(60,130,50))end
 k.add("Crown",V(4,1.6,4),C(0,11.8,2),gold,M.Metal);k.flag(9,11,6,6)
end
kinds.Blacksmith=function(k) -- a burger forge with a steaming cappuccino chimney
 k.plinth(24,20)
 k.add("BunBottom",V(18,3,14),C(0,2.5,0),rgb(214,150,70));k.add("Patty",V(19,3,15),C(0,5.5,0),rgb(110,62,34))
 k.add("Cheese",V(19.5,.6,15.5),C(0,7.3,0),rgb(255,200,40))
 for _,x in {-6,1,6}do k.add("CheeseDrip",V(1.4,2,.4),C(x,6.4,-7.6),rgb(255,200,40))end
 k.add("Lettuce",V(19.4,.8,15.4),C(0,7.9,0),rgb(110,200,70));k.add("BunTop",V(18,6,14),C(0,11.3,0),rgb(214,150,70))
 for _,d in {{-5,-3},{0,2},{5,-1},{-3,4},{4,4}}do k.add("Seed",V(1.4,.4,.8),C(d[1],14.5,d[2]),cream)end
 k.eyes(-2,11.5,-7.4,2.6);k.grin(0,5.5,-7.7,8)
 k.cup(5,14.3,3,6);for i=1,3 do k.add("Steam",V(2.2,2.2,2.2),C(5+i*.6,21+i*2.2,3),rgb(250,250,250),nil,Enum.PartType.Ball)end
 k.add("Anvil",V(4,2.4,2),C(-6,2.2,-9),rgb(70,72,80),M.Metal);k.eyes(-6,2.6,-10.2,.8)
 k.add("Banner_TeamCloth",V(3,4,.3),C(7,5,-7.7),team,M.Fabric)
end
kinds.Market=function(k) -- stalls in front of a cardboard-box shop with a giant ice cream sign
 k.plinth(30,26)
 for i,x in {-9,0,9}do
  k.add("Counter",V(7,3,5),C(x,2.5,-4),cream)
  for j=0,3 do k.add("Awning",V(7.4,.4,1.4),C(x,7,-6+j*1.4),j%2==0 and pink or white)end
  for _,px in {-3.2,3.2}do k.add("Pole",V(.4,6,.4),C(x+px,4,-6.6),brown,M.Wood)end
  if i==2 then k.duck(x,4,-4,2.4)elseif i==1 then k.cup(x,4,-4,2.4)else k.add("ToastStack",V(2.4,2.4,1),C(x,5.2,-4),toast)end
 end
 k.add("Box",V(26,9,8),C(0,5.5,8),rgb(196,150,96));k.add("Tape",V(26.2,1,2),C(0,10.1,8),rgb(220,190,130))
 for _,s in {-1,1}do k.add("Flap",V(.4,5,8),C(s*14.5,11.5,8)*CFrame.Angles(0,0,math.rad(-s*35)),rgb(180,134,84))end
 k.eye(-7,6.5,3.8,3.4)
 for i,w in {2,3,4}do k.add("Cone",V(w,1.6,w),C(4,10.8+i*1.6,8),rgb(214,160,90))end
 k.add("Scoop",V(6,6,6),C(4,19,8),rgb(250,170,200),nil,Enum.PartType.Ball);k.add("Cherry",V(1.6,1.6,1.6),C(4,22.6,8),rgb(200,20,40),nil,Enum.PartType.Ball)
 k.eyes(4,19.4,5,1.4);k.flag(13,1,10,9)
end
kinds.Chapel=function(k) -- a pineapple chapel in sunglasses, its leaves are the spire
 k.plinth(22,26)
 k.add("Pineapple",V(14,18,16),C(0,10,2),rgb(232,172,48))
 for r=0,2 do for c=-1,1 do k.add("Stud",V(1.4,1.4,.4),C(c*4+(r%2)*2-1,5+r*4.5,-6.1),rgb(150,96,24))end end
 for i=-2,2 do k.add("Leaf",V(2,12,3),C(i*2.6,24,2)*CFrame.Angles(0,0,math.rad(-i*16)),rgb(70,160,70))end
 k.add("Leaf",V(2,15,3),C(0,26,2),rgb(80,176,80))
 k.shades(0,15,-6.3,2.4);k.grin(0,11.2,-6.3,6);k.add("Door",V(4,5,.4),C(0,3.5,-6.2),pink)
 k.cup(0,33.4,2,3.4);k.flag(0,36,2,5)
end
kinds.Keep=function(k) -- an old TV on legs with a glowing face and antennae
 k.plinth(26,26)
 for _,x in {-7,7}do for _,z in {-6,6}do k.add("TVLeg",V(1.4,3,1.4),C(x,2.5,z),rgb(60,60,64))end end
 k.add("TV",V(20,16,16),C(0,12,0),rgb(110,96,140));k.add("Screen",V(15,11,.4),C(-1.5,12,-8.1),rgb(20,40,60))
 for _,x in {-5,2}do k.add("PixelEye",V(2,3,.3),C(x,14,-8.4),rgb(90,255,160),M.Neon)end
 k.add("PixelSmile",V(8,1,.3),C(-1.5,9,-8.4),rgb(90,255,160),M.Neon)
 for _,y in {16,12}do k.add("Knob",V(1.4,1.4,.6),C(8.2,y,-8.2),gold,M.Metal)end
 for _,s in {-1,1}do k.add("Antenna",V(.4,10,.4),C(s*3,24,0)*CFrame.Angles(0,0,math.rad(-s*28)),rgb(60,60,64));k.add("AntennaBall",V(1.2,1.2,1.2),C(s*5.4,28.4,0),pink,nil,Enum.PartType.Ball)end
 k.add("Banner_TeamCloth",V(.3,6,4),C(-10.2,12,0),team,M.Fabric);k.add("Banner_TeamCloth",V(.3,6,4),C(10.2,12,0),team,M.Fabric)
end
kinds.Outpost=function(k) -- banana-and-pickle palisade around a one-eyed cactus
 k.plinth(26,26)
 for i=0,15 do local a=i/16*math.pi*2
  k.add("Stake",V(2.2,6,1.2),C(math.cos(a)*10.5,4,math.sin(a)*10.5)*CFrame.Angles(0,-a,0),i%2==0 and yellow or pickle)
 end
 k.add("Cactus",V(6,16,6),C(0,9,0),rgb(70,150,80))
 for _,s in {-1,1}do k.add("CactusArm",V(3,2,2),C(s*4.4,9,0),rgb(70,150,80));k.add("CactusUp",V(2,5,2),C(s*5.4,11.5,0),rgb(70,150,80))end
 k.eye(0,13,-3.4,4);k.grin(0,8,-3.2,4);k.add("Flower",V(4,1.4,4),C(0,17.7,0),rgb(240,90,170))
 k.flag(2,18.4,2,6)
end
kinds.Well=function(k) -- a cappuccino well with a face, a rubber duck floats in the foam
 k.plinth(14,14)
 k.add("Ring",V(10,4,10),C(0,3,0),pink);k.add("Coffee",V(8.4,.4,8.4),C(0,4.9,0),foam)
 k.eyes(0,3.4,-5.3,1.6);k.tongue(0,2,-5.1,3)
 k.duck(0,5.1,0,3.4)
 for _,x in {-4.4,4.4}do k.add("Post",V(.6,6,.6),C(x,7,2),brown,M.Wood)end
 k.add("Roof",V(11,1,6),C(0,10.5,2),mint);k.add("Bucket",V(1.6,1.6,1.6),C(2,8,2),lemon);k.flag(0,11,2,4)
end
B.Kinds={"Castle","House","Barracks","Farm","Watchtower","ArcheryRange","Stable","Blacksmith","Market","Chapel","Keep","Outpost","Well"}

function B.build(kind)
 local skins=game.ReplicatedStorage.RTS:FindFirstChild("StudSkins190");assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local m=Instance.new("Model");m.Name="StudVoxel_Brainrot"..kind
 kinds[kind](kit(m))
 m.PrimaryPart=m:FindFirstChild("Plinth")
 local old=skins:FindFirstChild(m.Name);if old then old:Destroy()end
 m.Parent=skins
 return #m:GetChildren()
end
function B.buildAll()
 local t={}
 for _,kind in B.Kinds do t[#t+1]=kind.."="..B.build(kind)end
 return "built "..table.concat(t,", ")
end
return B
