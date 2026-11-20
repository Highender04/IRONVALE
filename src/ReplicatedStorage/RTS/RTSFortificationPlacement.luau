-- Grid-free edge assistance. Preview and server use identical geometry and friendly/static scope.
local Snap=require(script.Parent.RTSTowerSnap143)
local Placement={}
function Placement.snapTower(map,cf,size,kind,team,structures,owner,world)
 return Snap.snap(map,cf,size,kind or "WallTower",team,structures,owner,world)
end
return Placement
