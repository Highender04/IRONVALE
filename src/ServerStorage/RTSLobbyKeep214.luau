-- Pass 214: "Hilltop Keep", the big showpiece lobby (replaces the pass-213 Compact Hub).
-- A walled courtyard on a terraced grassy hill with the royal keep behind the spawn and every station around the plaza.
-- From the north overlook (the war horn = Play) you look down on a valley where a blue and a red army face each other
-- across a river, with an enemy keep on the far hill. All buildings, props and troops are the game's stud-voxel models
-- (RTSStudLobbyBuilder189.place and RTSStudUnits189), so it stays light: mostly shared meshes.
-- Use in Studio Edit: require(game.ServerStorage.RTSLobbyKeep214).install(true) saves "Hilltop Keep" in the lobby
-- library and makes it the active lobby (the previous one moves to RTSLobbyHistory). Pass nothing to only save it.
local SS=game:GetService("ServerStorage")
local Markers=require(SS.RTSLobbyMarkers74)
local Art=require(SS.RTSStudLobbyBuilder189)
local UNITS=SS.RTSStudUnits189
local V=Vector3.new
local rgb=Color3.fromRGB
local K={}

local VALLEY=-60 -- valley floor; the courtyard is at 0
local FIELD=-245 -- z of the battle line and bridge, clear of the hill's lowest terrace (z about -182)
local BLUE,RED=rgb(46,92,196),rgb(196,58,52)
local C={
 rock=rgb(138,128,114),dirt=rgb(128,96,64),rockDark=rgb(106,98,90),grass=rgb(86,168,64),stone=rgb(172,169,161),stoneLight=rgb(208,203,192),
 stoneDark=rgb(124,121,114),sand=rgb(214,196,152),wood=rgb(146,94,52),woodDark=rgb(98,64,40),water=rgb(58,122,182),
 gold=rgb(240,196,80),cream=rgb(244,236,214),crystal=rgb(150,120,255),
}

-- Stud-voxel parts: Art.restyle gives the Citadel's moulded plastic with square studs on the top face.
local function part(parent,name,size,cf,color,opts)
 opts=opts or {}
 local p=Instance.new(opts.Class or"Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Material=opts.Material or Enum.Material.Limestone
 p.Anchored=true;p.CanCollide=opts.Collide~=false;p.CanTouch=false;p.CastShadow=opts.Shadow~=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 if opts.Hidden then p.Transparency=1;p.CastShadow=false else Art.restyle(p)end
 if color then p.Color=color end
 if opts.Neon then p.Material=Enum.Material.Neon;p.CastShadow=false end
 if opts.Walk then p:SetAttribute("RTS_WalkSurface",true)end
 p.Parent=parent;return p
end
local function group(parent,name)
 local m=Instance.new("Model");m.Name=name;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m.Parent=parent;return m
end
local function at(x,y,z,yaw)return CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(yaw or 0),0)end
local function upright(cf)return cf*CFrame.Angles(0,0,math.pi/2)end -- cylinders run along X
local function cloth(m,colour)for _,d in m:GetDescendants()do if d:IsA("BasePart")and d.Name:find("TeamCloth")then d.Color=colour end end;return m end

-- An art-library model standing on (x,y,z), h studs tall; yaw 0 = front faces north (-Z), -90 = east, 90 = west.
local function put(parent,kind,x,y,z,h,yaw)
 return Art.place(kind,parent,V(x,y+h/2,z),V(h,h,h),"height",nil,math.rad(yaw or 0))
end
-- Banner cloth is a red crown texture; other colours drop the texture for plain cloth (only used far away).
local function banner(parent,x,y,z,h,yaw,colour)
 local m=put(parent,"Banner",x,y,z,h,yaw)
 local c=m:FindFirstChild("Cloth",true);if colour and c then c.TextureID="";c.Color=colour end
 return m
end
-- Meshes never collide, so solid buildings get one invisible box over their footprint.
local function solid(m,shrink)
 local cf,s=m:GetBoundingBox();shrink=shrink or .8
 part(m,"Scenery collision",V(s.X*shrink,s.Y,s.Z*shrink),cf,nil,{Hidden=true})
 return m
end
-- lobby pass 9: the valley battle is a still from the middle of the fight, not two parade grids facing off. The library
-- units are rigid limb meshes without joints, so a pose turns each limb group about its shoulder or hip.
local function unit(parent,kind,x,z,yaw,colour,scale)
 local m=UNITS:FindFirstChild("StudVoxel_"..kind):Clone();m.Name=kind
 for _,d in m:GetDescendants()do
  if d:IsA("BasePart")then d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false;d.CastShadow=false
  elseif d:IsA("LuaSourceContainer")or d:IsA("Motor6D")then d:Destroy()end
 end
 m:ScaleTo(m:GetScale()*(scale or 2)) -- library models are not stored at scale 1
 local cf,s=m:GetBoundingBox();local bottom=m:GetPivot():PointToObjectSpace(cf.Position-V(0,s.Y/2,0))
 m:PivotTo(at(x,VALLEY,z,yaw)*CFrame.new(-bottom))
 cloth(m,colour).Parent=parent
 return m
end

-- Cliff-sided hill: terraced rock bands with grass ledges, pines and boulders, jittered so it reads as natural rock.
local function hill(static,rng,name,x0,x1,z0,z1,summit,run,clear)
 -- low stud terraces all round (small steps, ragged edges, rounded corners) instead of tall cliffs or one flat ramp
 local g=group(static,name)
 local drop=summit-VALLEY
 -- z-fighting pass: the core stops 1 under the summit (it shared its top face with the grass), and the main hill
 -- (clear) gets no summit grass because the courtyard floor fills exactly the same box
 part(g,"Hill core",V(x1-x0,drop,z1-z0),CFrame.new((x0+x1)/2,VALLEY-1+drop/2,(z0+z1)/2),C.rockDark,{Material=Enum.Material.Slate})
 if not clear then part(g,"Summit grass",V(x1-x0,1,z1-z0),CFrame.new((x0+x1)/2,summit-.5,(z0+z1)/2),C.grass,{Material=Enum.Material.Grass})end
 local trees=group(static,name.." woods")
 local n=math.max(3,math.round(drop/6));local step=run/n
 for k=1,n do
  local out=k*step;local top=summit-drop*k/n
  for side=1,4 do
   local alongX=side<=2
   local face=side==1 and z0 or side==2 and z1 or side==3 and x0 or x1
   local sign=(side==1 or side==3)and-1 or 1
   local a0,a1=(alongX and x0 or z0)-out*.6,(alongX and x1 or z1)+out*.6
   local a=a0
   while a<a1-.5 do
    local len=math.min(rng:NextNumber(20,36),a1-a);local depth=out+rng:NextNumber(-1.5,1.5);local t=top+rng:NextNumber(-.5,.5)
    if clear and side==1 then -- the stairway and its parapets fill x -9..9 down to the valley: no terrace there (grass poked through the treads)
     if a<-9 and a+len>-9 then len=-9-a elseif a>=-9 and a<9 then a=9;len=math.min(len,a1-a)end
    end
    local mid=a+len/2;local off=face+sign*depth/2
    local cx,cz=alongX and mid or off,alongX and off or mid
    local sx,sz=alongX and len or depth,alongX and depth or len
    t=math.floor(t*10+.5)/10+(alongX and 0 or .05) -- rings from the two axes overlap at the corners: keep their tops >=.05 apart (z-fighting)
    local foot=k==n -- the outer ring sits at valley level: its slabs only flickered against the ground, keep the dressing
    local rockTone,grassTone=C.rock:Lerp(C.rockDark,rng:NextNumber(0,.7)),C.grass:Lerp(rgb(120,186,76),rng:NextNumber(0,.35)) -- drawn even for the foot ring so later random picks stay put
    if not foot then part(g,"Terrace",V(sx,t-VALLEY,sz),CFrame.new(cx,(t+VALLEY)/2-1,cz),rockTone,{Material=Enum.Material.Slate})end -- lobby pass 5: rock faces, not brown slabs
    local lip=alongX and 1.2 or 1.25;local lx,lz=alongX and 0 or sign*lip/2,alongX and sign*lip/2 or 0
    if not foot then part(g,"Terrace grass",V(sx+(alongX and 0 or lip),1,sz+(alongX and lip or 0)),CFrame.new(cx+lx,t-.5,cz+lz),grassTone,{Material=Enum.Material.Grass})end
    if foot then t=VALLEY end
    local r=rng:NextNumber()
    if r<.45 then -- dressing on the outer strip of this step
     local w=rng:NextNumber(-len/3,len/3);local e=face+sign*(depth-step/2)
     local ex,ez=alongX and mid+w or e,alongX and e or mid+w
     local view=clear and side==1 and k<=n/2 -- keep the overlook's view clear
     if clear and side==1 and math.abs(ex)<20 then -- the stairway runs up the middle of this face
     elseif not view and r<.2 then put(trees,"Pine",ex,t,ez,rng:NextNumber(16,26),rng:NextNumber(0,360))
     elseif r<.33 then put(trees,"Bush",ex,t,ez,rng:NextNumber(5,8),rng:NextNumber(0,360))
     else put(trees,"Rocks",ex,t,ez,rng:NextNumber(4,7),rng:NextNumber(0,360))end
    end
    a+=len
   end
  end
 end
