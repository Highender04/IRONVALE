-- Builds the Brainrot building skins into ReplicatedStorage.RTS.StudSkins190 as StudVoxel_Brainrot<Kind> for every
-- building type the skin selector knows (RTSCosmetics189.KindOrder.Buildings). RTSSkinView189 fits each model to the
-- building's footprint and recolours every "TeamCloth" part to the owner's team. Front = -Z.
-- Original designs: candy colours, googly eyes, toothy grins, shark fins, cappuccino cups and toast.
-- Run in Studio (Edit): require(<module with this source>).buildAll()   (or .build("House"))
-- Studio content: the owner saves the place to keep it.
local B={}
local rgb=Color3.fromRGB
local M=Enum.Material
local C,V=CFrame.new,Vector3.new
local pink,mint,cream,brown,gold=rgb(240,128,190),rgb(110,214,196),rgb(248,244,236),rgb(166,98,44),rgb(255,206,60)
local toast,foam,shark,lilac,lemon=rgb(240,200,120),rgb(196,150,104),rgb(92,132,176),rgb(180,150,236),rgb(255,236,120)
local team=rgb(56,88,123)

local function kit(m)
 local k={}
 function k.add(name,size,cf,color,material,shape)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or M.SmoothPlastic
  if shape then p.Shape=shape end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Parent=m;return p
 end
 -- two cross-eyed googly eyes on a front face at z (front = -Z), centred at x,y
 function k.eyes(x,y,z,s)
  for _,side in {-1,1}do
   k.add("EyeWhite",V(s,s,s),C(x+side*s*.62,y,z),rgb(255,255,255),nil,Enum.PartType.Ball)
   k.add("Pupil",V(s*.42,s*.42,s*.42),C(x+side*s*.4,y-s*.1,z-s*.42),rgb(16,16,20),nil,Enum.PartType.Ball)
  end
 end
 function k.grin(x,y,z,w)
  k.add("Mouth",V(w,w*.3,.4),C(x,y,z),rgb(150,30,44))
  local n=math.max(3,math.floor(w/1.4))
  for i=1,n do k.add("Tooth",V(w/n*.7,w*.12,.3),C(x-w/2+(i-.5)*w/n,y+w*.1,z-.2),rgb(255,255,255))end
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
 function k.flag(x,y,z,s)
  k.add("FlagPole",V(s*.08,s,s*.08),C(x,y+s/2,z),rgb(70,60,50),M.Wood)
  k.add("Flag_TeamCloth",V(s*.04,s*.4,s*.6),C(x,y+s*.78,z+s*.3),team,M.Fabric)
 end
 function k.plinth(w,d,color)k.add("Plinth",V(w,1,d),C(0,.5,0),color or rgb(120,190,96),M.Grass)end
 return k
end

local kinds={}
kinds.Castle=function(k)
 k.plinth(40,40)
 for _,s in {-1,1}do
  k.add("Wall",V(34,7,2.4),C(0,4.5,s*17),mint);k.add("Wall",V(2.4,7,34),C(s*17,4.5,0),mint)
  for i=-3,3 do k.add("ToastMerlon",V(2.6,2.4,2.8),C(i*4.6,9.2,s*17),toast);k.add("ToastMerlon",V(2.8,2.4,2.6),C(s*17,9.2,i*4.6),toast)end
 end
 k.add("Gate",V(7,6,.6),C(0,4,-17.5),brown,M.WoodPlanks);k.add("GateArch",V(8.4,1.2,.8),C(0,7.3,-17.6),pink)
 for _,x in {-17,17}do for _,z in {-17,17}do
  k.add("Tower",V(6.5,14,6.5),C(x,8,z),pink);k.add("TowerBand",V(6.8,1,6.8),C(x,12,z),gold,M.Metal)
  k.cup(x,15,z,7);k.flag(x,20.6,z,6)
 end end
 k.add("Keep",V(16,16,14),C(0,9,2),pink);k.add("KeepRoof",V(17,1.4,15),C(0,17.7,2),mint)
 k.eyes(0,12.2,-4.4,5.6);k.grin(0,5.6,-5.2,10);k.fin(0,18.4,4,6)
 for _,s in {-1,1}do k.add("Banner_TeamCloth",V(3,5,.3),C(s*8,5,-18.4),team,M.Fabric)end
