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
-- Brainrot Squad (Robux pack): the head becomes a shark, a cappuccino cup or a slice of toast (by unit type),
-- all with cross-eyed googly eyes, plus a gold chain. Original designs, team colour stays on the body.
packs.BrainrotSquad=function(c)
 local h=c.Head;local w=c.W
 local v=(table.find(P.Kinds,c.Kind)or 1)%3
 c.Omit("Head")
 local s=w*1.3;local x,z=h.Center.X,h.Center.Z;local cy=h.Lo.Y+s*.48
 local function at(dx,dy,df)return c.At(x,cy+dy,z)+c.Right*dx+c.Fwd*df end
 local front=s*.5
 if v==1 then -- shark
  c.Add("Head","BrSharkHead",Vector3.new(s,s*.9,s*1.15),at(0,0,0),rgb(92,132,176))
  c.Add("Head","BrSharkBelly",Vector3.new(s*.82,s*.34,s*.06),at(0,-s*.24,s*.58),rgb(238,242,246))
  c.Add("Head","BrSharkMouth",Vector3.new(s*.7,s*.12,s*.07),at(0,-s*.1,s*.59),rgb(150,30,44))
  for i=-2,2 do c.Add("Head","BrSharkTooth",Vector3.new(s*.1,s*.1,s*.06),at(i*s*.14,-s*.04,s*.62),rgb(255,255,255))end
  c.Add("Head","BrSharkFin",Vector3.new(s*.14,s*.55,s*.45),at(0,s*.68,-s*.12),rgb(72,108,150))
  c.Add("Head","BrSharkFinTip",Vector3.new(s*.14,s*.25,s*.22),at(0,s*1.02,-s*.24),rgb(72,108,150))
  front=s*.58
 elseif v==2 then -- cappuccino cup
  c.Add("Head","BrCup",Vector3.new(s*.95,s*.95,s*.95),at(0,0,0),rgb(248,246,240))
  c.Add("Head","BrCupBand",Vector3.new(s*.98,s*.14,s*.98),at(0,-s*.28,0),rgb(214,72,170))
  c.Add("Head","BrFoam",Vector3.new(s*.88,s*.16,s*.88),at(0,s*.52,0),rgb(196,150,104))
  c.Add("Head","BrFoamHeart",Vector3.new(s*.3,s*.04,s*.26),at(0,s*.61,0),rgb(250,236,214))
  c.Add("Head","BrCupHandle",Vector3.new(s*.14,s*.5,s*.36),at(s*.55,0,0),rgb(248,246,240))
  front=s*.49
 else -- toast
  c.Add("Head","BrToastCrust",Vector3.new(s*1.02,s*1.05,s*.42),at(0,0,0),rgb(166,98,44))
  c.Add("Head","BrToast",Vector3.new(s*.86,s*.88,s*.46),at(0,-s*.02,0),rgb(240,200,120))
  c.Add("Head","BrToastTop",Vector3.new(s*1.08,s*.3,s*.42),at(0,s*.5,0),rgb(166,98,44))
  c.Add("Head","BrButter",Vector3.new(s*.3,s*.06,s*.24),at(0,s*.67,0),rgb(255,236,120))
  front=s*.24
 end
 for _,side in {-1,1}do -- cross-eyed googly eyes
  c.Add("Head","BrEye",Vector3.new(s*.36,s*.36,s*.36),at(side*s*.22,s*.16,front),rgb(255,255,255),nil,Enum.PartType.Ball)
  c.Add("Head","BrPupil",Vector3.new(s*.15,s*.15,s*.15),at(side*s*.14,s*.12,front+s*.15),rgb(16,16,20),nil,Enum.PartType.Ball)
 end
 local t=c.Torso;local chest=c.At(t.Center.X,t.Hi.Y-t.Size.Y*.3,t.Center.Z)+c.Fwd*(c.Depth(t)/2+.05)
 c.Add("Torso","BrChain",Vector3.new(math.max(c.Shoulders*.7,w*.8),w*.08,.08),chest,rgb(255,206,60),M.Metal)
 c.Add("Torso","BrMedal",Vector3.new(w*.26,w*.26,.1),chest*CFrame.new(0,-w*.16,0),rgb(255,206,60),M.Metal)
end
P.Packs={
 {Id="PirateCrew",Name="Pirate Crew"},{Id="PumpkinPatch",Name="Pumpkin Patch"},{Id="PartyAnimals",Name="Party Animals"},
 {Id="VikingRaiders",Name="Viking Raiders"},{Id="ArcaneOrder",Name="Arcane Order"},{Id="BrainrotSquad",Name="Brainrot Squad"},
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
 local ctx={Fwd=fwd,Right=face.RightVector,Up=Vector3.yAxis,Head=head,Torso=torso,Mounted=role.Mounted==true,Kind=kind}
 ctx.W=math.max(span(head.Size,ctx.Right),.6)
 ctx.Shoulders=math.abs((la.Center-ra.Center):Dot(ctx.Right))
 ctx.Depth=function(b)return span(b.Size,fwd)end
 ctx.At=function(x,y,z)return CFrame.new(x,y,z)*face end
 ctx.Omit=function(key)for _,p in keyed(key)do p:Destroy()end end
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
