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

-- Pass 200: battle sense. Where each troop stands in the wave's formation.
local roleOf={ShieldInfantry="Front",HeavyPolearm="Front",Spearman="Front",HeavyInfantry="Line",Ranged="Back",
 RangedCavalry="Flank",Cavalry="Flank",Siege="Siege",Support="Support",Scout="Flank"}
function T.role(def)
 if not def then return"Line"end
 if def.CombatClass=="Cavalry"and def.Ranged then return"Flank"end
 return roleOf[def.CombatClass]or(def.Ranged and"Back"or"Line")
end
-- Formation offsets per unit, in the wave's own frame: X = right, Z = toward the enemy.
-- Shields and polearms lead, other melee behind them, archers further back, siege at the rear, horses on the wings.
local rowZ={Front=6,Line=2,Back=-6,Support=-9,Siege=-13}
function T.slots(roles,spacing)
 spacing=spacing or 3.4
 local rows,out={},{}
 for i,r in roles do local key=r=="Flank"and"Flank"or r;rows[key]=rows[key]or{};table.insert(rows[key],i)end
 local width=0
 for key,list in rows do if key~="Flank"then width=math.max(width,#list)end end
 local half=math.max(1,width-1)*spacing/2
 for key,list in rows do
  if key=="Flank"then
   for n,i in list do local side=n%2==1 and 1 or -1;local rank=math.floor((n-1)/2)
    out[i]=Vector3.new(side*(half+5+rank*3),0,4-rank*3.5)end
  else
   local w=(#list-1)*spacing
   for n,i in list do out[i]=Vector3.new(-w/2+(n-1)*spacing,0,rowZ[key]or 0)end
  end
 end
 return out
end
-- Strength once counters are counted: each side's troops are worth more against what they counter
-- and less against what counters them. list = {{Health,Damage,Def}}; isCounter(attackDef,targetDef).
function T.matchup(ours,theirs,isCounter)
 local function side(a,b)
  local total=0
  for _,u in a do
   local good,bad=0,0
   for _,e in b do if isCounter(u.Def,e.Def)then good+=1 end;if isCounter(e.Def,u.Def)then bad+=1 end end
   local n=math.max(1,#b)
   total+=math.max(0,u.Health or 0)*(1+math.max(0,u.Damage or 0)/20)*(1+.6*good/n)*(1-.35*bad/n)
  end
  return total
 end
 return side(ours,theirs),side(theirs,ours)
end
-- Fight only when ahead; hold the formation (and the defender's first volley) when it is close; leave when clearly behind.
function T.engage(ours,theirs)
 if theirs<=0 then return"Attack"end
 if ours>=theirs*1.15 then return"Attack"end
 if ours>=theirs*.7 then return"Hold"end
 return"Retreat"
end
-- Ranged troops step back behind the line when melee reaches them, if there is a line to hide behind.
function T.shouldKite(nearestMelee,hasFront,range)
 return hasFront and nearestMelee~=nil and nearestMelee<math.max(6,(range or 0)*.25)
end
-- Focus fire: the enemy in reach we counter, else the most hurt one; returns the index into list.
-- list = {{Distance,Health,MaxHealth,Countered}}
function T.focusTarget(list,reach)
 local best,score
 for i,e in list do if e.Distance<=reach then
  local s=(e.Countered and 2 or 0)+(1-(e.Health or 0)/math.max(1,e.MaxHealth or 1))*1.5-e.Distance/math.max(1,reach)*.4
  if not score or s>score then best,score=i,s end
 end end
 return best
end
-- Pass 209: the middle farms are fought over all game. plots = {{Ours,Theirs,Empty,Threat,Guard,Distance}}
-- (Threat/Guard = enemy/our strength near the plot). Returns the plot index and the job, in this order:
-- defend a middle farm we hold that is under attack, take back one the enemy holds (only when the guard can win
-- that fight; otherwise wait for it), claim an empty one, else stand on one of ours. Nearest plot first in each tier.
function T.centreTask(plots,guard)
 local best,bestTier,bestD
 for i,p in plots do
  local tier=p.Ours and(p.Threat or 0)>0 and 1 or p.Theirs and(guard or 0)>=(p.Threat or 0)*1.1 and 2 or p.Empty and 3 or p.Ours and 4 or nil
  if tier and(not bestTier or tier<bestTier or tier==bestTier and(p.Distance or 0)<bestD)then best,bestTier,bestD=i,tier,p.Distance or 0 end
 end
 return best,best and({"Defend","Contest","Claim","Hold"})[bestTier]or nil
end

-- Right after beating off an attack, the enemy's army is spent: strike back with what is at hand.
function T.counterAttack(ours,enemyLeft,count)
 return count>=4 and ours>=enemyLeft*1.2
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
 -- pass 200
 local shield,bow,horse={CombatClass="ShieldInfantry"},{CombatClass="Ranged",Ranged=true},{CombatClass="Cavalry"}
 assert(T.role(shield)=="Front"and T.role(bow)=="Back"and T.role(horse)=="Flank"and T.role({CombatClass="Siege",Ranged=true})=="Siege"and T.role(nil)=="Line")
 local s=T.slots({"Back","Front","Flank","Front","Back","Flank"})
 assert(s[2].Z>s[1].Z and s[4].Z>s[5].Z and s[3].X>0 and s[6].X<0 and s[2].X~=s[4].X)
 local beats=function(a,b)return a==bow and b==shield end
 local o,t=T.matchup({{Health=100,Damage=0,Def=bow}},{{Health=100,Damage=0,Def=shield}},beats)
 assert(o>t and o==160 and t==65)
 assert(T.engage(120,100)=="Attack"and T.engage(80,100)=="Hold"and T.engage(60,100)=="Retreat"and T.engage(1,0)=="Attack")
 assert(T.shouldKite(4,true,30)and not T.shouldKite(4,false,30)and not T.shouldKite(12,true,30)and not T.shouldKite(nil,true,30))
 assert(T.focusTarget({{Distance=10,Health=90,MaxHealth=100},{Distance=20,Health=20,MaxHealth=100},{Distance=50,Health=1,MaxHealth=100,Countered=true}},30)==2)
 assert(T.focusTarget({{Distance=10,Health=90,MaxHealth=100},{Distance=25,Health=90,MaxHealth=100,Countered=true}},30)==2 and T.focusTarget({{Distance=40}},30)==nil)
 -- pass 209
 local P={{Ours=true,Distance=50},{Theirs=true,Threat=100,Distance=30},{Empty=true,Distance=80}}
 local i,job=T.centreTask(P,200);assert(i==2 and job=="Contest")
 i,job=T.centreTask(P,50);assert(i==3 and job=="Claim") -- too weak to retake: claim the free plot instead
 P[1].Threat=40;i,job=T.centreTask(P,200);assert(i==1 and job=="Defend")
 i,job=T.centreTask({{Ours=true,Distance=9},{Ours=true,Distance=3}},0);assert(i==2 and job=="Hold")
 assert(T.centreTask({},10)==nil)
 assert(T.counterAttack(130,100,4)and not T.counterAttack(110,100,4)and not T.counterAttack(999,0,3))
 return "RTSBotTactics: 22/22 checks passed"
end
return T
