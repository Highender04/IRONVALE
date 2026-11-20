local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Restrained client-only detailing. Never changes collision, targeting, costs or authored maps.
local P={}
local V,C=Vector3.new,CFrame.new
local leather=Color3.fromRGB(92,67,47);local metal=Color3.fromRGB(137,147,148);local trim=Color3.fromRGB(190,162,104)
local function piece(folder,name,size,cf,color,material,anchor)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Massless=true;p.Anchored=not anchor or anchor.Anchored;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=folder
 if anchor then local w=Instance.new("WeldConstraint");w.Part0=anchor;w.Part1=p;w.Parent=p end
 return p
end
function P.unit(m,kind)
 if m:GetAttribute("RTS_ArtistRoster93")then return end
 if m:FindFirstChild("FieldDetail81")then return end
 local torso=m:FindFirstChild("Torso",true);if not torso then return end
 local f=Instance.new("Folder");f.Name="FieldDetail81";f.Parent=m
 local size=torso.Size;local front=-size.Z/2-.025
 if kind=="Wizard"or kind=="Surgeon"or kind=="Commander"or kind=="King"or kind=="Hornbearer"or kind=="BeastTamer"then
  piece(f,"CloakClasp",V(.19,.16,.06),torso.CFrame*C(0,size.Y*.32,front),trim,Enum.Material.Metal,torso)
  for _,side in {-1,1}do piece(f,"ClothCollar",V(size.X*.34,.13,.07),torso.CFrame*C(side*size.X*.25,size.Y*.36,front),Color3.fromRGB(193,184,155),Enum.Material.Fabric,torso)end
 elseif kind=="Builder"or kind=="Repairman"then
  piece(f,"ApronPatch",V(.36,.29,.045),torso.CFrame*C(size.X*.18,-size.Y*.20,front),Color3.fromRGB(128,101,69),Enum.Material.Leather,torso)
  piece(f,"ToolLoop",V(.10,.32,.16),torso.CFrame*C(-size.X*.43,-size.Y*.31,0),leather,Enum.Material.Leather,torso)
 elseif kind=="Swordsman"or kind=="Shieldman"or kind=="Halberdier"or kind=="Knight"then
  piece(f,"SurcoatHem",V(size.X*.85,.13,.055),torso.CFrame*C(0,-size.Y*.37,front),leather,Enum.Material.Leather,torso)
  for _,side in {-1,1}do piece(f,"HarnessStud",V(.07,.07,.055),torso.CFrame*C(side*size.X*.33,size.Y*.25,front),metal,Enum.Material.Metal,torso)end
 elseif kind=="Bowman"or kind=="Longbowman"or kind=="Crossbowman"or kind=="MountedArcher"or kind=="Bola"then
  piece(f,"ArchersBuckle",V(.18,.16,.07),torso.CFrame*C(size.X*.25,-size.Y*.25,front),metal,Enum.Material.Metal,torso)
 end
