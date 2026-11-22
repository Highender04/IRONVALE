-- Shared names and passenger policy. The server owns research, capacity and boarding.
local T={}
T.CapacityUpgrade="ExpandedTransportDecks"
function T.definition(C,boat)
 local kind=typeof(boat)=="Instance"and boat:GetAttribute("RTS_UnitType")or boat
 return C.Units[kind]
end
function T.isTransport(C,boat)
 local d=T.definition(C,boat)
 return d~=nil and d.TransportCapacity~=nil
end
function T.capacity(C,boat,has)
 local d=T.definition(C,boat)
 if not d or not d.TransportCapacity then return 0 end
 if d.TransportUpgrade and has and has(d.TransportUpgrade)then return d.UpgradedTransportCapacity end
 return d.TransportCapacity
end
function T.accepts(C,boat,unit)
 local vessel=T.definition(C,boat)
 local kind=unit:GetAttribute("RTS_UnitType");local d=C.Units[kind]
 if not vessel or not vessel.TransportCapacity or not d or d.MovementLayer or d.Companion or d.Companions or kind=="King"then return false end
 if vessel.SiegeTransport then return d.CombatClass=="Siege" end
 return d.CombatClass~="Siege"and d.CombatClass~="Cavalry"and d.CombatClass~="RangedCavalry"and d.CombatClass~="MountedArcher"
end
function T.displayName(C,kind,producer)
 local category=producer
 if typeof(producer)=="Instance"then category=producer:GetAttribute("RTS_BuildingType")or producer:GetAttribute("RTS_ProducerType")end
 local b=C.Buildings[category]
 return b and b.TrainDisplayNames and b.TrainDisplayNames[kind]or(C.Units[kind]and C.Units[kind].DisplayName)or kind
end
return T
