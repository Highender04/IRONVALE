-- Compact normal Farms. Styles are cosmetic and share the same footprint and economy.
local A={}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local Materials=require(script.Parent.RTSMaterials)
local F=require(script.Parent.RTSFarmPlots68)
local wood=Color3.fromRGB(168,136,91)
local iron=Color3.fromRGB(69,74,69)
local function part(parent,name,size,cf,color,material,solid,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material
 p.Anchored=true;p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=solid==true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end
 Materials.apply(p,"Building");p.Parent=parent;return p
end
function A.build(model,cf,style,seed)
 style=F.style(style);seed=math.clamp(math.floor(tonumber(seed)or 1),1,10000)
 for _,o in model:GetChildren()do if o:IsA("BasePart")or o.Name=="FarmArt69"then o:Destroy()end end
 model:SetAttribute("RTS_FarmStyle69",style);model:SetAttribute("RTS_FarmArtSeed69",seed)
 local root=part(model,"Field",V(12,.7,12),cf*C(0,.35,0),Color3.fromRGB(105,76,49),Enum.Material.Ground,true)
 model.PrimaryPart=root
 local art=Instance.new("Folder");art.Name="FarmArt69";art.Parent=model
 local rng=Random.new(seed*7919)
 local function p(name,size,pos,color,mat,rot,shape)return part(art,name,size,cf*C(pos)*(rot or CFrame.identity),color,mat or Enum.Material.Wood,false,shape)end
 for _,x in {-5.5,5.5}do
  for _,z in {-5,0,5}do
   p("FencePost",V(.32,1.45,.32),V(x,1.25,z),wood)
   p("PostCap",V(.42,.12,.42),V(x,2,z),wood:Lerp(Color3.new(0,0,0),.2))
  end
  for _,y in {1.1,1.65}do p("SplitRail",V(.2,.17,10.1),V(x,y,0),wood)end
 end
 for row=-2,2 do
  local z=row*1.8
  p("Furrow",V(row==2 and 4.1 or 9.7,.16,1.15),V(row==2 and -2.8 or 0,.77,z),Color3.fromRGB(73,51,33),Enum.Material.Ground)
  if style=="Vines"then
   for _,x in (row==2 and {-4.25,-.15}or {-4.25,4.25})do p("TrellisPost",V(.16,2.0,.16),V(x,1.73,z),wood)end
   p("VineRail",V(row==2 and 4.2 or 8.6,.12,.12),V(row==2 and -2.2 or 0,2.45,z),wood)
   for i=1,(row==2 and 2 or 4)do
    local tint=Color3.fromRGB(121+i*4,162+i*3,91)
    p("VineFoliage",V(1.8,.58,.65),V((i-2.5)*2.1,1.95,z),tint,Enum.Material.LeafyGrass)
   end
  elseif style=="Vegetables"then
   for i=1,(row==2 and 3 or 5)do
    p("CabbageLeaf",V(1.25,.58,1.0),V((i-3)*1.8,1.06,z),Color3.fromRGB(132+rng:NextInteger(-10,10),174+rng:NextInteger(-10,10),98),Enum.Material.LeafyGrass,nil,Enum.PartType.Ball)
   end
  else
   for i=1,(row==2 and 3 or 5)do
    local h=.62+rng:NextNumber(-.12,.15)
    p("WheatCrop",V(1.5,h,.7),V((i-3)*1.8,.86+h/2,z),Color3.fromRGB(188+rng:NextInteger(-8,8),166+rng:NextInteger(-9,9),89),Enum.Material.SmoothPlastic,R(0,rng:NextNumber(-.06,.06),0))
   end
  end
 end
 -- Leave the entrance and central work lane open.
 p("FarmCrate",V(1.1,.8,1.05),V(4.55,1.1,-4.8),wood,Enum.Material.WoodPlanks)
 p("CrateBinding",V(1.17,.12,1.12),V(4.55,1.3,-4.8),iron,Enum.Material.Metal)
 p("HarvestSack",V(.7,.9,.7),V(3.45,1.15,-4.85),Color3.fromRGB(183,162,111),Enum.Material.Fabric,nil,Enum.PartType.Ball)
 return model
end
return A