end
kinds.House=function(k) -- a slice of toast with a face
 k.plinth(20,18)
 k.add("Crust",V(16,15,9),C(0,8.5,0),brown);k.add("Toast",V(14,13,9.4),C(0,8,0),toast)
 k.add("CrustTop",V(17,4,9),C(0,16.5,0),brown);k.add("Butter",V(5,.6,4),C(0,18.8,0),lemon)
 k.eyes(0,10.5,-4.9,3.4);k.add("Door",V(3.4,4.6,.4),C(0,3.3,-4.9),pink);k.flag(6.5,18.5,2,5)
end
kinds.Barracks=function(k) -- long mint hall with a shark fin and a toothy door
 k.plinth(30,20)
 k.add("Hall",V(26,11,16),C(0,6.5,0),mint);k.add("Roof",V(27,1.6,17),C(0,12.8,0),pink)
 k.fin(0,13.6,0,7);k.eyes(-6,9,-8.2,3);k.eyes(6,9,-8.2,3)
 k.grin(0,4,-8.2,7);k.add("Banner_TeamCloth",V(3,5,.3),C(-10,6,-8.3),team,M.Fabric);k.add("Banner_TeamCloth",V(3,5,.3),C(10,6,-8.3),team,M.Fabric)
end
kinds.Farm=function(k) -- coffee-bean field with a cup silo
 k.plinth(34,34,rgb(140,190,90))
 for r=-2,2 do k.add("Row",V(30,.6,2.4),C(0,1.3,r*5.6),rgb(110,80,52),M.Ground)
  for i=-3,3 do k.add("Bean",V(1.6,1.2,2.2),C(i*4,2,r*5.6),rgb(90,56,30),nil,Enum.PartType.Ball)end
 end
 k.cup(11,1,11,8);k.eyes(11,5.4,6.8,2.6);k.flag(-13,1,13,7)
end
kinds.Watchtower=function(k) -- tall pink tower with a googly cappuccino lookout
 k.plinth(14,14)
 k.add("Tower",V(8,36,8),C(0,19,0),pink)
 for y=8,32,8 do k.add("Band",V(8.4,.8,8.4),C(0,y,0),mint)end
 k.cup(0,37,0,10);k.eyes(0,42,-5.3,3.2);k.flag(0,45.4,0,8)
end
kinds.ArcheryRange=function(k) -- yard whose targets are giant googly eyes
 k.plinth(32,26)
 k.add("Hut",V(10,8,8),C(-9,5,7),mint);k.add("HutRoof",V(11,1.2,9),C(-9,9.6,7),pink)
 for i,x in {-6,2,10}do
  k.add("Post",V(.6,6,.6),C(x,4,-6),brown,M.Wood)
  k.add("TargetWhite",V(.6,5,5),C(x,7,-6)*CFrame.Angles(0,math.rad(90),0),rgb(255,255,255),nil,Enum.PartType.Cylinder)
  k.add("TargetPupil",V(.7,2.2,2.2),C(x+(i-2)*.5,6.8,-6.4)*CFrame.Angles(0,math.rad(90),0),rgb(16,16,20),nil,Enum.PartType.Cylinder)
 end
 k.flag(-13,1,-10,7)
end
kinds.Stable=function(k) -- barn with a shark-mouth door
 k.plinth(28,22)
 k.add("Barn",V(22,11,16),C(0,6.5,0),shark);k.add("Belly",V(18,5,.4),C(0,4.5,-8.2),rgb(238,242,246))
 k.add("Roof",V(23,1.6,17),C(0,12.8,0),pink);k.fin(0,13.6,2,6)
 k.grin(0,5,-8.5,10);k.eyes(0,10,-8.4,3.2);k.flag(10,13.6,6,6)
end
kinds.Blacksmith=function(k) -- forge with a steaming cappuccino chimney
 k.plinth(24,20)
 k.add("Forge",V(18,10,14),C(0,6,0),lilac);k.add("Roof",V(19,1.4,15),C(0,11.7,0),mint)
 k.cup(5,12.4,3,6);for i=1,3 do k.add("Steam",V(2.2,2.2,2.2),C(5+i*.6,19+i*2.2,3),rgb(250,250,250),nil,Enum.PartType.Ball)end
 k.eyes(-3,7.5,-7.4,3);k.add("Anvil",V(4,2.4,2),C(-6,2.2,-9),rgb(70,72,80),M.Metal);k.add("Banner_TeamCloth",V(3,4,.3),C(5,5,-7.3),team,M.Fabric)