end

local ARM={R={"RUpperArm","RForearm","RHand"},L={"LUpperArm","LForearm","LHand"}}
local LEG={R={"RThigh","RShin","RFoot"},L={"LThigh","LShin","LFoot"}}
-- turn a limb group about the joint at the top of its first piece; counter then turns the held weapon about the grip
local function swing(m,names,a,counter)
 local top,fore=m:FindFirstChild(names[1]),m:FindFirstChild(names[2])
 if not top then return end
 local R=m:GetPivot().Rotation
 local function about(pos,ang,only)
  local j=CFrame.new(pos)*R;local t=j*CFrame.Angles(math.rad(ang),0,0)*j:Inverse()
  for _,p in m:GetChildren()do
   if p:IsA("BasePart")and table.find(only,(p.Name:gsub("_TeamCloth$","")))then p.CFrame=t*p.CFrame end
  end
 end
 about(top.CFrame*V(0,top.Size.Y/2,0),a,names)
 if counter and fore then about(fore.CFrame*V(0,-fore.Size.Y/2,0),counter,{names[3]})end
end
local function bottom(m)
 local y=math.huge
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  local h,c=p.Size/2,p.CFrame
  y=math.min(y,c.Y-math.abs(c.RightVector.Y)*h.X-math.abs(c.UpVector.Y)*h.Y-math.abs(c.LookVector.Y)*h.Z)
 end end
 return y
end
local function tilt(m,pitch,roll,y)
 local p=m:GetPivot();local j=CFrame.new(p.X,bottom(m),p.Z)*p.Rotation
 m:PivotTo(j*CFrame.Angles(math.rad(pitch),0,math.rad(roll or 0))*j:Inverse()*p)
 m:PivotTo(m:GetPivot()+V(0,(y or VALLEY)-bottom(m),0))
end
-- arm angles: + swings forward and up; the second number turns the weapon (sword, spear, bow) about the hand
local POSE={
 raise={R={150,-100}},strike={R={75,-153}},thrust={R={60,-140}},stab={R={-40,-25}},
 aim={L={100,-80},R={85}},shield={L={55},R={150,-100}},horn={R={115}},rally={R={165,-150}},
}
local function fighter(parent,kind,x,z,tx,tz,colour,pose,o)
 o=o or {}
 local m=unit(parent,kind,x,z,math.deg(math.atan2(-(tx-x),-(tz-z))),colour,o.scale)
 local p=POSE[pose]
 if p then for side,a in p do swing(m,ARM[side],a[1],a[2])end end
 if o.stride~=false then swing(m,LEG.L,o.stride or 24);swing(m,LEG.R,-(o.stride or 24)*.8)end
 tilt(m,o.lean or-10,o.roll,o.y)
 return m
end
local function fallen(parent,rng,kind,x,z,colour)
 local m=unit(parent,kind,x,z,rng:NextNumber(0,360),colour)
 swing(m,ARM.R,rng:NextNumber(60,170));swing(m,ARM.L,rng:NextNumber(-20,90))
 tilt(m,rng:NextNumber()<.5 and 86 or-86,rng:NextNumber(-15,15),VALLEY-.4)
end
local function arrow(parent,pos,dir)
 local cf=CFrame.lookAt(pos,pos+dir)
 part(parent,"Arrow",V(.3,.3,4.2),cf,rgb(96,70,44),{Collide=false,Shadow=false})
 part(parent,"Arrow head",V(.5,.5,.7),cf*CFrame.new(0,0,-2.3),rgb(70,72,78),{Collide=false,Shadow=false})
 part(parent,"Fletching",V(1,.12,1),cf*CFrame.new(0,0,1.8),rgb(236,228,210),{Collide=false,Shadow=false})
end
-- a volley frozen on its way down: arrows spread along the falling half of one arc
local function volley(parent,rng,x0,x1,z,height,n)
 for _=1,n do
  local t=rng:NextNumber(.42,.78);local dz=rng:NextNumber(-22,22)
  local pos=V(x0+(x1-x0)*t+rng:NextNumber(-3,3),VALLEY+14+4*height*t*(1-t)+rng:NextNumber(-2,2),z+dz)
  arrow(parent,pos,V(x1-x0,4*height*(1-2*t),0).Unit)
 end
end
local function smoke(parent,rate,size)
 local e=Instance.new("ParticleEmitter");e.Name="Battle smoke";e.Texture="rbxasset://textures/particles/smoke_main.dds"
 e.Rate=rate;e.Lifetime=NumberRange.new(4,7);e.Speed=NumberRange.new(2,4);e.SpreadAngle=Vector2.new(20,20)
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size),NumberSequenceKeypoint.new(1,size*3)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)})
 e.Color=ColorSequence.new(rgb(84,78,72));e.LightInfluence=1;e.Parent=parent;return e
end
-- a catapult stone in flight: burning, with a trail of smoke puffs back along its arc
local function stone(parent,from,to,height,t)
 local function arc(u)return from:Lerp(to,u)+V(0,4*height*u*(1-u),0)end
 local ball=part(parent,"Catapult stone",V(4.5,4.5,4.5),CFrame.new(arc(t)),rgb(92,88,82),{Class="Part",Collide=false})
 ball.Shape=Enum.PartType.Ball;ball.Color=rgb(58,52,48)
 local ember=part(parent,"Stone embers",V(5.4,5.4,5.4),ball.CFrame,rgb(255,120,30),{Class="Part",Collide=false,Neon=true})
 ember.Shape=Enum.PartType.Ball;ember.Transparency=.55
 local fire=Instance.new("Fire");fire.Size=8;fire.Heat=6;fire.Color=rgb(255,140,40);fire.SecondaryColor=rgb(255,60,20);fire.Parent=ball
 local light=Instance.new("PointLight");light.Color=rgb(255,140,60);light.Range=18;light.Brightness=3;light.Parent=ball
 for i=1,7 do
  local puff=part(parent,"Stone trail",V(1,1,1)*(2.4+i*.7),CFrame.new(arc(t-i*.025)),rgb(78,72,68),{Class="Part",Collide=false,Shadow=false})
  puff.Shape=Enum.PartType.Ball;puff.Material=Enum.Material.SmoothPlastic;puff.Transparency=.3+i*.09
 end
end
-- the moment a stone lands: flash, fire, smoke and clods of earth thrown out of the crater
local function impact(parent,rng,c)
 local flash=part(parent,"Impact flash",V(9,9,9),CFrame.new(c+V(0,2,0)),rgb(255,170,70),{Class="Part",Collide=false,Neon=true})
 flash.Shape=Enum.PartType.Ball;flash.Transparency=.3
 local fire=Instance.new("Fire");fire.Size=12;fire.Heat=9;fire.Color=rgb(255,150,50);fire.SecondaryColor=rgb(200,60,20);fire.Parent=flash
 smoke(flash,6,6)
 for i=1,12 do
  local a=i/12*math.pi*2+rng:NextNumber(-.2,.2);local r=rng:NextNumber(4,11)
  part(parent,"Thrown earth",V(1,1,1)*rng:NextNumber(1.4,3),CFrame.new(c+V(math.cos(a)*r,rng:NextNumber(3,15),math.sin(a)*r))*CFrame.Angles(rng:NextNumber(0,6),rng:NextNumber(0,6),0),rgb(110,86,60),{Collide=false,Material=Enum.Material.Ground})
 end
end

-- a straight glowing segment between two points (lightning bolt pieces)
local function beam(parent,name,a,b,w,color,transp)
 local p=part(parent,name,V(w,w,(b-a).Magnitude+w*.5),CFrame.lookAt((a+b)/2,b),color,{Class="Part",Collide=false,Neon=true})
 p.Transparency=transp or 0;return p
