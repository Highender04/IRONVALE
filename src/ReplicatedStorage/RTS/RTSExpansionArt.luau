local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Compact original silhouettes. Cosmetics never supply collision or combat authority.
local A={}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local wood=Color3.fromRGB(124,91,58);local dark=Color3.fromRGB(62,48,36);local stone=Color3.fromRGB(149,155,151);local iron=Color3.fromRGB(76,86,91);local linen=Color3.fromRGB(224,211,172)
local function part(m,n,s,cf,color,mat,shape)
 local p=Instance.new(shape=="Wedge"and"WedgePart"or"Part");p.Name=n;p.Size=s;p.CFrame=cf;p.Color=color or wood;p.Material=mat or Enum.Material.WoodPlanks
 if shape=="Ball"then p.Shape=Enum.PartType.Ball end
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=m
 require(script.Parent.RTSMaterials).apply(p,"Building");return p
end
function A.unit(kind,team)
 local d=require(script.Parent.Constants).Units[kind]
 if d and d.MovementLayer=="Sea"then return require(script.Parent.RTSNavyArt).unit(kind,team,d)end
 local m=Instance.new("Model");m.Name=kind
 local root=part(m,"HumanoidRootPart",V(3,3,5),C(),dark);root.Transparency=1;m.PrimaryPart=root
 local hum=Instance.new("Humanoid");hum.RequiresNeck=false;hum.BreakJointsOnDeath=false;hum.Parent=m
 local blue=TC.pick(team,Color3.fromRGB(63,108,172),Color3.fromRGB(169,65,55))
 local function p(n,s,cf,col,mat,shape)
  local v=part(m,n,s,cf,col,mat,shape);v:SetAttribute("RTS_ExpansionRest",cf);return v
 end
 if kind=="Gryphon"or kind=="Wyvern"then
  local coat=kind=="Gryphon"and Color3.fromRGB(154,118,70)or Color3.fromRGB(91,119,98)
  p("FlightBody",V(1.8,1.7,3.4),C(0,0,.1),coat,Enum.Material.Leather,"Ball")
  p("FlightNeck",V(.9,1.6,1.2),C(0,.7,-1.4)*R(-.35,0,0),coat,Enum.Material.Leather,"Ball")
  p("FlightHead",V(1,1,1.5),C(0,1.4,-2),kind=="Gryphon"and linen or coat,Enum.Material.Leather,"Ball")
  p("Beak",V(.55,.45,1),C(0,1.2,-2.8),Color3.fromRGB(194,157,83),Enum.Material.Metal,"Wedge")
  for _,side in {-1,1}do
   p(side==1 and"RightWing"or"LeftWing",V(4,.24,2.5),C(side*2.5,.35,.2)*R(0,side*.2,side*.13),kind=="Gryphon"and linen or coat:Lerp(dark,.25),Enum.Material.Fabric,"Wedge")
   for i=1,3 do p("WingTip"..side..i,V(.65,.16,2.3-i*.3),C(side*(3.1+i*.35),.3,1+i*.18),coat,Enum.Material.Leather)end
   p("Eye",V(.12,.14,.18),C(side*.49,1.55,-2.2),Color3.fromRGB(29,26,23),Enum.Material.SmoothPlastic,"Ball")
   p("Talon",V(.27,.9,.3),C(side*.55,-1.1,.2)*R(.4,0,0),iron,Enum.Material.Metal)
  end
  p("Tail",V(.5,.6,2.9),C(0,-.2,2.4)*R(-.1,0,0),coat,Enum.Material.Leather,"Wedge")
  p("Saddle",V(1.6,.35,1.4),C(0,1.05,.15),dark,Enum.Material.Leather)
  if kind=="Gryphon"then
   p("RiderTunic",V(.95,1.25,.7),C(0,1.8,.1),blue,Enum.Material.Fabric)
   p("RiderHead",V(.7,.75,.7),C(0,2.8,.1),Color3.fromRGB(212,176,137),Enum.Material.SmoothPlastic,"Ball")
   p("RiderHelm",V(.8,.4,.8),C(0,3.1,.1),stone,Enum.Material.Metal)
   p("RiderLance",V(.12,.12,4),C(.65,1.8,-1.2)*R(.13,0,0),wood)
  else p("ThroatEmber",V(.38,.38,.38),C(0,1.1,-2.8),Color3.fromRGB(224,139,65),Enum.Material.Glass,"Ball")end
  local muzzle=Instance.new("Attachment");muzzle.Name="RTS_ProjectileMuzzle";muzzle.Position=V(0,1,-2.9);muzzle.Parent=root
 else
  local length=kind=="Ferry"and 9 or kind=="FishingBoat"and 7 or 10
  p("Keel",V(2.2,.75,length),C(0,-.6,0),dark)
  p("Deck",V(4,.4,length-1),C(0,0,0),wood)
  for _,side in {-1,1}do
   p("HullPlanking",V(.42,1.5,length-1),C(side*1.9,-.25,0)*R(0,0,side*-.16),wood)
   p("Gunwale",V(.42,.23,length),C(side*2,.57,0),dark)
   for z=-length/2+1,length/2-1,1.7 do p("Rib",V(.2,.9,.18),C(side*1.65,-.1,z),dark)end
   p(side==1 and"StarboardOar"or"PortOar",V(3,.15,.3),C(side*2.6,.35,.8)*R(0,side*.25,0),wood)
  end
  p("Bow",V(3.6,1.5,2.2),C(0,-.2,-length/2)*R(0,math.pi,0),wood,Enum.Material.WoodPlanks,"Wedge")
  p("Stern",V(3.8,1,1),C(0,-.1,length/2-.2),wood)
  if kind=="Ferry"then
   for _,z in {-2,0,2}do p("Bench",V(3.2,.35,.65),C(0,.6,z),dark)end
   p("LandingRamp",V(2.5,.25,2.5),C(0,.35,-4)*R(.15,0,0),wood)
  elseif kind=="FishingBoat"then
   p("NetRoll",V(1.1,.75,2),C(.8,.7,1.1),Color3.fromRGB(135,148,119),Enum.Material.Fabric)
   for i=1,3 do p("FishBasket",V(.8,.6,.8),C(-.7,.5,i-1.5),wood)end
   p("FishingBoom",V(.18,2.2,.18),C(1.2,1.35,-1.4)*R(0,0,-.7),wood)
  else
   p("Mast",V(.28,5.5,.28),C(0,2.8,1.2),dark)
   p("Yard",V(3.5,.18,.18),C(0,4.7,1.2),wood)
   p("TeamSail",V(3,2.7,.12),C(0,3.25,1.2),blue,Enum.Material.Fabric)
   p("BowPlatform",V(3,.45,2.4),C(0,.65,-2.7),dark)
   if kind=="ArrowGalley"then
    p("VolleyStock",V(.35,.4,2.5),C(0,1.15,-3),wood)
    p("VolleyArms",V(2.8,.25,.3),C(0,1.1,-3.5),iron,Enum.Material.Metal)
   else
    p("PitchPot",V(1.1,1.1,1.1),C(0,1.15,-2.8),iron,Enum.Material.Metal,"Ball")
    p("PitchArm",V(.3,.3,2.7),C(0,1.4,-2.8),wood)
   end
  end
  local muzzle=Instance.new("Attachment");muzzle.Name="RTS_ProjectileMuzzle";muzzle.Position=V(0,1.3,-length/2);muzzle.Parent=root
 end
 m:SetAttribute("RTS_ExpansionArt",true);return m
