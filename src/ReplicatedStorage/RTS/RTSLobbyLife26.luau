-- Life in the lobby courtyard (client only, cosmetic): townsfolk on the paths, customers at the stalls, a child running
-- laps on the lawn, hens, doves over the walls and banners in the wind. Positions follow the plan in RTSLobbyKeep214,
-- so it only runs in that scene. Everything is anchored, never collides, and is gone when the lobby is.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Materials=require(script.Parent.RTSMaterials)
local L={}
local V3,CF,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local SHIFT=CF(0,0,-1200) -- RTSLobbyWorld.ensure moves the scene here; the positions below are the authored ones
local SKIN={rgb(234,190,150),rgb(196,146,104),rgb(128,88,62)}
local HAIR={rgb(84,56,36),rgb(44,36,32),rgb(176,120,60)}
-- closed loops along the open paths; Speed in studs/s, From = where on the loop they start (0-1)
local WALKS={
 {Path={V3(-64,.2,-35),V3(62,.2,-35),V3(62,.2,-41),V3(-64,.2,-41)},Speed=5,From=.05,Coat=rgb(150,62,54),Hat="Straw",Basket=true},
 {Path={V3(-64,.2,-35),V3(62,.2,-35),V3(62,.2,-41),V3(-64,.2,-41)},Speed=4.4,From=.55,Coat=rgb(66,98,138)},
 {Path={V3(-70,.2,20),V3(70,.2,20),V3(70,.2,24),V3(-70,.2,24)},Speed=5.2,From=.3,Coat=rgb(94,122,66),Hat="Hood"},
 {Path={V3(-70,.2,20),V3(70,.2,20),V3(70,.2,24),V3(-70,.2,24)},Speed=4.6,From=.8,Coat=rgb(176,132,58),Basket=true},
 {Path={V3(-5,.2,-66),V3(5,.2,-66),V3(5,.2,-24),V3(-5,.2,-24)},Speed=4.2,From=.4,Coat=rgb(112,82,120),Hat="Hood"},
 {Path={V3(34,.3,48),V3(54,.3,48),V3(56,.3,68),V3(34,.3,68)},Speed=11,From=0,Coat=rgb(206,96,70),Size=.66}, -- a child running round the birch
}
-- people standing and talking: {position, looks at, coat, hat}
local STANDS={
 {V3(-71,.2,-62),V3(-80,0,-62),rgb(140,84,60)},{V3(-71,.2,-18),V3(-80,0,-18),rgb(74,112,104),"Straw"},
 {V3(-68.5,.2,-20),V3(-71,0,-18),rgb(164,150,120)},{V3(19,.2,-20),V3(22,0,-19),rgb(92,96,140)},{V3(22,.2,-19),V3(19,0,-20),rgb(170,84,72),"Hood"},
}
local HENS={V3(-46,.3,-2),V3(-41,.3,-12),V3(-52,.3,-14),V3(-38,.3,-4)}
local folder,conn,scene,people,hens,doves,banners,quality
local acc=0

