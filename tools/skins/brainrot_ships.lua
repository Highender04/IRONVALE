-- Builds the Brainrot ship skins into ReplicatedStorage.RTS.StudSkins190 as StudVoxel_Brainrot<ShipKind>.
-- RTSSkinView189 (swapShip) fits each model to the ship's own footprint, welds it to the hull root and recolours every
-- "TeamCloth" part. Front (bow) = -Z. Blocky takes on brainrot meme characters as boats.
-- Run in Studio (Edit): require(<module with this source>).buildAll()   (or .build("Destroyer"))
-- Studio content: the owner saves the place to keep it.
local B={}
local rgb=Color3.fromRGB
local M=Enum.Material
local C,V=CFrame.new,Vector3.new
local ball=Enum.PartType.Ball
local white,black,team=rgb(250,250,246),rgb(16,16,20),rgb(56,88,123)
local shark,yellow,wood,cream=rgb(120,150,180),rgb(255,220,70),rgb(176,128,80),rgb(246,242,232)

local function kit(m)
 local k={}
 function k.add(name,size,cf,color,material,shape)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or M.SmoothPlastic
  if shape then p.Shape=shape end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Parent=m;return p
 end
 function k.eyes(x,y,z,s,iris) -- pair on a face at z (front = -Z)
  for _,side in {-1,1}do
   k.add("EyeWhite",V(s,s,s),C(x+side*s*.62,y,z),white,nil,ball)
   if iris then k.add("Iris",V(s*.55,s*.55,s*.55),C(x+side*s*.62,y,z-s*.28),iris,nil,ball)end
   k.add("Pupil",V(s*.36,s*.36,s*.36),C(x+side*s*.5,y-s*.05,z-s*.42),black,nil,ball)
  end
 end
 function k.brows(x,y,z,s)for _,side in {-1,1}do k.add("Brow",V(s*1.1,s*.2,.3),C(x+side*s*.62,y,z)*CFrame.Angles(0,0,math.rad(side*16)),rgb(40,26,20))end end
 function k.shades(x,y,z,s)
  for _,side in {-1,1}do k.add("Shade",V(s*1.2,s*.7,.4),C(x+side*s*.7,y,z),black)end
  k.add("ShadeBridge",V(s*2.9,s*.16,.42),C(x,y+s*.24,z),rgb(255,206,60),M.Metal)
 end
 function k.teeth(x,y,z,w,n)for i=1,n do k.add("Tooth",V(w/n*.6,w*.12,.3),C(x-w/2+(i-.5)*w/n,y,z),white)end end
 function k.flag(x,y,z,s)
  k.add("FlagPole",V(s*.08,s,s*.08),C(x,y+s/2,z),rgb(70,60,50),M.Wood)
  k.add("Flag_TeamCloth",V(s*.04,s*.4,s*.6),C(x,y+s*.78,z+s*.3),team,M.Fabric)
 end
 function k.sneaker(x,y,z,s,color,yaw)
  local f=C(x,y,z)*CFrame.Angles(0,yaw or 0,0)
  k.add("Sole",V(s*.8,s*.25,s*1.5),f*C(0,s*.125,-s*.2),white)
  k.add("Sneaker",V(s*.75,s*.55,s*1.05),f*C(0,s*.5,0),color)
  k.add("Toe",V(s*.7,s*.35,s*.4),f*C(0,s*.42,-s*.75),white)
  for i=0,1 do k.add("Lace",V(s*.6,s*.08,s*.1),f*C(0,s*.6+i*s*.12,-s*.53+i*s*.12),white)end
 end
 return k
end

