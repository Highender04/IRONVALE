-- Shared surface projection for every selected-object boundary; never changes gameplay radii.
local G={}
local cached=setmetatable({},{__mode="k"})
function G.count(radius)return math.clamp(math.ceil(radius*1.5),48,96)end
function G.params(map)
 if not map or not map.Parent then return nil end
 local item=cached[map]
 if item and os.clock()<item.Until then return item.Ray end
 local list={workspace.Terrain}
 local ground=map:FindFirstChild("Ground");if ground then list[#list+1]=ground end
 for _,p in map:GetDescendants()do
  if p:IsA("BasePart")and(p:GetAttribute("RTS_WalkSurface")==true or p:GetAttribute("RTS_BridgeWalkable")==true or p:GetAttribute("RTS_MapObjectType")=="Water")then list[#list+1]=p end
 end
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=list;ray.RespectCanCollide=false;ray.IgnoreWater=false
 cached[map]={Ray=ray,Until=os.clock()+2};return ray
end
function G.vertices(map,center,radius,count)
 local ray=G.params(map);local vertices={}
 for i=1,count do
  local angle=(i-1)/count*math.pi*2
  local at=center+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
  local hit=ray and workspace:Raycast(at+Vector3.new(0,160,0),Vector3.new(0,-384,0),ray)
  vertices[i]=hit and Vector3.new(at.X,hit.Position.Y+.16,at.Z)or false
 end
 return vertices
end
function G.project(map,center,radius,ring,dashed)
 local points=G.vertices(map,center,radius,#ring.Parts);ring.Vertices=points;ring.Center=center;ring.Radius=radius
 for i,p in ring.Parts do
  local a,b=points[i],points[i%#points+1]
  local visible=a and b
  if visible then
   local flat=Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude
   -- Never stretch a luminous line vertically through a cliff or between stacked floors.
   visible=math.abs(a.Y-b.Y)<=flat*1.5+2
  end
  p.Transparency=visible and ring.Transparency or 1
  if visible then
   local endPoint=dashed and a:Lerp(b,.66)or b
   local delta=endPoint-a
   if delta.Magnitude>.001 then p.Size=Vector3.new(ring.Width,.065,delta.Magnitude);p.CFrame=CFrame.lookAt((a+endPoint)/2,endPoint)end
  end
 end
end
return G
