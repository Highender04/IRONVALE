-- Pet models in the stud-voxel style, built from blocks on the client (no Studio assets needed).
-- Every pet faces -Z like the unit art, stands on y=0 and is about 2 studs tall. Rarity only changes colours and effects:
-- Rare = second coat + ribbon collar, Epic = third coat + gold collar + sparkles, Legendary = gold-trim coat + crown + glow.
local A={}
local rgb=Color3.fromRGB
local V3=Vector3.new
-- coats per species: {Common, Rare, Epic, Legendary}; each coat names the colours its blocks use
local COATS={
 Hen={{Body=rgb(236,232,222),Accent=rgb(214,64,52),Beak=rgb(240,180,60),Legs=rgb(232,146,60)},
  {Body=rgb(176,112,64),Accent=rgb(214,64,52),Beak=rgb(240,180,60),Legs=rgb(232,146,60)},
  {Body=rgb(52,58,70),Accent=rgb(80,170,200),Beak=rgb(240,200,80),Legs=rgb(240,200,80)},
  {Body=rgb(248,226,150),Accent=rgb(230,90,60),Beak=rgb(255,210,90),Legs=rgb(255,190,80)}},
 Beaver={{Body=rgb(132,88,56),Accent=rgb(74,54,40),Beak=rgb(244,240,226),Legs=rgb(90,62,42)},
  {Body=rgb(176,140,96),Accent=rgb(110,82,56),Beak=rgb(244,240,226),Legs=rgb(120,90,60)},
  {Body=rgb(70,76,96),Accent=rgb(40,44,58),Beak=rgb(244,240,226),Legs=rgb(50,54,70)},
  {Body=rgb(196,150,80),Accent=rgb(120,84,40),Beak=rgb(255,250,236),Legs=rgb(140,100,50)}},
 Owl={{Body=rgb(140,104,72),Accent=rgb(206,182,146),Beak=rgb(236,150,50),Legs=rgb(236,150,50)},
  {Body=rgb(232,234,238),Accent=rgb(200,206,214),Beak=rgb(60,60,66),Legs=rgb(150,150,156)},
  {Body=rgb(70,64,110),Accent=rgb(150,140,210),Beak=rgb(240,200,80),Legs=rgb(240,200,80)},
  {Body=rgb(214,170,90),Accent=rgb(250,230,170),Beak=rgb(255,200,80),Legs=rgb(255,200,80)}},
 Piglet={{Body=rgb(240,170,176),Accent=rgb(222,130,140),Beak=rgb(214,110,124),Legs=rgb(222,130,140)},
  {Body=rgb(120,84,70),Accent=rgb(90,62,52),Beak=rgb(70,48,40),Legs=rgb(90,62,52)},
  {Body=rgb(250,228,236),Accent=rgb(90,60,70),Beak=rgb(230,150,170),Legs=rgb(90,60,70)},
  {Body=rgb(250,214,170),Accent=rgb(230,170,110),Beak=rgb(220,140,110),Legs=rgb(230,170,110)}},
 Fox={{Body=rgb(222,116,48),Accent=rgb(246,240,230),Beak=rgb(40,34,32),Legs=rgb(52,40,36)},
  {Body=rgb(226,232,240),Accent=rgb(250,252,255),Beak=rgb(50,50,60),Legs=rgb(160,170,186)},
  {Body=rgb(70,70,80),Accent=rgb(200,200,210),Beak=rgb(30,30,34),Legs=rgb(30,30,34)},
  {Body=rgb(236,170,60),Accent=rgb(255,246,214),Beak=rgb(60,40,30),Legs=rgb(120,70,30)}},
 Ram={{Body=rgb(238,234,222),Accent=rgb(70,60,56),Beak=rgb(196,164,112),Legs=rgb(70,60,56)},
  {Body=rgb(58,54,56),Accent=rgb(30,28,30),Beak=rgb(196,164,112),Legs=rgb(30,28,30)},
  {Body=rgb(214,200,236),Accent=rgb(90,80,110),Beak=rgb(230,214,170),Legs=rgb(90,80,110)},
  {Body=rgb(250,240,214),Accent=rgb(110,90,70),Beak=rgb(240,200,90),Legs=rgb(110,90,70)}},
 Tortoise={{Body=rgb(96,140,72),Accent=rgb(140,104,62),Beak=rgb(200,190,120),Legs=rgb(120,160,90)},
  {Body=rgb(70,110,130),Accent=rgb(170,140,90),Beak=rgb(210,200,140),Legs=rgb(100,140,150)},
  {Body=rgb(90,70,120),Accent=rgb(230,200,110),Beak=rgb(230,210,150),Legs=rgb(120,100,150)},
  {Body=rgb(214,176,90),Accent=rgb(250,230,160),Beak=rgb(255,220,140),Legs=rgb(200,170,100)}},
 Hawk={{Body=rgb(120,84,54),Accent=rgb(236,226,206),Beak=rgb(240,190,60),Legs=rgb(240,190,60)},
  {Body=rgb(70,74,86),Accent=rgb(214,220,230),Beak=rgb(240,190,60),Legs=rgb(240,190,60)},
  {Body=rgb(150,40,46),Accent=rgb(240,200,110),Beak=rgb(255,210,90),Legs=rgb(255,210,90)},
  {Body=rgb(232,196,96),Accent=rgb(255,246,214),Beak=rgb(255,220,110),Legs=rgb(255,220,110)}},
 Cat={{Body=rgb(226,150,70),Accent=rgb(246,236,220),Beak=rgb(236,140,150),Legs=rgb(246,236,220)},
  {Body=rgb(60,60,68),Accent=rgb(236,236,240),Beak=rgb(236,140,150),Legs=rgb(236,236,240)},
  {Body=rgb(190,196,210),Accent=rgb(110,120,150),Beak=rgb(236,140,170),Legs=rgb(110,120,150)},
  {Body=rgb(250,226,170),Accent=rgb(230,180,90),Beak=rgb(240,150,150),Legs=rgb(230,180,90)}},
 Dragonling={{Body=rgb(70,150,90),Accent=rgb(230,210,120),Beak=rgb(250,240,220),Legs=rgb(50,110,70)},
  {Body=rgb(60,110,190),Accent=rgb(180,220,250),Beak=rgb(250,240,220),Legs=rgb(40,80,150)},
  {Body=rgb(170,50,60),Accent=rgb(250,170,70),Beak=rgb(250,240,220),Legs=rgb(120,30,40)},
  {Body=rgb(240,200,90),Accent=rgb(255,120,60),Beak=rgb(255,250,230),Legs=rgb(200,150,60)}},
}
local EYE,PUPIL=rgb(250,250,250),rgb(28,26,30)
-- blocks per species: {name, size, centre, colour key}; colour keys index the coat, or "Eye"/"Pupil"
local SHAPES={
 Hen={{"Body",V3(1.3,1.1,1.5),V3(0,1.05,0),"Body"},{"Head",V3(.9,.9,.9),V3(0,1.75,-.7),"Body"},{"Comb",V3(.2,.4,.6),V3(0,2.35,-.7),"Accent"},
  {"Beak",V3(.4,.25,.35),V3(0,1.7,-1.3),"Beak"},{"Wattle",V3(.2,.3,.15),V3(0,1.42,-1.2),"Accent"},{"WingL",V3(.2,.7,1),V3(-.75,1.1,0),"Body"},{"WingR",V3(.2,.7,1),V3(.75,1.1,0),"Body"},
  {"Tail",V3(.8,.7,.35),V3(0,1.55,.85),"Body"},{"LegL",V3(.2,.5,.2),V3(-.3,.25,0),"Legs"},{"LegR",V3(.2,.5,.2),V3(.3,.25,0),"Legs"},
  {"EyeL",V3(.05,.2,.2),V3(-.46,1.85,-.85),"Pupil"},{"EyeR",V3(.05,.2,.2),V3(.46,1.85,-.85),"Pupil"}},
 Beaver={{"Body",V3(1.3,1.1,1.7),V3(0,.75,0),"Body"},{"Head",V3(1,.9,.9),V3(0,1.25,-1),"Body"},{"Nose",V3(.3,.2,.15),V3(0,1.35,-1.5),"Legs"},
  {"Teeth",V3(.3,.25,.1),V3(0,1,-1.47),"Beak"},{"EarL",V3(.25,.25,.15),V3(-.4,1.75,-.9),"Accent"},{"EarR",V3(.25,.25,.15),V3(.4,1.75,-.9),"Accent"},
  {"Tail",V3(.9,.2,1.1),V3(0,.3,1.35),"Accent"},{"LegFL",V3(.3,.3,.3),V3(-.45,.15,-.55),"Legs"},{"LegFR",V3(.3,.3,.3),V3(.45,.15,-.55),"Legs"},
  {"LegBL",V3(.3,.3,.3),V3(-.45,.15,.55),"Legs"},{"LegBR",V3(.3,.3,.3),V3(.45,.15,.55),"Legs"},
  {"EyeL",V3(.2,.2,.05),V3(-.28,1.5,-1.46),"Pupil"},{"EyeR",V3(.2,.2,.05),V3(.28,1.5,-1.46),"Pupil"}},
 Owl={{"Body",V3(1.3,1.5,1.2),V3(0,1,0),"Body"},{"Belly",V3(.9,1,.1),V3(0,.95,-.61),"Accent"},{"Head",V3(1.4,1,1.2),V3(0,2.2,0),"Body"},
  {"EyeL",V3(.45,.45,.1),V3(-.34,2.25,-.62),"Eye"},{"EyeR",V3(.45,.45,.1),V3(.34,2.25,-.62),"Eye"},{"PupilL",V3(.2,.2,.05),V3(-.34,2.25,-.69),"Pupil"},{"PupilR",V3(.2,.2,.05),V3(.34,2.25,-.69),"Pupil"},
  {"Beak",V3(.2,.3,.2),V3(0,1.95,-.68),"Beak"},{"TuftL",V3(.25,.35,.25),V3(-.55,2.85,0),"Body"},{"TuftR",V3(.25,.35,.25),V3(.55,2.85,0),"Body"},
  {"WingL",V3(.2,1.1,.9),V3(-.75,1.1,.05),"Body"},{"WingR",V3(.2,1.1,.9),V3(.75,1.1,.05),"Body"},{"FootL",V3(.35,.15,.35),V3(-.3,.08,-.15),"Legs"},{"FootR",V3(.35,.15,.35),V3(.3,.08,-.15),"Legs"}},
 Piglet={{"Body",V3(1.3,1.1,1.7),V3(0,.9,0),"Body"},{"Head",V3(1.1,1,.9),V3(0,1.25,-1.05),"Body"},{"Snout",V3(.55,.4,.2),V3(0,1.1,-1.6),"Beak"},
  {"EarL",V3(.35,.15,.35),V3(-.4,1.82,-1),"Accent"},{"EarR",V3(.35,.15,.35),V3(.4,1.82,-1),"Accent"},{"Tail",V3(.2,.2,.3),V3(0,1.3,.95),"Accent"},
  {"LegFL",V3(.3,.4,.3),V3(-.4,.2,-.55),"Legs"},{"LegFR",V3(.3,.4,.3),V3(.4,.2,-.55),"Legs"},{"LegBL",V3(.3,.4,.3),V3(-.4,.2,.55),"Legs"},{"LegBR",V3(.3,.4,.3),V3(.4,.2,.55),"Legs"},
  {"EyeL",V3(.15,.15,.05),V3(-.3,1.45,-1.51),"Pupil"},{"EyeR",V3(.15,.15,.05),V3(.3,1.45,-1.51),"Pupil"}},
 Fox={{"Body",V3(1,.9,1.7),V3(0,.95,0),"Body"},{"Chest",V3(.7,.6,.1),V3(0,.9,-.86),"Accent"},{"Head",V3(1,.9,.9),V3(0,1.55,-.95),"Body"},
  {"Muzzle",V3(.5,.35,.45),V3(0,1.35,-1.55),"Accent"},{"Nose",V3(.2,.15,.1),V3(0,1.45,-1.8),"Beak"},{"EarL",V3(.3,.45,.15),V3(-.32,2.2,-.9),"Body"},{"EarR",V3(.3,.45,.15),V3(.32,2.2,-.9),"Body"},
  {"Tail",V3(.55,.55,1.2),V3(0,1.2,1.35),"Body"},{"TailTip",V3(.56,.56,.35),V3(0,1.2,2.05),"Accent"},
  {"LegFL",V3(.25,.5,.25),V3(-.3,.25,-.6),"Legs"},{"LegFR",V3(.25,.5,.25),V3(.3,.25,-.6),"Legs"},{"LegBL",V3(.25,.5,.25),V3(-.3,.25,.6),"Legs"},{"LegBR",V3(.25,.5,.25),V3(.3,.25,.6),"Legs"},
  {"EyeL",V3(.15,.15,.05),V3(-.25,1.7,-1.41),"Pupil"},{"EyeR",V3(.15,.15,.05),V3(.25,1.7,-1.41),"Pupil"}},
 Ram={{"Body",V3(1.5,1.2,1.8),V3(0,1.1,0),"Body"},{"Head",V3(.75,.8,.8),V3(0,1.55,-1.15),"Accent"},{"WoolTop",V3(.8,.3,.6),V3(0,2.05,-1.05),"Body"},
  {"HornL",V3(.3,.6,.6),V3(-.55,1.6,-.95),"Beak"},{"HornR",V3(.3,.6,.6),V3(.55,1.6,-.95),"Beak"},
  {"LegFL",V3(.25,.55,.25),V3(-.45,.28,-.6),"Legs"},{"LegFR",V3(.25,.55,.25),V3(.45,.28,-.6),"Legs"},{"LegBL",V3(.25,.55,.25),V3(-.45,.28,.6),"Legs"},{"LegBR",V3(.25,.55,.25),V3(.45,.28,.6),"Legs"},
  {"EyeL",V3(.15,.15,.05),V3(-.2,1.65,-1.56),"Eye"},{"EyeR",V3(.15,.15,.05),V3(.2,1.65,-1.56),"Eye"}},
 Tortoise={{"Shell",V3(1.5,.8,1.7),V3(0,.85,0),"Body"},{"ShellTop",V3(1.1,.35,1.3),V3(0,1.4,0),"Accent"},{"Rim",V3(1.6,.15,1.8),V3(0,.45,0),"Accent"},
  {"Head",V3(.6,.55,.65),V3(0,.75,-1.15),"Legs"},{"Beak",V3(.3,.15,.15),V3(0,.65,-1.5),"Beak"},
  {"LegFL",V3(.35,.35,.35),V3(-.6,.18,-.6),"Legs"},{"LegFR",V3(.35,.35,.35),V3(.6,.18,-.6),"Legs"},{"LegBL",V3(.35,.35,.35),V3(-.6,.18,.6),"Legs"},{"LegBR",V3(.35,.35,.35),V3(.6,.18,.6),"Legs"},
  {"Tail",V3(.2,.15,.3),V3(0,.45,1.05),"Legs"},{"EyeL",V3(.05,.15,.15),V3(-.31,.85,-1.25),"Pupil"},{"EyeR",V3(.05,.15,.15),V3(.31,.85,-1.25),"Pupil"}},
 Hawk={{"Body",V3(1,1.2,1.1),V3(0,1,0),"Body"},{"Chest",V3(.7,.8,.1),V3(0,.95,-.56),"Accent"},{"Head",V3(.8,.75,.8),V3(0,1.95,-.15),"Accent"},
  {"Beak",V3(.25,.3,.35),V3(0,1.85,-.7),"Beak"},{"WingL",V3(.2,1,1.2),V3(-.6,1.15,.1),"Body"},{"WingR",V3(.2,1,1.2),V3(.6,1.15,.1),"Body"},
  {"Tail",V3(.7,.2,.8),V3(0,.7,.85),"Body"},{"FootL",V3(.3,.2,.35),V3(-.25,.1,-.1),"Legs"},{"FootR",V3(.3,.2,.35),V3(.25,.1,-.1),"Legs"},
  {"EyeL",V3(.05,.15,.15),V3(-.41,2.05,-.35),"Pupil"},{"EyeR",V3(.05,.15,.15),V3(.41,2.05,-.35),"Pupil"}},
 Cat={{"Body",V3(1,.9,1.6),V3(0,.85,.1),"Body"},{"Head",V3(1,.85,.85),V3(0,1.55,-.85),"Body"},{"Muzzle",V3(.5,.3,.2),V3(0,1.35,-1.35),"Accent"},
  {"Nose",V3(.15,.1,.05),V3(0,1.5,-1.45),"Beak"},{"EarL",V3(.25,.35,.15),V3(-.3,2.12,-.85),"Body"},{"EarR",V3(.25,.35,.15),V3(.3,2.12,-.85),"Body"},
  {"Tail",V3(.2,.2,1),V3(0,1.25,1.25),"Body"},{"TailTip",V3(.22,.22,.25),V3(0,1.25,1.8),"Accent"},
  {"LegFL",V3(.25,.45,.25),V3(-.3,.22,-.5),"Legs"},{"LegFR",V3(.25,.45,.25),V3(.3,.22,-.5),"Legs"},{"LegBL",V3(.25,.45,.25),V3(-.3,.22,.6),"Legs"},{"LegBR",V3(.25,.45,.25),V3(.3,.22,.6),"Legs"},
  {"EyeL",V3(.18,.15,.05),V3(-.25,1.65,-1.29),"Pupil"},{"EyeR",V3(.18,.15,.05),V3(.25,1.65,-1.29),"Pupil"}},
 Dragonling={{"Body",V3(1.1,1,1.5),V3(0,1,0),"Body"},{"Belly",V3(.7,.7,.1),V3(0,.95,-.76),"Accent"},{"Head",V3(.9,.8,1),V3(0,1.75,-.9),"Body"},
  {"Snout",V3(.6,.4,.4),V3(0,1.6,-1.55),"Body"},{"Teeth",V3(.4,.1,.1),V3(0,1.42,-1.76),"Beak"},{"HornL",V3(.15,.4,.15),V3(-.3,2.3,-.75),"Accent"},{"HornR",V3(.15,.4,.15),V3(.3,2.3,-.75),"Accent"},
  {"WingL",V3(.9,.15,.8),V3(-.95,1.55,.1),"Accent"},{"WingR",V3(.9,.15,.8),V3(.95,1.55,.1),"Accent"},{"Tail",V3(.4,.35,1.1),V3(0,.8,1.25),"Body"},{"TailTip",V3(.3,.3,.3),V3(0,.8,1.9),"Accent"},
  {"LegFL",V3(.3,.45,.3),V3(-.35,.22,-.45),"Legs"},{"LegFR",V3(.3,.45,.3),V3(.35,.22,-.45),"Legs"},{"LegBL",V3(.3,.45,.3),V3(-.35,.22,.5),"Legs"},{"LegBR",V3(.3,.45,.3),V3(.35,.22,.5),"Legs"},
  {"EyeL",V3(.05,.18,.18),V3(-.46,1.85,-1.1),"Eye"},{"EyeR",V3(.05,.18,.18),V3(.46,1.85,-1.1),"Eye"}},
}
local RARITY_INDEX={Common=1,Rare=2,Epic=3,Legendary=4}
local GOLD=rgb(240,196,80)
local function block(model,name,size,cf,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 -- stud-voxel look: studs on tops wide enough to hold one (1x1 stud tile)
 p.Material=Enum.Material.Plastic;p.TopSurface=size.X>=1 and size.Z>=1 and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true;p.Massless=true
 p.Parent=model;return p
end
-- Returns a Model (PrimaryPart "Root" at the feet) for a RTSPets pet definition.
function A.build(pet)
 local shape=SHAPES[pet.Species];local coats=COATS[pet.Species]
 if not shape or not coats then return end
 local tier=RARITY_INDEX[pet.Rarity]or 1
 local coat=coats[tier]
 local m=Instance.new("Model");m.Name="Pet_"..pet.Id
 local root=block(m,"Root",V3(.2,.2,.2),CFrame.new(),coat.Body);root.Transparency=1;root.CastShadow=false
 m.PrimaryPart=root
 local head
 for _,b in shape do
  local color=b[4]=="Eye"and EYE or b[4]=="Pupil"and PUPIL or coat[b[4]]
  local p=block(m,b[1],b[2],CFrame.new(b[3]),color)
  if b[1]=="Head"then head=p end
 end
 head=head or root
 local top=head.Position.Y+head.Size.Y/2
 if tier>=2 then -- collar under the head
  local neck=CFrame.new(head.Position.X,head.Position.Y-head.Size.Y/2,head.Position.Z+head.Size.Z*.3)
  block(m,"Collar",V3(head.Size.X+.08,.18,head.Size.Z*.5),neck,tier==2 and rgb(200,50,60)or GOLD)
 end
 if tier>=3 then
  local a=Instance.new("Attachment");a.Position=V3(0,top*.6,0);a.Parent=root
  local e=Instance.new("ParticleEmitter");e.Texture="rbxasset://textures/particles/sparkles_main.dds"
  e.Color=ColorSequence.new(tier==4 and GOLD or rgb(190,220,255));e.Size=NumberSequence.new(.25,0);e.Rate=tier==4 and 6 or 4
  e.Lifetime=NumberRange.new(.8,1.4);e.Speed=NumberRange.new(.3,.8);e.SpreadAngle=Vector2.new(180,180);e.LightEmission=.6;e.Parent=a
 end
 if tier==4 then -- little crown and a soft glow
  local c=CFrame.new(head.Position.X,top+.12,head.Position.Z)
  block(m,"Crown",V3(.6,.22,.6),c,GOLD)
  for _,o in{V3(-.22,.2,-.22),V3(.22,.2,-.22),V3(-.22,.2,.22),V3(.22,.2,.22)}do block(m,"CrownPoint",V3(.14,.18,.14),c*CFrame.new(o),GOLD)end
  local l=Instance.new("PointLight");l.Color=GOLD;l.Range=6;l.Brightness=.6;l.Shadows=false;l.Parent=root
 end
 return m
end
A.Species={};for id in SHAPES do A.Species[id]=true end
return A
