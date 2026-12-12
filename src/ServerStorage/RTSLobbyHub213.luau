-- Pass 213: the Compact Hub lobby. A small walled castle courtyard where everything is a few steps from the spawn:
-- the Play gate straight ahead, Shop / Pets stalls on the left, Daily chest / Hall of Champions on the right, Party
-- table and Covenant shrine by the spawn, the guide board beside the gate. Stud-voxel style, about 500 parts (the
-- Citadel is ~770 plus imported meshes), so it streams in fast.
-- Use: run RTSLobbyHub213.install() in Studio Edit (command bar / MCP). It saves "Compact Hub" in the lobby library;
-- activate it from the Workshop (Lobby > Use as active lobby), or pass true to activate it straight away.
local SS=game:GetService("ServerStorage")
local Markers=require(SS.RTSLobbyMarkers74)
local V=Vector3.new
local rgb=Color3.fromRGB
local Hub={}

local C={
 grass=rgb(104,148,74),grassDark=rgb(86,126,62),cobble=rgb(150,146,134),cobbleDark=rgb(124,120,110),trim=rgb(184,176,152),
 wall=rgb(158,154,142),wallDark=rgb(122,118,110),roof=rgb(52,84,150),roofDark=rgb(38,62,116),gold=rgb(240,196,80),
 wood=rgb(124,84,52),woodDark=rgb(92,62,40),water=rgb(80,156,214),red=rgb(196,58,52),cream=rgb(244,236,214),
 green=rgb(76,156,84),purple=rgb(124,76,176),leaf=rgb(70,138,64),leafDark=rgb(52,110,52),portal=rgb(255,206,96),
}

local function part(parent,name,size,cf,color,opts)
 opts=opts or {}
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=opts.Material or Enum.Material.Plastic
 if opts.Cylinder then p.Shape=Enum.PartType.Cylinder end
 -- stud-voxel look: studs on tops big enough to show them
 p.TopSurface=(not opts.Smooth and size.X>=2 and size.Z>=2)and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
 p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=opts.Collide~=false;p.CanTouch=false;p.CastShadow=opts.Shadow~=false
 if opts.Neon then p.Material=Enum.Material.Neon;p.CastShadow=false end
 if opts.Walk then p:SetAttribute("RTS_WalkSurface",true)end
 p.Parent=parent;return p
end
local function group(parent,name)
 local m=Instance.new("Model");m.Name=name;m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m.Parent=parent;return m
end
local function at(x,y,z,yaw)return CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(yaw or 0),0)end
local function upright(cf)return cf*CFrame.Angles(0,0,math.pi/2)end -- cylinders run along X
local function lantern(parent,cf)
 part(parent,"Lantern post",V(.8,7,.8),cf*CFrame.new(0,3.5,0),C.woodDark)
 part(parent,"Lantern cap",V(2,.5,2),cf*CFrame.new(0,8.6,0),C.woodDark)
 part(parent,"Lantern base",V(1.8,.4,1.8),cf*CFrame.new(0,7.1,0),C.woodDark)
 local glass=part(parent,"Lantern glow",V(1.2,1.2,1.2),cf*CFrame.new(0,7.9,0),C.portal,{Neon=true,Collide=false})
 for _,o in {V(-.75,0,-.75),V(.75,0,-.75),V(-.75,0,.75),V(.75,0,.75)}do part(parent,"Lantern bar",V(.2,1.3,.2),cf*CFrame.new(o+V(0,7.9,0)),C.woodDark,{Collide=false})end
 local l=Instance.new("PointLight");l.Color=rgb(255,206,140);l.Brightness=.9;l.Range=14;l.Shadows=false;l.Parent=glass
end
local function tree(parent,cf,s)
 s=s or 1
 part(parent,"Trunk",V(1.6,6,1.6)*s,cf*CFrame.new(0,3*s,0),C.wood)
 part(parent,"Leaves",V(8,3,8)*s,cf*CFrame.new(0,6.5*s,0),C.leafDark)
 part(parent,"Leaves",V(6.5,2.6,6.5)*s,cf*CFrame.new(0,9.3*s,0),C.leaf)
 part(parent,"Leaves",V(4,2,4)*s,cf*CFrame.new(0,11.6*s,0),C.leaf)
