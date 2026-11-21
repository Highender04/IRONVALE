-- Pass 192: bot army decisions as plain functions (no instances), so they can be tested alone.
-- The server's AI brain gathers the facts and acts on the answers.
local T={}

-- Troops needed before a wave leaves the rally point. Each wave is larger than the last.
function T.waveSize(level,waveIndex,maxArmy)
 return math.min((level.AttackSize or 6)+(level.WaveGrowth or 0)*(waveIndex or 0),math.max(1,(maxArmy or 28)-4))
end

-- Launch when enough troops stand at the rally point, or the army is large and some are stuck elsewhere.
function T.readyToLaunch(atRally,total,size)
 return atRally>=size or total>=size+4
end

-- A marching wave starts the assault once most of it reached the staging point, or it waited long enough.
function T.marchDone(arrived,alive,waited)
 return alive>0 and(arrived>=math.ceil(alive*.7)or waited>=30)
end

-- Pull back when the wave lost most of its strength and is now outmatched.
function T.shouldRetreat(startStrength,ours,enemy,retreatAt)
 if not retreatAt or startStrength<=0 then return false end
 return ours<startStrength*retreatAt and enemy>ours
end

-- Castles shred small early armies: go for the Castle only with siege or a large wave, else raid the economy.
function T.hitCastle(hasSiege,size)
 return hasSiege or size>=12
end

-- Health-weighted strength of a list of {Health, Damage} facts.
function T.strength(list)
 local total=0
 for _,u in list do total+=math.max(0,u.Health or 0)*(1+math.max(0,u.Damage or 0)/20)end
 return total
end

-- Self-check, run from the Studio command bar: require(game.ReplicatedStorage.RTS.RTSBotTactics).test()
function T.test()
 local L={AttackSize=6,WaveGrowth=2}
 assert(T.waveSize(L,0,28)==6 and T.waveSize(L,3,28)==12 and T.waveSize(L,20,28)==24)
 assert(T.readyToLaunch(6,6,6)and not T.readyToLaunch(5,6,6)and T.readyToLaunch(0,10,6))
 assert(T.marchDone(7,10,0)and not T.marchDone(6,10,10)and T.marchDone(0,10,30)and not T.marchDone(0,0,99))
 assert(T.shouldRetreat(100,30,40,.4)and not T.shouldRetreat(100,30,20,.4)and not T.shouldRetreat(100,50,90,.4)and not T.shouldRetreat(100,10,90,nil))
 assert(T.strength({{Health=100,Damage=0},{Health=50,Damage=20}})==200)
 assert(T.hitCastle(true,3)and T.hitCastle(false,12)and not T.hitCastle(false,7))
 return "RTSBotTactics: 6/6 checks passed"
end
return T
