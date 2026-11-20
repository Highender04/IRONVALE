-- Reusable scenery and bounded pattern placement. Editor-only; no gameplay marker cloning.
local M={}
function M.new(B)
 local L={};local S=game.ServerStorage;local V=Vector3.new
 local recipes={
  {Id="Preset67_PineGlade",Name="Pine glade",Description="An open glade framed by pines, fern beds and stones.",Items={{"Pine",-19,0,-15,0,.9},{"Pine",17,0,-19,20,1.05},{"Pine",-23,0,12,40,.8},{"Pine",21,0,15,95,.95},{"FernPatch",-10,0,-18,0,1},{"Boulder",15,0,2,30,.7},{"Log",-8,0,15,32,.75}}},
  {Id="Preset67_OldCourtyard",Name="Old courtyard",Description="A ruined gateway, low walls and pillars around a clear central approach.",Items={{"RuinedGate",0,0,-18,0,.85},{"BrokenWall",-19,0,2,90,.75},{"BrokenWall",19,0,2,90,.75},{"FallenPillar",-13,0,20,25,.75},{"Bush",19,0,20,0,.8}}},
  {Id="Preset67_WoodlandCamp",Name="Woodland camp",Description="A camp with supplies and trees, with two open approaches.",Items={{"Camp",-10,0,-8,0,.85},{"Crates",14,0,-12,40,.75},{"Bonfire",5,0,9,0,.8},{"Log",-8,0,17,85,.75},{"Tree",-25,0,10,0,.85},{"Pine",25,0,11,15,.85}}},
  {Id="Preset67_AbbeyGarden",Name="Abbey garden",Description="Weathered abbey walls, cypress trees and flowers surrounding a clear garden.",Items={{"AbbeyRuins",0,0,-12,0,.8},{"Cypress",-23,0,8,0,.85},{"Cypress",23,0,8,30,.85},{"Flowers",-12,0,20,0,1},{"Shrine",16,0,23,0,.7}}},
  {Id="Preset67_ShoreCluster",Name="Shore settlement",Description="A decorative fisher's hut, jetty, reeds and driftwood. The jetty is not a recruitment Dock.",Items={{"FishingHut",-13,0,-10,0,.85},{"ShoreJetty",12,0,4,0,.8},{"Reeds",-20,0,11,0,.8},{"Driftwood",-8,0,14,30,.8}}},
  {Id="Preset67_StoneSanctum",Name="Stone sanctum",Description="Standing stones and a weathered shrine with a broad entrance.",Items={{"StandingStones",0,0,0,0,1},{"Shrine",0,0,-22,0,.8},{"Bush",-20,0,8,0,.8},{"Flowers",20,0,8,0,.8}}},
  {Id="Preset67_BasaltGarden",Name="Basalt garden",Description="A dark rock composition with clear gaps; no damaging liquid is included.",Items={{"BasaltRocks",-14,0,-9,0,1},{"BasaltSpire",16,0,-13,30,.65},{"CrystalCluster",10,0,14,65,.8},{"DeadTree",-15,0,15,10,.85}}},
  {Id="Preset67_VillageGreen",Name="Village green",Description="A neutral cottage, well and wagon around an open green. Decorative buildings grant no economy or combat bonuses.",Items={{"Cottage",-20,0,-12,25,.9},{"Well",0,0,0,0,.85},{"SupplyWagon",20,0,-9,-30,.8},{"Tree",-20,0,15,0,.85},{"Flowers",10,0,17,0,.9}}}
 }
 for _,r in {{Id="Preset69_OrchardGarden",Name="Village bee garden",Description="Birch trees, woven hives and split-rail fences frame a small open garden.",Items={{"Birch",-10,0,-9,0,1},{"Birch",10,0,-9,0,1},{"Apiary",-10,0,11,0,0.8},{"TimberFence",13,0,9,90,1},{"LavenderPatch",0,0,13,0,1}}},{Id="Preset69_MarketSquare",Name="Country market square",Description="Two produce stalls, a central fountain and supplies. All buildings are decorative.",Items={{"MarketStall",-14,0,-6,25,1},{"MarketStall",14,0,-6,-25,1},{"StoneFountain",0,0,10,0,0.8},{"Crates",-18,0,14,0,0.75},{"Cart",21,0,15,45,0.8}}},{Id="Preset69_BakehouseYard",Name="Bakehouse yard",Description="A timber bakehouse, harvest bales and well with a clear working yard.",Items={{"Bakehouse",-15,0,-9,15,1},{"HayStack",15,0,-9,0,1},{"Well",4,0,12,0,0.85},{"TimberFence",-20,0,15,0,0.8},{"LavenderPatch",17,0,16,0,0.8}}},{Id="Preset69_RiversideMill",Name="Watermill bank",Description="A mill house, low bank rocks and rushes. Place water separately; the mill has no income.",Items={{"Watermill",-9,0,-10,0,1},{"RockyBank",16,0,-5,15,1},{"ReedBank",19,0,10,0,1},{"Driftwood",1,0,14,45,0.8}}},{Id="Preset69_BellGarden",Name="Forgotten bell garden",Description="A broken bell tower and royal monument in a small overgrown court.",Items={{"BellRuin",-12,0,-7,0,1},{"StatueRuin",13,0,-5,20,1},{"DryStoneWall",0,0,16,0,1},{"AncientOak",-24,0,15,0,0.75},{"LavenderPatch",12,0,12,0,1}}},{Id="Preset69_GranitePass",Name="Granite pass",Description="A split ridge with rock banks and pines around a clear central route.",Items={{"SplitRidge",0,0,0,0,1},{"Pine",-29,0,-12,0,0.9},{"Pine",29,0,14,15,1},{"RockyBank",-30,0,15,20,0.9},{"RockyBank",30,0,-15,-20,0.9}}}}do recipes[#recipes+1]=r end
 for _,r in require(script.Parent.RTSImportedSceneKits78)do recipes[#recipes+1]=r end
 local byId={};for _,r in recipes do byId[r.Id]=r end
 local function finite(n)return type(n)=="number"and n==n and math.abs(n)<1e7 end
 local function edit(m)assert(not game.RunService:IsRunning(),"Stop Play before editing.");if m then B.assertWorkspace(m)end end
 local function library(create)local f=S:FindFirstChild("RTSWorkshopCreations");if not f and create then f=Instance.new("Folder");f.Name="RTSWorkshopCreations";f.Parent=S end;return f end
 local function parts(root)local count=0;if root:IsA("BasePart")then count=1 end;for _,o in root:GetDescendants()do if o:IsA("BasePart")then count+=1 end end;return count end
 local function pose(o)return o:IsA("Model")and o:GetPivot()or o.CFrame end
 local function bounds(o)if o:IsA("Model")then return o:GetBoundingBox()end;return o.CFrame,o.Size end
 local function checkObject(o)
  assert(o:IsA("Model")or o:IsA("BasePart"),"Select complete scenery objects.");assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock selected objects first.")
  local all=o:GetDescendants();all[#all+1]=o
  for _,v in all do
   local kind=v:GetAttribute("RTS_MapObjectType")
   assert(not v:IsA("LuaSourceContainer"),"Creations cannot contain scripts.")
   assert(kind~="Castle"and kind~="PlayerSpawn"and kind~="FarmPlot"and not v:GetAttribute("RTS_FishingSpot")and not v:GetAttribute("RTS_Landing"),"Use Gameplay tools for starts, Farm plots, fishing and landing markers.")
  end
 end
 local function normalize(model)
  local box,size=model:GetBoundingBox();local bottom=require(S.RTSMapPlacement63).bottom(model)
  model.WorldPivot=CFrame.new(box.X,bottom,box.Z);model:PivotTo(CFrame.identity);return model
 end
 function L.is(id)return type(id)=="string"and(id:sub(1,11)=="Creation67_"or byId[id]~=nil)end
 function L.entries(includeArchived)
  local out={};for _,r in recipes do out[#out+1]={Id=r.Id,Name=r.Name,Description=r.Description,Builtin=true}end
  local f=library(false);if f then for _,m in f:GetChildren()do if m:IsA("Model")and m:GetAttribute("RTS_Creation67")and(includeArchived or not m:GetAttribute("Archived"))then
   out[#out+1]={Id=m.Name,Name=m:GetAttribute("Title")or m.Name,Description=m:GetAttribute("Description")or"Reusable scenery",Author=m:GetAttribute("AuthorName"),AuthorId=m:GetAttribute("AuthorId"),Archived=m:GetAttribute("Archived")==true,Parts=m:GetAttribute("PartCount")or parts(m),Revision=m:GetAttribute("Revision")or 1}
  end end end
  table.sort(out,function(a,b)if a.Builtin~=b.Builtin then return a.Builtin==true end;local x,y=a.Name:lower(),b.Name:lower();return x==y and a.Id<b.Id or x<y end)
  return out
 end
 function L.refresh(catalog)
  for i=#catalog.Order,1,-1 do if L.is(catalog.Order[i])then catalog.Tools[catalog.Order[i]]=nil;table.remove(catalog.Order,i)end end
  for _,r in L.entries(false)do
   catalog.Tools[r.Id]={Id=r.Id,Name=r.Name,Description=r.Description or"Reusable scenery. No gameplay bonuses.",Category="Creations",Paint=false,Width=16,Depth=16,Height=0,Revision=r.Revision or 1}
   catalog.Order[#catalog.Order+1]=r.Id
  end
 end
 function L.preview(id,biome,o)
  o=o or{};local m
  if byId[id]then
   m=Instance.new("Model")
   for _,item in byId[id].Items do
    local c=B.preview(item[1],biome,{Variant=o.Variant or 1,Height=B.Catalog.Tools[item[1]].Height,Scale=item[6]or 1})
    c:PivotTo(CFrame.new(item[2],item[3],item[4])*CFrame.Angles(0,math.rad(item[5]or 0),0));c.Parent=m
   end
   normalize(m);m.Name=byId[id].Name
  else local f=library(false);local stored=f and f:FindFirstChild(id);assert(stored and not stored:GetAttribute("Archived"),"This creation is unavailable. Refresh the creations library.");m=stored:Clone();m.Name=stored:GetAttribute("Title")or"Creation"end
  for _,key in {"RTS_Creation67","AuthorId","AuthorName","Title","Description","Archived","PartCount","UpdatedAt","Revision"}do m:SetAttribute(key,nil)end
  m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","Scenery");m:SetAttribute("RTS_EditorAsset57",id);m:SetAttribute("RTS_PlacedCreation67",true)
  if o.Scale and o.Scale~=1 then m:ScaleTo(math.clamp(o.Scale,.2,4))end
  return m
 end
 function L.save(m,objects,title,description,replaceId)
  edit(m);local roots=B.selection(m,objects);assert(#roots>0 and #roots<=32,"Select 1–32 scenery objects.")
  local count=0;for _,o in roots do checkObject(o);assert(not o:GetAttribute("RTS_LiquidLayer64"),"Save scenery as creations; use liquid layers for water and lava.");count+=parts(o)end
  assert(count>0 and count<=600,"A creation may contain at most 600 parts. Save a smaller cluster.")
  title=tostring(title or""):gsub("[%c]"," "):gsub("^%s*(.-)%s*$","%1"):sub(1,48);assert(#title>0,"Give your creation a name.")
  local info=B.workspaceInfo();local f=library(true);local old=replaceId and f:FindFirstChild(replaceId)
  if replaceId then assert(old and old:GetAttribute("AuthorId")==info.UserId,"You may replace only your own saved creations.")else local active=0;for _,entry in f:GetChildren()do if not entry:GetAttribute("Archived")then active+=1 end end;assert(active<128 and #f:GetChildren()<256,"The library is full. Reuse one of your saved creations instead.")end
  local model=Instance.new("Model");model.Name=old and old.Name or("Creation67_"..game.HttpService:GenerateGUID(false))
  for _,o in roots do local c=o:Clone();local all=c:GetDescendants();all[#all+1]=c;for _,v in all do v:SetAttribute("RTS_EditorSet66",nil);v:SetAttribute("RTS_EditorSetName66",nil)end;c.Parent=model end
  normalize(model);model:SetAttribute("RTS_Creation67",true);model:SetAttribute("Title",title);model:SetAttribute("Description",tostring(description or"Reusable scenery. Decorative structures grant no combat or economy bonuses."):sub(1,180))
  model:SetAttribute("AuthorId",info.UserId);model:SetAttribute("AuthorName",info.UserName);model:SetAttribute("PartCount",count);model:SetAttribute("Revision",old and(old:GetAttribute("Revision")or 1)+1 or 1);model:SetAttribute("UpdatedAt",DateTime.now().UnixTimestampMillis)
  if old then
   local backups=S.RTSBackups:FindFirstChild("WorkshopCreations67")or Instance.new("Folder");backups.Name="WorkshopCreations67";backups.Parent=S.RTSBackups
   local revision=Instance.new("Folder");revision.Name=old.Name.."_v"..tostring(old:GetAttribute("Revision")or 1).."_"..game.HttpService:GenerateGUID(false):sub(1,6);revision.Parent=backups;old.Parent=revision
  end
  model.Parent=f;return model.Name
 end
 function L.archive(id,state)
  edit();local f=library(false);local m=f and f:FindFirstChild(id);local info=B.workspaceInfo()
  assert(m and m:GetAttribute("AuthorId")==info.UserId,"You may archive or restore only your own creations.")
  m:SetAttribute("Archived",state==true);return m:GetAttribute("Title")or m.Name
 end
 function L.unpack(m,objects)
  edit(m);local roots=B.selection(m,objects);assert(#roots>0,"Select a placed creation first.");local children={}
  for _,o in roots do
   assert(o:IsA("Model")and o:GetAttribute("RTS_PlacedCreation67"),"Select only placed creations to unpack.");checkObject(o)
   for _,c in o:GetChildren()do assert(c:IsA("Model")or c:IsA("BasePart"),"This creation contains unsupported children.");children[#children+1]=c end
  end
  local set=game.HttpService:GenerateGUID(false)
  for _,c in children do c.Parent=m.Static;c:SetAttribute("RTS_EditorSet66",set);c:SetAttribute("RTS_EditorSetName66","Unpacked creation")end
  for _,o in roots do o:Destroy()end;B.touch(m);return children
 end
 local function footprint(m,cf,size)
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do if not B.inside(m,cf:PointToWorldSpace(size*V(x,y,z)/2),.05)then return false end end end end;return true
 end
 function L.patternPlan(E,m,objects,o)
  edit(m);o=o or{};local roots=B.selection(m,objects);assert(#roots>0 and #roots<=32,"Select 1–32 scenery objects for a pattern.")
  local count=math.floor(tonumber(o.Count)or 4);assert(count>=1 and count<=32,"Add 1–32 copies.")
  local total=0;for _,root in roots do checkObject(root);total+=parts(root)end;assert(total>0,"Select scenery containing parts.")
  assert(total*count<=1200 and #roots*count<=128,"Reduce copies or the selection: patterns are limited to 1,200 parts and 128 objects.")
  local info=E.selectionInfo(m,roots);local origin=CFrame.new(info.Center.X,info.Min.Y,info.Center.Z)
  local size=info.Size;local box=CFrame.new(info.Center);local boxLocal=origin:ToObjectSpace(box)
  local spacing=tonumber(o.Spacing)or 24;local depth=tonumber(o.DepthSpacing)or spacing;local angle=tonumber(o.Angle)or 0;local radius=tonumber(o.Radius)or 40;local columns=math.floor(tonumber(o.Columns)or 3)
  assert(finite(spacing)and spacing>=1 and spacing<=256 and finite(depth)and depth>=1 and depth<=256,"Spacing must be 1–256 studs.")
  assert(finite(angle)and finite(radius)and radius>=4 and radius<=300 and columns>=1 and columns<=8,"Choose valid pattern values.")
  local kind=o.Kind or"Line";assert(kind=="Line"or kind=="Grid"or kind=="Ring","Choose Line, Grid or Ring.")
  local plans={Roots=roots,Items={},Boxes={},TotalParts=total*count,Map=m,OriginalCount=#roots}
  local yaw=CFrame.Angles(0,math.rad(angle),0)
  for i=1,count do
   local offset;local turn=CFrame.identity
   if kind=="Ring"then local a=math.pi*2*(i-1)/count;offset=V(math.cos(a)*radius,0,math.sin(a)*radius);if o.FaceOut then turn=CFrame.Angles(0,-a-math.pi/2,0)end
   elseif kind=="Grid"then offset=V((i%columns)*spacing,0,math.floor(i/columns)*depth)
   else offset=V(i*spacing,0,0)end
   local target=origin*yaw*CFrame.new(offset)*turn
   local valid=true;local bundle={}
   for _,root in roots do
    local cf=pose(root);local bc,bs=bounds(root);local targetCF=target*origin:ToObjectSpace(cf);local bc2=targetCF*cf:ToObjectSpace(bc)
    if not footprint(m,bc2,bs)then valid=false end;bundle[#bundle+1]={Source=root,Pose=targetCF}
   end
   plans.Items[#plans.Items+1]={Entries=bundle,Valid=valid};plans.Boxes[#plans.Boxes+1]={Pose=target*boxLocal,Size=size,Valid=valid}
  end
  return plans
 end
 function L.pattern(E,m,objects,o)
  local plan=L.patternPlan(E,m,objects,o);for _,bundle in plan.Items do assert(bundle.Valid,"Pattern crosses the map edge. Nothing was placed; reduce spacing, radius or copies.")end
  local staged={};local ok,err=pcall(function()
   for _,bundle in plan.Items do
    local sets={}
    for _,item in bundle.Entries do
     local c=item.Source:Clone();staged[#staged+1]=c
     local id=c:GetAttribute("RTS_EditorSet66");if id then sets[id]=sets[id]or game.HttpService:GenerateGUID(false);c:SetAttribute("RTS_EditorSet66",sets[id])end
     if c:IsA("Model")then c:PivotTo(item.Pose)else c.CFrame=item.Pose end
    end
   end
  end)
  if not ok then for _,c in staged do c:Destroy()end;error(err)end
  local done=0
  for _,c in staged do
   if c:GetAttribute("RTS_LiquidLayer64")then local folder=m:FindFirstChild("LiquidLayers64")or Instance.new("Folder");folder.Name="LiquidLayers64";folder.Parent=m;c.Parent=folder else c.Parent=m.Static end
   done+=parts(c);if done>=1000 then done=0;task.wait()end
  end
  B.touch(m);return staged
 end
 L.library=library
 return L
end
return M
