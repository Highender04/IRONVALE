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

-- Pass 193: launch only with the tech done (or the wait capped) and an army that outclasses what we have seen.
function T.techReady(done,need,elapsed,cap)
 return done>=(need or 0)or(cap~=nil and elapsed>=cap)
end
function T.armyReady(ours,enemySeen,margin,count,minCount,maxArmy)
 if count>=math.max(1,(maxArmy or 28)-2)then return true end -- capped: waiting longer adds nothing
 return count>=minCount and ours>=enemySeen*(margin or 1)
end
-- While tech is missing and the core army exists, hold gold for research instead of more troops.
function T.saveForTech(done,need,count,minCount,gold,bank)
 return done<(need or 0)and count>=minCount and gold<(bank or 250)
end
-- Opening: the central farm plot closest to our Castle that nobody holds yet.
function T.centrePlot(plots,from)
 local best,bestD
 for _,p in plots do if not p.Taken then local d=(Vector3.new(p.Position.X,0,p.Position.Z)-Vector3.new(from.X,0,from.Z)).Magnitude
  if not bestD or d<bestD then best,bestD=p,d end end end
 return best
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
 assert(T.techReady(2,2,0,600)and not T.techReady(1,2,100,600)and T.techReady(0,2,600,600)and T.techReady(0,0,0,nil)and not T.techReady(0,1,9999,nil))
 assert(T.armyReady(300,200,1.25,10,10,28)and not T.armyReady(240,200,1.25,10,10,28)and not T.armyReady(999,0,1.25,9,10,28)and T.armyReady(1,999,1.25,26,10,28))
 assert(T.saveForTech(1,2,10,10,100,250)and not T.saveForTech(2,2,10,10,100,250)and not T.saveForTech(1,2,9,10,100,250)and not T.saveForTech(1,2,10,10,300,250))
 local plots={{Position=Vector3.new(10,0,0),Taken=true},{Position=Vector3.new(50,0,0)},{Position=Vector3.new(-80,0,0)}}
 assert(T.centrePlot(plots,Vector3.zero)==plots[2]and T.centrePlot({},Vector3.zero)==nil)
 return "RTSBotTactics: 10/10 checks passed"
end
return T
