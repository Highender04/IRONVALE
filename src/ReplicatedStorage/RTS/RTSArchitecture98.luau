local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Original Quaternius architecture fitted to existing gameplay anchors. No balance or collision changes.
local Art={Version=98}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sourceMap={
 House={"StudVoxel_Cottage"},
 BuildHut={"StudVoxel_BuildHut"},Barracks={"StudVoxel_Barracks"},MarineBarracks={"StudVoxel_MarineBarracks"},
 CoastalBattery={"StudVoxel_CoastalBattery"},FishingHarbor={"StudVoxel_FishingHarbor"},HarborChainPost={"StudVoxel_HarborChainPost"},
 ArcheryRange={"StudVoxel_ArcheryRange"},
 Market={"StudVoxel_Market"},
 Blacksmith={"StudVoxel_Blacksmith"},
 Armory={"StudVoxel_Armory"},
 SiegeWorkshop={"StudVoxel_SiegeWorkshop"},
 TrebuchetWorkshop={"StudVoxel_TrebuchetWorkshop"},
 
 Hospital={"StudVoxel_Hospital"},
 Chapel={"StudVoxel_Chapel"},
 Stable={"StudVoxel_Stable"},
 Watchtower={"StudVoxel_Watchtower"},
 WallTower={"StudVoxel_WallTower"},
 Keep={"StudVoxel_Keep"},
 WizardTower={"StudVoxel_WizardTower"},SpellFactory={"StudVoxel_SpellFactory"},
 
 Dock={"StudVoxel_Dock"},OceanDock={"StudVoxel_OceanDock"},
 SkywardTower={"StudVoxel_SkywardTower"},
 Farm={"StudVoxel_Farm"},
}
Art.Sources=sourceMap
-- pass189: stud-voxel art replaces the look only. The previous art is still built as an invisible
-- legacy layer so bodies, selection boxes, wall sockets and detail placement are measured exactly as before.
local legacyMap={
 House={"Houses_SecondAge_1_Level1","Houses_SecondAge_1_Level2","Houses_SecondAge_1_Level3"},
 Blacksmith={"Storage_SecondAge_Level1","Storage_SecondAge_Level2","Storage_SecondAge_Level3"},
 Chapel={"Temple_SecondAge_Level1","Temple_SecondAge_Level2","Temple_SecondAge_Level3"},
 Barracks={"Barracks_SecondAge_Level1","Barracks_SecondAge_Level2","Barracks_SecondAge_Level3"},
 MarineBarracks={"Barracks_SecondAge_Level1"},
 CoastalBattery={"WatchTower_SecondAge_Level1"},FishingHarbor={"Port_FirstAge_Level1"},HarborChainPost={"WatchTower_SecondAge_Level1"},
 ArcheryRange={"Archery_SecondAge_Level1","Archery_SecondAge_Level2","Archery_SecondAge_Level3"},
 Stable={"TownCenter_FirstAge_Level1","TownCenter_FirstAge_Level2"},
 Watchtower={"RTS_Small_Watch_Tower","RTS_Watch_Tower"},
 WallTower={"WatchTower_SecondAge_Level1"},
 Farm={"Farm_Artist132_Level1","Farm_Artist132_Level2"},
 Dock={"Port_FirstAge_Level1","Port_FirstAge_Level2"},
 OceanDock={"Port_SecondAge_Level1","Port_SecondAge_Level2"},
 BuildHut={"Houses_FirstAge_1_Level1"},
 Market={"Market_FirstAge_Level1","Market_FirstAge_Level2","Market_SecondAge_Level3"},
 Armory={"Storage_SecondAge_Level3"},
 SiegeWorkshop={"Storage_FirstAge_Level2","Storage_SecondAge_Level2","Storage_SecondAge_Level3"},
 TrebuchetWorkshop={"Storage_FirstAge_Level1"},
 Hospital={"Temple_FirstAge_Level1","Temple_FirstAge_Level2","Temple_FirstAge_Level3"},
 Keep={"RTS_Fortress","Wonder_SecondAge_Level2"},
 WizardTower={"TowerHouse_SecondAge"},
 SpellFactory={"Temple_SecondAge_Level2","Temple_SecondAge_Level3"},
 SkywardTower={"WatchTower_SecondAge_Level2","WatchTower_SecondAge_Level3"},
}
Art.Legacy=legacyMap
local function stud(name)return type(name)=="string"and name:sub(1,10)=="StudVoxel_"end
-- 2026-12 realistic style: an imported Real_<X> model (art/real/buildings.py) replaces StudVoxel_<X> when present
local function real(lib,name)return stud(name)and lib:FindFirstChild("Real_"..name:sub(11))or nil end
local function quiet(p)for _,fx in p:GetChildren()do if fx:IsA("Smoke")or fx:IsA("Fire")or fx:IsA("ParticleEmitter")or fx:IsA("Light")or fx:IsA("Sparkles")then fx.Enabled=false end end end
-- Native factories already give these roles purpose-built silhouettes.
local native={Aviary=true,Bank=true,NavalResearch=true,Outpost=true}
function Art.usesNative(kind)return native[kind]==true end
local studOverlay189 -- assigned below (needs bounds)
local function styleNative0(model,kind)
 local root=model.PrimaryPart
 if not root then return end
 if kind=="Bank"or kind=="Aviary"then
  if model:FindFirstChild("Dressed footing")then return end
  root.Transparency=1
  local plinth=Instance.new("Part")
  plinth.Name="Dressed footing";plinth.Size=V(root.Size.X,.43,root.Size.Z)
  plinth.CFrame=root.CFrame*C(0,-root.Size.Y/2+.15,0)
  plinth.Anchored=true;plinth.CanCollide=false;plinth.CanTouch=false;plinth.CanQuery=true
  plinth.Material=Enum.Material.Limestone;plinth.Color=Color3.fromRGB(135,137,120)
  plinth.Parent=model
  for _,p in model:GetDescendants()do
   if p:IsA("BasePart")and p~=root and p.Material==Enum.Material.Limestone then
    p.MaterialVariant="";p.Color=Color3.fromRGB(132,135,120)
   end
  end
 elseif kind=="NavalResearch"then
  local agency=model:FindFirstChild("NavalChartHouse76")
  if agency then
   for _,p in agency:GetChildren()do
    if p:IsA("BasePart")and(p.Material==Enum.Material.Wood or p.Material==Enum.Material.WoodPlanks)then
     p.MaterialVariant="";p.Color=p.Color:Lerp(Color3.fromRGB(87,65,48),.27)
    end
   end
  end
 end
