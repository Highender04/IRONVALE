-- A broad, low, stud-built landing barge with two marked cargo bays.
-- Reuses the existing vessel joint so the established fleet motion animates it.
local A={}
function A.unit(team,d)
 local V,CF=Vector3.new,CFrame.new
 local model=Instance.new("Model");model.Name="SiegeFerry"
 local function part(name,size,cf,color,parent)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.SmoothPlastic
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=true;p.Parent=parent or model
  return p
 end
 local wood=Color3.fromRGB(122,76,39);local dark=Color3.fromRGB(65,43,29);local steel=Color3.fromRGB(78,91,98)
 local cloth=team==2 and Color3.fromRGB(158,62,50)or Color3.fromRGB(60,94,138)
 local root=part("HumanoidRootPart",V(d.NavalBeam,.7,d.NavalLength),CF(),dark);root.Transparency=1;model.PrimaryPart=root
 local hum=Instance.new("Humanoid");hum.RequiresNeck=false;hum.BreakJointsOnDeath=false;hum.Parent=model
 local body=part("LandingBargeHull",V(d.NavalBeam,.8,d.NavalLength*.86),CF(0,-.1,0),dark)
 local joint=Instance.new("Motor6D");joint.Name="Artist93_Vessel";joint.Part0=root;joint.Part1=body;joint.C0=CF(0,-.1,0);joint.Parent=body
 local function deck(name,size,cf,color)
  local p=part(name,size,cf,color)
  local w=Instance.new("WeldConstraint");w.Part0=body;w.Part1=p;w.Parent=p
  return p
 end
 for i=0,11 do deck("DeckPlank",V(d.NavalBeam-.3,.18,.6),CF(0,.38,-3.6+i*.65),wood)end
 for _,side in {-1,1}do
  deck("LowGunwale",V(.23,.65,d.NavalLength*.9),CF(side*(d.NavalBeam/2-.12),.47,0),dark)
  for z=-3.5,3.5,1.4 do
   deck("HullRib",V(.12,.8,.2),CF(side*(d.NavalBeam/2+.02),-.05,z),steel)
   local stud=deck("TimberStud",V(.28,.12,.28),CF(side*(d.NavalBeam/2-.12),.86,z),wood)
   stud.Shape=Enum.PartType.Cylinder;stud.CFrame=stud.CFrame*CFrame.Angles(0,0,math.pi/2)
  end
 end
 for _,z in {-2,1.5}do
  deck("SiegeCargoBay",V(d.NavalBeam-.9,.06,2.1),CF(0,.50,z),steel)
  for _,side in {-1,1}do deck("CargoTieDown",V(.18,.2,2.1),CF(side*1.3,.63,z),cloth)end
 end
 deck("BroadLandingRamp",V(d.NavalBeam-.5,.25,1.1),CF(0,.25,-d.NavalLength*.46)*CFrame.Angles(.12,0,0),wood)
 deck("RearWinch",V(1,.6,.6),CF(0,.85,d.NavalLength*.35),steel)
 deck("SignalPost",V(.16,1.8,.16),CF(d.NavalBeam*.3,1.4,d.NavalLength*.29),dark)
 deck("TeamSignal",V(.7,.6,.06),CF(d.NavalBeam*.3+.3,1.95,d.NavalLength*.29),cloth)
 model:SetAttribute("RTS_ExpansionArt",true);model:SetAttribute("RTS_NavalClass73","Ocean")
 model:SetAttribute("RTS_ArtistRoster93",true)
 model:SetAttribute("RTS_NavalBeam73",d.NavalBeam);model:SetAttribute("RTS_NavalLength73",d.NavalLength)
 return model
end
return A
