-- Additive extension of the current builder. Land-only maps remain land-only.
local B={}
local function marker(parent,name,at,color)
 local p=Instance.new("Part");p.Name=name;p.Size=Vector3.new(2.4,.12,2.4);p.CFrame=CFrame.new(at);p.Color=color;p.Material=Enum.Material.SmoothPlastic
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Shape=Enum.PartType.Cylinder;p.CFrame*=CFrame.Angles(0,0,math.pi/2);p.Size=Vector3.new(.12,2.4,2.4);p.Transparency=.35;p.Parent=parent;return p
end
-- Test the stored geometry directly: templates are not necessarily in Workspace.
local function clearBox(parts,at,size)
 for _,p in parts do
  if p.CanCollide and p.Transparency<1 and p:GetAttribute("RTS_MapObjectType")~="Water"then
   local q=p.CFrame:PointToObjectSpace(at)
   local x,y,z=p.CFrame.RightVector,p.CFrame.UpVector,p.CFrame.LookVector
   local r=Vector3.new(math.abs(x.X)*size.X+math.abs(x.Y)*size.Y+math.abs(x.Z)*size.Z,math.abs(y.X)*size.X+math.abs(y.Y)*size.Y+math.abs(y.Z)*size.Z,math.abs(z.X)*size.X+math.abs(z.Y)*size.Y+math.abs(z.Z)*size.Z)/2
   if math.abs(q.X)<p.Size.X/2+r.X and math.abs(q.Y)<p.Size.Y/2+r.Y and math.abs(q.Z)<p.Size.Z/2+r.Z then return false end
  end
 end
 return true
