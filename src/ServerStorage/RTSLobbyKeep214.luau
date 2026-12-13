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

local function army(parent,side,colour)
 local s=side -- -1 = blue on the west bank facing east, 1 = red on the east bank facing west
 local yaw=s<0 and-90 or 90
 local ranks={{"Shieldman",34},{"Spearman",43},{"Swordsman",52},{"Bowman",63},{"Crossbowman",72}}
 local Z=FIELD -- the battle line
 for _,r in ranks do for i=-3,3 do unit(parent,r[1],s*r[2],Z+i*9+(s>0 and 3 or 0),yaw,colour)end end
 for i=0,5 do unit(parent,"Knight",s*(56+(i%2)*9),Z-40-math.floor(i/2)*9,yaw,colour)end
 for i,kind in {"Trebuchet","Catapult","Ballista","Trebuchet"}do unit(parent,kind,s*90,Z-24+i*14,yaw,colour,2.4)end
 unit(parent,"King",s*84,Z,yaw,colour,2.2);unit(parent,"Commander",s*80,Z+8,yaw,colour);unit(parent,"Hornbearer",s*80,Z-8,yaw,colour)
end

function K.build()
 local rng=Random.new(214)
 local root=Instance.new("Model");root.Name="Hilltop Keep"
 for k,v in {
  RTS_SceneKind74="Lobby",RTS_MapName="Hilltop Keep",RTS_HandAuthored55=true,RTS_MapFormatVersion="10.2.63-authored",RTS_Biome="Greenlands",
  RTS_NavalEnabled=false,RTS_LobbyHub213=true,RTS_LobbyKeep214=true,RTS_HorizonLandscape154=true,RTS_LandscapeProfile158="Highlands",
  RTS_LobbyClockTime74=16.3,RTS_LobbyBrightness74=2.6,RTS_LobbyAtmosphere74=.22,
  RTS_LobbyAmbient112=rgb(106,111,124),RTS_LobbyOutdoor112=rgb(158,152,137),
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
 army(troops,-1,BLUE);army(troops,1,RED)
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
 root.WorldPivot=CFrame.identity
 return root
end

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