end
function A.building(m,kind,cf)
 if kind=="NavalResearch"then return require(script.Parent.RTSNavalArchitecture76).research(m,cf)end
 local f=Instance.new("Model");f.Name="ExpansionArchitecture";f.Parent=m
 local function p(n,s,off,col,mat,shape)return part(f,n,s,cf*off,col,mat,shape)end
 local team=TC.pick(m:GetAttribute("RTS_TeamId"),Color3.fromRGB(63,108,172),Color3.fromRGB(169,65,55))
 if kind=="SeaMine"then
  -- Contact mine: just the black iron sphere with its trigger horns, riding half out of the water
  -- (no base plate, band, mooring chain or marker; the server hides the foundation).
  local mineIron,brass=Color3.fromRGB(42,44,50),Color3.fromRGB(196,154,72)
  p("MooredCharge",V(1.6,1.6,1.6),C(0,.2,0),mineIron,Enum.Material.Metal,"Ball")
  for i=0,3 do
   local a=i*math.pi/2+math.pi/4
   p("MineTriggerHorn",V(.16,.42,.16),C(math.cos(a)*.52,.78,math.sin(a)*.52)*R(math.sin(a)*.5,0,-math.cos(a)*.5),brass,Enum.Material.Metal)
  end
  p("MineTriggerHorn",V(.16,.42,.16),C(0,1.12,0),brass,Enum.Material.Metal)
 elseif kind=="ChainBuoy"then
  -- Orange float riding half out of the water, white band, iron ring for the chain, team-colour cap.
  local orange,white,ring=Color3.fromRGB(240,120,30),Color3.fromRGB(240,236,226),Color3.fromRGB(46,46,52)
  p("BuoyFloat",V(2.6,2.6,2.6),C(0,.5,0),orange,Enum.Material.SmoothPlastic,"Ball")
  p("BuoyBand",V(2.4,.5,2.4),C(0,.6,0),white,Enum.Material.SmoothPlastic)
  p("BuoyMast",V(.3,1.3,.3),C(0,2.2,0),ring,Enum.Material.Metal)
  p("BuoyCap",V(.8,.8,.8),C(0,3,0),team,Enum.Material.SmoothPlastic,"Ball")
  p("ChainRing",V(.9,.9,.2),C(0,.8,0),ring,Enum.Material.Metal)
 elseif kind=="SnareTrap"or kind=="CaltropTrap"then
  for i=-1,1 do
   if kind=="SnareTrap"then p("RopeLoop",V(2,.08,.09),C(0,.3,i),linen,Enum.Material.Fabric)
   else for j=-1,1 do p("IronSpike",V(.12,.5,.12),C(i,.4,j)*R(.4,0,.5),iron,Enum.Material.Metal)end end
  end
 elseif kind=="OceanDock"then
  require(script.Parent.RTSNavyArt).dock(f,cf,team)
 elseif kind=="Dock"then
  for _,x in {-4,4}do p("MooringPost",V(.6,3,.6),C(x,1.5,2.8),dark);p("BollardCap",V(.9,.25,.9),C(x,3.1,2.8),iron,Enum.Material.Metal)end
  for _,z in {-2,0,2}do p("PlankedWalk",V(9,.22,1.8),C(0,.85,z),wood)end
  p("NetHouse",V(3.2,3.5,3),C(-2,2.5,-1.6),wood)
  p("LeanRoof",V(4,.25,3.8),C(-2,4.5,-1.6)*R(0,0,.16),dark)
  p("SparRack",V(3.5,.25,.3),C(2,2.5,-2.5),wood)
 elseif kind=="Aviary"then
  for _,x in {-4.8,4.8}do for _,z in {-4.8,4.8}do p("StonePier",V(1,7,1),C(x,3.5,z),stone,Enum.Material.Limestone)end end
  p("NestingLoft",V(10,.6,10),C(0,6,0),wood)
  for _,z in {-4.7,4.7}do for x=-4,4,1.5 do p("AviaryLattice",V(.14,2.4,.14),C(x,7.4,z),wood)end end
  for _,side in {-1,1}do p("SlateRoof",V(6,.4,11),C(side*2.7,9.4,0)*R(0,0,side*-.38),iron,Enum.Material.Slate)end
  p("Nest",V(3,.5,3),C(0,6.6,0),Color3.fromRGB(170,145,84),Enum.Material.Wood)
 elseif kind=="SkywardTower"then
  p("StoneShaft",V(4.8,8,4.8),C(0,4,0),stone,Enum.Material.Limestone)
  p("CrownDeck",V(7,.8,7),C(0,8.2,0),wood)
  p("BallistaPivot",V(.9,2.2,.9),C(0,9.5,0),iron,Enum.Material.Metal)
  p("SkywardStock",V(.6,.6,4.8),C(0,10.7,0)*R(-.65,0,0),wood)
  p("SkywardBow",V(5,.4,.6),C(0,11.5,-1.3),iron,Enum.Material.Metal)
  for _,x in {-2.8,2.8}do p("TowerBanner",V(.12,2,1.3),C(x,7,0),team,Enum.Material.Fabric)end
 elseif kind=="Bank"then
  p("CountingHall",V(10,5.3,8),C(0,2.9,0),stone,Enum.Material.Limestone)
  for _,x in {-4.5,4.5}do p("CarvedPier",V(.8,7,.8),C(x,3.5,-4.2),stone,Enum.Material.Limestone)end
  for _,side in {-1,1}do p("SlateRoof",V(6,.4,9),C(side*2.7,7,0)*R(0,0,side*-.35),iron,Enum.Material.Slate)end
  p("OakDoor",V(2.4,3.5,.3),C(0,2,-4.1),dark)
  p("CoinSeal",V(1.5,1.5,.2),C(0,5.2,-4.2),Color3.fromRGB(193,158,85),Enum.Material.Metal,"Ball")
  for _,x in {-3,3}do p("Shutter",V(1.1,1.5,.2),C(x,3,-4.1),wood)end
 end
