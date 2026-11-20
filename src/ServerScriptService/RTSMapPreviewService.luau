-- Static visual geometry only; gameplay templates remain on the server.
local Service={}
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local VERSION=82
local Flood=require(script.Parent.RTSRuntimeFlood)
local FLOOD_PREVIEW=1
local function visualChild(o)
 return o:IsA("DataModelMesh")or o:IsA("Decal")or o:IsA("Texture")or o:IsA("SurfaceAppearance")
end
function Service.ensure(map)
 local root=RTS:FindFirstChild("MapPreviews")
 if not root then root=Instance.new("Folder");root.Name="MapPreviews";root.Parent=RTS end
 local old=root:FindFirstChild(map.Name)
 local floodVersion=Flood.isDense(map) and FLOOD_PREVIEW or nil
 if old and old:GetAttribute("RTS_PreviewVersion")==VERSION and old:GetAttribute("RTS_ContentSource")==map:GetAttribute("RTS_MapContentVersion")and old:GetAttribute("RTS_PreviewReady") and old:GetAttribute("RTS_FloodPreview170")==floodVersion then return old.Name end
 local ground=map:FindFirstChild("Ground")
 if not ground or not ground:IsA("BasePart")then return nil end
 local origin=CFrame.new(ground.Position)
 local model=Instance.new("Model");model.Name="__Building_"..map.Name
 local count,sourceCount=0,0
 local function copy(p,cf,size)
  local ok,part=pcall(function()return p:Clone()end)
  if not ok or not part then return end
  for _,child in part:GetChildren()do
   if not visualChild(child)then child:Destroy()
   else for _,nested in child:GetDescendants()do nested:Destroy()end end
  end
  for key in part:GetAttributes()do if key:sub(1,3)~="RBX"then part:SetAttribute(key,nil)end end
  for _,tag in part:GetTags()do part:RemoveTag(tag)end
  part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
  part.CFrame=cf or origin:ToObjectSpace(p.CFrame)
  if size then part.Size=size end
  part.Parent=model;count+=1
  if p==ground then model.PrimaryPart=part end
  if count%300==0 then task.wait()end
 end
 -- Adjacent flat paint cells are merged without changing outline or appearance.
 local rows={}
 local compact=floodVersion and Flood.clone(map)
 local source=compact or map
 for i,p in source:GetDescendants()do
  if p:IsA("BasePart")and p.Transparency<.98 then
   local q=origin:PointToObjectSpace(p.Position)
   if math.abs(q.X)<=ground.Size.X/2+8 and math.abs(q.Z)<=ground.Size.Z/2+8 then
    sourceCount+=1
    local tile=p:IsA("Part")and p.Shape==Enum.PartType.Block and #p:GetChildren()==0 and(p:GetAttribute("RTS_EditorCell")or p.Name:match("^Liquid_"))and p.CFrame.RightVector:Dot(Vector3.xAxis)>.99999 and p.CFrame.UpVector:Dot(Vector3.yAxis)>.99999
    if tile then
     local key=string.format("%.4f:%.4f:%.4f:%.4f:%.4f:%s:%s:%.4f:%s",q.Y,q.Z,p.Size.X,p.Size.Y,p.Size.Z,tostring(p.Color),p.Material.Name,p.Transparency,p.MaterialVariant)
     rows[key]=rows[key]or{};table.insert(rows[key],p)
    else copy(p)end
   end
  end
  if i%1000==0 then task.wait()end
 end
 for _,row in rows do
  table.sort(row,function(a,b)return a.Position.X<b.Position.X end)
  local first,last=row[1],row[1]
  local function flush()
   local width=last.Position.X-first.Position.X+first.Size.X
   copy(first,origin:ToObjectSpace(CFrame.new((first.Position+last.Position)/2)),Vector3.new(width,first.Size.Y,first.Size.Z))
  end
  for i=2,#row do local p=row[i]
   if math.abs(p.Position.X-last.Position.X-(p.Size.X+last.Size.X)/2)<.001 then last=p
   else flush();first,last=p,p end
  end
  flush()
 end
 if compact then compact:Destroy()end
 model:SetAttribute("RTS_FloodPreview170",floodVersion)
 model:SetAttribute("RTS_ContentSource",map:GetAttribute("RTS_MapContentVersion"))
 model:SetAttribute("RTS_PreviewWidth",ground.Size.X);model:SetAttribute("RTS_PreviewDepth",ground.Size.Z)
 model:SetAttribute("RTS_PreviewVersion",VERSION);model:SetAttribute("RTS_PreviewPartCount",count)
 model:SetAttribute("RTS_PreviewSourceParts",sourceCount);model:SetAttribute("RTS_NavalEnabled",map:GetAttribute("RTS_NavalEnabled")==true)
 model:SetAttribute("RTS_PreviewReady",true)
 if old then old:Destroy()end
 model.Name=map.Name;model.Parent=root
 task.wait()
 return model.Name
end
return Service