local kinds={}
kinds.FishingBoat=function(k) -- Tralalero Tralala: a shark boat on blue sneakers
 k.add("Hull",V(6,3,16),C(0,1.5,0),shark);k.add("Belly",V(5.6,1.2,14),C(0,.4,-.5),white)
 k.add("Snout",V(5,2.4,3),C(0,1.6,-9),shark);k.add("Mouth",V(4.4,.5,.3),C(0,1,-10.6),rgb(150,30,44));k.teeth(0,1.3,-10.7,4,5)
 k.eyes(0,2.6,-10.6,1.2)
 k.add("Fin",V(.6,4,3.4),C(0,5,1),rgb(96,124,156));k.add("Tail",V(.6,4,2.4),C(0,3,8.6)*CFrame.Angles(math.rad(25),0,0),rgb(96,124,156))
 for _,x in {-1,1}do k.sneaker(x*3.6,0,1,2.4,rgb(60,140,240),x*math.rad(90))end
 k.flag(0,3,5,4)
end
kinds.RiverScout=function(k) -- Cappuccino Assassino: a ninja coffee-cup canoe
 k.add("Hull",V(5,2.6,16),C(0,1.3,0),cream);k.add("Foam",V(4.4,.4,15),C(0,2.7,0),rgb(196,150,104))
 k.add("Bow",V(4,2,2.4),C(0,1.6,-9),cream);k.add("Band",V(5.2,.6,16.2),C(0,1.8,0),rgb(30,34,48))
 k.add("BandPlate",V(2,.6,.3),C(0,1.8,-10.3),rgb(190,196,206),M.Metal)
 k.eyes(0,2.4,-10.3,1);k.brows(0,3.4,-10.3,1)
 for _,x in {-1,1}do k.add("Katana",V(.3,7,.3),C(x*.8,6,0)*CFrame.Angles(0,0,math.rad(x*18)),rgb(200,206,216),M.Metal);k.add("Hilt",V(.5,1.4,.5),C(x*.35,3.4,0)*CFrame.Angles(0,0,math.rad(x*18)),black)end
 k.flag(0,2.9,6,4)
end
kinds.ArrowGalley=function(k) -- Chimpanzini Bananini: a banana boat with a chimp at the bow
 k.add("Hull",V(6,2.6,12),C(0,1.3,0),yellow)
 for _,s in {-1,1}do k.add("HullTip",V(5,2.4,4),C(0,2.4,s*7.2)*CFrame.Angles(math.rad(-s*20),0,0),yellow);k.add("Tip",V(1.6,1.6,1.6),C(0,4,s*9.2),rgb(90,70,30))end
 k.add("Deck",V(5.2,.3,11),C(0,2.7,0),rgb(250,240,200))
 k.add("Chimp",V(4,4,3),C(0,4.8,-4.6),rgb(84,140,60));k.add("Muzzle",V(2.4,1.2,.4),C(0,3.8,-6.2),rgb(170,200,130))
 k.eyes(0,5.6,-6.2,1.1)
 for i=-1,1 do k.add("Shield_TeamCloth",V(.3,1.6,1.6),C(-3.1,3,i*3),team,M.Fabric);k.add("Shield_TeamCloth",V(.3,1.6,1.6),C(3.1,3,i*3),team,M.Fabric)end
 k.flag(0,2.8,3,6)
end
kinds.FireBarge=function(k) -- Tung Tung Tung Sahur: a log raft with a giant log standing on deck
 for i=-2,2 do k.add("RaftLog",V(1.4,1.4,16),C(i*1.45,.7,0),wood,M.Wood)end
 k.add("CrossBeam",V(7.6,.4,1),C(0,1.5,-5),rgb(140,98,60),M.Wood);k.add("CrossBeam",V(7.6,.4,1),C(0,1.5,5),rgb(140,98,60),M.Wood)
 k.add("BigLog",V(3.6,7,3.6),C(0,5,0),wood,M.Wood);k.add("LogTop",V(3,.2,3),C(0,8.6,0),rgb(220,176,116))
 k.add("EyeWhite",V(1.3,1.3,1.3),C(-.75,6.4,-1.8),white,nil,ball);k.add("EyeWhite",V(1.3,1.3,1.3),C(.75,6.4,-1.8),white,nil,ball)
 k.add("Pupil",V(.4,.4,.4),C(-.75,6.4,-2.45),black,nil,ball);k.add("Pupil",V(.4,.4,.4),C(.75,6.4,-2.45),black,nil,ball)
 k.brows(0,7.3,-1.85,1.1);k.add("Mouth",V(2.2,.5,.3),C(0,4.9,-1.85),rgb(110,24,34))
 k.add("Bat",V(.7,7,.7),C(2.8,6,-1)*CFrame.Angles(0,0,math.rad(-25)),rgb(214,170,110),M.Wood)
 k.flag(-2.4,1.4,5,5)