end
function A.animate(record,time,speed,quality,camera)
 if record.Model:GetAttribute("RTS_ExpansionArt")~=true then return end
 local distance=camera and(camera.CFrame.Position-record.Model.PrimaryPart.Position).Magnitude or 0
 local rate=quality=="Low"and 8 or distance>160 and 10 or 24
 if time-(record.ExpansionArtAt or -math.huge)<1/rate then return end;record.ExpansionArtAt=time
 local cf=record.Model.PrimaryPart.CFrame;local kind=record.Model:GetAttribute("RTS_UnitType")
 if record.Model:GetAttribute("RTS_LavaSailing63")and not record.Model:GetAttribute("RTS_NavalClass73")and not record.Model:FindFirstChild("ObsidianSheathing63")then
  local armor=Instance.new("Model");armor.Name="ObsidianSheathing63";armor.Parent=record.Model
  local root=record.Model.PrimaryPart
  for _,side in {-1,1}do for i=-2,2 do
   local plate=part(armor,"ObsidianHullPlate",V(.15,.75,1.05),cf*C(side*2.1,.1,i*1.1),Color3.fromRGB(53,59,66),Enum.Material.Metal)
   plate:SetAttribute("RTS_ExpansionRest",root.CFrame:ToObjectSpace(plate.CFrame));record.Parts[#record.Parts+1]=plate
  end end
 end
 local moving=math.clamp(speed/4,0,1)
 local phase=record.ExpansionPhase81
 if not phase then local seed=0;for i=1,#tostring(record.Model:GetAttribute("RTS_NetworkId")or kind)do seed+=string.byte(tostring(record.Model:GetAttribute("RTS_NetworkId")or kind),i)end;phase=seed*.17;record.ExpansionPhase81=phase end
 local wave=math.sin(time*1.65+phase)*(.025+.025*moving)
 local forward=cf.LookVector
 if record.ExpansionForward81 then local yaw=math.atan2(record.ExpansionForward81:Cross(forward).Y,math.clamp(record.ExpansionForward81:Dot(forward),-1,1));record.ExpansionBank81=(record.ExpansionBank81 or 0)*.7+math.clamp(yaw*3,-.18,.18)*.3 end
 record.ExpansionForward81=forward
 local flying=record.Model:GetAttribute("RTS_MovementLayer")=="Air"or kind=="Gryphon"or kind=="Wyvern"
 for _,p in record.Parts do
  local rest=p:GetAttribute("RTS_ExpansionRest")
  if rest and p.Parent then
   local offset=C(0,flying and math.sin(time*3.4+phase)*.09 or wave,0)*R(flying and -.025*moving or math.sin(time*1.3+phase)*.01,0,(record.ExpansionBank81 or 0)*(flying and 1 or .20)+wave*.25)*rest
   if p.Name=="RightWing"or p.Name=="LeftWing"or p.Name:find("WingTip",1,true)then
    local side=rest.X>=0 and 1 or -1;local tip=p.Name:find("WingTip",1,true)~=nil;local beat=math.sin(time*(kind=="Wyvern"and 4.1 or 4.8)+phase-(tip and .26 or 0));offset=C(side*.6,.35,0)*R(-.025*moving,0,side*(beat*(tip and .46 or .38)-.08*moving)+(record.ExpansionBank81 or 0))*C(-side*.6,-.35,0)*rest
   elseif p.Name=="StarboardOar"or p.Name=="PortOar"then offset=rest*R(0,math.sin(time*4+phase)*.3*moving,0)
   elseif p.Name=="TeamSail"then offset=offset*R(0,math.sin(time*1.8+phase)*.035,0)
   elseif flying and p.Name=="Tail"then offset=offset*R(math.sin(time*3.4+phase-.6)*.035,math.sin(time*1.9+phase)*.05,0)end
   local impact=record.Model:GetAttribute("RTS_ActionImpactAt")or 0
   local release=math.max(0,1-math.abs(workspace:GetServerTimeNow()-impact)/.25)
   if p.Name=="PitchArm"then offset=offset*R(release*-.65,0,0)
   elseif p.Name=="VolleyStock"then offset=offset*C(0,0,release*.35)
   elseif p.Name=="CannonBarrel"then offset=offset*C(0,0,release*.28)*R(release*.07,0,0)end
   p.CFrame=cf*offset
  end
 end
end
return A
