-- Owner-selected Creator Store geometry. Static, sanitized, uniformly scaled and trunk-collision only.
local T={Version="10.2.73",Types={Pine=true,Palm=true,Birch=true,DeadTree=true,AncientOak=true,Cherry=true,Willow=true,Cypress=true,Tree=true,Forest=true,GnarledOak=true,OrchardTree=true}}
local C=require(script.Parent.RTSMapWorkshopCatalog57)
local Library=script.Parent.RTSWorkshopTreeModels73
local Profiles=Library.CollisionProfiles73
local V=Vector3.new
local aliases={Willow="Cherry",GnarledOak="AncientOak",OrchardTree="Tree"}
local biomeSpecies={Oak="AncientOak",Pine="Pine",Birch="Birch",Palm="Palm",Dead="DeadTree"}
local oldNames={Pine="Pine tree",Palm="Palm tree",Birch="Birch tree",DeadTree="Dead tree",AncientOak="Ancient oak",Willow="Weeping willow",Cypress="Cypress tree",GnarledOak="Gnarled elder oak",OrchardTree="Orchard apple tree",Tree="Biome tree"}
function T.bounds(m,pivot)
 pivot=pivot or CFrame.identity
 local lo=V(math.huge,math.huge,math.huge);local hi=-lo
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.99 then
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
   local q=pivot:PointToObjectSpace(p.CFrame:PointToWorldSpace(p.Size*V(x,y,z)*.5));lo=lo:Min(q);hi=hi:Max(q)
  end end end
 end end
 return lo,hi
end
local function profile(id,biome)
 if id=="Cherry"then id="Willow"end
 return Profiles:FindFirstChild(id=="Tree"and("Tree_"..biome)or id)or Profiles.Tree_Greenlands
end
local function identity(id,biome)
 local canonical=aliases[id]or id
 local species=canonical=="Tree"and(biomeSpecies[(C.Biomes[biome]or C.Biomes.Greenlands).Tree]or"AncientOak")or canonical
 return canonical,species
end
local function scaleVisual(model,scale,yaw)
 local rot=CFrame.Angles(0,yaw or 0,0)
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then
  p.Size*=scale;p.CFrame=rot*(CFrame.new(p.Position*scale)*p.CFrame.Rotation)
 end end
end
local function single(id,biome,o)
 local canonical,species=identity(id,biome);local template=Library[species];local m=template:Clone()
 local collision=profile(id,biome);local target=collision:GetAttribute("ReferenceSize73")
 local lo,hi=T.bounds(m);local s=hi-lo
 local fit=math.min(target.Y/s.Y,target.X*1.2/s.X,target.Z*1.2/s.Z)
 local variant=math.clamp(math.floor(tonumber(o.Variant)or 1),1,3)
 local variation=({1,.96,1.04})[variant];scaleVisual(m,fit*variation,math.rad((variant-1)*5))
 for _,p in collision:GetChildren()do p:Clone().Parent=m end
 m.Name=C.Tools[canonical].Name;m.WorldPivot=CFrame.identity
 m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57",canonical);m:SetAttribute("RTS_MapObjectType","Scenery")
 m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_TreeArt73",true);m:SetAttribute("RTS_TreeSpecies73",species)
 m:SetAttribute("RTS_SourceAsset73",template:GetAttribute("SourceAssetId73"));m:SetAttribute("RTS_TreeVariant73",variant)
 m:SetAttribute("RTS_PreserveTreeColours73",true)
 if id~=canonical then m:SetAttribute("RTS_LegacyTreeId73",id)end
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return m
end
function T.make(id,biome,o)
 assert(T.Types[id],"Unknown imported tree");biome=biome or"Greenlands";o=o or{}
 if id~="Forest"then return single(id,biome,o)end
 local m=Instance.new("Model");m.Name="Forest brush";m.WorldPivot=CFrame.identity
 for i=1,5 do local tree=single("Tree",biome,{Variant=((math.floor(o.Variant or 1)+i-2)%3)+1})
  tree:PivotTo(CFrame.new(math.cos(i*2.4)*7,0,math.sin(i*2.4)*7));tree.Parent=m
 end
 m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_EditorAsset57","Forest");m:SetAttribute("RTS_MapObjectType","Forest");m:SetAttribute("RTS_Biome",biome);m:SetAttribute("RTS_TreeArt73",true)
 if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.65,1.75))end
 return m