end
-- pass 228: a blue wizard's lightning strike, frozen the instant it hits: storm cloud, jagged bolt with branches, flash, scorch
local function lightning(parent,rng,c)
 local top=c+V(0,78,0)
 for i=1,16 do -- a soft grey thunderhead: pale billows on top, darker underneath (the first pass read as black balls)
  local a=i/16*math.pi*2+rng:NextNumber(-.3,.3);local r=rng:NextNumber(3,17);local y=rng:NextNumber(-3,5)
  local tone=math.clamp(.55+y/12+rng:NextNumber(-.06,.06),.35,.9)
  local puff=part(parent,"Storm cloud",V(1,1,1)*rng:NextNumber(8,18),CFrame.new(top+V(math.cos(a)*r,y,math.sin(a)*r*.7)),Color3.fromRGB(112,116,132):Lerp(Color3.fromRGB(214,218,228),tone),{Class="Part",Collide=false,Shadow=false})
  puff.Shape=Enum.PartType.Ball;puff.Material=Enum.Material.SmoothPlastic;puff.Transparency=.08
 end
 local core=rgb(236,244,255);local glow=rgb(130,170,255)
 local function bolt(from,to,steps,w,jag)
  local last=from
  for i=1,steps do
   local u=i/steps;local pt=from:Lerp(to,u)
   if i<steps then pt+=V(rng:NextNumber(-jag,jag),rng:NextNumber(-1,1),rng:NextNumber(-jag,jag))end
   beam(parent,"Lightning bolt",last,pt,w,core)
   beam(parent,"Lightning glow",last,pt,w*3.2,glow,.62)
   last=pt
  end
 end
 bolt(top-V(0,4,0),c,11,.9,5)
 for _=1,3 do -- forks off the main bolt
  local y=rng:NextNumber(.3,.65);local from=top:Lerp(c,y)
  local ang=rng:NextNumber(0,math.pi*2)
  bolt(from,from+V(math.cos(ang)*rng:NextNumber(10,16),-rng:NextNumber(10,20),math.sin(ang)*rng:NextNumber(10,16)),4,.45,2.5)
 end
 local flash=part(parent,"Lightning flash",V(10,10,10),CFrame.new(c+V(0,2,0)),glow,{Class="Part",Collide=false,Neon=true})
 flash.Shape=Enum.PartType.Ball;flash.Transparency=.35
 local light=Instance.new("PointLight");light.Color=glow;light.Range=40;light.Brightness=4;light.Parent=flash
 local spark=Instance.new("ParticleEmitter");spark.Name="Lightning sparks";spark.Texture="rbxasset://textures/particles/sparkles_main.dds"
 spark.Rate=30;spark.Lifetime=NumberRange.new(.4,.9);spark.Speed=NumberRange.new(10,22);spark.SpreadAngle=Vector2.new(180,180)
 spark.Color=ColorSequence.new(core,glow);spark.LightEmission=1;spark.Size=NumberSequence.new(1.2,0);spark.Parent=flash
 local scorch=part(parent,"Lightning scorch",V(.3,16,16),CFrame.new(c+V(0,.1,0))*CFrame.Angles(0,0,math.pi/2),rgb(34,30,30),{Class="Part",Collide=false,Shadow=false})
 scorch.Shape=Enum.PartType.Cylinder;scorch.Material=Enum.Material.SmoothPlastic
 for i=1,8 do -- earth and sparks blasted out of the strike point
  local a=i/8*math.pi*2+rng:NextNumber(-.3,.3);local r=rng:NextNumber(3,8)
  part(parent,"Thrown earth",V(1,1,1)*rng:NextNumber(1.2,2.4),CFrame.new(c+V(math.cos(a)*r,rng:NextNumber(2,9),math.sin(a)*r))*CFrame.Angles(rng:NextNumber(0,6),rng:NextNumber(0,6),0),rgb(70,58,46),{Collide=false,Material=Enum.Material.Ground})
 end
end
-- pass 228: a red wizard's Frost Nova bursting under the blue knights' charge: frost disc, ice shards, icy mist
local function frost(parent,rng,c,radius)
 local ice=rgb(150,214,255);local deep=rgb(70,150,230)
 local disc=part(parent,"Frost ground",V(.4,radius*2,radius*2),CFrame.new(c+V(0,.2,0))*CFrame.Angles(0,0,math.pi/2),rgb(186,224,248),{Class="Part",Collide=false,Shadow=false})
 disc.Shape=Enum.PartType.Cylinder;disc.Material=Enum.Material.Ice;disc.Transparency=.15
 local ring=part(parent,"Frost ring",V(.5,radius*2.1,radius*2.1),disc.CFrame,ice,{Class="Part",Collide=false,Neon=true})
 ring.Shape=Enum.PartType.Cylinder;ring.Transparency=.55
 for i=1,22 do -- shards bursting outward, leaning away from the centre, bigger toward the rim
  local a=i/22*math.pi*2+rng:NextNumber(-.15,.15);local r=rng:NextNumber(.35,1)*radius
  local h=rng:NextNumber(5,10)*(.6+r/radius)
  local base=c+V(math.cos(a)*r,0,math.sin(a)*r)
  local cf=CFrame.lookAt(base,base+V(math.cos(a),0,math.sin(a)))*CFrame.Angles(math.rad(-rng:NextNumber(30,60)),0,0)
  local sh=part(parent,"Ice shard",V(2,2,h)*rng:NextNumber(.8,1.3),cf*CFrame.new(0,0,-h/2),i%2==0 and deep or ice,{Class="Part",Collide=false})
  sh.Material=Enum.Material.Glass;sh.Transparency=.1
 end
 local mist=Instance.new("ParticleEmitter");mist.Name="Frost mist";mist.Texture="rbxasset://textures/particles/smoke_main.dds"
 mist.Rate=8;mist.Lifetime=NumberRange.new(3,5);mist.Speed=NumberRange.new(1,3);mist.SpreadAngle=Vector2.new(60,60)
 mist.Size=NumberSequence.new(5,12);mist.Transparency=NumberSequence.new(.55,1);mist.Color=ColorSequence.new(rgb(225,242,255));mist.Parent=ring
 local glint=Instance.new("ParticleEmitter");glint.Name="Frost glints";glint.Texture="rbxasset://textures/particles/sparkles_main.dds"
 glint.Rate=14;glint.Lifetime=NumberRange.new(1,2);glint.Speed=NumberRange.new(1,4);glint.Color=ColorSequence.new(rgb(240,250,255));glint.LightEmission=1;glint.Size=NumberSequence.new(.8,0);glint.Parent=ring
 local light=Instance.new("PointLight");light.Color=ice;light.Range=26;light.Brightness=1.5;light.Parent=ring
end

