-- Offline natural-front authoring. Maps are saved assets, never randomized during matches.
local Fronts={}
local SS=game.ServerStorage
local Materials=require(game.ReplicatedStorage.RTS.RTSMaterials)
local Designs=require(SS.RTSLivingMapBuilder34).Designs
local function rect(p,cf,pad)
 local v=cf:PointToObjectSpace(p.Position);local s=p.Size/2
 return math.abs(v.X)<s.X+pad and math.abs(v.Z)<s.Z+pad
end
function Fronts.apply(name)
 local map=assert(SS.RTSMaps:FindFirstChild(name))
 assert(SS.RTSBackups.Before_NaturalDefences_10_2_34.Maps:FindFirstChild(name),"Back up maps first")
 local g=map.Ground;local origin=g.CFrame*CFrame.new(0,g.Size.Y/2,0);local d=Designs[name]
 local landscape=map.Static.LivingLandscape34
 local old=landscape:FindFirstChild("NaturalDefences");if old then old:Destroy()end
 local group=Instance.new("Folder");group.Name="NaturalDefences";group.Parent=landscape
 local fields,roots={},{};local river=0;local made={};local moved=0
 for _,o in map:GetDescendants()do
  local kind=o:GetAttribute("RTS_MapObjectType")
  if kind=="FarmPlot"and o:IsA("BasePart")then table.insert(fields,o)
  elseif kind=="Castle"and o:IsA("Model")then table.insert(roots,origin:PointToObjectSpace(o:GetPivot().Position))
  elseif kind=="Water"and o:IsA("BasePart")then river=math.max(river,o.Size.X/2)end
 end
 -- Flush stone bridge aprons to their deck: no raised step across a narrow entrance.
 local decks={}
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_BridgeWalkable")then table.insert(decks,p)end end
 for _,p in map:GetDescendants()do if p:IsA("BasePart")and p.Name=="StoneAbutment"then
  local nearest,best
  for _,deck in decks do local n=(deck.Position-p.Position).Magnitude;if not best or n<best then nearest,best=deck,n end end
  if nearest then
   local deckTop=nearest.Position.Y+nearest.Size.Y/2
   local top=p.Position.Y+p.Size.Y/2
   if top>deckTop then p.CFrame+=Vector3.new(0,deckTop-top-.03,0)end
  end
 end end
 local rockColor=Color3.fromRGB(140,149,143)
 local sample=landscape.ClimbableRidges:FindFirstChild("TunnelWall",true)or landscape.ClimbableRidges:FindFirstChild("BluffCore",true)
 if sample then rockColor=sample.Color end
 local height=math.max(22,d.Height+8);local large=g.Size.X>600
 -- Rearward ridges connect allied bases without obstructing the new frontal passes.
 if #roots>2 then
  for _,hill in landscape.ClimbableRidges:GetChildren()do if hill:IsA("Model")then
   local p=origin:PointToObjectSpace(hill:GetPivot().Position)
   if math.abs(p.X)>25 then
    local target=g.Size.X/2-33-d.Height*2.5-18
    local delta=origin:VectorToWorldSpace(Vector3.new(math.sign(p.X)*target-p.X,0,0))
    hill:PivotTo(hill:GetPivot()+delta)
   end
  end end
 end
 local width=large and 52 or 46
 local length=large and(132+(d.Route%3)*4)or(132+(d.Route%4)*6)
 local function piece(parent,name,size,cf,material,color,collide)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=origin*cf;p.Anchored=true;p.Material=material;p.Color=color
  p.CanCollide=collide;p.CanQuery=collide;p.CanTouch=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p:SetAttribute("RTS_NaturalBarrier",true);p:SetAttribute("RTS_NoBuild",true)
  if collide then p:SetAttribute("RTS_BlocksGroundUnits",true)end
  Materials.apply(p,"Map");p.Parent=parent;return p
 end
 -- Overlapping convex slabs make a continuous, visible cliff with no invisible collision wall.
 local function mass(x,z,w,len,h,style)
  local m=Instance.new("Model");m.Name=style or"BrokenEscarpment";m:SetAttribute("RTS_MapObjectType","NaturalBarrier");m.Parent=group
  local side=x<0 and-1 or 1
  local count=math.max(3,math.ceil(len/24))
  for i=1,count do
   local t=(i-.5)/count;local zz=z-len/2+t*len
   local bend=math.sin(t*math.pi)*8*side+side*(d.Route%2==0 and 1 or-1)*math.sin(t*math.pi*2)*5
   local hh=h-7+7*math.sin(t*math.pi)+2*math.sin(i*1.8)
   local ww=w*(.65+.35*math.sin(t*math.pi))
   local cf=CFrame.new(x+bend,hh/2,zz)*CFrame.Angles(0,side*.18*math.sin(i),0)
   local core=piece(m,"SheerRockFace",Vector3.new(ww,hh,len/count+8),cf,Enum.Material.Slate,rockColor:Lerp(Color3.new(.8,.8,.75),.04*(i%3)),true)
   local cap=piece(m,"BrokenGrassCap",Vector3.new(ww-2,1.1,len/count+6),cf*CFrame.new(0,hh/2+.4,0),g.Material,g.Color,false)
   piece(m,"RockButtress",Vector3.new(ww+8,hh*.55,len/count*.72),cf*CFrame.new(side*3,-hh*.225,0)*CFrame.Angles(0,-side*.16,0),Enum.Material.Slate,rockColor,true)
   -- High fractured ledges cannot act as walkable stairs.
   for _,s in {-1,1}do
    piece(m,"FracturedLedge",Vector3.new(5,4,len/count*.65),cf*CFrame.new(s*(ww/2+.7),hh*.12,0)*CFrame.Angles(0,s*.13,.1*s),Enum.Material.Slate,rockColor,false)
   end
  end
  table.insert(made,{X=x,Z=z,W=w+26,L=len+8,Model=m})
  return m
 end
 for _,root in roots do
  local side=root.X<0 and-1 or 1
  local x=side*math.max(river+48,math.abs(root.X)*.51)
  mass(x,root.Z,width,length,height,({"ShelteringScarp","HookedHeadland","SplitStoneRidge","WoodedRampart"})[d.Route%4+1])
 end
 -- Long diagonal attacks in the six-player maps meet offset forward spurs.
 -- These leave the river mouths and the central tunnel clear.
 if large then
  for _,side in {-1,1}do
   for _,zsign in {-1,1}do
    mass(side*math.max(river+44,80),zsign*(72+d.Route%3*3),26,62,height-4,"ForwardRockSpur")
   end
  end
 end
 -- Only fields touched by a new scarp move. Mirror X, keep their slot/count/costs.
 for _,p in fields do
  local localP=origin:PointToObjectSpace(p.Position);local original=localP
  for _,r in made do
   if math.abs(localP.X-r.X)<r.W/2+15 and math.abs(localP.Z-r.Z)<r.L/2+15 then
    local side=localP.X<0 and-1 or 1
    local home=math.abs(localP.X)>math.abs(roots[1].X)-70
    local nx=home and(math.abs(r.X)+r.W/2+22)or math.max(river+20,math.abs(r.X)-r.W/2-24)
    localP=Vector3.new(side*nx,localP.Y,localP.Z)
   end
  end
  if (localP-original).Magnitude>.1 then p.CFrame=origin*CFrame.new(localP)*p.CFrame.Rotation;moved+=1 end
 end
 -- Remove decoration and painted tracks inside new solid footprints.
 local function touches(position,pad)
  local v=origin:PointToObjectSpace(position)
  for _,r in made do if math.abs(v.X-r.X)<r.W/2+pad and math.abs(v.Z-r.Z)<r.L/2+pad then return true end end
  return false
 end
 local forest=landscape:FindFirstChild("Woodlands")
 if forest then for _,tree in forest:GetChildren()do if tree:IsA("Model")and touches((tree:FindFirstChild("Trunk")and tree.Trunk.Position or tree:GetPivot().Position),14)then tree:Destroy()end end end
 if forest then for _,tree in forest:GetChildren()do if tree:IsA("Model")then
  local pos=(tree:FindFirstChild("Trunk")and tree.Trunk.Position or tree:GetPivot().Position)
  for _,p in fields do if Vector2.new(pos.X-p.Position.X,pos.Z-p.Position.Z).Magnitude<23 then tree:Destroy();break end end
 end end end
 for _,f in {landscape:FindFirstChild("WindingTracks"),landscape:FindFirstChild("Understory")}do if f then
  for _,p in f:GetChildren()do if p:IsA("BasePart")and touches(p.Position,5)then p:Destroy()end end
 end end
 -- Tangent wall lines on level ground; players can fortify either end or defend deeper.
 -- Markers are authoring metadata, not enforced wall locations or extra UI.
 local gaps=Instance.new("Folder");gaps.Name="DefensiveClearings";gaps.Parent=group
 local gapCount=0
 for _,r in made do
  if r.Model.Name~="ForwardRockSpur"then
   for _,s in {-1,1}do
    local x,z=r.X,r.Z+s*(r.L/2+21)
    local clear=true
    for _,p in fields do local a=origin:PointToObjectSpace(p.Position);if Vector2.new(a.X-x,a.Z-z).Magnitude<20 then clear=false end end
    for _,zone in landscape:GetDescendants()do if zone:IsA("BasePart")and zone:GetAttribute("RTS_CaveZone")and rect(zone,origin*CFrame.new(x,0,z),18)then clear=false end end
    if clear then
     local p=piece(gaps,"WallClearing",Vector3.new(28,.1,28),CFrame.new(x,.12,z),Enum.Material.Ground,g.Color,false)
     p.Transparency=1;p:SetAttribute("RTS_NoBuild",nil);p:SetAttribute("RTS_DefensiveClearing",true);gapCount+=1
     for _,tree in forest and forest:GetChildren()or{}do if tree:IsA("Model")then local a=origin:PointToObjectSpace((tree:FindFirstChild("Trunk")and tree.Trunk.Position or tree:GetPivot().Position));if Vector2.new(a.X-x,a.Z-z).Magnitude<22 then tree:Destroy()end end end
    end
   end
  end
 end
 map:SetAttribute("RTS_ForestTrees",forest and #forest:GetChildren()or 0)
 map:SetAttribute("RTS_TerrainHeight",math.max(height,map:GetAttribute("RTS_TerrainHeight")or 0))
 map:SetAttribute("RTS_NaturalDefences",1);map:SetAttribute("RTS_DefensiveClearings",gapCount);map:SetAttribute("RTS_Escarpments",#made)
 map:SetAttribute("RTS_Description",d.Story.." Sheer broken scarps shelter the castles; choose an end to fortify and watch the alternate approach.")
 map:SetAttribute("RTS_TacticalIdentity",map:GetAttribute("RTS_Description"))
 map:SetAttribute("RTS_MapFormatVersion","10.2.34-defences");map:SetAttribute("RTS_LaunchReady",false);map:SetAttribute("RTS_AuditErrorCount",1)
 task.wait()
 return{Name=name,Scarps=#made,WallClearings=gapCount,MovedFields=moved}
end
return Fronts