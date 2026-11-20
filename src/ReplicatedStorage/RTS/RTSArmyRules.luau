local Rules={}
function Rules.cap(C,kind)
 local d=C.Units[kind];if not d then return 0 end
 return C.UnitLimits.Overrides[kind]or(d.CombatClass=="Siege"and C.UnitLimits.SiegeTotal or C.UnitLimits.NormalPerType)
end
function Rules.allowed(C,counts,kind)
 local d=C.Units[kind];if not d then return false,"Unknown unit."end
 local count=d.CombatClass=="Siege"and(counts.Siege or 0)or(counts[kind]or 0)
 local cap=Rules.cap(C,kind)
 if count>=cap then return false,d.CombatClass=="Siege"and"Siege limit: five total, including queued units."or((d.DisplayName or kind).." limit: "..cap..", including queued units.")end
 return true
end
return Rules