end
local seated={Armory=.16,Watchtower=.14,Keep=.16,SpellFactory=.13,TrebuchetWorkshop=.16}
local forts={WallTower=true,Watchtower=true,Keep=true,Outpost=true,Gatehouse=true,SkywardTower=true}
local function bounds(m)
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.98 then
  local h=p.Size/2;for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*V(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
 end end
 return (lo+hi)/2,hi-lo,lo
end
local function retain(p,kind)
 local n=p.Name
 if kind=="Gatehouse"then return n=="GateBar"or n=="GateCrossbar"or n=="GateThreshold"end
 if kind=="Warhorn"then return n:find("Horn",1,true)and not n:find("House",1,true)end
 if kind=="WizardTower"then return n=="EmberLens"or n=="LensCradle"or n=="LensBrace"end
 if kind=="Hospital"then return n:find("MedicCross",1,true)or n:find("MedicalCross",1,true)end
 if kind=="Blacksmith"then return n:find("Anvil",1,true)or n:find("Hammer",1,true)or n=="ForgeSign"or n:find("ForgeH",1,true)or n:find("HearthJamb",1,true)or n=="ForgeChimney"or n=="ChimneyCoping"or n=="BankedEmbers"end
 if kind=="Stable"then return n=="Trough"or n=="Hay"or n=="StallDivider"end
 if kind=="TrebuchetWorkshop"or kind=="SiegeWorkshop"then return n=="CranePost"or n=="CraneArm"end
 if kind=="Armory"then return n=="WeaponRack"end

 return false
end
local function frontage(model,layer,kind)
 if kind~="Armory"and kind~="Barracks"then return end
 local root=model.PrimaryPart
 local floor=-root.Size.Y/2
 local wood=Color3.fromRGB(102,71,49)
 local limestone=Color3.fromRGB(135,136,120)
 local iron=Color3.fromRGB(69,76,77)
 local function detail(name,size,position,material,color,shape,rotation)
  local p=Instance.new("Part")
  p.Name=name;p.Size=size;p.CFrame=root.CFrame*C(position)*(rotation or CFrame.identity)
  p.Material=material;p.Color=color;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=true
  if shape then p.Shape=shape end
  p:SetAttribute("RTS_ArtistOpacity92",0);p.Parent=layer
 end
 if kind=="Armory"then
  local z=-2.20
  detail("Reinforced armoury door",V(2.88,3.70,.22),V(0,floor+1.78,z),Enum.Material.WoodPlanks,wood)
  for _,side in {-1,1}do
   detail("Stone door jamb",V(.42,3.82,.46),V(side*1.56,floor+1.82,z),Enum.Material.Limestone,limestone)
  end
  detail("Stone door lintel",V(3.58,.43,.50),V(0,floor+3.81,z),Enum.Material.Limestone,limestone)
  for _,y in {1.0,2.65}do detail("Door iron strap",V(2.76,.16,.12),V(0,floor+y,z-.15),Enum.Material.Metal,iron)end
  return
 end
 local x,z=root.Size.X*.42,-root.Size.Z*.43
 local team=TC.pick(model:GetAttribute("RTS_TeamId"),Color3.fromRGB(72,104,136),Color3.fromRGB(144,76,60))
 for _,side in {-1,1}do
  detail("Training trestle leg",V(.24,1.28,.24),V(x+side*.55,floor+.60,z+.15),Enum.Material.Wood,wood)
 end
 detail("Training trestle",V(1.66,.22,.27),V(x,floor+1.14,z+.12),Enum.Material.Wood,wood)
 local round=Enum.PartType.Cylinder
 local face=A(0,math.pi/2,0)
 detail("Practice shield rim",V(.16,1.24,1.24),V(x,floor+1.52,z-.09),Enum.Material.Metal,iron,round,face)
 detail("Practice shield",V(.10,1.04,1.04),V(x,floor+1.52,z-.19),Enum.Material.WoodPlanks,team,round,face)
 detail("Practice shield boss",V(.13,.29,.29),V(x,floor+1.52,z-.28),Enum.Material.Metal,limestone,round,face)
 detail("Sparring post",V(.28,2.35,.28),V(-x,floor+1.13,z),Enum.Material.Wood,wood)
 detail("Sparring crosspiece",V(1.06,.22,.28),V(-x,floor+1.59,z),Enum.Material.Wood,wood)
end
local function warhorn99(model)
 local ss=game:FindFirstChild("ServerStorage");local lib=ss and ss:FindFirstChild("RTSArtistLibrary99")
 local source=lib and lib:FindFirstChild("WarhornHorn");local root=model.PrimaryPart
 if not source or not root then return false end
 if model:FindFirstChild("ArtistWarhorn99")then return true end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then
  if p.Name=="GreatHorn"or p.Name=="HornBell"then p.Transparency=1;p.CanCollide=false;p.CanQuery=false
  elseif p.Material==Enum.Material.Wood or p.Material==Enum.Material.WoodPlanks then p.MaterialVariant="";p.Color=Color3.fromRGB(108,78,47)end
 end end
 local m=source:Clone();m.Name="ArtistWarhorn99"
 local center,size=bounds(m);local factor=math.min(7.0/size.Z,3.3/size.Y,4.0/size.X)
 m:ScaleTo(m:GetScale()*factor);center,size=bounds(m)
 local platform=model:FindFirstChild("SignalPlatform",true);local top=platform and root.CFrame:PointToObjectSpace(platform.Position).Y+platform.Size.Y/2 or 6.9
 m:PivotTo(root.CFrame*C(-center.X,top+.15+size.Y/2-center.Y,-center.Z)*m:GetPivot())
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
 m.Parent=model;model:SetAttribute("RTS_ArchitecturalRole99","Warhorn")
 require(script.Parent.RTSModelFit99).building(model,"Warhorn")
 return true
end
-- pass189: stud art over the native factories (Aviary, Bank, NavalResearch, Outpost, Warhorn).
-- The native parts stay in place, hidden, and RTSModelFit99 still measures them (RTS_StudNativeHidden189),
-- so bodies, selection and every gameplay anchor are unchanged; the stud layer is look-only.
studOverlay189=function(model,kind)
 local root=model.PrimaryPart;if not root or model:FindFirstChild("StudNative189")then return end
 local ss=game:FindFirstChild("ServerStorage");local lib=ss and ss:FindFirstChild("RTSArtistLibrary98")
 local source=lib and(real(lib,"StudVoxel_"..kind)or lib:FindFirstChild("StudVoxel_"..kind));if not source then return end
 local def=require(script.Parent.Constants).Buildings[kind];if not def then return end
 for _,p in model:GetDescendants()do
  if p:IsA("BasePart")and(p~=root or kind=="Wall"or kind=="SnareTrap"or kind=="CaltropTrap")and p.Name~="RTS_ClickTarget"and p.Name~="RTS_BodyCollider99"and p.Name~="GateBar"and p.Name~="GateCrossbar"and not p:GetAttribute("RTS_StudNativeHidden189")then
   p:SetAttribute("RTS_StudNativeHidden189",true);p:SetAttribute("RTS_OriginalOpacity98",p.Transparency);p.Transparency=1;p.CastShadow=false;quiet(p)
  end
 end
 local m=source:Clone();m.Name="StudNative189"
 local _,sz=bounds(m)
 local capY=({StableYard=7,TrainingYard=7,Well=9,SnareTrap=1.2,CaltropTrap=1.2})[kind]or def.Size.Y*1.6 -- yards are 2 studs tall in play; fences and props may rise above
 m:ScaleTo(m:GetScale()*math.min(def.Size.X*.97/sz.X,def.Size.Z*.97/sz.Z,capY/sz.Y))
 local center,size=bounds(m)
 local base=root.Transparency<.98 and root.Size.Y/2 or-root.Size.Y/2 -- sit on a visible foundation slab (yards), else on its underside
 m:PivotTo(root.CFrame*C(-center.X,base+size.Y/2-center.Y,-center.Z)*m:GetPivot())
 local team=model:GetAttribute("RTS_TeamId")or 1
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
  p:SetAttribute("RTS_StudNativeArt189",true)
  if p.Name=="TeamCloth"then p.Color=TC.pick(team,Color3.fromRGB(56,88,123),Color3.fromRGB(144,62,49))end
 end end
 m.Parent=model
end
function Art.styleNative(model,kind)styleNative0(model,kind);studOverlay189(model,kind)end
local overlayKinds189={Well=true,StableYard=true,TrainingYard=true,Gatehouse=true,Wall=true,SnareTrap=true,CaltropTrap=true}
function Art.studOverlay(model,kind)if overlayKinds189[kind]then studOverlay189(model,kind)end end
function Art.building(model,kind)
 if kind=="Warhorn"then local ok=warhorn99(model);studOverlay189(model,kind);return ok end
 local names=sourceMap[kind];local ss=game:FindFirstChild("ServerStorage");local lib=ss and ss:FindFirstChild("RTSArtistLibrary98")
 local older=ss and ss:FindFirstChild("RTSArtistLibrary97")
 if not names or not lib or not model.PrimaryPart then return false end
 local existing=model:FindFirstChild("ArtistArchitecture92")
 if existing then return existing:GetAttribute("RTS_ArchitectureVersion98")==98 end
 local def=require(script.Parent.Constants).Buildings[kind];if not def then return false end
 local root=model.PrimaryPart;local originals={};for _,p in model:GetDescendants()do if p:IsA("BasePart")then originals[#originals+1]=p end end
 local group=Instance.new("Model");group.Name="ArtistArchitecture92";group:SetAttribute("RTS_ArchitectureVersion98",98);group.Parent=model
 local scale=kind=="Farm"and(model:GetAttribute("RTS_FarmScale68")or 1)or 1
 local width,depth,height=def.Size.X*scale,def.Size.Z*scale,def.Size.Y*scale
 if kind=="Farm"then height=9*scale end
 if kind=="Blacksmith"then width*=.90;depth*=.80 end
 local floor=-root.Size.Y/2
 local maxLevel=math.min(def.MaxLevel or 2,2)
 local loaded=0
 local layerParent
 local function buildLayers(list,parent,prefix)
 local count=0
 layerParent=parent
 for level,name in list do
  if level>maxLevel then break end
  local source=real(lib,name) or lib:FindFirstChild(name) or (older and older:FindFirstChild(name))
  if not source then warn("[ART98] Missing source "..name);continue end
  local m=source:Clone();m.Name=prefix..level
  m:SetAttribute("RTS_ArtSource175",name)
  for _,item in m:GetDescendants()do
   if not(item:IsA("Model")or item:IsA("Folder")or item:IsA("BasePart")or item:IsA("DataModelMesh")or item:IsA("SurfaceAppearance")or item:IsA("Texture")or item:IsA("Decal"))then item:Destroy()end
  end
  local _,s=bounds(m)
  local factor=math.min(width*.97/s.X,depth*.97/s.Z,height*1.15/s.Y)
  if stud(name)then factor=math.min(width*.97/s.X,depth*.97/s.Z,height*1.6/s.Y)end -- fill the footprint; spires/chimneys may rise above
  m:ScaleTo(m:GetScale()*factor)
  local center,size=bounds(m)
  local y=floor+size.Y/2-(seated[kind] or 0)
  if kind=="Dock"or kind=="OceanDock"then y-=size.Y*.15 end
  m:PivotTo(root.CFrame*C(-center.X,y-center.Y,-center.Z)*m:GetPivot())
  local team=model:GetAttribute("RTS_TeamId")or 1
  for _,p in m:GetDescendants()do if p:IsA("BasePart")then
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
   p:SetAttribute("RTS_ArtistOpacity92",p.Transparency)
   local material=p:GetAttribute("Artist98_Material")or p:GetAttribute("Artist97_Material")
   local ashlar=kind=="Armory"and material=="Walls"or (kind=="Armory"or name=="RTS_Fortress")and(material=="Stone"or material=="Stone_Light")
   if ashlar then
    if p:IsA("MeshPart")then p.TextureID="" end
    local skin=p:FindFirstChildWhichIsA("SurfaceAppearance");if skin then skin:Destroy()end
    p.Material=Enum.Material.Limestone;p.Color=material=="Stone_Light"and Color3.fromRGB(156,151,132)or Color3.fromRGB(112,115,105)
   end
   if p.Name=="TeamCloth"then p.Color=TC.pick(team,Color3.fromRGB(56,88,123),Color3.fromRGB(144,62,49))end -- pass189 stud team colours
   if material=="Main"then
    p.Color=(kind=="SpellFactory"or kind=="WizardTower")and Color3.fromRGB(75,100,120)or forts[kind]and(TC.pick(team,Color3.fromRGB(56,88,123),Color3.fromRGB(144,62,49)))or kind=="Armory"and Color3.fromRGB(71,83,88)or Color3.fromRGB(162,79,50)
    local skin=p:FindFirstChildWhichIsA("SurfaceAppearance")
    if skin then skin.Color=p.Color;p.Color=Color3.new(1,1,1)elseif p:IsA("MeshPart")then p.TextureID=""end
   end
  end end
  if kind=="WallTower"and not stud(name)then require(script.Parent.RTSMedievalStyle95).model(m,kind)end
  if not stud(name)then frontage(model,m,kind)end
  m.Parent=layerParent or group;loaded+=1
 end
 return loaded
 end
 buildLayers(names,group,"ArtistLevel92_")
 if loaded==0 then group:Destroy();return false end
 local legacyNames=stud(names[1])and legacyMap[kind]
 if legacyNames then
  local measure=Instance.new("Model");measure.Name="ArtistLegacy189";measure.Parent=model
  local before=loaded;buildLayers(legacyNames,measure,"LegacyLevel_");loaded=before
  for _,p in measure:GetDescendants()do if p:IsA("BasePart")then
   p:SetAttribute("RTS_LegacyMeasure189",true);p.Transparency=1;p.CanQuery=false;p.CanCollide=false;p.CastShadow=false
  end end
 end
 for _,p in originals do
  if not retain(p,kind)then
   p:SetAttribute("RTS_ArtistHidden98",true);p:SetAttribute("RTS_OriginalOpacity98",p.Transparency);p.Transparency=1
   if stud(names[1])then quiet(p)end -- hidden native smoke/lights would float beside the replacement art
  else
   p:SetAttribute("Artist98_DetailRest",root.CFrame:ToObjectSpace(p.CFrame));p:SetAttribute("Artist98_DetailSize",p.Size)
   if p.Material==Enum.Material.Neon then p.Material=Enum.Material.SmoothPlastic end
   if stud(names[1])then -- stud art carries its own props: keep this piece's placement logic, hide only its look
    p:SetAttribute("RTS_ArtistHidden98",true);p:SetAttribute("RTS_OriginalOpacity98",p.Transparency);p.Transparency=1;quiet(p)
   end
  end
 end
 model:SetAttribute("RTS_ArchitectureVersion98",98)
 Art.level(model,model:GetAttribute("RTS_Level")or 1)
 return true
end
local function arrangeDetails(model,chosen,kind)
 local root=model.PrimaryPart;if not root then return end
 local groups={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("Artist98_DetailRest")then
  local n=p.Name
  local key=kind=="WizardTower"and"Lens"or kind=="Warhorn"and"Horn"or kind=="Hospital"and"Cross"or(kind=="Blacksmith"and(n=="ForgeSign"or n:find("SignAnvil",1,true)))and"Sign"or(kind=="Blacksmith"and(n:find("ForgeH",1,true)or n:find("Hearth",1,true)or n=="ForgeChimney"or n=="ChimneyCoping"or n=="BankedEmbers"))and"Forge"or kind=="Blacksmith"and"Anvil"or kind=="Stable"and"Stall"or(kind=="TrebuchetWorkshop"or kind=="SiegeWorkshop")and"Crane"
  if key then groups[key]=groups[key]or{};table.insert(groups[key],p)end
 end end
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge);local stoneTop=-math.huge;local stoneFront=math.huge
 for _,p in chosen:GetDescendants()do if p:IsA("BasePart")and(p:GetAttribute("RTS_LegacyMeasure189")and(p:GetAttribute("RTS_ArtistOpacity92")or 0)or p.Transparency)<.98 then
  local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
   local q=root.CFrame:PointToObjectSpace(p.CFrame*V(x*h.X,y*h.Y,z*h.Z))
   lo=lo:Min(q);hi=hi:Max(q)
   if p:GetAttribute("Artist98_Material")=="Stone"or p:GetAttribute("Artist98_Material")=="Stone_Light"then stoneTop=math.max(stoneTop,q.Y);stoneFront=math.min(stoneFront,q.Z)end
  end end end
 end end
 if lo.X==math.huge then return end
 -- Place the original equipment on the frontage rather than beyond the footprint.
 if kind=="Armory"then
  for _,p in model:GetChildren()do
   local rest=p:IsA("BasePart")and p:GetAttribute("Artist98_DetailRest")
   if rest then
    local originalSize=p:GetAttribute("Artist98_DetailSize")
    local factor=.68
    local x=lo.X*.57
    local y=-root.Size.Y/2+originalSize.Y*factor/2
    local front=math.max(-root.Size.Z/2+originalSize.Z*factor/2,lo.Z-.13)
    p.Size=originalSize*factor
    p.CFrame=root.CFrame*C(x,y,front)*rest.Rotation
   end
  end
 end
 if stoneTop==-math.huge then stoneTop=hi.Y end
 if stoneFront==math.huge then stoneFront=lo.Z end
 local size=hi-lo;local floor=-root.Size.Y/2
 for key,parts in groups do
  local a,b=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
  for _,p in parts do local cf=p:GetAttribute("Artist98_DetailRest");local h=p:GetAttribute("Artist98_DetailSize")/2
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=cf*V(x*h.X,y*h.Y,z*h.Z);a=a:Min(q);b=b:Max(q)end end end
  end
  local center=(a+b)/2;local dimensions=b-a
  local scale=(key=="Anvil"or key=="Sign")and .65 or key=="Forge"and .60 or key=="Stall"and .7 or key=="Crane"and .7 or 1
  local target
  if key=="Lens"then target=V(0,stoneTop+dimensions.Y*.5-.15,0)
  elseif key=="Horn"then target=V(0,stoneTop+dimensions.Y*.5-.20,-size.Z*.10)
  elseif key=="Cross"then target=V(0,floor+size.Y*.48,stoneFront-.04)
  elseif key=="Anvil"then target=V(-size.X*.28,floor+dimensions.Y*scale*.5+.06,stoneFront-dimensions.Z*scale*.5-.15)
  elseif key=="Forge"then target=V(-size.X*.22,floor+dimensions.Y*scale*.5+.03,lo.Z+dimensions.Z*scale*.5+.25)
  elseif key=="Stall"then target=V(size.X*.25,floor+dimensions.Y*scale*.5+.02,lo.Z+dimensions.Z*scale*.5+.2)
  elseif key=="Crane"then
   if kind=="TrebuchetWorkshop"then
    scale=.78;target=V(root.Size.X*.26,floor+dimensions.Y*scale*.5,-root.Size.Z*.24)
   else target=V(size.X*.22,floor+dimensions.Y*scale*.5,0)end
  else target=V(size.X*.22,floor+size.Y*.48,stoneFront-.05)end
  for _,p in parts do
   local rest=p:GetAttribute("Artist98_DetailRest")
   p.Size=p:GetAttribute("Artist98_DetailSize")*scale
   p.CFrame=root.CFrame*C(target+(rest.Position-center)*scale)*rest.Rotation
  end
 end
end
function Art.level(model,level)
 local group=model:FindFirstChild("ArtistArchitecture92")
 if not group or group:GetAttribute("RTS_ArchitectureVersion98")~=98 then return false end
 local chosen
 level=math.clamp(math.floor(level or 1),1,2)
 for i=level,1,-1 do chosen=group:FindFirstChild("ArtistLevel92_"..i);if chosen then break end end
 chosen=chosen or group:FindFirstChildWhichIsA("Model")
 for _,m in group:GetChildren()do for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  p.Transparency=m==chosen and(p:GetAttribute("RTS_ArtistOpacity92")or 0)or 1;p.CanQuery=m==chosen
 end end end
 group:SetAttribute("DisplayedLevel92",level)
 local kind=model:GetAttribute("RTS_BuildingType")or model.Name
 local legacy=model:FindFirstChild("ArtistLegacy189");local measured
 if legacy then for i=level,1,-1 do measured=legacy:FindFirstChild("LegacyLevel_"..i);if measured then break end end end
 if chosen then arrangeDetails(model,measured or chosen,kind)end
 if chosen and model.PrimaryPart and(kind=="WallTower"or kind=="Watchtower"or kind=="WizardTower"or kind=="Keep"or kind=="Outpost"or kind=="SkywardTower")then
  local center,size=bounds(chosen)
  local a=model.PrimaryPart:FindFirstChild("RTS_ArtistMuzzle92")or Instance.new("Attachment");a.Name="RTS_ArtistMuzzle92";a.Position=model.PrimaryPart.CFrame:PointToObjectSpace(center+model.PrimaryPart.CFrame.UpVector*size.Y*.27+model.PrimaryPart.CFrame.LookVector*size.Z*.15);a.Parent=model.PrimaryPart
  local lens=model:FindFirstChild("EmberLens",true);if kind=="WizardTower"and lens then a.Position=model.PrimaryPart.CFrame:PointToObjectSpace(lens.Position)end
 end
 require(script.Parent.RTSModelFit99).building(model,kind)
 return true
end
return Art
