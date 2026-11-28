-- Pass 209: opening plans. Chosen before a match beside the playstyle, they decide how the starting 100 gold is
-- committed. Each plan is worth the same 100 gold, so none is stronger, only earlier at something; each one is
-- good against one plan and weak against another (soft counters), and nothing it gives is lost to a bad matchup:
-- Vanguard troops still fight, Settlers Builders still build, Steady gold still spends.
-- Gold is a share of the mode's starting gold (100 = all of it); Units spawn beside the King.
local O={Default="Steady",Order={"Steady","Vanguard","Settlers","Bulwark"}}
O.Defs={
 Steady={Name="Steady Start",Short="Keep your gold",Icon="Flag",Gold=100,
  Summary="Start with all 100 gold and decide on the field.",
  Strong="Flexible: answer whatever you scout.",Weak="No head start in any direction."},
 Vanguard={Name="Vanguard",Short="Troops at the gate",Icon="Sword",Gold=35,Units={{"Swordsman",3},{"Bowman",1}},
  Summary="Start with 3 Swordsmen and a Bowman beside your King, and 35 gold.",
  Strong="Take the middle first and punish greedy Settlers.",Weak="A Bulwark Castle breaks the early rush."},
 Settlers={Name="Settlers",Short="Builders from the start",Icon="Wheat",Gold=80,Units={{"Builder",2}},
  Summary="Start with 2 Builders beside your King and 80 gold.",
  Strong="Fields go up fast: the best economy after five minutes.",Weak="No soldiers yet: a Vanguard can raid your Builders."},
 Bulwark={Name="Bulwark",Short="A fortified Castle",Icon="Castle",Gold=70,Castle={Health=1.4,Damage=1.25,Seconds=360},
  Summary="Your Castle has 40% more health and shoots 25% harder for the first 6 minutes. Start with 70 gold.",
  Strong="Early rushes break on your walls.",Weak="The bonus fades after 6 minutes; Settlers outgrow you."},
}
function O.get(id) return O.Defs[id]or O.Defs[O.Default] end
function O.valid(id) return typeof(id)=="string"and O.Defs[id]~=nil end
-- Gold the plan leaves in the treasury when the mode starts players with startingGold.
function O.gold(id,startingGold) return math.floor(startingGold*O.get(id).Gold/100+.5) end
-- Value check: units at their gold cost plus the gold left must add up to the full start (castle plans pay 30).
function O.value(id,costOf)
 local def,total=O.get(id),O.get(id).Gold
 for _,u in def.Units or{} do total+=costOf(u[1])*u[2] end
 return total+(def.Castle and 30 or 0)
end
function O.test()
 local cost={Swordsman=15,Bowman=20,Builder=10}
 for _,id in O.Order do assert(O.Defs[id],id);assert(O.value(id,function(k)return cost[k]end)==100,id.." is not worth 100 gold")end
 assert(O.get("Nope")==O.Defs.Steady and O.valid("Vanguard")and not O.valid("Nope")and not O.valid(7))
 assert(O.gold("Vanguard",100)==35 and O.gold("Steady",250)==250 and O.gold("Settlers",50)==40)
 return "RTSOpenings: 3/3 checks passed"
end
return O
