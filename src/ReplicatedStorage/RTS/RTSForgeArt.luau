-- Open-front forge, with upgraded masonry and a working-yard silhouette.
local A={};local V=Vector3.new;local C=CFrame.new
local Materials=require(script.Parent.RTSMaterials)
local stone=Color3.fromRGB(135,130,116);local brick=Color3.fromRGB(108,75,58)
local wood=Color3.fromRGB(116,88,59);local iron=Color3.fromRGB(56,64,67)
local function piece(m,n,s,cf,color,mat,solid)
 local p=Instance.new("Part");p.Name=n;p.Size=s;p.CFrame=cf;p.Color=color;p.Material=mat or Enum.Material.Limestone
 p.Anchored=true;p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=solid==true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 Materials.apply(p,"Building");p.Parent=m;return p
end
function A.build(m,cf)
 piece(m,"ForgeRearWall",V(12.8,5.8,.8),cf*C(0,3.8,5.2),stone,nil,true)
 piece(m,"ForgeSideWall",V(.8,5.8,6),cf*C(-6.1,3.8,2.5),stone,nil,true)
 piece(m,"WorkshopStore",V(4.2,5.8,6),cf*C(4.2,3.8,2.5),Color3.fromRGB(207,194,162),Enum.Material.Plaster,true)
 for _,x in {-5.9,0,5.9}do piece(m,"OakPost",V(.55,5.8,.55),cf*C(x,3.8,-4.8),wood,Enum.Material.WoodPlanks)end
 piece(m,"FrontLintel",V(12.5,.55,.6),cf*C(0,6.55,-4.8),wood,Enum.Material.WoodPlanks)
 for _,x in {-3.1,3.1}do
  piece(m,"SlateRoof",V(6.8,.45,11.5),cf*C(x,7.7,.2)*CFrame.Angles(0,0,x<0 and math.rad(20)or -math.rad(20)),Color3.fromRGB(105,120,128),Enum.Material.RoofShingles)
 end
 piece(m,"RidgeCap",V(.55,.45,11.8),cf*C(0,8.95,.2),iron,Enum.Material.Metal)
 piece(m,"ForgeHearth",V(3.9,1.8,3.2),cf*C(-3.5,1.9,2.8),brick,Enum.Material.Brick,true)
 for _,x in {-5,-2}do piece(m,"HearthJamb",V(.65,2.3,2.9),cf*C(x,3.7,2.9),brick,Enum.Material.Brick)end
 piece(m,"ForgeHood",V(3.8,.9,3.3),cf*C(-3.5,5.1,2.8),brick,Enum.Material.Brick)
 piece(m,"ForgeChimney",V(2.1,6.2,2),cf*C(-3.5,8.2,3.5),brick,Enum.Material.Brick)
 piece(m,"ChimneyCoping",V(2.7,.4,2.5),cf*C(-3.5,11.45,3.5),stone)
 local coal=piece(m,"BankedEmbers",V(2.2,.2,1.2),cf*C(-3.5,2.95,1.8),Color3.fromRGB(218,108,42),Enum.Material.Neon)
 local light=Instance.new("PointLight");light.Color=Color3.fromRGB(255,163,82);light.Brightness=.45;light.Range=7;light.Shadows=false;light.Parent=coal
 local smoke=Instance.new("Smoke");smoke.Name="ForgeSmoke";smoke.Size=.7;smoke.Opacity=.08;smoke.RiseVelocity=1.1;smoke.Color=Color3.fromRGB(110,111,103);smoke.Parent=m:FindFirstChild("ChimneyCoping")
 piece(m,"AnvilStump",V(1.5,1.7,1.5),cf*C(-1.9,1.8,-2.2),wood,Enum.Material.Wood)
 piece(m,"AnvilWaist",V(.65,.7,1),cf*C(-1.9,2.9,-2.2),iron,Enum.Material.Metal)
 piece(m,"AnvilFace",V(2.4,.4,1.3),cf*C(-1.9,3.45,-2.2),iron,Enum.Material.Metal)
 piece(m,"AnvilHorn",V(.85,.25,.55),cf*C(-3.2,3.45,-2.2),iron,Enum.Material.Metal)
 piece(m,"HammerHandle",V(.12,1.1,.12),cf*C(-.8,3.25,-2.5)*CFrame.Angles(0,0,.65),wood,Enum.Material.Wood)
 piece(m,"HammerHead",V(.55,.3,.3),cf*C(-1.1,3.7,-2.5),iron,Enum.Material.Metal)
 piece(m,"CoolingTrough",V(1.7,.9,2.4),cf*C(3.9,1.5,-3),wood,Enum.Material.WoodPlanks)
 piece(m,"TroughWater",V(1.35,.08,2),cf*C(3.9,2,-3),Color3.fromRGB(75,105,112),Enum.Material.Glass)
 piece(m,"ToolRack",V(3,.2,.3),cf*C(3.7,4.7,-.65),wood,Enum.Material.Wood)
 for i=1,4 do
  piece(m,"HangingTongs",V(.12,1.4,.12),cf*C(2+i*.65,3.9,-.8),iron,Enum.Material.Metal)
 end
 for i=1,3 do piece(m,"IronBillet",V(.45,.3,1.8),cf*C(5,1.5+(i-1)*.3,-.4),iron,Enum.Material.Metal)end
 piece(m,"StoreDoor",V(1.8,3.9,.2),cf*C(4.2,2.95,-.6),wood,Enum.Material.WoodPlanks)
 local sign=piece(m,"ForgeSign",V(2.2,1.5,.2),cf*C(4.3,5.2,-.9),iron,Enum.Material.Metal)
 piece(m,"SignAnvil",V(1.25,.25,.1),sign.CFrame*C(0,.2,-.14),Color3.fromRGB(202,177,117),Enum.Material.Metal)
 piece(m,"SignAnvilStem",V(.5,.5,.1),sign.CFrame*C(0,-.12,-.14),Color3.fromRGB(202,177,117),Enum.Material.Metal)
end
function A.level(m,level)
 local old=m:FindFirstChild("ForgeLevelArt");if old and old:GetAttribute("Level")==level then return end
 if old then old:Destroy()end;if level<2 then return end
 local f=Instance.new("Folder");f.Name="ForgeLevelArt";f:SetAttribute("Level",level);f.Parent=m
 local cf=m.PrimaryPart.CFrame*C(0,-.5,0)
 for _,x in {-6,6}do piece(f,"DressedStonePier",V(.85,6.4,.85),cf*C(x,4,-4.8),stone)end
 piece(f,"ForgedLintelStrap",V(12.5,.25,.2),cf*C(0,6.6,-5.15),iron,Enum.Material.Metal)
 for i=1,3 do piece(f,"FinishedShield",V(.7,1,.18),cf*C(2.5+i*.7,4.7,-.85),Color3.fromRGB(177,154,98),Enum.Material.Metal)end
 if level>=3 then
  piece(f,"VentilatedClerestory",V(2.2,1.5,4.5),cf*C(0,9.4,1),wood,Enum.Material.WoodPlanks)
  piece(f,"ClerestoryRoof",V(3,.4,5),cf*C(0,10.3,1),iron,Enum.Material.RoofShingles)
  for _,z in {-.5,.5,1.5,2.5}do piece(f,"VentSlat",V(2.5,.18,.22),cf*C(0,9.3,z),iron,Enum.Material.Metal)end
  piece(f,"MasonsCoping",V(13,.35,.9),cf*C(0,6.9,5.15),stone)
 end
end
return A
