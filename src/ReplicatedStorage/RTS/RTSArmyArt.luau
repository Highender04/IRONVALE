local Art={}
local V=Vector3.new;local C=CFrame.new;local A=CFrame.Angles
local gold=Color3.fromRGB(198,161,82);local wood=Color3.fromRGB(106,78,50);local iron=Color3.fromRGB(86,97,103)
local function part(model,name,size,cf,color,material,anchor)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.Metal
 p.Anchored=anchor~=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=model;return p
end
local function fixed(base,name,size,offset,color,material)
 local p=part(base.Parent,name,size,base.CFrame*offset,color,material,base.Anchored)
 local w=Instance.new("WeldConstraint");w.Part0=base;w.Part1=p;w.Parent=p;return p
end
function Art.warhorn(model,cf)
 for _,x in {-4,4}do for _,z in {-4,4}do
  part(model,"SignalPost",V(.55,7,.55),cf*C(x,4,z),wood,Enum.Material.Wood)
 end end
 part(model,"SignalPlatform",V(10,.55,10),cf*C(0,7,0),wood,Enum.Material.WoodPlanks)
 for _,x in {-4.6,4.6}do part(model,"SignalRail",V(.35,1.7,9),cf*C(x,8,0),wood,Enum.Material.Wood)end
 for i=1,7 do part(model,"Stair",V(3,.4,1.1),cf*C(0,.5+i*.85,5.1-i*.75),wood,Enum.Material.WoodPlanks)end
 local horn=part(model,"GreatHorn",V(1.4,1.4,4),cf*C(0,8.5,-.5)*A(-.15,0,0),gold,Enum.Material.Metal)
 local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Scale=V(.8,.8,1);mesh.Parent=horn
 local bell=part(model,"HornBell",V(2.4,2.4,.5),cf*C(0,8.8,-2.5)*A(math.pi/2,0,0),gold,Enum.Material.Metal)
 local bm=Instance.new("SpecialMesh");bm.MeshType=Enum.MeshType.Cylinder;bm.Parent=bell
 for _,x in {-3,3}do part(model,"Banner",V(1.4,2,.12),cf*C(x,5.5,-4.2),Color3.fromRGB(111,43,42),Enum.Material.Fabric)end
end
function Art.unit(model,kind)
 if kind=="Commander"then
  local torso=model:FindFirstChild("Torso",true)
  if torso then fixed(torso,"OfficerSash",V(.22,1.4,.07),C(0,0,-.48)*A(0,0,-.48),gold,Enum.Material.Fabric)end
 elseif kind=="Hornbearer"then
  local hand=model:FindFirstChild("RHand",true)
  if hand then
   fixed(hand,"FieldHorn",V(.32,.32,1.1),C(0,-.12,-.4)*A(.35,0,0),gold,Enum.Material.Metal)
   fixed(hand,"FieldHornBell",V(.62,.62,.18),C(0,-.30,-.88),gold,Enum.Material.Metal)
  end
 elseif kind=="Bola"then
  local hand=model:FindFirstChild("RHand",true)
  if hand then
   for _,x in {-.26,.26}do
    local weight=fixed(hand,"BolaWeight",V(.28,.28,.28),C(x,-.9,0),iron,Enum.Material.Metal);weight.Shape=Enum.PartType.Ball
    fixed(hand,"BolaCord",V(.035,.85,.035),C(x*.5,-.45,0)*A(0,0,x*.45),Color3.fromRGB(211,195,152),Enum.Material.Fabric)
   end
  end
 elseif kind=="Ballista"then
  for _,p in model:GetDescendants()do
   if p.Name=="ThrowArm"or p.Name=="ThrowAxle"or p.Name=="SiegeFrame"or p.Name=="SpoonBowl"or p.Name=="LoadedStone"or p.Name=="TorsionBundle"then p:Destroy()end
  end
  for _,joint in model:GetDescendants()do if joint:IsA("Motor6D")and(not joint.Part0 or not joint.Part0.Parent or not joint.Part1 or not joint.Part1.Parent)then joint:Destroy()end end
  local base=model:FindFirstChild("SiegeChassis",true)
  if base then
   local stock=part(model,"BallistaStock",V(.45,.55,5.7),base.CFrame*C(0,1.4,-.7),wood,Enum.Material.Wood,base.Anchored)
   local joint=Instance.new("Motor6D");joint.Name="BallistaRecoil";joint.Part0=base;joint.Part1=stock;joint.C0=base.CFrame:ToObjectSpace(stock.CFrame);joint.Parent=base
   for _,x in {-1,1}do
    fixed(stock,"BallistaBow",V(2.9,.22,.35),C(x*1.4,0,-1.7)*A(0,x*.15,0),wood,Enum.Material.Wood)
    local torsion=fixed(stock,"TorsionRope",V(.55,.55,.55),C(x*1.7,0,-1.4),Color3.fromRGB(202,189,150),Enum.Material.Fabric);torsion.Shape=Enum.PartType.Cylinder
    fixed(stock,"BowString",V(1.9,.04,.04),C(x*.9,0,-.65)*A(0,x*.55,0),Color3.fromRGB(202,189,150),Enum.Material.Fabric)
   end
   fixed(stock,"LoadedBolt",V(.12,.12,4),C(0,.4,-.3),wood,Enum.Material.Wood)
   fixed(stock,"BoltHead",V(.32,.22,.65),C(0,.4,-2.5),iron,Enum.Material.Metal)
  end
 end
end
function Art.keepLevel(model,level)
 if level<2 or model:FindFirstChild("FortifiedMusterArt")then return end
 local root=Instance.new("Folder");root.Name="FortifiedMusterArt";root.Parent=model
 local cf,size=model:GetBoundingBox();local top=cf.Position.Y+size.Y/2
 local center=model:GetPivot().Position
 for _,x in {-6,6}do for _,z in {-5,5}do
  part(root,"UpperMerlon",V(2,2,2),C(center.X+x,top+.9,center.Z+z),Color3.fromRGB(171,178,174),Enum.Material.Limestone)
 end end
 part(root,"MusterStandardPole",V(.22,6,.22),C(center.X,top+3,center.Z),wood,Enum.Material.Wood)
 part(root,"MusterStandard",V(2.5,3,.12),C(center.X+1.2,top+4,center.Z),gold,Enum.Material.Fabric)
end
return Art