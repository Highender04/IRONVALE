local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- pass189: stud-voxel units. Each library piece carries RTS_StudKey189 (anchor) + RTS_StudOffset189 (CFrame from that
-- anchor), calibrated once against a reference rig. At runtime every piece is placed at anchor*offset and welded, so
-- foot units, seated riders and horses all follow RTSUnitMotion's procedural solver. Cosmetic only; gameplay bodies
-- stay on Constants.ModelDimensions99 (RTSModelFit99.unit). Server-side: the library is in ServerStorage.
local Art={}
local coats={Bay=Color3.fromRGB(122,74,40),Dun=Color3.fromRGB(196,164,116),Chestnut=Color3.fromRGB(150,82,46),Grey=Color3.fromRGB(150,150,146),Black=Color3.fromRGB(48,40,36)}
local function library()local ss=game:FindFirstChild("ServerStorage");return ss and ss:FindFirstChild("RTSStudUnits189")end
-- Same saturated pair as the ground discs (visual audit fix 4): the old muted shades read as grey at RTS zoom.
local function teamColour(team)return TC.pick(team,Color3.fromRGB(45,110,210),Color3.fromRGB(200,50,45))end
function Art.rigMap(model)
 local map={}
 for _,d in model:GetDescendants()do
  if d:IsA("Motor6D")and d.Part1 then map[d.Name]=d.Part1 end
 end
 for _,n in {"Pelvis","Torso","Head","LUpperArm","RUpperArm","LForearm","RForearm","LHand","RHand","LThigh","RThigh","LShin","RShin","LFoot","RFoot"}do
  local p=model:FindFirstChild(n,true);if p and p:IsA("BasePart")then map[n]=p end
 end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.Name:match("^Crew%d+_")then map[p.Name]=p end end -- siege crews
 return map
end
local function mount(model,source,map,team,coat,prefix)
 local actor=source:Clone()
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  local key,off=p:GetAttribute("RTS_StudKey189"),p:GetAttribute("RTS_StudOffset189")
  local anchor=key and map[(prefix or "")..key]
  if not anchor or typeof(off)~="CFrame"then actor:Destroy();return nil end
  p.CFrame=anchor.CFrame*off
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
  if p.Name:find("_TeamCloth",1,true)then p.Color=teamColour(team)end
  if p.Name:find("_Coat",1,true)then p.Color=coat end
  local w=Instance.new("WeldConstraint");w.Part0=anchor;w.Part1=p;w.Parent=p
 end end
 return actor
