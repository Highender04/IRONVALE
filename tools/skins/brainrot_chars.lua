-- Pass 213: the Brainrot Pack's characters (Italian brainrot memes), shared by the unit pack (unit_packs.lua) and the
-- building set (brainrot_buildings.lua). A character is a list of primitives in "head units": origin = head centre,
-- x right, y up, z forward (the caller maps forward to the model's front). Extras dress body parts (feet, back, hips).
local C={}
local rgb=Color3.fromRGB
local M=Enum.Material
local rad=math.rad

-- one primitive -> Part. kind: box | ball (ellipsoid) | cyl (upright cylinder, size = width,height,depth) | wedge
function C.part(kind,size,cf,color,mat)
 local p
 if kind=="wedge"then p=Instance.new("WedgePart")else p=Instance.new("Part")end
 if kind=="cyl"then p.Shape=Enum.PartType.Cylinder;size=Vector3.new(size.Y,math.min(size.X,size.Z),math.min(size.X,size.Z));cf=cf*CFrame.Angles(0,0,rad(90))end
 p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or M.SmoothPlastic
 if kind=="ball"then local m=Instance.new("SpecialMesh");m.MeshType=Enum.MeshType.Sphere;m.Parent=p end
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 return p
end

local function V(x,y,z)return Vector3.new(x,y,z)end
-- d(name,kind,size,pos,color,mat,rot): add one primitive
local function eyes(d,y,z,spread,size,lid)
 for i,s in {-1,1}do
  d("Eye"..i,"ball",V(size,size,size*.7),V(s*spread,y,z),rgb(255,255,255))
  d("Pupil"..i,"ball",V(size*.42,size*.42,size*.2),V(s*spread,y-size*.04,z+size*.34),rgb(18,18,22))
  if lid then d("Brow"..i,"box",V(size*1.1,size*.18,size*.2),V(s*spread,y+size*.6,z+size*.1),lid,nil,CFrame.Angles(0,0,rad(-s*12)))end
 end
end

local K={}
-- Tung Tung Tung Sahur: a wooden log with a wide-eyed face
K.TungTungTungSahur=function(d)
 d("Log","cyl",V(.78,1.25,.78),V(0,.12,0),rgb(196,146,96),M.Wood)
 d("LogTop","cyl",V(.7,.04,.7),V(0,.75,0),rgb(226,186,130),M.Wood)
 eyes(d,.32,.38,.17,.22,rgb(60,40,24))
 d("Mouth","box",V(.36,.05,.06),V(0,-.06,.4),rgb(70,40,26))
 d("Nose","box",V(.08,.16,.08),V(0,.12,.42),rgb(170,120,76),M.Wood)
end
-- Tralalero Tralala: a blue shark
K.TralaleroTralala=function(d)
 d("Shark","ball",V(.8,.82,1.35),V(0,0,.12),rgb(90,140,200))
 d("Belly","ball",V(.62,.42,1.1),V(0,-.24,.2),rgb(236,240,244))
 d("Fin","wedge",V(.08,.5,.5),V(0,.58,-.12),rgb(70,116,180),nil,CFrame.Angles(0,math.pi,0))
 d("Tail","wedge",V(.08,.56,.4),V(0,.18,-.7),rgb(70,116,180),nil,CFrame.Angles(rad(-30),math.pi,0))
 eyes(d,.14,.48,.28,.2)
 d("Teeth","box",V(.42,.08,.05),V(0,-.18,.72),rgb(255,255,255))
 d("Gums","box",V(.46,.04,.05),V(0,-.24,.7),rgb(200,60,70))
end
-- Bombardiro Crocodilo: a crocodile bomber
K.BombardiroCrocodilo=function(d)
 d("Croc","ball",V(.8,.66,.78),V(0,0,0),rgb(76,130,60))
 d("Snout","box",V(.56,.24,.78),V(0,-.12,.62),rgb(86,144,66))
 for i=-2,2 do d("Tooth"..i,"wedge",V(.06,.08,.06),V(i*.1,-.27,.9),rgb(255,255,255),nil,CFrame.Angles(math.pi,0,0))end
 for _,s in {-1,1}do d("Nostril"..s,"box",V(.06,.04,.06),V(s*.12,.01,.98),rgb(30,50,24))end
 eyes(d,.3,.16,.2,.2)
 d("Goggles","box",V(.78,.07,.08),V(0,.3,.3),rgb(110,70,40))
end
-- Ballerina Cappuccina: a cappuccino cup head
K.BallerinaCappuccina=function(d)
 d("Cup","cyl",V(.86,.72,.86),V(0,0,0),rgb(248,246,240))
 d("Foam","cyl",V(.8,.06,.8),V(0,.37,0),rgb(204,160,110))
 d("Heart","box",V(.2,.02,.16),V(0,.41,.05),rgb(250,240,220))
 d("Handle","cyl",V(.12,.32,.32),V(.5,0,0),rgb(248,246,240),nil,CFrame.Angles(rad(90),0,0))
 d("Bun","ball",V(.3,.26,.3),V(0,.55,-.1),rgb(70,44,30))
 eyes(d,.08,.42,.17,.18)
 d("Blush","box",V(.6,.06,.04),V(0,-.08,.44),rgb(250,170,190))
end
-- Brr Brr Patapim: a monkey face in a mossy tree stump with a big nose
K.BrrBrrPatapim=function(d)
 d("Trunk","cyl",V(.84,1.0,.84),V(0,0,0),rgb(110,84,52),M.Wood)
 d("Moss","ball",V(1.0,.42,1.0),V(0,.52,0),rgb(80,140,60),M.Grass)
 d("Face","ball",V(.62,.56,.2),V(0,.02,.38),rgb(220,170,130))
 d("Nose","ball",V(.3,.26,.26),V(0,-.04,.54),rgb(230,140,120))
 eyes(d,.18,.48,.15,.16)
end
-- Chimpanzini Bananini: a chimp peeking out of a peeled banana
K.ChimpanziniBananini=function(d)
 d("Chimp","ball",V(.72,.72,.66),V(0,0,0),rgb(110,76,50))
 d("Muzzle","ball",V(.5,.36,.26),V(0,-.12,.3),rgb(220,180,140))
 for i=0,3 do local a=rad(i*90+45)
  d("Peel"..i,"box",V(.26,.8,.08),V(math.sin(a)*.4,-.16,math.cos(a)*.4),rgb(250,220,70),nil,CFrame.Angles(0,a,0)*CFrame.Angles(rad(-14),0,0))end
 d("Stem","box",V(.12,.2,.12),V(0,.48,0),rgb(110,84,40))
 eyes(d,.14,.3,.14,.16)
end
-- Lirili Larila: a cactus elephant
K.LiriliLarila=function(d)
 d("Cactus","ball",V(.76,.84,.72),V(0,.04,0),rgb(90,160,80))
 d("Trunk","cyl",V(.18,.5,.18),V(0,-.32,.36),rgb(90,160,80),nil,CFrame.Angles(rad(-20),0,0))
 for _,s in {-1,1}do d("Ear"..s,"ball",V(.08,.5,.42),V(s*.42,.08,0),rgb(110,180,96))end
 for i,q in {{-.2,.4},{.2,.4},{0,.5},{-.3,.1},{.3,.1}}do d("Spine"..i,"box",V(.03,.12,.03),V(q[1],q[2],.22),rgb(250,250,230))end
 eyes(d,.16,.32,.16,.16)
end
-- Cappuccino Assassino: a coffee cup ninja
K.CappuccinoAssassino=function(d)
 d("Cup","cyl",V(.82,.74,.82),V(0,0,0),rgb(236,232,226))
 d("Coffee","cyl",V(.76,.06,.76),V(0,.38,0),rgb(110,70,40))
 d("Mask","cyl",V(.86,.22,.86),V(0,.1,0),rgb(26,26,30))
 for _,s in {-1,1}do d("MaskTail"..s,"box",V(.06,.06,.36),V(s*.1,.12,-.56),rgb(26,26,30),nil,CFrame.Angles(rad(-20),rad(s*12),0))end
 d("EyeSlit","box",V(.56,.07,.04),V(0,.12,.44),rgb(255,255,255))
 for _,s in {-1,1}do d("Pupil"..s,"box",V(.08,.07,.03),V(s*.13,.12,.46),rgb(18,18,22))end
end
-- Trippi Troppi: a shrimp with a cat face
K.TrippiTroppi=function(d)
 for i=0,3 do d("Shell"..i,"ball",V(.7-i*.1,.34,.5-i*.05),V(0,.2-i*.26,-i*.12),rgb(250,140,110))end
 d("Face","ball",V(.6,.5,.3),V(0,.18,.28),rgb(250,200,170))
 for _,s in {-1,1}do d("CatEar"..s,"wedge",V(.16,.22,.12),V(s*.2,.5,.2),rgb(250,140,110))
  for j,a in {-8,8}do d("Whisker"..s..j,"box",V(.3,.02,.02),V(s*.32,.06+j*.02,.42),rgb(60,40,40),nil,CFrame.Angles(0,0,rad(s*a)))end end
 for _,s in {-1,1}do d("Antenna"..s,"box",V(.03,.5,.03),V(s*.08,.6,.3),rgb(220,90,70),nil,CFrame.Angles(rad(30),0,rad(s*20)))end
 eyes(d,.22,.42,.13,.15)
end
-- Boneca Ambalabu: a frog head wearing a tyre
K.BonecaAmbalabu=function(d)
 d("Frog","ball",V(.9,.6,.78),V(0,.06,0),rgb(110,170,70))
 eyes(d,.38,.18,.22,.24)
 d("Mouth","box",V(.6,.05,.05),V(0,-.08,.38),rgb(50,80,30))
 for i=0,7 do local a=rad(i*45);d("Tyre"..i,"box",V(.34,.26,.18),V(math.sin(a)*.55,-.3,math.cos(a)*.55),rgb(36,36,40),nil,CFrame.Angles(0,a,0))end
end
-- Frigo Camelo: a camel head on a fridge
K.FrigoCamelo=function(d)
 d("Fridge","box",V(.72,.66,.6),V(0,-.12,0),rgb(236,240,246),M.Metal)
 d("FridgeLine","box",V(.74,.03,.62),V(0,-.02,0),rgb(150,156,166))
 d("FridgeHandle","box",V(.05,.24,.05),V(.28,-.2,.32),rgb(150,156,166),M.Metal)
 d("Camel","ball",V(.5,.42,.66),V(0,.38,.12),rgb(200,160,100))
 d("Snout","ball",V(.36,.26,.3),V(0,.32,.44),rgb(220,184,130))
 for _,s in {-1,1}do d("Ear"..s,"ball",V(.12,.16,.08),V(s*.2,.6,0),rgb(200,160,100))end
 eyes(d,.48,.3,.14,.13)
end
-- La Vaca Saturno Saturnita: a cow with a Saturn ring
K.LaVacaSaturnoSaturnita=function(d)
 d("Cow","ball",V(.76,.7,.72),V(0,0,0),rgb(250,250,246))
 d("Spot","ball",V(.3,.26,.1),V(-.2,.18,.3),rgb(30,30,34))
 d("Spot2","ball",V(.24,.2,.1),V(.3,-.04,.22),rgb(30,30,34))
 d("Snout","ball",V(.5,.3,.22),V(0,-.18,.34),rgb(250,170,180))
 for _,s in {-1,1}do d("Horn"..s,"box",V(.08,.22,.08),V(s*.24,.42,0),rgb(240,230,200),nil,CFrame.Angles(0,0,rad(-s*25)))end
 d("Ring","cyl",V(1.5,.04,1.5),V(0,.02,0),rgb(230,190,120),nil,CFrame.Angles(rad(12),0,rad(-10)))
 eyes(d,.14,.32,.16,.16)
end
-- Bombombini Gusini: a goose fighter jet
K.BombombiniGusini=function(d)
 d("Goose","ball",V(.62,.66,.66),V(0,0,0),rgb(250,250,250))
 d("Beak","wedge",V(.3,.16,.36),V(0,-.06,.42),rgb(250,150,40),nil,CFrame.Angles(0,0,0))
 d("Helmet","ball",V(.66,.36,.66),V(0,.24,-.04),rgb(110,120,90))
 d("Visor","box",V(.5,.1,.05),V(0,.18,.3),rgb(60,160,220),M.Glass)
 eyes(d,.06,.3,.15,.14)
end
-- Glorbo Fruttodrillo: a watermelon crocodile
K.GlorboFruttodrillo=function(d)
 d("Melon","ball",V(.86,.74,.86),V(0,0,0),rgb(60,140,60))
 for _,x in {-.24,0,.24}do d("Stripe"..x,"ball",V(.1,.75,.84),V(x,0,0),rgb(30,90,40))end
 d("Snout","box",V(.5,.2,.48),V(0,-.12,.58),rgb(60,140,60))
 d("Flesh","box",V(.44,.06,.44),V(0,-.24,.58),rgb(240,70,80))
 eyes(d,.32,.24,.18,.18)
end
-- Bobritto Bandito: a beaver gangster in a fedora
K.BobrittoBandito=function(d)
 d("Beaver","ball",V(.74,.72,.7),V(0,0,0),rgb(140,92,56))
 d("Muzzle","ball",V(.42,.3,.24),V(0,-.12,.3),rgb(210,170,130))
 d("Teeth","box",V(.14,.14,.04),V(0,-.26,.4),rgb(255,250,230))
 d("Brim","cyl",V(.9,.04,.9),V(0,.34,0),rgb(40,40,44))
 d("Crown","cyl",V(.56,.24,.56),V(0,.46,0),rgb(40,40,44))
 d("Band","cyl",V(.58,.06,.58),V(0,.38,0),rgb(170,30,40))
 eyes(d,.12,.32,.15,.14)
end
-- Burbaloni Lulilolli: a capybara in a coconut
K.BurbaloniLulilolli=function(d)
 d("Coconut","ball",V(.9,.62,.9),V(0,-.18,0),rgb(110,76,46))
 d("CoconutRim","cyl",V(.86,.04,.86),V(0,.08,0),rgb(250,246,230))
 d("Capy","ball",V(.56,.5,.62),V(0,.24,.06),rgb(170,120,80))
 d("CapyNose","box",V(.3,.18,.1),V(0,.2,.36),rgb(110,76,50))
 for _,s in {-1,1}do d("Ear"..s,"ball",V(.1,.1,.06),V(s*.2,.5,0),rgb(140,96,60))end
 eyes(d,.34,.3,.14,.12)
end

-- extras: x(key,name,kind,size,pos,color,mat,rot) where size/pos are in head units relative to that body part's centre
local X={}
X.TralaleroTralala=function(x)-- the sneakers
 for _,f in {"LFoot","RFoot"}do
  x(f,"Sneaker","box",V(.36,.2,.56),V(0,-.02,.08),rgb(70,140,230))
  x(f,"Sole","box",V(.38,.08,.58),V(0,-.14,.08),rgb(255,255,255))
 end
end
local function wings(x,col,mark)
 for _,s in {-1,1}do
  x("Torso","Wing","box",V(1.1,.14,.55),V(s*.75,.1,-.3),col,nil,CFrame.Angles(0,0,rad(s*10)))
  x("Torso","Roundel","cyl",V(.26,.16,.26),V(s*1.0,.14,-.3),mark,nil,CFrame.Angles(0,0,rad(s*10)))
 end
 x("Torso","Tailfin","wedge",V(.06,.4,.3),V(0,.3,-.5),col,nil,CFrame.Angles(0,math.pi,0))
end
X.BombardiroCrocodilo=function(x)wings(x,rgb(120,130,100),rgb(200,40,40))end
X.BombombiniGusini=function(x)wings(x,rgb(150,160,170),rgb(60,120,220))end
X.BallerinaCappuccina=function(x)x("Pelvis","Tutu","cyl",V(1.3,.16,1.3),V(0,.1,0),rgb(250,170,200))end
X.CappuccinoAssassino=function(x)x("Torso","Katana","box",V(.06,1.1,.06),V(.1,.1,-.4),rgb(220,224,230),M.Metal,CFrame.Angles(0,0,rad(35)))end
X.TungTungTungSahur=function(x)x("RHand","Bat","cyl",V(.16,.9,.16),V(0,.45,0),rgb(196,146,96),M.Wood)end

-- d(name,kind,sizeHU,posHU,color,mat,rot) for character 'name'
function C.draw(name,d)K[name](d)end
function C.extras(name,x)if X[name]then X[name](x)end end
C.Names={}for n in K do C.Names[#C.Names+1]=n end
-- unit type -> character, and building type -> character (the pack's cast)
C.Units={King="BombardiroCrocodilo",Swordsman="TralaleroTralala",Builder="TungTungTungSahur",Spearman="LiriliLarila",
 Bowman="ChimpanziniBananini",Shieldman="BrrBrrPatapim",Halberdier="TrippiTroppi",Crossbowman="BonecaAmbalabu",
 Longbowman="CappuccinoAssassino",Knight="LaVacaSaturnoSaturnita",LightCavalry="BombombiniGusini",MountedArcher="GlorboFruttodrillo",
 Scout="FrigoCamelo",Repairman="BobrittoBandito",Surgeon="BallerinaCappuccina",Commander="BurbaloniLulilolli"}
C.Buildings={Castle="TungTungTungSahur",House="BrrBrrPatapim",Barracks="TralaleroTralala",Farm="ChimpanziniBananini",
 Watchtower="BombardiroCrocodilo",ArcheryRange="TrippiTroppi",Stable="LaVacaSaturnoSaturnita",Blacksmith="BobrittoBandito",
 Market="FrigoCamelo",Chapel="BallerinaCappuccina",Keep="CappuccinoAssassino",Outpost="BombombiniGusini",Well="BonecaAmbalabu"}
return C
