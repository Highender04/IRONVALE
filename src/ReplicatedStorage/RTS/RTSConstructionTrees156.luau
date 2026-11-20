-- Tree identity is shared by placement preview and authoritative placement.
local Trees = {}
local species = {
 Tree=true, Pine=true, Palm=true, Birch=true, DeadTree=true, AncientOak=true,
 Cherry=true, Willow=true, Cypress=true, GnarledOak=true, OrchardTree=true, PalmCluster75=true,
}
local legacyDressing = {Pine=true, Palm=true, Cherry=true, DeadTree=true,
 ["Distant Pine"]=true, ["Distant Palm"]=true, ["Distant DeadTree"]=true}

local function isTree(object)
 return object:GetAttribute("RTS_TreeArt73")==true
  or species[object:GetAttribute("RTS_TreeSpecies73")]==true
  or species[object:GetAttribute("RTS_EditorAsset57")]==true
  or species[object:GetAttribute("RTS_MapObjectType")]==true
  or (legacyDressing[object.Name]==true and object:FindFirstAncestor("MapDressing155")~=nil)
end

function Trees.root(map, object)
 if not map or not object:IsDescendantOf(map) then return nil end
 local root
 while object and object~=map do
  local kind=object:GetAttribute("RTS_ObjectType")
  if kind=="Building" or kind=="Unit" or object:GetAttribute("RTS_BuildingType") then return nil end
  if (object:IsA("Model") or object:IsA("BasePart")) and isTree(object) then root=object end
  object=object.Parent
 end
 return root
end

local footprintIndex=setmetatable({}, {__mode="k"})
local function treeFootprints(map)
 local cached=footprintIndex[map]
 if cached then return cached end
 local trees,seen={},{}
 for _,object in map:GetDescendants() do
  if not (object:IsA("Model") or object:IsA("BasePart")) or not isTree(object) then continue end
  local root=Trees.root(map,object)
  if not root or seen[root] then continue end
  seen[root]=true
  local trunks={}
  if root:IsA("Model") then
   for _,part in root:GetDescendants() do
    if part:IsA("BasePart") and part.Name:lower():find("trunk",1,true) then table.insert(trunks,part) end
   end
  end
  local positions={}
  for _,trunk in trunks do table.insert(positions,trunk.Position) end
  if #positions==0 then
   -- Older trees have no named trunk collider. Their model pivot sits at the base.
   table.insert(positions,root:GetPivot().Position)
  end
  trees[root]=positions
 end
 footprintIndex[map]=trees
 return trees
end

-- This runs only after the server has successfully created the accepted site.
-- The saved map remains intact and a new match starts with a fresh copy.
function Trees.clearSite(map, building, box, size, overlappingTrees)
 if not map or map:GetAttribute("RTS_RuntimeBattlefield")~=true or not building.Parent then return 0 end
 local indexed=treeFootprints(map)
 local cleared=0
 for tree,positions in pairs(indexed) do
  if not tree.Parent or not tree:IsDescendantOf(map) then indexed[tree]=nil;continue end
  local overlaps=overlappingTrees and overlappingTrees[tree]
  if not overlaps then
   for _,position in positions do
    local point=box:PointToObjectSpace(position)
    if math.abs(point.X)<=size.X/2+.25 and math.abs(point.Z)<=size.Z/2+.25
     and math.abs(point.Y)<=size.Y/2+5 then overlaps=true;break end
   end
  end
  if overlaps then
   indexed[tree]=nil
   tree:Destroy()
   cleared+=1
  end
 end
 return cleared
end

return Trees