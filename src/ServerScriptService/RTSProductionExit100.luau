-- Production exits use the actual building body, local terrain and the recruited unit's clearance.
-- Naval/air spawning is handled by the existing expansion controller before this helper is called.
local Spacing=require(game.ReplicatedStorage.RTS.RTSTroopSpacing123)
local Exit={}
function Exit.find(building,unitType,o)
 local profile=(o.Constants.ModelDimensions99 or{})[unitType]
 local def=o.Constants.Units[unitType]or{}
 local root=profile and profile.Root or def.CollisionSize
 local class=def.CombatClass
 local nav=def.NavigationRadius or(class=="Siege"and 3.4 or(class=="Cavalry"or class=="RangedCavalry")and 2.4 or 0)
 local diameter=2*math.max(o.Constants.Pathfinding.AgentRadius or 1.5,nav)+.4
 local clearance=Vector3.new(math.max(diameter,root and root.X+.6 or diameter),math.max(6,root and root.Y+.8 or 6),math.max(diameter,root and root.Z+.6 or diameter))
 local personal=Spacing.radius(o.Constants.TerrainControls,{CombatClass=class,BodySize=profile and profile.Body or root})
 local team=building:GetAttribute("RTS_TeamId")
 local function unoccupied(cf)
  local occupied=o.Units and o.Units:GetChildren()or{}
  local centre=cf.Position+Vector3.new(0,clearance.Y/2,0)
  for _,u in ipairs(occupied)do if u.Parent and u.PrimaryPart and(u:GetAttribute("RTS_Health")or 0)>0
   and u:GetAttribute("RTS_Garrisoned")~=true then
   local other=u.PrimaryPart;local q=cf.Rotation:VectorToObjectSpace(other.Position-centre)
   local class=u:GetAttribute("RTS_CombatClass");local fallback=class=="Siege"and 3.4 or(class=="Cavalry"or class=="RangedCavalry")and 2.4 or 0
   local r=math.max(o.Constants.Pathfinding.AgentRadius,u:GetAttribute("RTS_NavigationRadius99")or fallback)
   local right=cf.Rotation:VectorToObjectSpace(other.CFrame.RightVector);local forward=cf.Rotation:VectorToObjectSpace(other.CFrame.LookVector)
   local rx=math.max(r,math.abs(right.X)*other.Size.X/2+math.abs(forward.X)*other.Size.Z/2)
   local rz=math.max(r,math.abs(right.Z)*other.Size.X/2+math.abs(forward.Z)*other.Size.Z/2)
   local h=other.Size.Y/2
   if team and team>0 and u:GetAttribute("RTS_TeamId")==team then
    local distance=Spacing.distance(o.Constants.TerrainControls,personal,Spacing.radius(o.Constants.TerrainControls,u))
    if Vector2.new(q.X,q.Z).Magnitude<distance and math.abs(q.Y)<clearance.Y/2+h then return false end
   elseif math.abs(q.X)<clearance.X/2+rx and math.abs(q.Z)<clearance.Z/2+rz and math.abs(q.Y)<clearance.Y/2+h then return false end
  end end
  return true
 end
 local pivot,size=o.Bounds(building)
 local anchor=building:IsA("Model")and building.PrimaryPart or building
 local floorY=anchor and(anchor.Position.Y-anchor.Size.Y/2)or pivot.Position.Y
 local rise=root and root.Y/2+.35 or 4
 local slice=os.clock()
 for ring=0,3 do
  local margin=math.max(clearance.X,clearance.Z)/2+3+ring*5
  local offsets={
   Vector3.new(0,0,-size.Z/2-margin),Vector3.new(size.X/2+margin,0,0),
   Vector3.new(-size.X/2-margin,0,0),Vector3.new(0,0,size.Z/2+margin),
   Vector3.new(size.X/2+margin,0,-size.Z/2-margin),Vector3.new(-size.X/2-margin,0,-size.Z/2-margin),
   Vector3.new(size.X/2+margin,0,size.Z/2+margin),Vector3.new(-size.X/2-margin,0,size.Z/2+margin),
  }
  -- Fill gaps along each face before jumping to a more distant spawn ring.
  local step=math.max(2,personal*2+.2)
  for _,side in {-1,1}do
   local nx=math.clamp(math.floor(size.X/step),2,12)
   local nz=math.clamp(math.floor(size.Z/step),2,12)
   for i=1,nx-1 do offsets[#offsets+1]=Vector3.new((i/nx-.5)*size.X,0,side*(size.Z/2+margin))end
   for i=1,nz-1 do offsets[#offsets+1]=Vector3.new(side*(size.X/2+margin),0,(i/nz-.5)*size.Z)end
  end
  for _,offset in offsets do
   if os.clock()-slice>.002 then task.wait();slice=os.clock()end
   if not building.Parent or not o.Map.Parent then return nil end
   local at=pivot:PointToWorldSpace(offset)
   local wanted=CFrame.new(at.X,floorY+2,at.Z)*pivot.Rotation
   local cf=o.Surface.resolve(o.Map,wanted,clearance,{AllowNoBuild=true})
   if cf and o.InBounds(cf.Position)and not o.InWater(cf.Position,math.min(clearance.X,clearance.Z)*.45)
    and o.Clear(cf,clearance)and unoccupied(cf)then
    local connected=true
    if o.ExitClear then
     local inner=Vector3.new(
      math.abs(offset.X)>size.X/2 and math.sign(offset.X)*(size.X/2+clearance.X/2+.25)or offset.X,0,
      math.abs(offset.Z)>size.Z/2 and math.sign(offset.Z)*(size.Z/2+clearance.Z/2+.25)or offset.Z)
     local p=pivot:PointToWorldSpace(inner)
     local face=o.Surface.resolve(o.Map,CFrame.new(p.X,floorY+2,p.Z)*pivot.Rotation,clearance,{AllowNoBuild=true})
     connected=face and o.Clear(face,clearance)and o.ExitClear(face.Position,cf.Position)
    end
    if connected then return cf*CFrame.new(0,rise,0)end
   end
  end
 end
 return nil
end
return Exit
