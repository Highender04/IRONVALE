-- Shared gate placement: a gate belongs in a straight wall and connects only
-- along its doorway axis. All distances here are horizontal studs.
local Layout={}
local UP=Vector3.yAxis
local function flat(v)return Vector3.new(v.X,0,v.Z)end
local function owned(model,userId)
 return model:GetAttribute("RTS_OwnerUserId")==userId
end
function Layout.snap(cf,buildings,userId,width)
 if not buildings then return cf,false end
 local best,bestDistance
 for _,wall in ipairs(buildings:GetChildren())do
  if wall:IsA("Model") and wall:GetAttribute("RTS_BuildingType")=="LinkedWall"
   and owned(wall,userId) and wall:GetAttribute("RTS_UnderConstruction")~=true then
   local part=wall.PrimaryPart
   if part and part.Size.Z>=width+3 then
    local localPoint=part.CFrame:PointToObjectSpace(cf.Position)
    local endMargin=width/2+1
    if math.abs(localPoint.X)<=5.5 and math.abs(localPoint.Z)<=part.Size.Z/2-endMargin then
     local distance=math.abs(localPoint.X)
     if not bestDistance or distance<bestDistance then
      local center=part.CFrame:PointToWorldSpace(Vector3.new(0,0,localPoint.Z))
      local axis=flat(part.CFrame.LookVector).Unit
      local forward=axis:Cross(UP)
      best=CFrame.lookAt(Vector3.new(center.X,cf.Position.Y,center.Z),Vector3.new(center.X,cf.Position.Y,center.Z)+forward)
      bestDistance=distance
     end
    end
   end
  end
 end
 return best or cf,best~=nil
end
function Layout.gateSide(gateCF,otherPosition,range,width)
 local localPoint=gateCF:PointToObjectSpace(otherPosition)
 local along=localPoint.X
 local lateral=math.abs(localPoint.Z)
 local distance=flat(otherPosition-gateCF.Position).Magnitude
 if distance<8 or distance>range or math.abs(along)<width/2-1 or lateral>6.5 then return nil end
 return along>0 and 1 or -1,distance
end
function Layout.neighbors(gateCF,buildings,userId,range,width,excluded)
 local sides={}
 if not buildings then return sides end
 for _,other in ipairs(buildings:GetChildren())do
  local kind=other:GetAttribute("RTS_BuildingType")
  if other~=excluded and other:IsA("Model") and (kind=="WallTower" or kind=="Gatehouse")
   and other:GetAttribute("RTS_UnderConstruction")~=true and owned(other,userId) then
   local side,distance=Layout.gateSide(gateCF,other:GetPivot().Position,range,width)
   if side and (not sides[side] or distance<sides[side].Distance) then
    sides[side]={Model=other,Distance=distance}
   end
  end
 end
 return sides
end
function Layout.linkCount(node,buildings)
 local id=node:GetAttribute("RTS_WallTowerId")
 if not id or not buildings then return 0 end
 local count=0
 for _,wall in ipairs(buildings:GetChildren())do
  if wall:GetAttribute("RTS_BuildingType")=="LinkedWall"
   and(wall:GetAttribute("RTS_TowerAId")==id or wall:GetAttribute("RTS_TowerBId")==id)then count+=1 end
 end
 return count
end
-- Only split the wall that contains the opening, never a nearby parallel wall.
function Layout.containsOpening(wall,gateCF,width)
 local part=wall.PrimaryPart
 if not part then return false end
 local p=part.CFrame:PointToObjectSpace(gateCF.Position)
 return math.abs(part.CFrame.LookVector:Dot(gateCF.RightVector))>0.995
  and math.abs(p.X)<0.35 and math.abs(p.Z)+width/2<part.Size.Z/2+0.1
end
return Layout
