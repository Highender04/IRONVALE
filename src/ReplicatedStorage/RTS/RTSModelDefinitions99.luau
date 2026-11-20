-- Owner-requested proportions and two-level buildings. Applied after balance overrides.
local D={}
function D.apply(C)
 C.Building.MaximumLevel=2
 for kind,d in C.Buildings do
  local rows=C.BuildingLevels[kind]
  if rows then
   for i=#rows,2,-1 do rows[i]=nil end
   d.MaxLevel=math.min(d.MaxLevel or 2,2)
  else d.MaxLevel=math.min(d.MaxLevel or 1,2)end
 end
 -- Fortified Muster is the Keep's one architectural upgrade.
 C.Buildings.Keep.MaxLevel=2
 C.Buildings.WallTower.WallHeight=6
 C.Buildings.WallTower.WallThickness=1.8
 C.Buildings.WallTower.WallEndInset=1.55 -- Legacy/no-template fallback overlaps the imported shaft.
 C.Buildings.Gatehouse.Size=Vector3.new(16.8,10,6)
 C.Buildings.LinkedWall.Size=Vector3.new(1.8,6,12)
 C.Buildings.Wall.Size=Vector3.new(12,6,1.8)
 C.ModelDimensions99={
  Ballista={Height=6.2,Width=7.6,Length=10.5,Root=Vector3.new(5.8,2.4,7.8),Body=Vector3.new(6.8,4.8,9.2)},
  Trebuchet={Height=11.5,Width=9.6,Length=15,Root=Vector3.new(6.2,2.6,10.6),Body=Vector3.new(8.0,5.5,12.0)},
  BatteringRam={Height=7.5,Width=7.6,Length=12.0,Root=Vector3.new(6.0,2.4,9.0),Body=Vector3.new(7.0,5.7,10.8)},
 }
 for kind,s in C.ModelDimensions99 do
  C.Units[kind].CollisionSize=s.Root
  C.Units[kind].NavigationRadius=s.Root.X*.5+.15
 end
end
return D