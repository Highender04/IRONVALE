local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Purpose-built silhouettes and additive levels, contained within original footprints.
local A={};local V=Vector3.new;local C=CFrame.new
local stone=Color3.fromRGB(170,174,161);local dark=Color3.fromRGB(69,81,84);local wood=Color3.fromRGB(109,78,48);local gold=Color3.fromRGB(194,156,78)
local Materials=require(script.Parent.RTSMaterials)
local function part(parent,name,size,cf,color,mat)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or Enum.Material.Limestone
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 Materials.apply(p,"Building");return p
end
function A.building(m,kind,cf)
 if kind~="WizardTower"and kind~="SpellFactory"then return end
 for _,x in ipairs(m:GetChildren())do if x:IsA("BasePart")and x~=m.PrimaryPart then x:Destroy()end end
 local tower=kind=="WizardTower"
 local body=part(m,"StoneDrum",tower and V(6,10,6)or V(10,7,9),cf*C(0,tower and 5.5 or 4,0),stone)
 body.CanCollide=true
 if tower then
  part(m,"OverhangingGallery",V(7.8,.8,7.8),cf*C(0,10.7,0),dark)
  for _,x in {-2.8,2.8}do for _,z in {-2.8,2.8}do part(m,"Pinnacle",V(.6,3.2,.6),cf*C(x,12,z),stone)end end
  local orb=part(m,"EmberLens",V(1.9,1.9,1.9),cf*C(0,12,0),Color3.fromRGB(228,159,84),Enum.Material.Glass);orb.Shape=Enum.PartType.Ball
  part(m,"LensCradle",V(3,.35,3),cf*C(0,10.9,0),gold,Enum.Material.Metal)
  for _,y in {1.1,5.5,9.7}do part(m,"StoneStringCourse",V(6.25,.22,6.25),cf*C(0,y,0),dark)end
  for _,side in {-1,1}do
   part(m,"LensBrace",V(.18,1.3,.18),cf*C(side*1.15,11.5,0)*CFrame.Angles(0,0,-side*.28),gold,Enum.Material.Metal)
   part(m,"ArrowSlitSide",V(.12,1.5,.42),cf*C(side*3.04,7,0),dark,Enum.Material.Metal)
  end
 else
  part(m,"CopperRoof",V(11,.7,10),cf*C(0,7.7,0),Color3.fromRGB(95,132,119),Enum.Material.Metal)
  local dome=part(m,"ObservatoryDome",V(6,4,6),cf*C(1,9,0),Color3.fromRGB(95,132,119),Enum.Material.Metal);dome.Shape=Enum.PartType.Ball
  for _,x in {-4,4}do part(m,"Buttress",V(1,8,1.2),cf*C(x,4,-3.7),dark)end
  part(m,"FoundryChimney",V(1.5,5,1.5),cf*C(-3,9,2),stone)
  part(m,"ChimneyCowl",V(1.9,.3,1.9),cf*C(-3,11.65,2),dark)
  part(m,"ObservatoryEave",V(10.5,.25,9.5),cf*C(0,7.2,0),wood,Enum.Material.WoodPlanks)
  part(m,"CopperDomeFinial",V(.22,1.1,.22),cf*C(1,11.3,0),gold,Enum.Material.Metal)
  for _,x in {-3.1,3.1}do
   part(m,"FoundryWindow",V(.7,1.65,.12),cf*C(x,4.6,-4.56),dark,Enum.Material.Metal)
   part(m,"WindowLintel",V(1.1,.22,.32),cf*C(x,5.55,-4.6),stone)
  end
 end
 local door=part(m,"RecessedDoor",V(2.4,4,.15),cf*C(0,2.4,tower and -3.05 or -4.55),wood,Enum.Material.WoodPlanks)
 for _,x in {-1.8,1.8}do part(m,"DoorJamb",V(.45,4.8,.4),door.CFrame*C(x,0,0),dark)end
 for _,y in {4.5,7}do part(m,"SlitWindow",V(.45,1.4,.15),cf*C(tower and 0 or 3,y,tower and -3.1 or -4.6),dark,Enum.Material.Metal)end
end
local function gable(f,base,name,width,depth,eave,rise,color)
 local pitch=math.atan(rise/(width/2));local slope=math.sqrt((width/2)^2+rise^2)
 for _,side in {-1,1}do
  part(f,name.."Roof",V(slope,.38,depth),base*C(side*width/4,eave+rise/2,0)*CFrame.Angles(0,0,-side*pitch),color,Enum.Material.RoofShingles)
 end
 part(f,name.."Ridge",V(.35,.35,depth+.1),base*C(0,eave+rise+.12,0),dark,Enum.Material.Metal)
