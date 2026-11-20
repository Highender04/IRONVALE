-- Edit-only recessed liquids. Plan every cut before committing; retain replaced instances for history.
local L={}
local V=Vector3.new
function L.protected(cf,width,areas)
 for _,r in areas do local p=r.Pose:PointToObjectSpace(cf.Position)
  if math.abs(p.X)<r.Size.X/2+width*.71 and math.abs(p.Z)<r.Size.Z/2+width*.71 then return true end
 end;return false
end
function L.carve(m,cells,depth)
 assert(not game.RunService:IsRunning(),"Basins are authoring operations only.")
 if #cells==0 then return end
 local ground=m.Ground;local terrain=m:FindFirstChild("TerrainTiles");local static=m:FindFirstChild("Static")
 local cutters={};local rows={}
 for _,c in cells do
  local size=c.Size or V(8,1,8);local p=c.Position
  local key=string.format("%.3f:%.3f:%.3f",p.Y,p.Z,size.Z)
  rows[key]=rows[key]or{};rows[key][#rows[key]+1]={Position=p,Width=size.X,Depth=size.Z}
 end
 for _,row in rows do
  table.sort(row,function(a,b)return a.Position.X-a.Width/2<b.Position.X-b.Width/2 end)
  local y,z,depthZ=row[1].Position.Y,row[1].Position.Z,row[1].Depth
  local left=row[1].Position.X-row[1].Width/2;local right=row[1].Position.X+row[1].Width/2
  local function strip()
   local p=Instance.new("Part");p.Size=V(right-left,260,depthZ);p.CFrame=CFrame.new((left+right)/2,y-depth+130-.15,z);cutters[#cutters+1]=p
  end
  for i=2,#row do local q=row[i]
   if q.Position.X-q.Width/2>right+.02 then strip();left=q.Position.X-q.Width/2 end
   right=math.max(right,q.Position.X+q.Width/2)
  end;strip()
 end
 local function eligible(p)
  if not p:IsA("BasePart")or not p.CanCollide or p:GetAttribute("RTS_BridgeWalkable")then return false end
  local root=p;while root and root~=m do
   if root:GetAttribute("RTS_EditorLocked59")or root:GetAttribute("RTS_MapObjectType")=="Castle"or root:GetAttribute("RTS_LobbyMarker74")then return false end
   if root:GetAttribute("RTS_EditorAsset57")=="Bridge"then return false end
   root=root.Parent
  end
  return p==ground or(terrain and p:IsDescendantOf(terrain)and p:GetAttribute("RTS_MapObjectType")~="Water")or p:GetAttribute("RTS_BuildableSurface")==true or p:GetAttribute("RTS_WalkSurface")==true
 end
 -- Do not depend on broadphase registration: a preceding brush may have just replaced a part.
 local selected={}
 for _,p in m:GetDescendants()do if eligible(p)then
  local h=p.Size/2;local cf=p.CFrame
  local extent=V(math.abs(cf.RightVector.X)*h.X+math.abs(cf.UpVector.X)*h.Y+math.abs(cf.LookVector.X)*h.Z,math.abs(cf.RightVector.Y)*h.X+math.abs(cf.UpVector.Y)*h.Y+math.abs(cf.LookVector.Y)*h.Z,math.abs(cf.RightVector.Z)*h.X+math.abs(cf.UpVector.Z)*h.Y+math.abs(cf.LookVector.Z)*h.Z)
  for _,cut in cutters do local d=p.Position-cut.Position;local half=cut.Size/2
   if math.abs(d.X)<extent.X+half.X and math.abs(d.Y)<extent.Y+half.Y and math.abs(d.Z)<extent.Z+half.Z then selected[p]=true;break end
  end
 end end
 local plans={}
 local ok,err=pcall(function()
  local count=0
  for p in selected do
   local results=game:GetService("GeometryService"):SubtractAsync(p,cutters,{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition,RenderFidelity=Enum.RenderFidelity.Automatic})
   if p==ground then
    assert(#results==1,"Keep a solid rim around the canvas.")
    assert((results[1].Size-ground.Size).Magnitude<.02 and(results[1].Position-ground.Position).Magnitude<.02,"This cut would change the canvas bounds. Keep liquid away from the outer edge.")
   end
   for _,q in results do
    q.Name=p.Name;q.Anchored=p.Anchored;q.CanCollide=p.CanCollide;q.CanTouch=p.CanTouch;q.CanQuery=p.CanQuery;q.CollisionGroup=p.CollisionGroup
    q.Color=p.Color;q.Material=p.Material;q.MaterialVariant=p.MaterialVariant;q.Transparency=p.Transparency;q.Reflectance=p.Reflectance
    if q:IsA("PartOperation")then q.UsePartColor=true end
    for k,v in p:GetAttributes()do q:SetAttribute(k,v)end
    q:SetAttribute("RTS_BasinCarved74",true)
    for _,child in p:GetChildren()do child:Clone().Parent=q end
   end
   plans[#plans+1]={Old=p,New=results,Parent=p.Parent};count+=1;if count%8==0 then task.wait()end
  end
 end)
 for _,p in cutters do p:Destroy()end
 if not ok then for _,plan in plans do for _,p in plan.New do p:Destroy()end end;error("Basin could not be cut; original terrain was kept. "..tostring(err))end
 for _,plan in plans do
  local primary=m.PrimaryPart==plan.Old;plan.Old.Parent=nil
  for _,p in plan.New do p.Parent=plan.Parent end
  if primary then m.PrimaryPart=plan.New[1]end
 end
 -- A bed remains even when depth extends beneath the original base slab.
 for _,cell in cells do
  local p=cell.Position;local size=cell.Size or V(8,1,8);local name="BasinBed_"..math.round((p.X-ground.Position.X)*100).."_"..math.round((p.Z-ground.Position.Z)*100).."_"..size.X.."x"..size.Z
  local old=terrain:FindFirstChild(name);if old then old.Parent=nil end
  local bed=Instance.new("Part");bed.Name=name;bed.Size=V(size.X,1,size.Z);bed.CFrame=CFrame.new(p.X,p.Y-depth-.65,p.Z);bed.Anchored=true;bed.CanTouch=false;bed.Material=Enum.Material.Ground;bed.Color=Color3.fromRGB(82,77,59)
  bed:SetAttribute("RTS_MapBuilderObject",true);bed:SetAttribute("RTS_MapObjectType","Ground");bed:SetAttribute("RTS_BasinBed74",true);bed:SetAttribute("RTS_BuildableSurface",true);bed:SetAttribute("RTS_WalkSurface",true);bed.Parent=terrain
 end
 return #plans
end
-- Replace coplanar liquid footprints instead of layering translucent faces.
function L.trimLiquid(m,point,width,depthZ,top)
 local f=m:FindFirstChild("LiquidLayers64");if not f then return end
 local pending={}
 for _,p in f:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"and math.abs(p.Position.Y+p.Size.Y/2-top)<.08 then
  local x1,x2=p.Position.X-p.Size.X/2,p.Position.X+p.Size.X/2
  local z1,z2=p.Position.Z-p.Size.Z/2,p.Position.Z+p.Size.Z/2
  local cx1,cx2=math.max(x1,point.X-width/2),math.min(x2,point.X+width/2)
  local cz1,cz2=math.max(z1,point.Z-depthZ/2),math.min(z2,point.Z+depthZ/2)
  if cx2-cx1>.01 and cz2-cz1>.01 then
   local pieces={}
   for _,r in {{x1,cx1,z1,z2},{cx2,x2,z1,z2},{cx1,cx2,z1,cz1},{cx1,cx2,cz2,z2}}do
    if r[2]-r[1]>.05 and r[4]-r[3]>.05 then
     local c=p:Clone();c.Name="Liquid_remnant_"..game.HttpService:GenerateGUID(false):sub(1,6)
     for _,o in c:GetChildren()do o:Destroy()end
     c.Size=V(r[2]-r[1],p.Size.Y,r[4]-r[3]);c.CFrame=CFrame.new((r[1]+r[2])/2,p.Position.Y,(r[3]+r[4])/2)
     local nav=Instance.new("Part");nav.Name="LiquidNavigation";nav.Size=V(c.Size.X,8,c.Size.Z);nav.CFrame=CFrame.new(c.Position.X,top+4,c.Position.Z);nav.Transparency=1;nav.Anchored=true;nav.CanCollide=false;nav.CanTouch=false;nav.CanQuery=false
     local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.Parent=nav;nav.Parent=c;pieces[#pieces+1]=c
    end
   end
   pending[#pending+1]={Old=p,Parent=p.Parent,Pieces=pieces}
  end
 end end
 for _,row in pending do row.Old.Parent=nil;for _,p in row.Pieces do p.Parent=row.Parent end end
end
return L