end
kinds.Ferry=function(k) -- Ta Ta Ta Sahur: a teapot boat, the spout is the bow
 k.add("Pot",V(7,4,14),C(0,2,0),cream);k.add("PotBand",V(7.2,.6,14.2),C(0,1.2,0),rgb(70,110,200))
 k.add("Lid",V(4,1,6),C(0,4.5,1),cream);k.add("Knob",V(1.2,1,1.2),C(0,5.4,1),rgb(70,110,200))
 k.add("Spout",V(1.4,1.4,5),C(0,3.6,-8.6)*CFrame.Angles(math.rad(25),0,0),cream);k.add("Handle",V(1,3.4,2.6),C(0,3,8.2),cream)
 for i=1,3 do k.add("Steam",V(1.2,1.2,1.2),C(0,5+i*1.2,-11-i*.3),white,nil,ball)end
 k.eyes(0,2.8,-7.1,1.4,rgb(60,130,230))
 k.flag(2.6,4,4,4)
end
kinds.PatrolShip=function(k) -- Orcalero Orcala: an orca ship, its dorsal fin is the sail
 k.add("Hull",V(8,4,20),C(0,2,0),rgb(26,28,36));k.add("Belly",V(7.6,1.4,18),C(0,.5,-.5),white)
 k.add("Head",V(7,3.6,4),C(0,2.4,-11.6),rgb(26,28,36));k.add("Chin",V(6,1,.3),C(0,1,-13.65),white)
 for _,x in {-1,1}do k.add("Patch",V(1.8,1,.3),C(x*2,3.4,-13.65),white)end
 k.eyes(0,2.6,-13.7,1.2)
 k.add("DorsalFin",V(.8,9,6),C(0,8.4,0)*CFrame.Angles(math.rad(-12),0,0),rgb(26,28,36))
 k.add("Tail",V(6,.6,2.6),C(0,2.6,11),rgb(26,28,36))
 for _,x in {-1,1}do k.sneaker(x*4.6,0,-3,3,white,x*math.rad(90))end
 k.flag(0,4,8,6)
end
kinds.Destroyer=function(k) -- Bombardino Crocodilo: a crocodile bomber ship with wings and propellers
 k.add("Hull",V(9,4,24),C(0,2,0),rgb(70,130,60));k.add("Belly",V(8.6,1,22),C(0,.5,0),rgb(200,206,150))
 k.add("CrocHead",V(7,4,5),C(0,3,-14),rgb(70,130,60));k.add("Snout",V(5,2.2,6),C(0,2,-19),rgb(84,148,70))
 for i=0,3 do for _,x in {-1,1}do k.add("Tooth",V(.3,.8,.5),C(x*2.4,.7,-17+i*-1.3),white)end end
 k.eyes(0,5.6,-15.6,1.6)
 k.add("Wing",V(14,.5,5),C(0,4.6,-1),rgb(110,120,80))
 for _,x in {-1,1}do k.add("Engine",V(2,2,3),C(x*5.5,3.8,-3),rgb(80,86,70),M.Metal);k.add("Blade",V(.3,3.6,.2),C(x*5.5,3.8,-4.7)*CFrame.Angles(0,0,math.rad(30)),rgb(150,150,156),M.Metal)end
 k.add("TailFin",V(.6,5,4),C(0,6.5,10.5),rgb(110,120,80))
 k.flag(0,4,6,7)
