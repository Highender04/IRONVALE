-- Shared miniature medieval art direction. Cosmetic parts never change gameplay footprints.
local Art={}
local Materials=require(script.Parent.RTSMaterials)
Art.MaterialVersion=Materials.Version
Art.Version=18
Art.Textures={Ashlar="rbxassetid://91962946866486",Meadow="rbxassetid://74273935343108",Slate="rbxassetid://72427640829782",Timber="rbxassetid://73267555874953",Roof="rbxassetid://97987224818608",Water="rbxassetid://125695115355694"}
Art.Palettes={
 AmberCrossing={Grass=Color3.fromRGB(172,228,223),Rock=Color3.fromRGB(192,209,235),Leaves=Color3.fromRGB(76,145,74),Bank=Color3.fromRGB(194,176,132)},
 Frostford={Grass=Color3.fromRGB(173,215,235),Rock=Color3.fromRGB(179,202,234),Leaves=Color3.fromRGB(63,124,110),Bank=Color3.fromRGB(190,188,163)},
 HighlandPass={Grass=Color3.fromRGB(189,227,214),Rock=Color3.fromRGB(203,212,232),Leaves=Color3.fromRGB(76,132,83),Bank=Color3.fromRGB(189,178,146)},
 Thornwood={Grass=Color3.fromRGB(152,213,205),Rock=Color3.fromRGB(180,200,225),Leaves=Color3.fromRGB(57,121,69),Bank=Color3.fromRGB(177,164,129)},
 RavenMarsh={Grass=Color3.fromRGB(155,208,219),Rock=Color3.fromRGB(180,197,218),Leaves=Color3.fromRGB(62,126,91),Bank=Color3.fromRGB(164,160,125)},
 SunscarReach={Grass=Color3.fromRGB(244,229,180),Rock=Color3.fromRGB(218,211,207),Leaves=Color3.fromRGB(122,145,76),Bank=Color3.fromRGB(218,194,139)},
 TwinRivers={Grass=Color3.fromRGB(171,229,225),Rock=Color3.fromRGB(193,210,235),Leaves=Color3.fromRGB(72,143,87),Bank=Color3.fromRGB(194,178,135)},
}
-- Neutral tints retain the actual diffuse colours rather than compensating for old assets.
for name,palette in pairs(Art.Palettes)do
 palette.Grass=name=="Frostford"and Color3.fromRGB(210,225,228)or name=="SunscarReach"and Color3.fromRGB(242,231,194)or Color3.fromRGB(221,235,215)
 palette.Rock=Color3.fromRGB(220,227,237)
 palette.Leaves=name=="Thornwood"and Color3.fromRGB(215,237,212)or Color3.fromRGB(235,245,226)
end
-- Authored expansion palettes follow the legacy tint normalization above.
local mapThemes=require(script.Parent.RTSMapThemes)
for name,style in pairs(mapThemes.MapStyles)do Art.Palettes[name]=mapThemes.Styles[style]end
local function cosmetic(parent,name,size,cf,material,color,variant)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material;p.Color=color
 p.MaterialVariant=variant or "";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 Materials.apply(p,"Map");p.Parent=parent
 return p
end
function Art.water(part)
 if part:GetAttribute("RTS_SurfaceOverride70")then return end
 part.Material=Enum.Material.Glass;part.MaterialVariant="";part.Color=Color3.fromRGB(43,105,168)
 part.Reflectance=.07;part.Transparency=.05
 local texture=part:FindFirstChild("IronvaleWaterRipples")
 if not texture then texture=Instance.new("Texture");texture.Name="IronvaleWaterRipples";texture.Face=Enum.NormalId.Top;texture.Parent=part end
 texture.Texture=Materials.Definitions.Water.ColorMap;texture.StudsPerTileU=24;texture.StudsPerTileV=24
 texture.Color3=Color3.fromRGB(191,213,226);texture.Transparency=.55
 return texture
