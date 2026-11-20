-- Authoring diagnostics. Layout checks are not proof of live army navigation or balance.
local A={}
local V=Vector3.new
local function pos(o)return o:IsA("Model")and o:GetPivot().Position or o.Position end
function A.check(m,base)
 local audit={Ready=false,Errors={},Warnings={},Issues={},Players={}}
 local seen={};local count=m:GetAttribute("RTS_GameMode")=="3v3"and 6 or m:GetAttribute("RTS_GameMode")=="2v2"and 4 or 2
 local castles,spawns,farms,water={},{},{},{}
 for _,o in m:GetDescendants()do
  local kind=o:GetAttribute("RTS_MapObjectType");local slot=o:GetAttribute("RTS_PlayerSlot")
  if kind=="Castle"and o:IsA("Model")then castles[slot or 0]=o
  elseif kind=="PlayerSpawn"and o:IsA("BasePart")then spawns[slot or 0]=o
  elseif kind=="FarmPlot"and o:IsA("BasePart")then farms[#farms+1]=o
  elseif kind=="Water"and o:IsA("BasePart")then water[#water+1]=o end
 end
 local function issue(severity,message,target)
  local key=severity..message..tostring(target)
  if seen[key]then return end;seen[key]=true
  audit[severity=="Error"and"Errors"or"Warnings"][#audit[severity=="Error"and"Errors"or"Warnings"]+1]=message
  audit.Issues[#audit.Issues+1]={Severity=severity,Message=message,Target=target}
 end
 for _,message in base.Errors do local p=tonumber(message:match("P(%d+)"));issue("Error",message,p and(castles[p]or spawns[p])or nil)end
 for _,message in base.Warnings do issue("Warning",message,nil)end
 local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
 if Surface.invalidate then Surface.invalidate(m)end
 local Terrain=require(game.ReplicatedStorage.RTS.RTSTerrainRules)
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={m};overlap.RespectCanCollide=true
 local function inside(p,pad)local r=m.Ground.CFrame:PointToObjectSpace(p);return math.abs(r.X)<=m.Ground.Size.X/2-pad and math.abs(r.Z)<=m.Ground.Size.Z/2-pad end
 local totals,distances={},{}
 for slot=1,count do totals[slot]=0;distances[slot]=0 end
 local FarmSizes=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 for i,f in farms do
  local footprint=FarmSizes.footprint(f,V(12,1,12))
  if not FarmSizes.validPlot(f)then issue("Error","Invalid Farm plot size. Choose Small, Medium or Normal in the Farm plot controls.",f)end
  if not inside(f.Position,math.max(f.Size.X,f.Size.Z)/2+.2)then issue("Error","Farm plot footprint extends past the map edge.",f)end
  local cf,support=Surface.resolve(m,f.CFrame,footprint)
  local blocked=not cf or not require(script.Parent.RTSMapEditor57).dryFootprint(m,f.CFrame,V(f.Size.X,1,f.Size.Z))
  if cf then
   blocked=blocked or Terrain.noBuildAt(m,cf.Position,footprint)
   for _,p in workspace:GetPartBoundsInBox(cf*CFrame.new(0,3,0),V(footprint.X,5.8,footprint.Z),overlap)do if p~=support and not Surface.belowSupport(p,cf,support)then blocked=true;break end end
  end
  if blocked then issue("Error","This Farm needs a level, clear, buildable footprint. Move it or clear the obstacle.",f)end
  for j=i+1,#farms do if FarmSizes.tooClose(f.CFrame,f.Size,farms[j].CFrame,farms[j].Size,1)then issue("Error","These Farm plots overlap. Leave a clear one-stud work gap.",f);break end end
  do
   -- Starting-resource fairness uses location; labels never grant access rights.
   local nearest,distance
   for slot=1,count do if castles[slot]then
    local d=(pos(castles[slot])-f.Position).Magnitude
    if d<=110 and(not distance or d<distance)then nearest=slot;distance=d end
   end end
   if nearest then totals[nearest]+=1;distances[nearest]+=distance end
  end
 end
 for slot=1,count do
  local n=totals[slot]
  audit.Players[#audit.Players+1]={Slot=slot,HomeFarms=n,MeanDistance=n>0 and math.round(distances[slot]/n)or 0}
  if n<4 then issue("Error","P"..slot.." needs at least 4 nearby neutral Farm plots; currently "..n..".",castles[slot])
  elseif n>6 then issue("Warning","P"..slot.." has "..n.." nearby plots; the intended starting range is 4–6.",castles[slot])end
  local spawn=spawns[slot]
  if spawn then
   local floor=Surface.sample(m,spawn.Position)
   if floor then for _,p in workspace:GetPartBoundsInBox(CFrame.new(floor.Position+V(0,2.8,0)),V(4.4,4.8,4.4),overlap)do
    if p~=floor.Instance and not Surface.belowSupport(p,CFrame.new(floor.Position),floor.Instance)then issue("Error","P"..slot.." spawn is blocked by scenery. Leave room for the player and troops.",spawn);break end
   end end
  end
 end
 local low,high=math.huge,0
 for slot=1,count do if totals[slot]>0 then local d=distances[slot]/totals[slot];low=math.min(low,d);high=math.max(high,d)end end
 if low<math.huge and high>low*1.35+8 then issue("Warning","Starting Farm distances differ substantially. Check fairness from both teams.",nil)end
 if #water>0 and m:GetAttribute("RTS_NavalEnabled")~=true then issue("Warning","Water exists but boats are disabled. Use Terrain → Boats: Auto if this should be a naval map.",water[1])end
 if #water==0 and m:GetAttribute("RTS_NavalEnabled")==true then issue("Error","Naval access is enabled without any water.",nil)end
 for _,site in (m:FindFirstChild("NavalSites")and m.NavalSites:GetChildren()or{})do if site:IsA("BasePart")and site:GetAttribute("RTS_FishingSpot")then
  local found=require(script.Parent.RTSMapEditor57).openWater(m,site.Position-Vector3.new(0,.3,0),4)
  if not found then issue("Error","Fishing marker needs open water, away from the bank.",site)end
 end end
 local tiles=m:FindFirstChild("TerrainTiles")
 if tiles then
  for _,cell in tiles:GetChildren()do if cell:IsA("BasePart")and cell:GetAttribute("RTS_EditorCell")and cell:GetAttribute("RTS_MapObjectType")=="Ground"then
   local x,z=cell.Name:match("^Cell_(-?%d+)_(-?%d+)$")
   if x then for _,d in {{1,0},{0,1}}do local other=tiles:FindFirstChild("Cell_"..(tonumber(x)+d[1]).."_"..(tonumber(z)+d[2]))
    if other and other:GetAttribute("RTS_MapObjectType")=="Ground"and math.abs((cell.Position.Y+cell.Size.Y/2)-(other.Position.Y+other.Size.Y/2))>1.5 then
     issue("Warning","Ground has a sharp step here. Use a two-point Ramp where troops should climb.",cell);break
    end
   end end
   if #audit.Warnings>24 then break end
  end end
 end
 audit.Ready=#audit.Errors==0
 return audit
end
return A