end
-- Kite/tower kits: the stud shield is baked into the LForearm piece (its _TeamCloth is the face), and its calibration
-- left it ~100° off, edge-on to the enemy. Seat the face exactly on the rig's own Shield (held by LHand).
function Art.seatShield(model,rider,map)
 local face,arm,shield=rider:FindFirstChild("LForearm_TeamCloth"),rider:FindFirstChild("LForearm"),model:FindFirstChild("Shield")
 local hand=map.LHand
 if not(face and arm and hand and shield and shield:IsA("BasePart"))then return false end
 local move=shield.CFrame*face.CFrame:Inverse()
 local pieces={arm,face}
 for _,p in rider:GetChildren()do if p:IsA("BasePart")and p.Name:match("^LForearm_Mirror")then pieces[#pieces+1]=p end end -- Mirror Guard frame, glass, crystals
 for _,p in pieces do
  for _,w in p:GetChildren()do if w:IsA("WeldConstraint")then w:Destroy()end end
  p.CFrame=move*p.CFrame
  local w=Instance.new("WeldConstraint");w.Part0=hand;w.Part1=p;w.Parent=p
 end
 return true
end
-- Ships and flyers keep their native rig (vessel bob, flyer root); stud art is laid over it after it is built.
local overlayKinds={Gryphon="Artist93_Flyer",Wyvern="Artist93_Flyer",FishingBoat="Artist93_Vessel",WorkBoat="Artist93_Vessel",FireShip="Artist93_Vessel",RiverScout="Artist93_Vessel",Ferry="Artist93_Vessel",
 ArrowGalley="Artist93_Vessel",FireBarge="Artist93_Vessel",PatrolShip="Artist93_Vessel",Destroyer="Artist93_Vessel",Cruiser="Artist93_Vessel",
 Battleship="Artist93_Vessel",AdmiralShip="Artist93_Vessel"}
Art.OverlayKinds=overlayKinds
function Art.unit(model,kind,team)
 if overlayKinds[kind]then return false end
 if model:FindFirstChild("StudUnit189")then return true end
 local lib=library();local source=lib and lib:FindFirstChild("StudVoxel_"..kind)
 local root=model.PrimaryPart
 if not source or not root then return false end
 local role=require(script.Parent.RTSUnitArt).Roles[kind]or{}
 local horse=role.Mounted and lib:FindFirstChild("StudVoxel_Horse")
 if role.Mounted and not horse then return false end
 local map=Art.rigMap(model)
 local rider=mount(model,source,map,team or 1)
 if not rider then return false end
 rider.Name="StudUnit189"
 if role.Shield=="Kite"or role.Shield=="Tower"then Art.seatShield(model,rider,map)end -- round-shield kits wear team cloth there instead
 local steed
 local crews={}
 if role.Siege then -- pass189: siege machine + its crew (crew pieces are keyed without the CrewN_ prefix)
  local crewSource=lib:FindFirstChild("StudVoxel_SiegeCrewMini")
  for i=1,4 do if map["Crew"..i.."_Pelvis"]then
   local c=crewSource and mount(model,crewSource,map,team or 1,nil,"Crew"..i.."_")
   if not c then rider:Destroy();for _,o in crews do o:Destroy()end;return false end
   c.Name="StudCrew189_"..i;crews[#crews+1]=c
  end end
 end
 if horse then
  steed=mount(model,horse,map,team or 1,coats[role.Coat or"Bay"]or coats.Bay)
  if not steed then rider:Destroy();return false end
  steed.Name="StudHorse189"
 end
 local function ours(p)if p:IsDescendantOf(rider)or(steed and p:IsDescendantOf(steed))then return true end;for _,c in crews do if p:IsDescendantOf(c)then return true end end;return false end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p~=root and not ours(p)then
  p:SetAttribute("RTS_StudHidden189",true);p.Transparency=1
 end end
 rider.Parent=model;if steed then steed.Parent=rider end;for _,c in crews do c.Parent=rider end
 return true
end
local function joint(name,p0,p1,pivot)
 for _,w in p1:GetChildren()do if w:IsA("WeldConstraint")then w:Destroy()end end
 local j=Instance.new("Motor6D");j.Name=name;j.Part0=p0;j.Part1=p1;j.C0=p0.CFrame:ToObjectSpace(pivot);j.C1=p1.CFrame:ToObjectSpace(pivot);j.Parent=p1
 return j
end
local function edge(body,p,axis,inner)-- body-space bounding extent of p along axis, nearest/farthest from body centre
 local cf=body.CFrame:ToObjectSpace(p.CFrame);local h=p.Size/2;local lo,hi=math.huge,-math.huge
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=(cf*Vector3.new(x*h.X,y*h.Y,z*h.Z))[axis];lo=math.min(lo,q);hi=math.max(hi,q)end end end
 return lo,hi
end
function Art.overlay(model,kind,team)
 local anchorName=overlayKinds[kind];if not anchorName or model:FindFirstChild("StudUnit189")then return false end
 local lib=library();local source=lib and lib:FindFirstChild("StudVoxel_"..kind);if not source or not model.PrimaryPart then return false end
 local map=Art.rigMap(model)
 local actor=mount(model,source,map,team or 1);if not actor then return false end
 actor.Name="StudUnit189"
 local body=actor:FindFirstChild("StudBody")
 if anchorName=="Artist93_Flyer"and body then
  local anchor=map[anchorName]
  -- Named for RTSArtistMotion93: "Artist93_Vessel" gets the hover bob, LWing*/RWing* parts flap, Tail* sways.
  joint("Artist93_Vessel",anchor,body,CFrame.new(body.Position)*body.CFrame.Rotation)
  for _,side in {"L","R"}do
   local w1,w2=actor:FindFirstChild(side.."Wing1"),actor:FindFirstChild(side.."Wing2")
   if w1 then local lo,hi=edge(body,w1,"X");local x=side=="L"and hi or lo;local c=body.CFrame:PointToObjectSpace(w1.Position)
    joint("Artist93_Stud"..side.."Wing1",body,w1,body.CFrame*CFrame.new(x,c.Y,c.Z))end
   if w1 and w2 then local lo,hi=edge(body,w2,"X");local x=side=="L"and hi or lo;local c=body.CFrame:PointToObjectSpace(w2.Position)
    joint("Artist93_Stud"..side.."Wing2",w1,w2,body.CFrame*CFrame.new(x,c.Y,c.Z))end
  end
  local tail=actor:FindFirstChild("Tail1")
  if tail then local lo=edge(body,tail,"Z");local c=body.CFrame:PointToObjectSpace(tail.Position);joint("Artist93_StudTail",body,tail,body.CFrame*CFrame.new(c.X,c.Y,lo))end
  for _,p in actor:GetChildren()do if p:IsA("BasePart")then local base=p.Name:match("^(.-)_TeamCloth$")
   local owner=base and actor:FindFirstChild(base)
   if owner and owner~=p then for _,w in p:GetChildren()do if w:IsA("WeldConstraint")then w.Part0=owner end end end
  end end
 end
 local root=model.PrimaryPart
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p~=root and not p:IsDescendantOf(actor)then
  p:SetAttribute("RTS_StudHidden189",true);p.Transparency=1
 end end
 actor.Parent=model
 return true
end
-- Edit-time: fit a ship/flyer stud model to the native art's visible bounds, keyed to its vessel/flyer joint.
function Art.calibrateFit(actor,refModel,anchorName,ship)
 local map=Art.rigMap(refModel);local anchor=map[anchorName];local root=refModel.PrimaryPart
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),-Vector3.new(math.huge,math.huge,math.huge)
 for _,p in refModel:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.98 and p~=root then
  local cf=root.CFrame:ToObjectSpace(p.CFrame);local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=cf*Vector3.new(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
 end end
 local cf,size=actor:GetBoundingBox()
 actor.WorldPivot=CFrame.new(cf.Position)
 actor:ScaleTo(actor:GetScale()*(hi.Z-lo.Z)/size.Z)
 cf,size=actor:GetBoundingBox();actor.WorldPivot=CFrame.new(cf.Position)
 local y=ship and lo.Y+size.Y/2 or(lo.Y+hi.Y)/2
 actor:PivotTo(root.CFrame.Rotation+root.CFrame*Vector3.new((lo.X+hi.X)/2,y,(lo.Z+hi.Z)/2))
 local n=0
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then p:SetAttribute("RTS_StudKey189",anchorName);p:SetAttribute("RTS_StudOffset189",anchor.CFrame:ToObjectSpace(p.CFrame));n+=1 end end
 return n,(hi.Z-lo.Z)/size.Z
end
-- Edit-time: record each piece's anchor + offset against a reference rig (see ServerStorage.StudUnitImport189).
function Art.calibrate(actor,refModel,keyOf,scaleFrom,scaleTo,alignPiece,alignAnchor)
 local map=Art.rigMap(refModel)
 local a,b=actor:FindFirstChild(scaleFrom[1]),actor:FindFirstChild(scaleFrom[2])
 local want=(map[scaleTo[1]].Position-map[scaleTo[2]].Position).Magnitude
 local have=(a.Position-b.Position).Magnitude
 local ap=actor:FindFirstChild(alignPiece)
 actor.WorldPivot=CFrame.new(ap.Position)
 actor:ScaleTo(actor:GetScale()*want/have)
 actor:PivotTo(refModel.PrimaryPart.CFrame.Rotation+map[alignAnchor].Position)
 local n=0
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  local key=keyOf(p.Name);local anchor=key and map[key]
  if anchor then p:SetAttribute("RTS_StudKey189",key);p:SetAttribute("RTS_StudOffset189",anchor.CFrame:ToObjectSpace(p.CFrame));n+=1 end
 end end
 return n,want/have
end
return Art