end
local function yHalf(p,space)
 local cf=space:ToObjectSpace(p.CFrame);return(math.abs(cf.RightVector.Y)*p.Size.X+math.abs(cf.UpVector.Y)*p.Size.Y+math.abs(cf.LookVector.Y)*p.Size.Z)*.5
end
function T.upgrade(root,biome)
 local id=root:GetAttribute("RTS_EditorAsset57")
 if not T.Types[id]or root:GetAttribute("RTS_TreeArt73")then return false,"current"end
 if root:GetAttribute("RTS_EditorLocked59")then return false,"locked"end
 if id=="Forest"then
  for _,child in root:GetChildren()do if child:IsA("Model")and T.Types[child:GetAttribute("RTS_EditorAsset57")]then
   root:SetAttribute("RTS_TreeArt73",true);return false,"forest container"
  end end
 end
 biome=biome or root:GetAttribute("RTS_Biome")or"Greenlands"
 local pivot=root:GetPivot();local lo,hi=T.bounds(root,pivot);local oldSize=hi-lo;local colliders={}
 for _,p in root:GetDescendants()do if p:IsA("BasePart")and p.CanCollide then
  local copy=p:Clone();for _,c in copy:GetChildren()do c:Destroy()end
  copy.Name="Trunk collision";copy.Transparency=1;copy.CanTouch=false;copy.CanQuery=true;copy.CastShadow=false
  copy:SetAttribute("RTS_EditorTint",nil);copy:SetAttribute("RTS_ImportedTree73",true)
  copy:SetAttribute("RTS_NoBuild",true);copy:SetAttribute("RTS_BlocksGroundUnits",true);colliders[#colliders+1]=copy
 end end
 local fresh
 if id=="Forest"then
  fresh=Instance.new("Model");fresh.WorldPivot=CFrame.identity
  local normal=profile("Tree",biome):FindFirstChildWhichIsA("BasePart");local baseHeight=normal and yHalf(normal,CFrame.identity)*2 or 8
  for i,p in colliders do local localPoint=pivot:PointToObjectSpace(p.Position);local half=yHalf(p,pivot)
   local tree=single("Tree",biome,{Variant=((i-1)%3)+1})
   for _,part in tree:GetDescendants()do if part:IsA("BasePart")and part.CanCollide then part:Destroy()end end
   local scale=(half*2)/math.max(.1,baseHeight);tree:ScaleTo(scale)
   tree:PivotTo(pivot*CFrame.new(localPoint.X,localPoint.Y-half,localPoint.Z));tree.Parent=fresh
  end
 else
  fresh=single(id,biome,{Variant=1})
  for _,p in fresh:GetDescendants()do if p:IsA("BasePart")and p.CanCollide then p:Destroy()end end
  local a,z=T.bounds(fresh);local size=z-a
  local fit=math.min(oldSize.Y/size.Y,oldSize.X*1.2/size.X,oldSize.Z*1.2/size.Z)
  for _,p in fresh:GetDescendants()do if p:IsA("BasePart")then
   p.Size*=fit;p.CFrame=pivot*CFrame.new(p.Position*fit+V(0,lo.Y-a.Y*fit,0))*p.CFrame.Rotation
  end end
 end
 -- Keep the authored root, its transform/scale and exactly the original collision geometry.
 for _,child in root:GetChildren()do child.Parent=nil end
 for _,child in fresh:GetChildren()do child.Parent=root end
 for _,p in colliders do p.Parent=root end
 root.PrimaryPart=nil;root.WorldPivot=pivot
 local canonical,species=identity(id=="Forest"and"Tree"or id,biome)
 if id=="Forest"then canonical="Forest"end
 if root.Name==oldNames[id]then root.Name=C.Tools[canonical].Name end
 root:SetAttribute("RTS_EditorAsset57",canonical);root:SetAttribute("RTS_TreeArt73",true);root:SetAttribute("RTS_PreserveTreeColours73",true)
 root:SetAttribute("RTS_TreeSpecies73",species);root:SetAttribute("RTS_SourceAsset73",Library[species]:GetAttribute("SourceAssetId73"))
 if canonical~=id then root:SetAttribute("RTS_LegacyTreeId73",id)end
 return true
end
return T