local function battle(parent)
 local rng=Random.new(2149)
 local B,R=BLUE,RED
 local DECK=-57 -- bridge deck top
 -- the clash on the bridge: pairs locked in combat, red pushing west
 for i,x in {-15,-9,-3,3,9,15}do
  for _,z in {FIELD-3.5,FIELD+3.5}do
   local bx,rx=x-2.6,x+2.6
   local jit=rng:NextNumber(-1,1)
   local bp=({"strike","raise","shield","thrust"})[rng:NextInteger(1,4)]
   local rp=({"raise","strike","thrust","shield"})[rng:NextInteger(1,4)]
   local bk=bp=="thrust"and"Spearman"or bp=="shield"and"Shieldman"or"Swordsman"
   local rk=rp=="thrust"and"Spearman"or rp=="shield"and"Shieldman"or"Swordsman"
   if (i+math.floor(z))%3~=0 then
    fighter(parent,bk,bx,z+jit,rx,z,B,bp,{y=DECK,lean=-14,roll=rng:NextNumber(-6,6)})
    fighter(parent,rk,rx,z-jit,bx,z,R,rp,{y=DECK,lean=-14,roll=rng:NextNumber(-6,6)})
   end
  end
 end
 -- melee spilling off both ends of the bridge and into the shallows
 for _,c in {{-30,FIELD-16},{-34,FIELD+14},{-26,FIELD+26},{28,FIELD-20},{33,FIELD+12},{-7,FIELD-24},{6,FIELD+22},{-40,FIELD-30}}do
  local x,z=c[1],c[2];local ang=rng:NextNumber(0,math.pi*2);local dx,dz=math.cos(ang)*2.8,math.sin(ang)*2.8
  local wade=math.abs(x)<13 and VALLEY-2.4 or nil
  local poses={"raise","strike","thrust","stab","shield"}
  local function kind(p)return p=="thrust"and"Spearman"or p=="shield"and"Shieldman"or(rng:NextNumber()<.25 and"Knight"or"Swordsman")end
  local bp,rp=poses[rng:NextInteger(1,5)],poses[rng:NextInteger(1,5)]
  fighter(parent,kind(bp),x-dx,z-dz,x+dx,z+dz,B,bp,{y=wade,lean=-12})
  fighter(parent,kind(rp),x+dx,z+dz,x-dx,z-dz,R,rp,{y=wade,lean=-12})
 end
 -- spear walls pressing toward the river, loose and staggered
 for s,col in {[-1]=B,[1]=R}do
  for i=-4,4 do
   local x=s*rng:NextNumber(42,50);local z=FIELD+i*8+rng:NextNumber(-2,2)
   if math.abs(i)>1 then fighter(parent,i%2==0 and"Spearman"or"Shieldman",x,z,x-s*20,z+rng:NextNumber(-6,6),col,i%2==0 and"thrust"or"shield",{lean=-16,stride=30})end
  end
  -- archers loosing over the river; their volley is in the air above the fight
  for i=-3,3 do
   local x=s*rng:NextNumber(62,70);local z=FIELD+i*9+rng:NextNumber(-2,2)
   fighter(parent,i%2==0 and"Bowman"or"Crossbowman",x,z,0,z,col,"aim",{lean=4,stride=18})
  end
  volley(parent,rng,s*64,-s*40,FIELD,34,14)
  -- the King rallies from behind the line; commander and hornbearer beside him
  fighter(parent,"King",s*84,FIELD,0,FIELD,col,"rally",{scale=2.2,lean=-4})
  fighter(parent,"Commander",s*80,FIELD+8,0,FIELD+4,col,"raise",{lean=-6})
  fighter(parent,"Hornbearer",s*80,FIELD-8,0,FIELD-4,col,"horn",{lean=6,stride=12})
  for i,kind in {"Trebuchet","Catapult","Ballista","Trebuchet"}do unit(parent,kind,s*90,FIELD-24+i*14,s<0 and-90 or 90,col,2.4)end
 end
 -- blue knights charging along the near bank into red's flank
 for i=0,5 do
  local x=-22+(i%3)*7+rng:NextNumber(-1.5,1.5);local z=FIELD-34-math.floor(i/3)*8
  fighter(parent,"Knight",x,z,x+40,z+18,B,i%2==0 and"raise"or"strike",{lean=-20,stride=34})
 end
 -- the fallen
 for i,c in {{-22,FIELD-8},{-36,FIELD+4},{24,FIELD+6},{38,FIELD-10},{-10,FIELD+30},{12,FIELD-30},{-48,FIELD+20},{30,FIELD+28}}do
  fallen(parent,rng,({"Swordsman","Spearman","Shieldman","Swordsman"})[i%4+1],c[1],c[2],i%2==0 and B or R)
 end
 -- a red catapult stone about to land in the blue line, and the last one landing now
 local fx=group(parent,"Battle effects")
 stone(fx,V(90,VALLEY+12,FIELD+10),V(-46,VALLEY,FIELD+18),44,.62)
 stone(fx,V(-90,VALLEY+14,FIELD-10),V(40,VALLEY,FIELD-30),50,.4)
 impact(fx,rng,V(-24,VALLEY,FIELD+10))
 -- pass 228: spells. Lightning hits the red spear wall; a Frost Nova freezes the blue knights' charge.
 lightning(fx,rng,V(46,VALLEY,FIELD+6))
 for _,c in {{42,FIELD+3,-60},{50,FIELD+10,55}}do
  local m=fighter(parent,"Spearman",c[1],c[2],46,FIELD+6,R,"raise",{stride=40})
  tilt(m,c[3],rng:NextNumber(-30,30),VALLEY+rng:NextNumber(4,8)) -- flung by the strike
 end
 frost(fx,rng,V(-15,VALLEY+.8,FIELD-38),15) -- sits on the river surface (y about VALLEY+.6): the nova freezes the water
 for _,c in {{-20,FIELD+14,40},{-29,FIELD+7,-55}}do
  local m=fighter(parent,"Swordsman",c[1],c[2],-24,FIELD+10,B,"raise",{stride=40})
  tilt(m,c[3],rng:NextNumber(-30,30),VALLEY+rng:NextNumber(5,9)) -- thrown off their feet by the blast
 end
end

-- lobby pass 29: a paved castle yard. The brown slab, and the green lawn after it, both read as an empty plastic sheet.
-- Now: big worn flagstones, lighter cobbled paths, a ringed plaza, and every tree in a raised bed. Edit-time; run again
-- it replaces its own work.
local CALM={["Dais top"]=rgb(126,119,106),Dais=rgb(106,99,87),Merlon=rgb(128,121,107),Parapet=rgb(114,107,96),Tread=rgb(126,118,104),Stair=rgb(104,97,86),
 ["Parapet pillar"]=rgb(106,99,88),["Pillar cap"]=rgb(130,122,108),Landing=rgb(122,115,101),["Bridge rail"]=rgb(126,119,105),["Bridge deck"]=rgb(114,107,95),["Bridge post"]=rgb(98,92,82),["Bridge pier"]=rgb(98,92,82),
 ["Battle road"]=rgb(134,114,88),River=rgb(66,108,132),["River bank"]=rgb(120,104,80)}
local function block(parent,name,x,z,sx,sz,y0,y1,color,yaw,shadow)
 local p=Instance.new("Part");p.Name=name;p.Size=V(sx,y1-y0,sz);p.CFrame=CFrame.new(x,(y0+y1)/2,z)*CFrame.Angles(0,yaw or 0,0);p.Color=color
 p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=shadow==true;p.Parent=parent;return p
end
local function walk(p)p.CanCollide=true;p.CanQuery=true;p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_SurfaceOverride70",true)end -- the override stops RTSWorldLook201 repainting it
local function plain(p,color)
 local t=p:FindFirstChild("Studs189");if t then t:Destroy()end
 p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p:SetAttribute("RTS_SurfaceOverride70",true)
end
function K.ground(root)
 local rng=Random.new(27);local court=root.Static.Courtyard;local floor=court["Courtyard floor"]
 assert((floor.Position-V(0,-.5,15)).Magnitude<.1,"K.ground works on the authored scene (Edit)")
 for _,p in court:GetChildren()do if p~=floor then p:Destroy()end end
 local GROUT=rgb(92,85,74)
 local FLAG={rgb(116,110,100),rgb(124,117,105),rgb(108,103,95),rgb(130,122,109)}
 local COBBLE={rgb(150,142,126),rgb(162,152,134),rgb(140,133,121),rgb(170,159,139)}
 plain(floor,GROUT)
 local function plazaDist(x,z)return math.sqrt(x*x+(z+8)^2)end
 local paths={{-8,8,-74,70,"z"},{-82,82,-45,-31,"x"},{-82,82,16,28,"x"}}
 local function onPath(x,z,m)
  if plazaDist(x,z)<22+m then return true end
  for _,p in paths do if x>p[1]-m and x<p[2]+m and z>p[3]-m and z<p[4]+m then return true end end
  return false
 end
 -- the yard: rows of flagstones; a few are missing or sunk
 local z=-98
 while z<128 do
  local d=rng:NextNumber(5.5,8);local x=-119+rng:NextNumber(-3,0)
  while x<118 do
   local w=rng:NextNumber(6,10)
   if not onPath(x+w/2,z+d/2,1)and rng:NextNumber()>.03 then
    block(court,"Flagstone",x+w/2,z+d/2,w-.3,d-.3,-.2,rng:NextNumber(.06,.16),FLAG[rng:NextInteger(1,4)],rng:NextNumber(-.012,.012))
   end
   x+=w
  end
  z+=d
 end
 -- cobbled paths: rows of uneven stones; edge stones wander and some are gone
 for i,p in paths do
  local along=p[5];local a0,a1=along=="z"and p[3]or p[1],along=="z"and p[4]or p[2];local c0,c1=along=="z"and p[1]or p[3],along=="z"and p[2]or p[4]
  local len,wide=a1-a0,c1-c0
  walk(block(court,"Path bed",(p[1]+p[2])/2,(p[3]+p[4])/2,along=="z"and wide or len,along=="z"and len or wide,-.2,.18+i*.01,GROUT))
  local a=a0
  while a<a1 do
   local d=rng:NextNumber(3,4.2);local c=c0+rng:NextNumber(-.9,.5)
   while c<c1-1 do
    local w=rng:NextNumber(2.8,4.6);if c1-c-w<1.8 then w=c1-c+rng:NextNumber(-.5,.9)end
    local sx,sz=along=="z"and c+w/2 or a+d/2,along=="z"and a+d/2 or c+w/2
    if not(plazaDist(sx,sz)<22 or i>1 and math.abs(sx)<9.5)then
     block(court,"Cobble",sx,sz,(along=="z"and w or d)-.3,(along=="z"and d or w)-.3,-.2,.3+rng:NextNumber(0,.08),COBBLE[rng:NextInteger(1,4)],rng:NextNumber(-.03,.03))
    end
    c+=w
   end
   a+=d
  end
 end
 local bed=block(court,"Plaza bed",0,-8,42,42,-.04,.26,GROUT);walk(bed);bed.Shape=Enum.PartType.Cylinder;bed.Size=V(.3,42,42);bed.CFrame*=CFrame.Angles(0,0,math.pi/2)
 for i,r in {8.3,12.2,16.1,20}do
  local n=math.floor(2*math.pi*r/4.6)
  for k=1,n do
   local t=(k+i*.37)/n*2*math.pi
   block(court,"Cobble",math.cos(t)*r,-8+math.sin(t)*r,3.55,2*math.pi*r/n-.35,.1,.38+rng:NextNumber(0,.05),COBBLE[(k+i)%4+1]:Lerp(COBBLE[2],.4),-t)
  end
 end
 -- every tree in a raised bed; the other props stand on the paving
 local BLOOM={rgb(238,234,220),rgb(226,182,84),rgb(196,96,86),rgb(146,124,190)}
 for _,m in root.Static["Plaza life"]:GetChildren()do if m:IsA("Model")then
  local cf,s=m:GetBoundingBox();local x,zz=cf.X,cf.Z;local tree=m.Name:find("Oak")or m.Name:find("Cherry")or m.Name:find("Birch")
  local y=tree and 1.15 or onPath(x,zz,0)and .3 or .1
  if tree then
   local p=m:GetPivot();local half=m.Name:find("Birch")and 5.5 or 8
   local kerb=block(court,"Bed kerb",x,zz,half*2,half*2,0,1.1,rgb(146,138,122),0,true);kerb.CanCollide=true
   block(court,"Bed soil",x,zz,half*2-1.8,half*2-1.8,1,1.2,rgb(84,68,50))
   for _=1,11 do
    local side=rng:NextInteger(1,4);local a,b=rng:NextNumber(-half+1.6,half-1.6),half-rng:NextNumber(1.4,2.4)
    local fx,fz=x+(side==1 and a or side==2 and a or side==3 and b or-b),zz+(side==1 and b or side==2 and-b or a)
    local h=rng:NextNumber(.5,1.1);block(court,"Tuft",fx,fz,.5,.5,1.2,1.2+h,rgb(84,112,62):Lerp(rgb(120,138,80),rng:NextNumber()),rng:NextNumber(0,1.5))
    if rng:NextNumber()<.6 then block(court,"Flower",fx,fz,.7,.7,1.2+h,1.65+h,BLOOM[rng:NextInteger(1,4)],rng:NextNumber(0,1.5))end
   end
  end
  if plazaDist(x,zz)>24 or tree then m:PivotTo(m:GetPivot()+V(0,y-(cf.Y-s.Y/2),0))end
 end end
 for _,p in root.Static:GetDescendants()do if p:IsA("BasePart")and CALM[p.Name]then plain(p,CALM[p.Name])end end
 for _,l in root.Static["Plaza life"]:GetDescendants()do if l:IsA("PointLight")then l.Brightness=.4;l.Range=13 end end -- lamps by day: a hint, not a pool
