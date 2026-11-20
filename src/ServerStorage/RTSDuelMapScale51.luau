-- Wider duel valleys, preserving buildings/Farms at gameplay scale.
-- Original builders remain intact. Baked templates use an idempotent runtime check.
local M={Scale=1.5,Dimensions={Duel=Vector2.new(252,204),Singleplayer=Vector2.new(228,186)}}
local V=Vector3.new
function M.apply(map)
 if map:GetAttribute("RTS_GameMode")~="1v1"then return true,"Team layout preserved"end
 if map:GetAttribute("RTS_DuelScale51")then return true,"Already authored"end
 local g=map:FindFirstChild("Ground");if not g or not g:IsA("BasePart")then return false,"Map has no Ground"end
 if not map:GetAttribute("RTS_TerrainLayout50")then return false,"Author the tactical terrain before the duel enlargement"end
 local factor=M.Scale;local origin=Vector3.new(g.Position.X,0,g.Position.Z)
 local function point(at)local d=at-origin;return origin+V(d.X*factor,d.Y,d.Z*factor)end
 local function vector(at)return V(at.X*factor,at.Y,at.Z*factor)end
 local protected={};local castles={};local plots={};local markers={}
 -- Castle footprints, Farm footprints and resource/landing icons must not grow.
 for _,x in map:GetDescendants()do
  if x:IsA("Model")and x:GetAttribute("RTS_MapObjectType")=="Castle"then
   castles[#castles+1]=x;for _,p in x:GetDescendants()do protected[p]=true end
  elseif x:IsA("BasePart")and(x:GetAttribute("RTS_MapObjectType")=="FarmPlot"or x:GetAttribute("RTS_ObjectType")=="FarmSpot")then
   plots[#plots+1]=x;protected[x]=true;for _,p in x:GetDescendants()do protected[p]=true end
  elseif x:IsA("BasePart")and(x:GetAttribute("RTS_MapObjectType")=="PlayerSpawn"or x:GetAttribute("RTS_Landing")or x:GetAttribute("RTS_FishingSpot"))then
   markers[#markers+1]=x;protected[x]=true
  end
 end
 local processed=0
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and not protected[p]then
  local cf,size=p.CFrame,p.Size
  if p:GetAttribute("RTS_WalkSurface")and math.abs(cf.UpVector.Y)<.999 and p:IsA("Part")then
   -- Preserve the deck/ground endpoint heights of tilted naval approaches.
   -- Scaling a sloped Part's local X alone would lift its upper end above the bridge.
   local right,back=vector(cf.RightVector),vector(cf.ZVector)
   local r,b=right.Unit,back.Unit;local up=b:Cross(r).Unit
   local thickness=size.Y*math.abs(cf.UpVector.Y)/math.max(.01,math.abs(up.Y))
   p.Size=V(size.X*right.Magnitude,thickness,size.Z*back.Magnitude)
   p.CFrame=CFrame.fromMatrix(point(cf.Position),r,up,b)
  else
   p.Size=V(size.X*factor,size.Y,size.Z*factor)
   p.CFrame=CFrame.new(point(cf.Position))*cf.Rotation
  end
  processed+=1;if processed%400==0 then task.wait()end
 end end
 for _,castle in castles do local cf=castle:GetPivot();castle:PivotTo(CFrame.new(point(cf.Position))*cf.Rotation)end
 for _,plot in plots do
  local delta=point(plot.Position)-plot.Position;plot.CFrame+=delta
  for _,p in plot:GetDescendants()do if p:IsA("BasePart")then p.CFrame+=delta end end
 end
 -- Raised lake crossings put the side fields just beyond the catalog's central
 -- quarter-radius. Move these two fields slightly inward while keeping the lane open.
 if map:GetAttribute("RTS_NavalEnabled")then
  local centralRadius=math.min(g.Size.X,g.Size.Z)*.25-.75
  for _,plot in plots do if plot:GetAttribute("RTS_CentralContested")then
   local d=Vector3.new(plot.Position.X-origin.X,0,plot.Position.Z-origin.Z)
   if d.Magnitude>centralRadius then
    local delta=d.Unit*centralRadius-d;plot.CFrame+=delta
    for _,p in plot:GetDescendants()do if p:IsA("BasePart")then p.CFrame+=delta end end
   end
  end end
 end
 for _,p in markers do p.CFrame=CFrame.new(point(p.Position))*p.CFrame.Rotation end
 for _,x in map:GetDescendants()do if x:IsA("Model")and x:GetAttribute("RTS_Cliff50")then
  x:SetAttribute("RTS_CliffWidth",x:GetAttribute("RTS_CliffWidth")*factor)
  x:SetAttribute("RTS_CliffDepth",x:GetAttribute("RTS_CliffDepth")*factor)
 end end
 for _,key in {"RTS_HomeBoundaryPoint"}do local at=map:GetAttribute(key);if typeof(at)=="Vector3"then map:SetAttribute(key,point(at))end end
 map:SetAttribute("RTS_Width",g.Size.X);map:SetAttribute("RTS_Depth",g.Size.Z)
 map:SetAttribute("RTS_PlayableSizeStuds",g.Size.X)
 map:SetAttribute("RTS_MapSize",map:GetAttribute("RTS_SoloVariant")and"Practice Valley"or"Duel Valley")
 map:SetAttribute("RTS_MapContentVersion",(map:GetAttribute("RTS_MapContentVersion")or 0)+1)
 map:SetAttribute("RTS_MapFormatVersion","10.2.51-duel-valleys")
 map:SetAttribute("RTS_DuelScale51",true);map:SetAttribute("RTS_DuelAreaMultiplier51",factor*factor)
 map:SetAttribute("RTS_RouteEvidence50","Revision50 source-layout checks; enlarged layout requires51 verification")
 map:SetAttribute("RTS_DuelLayoutNotes51","Wider connected clearings and approaches; Castle/Farm footprints and unit scale unchanged")
 return true,{Width=g.Size.X,Depth=g.Size.Z,AreaMultiplier=factor*factor,Castles=#castles,Farms=#plots}
end
function M.rebuild(original,mode,solo,C)
 local map,result=require(game.ServerStorage.RTSTerrainMapBuilder50).rebuild(original,mode,solo,C)
 -- The old builder copies metadata; its fresh geometry is still the original size.
 map:SetAttribute("RTS_DuelScale51",nil)
 local ok,reason=M.apply(map);if not ok then map:Destroy();error(reason)end
 require(game.ServerStorage.RTSMapFortificationAuthor53).apply(map)
 return map,result
end
return M

