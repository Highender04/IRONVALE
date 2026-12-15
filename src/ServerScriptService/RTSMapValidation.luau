-- Launch validation is independent of map-builder audit labels.
local Validation={}
local Flood=require(script.Parent.RTSRuntimeFlood)
local function check(map,mode,constants,options)
 options=options or{};local world=options.World or workspace
 local checklist=not(map:GetAttribute("RTS_HandAuthored55")==true and map:GetAttribute("RTS_WorkshopChecklistRequired")==false)
 local errors={};local count=constants.Match.Modes[mode] and constants.Match.Modes[mode].RequiredPlayers
 if not count then return false,{"Unsupported mode"} end
 local ground=map:FindFirstChild("Ground");local castles,spawns,farms,water,decks={},{},{},{},{}
 if not ground or not ground:IsA("BasePart") then return false,{"Ground missing"} end
 local function inside(pos,padding)
  local p=ground.CFrame:PointToObjectSpace(pos);return math.abs(p.X)<ground.Size.X/2-(padding or 0) and math.abs(p.Z)<ground.Size.Z/2-(padding or 0)
 end
 for _,o in ipairs(map:GetDescendants()) do
  local kind=o:GetAttribute("RTS_MapObjectType");local slot=o:GetAttribute("RTS_PlayerSlot")
  if kind=="Castle" and o:IsA("Model") then
   if typeof(slot)~="number" or slot<1 or slot>count or castles[slot] then table.insert(errors,"Invalid or duplicate castle slot") else castles[slot]=o end
  elseif kind=="PlayerSpawn" and o:IsA("BasePart") then
   if typeof(slot)~="number" or slot<1 or slot>count or spawns[slot] then table.insert(errors,"Invalid or duplicate spawn slot") else spawns[slot]=o end
  elseif kind=="FarmPlot" and o:IsA("BasePart") then table.insert(farms,o)
  elseif kind=="Water" and o:IsA("BasePart") then table.insert(water,o) end
  if o:IsA("BasePart") and o:GetAttribute("RTS_BridgeWalkable")==true and not o:GetAttribute("RTS_BridgeRampLength161") then
   table.insert(decks,o)
  end
 end
 for slot=1,count do
  local castle,spawn=castles[slot],spawns[slot]
  if not castle or not spawn then table.insert(errors,"P"..slot.." missing castle or spawn")
  else
   if not inside(castle:GetPivot().Position,18) or not inside(spawn.Position,5) then table.insert(errors,"P"..slot.." start outside ground") end
   if (castle:GetPivot().Position-spawn.Position).Magnitude>70 then table.insert(errors,"P"..slot.." spawn too far from castle") end
   local nearby=0;for _,f in ipairs(farms) do if (f.Position-castle:GetPivot().Position).Magnitude<110 then nearby+=1 end end
   if checklist and nearby<4 then table.insert(errors,"P"..slot.." lacks nearby farms") end
  end
 end
 local central=0
 local FarmSizes=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 for _,f in ipairs(farms)do
  if not FarmSizes.validPlot(f)then table.insert(errors,"Invalid Farm plot size")end
  local rel=ground.CFrame:PointToObjectSpace(f.Position)
  if Vector2.new(rel.X,rel.Z).Magnitude<=math.min(ground.Size.X,ground.Size.Z)*.25 and not require(game.ReplicatedStorage.RTS.RTSTerrainRules).noBuildAt(map,f.Position,FarmSizes.footprint(f,Vector3.new(12,1,12)))then central+=1 end
 end
 -- two plots on (part of) the same ground: the first Farm blocks the other, so that plot can never be built
 for i=1,#farms do for j=i+1,#farms do
  local a,b=farms[i],farms[j];local fa,fb=FarmSizes.footprint(a,Vector3.new(12,1,12)),FarmSizes.footprint(b,Vector3.new(12,1,12))
  if math.abs(a.Position.X-b.Position.X)<(fa.X+fb.X)/2 and math.abs(a.Position.Z-b.Position.Z)<(fa.Z+fb.Z)/2 then table.insert(errors,"Two Farm plots overlap")end
 end end
 if checklist and central<1 then table.insert(errors,"Missing normal Farm plot near the middle")end
 if checklist and #farms<count*4 then table.insert(errors,"Too few farm plots") end
 if map:GetAttribute("RTS_HandAuthored55")~=true and #water>0 and #decks<2 then table.insert(errors,"Water maps need two usable crossings") end
 for _,deck in ipairs(decks) do
  local width=math.min(deck.Size.X,deck.Size.Z)
  if width<12 or not inside(deck.Position,5) then table.insert(errors,"Narrow or out-of-bounds crossing") end
  local spans=false
  for _,river in ipairs(water) do
   local relative=river.CFrame:PointToObjectSpace(deck.Position)
   if river.Size.X<river.Size.Z and math.abs(relative.Z)<river.Size.Z/2 and deck.Size.X>=river.Size.X+8 then spans=true
   elseif river.Size.Z<river.Size.X and math.abs(relative.X)<river.Size.X/2 and deck.Size.Z>=river.Size.Z+8 then spans=true end
  end
  if map:GetAttribute("RTS_HandAuthored55")~=true and #water>0 and not spans then table.insert(errors,"Bridge does not span the river") end
 end
 if map:GetAttribute("RTS_HandAuthored55")==true then
  local Surface=require(game.ReplicatedStorage.RTS.RTSBuildSurface)
  local function onWater(pos)
   for _,w in water do local at=w.CFrame:PointToObjectSpace(pos)
    if math.abs(at.X)<w.Size.X/2 and math.abs(at.Z)<w.Size.Z/2 and pos.Y<=w.Position.Y+w.Size.Y/2+.05 then return true end
   end
   return false
  end
  for slot,c in castles do
   local at=c.PrimaryPart and(c.PrimaryPart.Position-Vector3.new(0,c.PrimaryPart.Size.Y/2,0))or c:GetPivot().Position
   local cf=Surface.resolve(map,CFrame.new(at)*c:GetPivot().Rotation,Vector3.new(30,1,28),{World=world})
   if not cf or onWater(at)or require(game.ReplicatedStorage.RTS.RTSTerrainRules).noBuildAt(map,at,Vector3.new(30,1,28))then table.insert(errors,"P"..slot.." Castle needs clear, level, dry ground")end
   local spawn=spawns[slot]
   if spawn and(not Surface.sample(map,spawn.Position,{World=world})or onWater(spawn.Position-Vector3.new(0,spawn.Size.Y/2,0)))then table.insert(errors,"P"..slot.." Spawn needs dry, supported ground")end
  end
  local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={map};overlap.RespectCanCollide=true
  for _,f in farms do
   local footprint=FarmSizes.footprint(f,Vector3.new(12,1,12))
   local cf,support=Surface.resolve(map,f.CFrame,footprint,{World=world})
   if cf then
    local blocked=require(game.ReplicatedStorage.RTS.RTSTerrainRules).noBuildAt(map,cf.Position,footprint)
    for _,p in world:GetPartBoundsInBox(cf*CFrame.new(0,3,0),Vector3.new(footprint.X,5.8,footprint.Z),overlap)do
     if p~=support and not Surface.belowSupport(p,cf,support)then blocked=true;break end
    end
    if blocked then table.insert(errors,"Farm plot overlaps an obstacle or cave route")end
   end
   if not cf or onWater(Vector3.new(f.Position.X,f.Position.Y-f.Size.Y/2,f.Position.Z))then table.insert(errors,"Farm plot needs a clear, level, dry footprint")end
   for _,c in castles do
    
   end
  end
  for _,deck in decks do
   local alongX=deck.Size.X>=deck.Size.Z
   local half=math.max(deck.Size.X,deck.Size.Z)/2
   local deckTop=deck.Position.Y+deck.Size.Y/2
   local rampLength=deck:GetAttribute("RTS_BridgeApproaches161") or 0
   for _,side in {-1,1}do
    local function sample(distance)
     local offset=alongX and Vector3.new(side*distance,0,0) or Vector3.new(0,0,side*distance)
     return Surface.sample(map,deck.CFrame:PointToWorldSpace(offset),{Rise=4,Drop=64,MinimumNormal=.7,World=world})
    end
    local valid=true
    if rampLength>0 then
     local previous=deckTop
     for distance=2,rampLength-1,3 do
      local hit=sample(half+distance)
      if not hit or hit.Instance.Parent~=deck.Parent or hit.Instance:GetAttribute("RTS_BridgeRampLength161")~=rampLength
       or math.abs(hit.Position.Y-previous)>1.6 or onWater(hit.Position) then valid=false;break end
      previous=hit.Position.Y
     end
     local bank=sample(half+rampLength+2)
     valid=valid and bank~=nil and not onWater(bank.Position) and math.abs(bank.Position.Y-previous)<2
    else
     local hit=sample(half+5)
     valid=hit~=nil and math.abs(hit.Position.Y-deckTop)<=3.5 and not onWater(hit.Position)
    end
    if not valid then table.insert(errors,"Bridge needs dry, connected approaches at both ends")end
   end
  end
 end
 return #errors==0,errors
end
-- Stored templates are outside Workspace's physics world. Query a private copy,
-- never move the author's saved map or expose it as the active battlefield.
function Validation.check(map,mode,constants,options)
 if not map or typeof(map)~="Instance" then return false,{"Map missing"}end
 if map:IsDescendantOf(workspace)or(options and options.World)then
  return check(map,mode,constants,options)
 end
 local world=Instance.new("WorldModel")
 world.Name="RTSMapValidationWorld"
 local ok,valid,errors=pcall(function()
  local copy=Flood.clone(map);copy.Parent=world
  world.Parent=game.ServerStorage
  return check(copy,mode,constants,{World=world})
 end)
 world:Destroy()
 if not ok then return false,{"Map validation failed: "..tostring(valid)}end
 return valid,errors
end
return Validation




