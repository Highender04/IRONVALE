-- Edit-time tool (pass 192): dresses a lobby scene (The Stud Citadel layout) so the walkable courtyard feels lived in,
-- and adds the Hall of Champions, the physical leaderboard (screens are drawn on the client by RTSLobbyRanks192).
-- Only adds scenery under Static.Dressing192 plus one optional LobbyRanks marker; colliders, stairs, spawns and the
-- other markers stay exactly where they are. Run apply(scene) with the scene parented to workspace (it raycasts to
-- seat props on the real walking surfaces). Re-running replaces the previous dressing.
local D={}
local SS=game.ServerStorage
local PROPS=SS:WaitForChild("StudLobby189")
local LIB=SS:WaitForChild("RTSArtistLibrary98")
local V,CF=Vector3.new,CFrame.new
local STUD="rbxassetid://127926056423174"
local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
local C={Stone=rgb(172,169,161),StoneL=rgb(208,203,192),StoneD=rgb(124,121,114),Gold=rgb(232,186,72),Royal=rgb(46,92,196),
 Red=rgb(186,52,52),Wood=rgb(146,94,52),WoodD=rgb(96,62,36),Straw=rgb(222,190,98),Grass=rgb(86,168,64),Hedge=rgb(52,122,52),
 Paving=rgb(214,196,152),PavingD=rgb(184,166,124),Water=rgb(64,150,220),Ink=rgb(24,30,34)}
local FLOWERS={rgb(232,72,82),rgb(250,206,72),rgb(240,240,240),rgb(176,108,224),rgb(255,150,60)}

local root,ray -- the dressing folder and the raycast filter for the current scene
local function studs(p)
 if p.Size.X*p.Size.Z<3 then return end
 local t=Instance.new("Texture");t.Name="Studs189";t.Face=Enum.NormalId.Top;t.Texture=STUD;t.StudsPerTileU=16;t.StudsPerTileV=16
 t.OffsetStudsU=-((p.Position.X-p.Size.X/2)%16);t.OffsetStudsV=-((p.Position.Z-p.Size.Z/2)%16);t.Parent=p