end
-- Pass 214: the Play gate, fountain and stalls are stud-voxel models from Blender (art/hub, tools/hub_to_luau.py)
local Shapes=require(SS:WaitForChild("RTSHubShapes213"))
local function shape(parent,name,key,cf,stallColour)
 local m=group(parent,name)
 for _,b in Shapes[key]do
  local col=b[4]
  local colour=col=="Stall"and stallColour or col=="Stall-"and stallColour:Lerp(Color3.new(0,0,0),.22)or Color3.fromHex(col)
  local p=part(m,b[1],b[2],cf*CFrame.new(b[3]),colour,{Neon=b[5]=="Neon",Collide=b[5]=="Solid",Smooth=b[5]~="Solid"})
  if b[5]=="Water"then p.Material=Enum.Material.Glass;p.Transparency=.3 end
 end
 return m
end
-- market stall: the model's counter faces local -Z; counter top is 4.1 above the stall floor
local function stall(parent,name,cf,colour)return shape(parent,name,"Stall",cf,colour)end
local COUNTER=4.1

function Hub.build()
 local root=Instance.new("Model");root.Name="Compact Hub"
 for k,v in {
  RTS_SceneKind74="Lobby",RTS_MapName="Compact Hub",RTS_HandAuthored55=true,RTS_MapFormatVersion="10.2.63-authored",RTS_Biome="Greenlands",
  RTS_NavalEnabled=false,RTS_LobbyHub213=true,RTS_LobbyClockTime74=15.6,RTS_LobbyBrightness74=2.7,RTS_LobbyAtmosphere74=.18,
  RTS_LobbyAmbient112=rgb(112,116,128),RTS_LobbyOutdoor112=rgb(160,154,138),
 }do root:SetAttribute(k,v)end
 local static=Instance.new("Folder");static.Name="Static";static.Parent=root
 for _,n in {"TerrainTiles","FarmSpots","NavalSites","Markers"}do Instance.new("Folder",root).Name=n end
 local ground=part(root,"Ground",V(150,8,150),CFrame.new(0,-4,0),C.grass,{Material=Enum.Material.Grass,Walk=true})
 root.PrimaryPart=ground

 -- courtyard floor: cobbles with a lighter cross path and a ring round the fountain
 local floor=group(static,"Courtyard floor")
 part(floor,"Cobbles",V(92,.3,92),CFrame.new(0,.15,0),C.cobble,{Material=Enum.Material.Cobblestone,Walk=true})
 part(floor,"Path N-S",V(12,.32,92),CFrame.new(0,.17,0),C.trim,{Material=Enum.Material.Pavement,Walk=true})
 part(floor,"Path E-W",V(92,.32,12),CFrame.new(0,.17,0),C.trim,{Material=Enum.Material.Pavement,Walk=true})
 part(floor,"Fountain ring",V(.34,30,30),upright(CFrame.new(0,.19,0)),C.cobbleDark,{Cylinder=true,Material=Enum.Material.Pavement,Walk=true,Smooth=true})

 -- walls with crenels, corner towers with stepped blue roofs, banners
 local walls=group(static,"Walls")
 for _,w in {{0,-48,92,0},{0,48,92,0},{-48,0,92,90},{48,0,92,90}}do
  local cf=at(w[1],0,w[2],w[4])
  part(walls,"Wall",V(w[3],10,4),cf*CFrame.new(0,5,0),C.wall,{Material=Enum.Material.Brick})
  part(walls,"Wall walk",V(w[3],.6,4.6),cf*CFrame.new(0,10.3,0),C.wallDark)
  for i=-7,7 do part(walls,"Crenel",V(3,2.4,4.6),cf*CFrame.new(i*6,11.8,0),C.wall)end
  part(walls,"Plinth",V(w[3],1.4,5.2),cf*CFrame.new(0,.7,0),C.wallDark)
 end
 for _,x in {-48,48}do for _,z in {-48,48}do
  local t=group(static,"Tower")
  part(t,"Tower",V(11,17,11),CFrame.new(x,8.5,z),C.wall,{Material=Enum.Material.Brick})
  part(t,"Tower top",V(12.4,1,12.4),CFrame.new(x,17.5,z),C.wallDark)
  for i,s in {12,9.5,7,4.5,2}do part(t,"Roof",V(s,2.2,s),CFrame.new(x,17.9+i*2.2,z),i%2==0 and C.roofDark or C.roof)end
  part(t,"Flag pole",V(.4,6,.4),CFrame.new(x,32,z),C.woodDark)
  part(t,"Flag",V(.2,2.4,3.6),CFrame.new(x,33.6,z+1.8),C.gold,{Collide=false})
 end end
 for _,b in {{-46,-20,90},{-46,20,90},{46,-20,-90},{46,20,-90},{-20,46,180},{20,46,180}}do
  local cf=at(b[1],0,b[2],b[3])
  part(walls,"Banner",V(4,8,.3),cf*CFrame.new(0,5.6,-.3),C.roof,{Collide=false})
  part(walls,"Banner trim",V(4.4,.6,.4),cf*CFrame.new(0,9.7,-.3),C.gold,{Collide=false})
  part(walls,"Banner crest",V(1.6,1.6,.4),cf*CFrame.new(0,6.4,-.5),C.gold,{Collide=false})
 end

 -- the Play gate: steps up to a stone platform carrying the voxel gate, front turned to the courtyard
 local gate=group(static,"Play gate")
 for i,s in {{30,10},{24,7},{18,4}}do part(gate,"Step",V(s[1],.8,s[2]),CFrame.new(0,.3+i*.8,-42+s[2]/2),C.trim,{Walk=true})end
 part(gate,"Gate platform",V(32,2.8,9),CFrame.new(0,1.7,-44),C.wallDark)
 local arch=shape(gate,"Gate","Gate",at(0,3.1,-44,180))
 for _,p in arch:GetChildren()do
  if p.Name=="F2"then local l=Instance.new("PointLight");l.Color=rgb(255,190,110);l.Range=18;l.Brightness=1.1;l.Parent=p
  elseif p.Name=="PT"then p.Transparency=.25;local l=Instance.new("PointLight");l.Color=C.portal;l.Range=24;l.Brightness=1.2;l.Parent=p
  elseif p.Name=="P2"then p.Transparency=.45 end
 end

 -- the crown fountain, the courtyard centrepiece
 shape(static,"Crown fountain","Fountain",CFrame.new(0,.3,0))

 -- left: Shop (gold) and Pets (green); right: Daily rewards (purple) and the Hall of Champions
 local shopCF=at(-34,.3,-16,-90)
 local shop=stall(static,"Shop stall",shopCF,C.gold)
 for i=-1,1 do part(shop,"Coin stack",V(.8,2.2,2.2),upright(shopCF*CFrame.new(i*1.6,COUNTER+.4,-2.6)),C.gold,{Cylinder=true,Smooth=true,Collide=false})end
 part(shop,"Crate",V(3,3,3),at(-29,1.8,-23.5,10),C.wood)
 part(shop,"Crate",V(2.4,2.4,2.4),at(-28.8,4.5,-23.3,30),C.woodDark)
 stall(static,"Pet stall",at(-34,.3,12,-90),C.green)
 local pen=group(static,"Pet pen")
 for i=0,4 do part(pen,"Fence",V(.5,2.4,.5),CFrame.new(-23,1.2,4+i*4),C.wood)end
 part(pen,"Fence rail",V(.4,.5,16.4),CFrame.new(-23,2,12),C.wood,{Collide=false})
 local ok,Art=pcall(function()return require(game.ReplicatedStorage.RTS.RTSPetArt)end)
 local Pets=ok and require(game.ReplicatedStorage.RTS.RTSPets)
 if ok then
  for i,id in {"Hen_Common","Piglet_Rare","Fox_Epic"}do
   local m=Pets.ById[id]and Art.build(Pets.ById[id])
   if m then
    for _,d in m:GetDescendants()do if d:IsA("ParticleEmitter")or d:IsA("PointLight")then d:Destroy()end end -- calm, cheap scenery
    m:PivotTo(at(-28,.3,4+i*4,-60-i*20));m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m.Parent=pen
   end
  end
 end
 local dailyCF=at(34,.3,-16,90)
 local daily=stall(static,"Daily stall",dailyCF,C.purple)
 part(daily,"Chest",V(4.4,2.6,2.6),dailyCF*CFrame.new(0,COUNTER+1.3,-3),C.wood)
 part(daily,"Chest lid",V(4.6,1.2,2.8),dailyCF*CFrame.new(0,COUNTER+3.2,-3),C.woodDark)
 part(daily,"Chest band",V(.5,4,2.9),dailyCF*CFrame.new(0,COUNTER+1.9,-3),C.gold,{Collide=false})
 part(daily,"Chest lock",V(1,1,.4),dailyCF*CFrame.new(0,COUNTER+2.4,-4.35),C.gold,{Collide=false})
 local hall=group(static,"Hall of Champions")
 local hcf=CFrame.lookAt(V(42,0,12),V(0,0,12)) -- front faces the courtyard (-X)
 part(hall,"Plinth",V(24,1.2,4),hcf*CFrame.new(0,.6,0),C.wallDark)
 part(hall,"Board",V(24,12,1.2),hcf*CFrame.new(0,8,0),C.wood)
 part(hall,"Board top",V(25,1.4,2.4),hcf*CFrame.new(0,14.6,0),C.roof)
 part(hall,"Board crest",V(3,3,.6),hcf*CFrame.new(0,16.6,0),C.gold,{Collide=false})
 for _,x in {-11.4,11.4}do part(hall,"Post",V(1.4,15,1.4),hcf*CFrame.new(x,7.5,0),C.woodDark)end
 for i,s in {{0,9.4,8},{-7.6,6.6,6},{7.6,6.6,6}}do
  local screen=part(hall,"Screen",V(s[2],s[3],.4),hcf*CFrame.new(s[1],8,-.8),rgb(22,28,32),{Collide=false,Smooth=true})
  screen:SetAttribute("RTS_RanksScreen192",i) -- RTSLobbyRanks192 draws the boards on the front face
 end

 -- by the spawn: Party table (left), Covenant shrine (right); guide board beside the gate
 local party=group(static,"Party table")
 part(party,"Table",V(1,9,9),upright(CFrame.new(-22,2.6,34)),C.wood,{Cylinder=true,Smooth=true})
 part(party,"Table leg",V(1.6,2.2,1.6),CFrame.new(-22,1.1,34),C.woodDark)
 part(party,"War map",V(.1,6,6),upright(CFrame.new(-22,3.15,34)),C.cream,{Cylinder=true,Smooth=true,Collide=false})
 for a=0,3 do local r=math.rad(a*90+45);part(party,"Stool",V(1.6,1.6,1.6),CFrame.new(-22+math.cos(r)*6,.8,34+math.sin(r)*6),C.woodDark)end
 local shrine=group(static,"Covenant shrine")
 part(shrine,"Plinth",V(7,1.2,7),CFrame.new(22,.6,34),C.wallDark)
 part(shrine,"Plinth step",V(5,1.2,5),CFrame.new(22,1.8,34),C.trim)
 part(shrine,"Holder",V(2.6,3,2.6),CFrame.new(22,3.9,34),C.wallDark)
 local crystal=part(shrine,"Crystal",V(1.6,3.2,1.6),CFrame.new(22,7,34)*CFrame.Angles(0,math.rad(45),0),rgb(150,120,255),{Neon=true,Collide=false})
 for _,o in {V(-1.1,0,-1.1),V(1.1,0,-1.1),V(-1.1,0,1.1),V(1.1,0,1.1)}do part(shrine,"Prong",V(.4,2.6,.4),CFrame.new(o+V(22,6.2,34)),C.gold,{Collide=false})end
 local cl=Instance.new("PointLight");cl.Color=rgb(150,120,255);cl.Range=12;cl.Brightness=1;cl.Parent=crystal
 local guide=group(static,"Guide board")
 local gcf=CFrame.lookAt(V(-20,0,-36),V(-20,0,0)) -- faces the spawn
 for _,x in {-3,3}do part(guide,"Post",V(.8,7,.8),gcf*CFrame.new(x,3.5,0),C.woodDark)end
 part(guide,"Board",V(7,4.4,.5),gcf*CFrame.new(0,5,0),C.wood)
 part(guide,"Notice",V(2,2.4,.1),gcf*CFrame.new(-1.6,5,-.3),C.cream,{Collide=false})
 part(guide,"Notice",V(2,1.6,.1),gcf*CFrame.new(1.4,5.4,-.3),C.cream,{Collide=false})
 part(guide,"Roof",V(8,.5,2),gcf*CFrame.new(0,7.5,0),C.roof)

 -- lanterns along the paths, trees and bushes in the corners and outside the walls
 local life=group(static,"Lanterns and greenery")
 for _,p in {{-8,-24},{8,-24},{-8,24},{8,24},{-24,-8},{-24,8},{24,-8},{24,8}}do lantern(life,CFrame.new(p[1],.3,p[2]))end
 for _,p in {{-38,-38},{38,-38},{-38,38},{38,38}}do tree(life,CFrame.new(p[1],.3,p[2]),1.05)end
 for _,p in {{-62,-30},{-62,10},{62,-20},{62,26},{-28,62},{24,62},{-24,-62},{30,-62}}do tree(life,CFrame.new(p[1],0,p[2]),1.3)end
 for _,p in {{-15,-40},{15,-40},{-44,-30},{44,-30},{-44,30},{44,30}}do part(life,"Bush",V(4,2.4,4),CFrame.new(p[1],1.4,p[2]),C.leaf)end

 -- markers: spawns face the gate; each station's marker stands in front of it
 local function marker(id,cf)local m=Markers.make(id);m:PivotTo(cf);m.Parent=root.Markers end
 for _,x in {-4,0,4}do marker("LobbySpawn",CFrame.lookAt(V(x,.4,30),V(x,.4,-10)))end
 marker("LobbyPlay",CFrame.new(0,.4,-30))
 marker("LobbyShop",CFrame.new(-25,.4,-16))
 marker("LobbyPets",CFrame.new(-19,.4,12))
 marker("LobbyDaily",CFrame.new(25,.4,-16))
 marker("LobbyRanks",CFrame.new(33,.4,12))
 marker("LobbyParty",CFrame.new(-22,.4,26))
 marker("LobbyPerks",CFrame.new(22,.4,26))
 marker("LobbyInfo",CFrame.new(-20,.4,-30))
 marker("LobbyView",CFrame.lookAt(V(0,44,74),V(0,4,-10)))
 root.WorldPivot=CFrame.identity
 return root