end
function B.refreshLandings(map)
 local sites=map:FindFirstChild("NavalSites");if not sites then return 0 end
 local water;local parts={}
 for _,p in map:GetDescendants()do if p:IsA("BasePart")then parts[#parts+1]=p;if p:GetAttribute("RTS_MapObjectType")=="Water"then water=water or p end end end
 if not water then return 0 end
 for _,p in sites:GetChildren()do if p:GetAttribute("RTS_Landing")then p:Destroy()end end
 local g=map.Ground;local floor=g.Position.Y+g.Size.Y/2;local count=0
 local used={}
 local preferences=map:GetAttribute("RTS_GameMode")=="1v1"and{.4}or{-.4,.4}
 for _,preferred in preferences do
   local candidates={};for z=-water.Size.Z/2+8,water.Size.Z/2-8,2 do candidates[#candidates+1]=z end
   table.sort(candidates,function(a,b)return math.abs(a-water.Size.Z*preferred)<math.abs(b-water.Size.Z*preferred)end)
   for _,z in candidates do
    local spaced=true;for _,prior in used do if math.abs(z-prior)<12 then spaced=false;break end end
    local pair={}
    for _,side in {-1,1}do
     local shore=Vector3.new(water.Position.X+side*(water.Size.X/2+5),floor+10.1,water.Position.Z-side*z)
     local sea=Vector3.new(water.Position.X+side*(water.Size.X/2-4),water.Position.Y+2,shore.Z)
     if not clearBox(parts,shore,Vector3.new(5,20,5))or not clearBox(parts,sea,Vector3.new(4,3.4,4))then spaced=false;break end
     pair[#pair+1]=shore
    end
    if spaced then
     for _,shore in pair do local p=marker(sites,"Landing",Vector3.new(shore.X,floor+.14,shore.Z),Color3.fromRGB(218,185,109));p:SetAttribute("RTS_Landing",true);p:SetAttribute("RTS_MapBuilderObject",true);count+=1 end
     used[#used+1]=z;break
    end
   end
  end
 map:SetAttribute("RTS_LandingCount",count);map:SetAttribute("RTS_LandingLayout48",4)
 return count
end
function B.separateApproachPlots(map)
 local g=map:FindFirstChild("Ground");local plots=map:FindFirstChild("FarmSpots");if not g or not plots then return end
 for _,p in plots:GetChildren()do
  if p:IsA("BasePart")and p:GetAttribute("RTS_CentralContested")~=true then
   local at=p.Position
   if math.abs(math.abs(at.X)-(g.Size.X/2-26))<.1 and math.abs(math.abs(at.Z)-math.min(38,g.Size.Z*.27))<.1 then
    p.CFrame=CFrame.new(math.sign(at.X)*(g.Size.X/2-9),at.Y,at.Z)*p.CFrame.Rotation
   end
  end
 end
end
function B.apply(map,C)
 if map:GetAttribute("RTS_ExpansionMap48")then
  if map:GetAttribute("RTS_NavalEnabled")and map:GetAttribute("RTS_LandingLayout48")~=4 then B.separateApproachPlots(map);B.refreshLandings(map);map:SetAttribute("RTS_MapContentVersion",(map:GetAttribute("RTS_MapContentVersion")or 0)+1)end
  return
 end
 local name=map:GetAttribute("RTS_MapName")or map.Name
 local enabled=C.Expansion.NavalMaps[map.Name]==true or C.Expansion.NavalMaps[name]==true
 map:SetAttribute("RTS_NavalEnabled",enabled);map:SetAttribute("RTS_AirEnabled",true)
 if enabled then
  local water
  for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Water"then water=p;break end end
  if not water or water.Size.X<26 then map:SetAttribute("RTS_NavalEnabled",false);return end
  local sites=Instance.new("Folder");sites.Name="NavalSites";sites.Parent=map
  local ground=map:FindFirstChild("Ground");local floor=ground.Position.Y+ground.Size.Y/2
  local decks={};for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_MapObjectType")=="Bridge"then decks[#decks+1]=p end end
  for _,deck in decks do
   deck.CFrame+=Vector3.new(0,6,0);deck:SetAttribute("RTS_BoatClearance",deck.Position.Y-deck.Size.Y/2-water.Position.Y)
   local half=deck.Size.X/2;local top=deck.Position.Y+deck.Size.Y/2;local rise=top-floor;local run=18
   local function detail(name,size,at,material,solid)
    local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=at;p.Anchored=true;p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=solid==true
    p.Material=material;p.Color=material==Enum.Material.Wood and Color3.fromRGB(107,82,57)or deck.Color;p:SetAttribute("RTS_MapBuilderObject",true);p.Parent=deck.Parent;return p
   end
   for _,side in {-1,1}do
    for _,edge in {-1,1}do
     detail("BankBridgePier",Vector3.new(2.7,rise-.8,2.7),Vector3.new(deck.Position.X+side*(half-1.7),floor+(rise-.8)/2,deck.Position.Z+edge*(deck.Size.Z/2-1.7)),Enum.Material.Limestone,true)
    end
    local z=deck.Position.Z+side*(deck.Size.Z/2-.55)
    detail("BridgeHandrail",Vector3.new(deck.Size.X-.6,.22,.22),Vector3.new(deck.Position.X,top+1.4,z),Enum.Material.Wood,false)
    for _,x in {-half+1,0,half-1}do detail("BridgeRailPost",Vector3.new(.3,1.5,.3),Vector3.new(deck.Position.X+x,top+.75,z),Enum.Material.Wood,false)end
   end
   for _,side in {-1,1}do
    local ramp=Instance.new("Part");ramp.Name="HarborBridgeApproach";ramp.Size=Vector3.new(math.sqrt(run*run+rise*rise)+.6,.7,deck.Size.Z)
    ramp.CFrame=CFrame.new(deck.Position.X+side*(half+run/2-.3),floor+rise/2-.28,deck.Position.Z)*CFrame.Angles(0,0,-side*math.atan2(rise,run))
    ramp.Anchored=true;ramp.Material=deck.Material;ramp.MaterialVariant=deck.MaterialVariant;ramp.Color=deck.Color;ramp.CanCollide=true;ramp.CanTouch=false
    ramp:SetAttribute("RTS_WalkSurface",true);ramp:SetAttribute("RTS_NoBuild",true);ramp:SetAttribute("RTS_MapObjectType","Ramp");ramp:SetAttribute("RTS_MapBuilderObject",true);ramp.Parent=deck.Parent
   end
  end
  -- Raised approaches occupy former low-bank fields on compact maps. Keep both
  -- sides symmetric and move only affected starting plots behind those approaches.
  local plots=map:FindFirstChild("FarmSpots")
  for _,spot in plots and plots:GetChildren()or{}do if spot:IsA("BasePart")then
   local blocked=false
   for _,deck in decks do
    local dx=math.abs(spot.Position.X-deck.Position.X);local dz=math.abs(spot.Position.Z-deck.Position.Z)
    if dx>deck.Size.X/2-4.5 and dx<deck.Size.X/2+18+4.5 and dz<deck.Size.Z/2+4.5 then blocked=true;break end
   end
   if blocked then
    local at=spot.Position;local x=math.sign(at.X)*(ground.Size.X/2-9);local z=math.sign(at.Z)*math.min(38,ground.Size.Z*.27)
    spot.CFrame=CFrame.new(x,at.Y,z)*spot.CFrame.Rotation
   end
  end end
  for _,fraction in {-.4,0,.4}do for _,side in {-1,1}do
   local at=water.CFrame:PointToWorldSpace(Vector3.new(side*4,water.Size.Y/2+.2,water.Size.Z*fraction))
   local spot=marker(sites,"FishingShoal",at,Color3.fromRGB(115,181,189));spot:SetAttribute("RTS_FishingSpot",true);spot:SetAttribute("RTS_MapBuilderObject",true)
  end end
  B.refreshLandings(map)
  map:SetAttribute("RTS_FishingSpotCount",6)
  map:SetAttribute("RTS_NavalDescription","Raised crossings, six contested fishing shoals and marked ferry landings. River Docks require clear supported banks.")
 end
 map:SetAttribute("RTS_ExpansionMap48",true)
 map:SetAttribute("RTS_MapContentVersion",(map:GetAttribute("RTS_MapContentVersion")or 0)+1)
end
return B