end
kinds.Cruiser=function(k) -- La Vaca Saturno Saturnita: a cow-spotted ship ringed like Saturn
 k.add("Hull",V(10,5,26),C(0,2.5,0),white)
 for _,d in {{-5.05,2.8,-6},{5.05,3,2},{-5.05,2.4,7},{5.05,2.6,-8}}do k.add("Spot",V(.3,2.4,3.4),C(d[1],d[2],d[3]),black)end
 k.add("CowHead",V(7,5,5),C(0,4,-15),white);k.add("Nose",V(5,2,.6),C(0,2.6,-17.7),rgb(240,160,170))
 for _,x in {-1,1}do k.add("Horn",V(.8,2.4,.8),C(x*2.6,7.4,-15)*CFrame.Angles(0,0,math.rad(-x*20)),rgb(240,226,190))end
 k.eyes(0,5,-17.6,1.5)
 k.add("Planet",V(9,9,9),C(0,9.5,2),rgb(232,180,90),nil,ball)
 k.add("Ring",V(.4,17,17),C(0,9.5,2)*CFrame.Angles(0,0,math.rad(90))*CFrame.Angles(math.rad(14),0,0),rgb(214,150,70),nil,Enum.PartType.Cylinder)
 k.flag(0,5,10,7)
end
kinds.Battleship=function(k) -- Tralalero's giant sneaker: a sneaker battleship with a shark captain
 k.add("Sole",V(11,2,30),C(0,1,0),white);k.add("Upper",V(10,6,20),C(0,5,4),rgb(60,140,240))
 k.add("Toe",V(9.6,4,9),C(0,3.8,-10),white)
 for i=0,3 do k.add("Lace",V(8,.6,1),C(0,8.2-i*.4,-4+i*3),white)end
 k.add("Collar",V(10.4,1.4,5),C(0,8.4,11),rgb(40,90,180))
 for _,z in {-2,6}do for _,x in {-1,1}do k.add("Cannon",V(1,1,4),C(x*5.4,4,z)*CFrame.Angles(0,math.rad(x*90),0),rgb(50,52,58),M.Metal)end end
 k.add("SharkHead",V(5,4.4,5.6),C(0,10.4,4),shark);k.add("SharkMouth",V(3.6,.6,.3),C(0,9.4,1.15),rgb(150,30,44));k.teeth(0,9.8,1.05,3.6,5)
 k.add("SharkFin",V(.6,3.4,2.8),C(0,14.2,4.6),rgb(96,124,156));k.eyes(0,11.4,1.1,1.1)
 k.eyes(0,5,-14.6,1.8)
 k.flag(0,8,14,8)
end
kinds.AdmiralShip=function(k) -- Glorbo Fruttodrillo: a watermelon ship with a crocodile figurehead
 k.add("Rind",V(10,4,26),C(0,2,0),rgb(60,140,60))
 for z=-10,10,5 do k.add("Stripe",V(10.2,4.1,1.2),C(0,2,z),rgb(40,100,40))end
 k.add("White",V(9.4,.4,25),C(0,4.1,0),rgb(220,240,200));k.add("Flesh",V(8.8,1,24),C(0,4.6,0),rgb(232,64,80))
 for _,d in {{-2,-6},{2,-2},{-2,3},{2,7},{0,9}}do k.add("Seed",V(.6,.3,1),C(d[1],5.2,d[2]),black)end
 k.add("CrocHead",V(6,4,5),C(0,5,-15),rgb(84,148,70));k.add("Snout",V(4,2,5),C(0,4,-19),rgb(110,170,80))
 for i=0,2 do for _,x in {-1,1}do k.add("Tooth",V(.3,.7,.5),C(x*1.9,2.8,-17.5-i*1.3),white)end end
 k.eyes(0,7.6,-16.6,1.5)
 k.flag(0,5,6,9)
end
B.Kinds={"FishingBoat","RiverScout","ArrowGalley","FireBarge","Ferry","PatrolShip","Destroyer","Cruiser","Battleship","AdmiralShip"}

function B.build(kind)
 local skins=game.ReplicatedStorage.RTS:FindFirstChild("StudSkins190");assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local m=Instance.new("Model");m.Name="StudVoxel_Brainrot"..kind
 kinds[kind](kit(m))
 m.PrimaryPart=m:FindFirstChildWhichIsA("BasePart")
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