end
local function window(f,base,x,y,z)
 part(f,"WindowRecess",V(1.0,1.4,.12),base*C(x,y,z),dark,Enum.Material.SmoothPlastic)
 part(f,"WindowSill",V(1.4,.2,.4),base*C(x,y-.8,z),stone)
 part(f,"WindowMullion",V(.12,1.3,.15),base*C(x,y,z-.1),wood,Enum.Material.Wood)
 for _,side in {-1,1}do part(f,"WindowShutter",V(.32,1.4,.14),base*C(x+side*.7,y,z-.1),wood,Enum.Material.Wood)end
end
local function hideBaseRoof(m,hide)
 for _,p in m:GetChildren()do if p:IsA("BasePart")and(p.Name=="RoofLeft"or p.Name=="RoofRight")then
  if p:GetAttribute("RTS_OriginalTransparency")==nil then p:SetAttribute("RTS_OriginalTransparency",p.Transparency)end
  p:SetAttribute("RTS_UpgradeHidden",hide or nil)
  p.Transparency=hide and 1 or p:GetAttribute("RTS_OriginalTransparency")
 end end
end
function A.level(m,level,constants)
 if m:FindFirstChild("ArtistArchitecture92")then require(script.Parent.RTSArtistModels92).level(m,level);return end
 local kind=m:GetAttribute("RTS_BuildingType")
 local catalog=constants.Buildings[kind];if catalog and catalog.MaxLevel then level=math.min(level,catalog.MaxLevel)end
 if kind=="Blacksmith"then require(script.Parent.RTSForgeArt).level(m,level);return end
 local defs=constants.BuildingLevels[kind];if not defs or not m.PrimaryPart then return end
 local previous=m:FindFirstChild("DevelopmentLevelArt")
 if previous and previous:GetAttribute("Level")==level then return end
 if previous then previous:Destroy()end
 hideBaseRoof(m,level>=2 and(kind=="House"or kind=="Barracks"or kind=="Watchtower"))
 if level<2 then return end
 local f=Instance.new("Folder");f.Name="DevelopmentLevelArt";f:SetAttribute("Level",level);f.Parent=m
 local base=m.PrimaryPart.CFrame*C(0,-m.PrimaryPart.Size.Y/2,0)
 local size=constants.Buildings[kind].Size;local w,z=size.X/2,size.Z/2
 if kind=="Bank"then
  for _,x in {-4.5,4.5}do part(f,"VaultButtress",V(.8,7,1.4),base*C(x,3.5,3),stone)end
  part(f,"VaultedTreasury",V(7,3.5,5),base*C(0,7,1),stone)
  gable(f,base*C(0,0,1),"Treasury",8,6,8.75,1.8,dark)
  for _,x in {-2.5,2.5}do window(f,base,x,7.2,-1.6)end
 elseif kind=="Dock"then
  part(f,"CranePost",V(.6,7,.6),base*C(3.5,3.5,-2.5),wood,Enum.Material.Wood)
  part(f,"CraneArm",V(6,.4,.4),base*C(1.2,6.7,-2.5),wood,Enum.Material.Wood)
  part(f,"CraneRope",V(.1,3,.1),base*C(-1.4,5.1,-2.5),gold,Enum.Material.Fabric)
  for _,x in {-4,4}do part(f,"ReinforcedMooring",V(.85,3,.85),base*C(x,1.5,2.8),stone)end
 elseif kind=="Aviary"then
  for _,x in {-5,5}do for _,zz in {-5,5}do part(f,"NestingButtress",V(.7,9,.7),base*C(x,4.5,zz),stone)end end
  part(f,"RaisedNest",V(3,2,3),base*C(0,10.5,0),wood,Enum.Material.WoodPlanks)
  gable(f,base,"NestingTower",4.6,4.6,11.5,2,dark)
 elseif kind=="SkywardTower"then
  for _,x in {-2.7,2.7}do for _,zz in {-2.7,2.7}do part(f,"IronButtress",V(.45,9,.45),base*C(x,4.5,zz),stone)end end
  for _,side in {-1,1}do part(f,"ReinforcedBowLimb",V(1.8,.35,.55),base*C(side*2.15,11.5,-1.3)*CFrame.Angles(0,side*.2,0),gold,Enum.Material.Metal)end
 elseif kind=="Farm"then
  local farmWood=Color3.fromRGB(166,134,91);local farmTrim=Color3.fromRGB(125,119,96);local farmRoof=Color3.fromRGB(137,151,154)
  for i=1,level do
   part(f,"RaisedCropBed",V(1.4,.35,5.5),base*C(-w+.9+i*1.5,.55,.3),Color3.fromRGB(121,139,66),Enum.Material.LeafyGrass)
  end
  local granary=base*C(w-2,0,z-2)
  part(f,"Granary",V(3,3,3),granary*C(0,1.65,0),farmWood,Enum.Material.WoodPlanks)
  gable(f,granary,"Granary",3.6,3.6,3.15,1.2,farmRoof)
  for _,side in {-1,1}do part(f,"GranaryBeam",V(.16,3.1,.16),granary*C(side*1.4,1.65,-1.54),farmTrim,Enum.Material.Wood)end
  part(f,"GranaryDoor",V(1,1.8,.12),granary*C(0,1.1,-1.56),farmTrim,Enum.Material.Wood)
  part(f,"GranaryDoorLintel",V(1.5,.2,.3),granary*C(0,2.15,-1.6),farmWood,Enum.Material.Wood)
  for _,side in {-1,1}do part(f,"GranaryCornerPost",V(.22,3.0,.22),granary*C(side*1.45,1.65,1.4),farmTrim,Enum.Material.Wood)end
  part(f,"GranaryThreshold",V(1.3,.18,.55),granary*C(0,.2,-1.65),stone,Enum.Material.Limestone)
  for _,x in {-3.8,-1.1}do part(f,"HarvestSack",V(.7,.8,.7),base*C(x,.75,3.9),Color3.fromRGB(186,170,127),Enum.Material.Fabric)end
  require(script.Parent.RTSFarmPlots68).scaleDetails(f,base,require(script.Parent.RTSFarmPlots68).scale(m))
 elseif kind=="House"then
  local upper=level==3 and 3.5 or 2.6;local eave=6.5+upper
  part(f,"UpperStorey",V(10.8,upper,8.8),base*C(0,6.5+upper/2,0),Color3.fromRGB(213,202,175),Enum.Material.Plaster)
  for _,x in {-5.2,0,5.2}do part(f,"TimberFrame",V(.28,upper+.2,9.0),base*C(x,6.5+upper/2,0),wood,Enum.Material.Wood)end
  for _,zz in {-4.5,4.5}do
   part(f,"UpperSillBeam",V(10.9,.28,.28),base*C(0,6.55,zz),wood,Enum.Material.Wood)
   for _,x in {-3,3}do window(f,base,x,7.9,zz)end
  end
  for _,x in {-3,3}do window(f,base,x,4.1,4.65)end
  for _,side in {-1,1}do for _,zz in {-2.5,2.5}do window(f,base*C(side*5.65,0,zz)*CFrame.Angles(0,side*math.pi/2,0),0,4.1,0)end end
  gable(f,base,"Townhouse",11.6,9.8,eave,2.5,dark)
  if level==3 then
   part(f,"HearthChimney",V(1.2,6,1.2),base*C(3.7,eave+1.1,2.4),stone)
   part(f,"ChimneyPot",V(1.5,.35,1.5),base*C(3.7,eave+4.2,2.4),dark)
   part(f,"StoneLintel",V(3.8,.65,.55),base*C(0,4.8,-4.8),stone)
  end
 elseif kind=="Barracks"then
  part(f,"OfficersStorey",V(size.X-2,2.3,size.Z-2),base*C(0,8.0,0),level==3 and stone or Color3.fromRGB(208,198,169),level==3 and Enum.Material.Limestone or Enum.Material.Plaster)
  for _,x in {-w+1.2,w-1.2}do for _,zz in {-z+1.2,z-1.2}do part(f,"HallButtress",V(.7,9.4,.7),base*C(x,4.7,zz),stone)end end
  gable(f,base,"MusterHall",size.X-.5,size.Z-.5,9.2,2.8,dark)
  for _,zz in {-z+.8,z-.8}do for _,x in {-4.5,4.5}do window(f,base,x,8,zz)end end
  for _,side in {-1,1}do for _,zz in {-3.4,3.4}do window(f,base*C(side*(w-.45),0,zz)*CFrame.Angles(0,side*math.pi/2,0),0,4.5,0)end end
  for _,zz in {-z+.45,z-.45}do
   local banner=part(f,"MusterBanner",V(1.5,3,.14),base*C(0,5.2,zz),TC.pick((m:GetAttribute("RTS_TeamId")or 1),Color3.fromRGB(57,99,154),Color3.fromRGB(163,63,53)),Enum.Material.Fabric)
   part(f,"BannerRail",V(2.1,.18,.28),banner.CFrame*C(0,1.6,0),wood,Enum.Material.Wood)
  end
  if level==3 then
   local turret=base*C(4.7,0,3.5)
   part(f,"OfficersWatch",V(3.3,4.4,3.3),turret*C(0,11,0),stone)
   gable(f,turret,"OfficersWatch",3.8,3.8,13.2,1.6,dark)
   part(f,"HallCrest",V(1.6,2,.2),base*C(0,8,-z+.5),gold,Enum.Material.Metal)
  end
 elseif kind=="Market"then
  local back=base*C(0,0,z-2.7)
  part(f,"CountingHouse",V(size.X-3,5.4,4.4),back*C(0,2.9,0),level==3 and stone or wood,level==3 and Enum.Material.Limestone or Enum.Material.WoodPlanks)
  gable(f,back,"Merchant",size.X-2.2,5.2,5.6,2.0,dark)
  for _,x in {-4,4}do window(f,back,x,3.6,-2.25)end
  part(f,"LockedTreasury",V(2.7,1.8,1.7),back*C(0,1.1,-.6),dark,Enum.Material.Metal)
  if level==3 then
   for _,x in {-w+.9,w-.9}do
    part(f,"GuildPier",V(.65,7,.65),base*C(x,3.5,0),stone)
    part(f,"GuildArchLintel",V(.8,.7,size.Z-1),base*C(x,6.7,0),stone)
   end
   part(f,"GuildSign",V(3.3,1.8,.25),base*C(0,5.2,-z+.6),wood,Enum.Material.Wood)
   part(f,"MerchantSeal",V(1,.9,.3),base*C(0,5.2,-z+.4),gold,Enum.Material.Metal)
  end
 elseif kind=="Watchtower"then
  for _,x in {-2.7,2.7}do for _,zz in {-2.7,2.7}do part(f,"StoneTowerPier",V(1,12,1),base*C(x,6,zz),stone)end end
  part(f,"MachicolationDeck",V(7.7,.7,7.7),base*C(0,13.2,0),stone)
  for _,zz in {-3.5,3.5}do for x=-3,3,1.5 do part(f,"CrownMerlon",V(.9,1.6,.7),base*C(x,15.4,zz),stone)end end
  for _,x in {-3.5,3.5}do for zz=-1.5,1.5,1.5 do part(f,"SideMerlon",V(.7,1.6,.9),base*C(x,15.4,zz),stone)end end
  if level==3 then
   part(f,"StoneShaft",V(5.2,11.2,5.2),base*C(0,6.5,0),stone)
   for _,x in {-2.65,2.65}do part(f,"ArrowSlit",V(.1,1.6,.35),base*C(x,9.2,0),dark,Enum.Material.SmoothPlastic)end
   part(f,"LookoutDrum",V(3.4,3.1,3.4),base*C(0,16,0),stone)
   gable(f,base,"Lookout",4.2,4.2,17.55,1.5,dark)
  end
 elseif kind=="SpellFactory"then
  for _,x in {-w+1.2,w-1.2}do for _,zz in {-z+1.2,z-1.2}do
   part(f,"ObservatoryButtress",V(.8,8.3,1),base*C(x,4.15,zz),stone)
  end end
  for i=1,12 do local a=i*math.pi/6
   part(f,"AstrolabeBand",V(.16,.22,1.8),base*C(1+math.cos(a)*3.4,10.7,math.sin(a)*3.4)*CFrame.Angles(0,-a,0),gold,Enum.Material.Metal)
  end
  part(f,"ObservatoryFinial",V(.22,2.8,.22),base*C(1,12,0),gold,Enum.Material.Metal)
  part(f,"CopperCollar",V(10.8,.45,9.8),base*C(0,7.45,0),Color3.fromRGB(95,132,119),Enum.Material.Metal)
 end
 -- All additions are cosmetic; no entrance, wall socket, footprint or boat clearance changes.
