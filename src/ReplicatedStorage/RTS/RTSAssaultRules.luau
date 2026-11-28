-- Pass 209: attacking pays. Pure rules, used by the server's damage step.
local A={}
-- Gold the attacker plunders when it kills an enemy troop or razes an enemy building.
function A.plunder(rules,goldCost,isBuilding)
 return math.floor((goldCost or 0)*(isBuilding and rules.PlunderBuilding or rules.PlunderUnit)+.5)
end
-- A Castle or tower facing many enemies under its walls shoots weaker: full damage up to OverwhelmFrom
-- attackers, then OverwhelmStep less per extra attacker, never below OverwhelmFloor.
function A.overwhelm(rules,attackers)
 return math.clamp(1-math.max(0,attackers-rules.OverwhelmFrom)*rules.OverwhelmStep,rules.OverwhelmFloor,1)
end
function A.test()
 local R={PlunderUnit=.25,PlunderBuilding=.5,OverwhelmFrom=6,OverwhelmStep=.035,OverwhelmFloor=.55}
 assert(A.plunder(R,15,false)==4 and A.plunder(R,60,true)==30 and A.plunder(R,nil,true)==0)
 assert(A.overwhelm(R,3)==1 and A.overwhelm(R,6)==1 and math.abs(A.overwhelm(R,16)-.65)<1e-9 and A.overwhelm(R,40)==.55)
 return "RTSAssaultRules: 2/2 checks passed"
end
return A