end

-- Studio Edit only: save the hub as a Workshop lobby scene, optionally activating it (the old active lobby goes to history).
function Hub.install(activate)
 assert(not game:GetService("RunService"):IsRunning(),"Run this in Studio Edit, not in a playtest.")
 local lib=SS:FindFirstChild("RTSLobbyScenes")or Instance.new("Folder");lib.Name="RTSLobbyScenes";lib.Parent=SS
 local old=lib:FindFirstChild("Compact Hub");if old then old:Destroy()end
 local scene=Hub.build();scene:SetAttribute("RTS_LobbySavedAt74",DateTime.now().UnixTimestampMillis);scene:SetAttribute("RTS_LaunchReady",false)
 scene.Parent=lib
 if activate then
  local f=SS:FindFirstChild("RTSLobbySettings")or Instance.new("Folder");f.Name="RTSLobbySettings";f.Parent=SS
  local value=f:FindFirstChild("ActiveLobby")or Instance.new("StringValue");value.Name="ActiveLobby";value.Parent=f
  local current=f:FindFirstChild("ActiveScene")
  if current then
   local hist=SS:FindFirstChild("RTSLobbyHistory")or Instance.new("Folder");hist.Name="RTSLobbyHistory";hist.Parent=SS
   current.Name=(value.Value~=""and value.Value or"Active").."_before_hub_"..os.time();current.Parent=hist
  end
  local snap=scene:Clone();snap.Name="ActiveScene";snap.Parent=f;value.Value="Compact Hub"
  f:SetAttribute("ActivatedAt74",DateTime.now().UnixTimestampMillis)
 end
 return scene
end

return Hub
