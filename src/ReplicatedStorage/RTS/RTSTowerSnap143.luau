-- Magnetic edge placement, independent of grid snapping. Only static scenery and allies are consulted.
local Snap={}
local P=require(script.Parent.RTSPlacementGeometry130)
local Trees=require(script.Parent.RTSConstructionTrees156)
local Surface=require(script.Parent.RTSBuildSurface)
local C=require(script.Parent.Constants)
local V=Vector3.new
local function extent(cf,size,n)
 return (math.abs(cf.RightVector:Dot(n))*size.X+math.abs(cf.UpVector:Dot(n))*size.Y+math.abs(cf.LookVector:Dot(n))*size.Z)/2
end
local function friendly(m,team,owner)
 return owner~=nil and m:GetAttribute("RTS_OwnerUserId")==owner or(team or 0)>0 and m:GetAttribute("RTS_TeamId")==team
end
local function vegetation(p,map)
 local m=p
 while m and m~=map do
  if m:GetAttribute("RTS_TreeArt73")or m:GetAttribute("RTS_TreeSpecies73")then return true end
  local n=m.Name:lower()
  if n:find("tree",1,true)or n:find("trunk",1,true)or n:find("bush",1,true)or n:find("foliage",1,true)then return true end
  m=m.Parent
 end
 return false
end
local function building(p,world)
 local m=p.Parent
 while m and m~=world do
  if m:IsA("Model")and m:GetAttribute("RTS_BuildingType")then return m end
  m=m.Parent
 end
end
local function scope(map,structures,team,owner)
 local included={map}
 for _,root in structures or{}do if root then
  for _,m in root:GetChildren()do
   if m:IsA("Model")and m:GetAttribute("RTS_BuildingType")and friendly(m,team,owner)then included[#included+1]=m end
  end
 end end
 return included
end
local function eligible(p,map,world,team,owner,baseY)
 if not p:IsA("BasePart")or not p.Anchored or p:GetAttribute("RTS_PlacementQuery143")then return false end
 local b=building(p,world)
 if b then if not friendly(b,team,owner)or not P.blocks(p,team,owner)then return false end
 elseif not p:IsDescendantOf(map)or not p.CanCollide or Trees.root(map,p) or vegetation(p,map)then return false end
 if p.Name=="Border"or p.Name=="Ground"or p:GetAttribute("RTS_MapObjectType")=="Water"or p:GetAttribute("RTS_BridgeWalkable")then return false end
 return p.Position.Y+extent(p.CFrame,p.Size,V(0,1,0))>baseY+.12
end
function Snap.snap(map,cf,size,kind,team,structures,owner,world)
 kind=kind or"WallTower";world=world or workspace
 if not map or not P.isTower(kind)or not P.spec(kind,team)then return cf,false end
 local distance=C.TerrainControls.CliffSnapDistance;local gap=C.TerrainControls.CliffSnapGap
 local box,body=P.box(kind,team,cf,size)
 local allowed=scope(map,structures,team,owner)
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances=allowed;overlap.MaxParts=128
 local nearby=world:GetPartBoundsInBox(box,body+V(distance*2,0,distance*2),overlap)
 local parts={};for _,p in nearby do if eligible(p,map,world,team,owner,cf.Y)then parts[#parts+1]=p end end
 if #parts==0 then return cf,false end
 local proposals={}
 for _,p in parts do
  for _,axis in{p.CFrame.RightVector,p.CFrame.LookVector}do
   local n=V(axis.X,0,axis.Z)
   if n.Magnitude<.9 then continue end;n=n.Unit
   local tangent=V(-n.Z,0,n.X);local offset=box.Position-p.Position
   if math.abs(offset:Dot(tangent))>extent(p.CFrame,p.Size,tangent)+extent(box,body,tangent)+.05 then continue end
   local separation=extent(p.CFrame,p.Size,n)+extent(box,body,n)+gap
   for _,sign in{-1,1}do
    local normal=n*sign;local move=separation-offset:Dot(normal)
    if math.abs(move)<=distance+.001 then
     proposals[#proposals+1]={Part=p,Normal=normal,CF=cf+normal*move,Score=math.abs(move),Key=p:GetFullName()..tostring(p.Position)..tostring(normal)}
    end
   end
  end
 end
 table.sort(proposals,function(a,b)if math.abs(a.Score-b.Score)>.00001 then return a.Score<b.Score end;return a.Key<b.Key end)
 local best,bestScore=nil,distance+.001
 local precise=OverlapParams.new();precise.FilterType=Enum.RaycastFilterType.Include;precise.FilterDescendantsInstances=allowed
 for i=1,math.min(8,#proposals)do
  local proposal=proposals[i]
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={proposal.Part}
  local castBox=P.box(kind,team,proposal.CF,size)
  local hit=world:Blockcast(castBox,body,-proposal.Normal*(distance*2+gap),ray)
  if hit then
   local candidate=proposal.CF-proposal.Normal*math.max(0,hit.Distance-gap)
   local score=(candidate.Position-cf.Position).Magnitude
   if score<=distance+.001 and score<bestScore then
    local blocked=false
    for _,p in P.parts(kind,team,candidate,size,precise,world)do
     if not Surface.belowSupport(p,candidate,proposal.Part)and p.Name~="Ground"and p:GetAttribute("RTS_MapObjectType")~="Road"and not Trees.root(map,p) and P.blocks(p,team,owner)then blocked=true;break end
    end
    if not blocked and not P.noBuild(map,kind,team,candidate,size)and P.resolve(map,kind,team,candidate,size,{World=world})then best,bestScore=candidate,score end
   end
  end
 end
 return best or cf,best~=nil
end
return Snap