end

-- lobby pass 29: the land around the battle. The hill was a stepped pyramid on a flat green sheet; now a rocky crag
-- carries the castle over a dry steppe, churned to mud where the armies meet, with pine forest on both flanks.
-- The battle, camps, stairway and enemy keep are not touched. Everything here is scenery out of the player's reach.
function K.outside(root)
 local rng=Random.new(31);local static=root.Static
 assert((static.Courtyard["Courtyard floor"].Position-V(0,-.5,15)).Magnitude<.1,"K.outside works on the authored scene (Edit)")
 for _,n in {"Hill slopes","Hill slopes woods","Far hill","Far hill woods","Meadow","Valley woods","Crag","Far crag","Valley land","Wild woods"}do local g=static:FindFirstChild(n);if g then g:Destroy()end end
 local ROCK={rgb(92,85,77),rgb(110,101,90),rgb(128,117,103)}
 local MOSS={rgb(104,106,66),rgb(118,114,72),rgb(92,98,62)}
 local woods=group(static,"Wild woods")
 local function pine(x,y,z,h)put(woods,"Pine",x,y,z,h,rng:NextNumber(0,360))end
 -- gap = half width kept free in the middle of the north face (the stairway)
 local function crag(name,x0,x1,z0,z1,summit,run,gap)
  local g=group(static,name);local drop=summit-VALLEY
  block(g,"Crag core",(x0+x1)/2,(z0+z1)/2,x1-x0-1,z1-z0-1,VALLEY-1,summit-1.2,ROCK[1])
  local function top(x,z)
   local dx,dz=math.max(x0-x,x-x1,0),math.max(z0-z,z-z1,0);local d=math.sqrt(dx*dx+dz*dz)
   if d<=0 then return summit end
   local t=d/(run*(1+.5*math.noise(x/46.3,z/46.3,7.3)))
   if t>=1 then return end
   local h=drop*((1-t)^.8*.92+.03)+math.noise(x/17.7,z/17.7,3.1)*18*math.sin(math.pi*t)
   h=math.floor(h/4+.5)*4
   if h>0 then return VALLEY+math.min(h,drop-3)end
  end
  local function strip(xa,xb,za,zb,cell,front)
   local nx,nz=math.max(1,math.round((xb-xa)/cell)),math.max(1,math.round((zb-za)/cell));local cx,cz=(xb-xa)/nx,(zb-za)/nz
   for i=1,nx do for k=1,nz do
    local x,z=xa+(i-.5)*cx,za+(k-.5)*cz;local y=top(x,z)
    if y then
     local low=math.min(top(x+cx,z)or VALLEY,top(x-cx,z)or VALLEY,top(x,z+cz)or VALLEY,top(x,z-cz)or VALLEY)
     local tone=ROCK[1]:Lerp(ROCK[3],math.clamp((y-VALLEY)/drop+math.noise(x/11,z/11,1.7)*.7,0,1))
     block(g,"Crag",x,z,cx,cz,VALLEY-1,y,tone,0,front)
     if y-low<=5 or math.noise(x/21.3,z/21.3,9.1)>.12 then
      block(g,"Crag moss",x,z,cx,cz,y-.1,y+1,MOSS[rng:NextInteger(1,3)])
      local r=rng:NextNumber();local high=front and(y>summit-16 or math.abs(x)<44)
      if r<(front and .3 or .16)and not high then pine(x,y+1,z,rng:NextNumber(11,22))
      elseif r<.36 and front and math.abs(x)>44 then put(woods,"Rocks",x,y+1,z,rng:NextNumber(3,5),rng:NextNumber(0,360))end
     end
    end
   end end
  end
  strip(gap,x1+run*1.3,z0-run*1.3,z0,8,true);strip(x0-run*1.3,-gap,z0-run*1.3,z0,8,true)
  strip(x1,x1+run*1.3,z0,z1+run,15,false);strip(x0-run*1.3,x0,z0,z1+run,15,false)
  strip(x0,x1,z1,z1+run,20,false)
 end
 crag("Crag",-120,120,-100,130,0,78,9)
 crag("Far crag",-80,80,-500,-410,VALLEY+31,38,0)
 -- the steppe: patches of darker and paler grass and churned earth, low knolls towards the edges
 local land=group(static,"Valley land")
 local TONE={B=rgb(120,116,78),D=rgb(112,109,72),L=rgb(127,121,82),E=rgb(106,90,68),F=rgb(92,77,60)}
 plain(root.Ground,TONE.B)
 local function knoll(x,z)
  local a=math.abs(x)
  if a<=246 then return 0 end
  return math.max(0,math.floor(math.sin(math.pi*math.clamp((a-246)/80,0,1))*(5+math.noise(x/33.1,z/33.1,2.2)*12)/2+.5)*2)
 end
 local function class(x,z)
  local n=math.noise(x/37.7,z/37.7,5.5)
  local fight=(x/122)^2+((z-FIELD)/46)^2+n*.9
  if fight<.62 then return "F"elseif fight<1.05 then return "E"end
  return n>.2 and"D"or n<-.24 and"L"or"B"
 end
 local C=8
 for z=-436,212,C do
  local x=-324
  while x<=324 do
   local kind,h=class(x,z),knoll(x,z);local x2=x
   while x2+C<=324 and class(x2+C,z)==kind and knoll(x2+C,z)==h do x2+=C end
   local inHill=math.abs(x)<120 and math.abs(x2)<120 and z>-100 and z<130
   if(kind~="B"or h>0)and not inHill then
    block(land,"Steppe",(x+x2)/2,z,x2-x+C,C,VALLEY-1,VALLEY+h+(kind=="B"and .06 or kind=="F"and .05 or .08),TONE[kind],0,h>0)
   end
   x=x2+C
  end
 end
 -- dry tufts, pebbles and a few dead trees in the open ground the home camera looks across
 for _=1,150 do
  local x,z=rng:NextNumber(-190,190),rng:NextNumber(-396,-292)
  if math.abs(x)>19 and class(x,z)~="F"then
   for _=1,rng:NextInteger(3,6)do
    local h=rng:NextNumber(.9,2.2);block(land,"Dry tuft",x+rng:NextNumber(-3,3),z+rng:NextNumber(-3,3),.6,.6,VALLEY,VALLEY+h,rgb(98,100,60):Lerp(rgb(160,146,92),rng:NextNumber()),rng:NextNumber(0,1.5))
   end
   if rng:NextNumber()<.3 then local w=rng:NextNumber(1,2.6);block(land,"Pebble",x+3.5,z,w,w*.8,VALLEY,VALLEY+w*.5,ROCK[rng:NextInteger(1,3)],rng:NextNumber(0,1.5))end
  end
 end
 for _,t in {{-46,-338,11},{58,-322,9},{98,-356,12},{-104,-318,10},{-140,-364,12},{36,-300,8}}do put(woods,"DeadTree",t[1],VALLEY,t[2],t[3],rng:NextNumber(0,360))end
 -- pines in stands on both flanks, thicker where the noise says forest; the camps, village and view stay clear
 local n=0
 for _=1,900 do
  if n>=210 then break end
  local s=rng:NextNumber()<.5 and-1 or 1;local x,z=s*rng:NextNumber(96,324),rng:NextNumber(-440,180);local a=math.abs(x)
  local camp=a<226 and z>-304 and z<-196;local village=a>196 and a<256 and z>-80 and z<10;local slope=a<205 and z>-185
  local view=z<-196 and a<130 and z>-372
  if not(camp or village or slope or view)and math.noise(x/52.3,z/52.3,8.8)>-.12 then n+=1;pine(x,VALLEY+knoll(math.floor(x/C+.5)*C,z),z,rng:NextNumber(16,34))end
 end
