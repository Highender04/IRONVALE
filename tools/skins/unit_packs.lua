-- Builds themed skin packs for every unit type into ReplicatedStorage.RTS.StudSkins190 as
-- StudVoxel_<PackId><Kind> (e.g. StudVoxel_PirateCrewKnight). Each model is the unit's calibrated stud art
-- (plus its horse for mounted kinds) posed on a freshly built reference rig, with themed pieces added.
-- Every piece carries RTS_StudKey189 + RTS_StudOffset189 like the library, so RTSSkinView189 welds it and the
-- animations carry it. Kite/tower shields are re-seated like RTSStudRoster189.seatShield does in battle.
-- Run in Studio (Edit): local P=require(<module with this source>); print(P.buildAll())
-- Studio content: the owner saves the place to keep it.
local P={}
P.Kinds={"King","Swordsman","Spearman","Bowman","Builder","Shieldman","Halberdier","Crossbowman","Longbowman",
 "Knight","LightCavalry","MountedArcher","Scout","Repairman","Surgeon","Commander"}
local rgb=Color3.fromRGB
local M=Enum.Material
local coats={Bay=rgb(122,74,40),Dun=rgb(196,164,116),Chestnut=rgb(150,82,46)}

local function bounds(parts)
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),-Vector3.new(math.huge,math.huge,math.huge)
 for _,p in parts do local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*Vector3.new(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
 end
 return {Lo=lo,Hi=hi,Center=(lo+hi)/2,Size=hi-lo}
end

-- ctx: Add(key,name,size,cframe,color,material,shape), Omit(key), boxes Head/Torso/Pelvis, Fwd/Right/Up, Face (rotation),
-- W (head width), Shoulders (distance between the upper arms), Mounted
local packs={}
packs.PirateCrew=function(c)
 local h=c.Head;local w=c.W;local top=h.Hi.Y
 c.Add("Head","PirateBrim",Vector3.new(w*1.5,w*.1,w*1.2),c.At(h.Center.X,top+w*.05,h.Center.Z),rgb(28,26,30))
 c.Add("Head","PirateCrown",Vector3.new(w*.95,w*.42,w*.8),c.At(h.Center.X,top+w*.31,h.Center.Z),rgb(34,30,36))
 c.Add("Head","PirateTrim",Vector3.new(w*1.52,w*.05,w*1.22),c.At(h.Center.X,top+w*.12,h.Center.Z),rgb(222,180,70),M.Metal)
 c.Add("Head","PirateSkull",Vector3.new(w*.26,w*.24,w*.06),c.At(h.Center.X,top+w*.3,h.Center.Z)+c.Fwd*(w*.41),rgb(240,236,224))
 c.Add("Head","PirateEyepatch",Vector3.new(w*1.02,w*.08,w*1.02),c.At(h.Center.X,h.Center.Y+h.Size.Y*.12,h.Center.Z)*CFrame.Angles(0,0,math.rad(18)),rgb(16,14,16))
 local t=c.Torso
 c.Add("Torso","PirateSash",Vector3.new(t.Size.Y*.22,math.max(t.Size.X,t.Size.Z)*1.25,c.Depth(t)+.1),c.At(t.Center.X,t.Center.Y,t.Center.Z)*CFrame.Angles(0,0,math.rad(52)),rgb(186,34,40),M.Fabric)
end
packs.PumpkinPatch=function(c)
 local h=c.Head;local w=c.W
 c.Omit("Head")
 local s=w*1.15;local cy=h.Lo.Y+s*.55
 c.Add("Head","Pumpkin",Vector3.new(s,s*.9,s),c.At(h.Center.X,cy,h.Center.Z),rgb(232,120,30))
 for _,x in {-.3,.3}do c.Add("Head","PumpkinRib",Vector3.new(s*.12,s*.92,s*1.02),c.At(h.Center.X,cy,h.Center.Z)+c.Right*(x*s),rgb(196,92,20))end
 for _,x in {-.22,.22}do c.Add("Head","PumpkinEye",Vector3.new(s*.2,s*.18,s*.05),c.At(h.Center.X,cy+s*.12,h.Center.Z)+c.Right*(x*s)+c.Fwd*(s*.5),rgb(255,214,90),M.Neon)end
 c.Add("Head","PumpkinGrin",Vector3.new(s*.55,s*.1,s*.05),c.At(h.Center.X,cy-s*.18,h.Center.Z)+c.Fwd*(s*.5),rgb(255,214,90),M.Neon)
 c.Add("Head","PumpkinStem",Vector3.new(s*.14,s*.28,s*.14),c.At(h.Center.X,cy+s*.58,h.Center.Z),rgb(70,110,40))
 c.Add("Head","PumpkinLeaf",Vector3.new(s*.36,s*.05,s*.22),c.At(h.Center.X,cy+s*.5,h.Center.Z)+c.Right*(s*.18),rgb(88,150,52))
 c.Cape(rgb(70,34,92),nil)
end
packs.PartyAnimals=function(c)
 local h=c.Head;local w=c.W;local y=h.Hi.Y
 local colors={rgb(240,80,150),rgb(255,214,70),rgb(70,200,230),rgb(240,80,150)}
 for i,k in {.62,.47,.32,.18}do local th=w*.26
  c.Add("Head","PartyHat"..i,Vector3.new(w*k,th,w*k),c.At(h.Center.X,y+th/2,h.Center.Z),colors[i]);y+=th
 end
 c.Add("Head","PartyPom",Vector3.new(w*.24,w*.24,w*.24),c.At(h.Center.X,y+w*.1,h.Center.Z),rgb(255,255,255),nil,Enum.PartType.Ball)
 local t=c.Torso;local front=c.At(t.Center.X,t.Hi.Y-t.Size.Y*.12,t.Center.Z)+c.Fwd*(c.Depth(t)/2+.04)
 for _,s in {-1,1}do c.Add("Torso","PartyBow",Vector3.new(w*.26,w*.2,.08),front*CFrame.new(s*w*.16,0,0)*CFrame.Angles(0,0,math.rad(s*18)),rgb(200,40,60))end
 c.Add("Torso","PartyKnot",Vector3.new(w*.1,w*.12,.1),front,rgb(150,24,40))
end
packs.VikingRaiders=function(c)
 local h=c.Head;local w=c.W;local top=h.Hi.Y
 c.Add("Head","VikingHelm",Vector3.new(w*1.06,w*.36,w*1.06),c.At(h.Center.X,top+w*.1,h.Center.Z),rgb(130,134,140),M.Metal)
 c.Add("Head","VikingRidge",Vector3.new(w*.12,w*.14,w*1.08),c.At(h.Center.X,top+w*.32,h.Center.Z),rgb(176,140,70),M.Metal)
 for _,s in {-1,1}do
  local base=c.At(h.Center.X,top+w*.16,h.Center.Z)+c.Right*(s*w*.56)
  c.Add("Head","VikingHorn",Vector3.new(w*.16,w*.55,w*.16),base*CFrame.new(s*w*.12,w*.2,0)*CFrame.Angles(0,0,math.rad(-s*32)),rgb(236,226,200))
 end
 c.Add("Head","VikingBeard",Vector3.new(w*.62,h.Size.Y*.36,w*.16),c.At(h.Center.X,h.Lo.Y+h.Size.Y*.12,h.Center.Z)+c.Fwd*(w*.48),rgb(206,104,40),M.Fabric)
 c.Cape(rgb(112,78,48),rgb(170,140,104),M.Fabric)
end
packs.ArcaneOrder=function(c)
 local h=c.Head;local w=c.W;local y=h.Hi.Y
 local navy=rgb(44,40,120)
 c.Add("Head","ArcaneBrim",Vector3.new(w*1.45,w*.08,w*1.45),c.At(h.Center.X,y+w*.04,h.Center.Z),navy);y+=w*.08
 local lean=0
 for i,k in {.82,.62,.44,.28,.16}do local th=w*.3
  c.Add("Head","ArcaneHat"..i,Vector3.new(w*k,th,w*k),c.At(h.Center.X,y+th/2,h.Center.Z)-c.Fwd*lean,navy);y+=th;lean+=w*.05*i/2
 end
 c.Add("Head","ArcaneStar",Vector3.new(w*.2,w*.2,w*.05),c.At(h.Center.X,h.Hi.Y+w*.32,h.Center.Z)+c.Fwd*(w*.42),rgb(255,224,90),M.Neon)
 c.Cape(navy,rgb(90,220,255),M.Fabric,M.Neon)
end
-- pass 213: Brainrot Brigade (Robux pack). Every unit type is one Italian brainrot character (tools/skins/brainrot_chars.lua,
-- set P.Chars before buildAll): the head is replaced, body, weapon, shield, horse and team cloth stay, so the role still reads.
packs.BrainrotBrigade=function(c)
 local Ch=assert(P.Chars,"set P.Chars = require(brainrot_chars module) first")
 local name=Ch.Units[c.Kind]
 local h=c.Head;local s=c.W*1.3
 c.Omit("Head")
 local base=c.At(h.Center.X,h.Lo.Y+s*.42,h.Center.Z)
 local function put(key,at,pname,kind,size,pos,col,mat,rot)
  local cf=at*CFrame.new(pos.X*s,pos.Y*s,-pos.Z*s)*(rot or CFrame.identity)
  local part=Ch.part(kind,size*s,cf,col,mat)
  return c.AddPart(key,"Brainrot"..pname,part)
 end
 Ch.draw(name,function(pname,kind,size,pos,col,mat,rot)put("Head",base,pname,kind,size,pos,col,mat,rot)end)
 if c.Kind=="King"then -- the King keeps a crown on top
  put("Head",base,"Crown","cyl",Vector3.new(.5,.18,.5),Vector3.new(0,.46,0),rgb(250,206,80),M.Metal)
  for i=0,4 do local a=math.rad(i*72);put("Head",base,"CrownTip"..i,"box",Vector3.new(.08,.14,.08),Vector3.new(math.sin(a)*.2,.6,math.cos(a)*.2),rgb(250,206,80),M.Metal)end
 end
 Ch.extras(name,function(key,pname,kind,size,pos,col,mat,rot)
  local b=c.Box(key);if not b then return end
  put(key,c.At(b.Center.X,b.Center.Y,b.Center.Z),pname,kind,size,pos,col,mat,rot)
 end)
end
-- Brainrot Squad (Robux pack): each unit type wears a well-known brainrot meme character as its head (blocky voxel
-- take): Tung Tung Tung Sahur, Cappuccino Assassino, Lirili Larila, Chimpanzini Bananini, Pin Pin Pengu, Garama,
-- Orcalero Orcala, Bombardino Crocodilo, Brr Brr Patapim, Tralalero Tralala, La Vaca Saturno Saturnita,
-- Glorbo Fruttodrillo, Gattino Hydrantino, Odin Din Din Dun, Ta Ta Ta Sahur, Gangster Footera. Body keeps team colour.
local yellow,green,orange,white,black=rgb(255,220,70),rgb(96,176,72),rgb(242,128,36),rgb(250,250,246),rgb(16,16,20)
local ball=Enum.PartType.Ball
local heads={}
-- each returns front (face plane), eye height, face style, mouth height (nil = no mouth)
heads.King=function(a,at,s) -- Tung Tung Tung Sahur: wooden log
 a("BrLog",Vector3.new(s*.85,s*1.2,s*.85),at(0,s*.08,0),rgb(176,128,80),Enum.Material.Wood)
 a("BrLogTop",Vector3.new(s*.72,s*.04,s*.72),at(0,s*.69,0),rgb(220,176,116))
 a("BrLogRing",Vector3.new(s*.36,s*.05,s*.36),at(0,s*.7,0),rgb(150,104,60))
 return s*.43,s*.26,"stare",-s*.12
end
heads.Swordsman=function(a,at,s) -- Cappuccino Assassino: coffee cup ninja
 a("BrCup",Vector3.new(s*.95,s*.95,s*.95),at(0,0,0),rgb(248,246,240))
 a("BrFoam",Vector3.new(s*.88,s*.16,s*.88),at(0,s*.52,0),rgb(196,150,104))
 a("BrCupHandle",Vector3.new(s*.14,s*.5,s*.36),at(s*.55,-s*.05,0),rgb(248,246,240))
 a("BrHeadband",Vector3.new(s*1,s*.16,s*1),at(0,s*.3,0),rgb(30,34,48))
 a("BrBandPlate",Vector3.new(s*.34,s*.14,s*.04),at(0,s*.3,s*.51),rgb(190,196,206),Enum.Material.Metal)
 for _,x in {-1,1}do a("BrBandTail",Vector3.new(s*.1,s*.4,s*.06),at(x*s*.1,s*.15,-s*.55)*CFrame.Angles(math.rad(-25),0,math.rad(x*15)),rgb(30,34,48))end
 return s*.49,s*.08,"angry",-s*.22
end
heads.Spearman=function(a,at,s) -- Lirili Larila: cactus elephant
 a("BrHead",Vector3.new(s*.9,s*.85,s*.85),at(0,0,0),rgb(80,160,80))
 for _,x in {-1,1}do a("BrEar",Vector3.new(s*.08,s*.62,s*.5),at(x*s*.52,s*.02,-s*.05),rgb(110,186,96))end
 a("BrTrunk1",Vector3.new(s*.24,s*.24,s*.22),at(0,-s*.12,s*.52),rgb(80,160,80))
 a("BrTrunk2",Vector3.new(s*.18,s*.32,s*.18),at(0,-s*.36,s*.6),rgb(80,160,80))
 for _,d in {{-.25,.45},{.2,.45},{0,.3},{-.35,.1},{.35,.1}}do a("BrSpike",Vector3.new(s*.04,s*.12,s*.04),at(d[1]*s,d[2]*s,s*.43),white)end
 a("BrFlower",Vector3.new(s*.26,s*.1,s*.26),at(0,s*.48,0),rgb(240,90,170))
 return s*.43,s*.16,"googly"
end
heads.Bowman=function(a,at,s) -- Chimpanzini Bananini: chimp face in a banana
 a("BrBanana",Vector3.new(s*.95,s*1.15,s*.7),at(0,s*.05,-s*.12),yellow)
 for _,x in {-1,1}do a("BrPeel",Vector3.new(s*.28,s*.55,s*.08),at(x*s*.52,-s*.35,s*.1)*CFrame.Angles(0,0,math.rad(x*30)),rgb(240,200,50))end
 a("BrStem",Vector3.new(s*.18,s*.2,s*.18),at(0,s*.72,-s*.12),rgb(90,70,30))
 a("BrChimp",Vector3.new(s*.68,s*.7,s*.12),at(0,-s*.02,s*.27),rgb(84,140,60))
 a("BrMuzzle",Vector3.new(s*.42,s*.24,s*.08),at(0,-s*.2,s*.35),rgb(170,200,130))
 return s*.35,s*.1,"googly"
end
heads.Builder=function(a,at,s) -- Pin Pin Pengu: penguin with a mining helmet
 a("BrPengu",Vector3.new(s*.9,s*.9,s*.85),at(0,0,0),rgb(30,32,40))
 a("BrFace",Vector3.new(s*.68,s*.56,s*.05),at(0,-s*.06,s*.43),white)
 a("BrBeak",Vector3.new(s*.26,s*.12,s*.26),at(0,-s*.14,s*.54),orange)
 a("BrHelmet",Vector3.new(s*.98,s*.26,s*.92),at(0,s*.52,0),rgb(240,140,30))
 a("BrHelmetBrim",Vector3.new(s*1.06,s*.05,s*1),at(0,s*.4,0),rgb(240,140,30))
 a("BrLamp",Vector3.new(s*.22,s*.16,s*.06),at(0,s*.52,s*.48),rgb(255,240,150),Enum.Material.Neon)
 return s*.46,s*.1,"googly"
end
heads.Shieldman=function(a,at,s) -- Garama: salt shaker
 a("BrShaker",Vector3.new(s*.8,s*.95,s*.8),at(0,-s*.04,0),rgb(214,220,226),Enum.Material.Glass)
 a("BrSalt",Vector3.new(s*.72,s*.5,s*.72),at(0,-s*.24,0),rgb(250,250,250))
 a("BrCap",Vector3.new(s*.84,s*.26,s*.84),at(0,s*.54,0),rgb(180,186,196),Enum.Material.Metal)
 for _,d in {{-.15,0},{.15,0},{0,.15},{0,-.15}}do a("BrHole",Vector3.new(s*.06,s*.02,s*.06),at(d[1]*s,s*.68,d[2]*s),black)end
 return s*.41,s*.16,"googly",-s*.12
end
heads.Halberdier=function(a,at,s) -- Orcalero Orcala: orca
 a("BrOrca",Vector3.new(s*.95,s*.9,s*1.1),at(0,0,0),rgb(26,28,36))
 a("BrOrcaChin",Vector3.new(s*.8,s*.3,s*.06),at(0,-s*.28,s*.56),white)
 for _,x in {-1,1}do a("BrOrcaPatch",Vector3.new(s*.28,s*.16,s*.05),at(x*s*.3,s*.28,s*.56),white)end
 a("BrOrcaFin",Vector3.new(s*.14,s*.6,s*.4),at(0,s*.72,-s*.1),rgb(26,28,36))
 return s*.57,s*.12,"stare",-s*.12
end
heads.Crossbowman=function(a,at,s) -- Bombardino Crocodilo: crocodile bomber
 a("BrCroc",Vector3.new(s*.8,s*.62,s*.8),at(0,s*.05,-s*.05),rgb(70,130,60))
 a("BrSnout",Vector3.new(s*.6,s*.3,s*.65),at(0,-s*.1,s*.6),rgb(84,148,70))
 for i=-1,1 do for _,x in {-1,1}do a("BrTooth",Vector3.new(s*.04,s*.08,s*.06),at(x*s*.31,-s*.26,s*.45+i*s*.16),white)end end
 a("BrHub",Vector3.new(s*.14,s*.14,s*.08),at(0,-s*.1,s*.96),rgb(60,60,64),Enum.Material.Metal)
 a("BrBlade",Vector3.new(s*.08,s*.8,s*.03),at(0,-s*.1,s*1.01)*CFrame.Angles(0,0,math.rad(35)),rgb(150,150,156),Enum.Material.Metal)
 a("BrWing",Vector3.new(s*1.8,s*.06,s*.36),at(0,s*.38,-s*.2),rgb(110,120,80))
 return s*.36,s*.42,"googly"
end
heads.Longbowman=function(a,at,s) -- Brr Brr Patapim: mossy tree monkey with a long nose
 a("BrTree",Vector3.new(s*.85,s*.95,s*.8),at(0,0,0),rgb(110,90,56),Enum.Material.Wood)
 a("BrMoss",Vector3.new(s*.9,s*.3,s*.85),at(0,s*.4,0),rgb(96,140,60),Enum.Material.Grass)
 a("BrNose",Vector3.new(s*.26,s*.5,s*.24),at(0,-s*.18,s*.5),rgb(226,150,120))
 for _,x in {-1,1}do a("BrHand",Vector3.new(s*.2,s*.12,s*.2),at(x*s*.24,s*.6,0),rgb(226,180,150))end
 for _,x in {-1,0,1}do a("BrLeaf",Vector3.new(s*.24,s*.06,s*.18),at(x*s*.2,s*.58,-s*.25)*CFrame.Angles(0,0,math.rad(x*25)),rgb(80,170,70))end
 return s*.41,s*.2,"googly"
end
heads.Knight=function(a,at,s) -- Tralalero Tralala: shark
 a("BrSharkHead",Vector3.new(s,s*.9,s*1.15),at(0,0,0),rgb(120,150,180))
 a("BrSharkBelly",Vector3.new(s*.82,s*.34,s*.06),at(0,-s*.24,s*.58),white)
 a("BrSharkMouth",Vector3.new(s*.7,s*.12,s*.07),at(0,-s*.1,s*.59),rgb(150,30,44))
 for i=-2,2 do a("BrSharkTooth",Vector3.new(s*.1,s*.1,s*.06),at(i*s*.14,-s*.04,s*.62),white)end
 a("BrSharkFin",Vector3.new(s*.14,s*.55,s*.45),at(0,s*.68,-s*.12),rgb(96,124,156))
 a("BrSharkFinTip",Vector3.new(s*.14,s*.25,s*.22),at(0,s*1.02,-s*.24),rgb(96,124,156))
 return s*.58,s*.18,"googly"
end
heads.LightCavalry=function(a,at,s) -- La Vaca Saturno Saturnita: cow with Saturn rings
 a("BrCow",Vector3.new(s*.85,s*.8,s*.85),at(0,0,0),white)
 for _,d in {{-.3,.2,.43},{.25,-.1,.43},{.43,.2,0}}do a("BrSpot",Vector3.new(s*.22,s*.2,s*.04),at(d[1]*s,d[2]*s,d[3]*s),black)end
 a("BrCowNose",Vector3.new(s*.55,s*.28,s*.12),at(0,-s*.24,s*.47),rgb(240,160,170))
 for _,x in {-1,1}do a("BrHorn",Vector3.new(s*.1,s*.24,s*.1),at(x*s*.3,s*.5,0)*CFrame.Angles(0,0,math.rad(-x*20)),rgb(240,226,190))end
 a("BrRing",Vector3.new(s*.05,s*1.8,s*1.8),at(0,-s*.02,0)*CFrame.Angles(0,0,math.rad(90))*CFrame.Angles(math.rad(14),0,0),rgb(232,180,90),Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
 return s*.43,s*.14,"googly"
end
heads.MountedArcher=function(a,at,s) -- Glorbo Fruttodrillo: watermelon crocodile
 a("BrMelon",Vector3.new(s,s,s),at(0,0,0),rgb(60,140,60),nil,ball)
 a("BrSnout",Vector3.new(s*.5,s*.26,s*.5),at(0,-s*.12,s*.6),rgb(110,170,80))
 for _,x in {-1,1}do a("BrTooth",Vector3.new(s*.04,s*.08,s*.06),at(x*s*.2,-s*.27,s*.7),white)end
 return s*.4,s*.3,"googly"
end
heads.Scout=function(a,at,s) -- Gattino Hydrantino: fire hydrant cat
 a("BrHydrant",Vector3.new(s*.8,s*.9,s*.8),at(0,-s*.04,0),rgb(214,40,40))
 a("BrDome",Vector3.new(s*.6,s*.22,s*.6),at(0,s*.5,0),rgb(180,28,28))
 a("BrNub",Vector3.new(s*.18,s*.14,s*.18),at(0,s*.66,0),rgb(180,28,28))
 for _,x in {-1,1}do
  a("BrNozzle",Vector3.new(s*.16,s*.2,s*.2),at(x*s*.48,-s*.05,0),rgb(180,28,28))
  a("BrCatEar",Vector3.new(s*.14,s*.2,s*.1),at(x*s*.3,s*.6,0)*CFrame.Angles(0,0,math.rad(-x*20)),rgb(214,40,40))
  for _,y in {-.12,-.2}do a("BrWhisker",Vector3.new(s*.3,s*.02,s*.02),at(x*s*.4,y*s,s*.41),white)end
 end
 a("BrHazard",Vector3.new(s*.84,s*.12,s*.84),at(0,-s*.38,0),rgb(255,214,40))
 return s*.41,s*.14,"googly",-s*.16
end
heads.Repairman=function(a,at,s) -- Odin Din Din Dun: orange with a face
 a("BrOrange",Vector3.new(s,s,s),at(0,0,0),rgb(245,140,30),nil,ball)
 a("BrStem",Vector3.new(s*.1,s*.16,s*.1),at(0,s*.54,0),rgb(90,70,30))
 a("BrLeaf",Vector3.new(s*.3,s*.05,s*.16),at(s*.14,s*.58,0)*CFrame.Angles(0,0,math.rad(-20)),rgb(70,160,60))
 return s*.44,s*.14,"angry",-s*.16
end
heads.Surgeon=function(a,at,s) -- Ta Ta Ta Sahur: teapot with wide blue eyes
 a("BrPot",Vector3.new(s*.95,s*.8,s*.85),at(0,-s*.04,0),rgb(246,242,232))
 a("BrPotBand",Vector3.new(s*.98,s*.1,s*.88),at(0,-s*.24,0),rgb(70,110,200))
 a("BrLid",Vector3.new(s*.5,s*.14,s*.5),at(0,s*.43,0),rgb(246,242,232))
 a("BrKnob",Vector3.new(s*.14,s*.12,s*.14),at(0,s*.55,0),rgb(70,110,200))
 a("BrSpout",Vector3.new(s*.14,s*.5,s*.14),at(s*.6,s*.05,0)*CFrame.Angles(0,0,math.rad(-40)),rgb(246,242,232))
 a("BrHandle",Vector3.new(s*.12,s*.45,s*.3),at(-s*.55,-s*.02,0),rgb(246,242,232))
 a("BrSteam",Vector3.new(s*.16,s*.16,s*.16),at(s*.82,s*.38,0),white,nil,ball)
 return s*.43,s*.1,"blue",-s*.2
end
heads.Commander=function(a,at,s) -- Gangster Footera: a foot in shades, cap and chain
 a("BrFoot",Vector3.new(s*.72,s*.95,s*.75),at(0,-s*.04,0),rgb(232,180,150))
 for i=-2,2 do a("BrToe",Vector3.new(s*.12,s*.12,s*.12),at(i*s*.14,s*.46,s*.28),rgb(232,180,150),nil,ball)end
 a("BrCap",Vector3.new(s*.8,s*.18,s*.62),at(0,s*.52,-s*.08),black)
 a("BrCapBrim",Vector3.new(s*.6,s*.04,s*.36),at(0,s*.44,-s*.52),black)
 return s*.38,s*.1,"shades",-s*.18
end
packs.BrainrotSquad=function(c)
 local h=c.Head;local w=c.W
 c.Omit("Head")
 local s=w*1.3;local x,z=h.Center.X,h.Center.Z;local cy=h.Lo.Y+s*.48
 local function at(dx,dy,df)return c.At(x,cy+dy,z)+c.Right*dx+c.Fwd*df end
 local function a(name,size,cf,color,mat,shape)return c.Add("Head",name,size,cf,color,mat,shape)end
 local front,ey,face,my=(heads[c.Kind]or heads.Knight)(a,at,s)
 if face=="shades" then
  for _,side in {-1,1}do a("BrShade",Vector3.new(s*.36,s*.2,s*.06),at(side*s*.21,ey,front+s*.03),black)end
  a("BrShadeBridge",Vector3.new(s*.9,s*.05,s*.06),at(0,ey+s*.07,front+s*.03),rgb(255,206,60),Enum.Material.Metal)
 else
  local big=face=="stare"and .34 or .3
  for _,side in {-1,1}do
   a("BrEye",Vector3.new(s*big,s*big,s*big),at(side*s*.2,ey,front),white,nil,ball)
   if face=="blue"then a("BrIris",Vector3.new(s*.17,s*.17,s*.17),at(side*s*.2,ey,front+s*.1),rgb(60,130,230),nil,ball)end
   local pd=face=="stare"and .09 or .13
   a("BrPupil",Vector3.new(s*pd,s*pd,s*pd),at(side*s*(face=="googly"and .13 or .2),ey-s*.02,front+s*(face=="blue"and .16 or .13)),black,nil,ball)
   if face=="angry"or face=="stare"then a("BrBrow",Vector3.new(s*.3,s*.06,s*.05),at(side*s*.2,ey+s*.2,front+s*.04)*CFrame.Angles(0,0,math.rad(side*18)),rgb(40,26,20))end
  end
 end
 if my then
  a("BrMouth",Vector3.new(s*.42,s*.1,s*.04),at(0,my,front+s*.01),rgb(110,24,34))
  for i=-1,1 do a("BrTeeth",Vector3.new(s*.1,s*.04,s*.03),at(i*s*.12,my+s*.03,front+s*.03),white)end
 end
 if c.Kind=="Commander"then
  local t=c.Torso;local chest=c.At(t.Center.X,t.Hi.Y-t.Size.Y*.3,t.Center.Z)+c.Fwd*(c.Depth(t)/2+.05)
  c.Add("Torso","BrChain",Vector3.new(math.max(c.Shoulders*.7,w*.8),w*.1,.08),chest,rgb(255,206,60),M.Metal)
  c.Add("Torso","BrMedal",Vector3.new(w*.3,w*.3,.1),chest*CFrame.new(0,-w*.18,0),rgb(255,206,60),M.Metal)
 end
end
P.Packs={
 {Id="PirateCrew",Name="Pirate Crew"},{Id="PumpkinPatch",Name="Pumpkin Patch"},{Id="PartyAnimals",Name="Party Animals"},
 {Id="VikingRaiders",Name="Viking Raiders"},{Id="ArcaneOrder",Name="Arcane Order"},{Id="BrainrotBrigade",Name="Brainrot Brigade"},{Id="BrainrotSquad",Name="Brainrot Squad"},
}

-- fresh copies (Studio caches requires); they stay parented while building because they look up their siblings
local function requireFresh(module)local c=module:Clone();c.Name=module.Name.."_Tool";c.Parent=module.Parent;return require(c),c end
function P.buildKind(packId,kind,UA,SR)
 local lib=game.ServerStorage.RTSStudUnits189
 local role=UA.Roles[kind]or{}
 local rig=Instance.new("Model");rig.Name="SkinPackRig";rig.Parent=workspace
 local root=Instance.new("Part");root.Anchored=true;root.Size=Vector3.new(1,1,1);root.CFrame=CFrame.new(0,5000,0);root.Parent=rig;rig.PrimaryPart=root
 UA.rebuild(rig,kind,1)
 local map=SR.rigMap(rig)
 local out=Instance.new("Model");out.Name="StudVoxel_"..packId..kind
 local function place(src,coat)
  for _,p in src:GetDescendants()do if p:IsA("BasePart")then
   local key,off=p:GetAttribute("RTS_StudKey189"),p:GetAttribute("RTS_StudOffset189")
   local anchor=key and map[key]
   if anchor and typeof(off)=="CFrame"then
    local c=p:Clone();for _,ch in c:GetChildren()do ch:Destroy()end
    c.CFrame=anchor.CFrame*off;c.Anchored=true;c.CanCollide=false;c.CanQuery=false;c.CanTouch=false
    if coat and c.Name:find("_Coat",1,true)then c.Color=coat end
    c.Parent=out
   end
  end end
 end
 place(lib["StudVoxel_"..kind])
 if role.Mounted then place(lib.StudVoxel_Horse,coats[role.Coat or"Bay"]or coats.Bay)end
 -- same shield fix as battle (RTSStudRoster189.seatShield), then re-key the moved pieces to the hand
 if (role.Shield=="Kite"or role.Shield=="Tower")and SR.seatShield and SR.seatShield(rig,out,map)then
  for _,n in {"LForearm","LForearm_TeamCloth"}do local p=out:FindFirstChild(n)
   if p then for _,w in p:GetChildren()do w:Destroy()end;p:SetAttribute("RTS_StudKey189","LHand");p:SetAttribute("RTS_StudOffset189",map.LHand.CFrame:ToObjectSpace(p.CFrame))end
  end
 end
 local function keyed(key)local t={};for _,p in out:GetChildren()do if p:IsA("BasePart")and p:GetAttribute("RTS_StudKey189")==key then t[#t+1]=p end end;return t end
 local fwd=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z).Unit
 local face=CFrame.lookAt(Vector3.zero,fwd)
 local head=bounds(keyed("Head"));local torso=bounds(keyed("Torso"))
 local function span(size,dir)return math.abs(size.X*dir.X)+math.abs(size.Z*dir.Z)end
 local la,ra=bounds(keyed("LUpperArm")),bounds(keyed("RUpperArm"))
 local ctx={Kind=kind,Fwd=fwd,Right=face.RightVector,Up=Vector3.yAxis,Head=head,Torso=torso,Mounted=role.Mounted==true}
 ctx.W=math.max(span(head.Size,ctx.Right),.6)
 ctx.Shoulders=math.abs((la.Center-ra.Center):Dot(ctx.Right))
 ctx.Depth=function(b)return span(b.Size,fwd)end
 ctx.At=function(x,y,z)return CFrame.new(x,y,z)*face end
 ctx.Omit=function(key)for _,p in keyed(key)do p:Destroy()end end
 ctx.Box=function(key)local t=keyed(key);return #t>0 and bounds(t)or nil end
 ctx.AddPart=function(key,name,p)
  p.Name="Pack_"..name;p.CastShadow=true
  p:SetAttribute("RTS_StudKey189",key);p:SetAttribute("RTS_StudOffset189",map[key].CFrame:ToObjectSpace(p.CFrame))
  p.Parent=out;return p
 end
 ctx.Add=function(key,name,size,cf,color,material,shape)
  local p=Instance.new("Part");p.Name="Pack_"..name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or M.SmoothPlastic
  if shape then p.Shape=shape end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true
  p:SetAttribute("RTS_StudKey189",key);p:SetAttribute("RTS_StudOffset189",map[key].CFrame:ToObjectSpace(cf))
  p.Parent=out;return p
 end
 -- a cape from the shoulders down the back (shorter on horseback), with an optional trim along its hem
 ctx.Cape=function(color,trim,material,trimMaterial)
  local t=torso;local width=math.max(span(t.Size,ctx.Right),ctx.Shoulders*.92)
  local h=t.Size.Y*(ctx.Mounted and 1.25 or 1.85)
  local back=ctx.At(t.Center.X,t.Hi.Y-h/2,t.Center.Z)-fwd*(ctx.Depth(t)/2+.1)
  ctx.Add("Torso","Cape",Vector3.new(width,h,.16),back,color,material or M.Fabric)
  if trim then ctx.Add("Torso","CapeTrim",Vector3.new(width*1.02,h*.08,.2),back*CFrame.new(0,-h/2+h*.04,0),trim,trimMaterial or material or M.Fabric)end
 end
 packs[packId](ctx)
 rig:Destroy()
 return out
end
function P.buildAll(only)
 local RS=game.ReplicatedStorage.RTS
 local skins=RS:FindFirstChild("StudSkins190");assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local UA,ua=requireFresh(RS.RTSUnitArt);local SR,sr=requireFresh(RS.RTSStudRoster189)
 local built,failed=0,{}
 for _,pack in P.Packs do if not only or only==pack.Id then
  for _,kind in P.Kinds do
   local ok,model=pcall(P.buildKind,pack.Id,kind,UA,SR)
   if ok then local old=skins:FindFirstChild(model.Name);if old then old:Destroy()end;model.Parent=skins;built+=1
   else failed[#failed+1]=pack.Id..kind..": "..tostring(model)end
  end
 end end
 for _,m in workspace:GetChildren()do if m.Name=="SkinPackRig"then m:Destroy()end end
 ua:Destroy();sr:Destroy()
 return string.format("built %d pack models%s",built,#failed>0 and(" | failed: "..table.concat(failed,"; "))or"")
end
return P
