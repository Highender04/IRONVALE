-- Which worker may build which building: the Work Boat builds water works (WaterWorks=true),
-- the Builder builds everything else. Shared by server validation, construction and the build tray.
local W={}
W.Kinds={Builder=true,WorkBoat=true}
function W.isWorker(kind)return W.Kinds[kind]==true end
function W.canBuild(C,kind,buildingType)
 local d=C.Buildings[buildingType];if not d then return false end
 if d.WaterWorks then return kind=="WorkBoat"end
 return kind=="Builder"
end
return W
