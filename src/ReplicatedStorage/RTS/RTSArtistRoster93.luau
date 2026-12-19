local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Artist-made models only. Cosmetic adapters; no combat, economy or movement decisions.
local Art={}
local C,V,A=CFrame.new,Vector3.new,CFrame.Angles
local roles=require(script.Parent.RTSUnitArt).Roles
local armored={Swordsman=true,Shieldman=true,Halberdier=true,Crossbowman=false,Commander=true,Knight=true,MirrorGuard=true}
local people={Crossbowman="RPGRanger",Wizard="RPGWizard",Surgeon="RPGCleric",Bowman="RPGRanger",Longbowman="RPGRanger",MountedArcher="RPGRanger",BeastTamer="RPGRanger",Bandit="RPGRogue",Thief="RPGRogue",Bola="RPGRogue",Hornbearer="RPGCleric",Scout="RPGRanger",LightCavalry="RPGRogue",Spearman="RPGRanger"}
local ships={FishingBoat="boat-row-small",Ferry="boat-row-large",RiverScout="ship-small",PatrolShip="ship-small",ArrowGalley="ship-small",FireBarge="ship-small",Cruiser="ship-medium",Destroyer="ship-medium",Battleship="ship-large",AdmiralShip="ship-medium"}
local engines={Catapult="Roman Catapult",Trebuchet="Simply Medieval Trebuchet",Ballista="Geropaii Ballista",BatteringRam="Medieval Battering Ram"}
local flyers={Gryphon="Glistreal Griffin Rig",Wyvern="Soaring Dragon Rig"}
local function library()local s=game:FindFirstChild("ServerStorage");return s and s:FindFirstChild("RTSArtistLibrary93")end
local function sanitize(m)
 for _,d in m:GetDescendants()do
  if d:IsA("LuaSourceContainer")or d:IsA("Humanoid")or d:IsA("AnimationController")or d:IsA("ObjectValue")or d:IsA("CFrameValue")or d.Name=="InitialPoses"or d:IsA("Constraint")or d:IsA("BodyMover")then d:Destroy()
  elseif d:IsA("BasePart")then
   d.CanCollide=false;d.CanTouch=false;d.CanQuery=false;d.Massless=true;d.Anchored=false
   d:SetAttribute("RTS_ArtistOpacity93",d.Transparency)
  end
 end
end
local function link(p0,p1,name)
 local j=Instance.new("Motor6D");j.Name=name;j.Part0=p0;j.Part1=p1;j.C0=p0.CFrame:ToObjectSpace(p1.CFrame);j.Parent=p0;return j
end
local function prepare(source,name)
 local m=source:Clone();m.Name=name;sanitize(m)
 local connected={};local jointIndex=0
 for _,d in m:GetDescendants()do if d:IsA("Motor6D")and d.Part1 then
  jointIndex+=1;d.Name="Artist93_"..name.."_"..jointIndex.."_"..d.Part1.Name;connected[d.Part1]=true
  if d.Part0 then d.C0=d.Part0.CFrame:ToObjectSpace(d.Part1.CFrame)*d.C1;d.Transform=C()end
 end end
 local root=m:FindFirstChild("RootPart",true)or m:FindFirstChild("HumanoidRootPart",true)
 if not root then
  local bounds=m:GetBoundingBox();root=Instance.new("Part");root.Name="RootPart";root.Size=V(.01,.01,.01);root.Transparency=1;root.CFrame=C(bounds.Position);root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.Massless=true;root.Parent=m
 end
 m.PrimaryPart=root
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p~=root and not connected[p]then jointIndex+=1;link(root,p,"Artist93_"..name.."_"..jointIndex.."_"..p.Name)end end
 return m
end