end
local function part(parent,name,size,cf,color,opt)
 opt=opt or{}
 local p=Instance.new(opt.Shape and"Part"or"Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Anchored=true
 p.Material=opt.Material or Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CanCollide=opt.Collide~=false;p.CanTouch=false;p.CastShadow=opt.Shadow~=false
 if opt.Shape then p.Shape=opt.Shape end
 if opt.Transparency then p.Transparency=opt.Transparency end
 p.Parent=parent
 if opt.Studs then studs(p)end
 return p
end
-- ground height (top of the walking surface) at world x,z
local function groundY(x,z)
 local hit=workspace:Raycast(V(x,120,z),V(0,-200,0),ray)
 return hit and hit.Position.Y or 0
end
local function group(name)local m=Instance.new("Model");m.Name=name;m.Parent=root;return m end
-- a library model, scaled to a height and seated on the ground at x,z facing yaw (degrees)
local function prop(src,name,x,z,yaw,height,parent)
 local s=(PROPS:FindFirstChild(src)or LIB:FindFirstChild(src,true))
 if not s then warn("[Dressing192] missing prop "..src)return end
 local m=s:Clone();m.Name=name or src
 for _,d in m:GetDescendants()do if d:IsA("LuaSourceContainer")then d:Destroy()elseif d:IsA("BasePart")then d.Anchored=true;d.CanTouch=false end end
 local _,size=m:GetBoundingBox()
 if height and size.Y>0 then m:ScaleTo(m:GetScale()*height/size.Y)end
 local cf,sz=m:GetBoundingBox()
 local y=groundY(x,z)
 m:PivotTo(CF(x,y+sz.Y/2-.05,z)*CFrame.Angles(0,math.rad(yaw or 0),0)*(cf:Inverse()*m:GetPivot()))
 m.Parent=parent or root;return m
end

-- small built pieces ----------------------------------------------------------------------------------------------
local function flowerBed(x,z,w,d,parent)
 local m=Instance.new("Model");m.Name="Flower bed";m.Parent=parent or root
 local y=groundY(x,z)
 part(m,"Edging",V(w+1,.8,d+1),CF(x,y+.4,z),C.StoneL,{Studs=true})
 part(m,"Soil",V(w,.2,d),CF(x,y+.85,z),rgb(92,62,40),{Collide=false})
 local rng=Random.new(math.floor(x*7+z*13))
 for i=1,math.floor(w*d/5)do
  local fx,fz=x+rng:NextNumber(-w/2+.6,w/2-.6),z+rng:NextNumber(-d/2+.6,d/2-.6)
  part(m,"Stem",V(.3,1.1,.3),CF(fx,y+1.4,fz),C.Hedge,{Collide=false,Shadow=false})
  part(m,"Bloom",V(.9,.6,.9),CF(fx,y+2.1,fz),FLOWERS[rng:NextInteger(1,#FLOWERS)],{Collide=false,Shadow=false})
 end
 return m
end
local function hedge(x,z,len,yaw,parent)
 local y=groundY(x,z)
 local p=part(parent or root,"Hedge",V(len,3.2,2.6),CF(x,y+1.6,z)*CFrame.Angles(0,math.rad(yaw),0),C.Hedge,{Studs=true,Material=Enum.Material.Plastic})
 return p
end
local function lamp(x,z,parent)return prop("Lamp","Lamp post",x,z,0,13,parent)end
local function dummy(x,z,yaw,parent)
 local m=Instance.new("Model");m.Name="Training dummy";m.Parent=parent or root
 local y=groundY(x,z);local r=CF(x,y,z)*CFrame.Angles(0,math.rad(yaw),0)
 part(m,"Post",V(.8,6,.8),r*CF(0,3,0),C.WoodD)
 part(m,"Body",V(2.6,3,1.6),r*CF(0,4.4,0),C.Straw,{Studs=true})
 part(m,"Arms",V(5,.8,.8),r*CF(0,5,0),C.WoodD)
 part(m,"Head",V(1.6,1.6,1.6),r*CF(0,6.8,0),C.Straw)
 part(m,"Base",V(3,.6,3),r*CF(0,.3,0),C.Wood,{Studs=true})
 return m
end
local function target(x,z,yaw,parent)
 local m=Instance.new("Model");m.Name="Archery target";m.Parent=parent or root
 local y=groundY(x,z);local r=CF(x,y,z)*CFrame.Angles(0,math.rad(yaw),0)
 for _,dx in {-1.6,1.6}do part(m,"Leg",V(.6,6,.6),r*CF(dx,3,.8)*CFrame.Angles(math.rad(-12),0,0),C.WoodD)end
 local rings={{5,C.StoneL},{3.8,C.Red},{2.6,C.StoneL},{1.4,C.Red},{.6,C.Gold}}
 for i,ring in rings do part(m,"Ring",V(.3+i*.04,ring[1],ring[1]),r*CF(0,4.4,-i*.05)*CFrame.Angles(0,math.rad(90),0),ring[2],{Shape=Enum.PartType.Cylinder,Collide=i==1})end
 return m
end
local function bannerPole(x,z,color,parent)
 local m=Instance.new("Model");m.Name="Banner pole";m.Parent=parent or root
 local y=groundY(x,z)
 part(m,"Pole",V(.7,16,.7),CF(x,y+8,z),C.WoodD)
 part(m,"Cap",V(1.3,1.3,1.3),CF(x,y+16.4,z),C.Gold,{Collide=false})
 part(m,"Cloth",V(4,7,.3),CF(x,y+11.5,z+.5),color,{Collide=false})
 part(m,"Trim",V(4.2,.6,.4),CF(x,y+8,z+.5),C.Gold,{Collide=false})
 return m
end

-- Hall of Champions: plinth, three screens (RTS_RanksScreen192 = board slot), pediment, braziers ---------------
local function hall(x,z,yaw)
 local m=Instance.new("Model");m.Name="Hall of Champions";m:SetAttribute("RTS_RanksBoard192",true);m.Parent=root
 local y=groundY(x,z);local r=CF(x,y,z)*CFrame.Angles(0,math.rad(yaw),0) -- front faces -Z of r (toward the arrival)
 -- paved circle
 part(m,"Champions circle",V(.4,40,40),r*CF(0,.2,6)*CFrame.Angles(0,0,math.rad(90)),C.Paving,{Shape=Enum.PartType.Cylinder,Material=Enum.Material.SmoothPlastic})
 part(m,"Circle ring",V(.35,42,42),r*CF(0,.17,6)*CFrame.Angles(0,0,math.rad(90)),C.Gold,{Shape=Enum.PartType.Cylinder,Collide=false})
 part(m,"Plinth",V(34,2,8),r*CF(0,1,14),C.StoneD,{Studs=true})
 part(m,"Step",V(30,1,3),r*CF(0,.5,9),C.StoneL,{Studs=true})
 part(m,"Back wall",V(32,20,3),r*CF(0,12,16),C.Stone,{Studs=true})
 for _,slot in {{2,-10.5},{1,0},{3,10.5}}do -- slot 1 (multiplayer wins) in the middle
  local i,dx=slot[1],slot[2]
  part(m,"Frame",V(10,15,.8),r*CF(dx,11.5,14.2),C.Gold)
  local s=part(m,"Screen "..i,V(9,14,.4),r*CF(dx,11.5,13.7),C.Ink,{Collide=false})
  s:SetAttribute("RTS_RanksScreen192",i)
 end
 for _,dx in {-16.5,16.5}do
  part(m,"Pillar",V(3,24,3),r*CF(dx,12,14),C.StoneL,{Studs=true})
  part(m,"Pillar cap",V(4,1.4,4),r*CF(dx,24.7,14),C.Gold,{Studs=true})
 end
 part(m,"Pediment",V(38,3,5),r*CF(0,23.5,14.5),C.StoneL,{Studs=true})
 part(m,"Roof",V(40,1.4,7),r*CF(0,25.7,14.5),C.Royal,{Studs=true})
 local sign=part(m,"Title plate",V(22,3.4,.6),r*CF(0,20.6,13.8),C.Royal,{Collide=false})
 sign:SetAttribute("RTS_RanksTitle192",true)
 local crown=part(m,"Crown",V(5,2.4,2),r*CF(0,27.6,14.5),C.Gold,{Collide=false})
 for _,dx in {-2,0,2}do part(m,"Crown point",V(1,1.4,1),r*CF(dx,29.4,14.5),C.Gold,{Collide=false})end
 for _,dx in {-15,15}do
  part(m,"Brazier stand",V(1.4,5,1.4),r*CF(dx,2.5,1),C.WoodD)
  part(m,"Brazier bowl",V(3.6,1.4,3.6),r*CF(dx,5.4,1),C.StoneD,{Studs=true})
  local fire=part(m,"Brazier fire",V(2.2,2.2,2.2),r*CF(dx,7,1),rgb(255,150,40),{Collide=false,Material=Enum.Material.Neon,Shadow=false})
  local light=Instance.new("PointLight");light.Color=rgb(255,170,80);light.Range=22;light.Brightness=1.6;light.Parent=fire
  bannerPole((r*CF(dx*1.25,0,12)).Position.X,(r*CF(dx*1.25,0,12)).Position.Z,C.Royal,m)
 end
 return m
end

-- the layout, in studs relative to the centre of the scene's Ground (x east, z south, y from the ground top) --------
function D.apply(scene)
 assert(scene:IsDescendantOf(workspace),"Parent the scene to workspace before dressing it.")
 local static=scene:FindFirstChild("Static")or scene
 local old=static:FindFirstChild("Dressing192");if old then old:Destroy()end
 root=Instance.new("Folder");root.Name="Dressing192";root.Parent=static
 ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include
 local solids={};for _,p in scene:GetDescendants()do if p:IsA("BasePart")and p.CanCollide and not p:IsDescendantOf(root)and p.Transparency<1 then solids[#solids+1]=p end end
 ray.FilterDescendantsInstances=solids
 local g=scene:FindFirstChild("Ground");local o=g and g.Position*V(1,0,1)or V()
 local function at(dx,dz)return o.X+dx,o.Z+dz end
 local count=0
 local function n(m)if m then count+=1 end;return m end

 -- 1. Hall of Champions at the south end of the main path, facing the arrival point
 local hx,hz=at(0,78);n(hall(hx,hz,0))
 -- 2. market street along the cross path
 local market=group("Market street")
 for _,s in {{-70,46,0},{-40,46,0},{40,46,0},{70,46,0},{-58,74,180},{58,74,180}}do local x,z=at(s[1],s[2]);n(prop("Stall","Market stall",x,z,s[3],13,market))end
 for _,s in {{-84,47},{-27,47},{27,47},{84,47}}do local x,z=at(s[1],s[2]);n(prop("Crates","Crates",x,z,math.random(0,90),6,market))end
 for _,s in {{-80,74,90},{80,74,-90}}do local x,z=at(s[1],s[2]);n(prop("Cart","Cart",x,z,s[3],8,market))end
 -- 3. training yard (south-west)
 local yard=group("Training yard")
 for i=0,3 do local x,z=at(-118+i*14,86);n(dummy(x,z,0,yard))end
 for i=0,2 do local x,z=at(-112+i*16,100);n(target(x,z,180,yard))end
 for _,s in {{-124,72,90},{-124,100,90}}do local x,z=at(s[1],s[2]);n(prop("Fence","Yard fence",x,z,s[3],5,yard))end
 do local x,z=at(-74,96);n(prop("Crates","Weapon crates",x,z,20,6,yard))end
 -- 4. cherry garden (south-east)
 local garden=group("Cherry garden")
 for _,s in {{100,84},{124,96},{76,100},{118,72}}do local x,z=at(s[1],s[2]);n(prop("Cherry","Cherry tree",x,z,math.random(0,359),26,garden))end
 for _,s in {{88,90,90},{108,100,0}}do local x,z=at(s[1],s[2]);n(prop("Bench","Garden bench",x,z,s[3],4,garden))end
 for _,s in {{96,74,10,4},{112,88,4,10},{84,104,10,4}}do local x,z=at(s[1],s[2]);n(flowerBed(x,z,s[3],s[4],garden))end
 -- 5. flower beds and hedges around the plaza and the arrival
 local beds=group("Beds and hedges")
 for _,s in {{-30,58,10,4},{30,58,10,4},{-18,80,6,6},{18,80,6,6}}do local x,z=at(s[1],s[2]);n(flowerBed(x,z,s[3],s[4],beds))end
 for _,s in {{-56,40,24,0},{56,40,24,0}}do local x,z=at(s[1],s[2]);n(hedge(x,z,s[3],s[4],beds))end
 -- 6. lamps along the paths
 local lights=group("Lamps")
 for _,s in {{-14,44},{14,44},{-26,72},{26,72},{-50,52},{50,52},{-90,58},{90,58}}do local x,z=at(s[1],s[2]);n(lamp(x,z,lights))end
 -- 7. banners lining the main path
 local flags=group("Banners")
 for i,dz in {40,66}do for _,dx in {-30,30}do local x,z=at(dx,dz);n(bannerPole(x,z,i%2==0 and C.Red or C.Royal,flags))end end
 -- 8. trees along the inner walls and outside the walls
 local trees=group("Tree belt")
 local inner={{-128,-20,"Pine"},{-128,8,"Oak"},{-128,32,"Pine"},{128,-20,"Pine"},{128,10,"Oak"},{128,34,"Birch"},
  {-100,-130,"Pine"},{-60,-130,"Oak"},{60,-130,"Oak"},{100,-130,"Pine"},{-128,60,"Oak"},{128,60,"Oak"}}
 for _,t in inner do local x,z=at(t[1],t[2]);n(prop(t[3],t[3],x,z,math.random(0,359),t[3]=="Oak"and 22 or 28,trees))end
 local rng=Random.new(192)
 for i=1,26 do -- outside the walls: the south lawn (clear of the gate road) and the east and west strips
  local side=i%3;local dx,dz
  if side==0 then dx=rng:NextNumber(-150,150);if math.abs(dx)<18 then dx=dx<0 and dx-18 or dx+18 end;dz=rng:NextNumber(114,138)
  else dx=(side==1 and 1 or -1)*rng:NextNumber(148,164);dz=rng:NextNumber(-130,130)end
  local x,z=at(dx,dz);local kind=({"Pine","Oak","Pine","Birch"})[rng:NextInteger(1,4)]
  n(prop(kind,kind,x,z,rng:NextInteger(0,359),rng:NextNumber(22,32),trees))
 end
 -- 9b. plaza: benches facing the fountain and bushes in the corners
 local plaza=group("Plaza")
 for _,s in {{-18,6,90},{18,6,-90},{0,-12,0},{0,24,180}}do local x,z=at(s[1],s[2]);n(prop("Bench","Plaza bench",x,z,s[3],4,plaza))end
 for _,s in {{-38,-19},{38,-19},{-38,31},{38,31}}do local x,z=at(s[1],s[2]);n(prop("Bush","Bush",x,z,math.random(0,359),5,plaza))end
 -- 9. keep terrace: planters along the terrace front and pines in the back corners
 local terrace=group("Terrace")
 for _,dx in {-90,-70,70,90}do local x,z=at(dx,-44);n(prop("Planter","Planter",x,z,0,4,terrace))end
 for _,s in {{-104,-118},{104,-118}}do local x,z=at(s[1],s[2]);n(prop("Pine","Pine",x,z,0,30,terrace))end

 -- the Hall's interaction marker (optional marker: older scenes without it still load)
 local markers=scene:FindFirstChild("Markers")
 if markers then
  for _,mk in markers:GetChildren()do if mk:GetAttribute("RTS_LobbyMarker74")=="LobbyRanks"then mk:Destroy()end end
  local mk=require(SS.RTSLobbyMarkers74).make("LobbyRanks")
  local y=groundY(hx,hz-4)
  mk:PivotTo(CF(hx,y+.1,hz-4));mk.Parent=markers
 end
 scene:SetAttribute("RTS_LobbyDressing192",count)
 return count
end
return D
