local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Timber hulls and restrained iron fittings use the established Ironvale materials.
local A={};local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local timber=Color3.fromRGB(136,105,68);local oak=Color3.fromRGB(70,55,41);local iron=Color3.fromRGB(77,87,91);local linen=Color3.fromRGB(217,207,171)
local function part(m,n,size,cf,col,material,shape)
 local p=Instance.new(shape=="Wedge"and"WedgePart"or"Part");p.Name=n;p.Size=size;p.CFrame=cf;p.Color=col or timber;p.Material=material or Enum.Material.WoodPlanks
 if shape=="Ball"then p.Shape=Enum.PartType.Ball end
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 require(script.Parent.RTSMaterials).apply(p,"Building");p:SetAttribute("RTS_ExpansionRest",cf);p.Parent=m;return p
end
function A.unit(kind,team,d)
 if kind=="SiegeFerry"then return require(script.Parent.RTSSiegeFerryArt).unit(team,d)end
 local m=Instance.new("Model");m.Name=kind
 local b,l=d.NavalBeam,d.NavalLength;local ocean=d.NavalClass=="Ocean"
 local teamColor=TC.pick(team,Color3.fromRGB(63,108,172),Color3.fromRGB(169,65,55))
 local function p(n,s,cf,col,mat,shape)return part(m,n,s,cf,col,mat,shape)end
 local root=p("HumanoidRootPart",V(b,.7,l),C(),oak);root.Transparency=1;m.PrimaryPart=root
 local hum=Instance.new("Humanoid");hum.RequiresNeck=false;hum.BreakJointsOnDeath=false;hum.Parent=m
 local hullDepth=ocean and 1.4 or .8
 p("Keel",V(b*.7,hullDepth,l*.74),C(0,-hullDepth*.4,0),oak)
 p("PlankedDeck",V(b*.86,.18,l*.8),C(0,.12,0),timber)
 p("RakedBow",V(b*.86,hullDepth,l*.2),C(0,-.2,-l*.39)*R(0,math.pi,0),timber,nil,"Wedge")
 p("SternTransom",V(b*.83,hullDepth*.8,l*.14),C(0,-.1,l*.42),oak)
 for _,side in {-1,1}do
  p("HullStrakes",V(.16,hullDepth,l*.78),C(side*(b/2-.08),-.18,0),timber)
  p("Gunwale",V(.18,.16,l*.84),C(side*(b/2-.09),.48,0),oak)
  for z=-l*.3,l*.3,math.max(.65,l/9)do p("IronHullBand",V(.06,hullDepth*.8,.08),C(side*(b/2-.025),-.16,z),iron,Enum.Material.Metal)end
 end
 local mastHeight=ocean and d.NavalClearance-.65 or kind=="ArrowGalley"and 2.5 or 1.7
 local mastZ=l*.16
 p("Mast",V(ocean and .22 or .1,mastHeight,.13),C(0,mastHeight/2+.25,mastZ),oak)
 p("Pennant",V(math.min(b*.45,1.8),.5,.04),C(math.min(b*.2,.75),mastHeight-.05,mastZ),teamColor,Enum.Material.Fabric)
 if ocean or kind=="ArrowGalley"then
  local sailWidth=b*.64;local sailHeight=mastHeight*.62
  p("Yard",V(sailWidth+.12,.1,.1),C(0,mastHeight*.85,mastZ),oak)
  p("TeamSail",V(sailWidth,sailHeight,.06),C(0,mastHeight*.53,mastZ),teamColor,Enum.Material.Fabric)
 end
 if kind=="FishingBoat"then
  p("NetRoll",V(.6,.45,1.1),C(.42,.4,.6),Color3.fromRGB(142,151,120),Enum.Material.Fabric)
  p("FishBasket",V(.65,.45,.65),C(-.45,.42,.5),timber)
 elseif kind=="Ferry"then
  for _,z in {-l*.23,0,l*.23}do p("PassengerBench",V(b*.72,.16,.4),C(0,.46,z),oak)end
  p("FoldedGangplank",V(b*.5,.12,l*.22),C(0,.4,-l*.32),timber)
 elseif kind=="RiverScout"then
  p("LookoutSeat",V(.75,.18,.5),C(0,.45,.45),oak)
  p("BowCrossbow",V(b*.6,.12,.18),C(0,.66,-l*.24),iron,Enum.Material.Metal)
  p("BowStock",V(.12,.14,.8),C(0,.69,-l*.25),oak)
 else
  local guns=kind=="Battleship"and 4 or kind=="Cruiser"and 3 or kind=="Destroyer"and 2 or 1
  for i=1,guns do
   local z=guns==1 and-l*.23 or(-l*.29+(i-1)*l*.52/(guns-1))
   p("GunPlatform",V(b*.56,.22,l*.12),C(0,.55,z),oak)
   if kind=="ArrowGalley"then
    p("VolleyArms",V(b*.66,.16,.16),C(0,.85,z-.25),iron,Enum.Material.Metal)
    p("VolleyStock",V(.18,.22,l*.23),C(0,.83,z),oak)
   else
    p("CannonMount",V(b*.35,.45,l*.085),C(0,.82,z),iron,Enum.Material.Metal)
    p("CannonBarrel",V(b*.15,b*.15,l*.17),C(0,1.0,z-l*.04),iron,Enum.Material.Metal)
   end
  end
 end
 if ocean then
  p("Quarterdeck",V(b*.72,.55,l*.2),C(0,.62,l*.29),oak)
  p("CaptainCabin",V(b*.43,1.4,l*.14),C(0,1.47,l*.29),timber)
  p("CabinRoof",V(b*.5,.18,l*.18),C(0,2.24,l*.29),iron,Enum.Material.Slate)
  for _,side in {-1,1}do
   p("HullStripe",V(.055,.22,l*.72),C(side*(b/2-.015),.16,0),teamColor,Enum.Material.Fabric)
   for z=-l*.3,l*.2,l*.12 do p("Gunport",V(.06,.36,.5),C(side*(b/2+.01),-.04,z),oak)end
  end
 end
 local muzzle=Instance.new("Attachment");muzzle.Name="RTS_ProjectileMuzzle";muzzle.Position=V(0,ocean and 1 or .85,-l*.42);muzzle.Parent=root
 m:SetAttribute("RTS_ExpansionArt",true);m:SetAttribute("RTS_NavalClass73",d.NavalClass);m:SetAttribute("RTS_NavalBeam73",b);m:SetAttribute("RTS_NavalLength73",l)
 return m