end
function Art.part(p,kind,buildingType)
 if not p:IsA("BasePart")or p:GetAttribute("RTS_SurfaceOverride70")or p:GetAttribute("RTS_MountainMaterial71")or p:GetAttribute("RTS_MountainMaterial72")or p:GetAttribute("RTS_ImportedTree73")or p.Transparency>=1 then return end
 local n=p.Name:lower()
 if kind~="Unit"and n:find("roof",1,true)then
  if n:find("canvas",1,true)then
   p.Material=Enum.Material.Fabric;p.MaterialVariant="";p.Color=Color3.fromRGB(224,214,180)
  elseif buildingType=="Chapel"or buildingType=="Hospital"or buildingType=="Keep"or buildingType=="Armory"then
   p.Material=Enum.Material.RoofShingles;p.MaterialVariant="IronvaleSlateRoof";p.Color=Color3.fromRGB(178,196,217)
  else
   p.Material=Enum.Material.ClayRoofTiles;p.MaterialVariant="IronvaleTerracotta";p.Color=Color3.fromRGB(245,230,211)
  end
 elseif p.Material==Enum.Material.Cobblestone then
  p.Material=Enum.Material.Limestone;p.MaterialVariant="IronvaleAshlar"
  p.Color=(n:find("foundation",1,true)or n:find("floor",1,true)or n=="courtyard")and Color3.fromRGB(181,190,200)or Color3.fromRGB(227,231,231)
 elseif kind~="Unit"and(n=="plasterwalls"or n=="hall"or n=="ward"or n=="millhouse")then
  p.Material=Enum.Material.Plaster;p.MaterialVariant="";p.Color=Color3.fromRGB(230,225,209)
 elseif p.Material==Enum.Material.WoodPlanks or p.Material==Enum.Material.Wood then
  p.Material=Enum.Material.WoodPlanks;p.MaterialVariant="IronvaleSeasonedTimber"
  p.Color=(n:find("timber",1,true)or n:find("post",1,true)or n:find("beam",1,true))and Color3.fromRGB(170,146,116)or Color3.fromRGB(237,220,189)
 elseif p.Material==Enum.Material.Metal then p.Reflectance=.04
 elseif kind~="Unit"and n:find("mediccross",1,true)then p.Material=Enum.Material.SmoothPlastic
 end
 if kind~="Unit"and n=="crop"then p.Color=Color3.fromRGB(171,178,74)end
end
local originalPart=Art.part
function Art.part(p,kind,buildingType)
 originalPart(p,kind,buildingType)
 Materials.apply(p,kind)
 if kind~="Map"and kind~="Unit"then require(script.Parent.RTSMedievalStyle95).part(p,buildingType)end
end
function Art.mountScout(model)
 local torso=model:FindFirstChild("Torso")
 if not torso or model:FindFirstChild("HorseBody")then return end
 local cf=torso.CFrame;local color=Color3.fromRGB(135,112,82)
 local function piece(name,size,offset)
  local p=cosmetic(model,name,size,cf*offset,Enum.Material.SmoothPlastic,color)
  p.Anchored=false;p.Massless=true
  local weld=Instance.new("WeldConstraint");weld.Part0=torso;weld.Part1=p;weld.Parent=p
  return p
 end
 piece("HorseBody",Vector3.new(2.3,1.6,4.1),CFrame.new(0,-2.2,.4))
 piece("HorseNeck",Vector3.new(1,2,1.3),CFrame.new(0,-1.3,-1.8)*CFrame.Angles(-.3,0,0))
 piece("HorseHead",Vector3.new(1.1,1,1.7),CFrame.new(0,-.5,-2.5))
 for _,x in {-.75,.75}do for _,z in {-1.1,1.4}do piece("HorseLeg",Vector3.new(.45,2.3,.45),CFrame.new(x,-3.45,z))end end
