-- Builds ReplicatedStorage.RTS.StudSkins190.StudVoxel_HeroKing (the story-reward King skin) from the calibrated
-- ServerStorage.RTSStudUnits189.StudVoxel_King: the King's own pieces plus a tall gold crown with a ruby,
-- gold pauldrons, a crimson cape and a gold chest emblem. Every added piece is keyed to a rig anchor like the
-- library pieces (RTS_StudKey189 + RTS_StudOffset189), so RTSSkinView189 welds it and animations carry it.
-- Run in Studio (Edit, command bar or MCP): local H=require(<module with this source>); print(H.build())
-- Studio content: the owner saves the place to keep it.
local H={}
local GOLD,DARK_GOLD,RUBY,CRIMSON=Color3.fromRGB(232,184,60),Color3.fromRGB(176,128,36),Color3.fromRGB(200,24,40),Color3.fromRGB(140,26,34)

-- world-space bounds of a (possibly rotated) part
local function bounds(p)
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),-Vector3.new(math.huge,math.huge,math.huge)
 local h=p.Size/2
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*Vector3.new(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
 return lo,hi
end
-- extent of a world-space box size along a flat direction (the King may face along X or Z in the library)
local function span(size,dir)return math.abs(size.X*dir.X)+math.abs(size.Z*dir.Z)end
function H.build()
 local src=game.ServerStorage:FindFirstChild("RTSStudUnits189")and game.ServerStorage.RTSStudUnits189:FindFirstChild("StudVoxel_King")
 assert(src,"StudVoxel_King not found in ServerStorage.RTSStudUnits189")
 local skins=game.ReplicatedStorage.RTS:FindFirstChild("StudSkins190")
 assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local old=skins:FindFirstChild("StudVoxel_HeroKing");if old then old:Destroy()end
 local model=src:Clone();model.Name="StudVoxel_HeroKing"
 local head,torso,lArm,rArm=model:FindFirstChild("Head"),model:FindFirstChild("Torso"),model:FindFirstChild("LUpperArm"),model:FindFirstChild("RUpperArm")
 assert(head and torso and lArm and rArm,"King pieces missing")
 -- the rig torso's frame gives "forward" (-Z) and "up" for placing pieces
 local rigTorso=torso.CFrame*torso:GetAttribute("RTS_StudOffset189"):Inverse()
 local fwd=Vector3.new(rigTorso.LookVector.X,0,rigTorso.LookVector.Z).Unit
 local face=CFrame.lookAt(Vector3.zero,fwd)
 local n=0
 local function add(anchorPiece,name,size,center,color,material)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(center)*face
  p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  p:SetAttribute("RTS_StudKey189",anchorPiece:GetAttribute("RTS_StudKey189"))
  p:SetAttribute("RTS_StudOffset189",anchorPiece:GetAttribute("RTS_StudOffset189")*anchorPiece.CFrame:ToObjectSpace(p.CFrame))
  p.Parent=model;n+=1
  return p
 end
 -- crown: a band on the head top with five tall points and a ruby at the front
 local hlo,hhi=bounds(head);local hc=(hlo+hhi)/2;local hs=hhi-hlo
 local w=math.max(hs.X,hs.Z)*.82;local band=hs.Y*.16
 local top=hhi.Y
 add(head,"HeroCrownBand",Vector3.new(w,band,w),Vector3.new(hc.X,top+band/2,hc.Z),GOLD,Enum.Material.Metal)
 local right=face.RightVector
 for i=-2,2 do
  local h=band*(i==0 and 2.6 or math.abs(i)==1 and 2 or 1.5)
  add(head,"HeroCrownPoint",Vector3.new(w*.16,h,w*.16),Vector3.new(hc.X,top+band+h/2,hc.Z)+right*(i*w*.21)+fwd*(w*.42),GOLD,Enum.Material.Metal)
  add(head,"HeroCrownPointBack",Vector3.new(w*.16,h*.8,w*.16),Vector3.new(hc.X,top+band+h*.4,hc.Z)+right*(i*w*.21)-fwd*(w*.42),DARK_GOLD,Enum.Material.Metal)
 end
 add(head,"HeroCrownRuby",Vector3.new(w*.2,band*.9,w*.08),Vector3.new(hc.X,top+band/2,hc.Z)+fwd*(w*.52),RUBY,Enum.Material.Neon)
 -- pauldrons on both upper arms
 for _,arm in {lArm,rArm}do
  local lo,hi=bounds(arm);local c=(lo+hi)/2;local s=hi-lo
  add(arm,"HeroPauldron",Vector3.new(span(s,right)*1.35,s.Y*.28,span(s,fwd)*1.35),Vector3.new(c.X,hi.Y-s.Y*.08,c.Z),GOLD,Enum.Material.Metal)
 end
 -- cape from the shoulders down the back, and a gold emblem on the chest
 local tlo,thi=bounds(torso);local tc=(tlo+thi)/2;local ts=thi-tlo
 local depth,width=span(ts,fwd),span(ts,right)
 -- the torso piece is narrow (the coat comes from other pieces): hang the cape shoulder to shoulder
 local function middle(p)local lo,hi=bounds(p);return(lo+hi)/2 end
 local shoulders=math.abs((middle(lArm)-middle(rArm)):Dot(right))
 local capeW=math.max(width,shoulders*.92)
 local capeH=ts.Y*1.9
 add(torso,"HeroCape",Vector3.new(capeW,capeH,.16),Vector3.new(tc.X,thi.Y-capeH/2,tc.Z)-fwd*(depth/2+.1),CRIMSON,Enum.Material.Fabric)
 add(torso,"HeroCapeClasp",Vector3.new(capeW*1.04,ts.Y*.1,.22),Vector3.new(tc.X,thi.Y-ts.Y*.05,tc.Z)-fwd*(depth/2+.1),GOLD,Enum.Material.Metal)
 add(torso,"HeroEmblem",Vector3.new(width*.32,ts.Y*.32,.1),Vector3.new(tc.X,tc.Y+ts.Y*.1,tc.Z)+fwd*(depth/2+.06),GOLD,Enum.Material.Metal)
 model.Parent=skins
 return "StudVoxel_HeroKing built: "..n.." added pieces"
end
return H