local function rigEngine96(m,kind)
 local root=m.PrimaryPart;if not root then return end
 local box,size=m:GetBoundingBox();local serial=0
 local function group(label,parts,at)
  if #parts==0 then return end
  serial+=1
  local pivot=Instance.new("Part");pivot.Name="Mechanism96_"..label;pivot.Size=V(.01,.01,.01);pivot.Transparency=1;pivot.CanCollide=false;pivot.CanTouch=false;pivot.CanQuery=false;pivot.Massless=true;pivot.CFrame=C(at);pivot.Parent=m
  link(root,pivot,"Artist96_"..label.."_"..serial)
  local chosen={};for _,p in parts do chosen[p]=true end
  for _,j in m:GetDescendants()do if j:IsA("Motor6D")and j.Part1 and chosen[j.Part1]then
   j.Part0=pivot;j.C0=pivot.CFrame:ToObjectSpace(j.Part1.CFrame);j.C1=C()
  end end
 end
 if kind=="BatteringRam"then
  local groups={}
  for _,sub in m:GetDescendants()do if sub:IsA("Model")then
   local b,s=sub:GetBoundingBox();local q=box:PointToObjectSpace(b.Position)/size
   local label=s.X/size.X>.8 and #sub:GetDescendants()<=16 and q.Y>-.2 and q.Y<.1 and"RamSlideX"or s.X/size.X<.25 and s.Y/size.Y>.25 and q.Y<-.25 and"WheelZ"
   if label then local list={};for _,p in sub:GetDescendants()do if p:IsA("BasePart")then list[#list+1]=p end end;groups[#groups+1]={label,list,b.Position}end
  end end
  for _,g in groups do group(g[1],g[2],g[3])end
 elseif kind=="Ballista"then
  local list={};local at=V()
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p~=root and box:PointToObjectSpace(p.Position).Y/size.Y>.12 then list[#list+1]=p;at+=p.Position end end
  if #list>0 then group("BallistaSlide",list,at/#list)end
 elseif kind=="Catapult"then
  local list={};local pivot
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p~=root then
   local q=box:PointToObjectSpace(p.Position)/size
   if math.abs(q.X-.088)<.065 and q.Y>.10 or p.Name=="Handle"and q.Y>.3 then list[#list+1]=p end
   if p.Size.Y>size.Y*.6 and math.abs(q.X)<.1 then pivot=p.Position-V(0,p.Size.Y*.34,0)end
  end end
  if pivot then group("ThrowX",list,pivot)end
 elseif kind=="Trebuchet"then
  local list={};local pivot=box.Position+V(-size.X*.196,size.Y*.317,0)
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p~=root then
   local q=box:PointToObjectSpace(p.Position)/size
   if p.Size.Z>size.X*.9 and p.Size.Y<2 and q.Y>.1 or p.Name=="Counterweight Frame"or(q.Y>.26 and q.X<-.24 and math.abs(q.Z)<.12)then list[#list+1]=p end
  end end
  group("ThrowZ",list,pivot)
 end
end

local function fit(m,height,width,depth)
 local _,size=m:GetBoundingBox()
 local factor=math.min(height/math.max(.01,size.Y),width and width/math.max(.01,size.X)or math.huge,depth and depth/math.max(.01,size.Z)or math.huge)
 m:ScaleTo(m:GetScale()*factor)
 return factor
end
local function position(m,cf,floor)
 local bounds,size=m:GetBoundingBox()
 m:PivotTo(cf*C(0,floor+size.Y/2,0)*bounds:ToObjectSpace(m:GetPivot()))
end
local function engineFit99(m,kind,gameFrame,floor)
 local shape=require(script.Parent.Constants).ModelDimensions99[kind]
 if not shape then return false end
 local basis
 if kind=="Trebuchet"then basis=m:FindFirstChild("Base",true)
 else
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Name=="Part"and(not basis or p.Size.Magnitude>basis.Size.Magnitude)then basis=p end end
 end
 local box=m:GetBoundingBox()
 local forward
 if basis then
  forward=(kind=="Ballista"and basis.CFrame.ZVector or basis.CFrame.RightVector)
 else forward=Vector3.new(0,0,-1)end
 if kind=="Ballista"then
  local sum,n=Vector3.zero,0
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Position.Y>box.Y+.5 then sum+=p.Position;n+=1 end end
  if n>0 and forward:Dot(sum/n-basis.Position)<0 then forward=-forward end
 end
 forward=Vector3.new(forward.X,0,forward.Z).Unit
 local frame=CFrame.lookAt(box.Position,box.Position+forward)
 m:PivotTo(frame:Inverse()*m:GetPivot())
 local cf,size=require(script.Parent.RTSModelFit99).measure(m,CFrame.identity)
 local factor=math.min(shape.Height/size.Y,shape.Width/size.X,shape.Length/size.Z)
 m:ScaleTo(m:GetScale()*factor)
 local center,s,lo=require(script.Parent.RTSModelFit99).measure(m,CFrame.identity)
 m:PivotTo(gameFrame*C(-center.X,floor-lo.Y,-center.Z)*m:GetPivot())
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  if p.Material==Enum.Material.Wood or p.Material==Enum.Material.WoodPlanks then p.Material=Enum.Material.Wood;p.MaterialVariant="";p.Color=Color3.fromRGB(113,81,50)
  elseif p.Material==Enum.Material.Metal or p.Material==Enum.Material.DiamondPlate then p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Color=Color3.fromRGB(87,96,104)end
 end end
 for _,j in m:GetDescendants()do if j:IsA("Motor6D")and j.Part1 and j.Part1.Name:find("Mechanism96_",1,true)==1 then
 local pivot=j.Part1;local rotation=gameFrame.Rotation
 if j.Name:find("RamSlideX",1,true)then
  rotation=CFrame.fromMatrix(Vector3.zero,gameFrame.LookVector,gameFrame.UpVector,gameFrame.LookVector:Cross(gameFrame.UpVector))
 elseif j.Name:find("ThrowZ",1,true)or j.Name:find("WheelZ",1,true)then rotation=rotation*A(0,math.pi/2,0)end
 pivot.CFrame=C(pivot.Position)*rotation
 j.C0=j.Part0.CFrame:ToObjectSpace(pivot.CFrame)*j.C1
 for _,c in m:GetDescendants()do if c:IsA("Motor6D")and c.Part0==pivot and c.Part1 then c.C0=pivot.CFrame:ToObjectSpace(c.Part1.CFrame)*c.C1 end end
end end
 return true
end
local function bone(m,names)
 for _,n in names do for _,x in m:GetDescendants()do if x.Name==n and x:IsA("Bone")then return x end end end
end
local function accessory(parent,source,name,height,target,offset)
 if not source or not target then return end
 local m=prepare(source,name)
 if name=="ArtistWeapon93"then
  local bounds,sz=m:GetBoundingBox();local longest=math.max(sz.X,sz.Y,sz.Z)
  local factor=height/longest;m:ScaleTo(m:GetScale()*factor)
  bounds,sz=m:GetBoundingBox()
  local rot=source.Name=="Crossbow"and C()or sz.Z>sz.Y and sz.Z>sz.X and A(math.pi/2,0,0)or sz.X>sz.Y and A(0,0,math.pi/2)or C()
  for _,p in m:GetDescendants()do if p:IsA("BasePart")and p~=m.PrimaryPart then p.CFrame=rot*(p.CFrame-bounds.Position)end end
  m.PrimaryPart.CFrame=C()
  for _,j in m:GetDescendants()do if j:IsA("Motor6D")and j.Part0 and j.Part1 then j.C0=j.Part0.CFrame:ToObjectSpace(j.Part1.CFrame);j.C1=C()end end
 else
  fit(m,height);local bounds=m:GetBoundingBox();m:PivotTo(C()*bounds:ToObjectSpace(m:GetPivot()))
 end
 local value=Instance.new("ObjectValue");value.Name="ArtistBone93";value.Value=target;value.Parent=m
 local cf=Instance.new("CFrameValue");cf.Name="ArtistOffset93";local requested=offset or C();cf.Value=C(target.WorldCFrame:VectorToObjectSpace(parent.PrimaryPart.CFrame:VectorToWorldSpace(requested.Position)))*target.WorldCFrame.Rotation:Inverse()*parent.PrimaryPart.CFrame.Rotation*requested.Rotation;cf.Parent=m
 m:PivotTo(target.TransformedWorldCFrame*cf.Value);m.Parent=parent
 link(parent.PrimaryPart,m.PrimaryPart,"Artist93_"..name)
 return m
end
local function garment(m,kind,team)
 local color=TC.pick(team,Color3.fromRGB(53,97,147),Color3.fromRGB(157,64,56))
 if kind=="Wizard"then color=Color3.fromRGB(62,67,108)
 elseif kind=="Bandit"or kind=="Thief"then color=Color3.fromRGB(64,76,61)
 elseif kind=="Surgeon"then color=Color3.fromRGB(219,209,180)end
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  local mat=p:GetAttribute("RTS_SourceMaterial93")or""
  if mat=="Blue"or mat=="LightBlue"then p.Color=color end
  if p.Name=="ArmGuard.L"or p.Name=="ArmGuard.R"or p.Name=="ShoulderPad.L"or p.Name=="ShoulderPad.R"or p.Name=="ShoulderPads"or p.Name=="Guard"or p.Name=="Belt"then
   if p:IsA("MeshPart")then p.TextureID=""end
   local surface=p:FindFirstChildWhichIsA("SurfaceAppearance");if surface then surface:Destroy()end
   p.Color=TC.pick(team,Color3.fromRGB(53,97,147),Color3.fromRGB(157,64,56))
  end
  if kind=="Crossbowman"and p.Name=="Cloak"then p.Transparency=1;p:SetAttribute("RTS_ArtistOpacity93",1)end
 end end
end
local function makeActor(model,source,key,height,atFloor,clip,subname)
 local m=prepare(source,subname or"ArtistBody93")
 local factor=fit(m,height)
 position(m,model.PrimaryPart.CFrame,atFloor)
 m:SetAttribute("ArtistClip93",clip or key);m:SetAttribute("ArtistClipScale93",factor);m:SetAttribute("ArtistSource93",key)
 m.Parent=model
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("ArtistRigidBone93")then
  local b=bone(m,{p:GetAttribute("ArtistRigidBone93")})
  if b then p:SetAttribute("ArtistRigidOffset93",b.WorldCFrame:ToObjectSpace(p.CFrame))end
 end end
 link(model.PrimaryPart,m.PrimaryPart,"Artist93_"..m.Name)
 return m
end
local function weaponFor(kind,role)
 if kind=="Builder"or kind=="Repairman"then return"WarHammer",1.35
 elseif role.Tool=="Sword"then return"Sword",2.1
 elseif role.Tool=="ShortSword"then return"ShortSword",1.35
 elseif role.Tool=="Spear"then return"Spear",3.6
 elseif role.Tool=="Halberd"then return"Halberd",3.5
 elseif role.Tool=="Staff"then return"Staff",3.2
 elseif role.Tool=="Bow"then return"Bow",1.8
 elseif role.Tool=="Longbow"then return"Bow",2.35
 elseif role.Tool=="Crossbow"then return"Crossbow",1.8
 elseif role.Tool=="Horn"then return nil
 elseif role.Tool=="Blowpipe"then return nil
 elseif role.Tool=="Bola"then return nil end
end
local unit0
function Art.unit(model,kind,team)
 -- Units like the Work Boat borrow another kind's rig (Constants ArtKind); the stud overlay keeps their own kind.
 local d=require(script.Parent.Constants).Units[kind]
 local r=unit0(model,d and d.ArtKind or kind,team)
 local stud=script.Parent:FindFirstChild("RTSStudRoster189") -- pass189: stud art over native ships and flyers
 if r and stud then local S=require(stud);if S.OverlayKinds and S.OverlayKinds[kind]then S.overlay(model,kind,team)end end
 return r
end
unit0=function(model,kind,team)
 local stud=script.Parent:FindFirstChild("RTSStudRoster189") -- pass189 stud-voxel units first
 if stud and require(stud).unit(model,kind,team)then return true end
 if ships[kind] then
  local def=require(script.Parent.Constants).Units[kind]
  if def and require(script.Parent.RTSArtistFleet159).apply(model,kind,team,def) then return true end
 end
 local newer=script.Parent:FindFirstChild("RTSArtistRoster97")
 if newer and require(newer).unit(model,kind,team)then return true end
 if model:FindFirstChild("ArtistRoster93")then return true end
 local lib=library();if not lib or not model.PrimaryPart then return false end
 local role=roles[kind]or{}
 local sourceKey=ships[kind]or engines[kind]or flyers[kind]or(kind=="WarHound"and"Wolf")or(kind=="King"and"King")or(armored[kind]and"KnightBody")or people[kind]or(role.Tool and"Farmer")
 local source=sourceKey and lib:FindFirstChild(sourceKey)
 if not source then return false end
 -- Keep established interaction/collision anchors, hide only previous render geometry.
 local old={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then old[#old+1]=p end end
 local marker=Instance.new("Folder");marker.Name="ArtistRoster93";marker.Parent=model
 local floor=-model.PrimaryPart.Size.Y/2
 local actor
 if ships[kind]then
  actor=prepare(source,"ArtistVessel93");fit(actor,9,kind=="Battleship"and 6 or 4.8,kind=="Battleship"and 11 or 8)
  position(actor,model.PrimaryPart.CFrame*A(0,math.pi,0),kind=="FishingBoat"and-.55 or-.9)
  actor.Parent=model;link(model.PrimaryPart,actor.PrimaryPart,"Artist93_Vessel")
  actor:SetAttribute("ArtistSource93",sourceKey)
  if kind=="FireBarge"then
   local cargoLib=game.ServerStorage:FindFirstChild("RTSArtistLibrary98");local barrel=cargoLib and cargoLib:FindFirstChild("Barrel")
   if barrel then
    for index,x in {-.75,.75}do
     local cargo=prepare(barrel,"ArtistCargo98_"..index);fit(cargo,.9,.75,.75)
     local bounds,size=cargo:GetBoundingBox()
     cargo:PivotTo(model.PrimaryPart.CFrame*C(x,-.25+size.Y/2,.45)*bounds:ToObjectSpace(cargo:GetPivot()))
     cargo.Parent=actor;link(actor.PrimaryPart,cargo.PrimaryPart,"Artist98_Cargo_"..index)
    end
   end
  end
  for _,j in actor:GetDescendants()do if j:IsA("Motor6D")and j.Part1 then
   local n=j.Part1.Name
   if sourceKey:find("boat-row",1,true)and n:match("_mesh1$")then j.Name="Artist98_Rowers"
   elseif not sourceKey:find("boat-row",1,true)and(n:match("_mesh1$")or n:match("_mesh2$"))then
    j.Name="Artist98_Sail_"..n;local p=j.Part1
    local skin=p:FindFirstChildWhichIsA("SurfaceAppearance")
    if skin then skin.Color=TC.pick(team,Color3.fromRGB(129,158,184),Color3.fromRGB(186,117,103));p.Color=Color3.new(1,1,1)end
   end
  end end
  require(script.Parent.RTSShipLivery107).apply(actor,kind,team)
 elseif engines[kind]then
  actor=prepare(source,"ArtistEngine93");rigEngine96(actor,kind)
  if not engineFit99(actor,kind,model.PrimaryPart.CFrame,floor)then
   fit(actor,4.8,5.8,7.4);position(actor,model.PrimaryPart.CFrame,floor)
  end
  actor.Parent=model;link(model.PrimaryPart,actor.PrimaryPart,"Artist93_Engine");actor:SetAttribute("ArtistSource93",sourceKey)
  local launchPart,best
  for _,p in actor:GetDescendants()do if p:IsA("BasePart")and p~=actor.PrimaryPart and p.Transparency<.95 then
   local q=model.PrimaryPart.CFrame:PointToObjectSpace(p.Position)
   local score=kind=="Ballista"and(-q.Z+q.Y*.5)or q.Y
   if q.Y>-.1 and(not best or score>best)then launchPart,best=p,score end
  end end
  if launchPart and kind~="BatteringRam"then
   local a=Instance.new("Attachment");a.Name="ArtistLaunch98"
   a.Position=launchPart.CFrame:VectorToObjectSpace(model.PrimaryPart.CFrame.LookVector*math.min(launchPart.Size.Magnitude*.15,.4))
   a.Parent=launchPart
  end
  for _,j in actor:GetDescendants()do if j:IsA("Motor6D")and j.Name:find("Wheel",1,true)then
   local p=j.Part1;local radius=p and math.max(p.Size.Y,p.Size.Z)*.5 or .43
   if p and p.Name:find("Mechanism96",1,true)then
    radius=0
    for _,v in actor:GetDescendants()do if v:IsA("Motor6D")and v.Part0==p and v.Part1 then
     radius=math.max(radius,(v.Part1.Position-p.Position).Magnitude+math.min(v.Part1.Size.Y,v.Part1.Size.Z)*.5)
    end end
   end
   j:SetAttribute("Artist98_WheelRadius",math.clamp(radius,.15,2))
  end end
 elseif flyers[kind]then
  actor=prepare(source,"ArtistFlyer93");fit(actor,6,kind=="Gryphon"and 8.5 or 10,8)
  position(actor,model.PrimaryPart.CFrame*(kind=="Gryphon"and A(0,math.pi,0)or C()),kind=="Gryphon"and-.5 or .25)
  actor.Parent=model;link(model.PrimaryPart,actor.PrimaryPart,"Artist93_Flyer");actor:SetAttribute("ArtistSource93",sourceKey)
  if kind=="Gryphon"then require(script.Parent.RTSArtistRoster97).rider(model,team)end
  if kind=="Wyvern"then for _,p in actor:GetDescendants()do if p:IsA("MeshPart")then p.Color=Color3.fromRGB(86,112,99);p.Material=Enum.Material.SmoothPlastic end end end
 elseif kind=="WarHound"then actor=makeActor(model,source,sourceKey,2.2,floor,"Wolf")
 else
  local h=role.Mounted and 3.5 or kind=="King"and 4.65 or 4.3
  actor=makeActor(model,source,sourceKey,h,role.Mounted and -1.25 or floor,sourceKey)
  garment(actor,kind,team)
  actor:SetAttribute("ArtistMounted93",role.Mounted==true)
  if role.Mounted then makeActor(model,lib.Horse,"Horse",3.6,floor,"Horse","ArtistHorse93")end
  local head=bone(actor,{"Head"});local right=bone(actor,{"Palm.R","Wrist.R","Fist.R"});local left=bone(actor,{"Palm.L","Wrist.L","Fist.L"})
  local helmet=(armored[kind]or kind=="Crossbowman")and(kind=="Knight"and"Helmet3"or kind=="Shieldman"and"Helmet2"or"Helmet1")
  if helmet then accessory(model,lib[helmet],"ArtistHelmet93",role.Mounted and .78 or .95,head,C(0,.10,0))end
  local builtIn=(sourceKey=="RPGWizard"and kind=="Wizard")or(sourceKey=="RPGRanger"and(role.Tool=="Bow"or role.Tool=="Longbow"))or(sourceKey=="RPGRogue"and role.Tool=="ShortSword")or(sourceKey=="RPGCleric"and kind=="Surgeon")
  for _,p in actor:GetDescendants()do if p:IsA("BasePart")and(p.Name=="Wizard_Staff"or p.Name=="Ranger_Bow"or p.Name=="Rogue_Dagger"or p.Name=="Cleric_Staff")and not builtIn then p.Transparency=1;p:SetAttribute("RTS_ArtistOpacity93",1)end end
  if armored[kind]or kind=="Crossbowman"then
   local chest=bone(actor,{"Torso","Chest"})
   local pads=accessory(model,lib.ShoulderPads,"ArtistPauldron93",role.Mounted and .36 or .45,chest,C(0,.23,0))
   if pads then for _,p in pads:GetDescendants()do if p:IsA("BasePart")then p.Color=kind=="Commander"and Color3.fromRGB(163,133,70)or TC.pick(team,Color3.fromRGB(51,97,149),Color3.fromRGB(153,59,51))end end end
  end
  local weapon,height=weaponFor(kind,role)
  if builtIn then weapon=nil end
  if weapon then
   local hand=(role.Tool=="Bow"or role.Tool=="Longbow")and left or right
   accessory(model,lib[weapon],"ArtistWeapon93",role.Mounted and height*.82 or height,hand,C(0,(role.Tool=="Bow"or role.Tool=="Longbow"or role.Tool=="Crossbow")and 0 or height*.28,0))
  end
  if role.Shield then
   local shield=accessory(model,lib.Shield,"ArtistShield93",role.Shield=="Tower"and 2.3 or 1.5,left,C(0,0,-.18)*A(0,math.pi/2,0))
   if shield then for _,p in shield:GetDescendants()do if p:IsA("BasePart")then p.Color=TC.pick(team,Color3.fromRGB(48,85,129),Color3.fromRGB(150,64,53))end end end
  end
 end
 if not actor then marker:Destroy();return false end
 -- Specialty tools retain their established animated anchors until dedicated artist props replace them.
 local preserve={}
 if role.Tool=="Horn"then preserve.Horn=true;preserve.HornMouth=true
 elseif role.Tool=="Blowpipe"then preserve.Blowpipe=true;preserve.BlowpipeBinding=true
 elseif role.Tool=="Bola"then preserve.BolaCord=true;preserve.BolaWeight=true
 elseif role.Tool=="Medicine"then preserve.MedicineBag=true end
 for _,p in old do
  if preserve[p.Name]then
   local hand=bone(actor,{"Fist.R","Palm.R","Wrist.R"})
   if hand then
    local oldHand=model:FindFirstChild("RHand")
    local offset=oldHand and oldHand.CFrame:ToObjectSpace(p.CFrame)or C()
    p:SetAttribute("ArtistSpecialBone93",hand.Name);p:SetAttribute("ArtistSpecialOffset93",hand.WorldCFrame.Rotation:Inverse()*model.PrimaryPart.CFrame.Rotation*offset)
   end
  else p.Transparency=1;p.CanQuery=false;p:SetAttribute("RTS_ArtistHidden93",true)end
 end
 model:SetAttribute("RTS_ArtistRoster93",true);model:SetAttribute("RTS_ArtistSource93",sourceKey)
 return true
end
return Art