end
function A.unit(m,kind)
 local hand=m:FindFirstChild("RHand",true);local torso=m:FindFirstChild("Torso",true)
 local function fixed(base,name,size,offset,color,mat)
  local p=part(m,name,size,base.CFrame*offset,color,mat);p.Anchored=base.Anchored;p.Massless=true
  local w=Instance.new("WeldConstraint");w.Part0=base;w.Part1=p;w.Parent=p;return p
 end
 if kind=="Wizard"and hand then
  fixed(hand,"AshStaff",V(.16,4.5,.16),C(0,.55,0),wood,Enum.Material.Wood)
  for _,y in {1.2,2.3}do fixed(hand,"StaffBinding",V(.23,.12,.23),C(0,y,0),gold,Enum.Material.Metal)end
  local orb=fixed(hand,"StaffEmber",V(.7,.7,.7),C(0,2.9,0),Color3.fromRGB(226,156,79),Enum.Material.Glass);orb.Shape=Enum.PartType.Ball
  if torso then
   local book=fixed(torso,"ScholarSatchel",V(.7,.8,.35),C(.7,-.7,.4),wood,Enum.Material.Leather)
   fixed(book,"BookClasp",V(.17,.30,.07),C(0,0,-.21),gold,Enum.Material.Metal)
  end
 elseif kind=="Thief"and torso then
  fixed(torso,"CoinSatchel",V(.65,.7,.45),C(.7,-.6,.1),wood,Enum.Material.Leather)
  fixed(torso,"UtilityBelt",V(1.6,.18,1),C(0,-.65,0),dark,Enum.Material.Leather)
 end
end
return A