end
kinds.Market=function(k) -- striped stalls selling cups and toast
 k.plinth(30,26)
 for i,x in {-9,0,9}do
  k.add("Counter",V(7,3,5),C(x,2.5,-4),cream)
  for j=0,3 do k.add("Awning",V(7.4,.4,1.4),C(x,7,-6+j*1.4),j%2==0 and pink or rgb(255,255,255))end
  for _,px in {-3.2,3.2}do k.add("Pole",V(.4,6,.4),C(x+px,4,-6.6),brown,M.Wood)end
  if i%2==1 then k.cup(x,4,-4,2.4)else k.add("ToastStack",V(2.4,2.4,1),C(x,5.2,-4),toast)end
 end
 k.add("Shop",V(26,9,8),C(0,5.5,8),mint);k.eyes(0,7.5,3.8,3);k.flag(13,1,10,9)
end
kinds.Chapel=function(k) -- tall toast facade with a cup bell tower
 k.plinth(22,26)
 k.add("Nave",V(14,13,20),C(0,7.5,2),cream);k.add("Roof",V(15,1.4,21),C(0,14.7,2),pink)
 k.add("Crust",V(16,22,2),C(0,12,-8.6),brown);k.add("Toast",V(14,20,2.4),C(0,11.6,-8.6),toast)
 k.eyes(0,15,-10,3.6);k.add("Door",V(4,6,.4),C(0,4,-9.9),pink)
 k.add("Belfry",V(5,6,5),C(0,26,-8.6),mint);k.cup(0,29,-8.6,5);k.flag(0,33,-8.6,5)
end
kinds.Keep=function(k) -- a stout face block with a fin and cup turrets
 k.plinth(26,26)
 k.add("Keep",V(20,20,20),C(0,11,0),pink);k.add("Roof",V(21,1.4,21),C(0,21.7,0),mint)
 k.eyes(0,15,-10.6,5);k.grin(0,7,-10.3,11);k.fin(0,22.4,2,7)
 for _,x in {-10,10}do for _,z in {-10,10}do k.cup(x,22.4,z,4.6)end end
 k.add("Banner_TeamCloth",V(4,6,.3),C(-6,5,-10.4),team,M.Fabric);k.add("Banner_TeamCloth",V(4,6,.3),C(6,5,-10.4),team,M.Fabric)
end
kinds.Outpost=function(k) -- toast palisade ring around a one-eyed lookout
 k.plinth(26,26)
 for i=0,15 do local a=i/16*math.pi*2
  k.add("Stake",V(2.2,6,1.2),C(math.cos(a)*10.5,4,math.sin(a)*10.5)*CFrame.Angles(0,-a,0),i%2==0 and toast or brown)
 end
 k.add("Lookout",V(6,14,6),C(0,8,0),mint);k.add("Deck",V(8,1,8),C(0,15.5,0),pink)
 k.add("BigEye",V(5,5,5),C(0,18.5,-1),rgb(255,255,255),nil,Enum.PartType.Ball);k.add("Pupil",V(2.2,2.2,2.2),C(0,18.2,-3.4),rgb(16,16,20),nil,Enum.PartType.Ball)
 k.flag(3,16,3,6)
end
kinds.Well=function(k) -- a well full of cappuccino foam, with a face on the side
 k.plinth(14,14)
 k.add("Ring",V(10,4,10),C(0,3,0),pink);k.add("Coffee",V(8.4,.4,8.4),C(0,4.9,0),foam);k.add("FoamHeart",V(3,.2,2.4),C(0,5.2,0),rgb(250,236,214))
 for _,x in {-4.4,4.4}do k.add("Post",V(.6,6,.6),C(x,7,0),brown,M.Wood)end
 k.add("Roof",V(11,1,6),C(0,10.5,0),mint);k.eyes(0,3.2,-5.3,2.2);k.flag(0,11,0,4)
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