end

function K.build()
 local rng=Random.new(214)
 local root=Instance.new("Model");root.Name="Hilltop Keep"
 for k,v in {
  RTS_SceneKind74="Lobby",RTS_MapName="Hilltop Keep",RTS_HandAuthored55=true,RTS_MapFormatVersion="10.2.63-authored",RTS_Biome="Greenlands",
  RTS_NavalEnabled=false,RTS_LobbyHub213=true,RTS_LobbyKeep214=true,RTS_HorizonLandscape154=true,RTS_LandscapeProfile158="Highlands",
  RTS_LobbyClockTime74=15.2,RTS_LobbyBrightness74=2,RTS_LobbyAtmosphere74=.22,
  RTS_LobbyAmbient112=rgb(134,138,152),RTS_LobbyOutdoor112=rgb(150,148,144),
 }do root:SetAttribute(k,v)end
 local static=Instance.new("Folder");static.Name="Static";static.Parent=root
 for _,n in {"TerrainTiles","FarmSpots","NavalSites","Markers"}do Instance.new("Folder",root).Name=n end
 local art=Instance.new("Folder");art.Name="StudArt189";art.Parent=static
 local ground=part(root,"Ground",V(660,8,660),CFrame.new(0,VALLEY-4,-90),C.grass,{Material=Enum.Material.Grass,Walk=true})
 root.PrimaryPart=ground
 -- RTSWorldLook201 sets the horizon at the walk height with the most area; the courtyard (y 0) won and the horizon
 -- land stood 60 studs above the valley as two brown walls. This hidden valley-level walk plane outweighs it.
 part(root,"Valley floor level",V(640,.2,640),CFrame.new(0,VALLEY-.1,-90),nil,{Hidden=true,Collide=false,Walk=true})

 -- the hill and its courtyard (x -120..120, z -100..130, top at y=0)
 hill(static,rng,"Hill slopes",-120,120,-100,130,0,80,true)
 -- lobby pass 2: a stone stairway up the middle of the north face, one clear line from the bridge to the keep
 do
  -- lobby pass 6: 40 real steps (2 deep, 1.5 rise) instead of 10 giant blocks; 4 steps per terrace, every step sits
  -- at least 1 stud above the terrace under it, light treads with a nosing over darker risers, a stepped parapet
  local st=group(static,"Hill stairway");local n,run,rise,W=40,2,1.5,14
  for i=1,n do
   local top=-rise*(i-1);local zc=-100-(i-.5)*run
   part(st,"Stair",V(W,top-.3-VALLEY,run),CFrame.new(0,(top-.3+VALLEY)/2,zc),C.stone:Lerp(C.stoneDark,.35))
   part(st,"Tread",V(W,.3,run+.3),CFrame.new(0,top-.15,zc-.15),C.stoneLight)
   for _,x in {-W/2-1,W/2+1}do part(st,"Parapet",V(2,top+2.4-VALLEY,run),CFrame.new(x,(top+2.4+VALLEY)/2,zc),C.stone)end
   if i%4==1 then -- a pillar at every terrace edge, a banner on every third
    for _,x in {-W/2-1,W/2+1}do
     part(st,"Parapet pillar",V(2.8,4,2.8),CFrame.new(x,top+4.4,zc),C.stoneDark)
     part(st,"Pillar cap",V(3.4,.6,3.4),CFrame.new(x,top+6.7,zc),C.stoneLight)
     if i%12==1 then banner(st,x,top+7,zc,10,0)end
    end
   end
  end
  part(st,"Landing",V(30,.6,12),CFrame.new(0,VALLEY+.3,-185),C.stoneLight)
 end
 local court=group(static,"Courtyard")
 part(court,"Courtyard floor",V(240,1,230),CFrame.new(0,-.5,15),C.stone,{Material=Enum.Material.Cobblestone,Walk=true})
 part(court,"Path north-south",V(16,.2,196),CFrame.new(0,.1,-2),C.sand,{Material=Enum.Material.Pavement,Walk=true})
 part(court,"Path east-west",V(200,.2,14),CFrame.new(0,.1,-38),C.sand,{Material=Enum.Material.Pavement,Walk=true})
 part(court,"Path to the stations",V(150,.2,12),CFrame.new(0,.1,22),C.sand,{Material=Enum.Material.Pavement,Walk=true})
 for _,l in {{-44,-8},{44,-8},{-44,58},{44,58}}do part(court,"Lawn",V(52,.3,36),CFrame.new(l[1],.15,l[2]),C.grass,{Material=Enum.Material.Grass,Walk=true})end
 part(court,"Plaza",V(.4,44,44),upright(CFrame.new(0,.2,-8)),C.sand,{Material=Enum.Material.Pavement,Walk=true}).Shape=Enum.PartType.Cylinder

 -- curtain walls and towers on three sides; the north side stays open as the overlook
 local walls=group(static,"Curtain walls")
 for _,z in {-58,-18,22,62,102}do solid(put(walls,"Wall",-117,0,z,28,-90),1);solid(put(walls,"Wall",117,0,z,28,90),1)end
 for _,x in {-100,-60,-20,20,60,100}do solid(put(walls,"Wall",x,0,127,28,0),1)end
 for _,t in {{-116,-80},{116,-80},{-116,126},{116,126},{-116,22},{116,22}}do solid(put(walls,"WallTower",t[1],0,t[2],44,0),.9)end
 local over=group(static,"North overlook")
 part(over,"Parapet",V(222,3.2,2.4),CFrame.new(0,1.6,-98.6),C.stone)
 for x=-108,108,9 do part(over,"Merlon",V(3.6,2,2.8),CFrame.new(x,4.2,-98.6),C.stoneLight)end
 part(over,"Overlook guard",V(240,14,2),CFrame.new(0,7,-99.5),nil,{Hidden=true})
 for _,x in {-117.5,117.5}do part(over,"Side guard",V(2,24,230),CFrame.new(x,12,15),nil,{Hidden=true})end
 part(over,"South guard",V(240,24,2),CFrame.new(0,12,129),nil,{Hidden=true})

 -- the war podium: sound the horn to march (Play)
 local podium=group(static,"War podium")
 part(podium,"Dais",V(40,1,22),CFrame.new(0,.5,-86),C.stoneDark,{Walk=true})
 part(podium,"Dais top",V(30,1,14),CFrame.new(0,1.5,-88),C.stoneLight,{Walk=true})
 solid(put(art,"Warhorn",0,2,-90,15,180),.6)
 for _,x in {-18,18}do banner(art,x,1,-88,20,180)end

 -- the royal keep behind the spawn
 solid(put(art,"Castle",0,0,94,62,0),.86)
 solid(put(art,"Chapel",-90,0,106,34,0))
 solid(put(art,"Blacksmith",90,0,108,26,0))

 -- centre: fountain, trees, benches, lanterns
 local life=group(static,"Plaza life")
 solid(put(art,"Fountain",0,.4,-8,12,0),.7)
 for _,b in {{-14,-8,90},{14,-8,-90},{0,8,180}}do put(life,"Bench",b[1],.4,b[2],4,b[3])end
 for _,t in {{-30,-24,"Oak"},{30,-24,"Cherry"},{-30,10,"Cherry"},{30,10,"Oak"},{-60,-72,"Oak"},{60,-72,"Oak"},{-44,62,"Birch"},{44,62,"Birch"}}do
  solid(put(life,t[3],t[1],.3,t[2],t[3]=="Birch"and 26 or 22,rng:NextNumber(0,360)),.25)
 end
 for _,p in {{-11,-60},{11,-60},{-11,-20},{11,-20},{-11,40},{11,40},{-40,15},{40,15},{-80,15},{80,15}}do put(life,"Lamp",p[1],.2,p[2],9,0)end
 for _,b in {{-60,-96},{60,-96}}do banner(life,b[1],1,b[2],16,180)end
 -- softer edges: hedges along the walls, flower planters and stone borders along the paths, market clutter
 for z=-74,104,16 do
  if math.abs(z-30)>14 and math.abs(z+40)>16 and math.abs(z-78)>14 then for _,x in {-108,108}do put(life,"Bush",x,.2,z,5,rng:NextNumber(0,360))end end
 end
 for x=-100,100,18 do if math.abs(x)>44 then put(life,"Bush",x,.2,118,5,rng:NextNumber(0,360))end end
 for _,z in {-84,-52,-24,8,52}do for _,x in {-12,12}do put(life,"Planter",x,.2,z,3,90)end end
 for _,x in {-8.6,8.6}do part(court,"Path border",V(1.2,.3,196),CFrame.new(x,.15,-2),C.stoneDark,{Walk=true})end
 for _,z in {-45.6,-30.4}do part(court,"Path border",V(200,.3,1.2),CFrame.new(0,.15,z),C.stoneDark,{Walk=true})end
 for _,c in {{-70,-30},{-71,-50},{-68,26},{70,-28},{72,-52},{68,32}}do put(life,rng:NextNumber()<.5 and"Crates"or"Planter",c[1],.2,c[2],4,rng:NextNumber(0,360))end

 -- west: Shop (market) and Pets (stables); east: Daily (bank) and Hall of Champions; corners: Party and Perks
 local west=group(static,"West stations")
 solid(put(west,"Market",-94,0,-40,22,-90))
 put(west,"Stall",-80,0,-62,11,-90);put(west,"Stall",-80,0,-18,11,-90)
 put(west,"Cart",-74,0,-74,7,-60);put(west,"Crates",-72,0,-8,5,20);put(west,"Crates",-76,0,-6,4,50)
 solid(put(west,"Stable",-94,0,30,22,-90))
 put(west,"Fence",-74,0,30,4,90)
 local ok,PetArt=pcall(function()return require(game.ReplicatedStorage.RTS.RTSPetArt)end)
 local Pets=ok and require(game.ReplicatedStorage.RTS.RTSPets)
 if ok then
  for i,id in {"Hen_Common","Piglet_Rare","Fox_Epic","Owl_Legendary"}do
   local m=Pets.ById[id]and PetArt.build(Pets.ById[id])
   if m then
    for _,d in m:GetDescendants()do if d:IsA("ParticleEmitter")or d:IsA("PointLight")then d:Destroy()end end -- calm, cheap scenery
    m:ScaleTo(m:GetScale()*1.6);m:PivotTo(at(-80,.3,18+i*5,-90+i*25));m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m.Parent=west
   end
  end
 end
 solid(put(west,"TrainingYard",-90,0,76,10,-90),.9)
 local party=group(static,"Party table")
 part(party,"Table",V(1,10,10),upright(CFrame.new(-62,2.6,86)),C.wood,{Material=Enum.Material.WoodPlanks}).Shape=Enum.PartType.Cylinder
 part(party,"Table leg",V(1.6,2.2,1.6),CFrame.new(-62,1.1,86),C.woodDark,{Material=Enum.Material.WoodPlanks})
 part(party,"War map",V(.1,7,7),upright(CFrame.new(-62,3.15,86)),C.cream,{Collide=false}).Shape=Enum.PartType.Cylinder
 for a=0,3 do local r=math.rad(a*90+45);part(party,"Stool",V(1.6,1.6,1.6),CFrame.new(-62+math.cos(r)*6.5,.8,86+math.sin(r)*6.5),C.woodDark,{Material=Enum.Material.WoodPlanks})end

 local east=group(static,"East stations")
 solid(put(east,"Bank",94,0,-40,22,90))
 part(east,"Chest plinth",V(7,1.6,5),CFrame.new(74,.8,-40),C.stoneDark)
 part(east,"Chest",V(3,2.4,4.6),CFrame.new(74,2.8,-40),C.wood,{Material=Enum.Material.WoodPlanks})
 part(east,"Chest lid",V(3.2,1.2,4.8),CFrame.new(74,4.6,-40),C.woodDark,{Material=Enum.Material.WoodPlanks})
 part(east,"Chest band",V(3.3,4,.6),CFrame.new(74,3.4,-40),C.gold,{Collide=false})
 local hall=group(static,"Hall of Champions")
 local hcf=CFrame.lookAt(V(104,0,24),V(0,0,24)) -- front faces the courtyard (-X)
 part(hall,"Plinth",V(32,1.6,6),hcf*CFrame.new(0,.8,0),C.stoneDark)
 part(hall,"Board",V(32,16,1.6),hcf*CFrame.new(0,10.4,0),C.wood,{Material=Enum.Material.WoodPlanks})
 part(hall,"Board top",V(34,1.8,3.2),hcf*CFrame.new(0,19.3,0),BLUE)
 part(hall,"Board crest",V(4,4,.8),hcf*CFrame.new(0,22,0),C.gold,{Collide=false})
 for _,x in {-15.2,15.2}do part(hall,"Post",V(1.8,20,1.8),hcf*CFrame.new(x,10,0),C.woodDark,{Material=Enum.Material.WoodPlanks})end
 for i,s in {{0,12.5,10.6},{-10.2,8,8},{10.2,8,8}}do
  local screen=part(hall,"Screen",V(s[2],s[3],.4),hcf*CFrame.new(s[1],10.4,-1.05),rgb(22,28,32),{Collide=false,Material=Enum.Material.SmoothPlastic})
  screen:SetAttribute("RTS_RanksScreen192",i) -- RTSLobbyRanks192 draws the boards on the front face
 end
 for _,x in {-19,19}do banner(hall,104,0,24+x,16,-90)end
 solid(put(east,"WizardTower",96,0,78,40,90),.8)
 local shrine=group(static,"Covenant shrine")
 part(shrine,"Plinth",V(8,1.2,8),CFrame.new(70,.6,86),C.stoneDark)
 part(shrine,"Plinth step",V(5.6,1.2,5.6),CFrame.new(70,1.8,86),C.stoneLight)
 part(shrine,"Holder",V(3,3,3),CFrame.new(70,3.9,86),C.stoneDark)
 local crystal=part(shrine,"Crystal",V(1.8,3.6,1.8),CFrame.new(70,7.2,86)*CFrame.Angles(0,math.rad(45),0),C.crystal,{Neon=true,Collide=false})
 local cl=Instance.new("PointLight");cl.Color=C.crystal;cl.Range=14;cl.Brightness=1;cl.Parent=crystal
 local guide=group(static,"Guide board")
 local gcf=CFrame.lookAt(V(-26,0,50),V(0,0,40))
 for _,x in {-3.4,3.4}do part(guide,"Post",V(.9,8,.9),gcf*CFrame.new(x,4,0),C.woodDark,{Material=Enum.Material.WoodPlanks})end
 part(guide,"Board",V(8,5,.6),gcf*CFrame.new(0,5.6,0),C.wood,{Material=Enum.Material.WoodPlanks})
 part(guide,"Notice",V(2.4,2.8,.1),gcf*CFrame.new(-1.8,5.6,-.35),C.cream,{Collide=false})
 part(guide,"Notice",V(2.4,1.8,.1),gcf*CFrame.new(1.6,6,-.35),C.cream,{Collide=false})
 part(guide,"Roof",V(9,.6,2.4),gcf*CFrame.new(0,8.4,0),BLUE)

 -- the valley: river and bridge between two armies, their camps, a village and woods, the enemy keep beyond
 local valley=group(static,"Valley")
 part(valley,"River",V(26,1,270),CFrame.new(0,VALLEY+.1,-326),C.water,{Material=Enum.Material.SmoothPlastic,Collide=false}).Transparency=.08
 part(valley,"River bank",V(34,.6,270),CFrame.new(0,VALLEY-.1,-326),C.sand,{Material=Enum.Material.Pavement})
 part(valley,"Bridge deck",V(40,2,14),CFrame.new(0,VALLEY+1.6,FIELD),C.stone)
 for _,z in {FIELD-6.5,FIELD+6.5}do part(valley,"Bridge rail",V(40,2,1),CFrame.new(0,VALLEY+3.6,z),C.stoneLight)end
 part(valley,"Battle road",V(260,.3,12),CFrame.new(0,VALLEY+.15,FIELD),C.sand,{Material=Enum.Material.Pavement})
 -- lobby pass 5: the valley floor was one flat green sheet; meadow patches, rocks along the river and a proper bridge
 for _,z in {FIELD-6.5,FIELD+6.5}do for _,x in {-19,-6.5,6.5,19}do part(valley,"Bridge post",V(2.4,4.4,2.4),CFrame.new(x,VALLEY+4.2,z),C.stoneDark)end end
 for _,x in {-21,21}do part(valley,"Bridge pier",V(4,3,16),CFrame.new(x,VALLEY+1.5,FIELD),C.stoneDark)end
 for i=1,14 do local z=-200-i*20+rng:NextNumber(-6,6);for _,sx in {-1,1}do
  if math.abs(z-FIELD)>14 and rng:NextNumber()<.7 then put(valley,"Rocks",sx*rng:NextNumber(15,19),VALLEY,z,rng:NextNumber(3,6),rng:NextNumber(0,360))end
 end end
 local meadow=group(static,"Meadow")
 local patches={}
 for i=1,46 do
  local x,z=rng:NextNumber(-300,300),rng:NextNumber(-400,220)
  if math.abs(x)>130 or z<-110 then if math.abs(x)>22 then
   local tone=C.grass:Lerp(i%2==0 and rgb(64,138,52)or rgb(132,190,84),rng:NextNumber(.25,.6))
   local sx,sz,yaw=rng:NextNumber(24,60),rng:NextNumber(18,44),rng:NextNumber(0,90)
   local free=true -- overlapping patches share a top face and flicker (z-fighting pass)
   for _,q in patches do if (q[1]-x)^2+(q[2]-z)^2<((q[3]+math.sqrt(sx*sx+sz*sz))/2)^2 then free=false break end end
   if free then
    table.insert(patches,{x,z,math.sqrt(sx*sx+sz*sz)})
    part(meadow,"Meadow patch",V(sx,.2,sz),at(x,VALLEY+.08,z,yaw),tone,{Material=Enum.Material.Grass,Collide=false})
   end
  end end
 end
 for i=1,40 do
  local x,z=rng:NextNumber(-300,300),rng:NextNumber(-420,200)
  if (math.abs(x)>140 or z<-120) and math.abs(x)>24 and (math.abs(z-FIELD)>40 or math.abs(x)>110) then put(meadow,rng:NextNumber()<.6 and"Bush"or"Rocks",x,VALLEY,z,rng:NextNumber(4,8),rng:NextNumber(0,360))end
 end
 local troops=group(static,"Armies")
 battle(troops)
 local camps=group(static,"War camps")
 for _,c in {{-1,BLUE},{1,RED}}do
  local s=c[1]
  put(camps,s<0 and"Barracks"or"SiegeWorkshop",s*200,VALLEY,FIELD+30,20,-s*90)
  put(camps,s<0 and"ArcheryRange"or"TrebuchetWorkshop",s*150,VALLEY,FIELD-32,s<0 and 16 or 20,-s*90)
  put(camps,"Watchtower",s*176,VALLEY,FIELD-2,34,-s*90)
  for i=-2,2 do banner(camps,s*122,VALLEY,FIELD-15+i*14,16,-s*90,s<0 and BLUE)end
  for i=0,3 do put(camps,"Fence",s*128,VALLEY,FIELD+14-i*30,4,0)end
 end
 hill(static,rng,"Far hill",-80,80,-500,-410,VALLEY+31,45)
 local far=group(static,"Enemy keep")
 -- the battlefield: trampled mud and smoking craters between the lines
 local mud=group(static,"Battlefield")
 for i=1,9 do
  local x,z=rng:NextNumber(-110,110),rng:NextNumber(FIELD-50,FIELD+15)
  if math.abs(x)>20 then part(mud,"Trampled mud",V(rng:NextNumber(18,34),.25,rng:NextNumber(12,24)),at(x,VALLEY+.13,z,rng:NextNumber(0,90)),rgb(122,96,66),{Material=Enum.Material.Ground,Collide=false})end
 end
 for _,c in {{-24,FIELD+10},{24,FIELD-32},{-30,FIELD-38},{28,FIELD+12}}do
  local scorch=part(mud,"Crater",V(.3,9,9),upright(CFrame.new(c[1],VALLEY+.2,c[2])),rgb(58,50,44),{Material=Enum.Material.Ground,Collide=false})
  scorch.Shape=Enum.PartType.Cylinder
  local smoke=Instance.new("ParticleEmitter");smoke.Name="Battle smoke";smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
  smoke.Rate=3;smoke.Lifetime=NumberRange.new(6,9);smoke.Speed=NumberRange.new(3,5);smoke.SpreadAngle=Vector2.new(12,12)
  smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,4),NumberSequenceKeypoint.new(1,16)})
  smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)})
  smoke.Color=ColorSequence.new(rgb(96,90,84));smoke.LightInfluence=1;smoke.EmissionDirection=Enum.NormalId.Right;smoke.Parent=scorch
 end
 put(far,"Keep",0,VALLEY+31,-458,60,0)
 for _,x in {-40,40}do put(far,"WallTower",x,VALLEY+31,-422,30,0)end
 for _,x in {-22,22}do banner(far,x,VALLEY+31,-414,18,0)end
 local woods=group(static,"Valley woods")
 for i=1,46 do
  local sx=i%2==0 and 1 or-1;local x=sx*rng:NextNumber(210,320);local z=rng:NextNumber(-470,90)
  put(woods,rng:NextNumber()<.7 and"Pine"or"Oak",x,VALLEY,z,rng:NextNumber(20,34),rng:NextNumber(0,360))
 end
 for i=1,14 do put(woods,rng:NextNumber()<.5 and"DeadTree"or"Rocks",rng:NextNumber(-30,30)+(i%2==0 and 40 or-40),VALLEY,rng:NextNumber(FIELD-90,FIELD-55),rng:NextNumber(6,12),rng:NextNumber(0,360))end
 local village=group(static,"Hill village")
 for _,h in {{"Cottage",-220,-60,16},{"Cottage",-238,-30,15},{"Farm",-210,-10,7},{"Well",-228,-46,8},{"Cottage",225,-50,16},{"Market",242,-20,16},{"Farm",210,-2,7}}do
  put(village,h[1],h[2],VALLEY,h[3],h[4],h[2]<0 and-90 or 90)
 end

 -- markers (positions are the courtyard plan above)
 local function marker(id,cf)local m=Markers.make(id);m:PivotTo(cf);m.Parent=root.Markers end
 for _,x in {-5,0,5}do marker("LobbySpawn",CFrame.lookAt(V(x,.4,44),V(x,.4,0)))end
 marker("LobbyPlay",CFrame.new(0,.4,-72))
 marker("LobbyShop",CFrame.new(-66,.4,-40))
 marker("LobbyPets",CFrame.new(-62,.4,30))
 marker("LobbyParty",CFrame.new(-62,.4,74))
 marker("LobbyDaily",CFrame.new(66,.4,-40))
 marker("LobbyRanks",CFrame.new(84,.4,24))
 marker("LobbyPerks",CFrame.new(62,.4,76))
 marker("LobbyInfo",CFrame.new(-22,.4,42))
 marker("LobbyView",CFrame.lookAt(V(40,-12,-400),V(30,-22,-150))) -- low in the valley behind the bridge: both armies in front, the stairway up to the keep on its hill; the keep sits right of centre, clear of the menu
 K.ground(root);K.outside(root)
 root.WorldPivot=CFrame.identity
 return root