end
function A.dock(m,cf,team)
 local function p(n,s,off,col,mat,shape)return part(m,n,s,cf*off,col,mat,shape)end
 for _,x in {-6.8,6.8}do for _,z in {-4.5,4.5}do
  p("StoneQuayPier",V(1.3,2.4,1.3),C(x,1.2,z),Color3.fromRGB(149,155,151),Enum.Material.Limestone)
  p("IronBollard",V(.55,.65,.55),C(x,2.65,z),iron,Enum.Material.Metal)
 end end
 p("HarbourDeck",V(15,.35,11),C(0,.9,0),timber)
 p("HarbourWarehouse",V(5.5,3.7,4),C(-3.8,2.9,-2.3),timber)
 for _,side in {-1,1}do p("SlateWarehouseRoof",V(3.5,.3,5),C(-3.8+side*1.45,5.13,-2.3)*R(0,0,side*-.3),iron,Enum.Material.Slate)end
 p("CraneMast",V(.65,5.8,.65),C(4,3.5,-2),oak)
 p("CraneBoom",V(5.5,.45,.45),C(3.1,5.9,-2)*R(0,0,-.12),oak)
 p("HoistRope",V(.08,3.5,.08),C(.55,4.0,-2),linen,Enum.Material.Fabric)
 p("HarbourBanner",V(1.8,1.4,.08),C(4.95,4.7,-2),team,Enum.Material.Fabric)
 for _,z in {0,2,4}do p("CargoCrate",V(1.3,1.3,1.3),C(-4,1.75,z),timber)end
end
return A
