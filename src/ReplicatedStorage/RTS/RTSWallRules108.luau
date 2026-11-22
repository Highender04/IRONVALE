-- Shared wall identity and scenery rules. Solid architecture and terrain still block links.
local W={}
local vegetation={Tree=true,Forest=true,Pine=true,Palm=true,Birch=true,DeadTree=true,AncientOak=true,Cherry=true,Willow=true,Cypress=true,GnarledOak=true,OrchardTree=true,Bush=true,Reeds=true,Flowers=true,Grass=true,Shrub=true}
function W.isWall(kind)return kind=="LinkedWall"or kind=="Wall"end
function W.isNode(kind)return kind=="WallTower"or kind=="Gatehouse"end
function W.key(a,b)
 if typeof(a)=="Instance"then a=a:GetAttribute("RTS_WallTowerId")end
 if typeof(b)=="Instance"then b=b:GetAttribute("RTS_WallTowerId")end
 if type(a)~="number"or type(b)~="number"or a==b then return nil end
 return tostring(math.min(a,b))..":"..tostring(math.max(a,b))
end
function W.friendly(model,team)
 return model and typeof(team)=="number"and team>=1 and team<=6 and model:GetAttribute("RTS_TeamId")==team and W.isWall(model:GetAttribute("RTS_BuildingType"))
end
function W.vegetation(part,map)
 if not map or not part:IsDescendantOf(map)then return false end
 local node=part
 while node and node~=map do
  if node:GetAttribute("RTS_ObjectType")=="Building"then return false end
  if node:GetAttribute("RTS_TreeArt73")==true or vegetation[node:GetAttribute("RTS_EditorAsset57")]
   or vegetation[node:GetAttribute("RTS_MapObjectType")]then return true end
  node=node.Parent
 end
 return false
end
function W.find(folder,a,b)
 local key=W.key(a,b);if not key then return nil end
 for _,wall in folder:GetChildren()do
  if wall:GetAttribute("RTS_BuildingType")=="LinkedWall"and W.key(wall:GetAttribute("RTS_TowerAId"),wall:GetAttribute("RTS_TowerBId"))==key then return wall end
 end
 return nil
end
return W
