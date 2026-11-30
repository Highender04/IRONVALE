-- Pass 195: match pacing. Target: an even match ends around 30 minutes, a one-sided one in 15-20.
-- 1. Economy: every battle starts with more gold, earns more and trains faster, so armies exist sooner.
-- 2. Momentum: a team whose living army is worth 1.5x / 2x / 3x the other side's hits buildings that much harder,
--    so a clearly winning army finishes the Castle instead of grinding it while the loser rebuilds.
-- 3. Siege fatigue: from minute 24 every building takes 6% more damage per minute (at most 2.5x), so even
--    matches still reach an end near the half-hour mark.
-- Sieges and the sandbox keep their own rules (the server only creates a pacer for battles, story chapters included).
local P={}
P.__index=P
P.Income=1.6 -- base economy is 100 gold + 20/min from the Castle; Swiftplay uses 2x
P.StartingGold=1.8
P.TrainTime=.8 -- troops train 20% faster (Swiftplay: 50%)
P.Momentum={{Ratio=3,Multiplier=3},{Ratio=2,Multiplier=2},{Ratio=1.5,Multiplier=1.5}} -- highest first
P.MinPower=450 -- gold value (about ten troops): an early handful never triggers momentum
P.FatigueStart=24*60
P.FatiguePerMinute=.06
P.FatigueMax=2.5

function P.momentum(attacker,defender)
 attacker=attacker or 0;defender=math.max(defender or 0,1)
 if attacker<P.MinPower then return 1 end
 for _,step in P.Momentum do if attacker>=defender*step.Ratio then return step.Multiplier end end
 return 1
end
function P.fatigue(seconds)
 if seconds<=P.FatigueStart then return 1 end
 return math.min(P.FatigueMax,1+(seconds-P.FatigueStart)/60*P.FatiguePerMinute)
end

function P.new(now)return setmetatable({Start=now,Power={},Level={}},P)end
function P:elapsed(now)return now-self.Start end
-- powers: {[teamId]=gold value of living fighting troops}
function P:setPowers(powers)self.Power=powers end
-- the strongest opposing team counts as "the other side" (team modes have two teams; FFA compares with the best rival)
function P:rival(team)
 local best=0
 for t,v in self.Power do if t~=team and v>best then best=v end end
 return best
end
function P:multiplier(attackerTeam,defenderTeam,now)
 if not attackerTeam or attackerTeam==defenderTeam then return 1 end
 return P.momentum(self.Power[attackerTeam],self:rival(attackerTeam))*P.fatigue(self:elapsed(now))
end
-- teams whose momentum level changed since the last call: {[team]=newMultiplier}
function P:changes()
 local out={}
 for team,v in self.Power do
  local m=P.momentum(v,self:rival(team))
  if (self.Level[team]or 1)~=m then self.Level[team]=m;out[team]=m end
 end
 return out
end

function P.test()
 assert(P.momentum(400,10)==1) -- too small to count
 assert(P.momentum(1000,1000)==1 and P.momentum(1500,1000)==1.5 and P.momentum(2000,1000)==2 and P.momentum(3000,1000)==3 and P.momentum(600,0)==3)
 assert(P.fatigue(20*60)==1 and math.abs(P.fatigue(30*60)-1.36)<1e-9 and P.fatigue(90*60)==2.5)
 local p=P.new(0);p:setPowers({[1]=2400,[2]=1000})
 assert(p:multiplier(1,2,60)==2 and p:multiplier(2,1,60)==1 and p:multiplier(1,1,60)==1)
 assert(math.abs(p:multiplier(1,2,30*60)-2*1.36)<1e-9)
 local c=p:changes();assert(c[1]==2 and c[2]==nil);assert(next(p:changes())==nil) -- only reports changes
 p:setPowers({[1]=1000,[2]=1000});assert(p:changes()[1]==1)
 return "RTSPacing195: 6/6 checks passed"
end
return P