end
function Art.apply(model,kind)
 if kind=="Unit"then
  local typeName=model:GetAttribute("RTS_UnitType")or model.Name;local team=model:GetAttribute("RTS_TeamId")or 1
  require(script.Parent.RTSUnitArt).rebuild(model,typeName,team)
  if not require(script.Parent.RTSArtistRoster93).unit(model,typeName,team)then require(script.Parent.RTSArtistModels92).unit(model,typeName,team)end
  require(script.Parent.RTSModelFit99).unit(model,typeName,false)
  return model
 end
 local buildingType=model:GetAttribute("RTS_BuildingType")or model.Name
 if buildingType=="SentryTower"then require(script.Parent.RTSModelFit99).building(model,buildingType);return model end
 if buildingType=="Castle"and require(script.Parent.RTSMedievalStyle95).castle(model)then require(script.Parent.RTSModelFit99).building(model,"Castle");return model end
 if kind=="Unit"and(model:GetAttribute("RTS_UnitType")=="Scout"or model.Name=="Scout")then Art.mountScout(model)end
 for _,p in model:GetDescendants()do Art.part(p,kind,buildingType)end
 if kind~="Map"and require(script.Parent.RTSArtistModels92).building(model,buildingType)then require(script.Parent.RTSModelFit99).building(model,buildingType);return model end
 if kind=="Unit"or kind=="Map"or model:GetAttribute("RTS_ArtDetailVersion")==Art.Version then return end
 model:SetAttribute("RTS_ArtDetailVersion",Art.Version)
 local body=model:FindFirstChild("Hall",true)or model:FindFirstChild("Ward",true)or model:FindFirstChild("MillHouse",true)
 if body and body:IsA("BasePart")then
  local timber=Color3.fromRGB(158,135,106)
  for _,side in {-1,1}do
   for _,x in {-.43,0,.43}do
    cosmetic(model,"FacadeTimber",Vector3.new(.24,body.Size.Y,.22),body.CFrame*CFrame.new(body.Size.X*x,0,side*(body.Size.Z/2+.08)),Enum.Material.WoodPlanks,timber,"IronvaleSeasonedTimber")
   end
   cosmetic(model,"FacadeLintel",Vector3.new(body.Size.X,.22,.24),body.CFrame*CFrame.new(0,body.Size.Y*.28,side*(body.Size.Z/2+.08)),Enum.Material.WoodPlanks,timber,"IronvaleSeasonedTimber")
  end
 end
 -- Existing authored windows, military racks, market awnings and machinery retain their roles.
 require(script.Parent.RTSModelFit99).building(model,buildingType)
end
function Art.refresh(model,mapName)
 local palette=Art.Palettes[mapName]or Art.Palettes.AmberCrossing
 local count=0
 for _,p in ipairs(model:GetDescendants())do
  if p:IsA("BasePart")and not p:GetAttribute("RTS_SurfaceOverride70")and not p:GetAttribute("RTS_MountainMaterial71")and not p:GetAttribute("RTS_MountainMaterial72")and not p:GetAttribute("RTS_ImportedTree73")then
   local n=p.Name
   if n=="Ground"then p.Color=palette.Grass
   elseif n=="Canopy"or n=="FoliageCrown"then p.Color=palette.Leaves
   elseif n=="BorderRock"or n=="CliffOutcrop"or n=="SlateLedge"then p.Color=palette.Rock end
   if n=="Water"or n=="River"or n=="DistantWater"then Art.water(p)
   else Materials.apply(p,"Map")end
   count+=1;if count%350==0 then task.wait()end
  end
 end
 model:SetAttribute("RTS_MaterialVersion",Materials.Version)