end

K.battle=battle -- lets an editor re-pose an existing lobby's Armies folder

function K.install(activate)
 assert(not game:GetService("RunService"):IsRunning(),"Run this in Studio Edit, not in a playtest.")
 local lib=SS:FindFirstChild("RTSLobbyScenes")or Instance.new("Folder");lib.Name="RTSLobbyScenes";lib.Parent=SS
 local old=lib:FindFirstChild("Hilltop Keep");if old then old:Destroy()end
 local scene=K.build();scene:SetAttribute("RTS_LobbySavedAt74",DateTime.now().UnixTimestampMillis);scene:SetAttribute("RTS_LaunchReady",false)
 scene.Parent=lib
 if activate then
  local f=SS:FindFirstChild("RTSLobbySettings")or Instance.new("Folder");f.Name="RTSLobbySettings";f.Parent=SS
  local value=f:FindFirstChild("ActiveLobby")or Instance.new("StringValue");value.Name="ActiveLobby";value.Parent=f
  local current=f:FindFirstChild("ActiveScene")
  if current then
   local hist=SS:FindFirstChild("RTSLobbyHistory")or Instance.new("Folder");hist.Name="RTSLobbyHistory";hist.Parent=SS
   current.Name=(value.Value~=""and value.Value or"Active").."_before_keep_"..os.time();current.Parent=hist
  end
  local snap=scene:Clone();snap.Name="ActiveScene";snap.Parent=f;value.Value="Hilltop Keep"
  f:SetAttribute("ActivatedAt74",DateTime.now().UnixTimestampMillis)
 end
 return scene
end

return K
