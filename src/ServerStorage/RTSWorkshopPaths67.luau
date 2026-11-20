-- Curved, rasterized authoring paths. Planning does not mutate the map.
local M={}
function M.new(B)
 local P={};local V=Vector3.new
 local function finite(n)return type(n)=="number"and n==n and math.abs(n)<1e7 end
 local function catmull(a,b,c,d,t)return .5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)end
 function P.samples(points,curved,closed)
  assert(type(points)=="table"and #points>=2 and #points<=16,"Click 2–16 path anchors.")
  if closed then assert(#points>=3,"A closed loop needs at least three anchors.")end
  for _,p in points do assert(typeof(p)=="Vector3"and finite(p.X)and finite(p.Y)and finite(p.Z),"Invalid path point.")end
  local out={};local count=#points;local segments=closed and count or count-1
  local function at(i)if closed then return points[(i-1)%count+1]end;return points[math.clamp(i,1,count)]end
  for i=1,segments do
   local a,b,c,d=at(i-1),at(i),at(i+1),at(i+2);local distance=(b-c).Magnitude
   local steps=math.max(1,math.ceil(distance/4));assert(steps<=384,"Draw a shorter path section.")
   for k=0,steps do
    local t=k/steps;out[#out+1]=curved and catmull(a,b,c,d,t)or b:Lerp(c,t)
    assert(#out<=1800,"Draw a shorter path section.")
   end
  end;return out
 end
 local function protected(point,areas)
  for _,r in areas do local q=r.Pose:PointToObjectSpace(point);if math.abs(q.X)<r.Size.X/2+5.7 and math.abs(q.Z)<r.Size.Z/2+5.7 then return true end end
  return false
 end
 function P.plan(E,m,points,o)
  assert(not game.RunService:IsRunning(),"Stop Play before editing.");B.assertWorkspace(m);o=o or{}
  local id=o.PathStyle or"Road";local style=E.Catalog.SurfaceStyles[id];local liquid=E.liquid(id)
  assert(id=="Road"or id=="Water"or style,"Choose a path material.")
  local width=math.clamp(tonumber(o.PathWidth)or 16,8,48);local samples=P.samples(points,o.Curved~=false,o.Closed==true);local g=m.Ground
  local depth=math.clamp(tonumber(o.LiquidDepth)or 2,.1,16);local top
  if liquid then
   top=o.LiquidMode=="Absolute"and(g.Position.Y+g.Size.Y/2+(o.LiquidHeight or 0))or(o.PathStartWaterTop67 or(points[1].Y-.12))
   top+=o.VerticalOffset or 0;assert(finite(top),"Choose a finite liquid height.")
  end
  local cells,seen={},{};local r=width/2;local range=math.ceil(r/8);local areas=B.protected(m);local skipped=0
  for _,p in samples do
   local x,z=math.round((p.X-g.Position.X)/8),math.round((p.Z-g.Position.Z)/8)
   for dx=-range,range do for dz=-range,range do
    local key=(x+dx)..":"..(z+dz);if seen[key]then continue end
    local at=V(g.Position.X+(x+dx)*8,p.Y,g.Position.Z+(z+dz)*8)
    if Vector2.new(at.X-p.X,at.Z-p.Z).Magnitude>r+1 then continue end;seen[key]=true
    assert(B.inside(m,at,4.05),"The entire path must stay inside the map. Nothing was painted.")
    if protected(at,areas)then skipped+=1;continue end
    local y=liquid and top or E.surface(m,at)+.1
    if not liquid then assert(E.dryFootprint(m,CFrame.new(at.X,y,at.Z),V(8,.16,8)),"This road crosses open liquid. Add a bridge or choose a liquid path.")end
    cells[#cells+1]={X=x+dx,Z=z+dz,Position=V(at.X,y,at.Z)}
    assert(#cells<=768,"This path would exceed 768 tiles. Reduce its width or paint it in sections.")
   end end
  end
  assert(#cells>0,"This path is entirely over protected starts, fields or locked objects.")
  table.sort(cells,function(a,b)return a.X==b.X and a.Z<b.Z or a.X<b.X end)
  local biome=E.Catalog.Biomes[o.Biome or E.biome(m)]or E.Catalog.Biomes.Greenlands
  return{Cells=cells,Samples=samples,Style=id,Liquid=liquid,Depth=depth,Top=top,Material=style and style.Material or Enum.Material.Cobblestone,Color=style and style.Color or biome[liquid and"Water"or"Road"],Lava=style and style.Lava==true,Skipped=skipped,Width=width}
 end
 function P.paint(E,m,points,o)
  local plan=P.plan(E,m,points,o);o=o or{}
  if plan.Liquid then require(script.Parent.RTSLiquidBasins74).carve(m,plan.Cells,plan.Depth)end
  local model=Instance.new("Model")
  local name=tostring(o.PathName or"Curved path"):gsub("[%c]"," "):sub(1,40);if name:match("^%s*$")then name="Curved path"end
  model.Name=name.."_"..game.HttpService:GenerateGUID(false):sub(1,6);model:SetAttribute("RTS_MapBuilderObject",true);model:SetAttribute("RTS_EditorLabel66",name)
  model:SetAttribute("RTS_Path67",true);model:SetAttribute("RTS_PathStyle67",plan.Style);model:SetAttribute("RTS_MapObjectType","Scenery")
  if plan.Liquid then model:SetAttribute("RTS_LiquidLayer64",true);model:SetAttribute("RTS_EditorAsset57","LiquidLayer64")end
  for _,cell in plan.Cells do
   local p=Instance.new("Part");p.Name="Path_"..cell.X.."_"..cell.Z;p.Size=V(8,plan.Liquid and plan.Depth or .16,8)
   p.CFrame=CFrame.new(cell.Position-V(0,plan.Liquid and plan.Depth/2 or 0,0));p.Anchored=true;p.CanTouch=false;p.CanCollide=not plan.Liquid
   p.Color=plan.Color;p.Material=plan.Material;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
   p:SetAttribute("RTS_MapBuilderObject",true);p:SetAttribute("RTS_SurfaceStyle63",plan.Style);p:SetAttribute("RTS_MapObjectType",plan.Liquid and"Water"or"Road")
   if plan.Liquid then
    p.Transparency=plan.Lava and 0 or .25;p:SetAttribute("RTS_LiquidDepth64",plan.Depth);p:SetAttribute("RTS_LiquidTop64",plan.Top)
    p:SetAttribute("RTS_LiquidType63",plan.Lava and"Lava"or plan.Style);p:SetAttribute("RTS_Lava63",plan.Lava or nil);p:SetAttribute("RTS_BlocksGroundUnits",true)
    if plan.Lava then p:SetAttribute("RTS_LavaDamagePerSecond",30)end
    local nav=Instance.new("Part");nav.Name="LiquidNavigation";nav.Size=V(8,8,8);nav.CFrame=CFrame.new(cell.Position+V(0,4,0));nav.Transparency=1;nav.Anchored=true;nav.CanCollide=false;nav.CanTouch=false;nav.CanQuery=false
    local modifier=Instance.new("PathfindingModifier");modifier.Label="Water";modifier.Parent=nav;nav.Parent=p
   else p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildableSurface",true)end
   p.Parent=model
  end
  -- Only bounded subtrees are parented. Layers larger than 1,000 descendants are split into labelled chunks.
  local parent=m.Static
  if plan.Liquid then parent=m:FindFirstChild("LiquidLayers64")or Instance.new("Folder");parent.Name="LiquidLayers64";parent.Parent=m end
  if #model:GetDescendants()<=1000 then model.Parent=parent
  else
   local children=model:GetChildren();local layer=Instance.new("Model");layer.Name=model.Name;for k,v in model:GetAttributes()do layer:SetAttribute(k,v)end;layer.Parent=parent
   local batch=Instance.new("Folder");batch.Name="Section_1";local n=0;local section=1
   for _,child in children do child.Parent=batch;n+=1+#child:GetDescendants();if n>=900 then batch.Parent=layer;task.wait();section+=1;batch=Instance.new("Folder");batch.Name="Section_"..section;n=0 end end
   if #batch:GetChildren()>0 then batch.Parent=layer else batch:Destroy()end
   model:Destroy();model=layer
  end
  B.touch(m);return model,{Tiles=#plan.Cells,ProtectedSkipped=plan.Skipped,Liquid=plan.Liquid}
 end
 return P
end
return M