end
function P.building(m,kind,level)
 if m:FindFirstChild("ArtistArchitecture92")or m:FindFirstChild("ArtistArchitecture95")or m:FindFirstChild("ArtistWarhorn99")then local old=m:FindFirstChild("FieldArchitecture81");if old then old:Destroy()end;return end
 if not m.PrimaryPart then return end
 local old=m:FindFirstChild("FieldArchitecture81");if old and old:GetAttribute("Level")==level then return end
 if old then old:Destroy()end
 if kind=="Farm"or kind=="LinkedWall"or kind=="Gatehouse"or kind=="SnareTrap"or kind=="CaltropTrap"then return end
 local body,score
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.1 and p.Size.Y>=3 and p.Size.X>=3 and p.Size.Z>=3 and p.Material~=Enum.Material.Glass then
  local weight=p.Size.X*p.Size.Z*p.Size.Y
  if not score or weight>score then body,score=p,weight end
 end end
 if not body then return end
 local f=Instance.new("Folder");f.Name="FieldArchitecture81";f:SetAttribute("Level",level);f.Parent=m
 local cf,s=body.CFrame,body.Size;local width=math.min(s.X*.72,7)
 local stone=Color3.fromRGB(157,162,152);local wood=Color3.fromRGB(106,80,54)
 local material=body.Material==Enum.Material.Wood or body.Material==Enum.Material.WoodPlanks
 local wall=cf*C(0,math.min(s.Y*.12,.9),-s.Z/2-.085);local cloth=Color3.fromRGB(185,181,158)
 local function detail(name,size,offset,color,mat)return piece(f,name,size,wall*offset,color,mat)end
 if kind=="Hospital"then
  detail("LinenMedicalBoard",V(1.8,1.7,.07),C(),cloth,Enum.Material.Fabric)
  detail("MedicalCrossVertical",V(.24,1.15,.09),C(0,0,-.06),Color3.fromRGB(140,65,53),Enum.Material.Wood)
  detail("MedicalCrossArms",V(1.0,.24,.09),C(0,0,-.07),Color3.fromRGB(140,65,53),Enum.Material.Wood)
 elseif kind=="Stable"or kind=="StableYard"then
  for _,side in {-1,1}do detail("FarriersShoe",V(.15,.8,.11),C(side*.37,0,0)*CFrame.Angles(0,0,-side*.15),metal,Enum.Material.Metal)end
  detail("FarriersShoeHeel",V(.63,.15,.11),C(0,-.4,0),metal,Enum.Material.Metal)
 elseif kind=="ArcheryRange"then
  for i,d in {1.55,1.0,.42}do local p=detail("ArchersTarget"..i,V(.045,d,d),C(0,0,-i*.035)*CFrame.Angles(0,math.pi/2,0),i==2 and Color3.fromRGB(143,75,57)or cloth,Enum.Material.Wood);p.Shape=Enum.PartType.Cylinder end
 elseif kind=="Blacksmith"or kind=="Armory"then
  for _,side in {-1,1}do detail("SmithsTools",V(.13,1.45,.12),C(side*.15,0,0)*CFrame.Angles(0,0,side*.5),metal,Enum.Material.Metal)end
  detail("SmithsSign",V(1.7,.15,.13),C(0,-.8,0),leather,Enum.Material.Wood)
 elseif kind=="SiegeWorkshop"or kind=="TrebuchetWorkshop"then
  local wheel=detail("EngineeringWheel",V(.10,1.3,1.3),C()*CFrame.Angles(0,math.pi/2,0),leather,Enum.Material.Wood);wheel.Shape=Enum.PartType.Cylinder
  for _,angle in {0,math.pi/2}do detail("WheelSpoke",V(.13,1.15,.13),C(0,0,-.09)*CFrame.Angles(0,0,angle),metal,Enum.Material.Metal)end
 elseif kind=="Barracks"or kind=="Castle"or kind=="Keep"then
  local team=TC.pick(m:GetAttribute("RTS_TeamId"),Color3.fromRGB(61,100,147),Color3.fromRGB(146,65,55))
  detail("CompanyPennant",V(.75,1.25,.045),C(),team,Enum.Material.Fabric)
  detail("PennantRail",V(1.0,.10,.10),C(0,.67,0),wood,Enum.Material.Wood)
 elseif kind=="Market"or kind=="Bank"then
  detail("MerchantsLedger",V(1.25,.95,.10),C(),leather,Enum.Material.Wood)
  detail("LedgerClasp",V(.16,.68,.13),C(0,0,-.05),trim,Enum.Material.Metal)
 elseif kind=="SpellFactory"or kind=="WizardTower"then
  for i=0,3 do detail("AlchemicalSeal",V(.10,.75,.08),C()*CFrame.Angles(0,0,i*math.pi/4),trim,Enum.Material.Metal)end
 elseif kind=="Dock"or kind=="OceanDock"then
  detail("ChandlersPlaque",V(1.4,1.0,.08),C(),leather,Enum.Material.Wood)
  detail("ChandlersStock",V(.10,.7,.11),C(0,0,-.05),cloth,Enum.Material.Fabric)
 end
 -- Applied flush to real walls, never free-floating over a courtyard or blocking a door.
 piece(f,"WallStringCourse",V(width,.16,.08),cf*C(0,s.Y*.32,-s.Z/2-.025),material and wood or stone,material and Enum.Material.Wood or Enum.Material.Limestone)
 if level>=2 then
  for _,side in {-1,1}do
   piece(f,"UpperCornerQuoin",V(.26,s.Y*.40,.11),cf*C(side*(s.X/2-.17),s.Y*.18,-s.Z/2-.025),stone,Enum.Material.Limestone)
   piece(f,"IronCornerTie",V(.35,.17,.12),cf*C(side*(s.X/2-.22),s.Y*.27,-s.Z/2-.03),metal,Enum.Material.Metal)
  end
 end
 if level>=3 then
  piece(f,"CarvedCornice",V(width+.15,.28,.16),cf*C(0,s.Y*.40,-s.Z/2-.035),stone,Enum.Material.Limestone)
  piece(f,"GuildShield",V(.50,.64,.11),cf*C(0,s.Y*.30,-s.Z/2-.13),trim,Enum.Material.Metal)
 end
end
return P