local function part(name,size,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=size.Y>=1.5;p.Parent=folder;return p
end
-- A blocky villager ~5 studs tall. Pieces: part, offset from the feet, and which limb swings it about which pivot.
local function person(i,coat,hat,basket,scale)
 local s=scale or 1;local skin,hair=SKIN[i%3+1],HAIR[(i*2)%3+1];local dark=coat:Lerp(Color3.new(),.35)
 local body={}
 local function add(name,size,at,color,limb,pivot)body[#body+1]={Part=part(name,size*s,color),At=CF(at*s),Limb=limb,Pivot=pivot and pivot*s}end
 for _,x in {-.42,.42}do add("Leg",V3(.7,1.5,.75),V3(x,.75,0),rgb(74,60,48),x<0 and"A"or"B",V3(x,1.5,0))end
 add("Coat",V3(1.7,1.9,1),V3(0,2.4,0),coat);add("Skirt",V3(1.8,.5,1.1),V3(0,1.5,0),dark);add("Belt",V3(1.76,.22,1.06),V3(0,1.9,0),rgb(92,62,38))
 for _,x in {-1.1,1.1}do local limb=x<0 and"B"or"A";add("Sleeve",V3(.5,1.2,.6),V3(x,2.7,0),dark,limb,V3(x,3.2,0));add("Hand",V3(.46,.45,.5),V3(x,1.9,0),skin,limb,V3(x,3.2,0))end
 add("Head",V3(1.1,1.1,1.05),V3(0,3.95,0),skin);add("Hair",V3(1.2,.4,1.15),V3(0,4.6,.02),hair)
 for _,x in {-.24,.24}do add("Eye",V3(.14,.2,.06),V3(x,4,-.54),rgb(34,28,26))end
 if hat=="Straw"then add("Brim",V3(2,.18,2),V3(0,4.6,0),rgb(214,180,104));add("Crown",V3(1.25,.5,1.25),V3(0,4.88,0),rgb(200,164,88))
 elseif hat=="Hood"then add("Hood",V3(1.36,.75,1.3),V3(0,4.55,.1),dark);add("HoodBack",V3(1.3,1.1,.35),V3(0,3.9,.62),dark)end
 if basket then add("Basket",V3(1,.6,.8),V3(1.1,1.5,-.35),rgb(170,124,70),"A",V3(1.1,3.2,0));add("Bread",V3(.7,.25,.5),V3(1.1,1.88,-.35),rgb(222,170,96),"A",V3(1.1,3.2,0))end
 return body
end
local function place(body,at,swing,parts,cfs)
 for _,b in body do
  local cf=at
  if b.Limb then cf=at*CF(b.Pivot)*CFrame.Angles(b.Limb=="A"and swing or-swing,0,0)*CF(-b.Pivot)end
  parts[#parts+1]=b.Part;cfs[#cfs+1]=cf*b.At
 end
end
local function length(path)local n=0;for i,a in path do n+=(path[i%#path+1]-a).Magnitude end;return n end
-- Point and heading a distance along a closed path.
local function along(path,d)
 d%=length(path)
 for i,a in path do
  local b=path[i%#path+1];local len=(b-a).Magnitude
  if d<=len then return a:Lerp(b,d/len),(b-a).Unit end
  d-=len
 end
 return path[1],(path[2]-path[1]).Unit
end
do local p,dir=along({V3(0,0,0),V3(4,0,0),V3(4,0,4),V3(0,0,4)},18);assert((p-V3(2,0,0)).Magnitude<.01 and dir.X>.99,"RTSLobbyLife26 path")end

local function step(dt)
 acc+=dt;if acc<(quality=="Low"and 1/15 or 1/30)then return end
 local span=acc;acc=0;local t=os.clock()
 local cam=workspace.CurrentCamera
 if not cam or(cam.CFrame.Position-SHIFT*V3(0,0,10)).Magnitude>260 then return end -- the menu camera sits down in the valley
 local parts,cfs={},{}
 for i,w in people do
  if w.Path then
   w.D+=w.Speed*span
   local at,dir=along(w.Path,w.D);w.Dir=w.Dir and w.Dir:Lerp(dir,math.min(1,span*6))or dir
   if w.Dir.Magnitude<.05 then w.Dir=dir end
   local run=w.Speed>8;local beat=w.D*(run and 1.5 or 1.9);at+=V3(0,math.abs(math.sin(beat))*.12,0)
   place(w.Body,CFrame.lookAt(at,at+w.Dir),math.sin(beat)*(run and .9 or .5),parts,cfs)
  else -- talking: a slow sway, and now and then a hand comes up
   local talk=math.max(0,math.sin(t*.7+i*2.1)-.4)
   place(w.Body,w.At*CFrame.Angles(0,math.sin(t*.5+i)*.12,0),talk*.9+math.sin(t*5+i)*.12*talk,parts,cfs)
  end
 end
 for i,h in hens do
  local cycle=(t*.35+i*.37)%1 -- peck for a while, then stroll on along a small circle
  if cycle<h.Cycle then h.Angle+=.7 end;h.Cycle=cycle
  local walk=math.max(0,(cycle-.6)/.4);local a=h.Angle+.7*walk
  local at=h.Home+V3(math.cos(a),0,math.sin(a))*2.4
  local face=CFrame.lookAt(at,at+V3(-math.sin(a),0,math.cos(a)))
  local neck=face*CF(0,.75,-.35)*CFrame.Angles(walk==0 and-math.max(0,math.sin(t*7+i))*.7 or 0,0,0)*CF(0,-.75,.35)
  for _,b in h.Body do parts[#parts+1]=b[1];cfs[#cfs+1]=(b[3]and neck or face)*b[2]end
 end
 for i,d in doves do
  local a=t*d.Speed+d.Phase;local at=V3(math.cos(a)*d.Radius,d.Height+math.sin(t*.6+i)*3,10+math.sin(a)*d.Radius)
  local cf=CFrame.lookAt(at,at+V3(-math.sin(a),0,math.cos(a)))
  parts[#parts+1]=d.Body;cfs[#cfs+1]=cf
  local flap=math.sin(t*(9+i))*.6
  for _,s in {-1,1}do parts[#parts+1]=d.Wings[s];cfs[#cfs+1]=cf*CFrame.Angles(0,0,s*flap)*CF(s*.75,0,0)end
 end
 for i,cf in cfs do cfs[i]=SHIFT*cf end -- the banners below are already in world space
 if Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")~=true then for _,b in banners do
  local a=math.rad(4)*(math.sin(t*1.4+b.Phase)+.4*math.sin(t*3.1+b.Phase))
  parts[#parts+1]=b.Part;cfs[#cfs+1]=b.Top*CFrame.Angles(a,0,a*.3)*CF(0,-b.Part.Size.Y/2,0)
 end end
 workspace:BulkMoveTo(parts,cfs,Enum.BulkMoveMode.FireCFrameChanged)
end

local function stop()
 if conn then conn:Disconnect();conn=nil end
 for _,b in banners or{}do if b.Part.Parent then b.Part.CFrame=b.Base end end
 if folder then folder:Destroy();folder=nil end
 scene=nil
end
local function start(root)
 scene=root;people,hens,doves,banners={},{},{},{}
 folder=Instance.new("Folder");folder.Name="LobbyLife26";folder.Parent=workspace
 local low=quality=="Low"
 for i,w in WALKS do if not low or i%2==1 then
  people[#people+1]={Body=person(i,w.Coat,w.Hat,w.Basket,w.Size),Path=w.Path,Speed=w.Speed,D=w.From*length(w.Path)}
 end end
 for i,s in STANDS do if not low or i<=2 then
  people[#people+1]={Body=person(i+3,s[3],s[4]),At=CFrame.lookAt(s[1],V3(s[2].X,s[1].Y,s[2].Z))}
 end end
 if not low then
  for i,home in HENS do
   local c=i%2==0 and rgb(240,234,222)or rgb(178,108,60)
   hens[i]={Home=home,Angle=i*1.7,Cycle=0,Body={ -- {part, offset, moves with the pecking head}
    {part("Hen",V3(.8,.7,1.1),c),CF(0,.75,0)},{part("HenTail",V3(.5,.6,.3),c:Lerp(Color3.new(),.2)),CF(0,1.1,.6)},
    {part("HenHead",V3(.45,.6,.45),c),CF(0,1.3,-.55),true},{part("HenComb",V3(.12,.22,.36),rgb(206,54,46)),CF(0,1.7,-.55),true},
    {part("HenBeak",V3(.16,.14,.24),rgb(236,170,60)),CF(0,1.28,-.88),true},{part("HenLegs",V3(.4,.42,.12),rgb(222,160,60)),CF(0,.2,0)}}}
  end
  for i=1,6 do
   local white=rgb(238,238,234)
   doves[i]={Body=part("Dove",V3(.5,.4,1.2),white),Wings={[-1]=part("DoveWing",V3(1.5,.1,.7),white),[1]=part("DoveWing",V3(1.5,.1,.7),white)},
    Radius=38+i*7,Height=38+i*3,Speed=.16+i*.012,Phase=i<4 and i*.16 or 3+i*.16}
  end
 end
 for _,d in root:GetDescendants()do -- courtyard and stairway only; the army's flags are part of the frozen battle
  if d.Name=="Cloth"and d:IsA("BasePart")and not d:GetAttribute("StudSway189")and d.Position.Y>-12 then
   banners[#banners+1]={Part=d,Base=d.CFrame,Top=d.CFrame*CF(0,d.Size.Y/2,0),Phase=(d.Position.X*.31+d.Position.Z*.17)%6.28}
  end
 end
 Materials.shadows(root,quality)
 conn=Run.Heartbeat:Connect(step)
end
-- root = the live lobby scene, or nil when the player is not in the lobby.
function L.update(root)
 if root and not root:GetAttribute("RTS_LobbyKeep214")then root=nil end
 local q=Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced"
 if root==scene and(not root or q==quality)then return end
 if scene then stop()end
 quality=q
 if root then start(root)end
end
return L