end
function Art.map(model,mapName)
 if model:GetAttribute("RTS_ReferenceArt")then Art.refresh(model,mapName);return end
 local palette=Art.Palettes[mapName]or Art.Palettes.AmberCrossing
 local rocks,leaves={},{}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and not p:GetAttribute("RTS_SurfaceOverride70")and not p:GetAttribute("RTS_MountainMaterial71")and not p:GetAttribute("RTS_MountainMaterial72")and not p:GetAttribute("RTS_ImportedTree73")then
  local n=p.Name
  if n=="Ground"then p.Material=Enum.Material.Grass;p.MaterialVariant="IronvaleMeadow";p.Color=palette.Grass
  elseif n=="River"or n=="Water"then Art.water(p)
  elseif n=="BorderRock"then
   p.Material=Enum.Material.Slate;p.MaterialVariant="IronvaleCliffSlate";p.Color=palette.Rock;rocks[#rocks+1]=p
  elseif n=="RiverPebble"or n=="CrossingNotch"or n=="CrossingCap"then
   p.Material=Enum.Material.Slate;p.MaterialVariant="IronvaleCliffSlate";p.Color=palette.Rock
  elseif n=="WornRiverbank"then p.Material=Enum.Material.Sand;p.MaterialVariant="";p.Color=palette.Bank
  elseif n:match("^FarmPlot_")then
   p.Color=palette.Bank:Lerp(Color3.fromRGB(125,100,64),.65)
   for i=1,3 do
    cosmetic(p,"HarvestMarker",Vector3.new(1.4,.7,1.0),p.CFrame*CFrame.new((i-2)*.6,.65+(i==2 and .5 or 0),0),Enum.Material.Fabric,Color3.fromRGB(232,189,64))
   end
   local label=p:FindFirstChild("FarmSpotLabel")
   if label and label:IsA("BillboardGui")then label.MaxDistance=125 end
 elseif n=="Road"then p.Material=Enum.Material.Ground;p.MaterialVariant="";p.Color=palette.Bank:Lerp(Color3.fromRGB(157,144,117),.35)
  elseif n=="Canopy"then
   p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Color=palette.Leaves
   if p:IsA("Part")and not p.CanCollide then leaves[#leaves+1]=p end
  elseif n=="RiverReed"then p.Color=palette.Leaves:Lerp(Color3.fromRGB(173,176,104),.45)
  else Art.part(p,"Map")end
  Materials.apply(p,"Map")
 end end
 local details=Instance.new("Folder");details.Name="ReferenceLandscape";details.Parent=model:FindFirstChild("Static")or model
 local ground=model:FindFirstChild("Ground")
 if ground then
  for side=1,4 do
   local half=side<=2 and ground.Size.Z/2 or ground.Size.X/2
   local length=side<=2 and ground.Size.X or ground.Size.Z
   local count=math.ceil(length/42)
   for segment=1,count do
    local along=-length/2+(segment-.5)*(length/count)
    for tier=1,3 do
     local depth=42-tier*7
     local rise=({7,16,23})[tier]+((segment*7+side*3)%9)-4
     local edge=half+depth*.5+2+(tier-1)*9
     local x,z
     if side==1 then x,z=along,-edge elseif side==2 then x,z=along,edge elseif side==3 then x,z=-edge,along else x,z=edge,along end
     local height=({30,14,10})[tier]
     local size=side<=2 and Vector3.new(length/count+4,height,depth)or Vector3.new(depth,height,length/count+4)
     cosmetic(details,"CliffOutcrop",size,ground.CFrame*CFrame.new(x,rise,z)*CFrame.Angles(0,math.rad(((segment*11+side*3)%9)-4),0),Enum.Material.Slate,palette.Rock,"IronvaleCliffSlate")
    end
   end
   task.wait()
  end
 end
 for i,p in rocks do
  for tier=1,3 do
   local size=Vector3.new(p.Size.X*(1.04+(3-tier)*.02),math.max(1,p.Size.Y*.15),p.Size.Z*(1.04+(3-tier)*.02))
   cosmetic(details,"SlateLedge",size,p.CFrame*CFrame.new(0,p.Size.Y*(tier*.22-.45),0),Enum.Material.Slate,palette.Rock:Lerp(Color3.new(1,1,1),tier*.025),"IronvaleCliffSlate")
  end
  if i%20==0 then task.wait()end
 end
 for i,p in leaves do
  local size=p.Size;p.Shape=Enum.PartType.Block;p.Size=Vector3.new(size.X*.70,size.Y*.86,size.Z*.70)
  cosmetic(details,"FoliageCrown",Vector3.new(size.X*.45,size.Y*.38,size.Z*.45),p.CFrame*CFrame.new(0,size.Y*.54,0),Enum.Material.SmoothPlastic,palette.Leaves:Lerp(Color3.fromRGB(129,165,89),.12))
  if i%30==0 then task.wait()end
 end
 model:SetAttribute("RTS_ReferenceArt",Art.Version)
 Art.refresh(model,mapName)
end
function Art.backdrop(map)
 local ground=map and map:FindFirstChild("Ground")
 if not ground or not ground:IsA("BasePart")then return nil end
 local scenery=Instance.new("Model");scenery.Name="RTSScenery"
 local palette=Art.Palettes[map:GetAttribute("RTS_MapName")or map.Name]or Art.Palettes.AmberCrossing
 local sea=cosmetic(scenery,"DistantWater",Vector3.new(ground.Size.X+1600,.18,ground.Size.Z+1600),ground.CFrame*CFrame.new(0,-8,0),Enum.Material.Glass,Color3.fromRGB(43,105,168))
 Art.water(sea);sea.CastShadow=false
 for i=1,3 do
  local width=i*12
  cosmetic(scenery,"IslandSlate",Vector3.new(ground.Size.X+width,i==1 and 4 or 3,ground.Size.Z+width),ground.CFrame*CFrame.new(0,-(i*2.5+.5),0),Enum.Material.Slate,palette.Rock,"IronvaleCliffSlate")
 end
 return scenery
end
return Art
