-- Team home half-plane derived from authored team spawn centroids, not world X.
local T={};local cache=setmetatable({},{__mode="k"})
function T.layout(map)
 if not map then return nil end
 if cache[map]then return cache[map]end
 local sums,counts={},{}
 local markers=map:FindFirstChild("Markers")
 for _,v in ipairs(markers and markers:GetDescendants()or{})do
  local team=v:GetAttribute("RTS_TeamId")
  if v:IsA("BasePart")and v:GetAttribute("RTS_MapObjectType")=="PlayerSpawn"and team and team>0 then
   sums[team]=(sums[team]or Vector3.zero)+v.Position;counts[team]=(counts[team]or 0)+1
  end
 end
 if not sums[1]or not sums[2]then return nil end
 local a,b=sums[1]/counts[1],sums[2]/counts[2]
 local delta=Vector3.new(b.X-a.X,0,b.Z-a.Z);if delta.Magnitude<1 then return nil end
 local mid=map:GetAttribute("RTS_HomeBoundaryPoint")or(a+b)/2
 local normal=map:GetAttribute("RTS_HomeBoundaryNormal")or delta.Unit
 normal=Vector3.new(normal.X,0,normal.Z).Unit
 local layout={Mid=mid,Normal=normal,Ground=map:FindFirstChild("Ground")};cache[map]=layout;return layout
end
function T.contains(map,team,pos)
 if team~=1 and team~=2 then return false end
 -- Free-for-all has no home halves: sight comes only from units and buildings.
 if map and map:GetAttribute("RTS_FreeForAll")==true then return false end
 local d=T.layout(map);if not d or not d.Ground then return false end
 local p=d.Ground.CFrame:PointToObjectSpace(pos)
 if math.abs(p.X)>d.Ground.Size.X/2 or math.abs(p.Z)>d.Ground.Size.Z/2 then return false end
 local side=(pos-d.Mid):Dot(d.Normal)
 return team==1 and side<=.01 or team==2 and side>=-.01
end
function T.boundary(map)
 local d=T.layout(map);if not d or not d.Ground then return nil end
 local g=d.Ground;local corners={}
 for _,v in ipairs({Vector3.new(-1,0,-1),Vector3.new(1,0,-1),Vector3.new(1,0,1),Vector3.new(-1,0,1)})do
  corners[#corners+1]=g.CFrame:PointToWorldSpace(v*g.Size/2+Vector3.new(0,g.Size.Y/2,0))
 end
 local points={}
 for i,a in ipairs(corners)do local b=corners[i%4+1];local da,db=(a-d.Mid):Dot(d.Normal),(b-d.Mid):Dot(d.Normal)
  if da*db<=0 and math.abs(da-db)>.001 then points[#points+1]=a:Lerp(b,da/(da-db))end
 end
 if #points>=2 then return points[1],points[2]end
end
return T
