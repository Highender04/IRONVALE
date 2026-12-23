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

-- Pass 230: defence. The choke point (bridge, ramp, pass, gate) on the walking route from our Castle to the enemy:
-- the narrowest stretch on our half of the route, past our own Castle. samples = {{Along,Width}} in route order
-- (Along = studs from home, Width = walkable width there); a stretch counts at the widest of three neighbouring samples,
-- so one rock or tree beside the road is not a choke. Returns the sample index, or nil on an open map.
function T.chokePoint(samples,total,opts)
 opts=opts or{}
 local maxAlong=math.min(total*(opts.MaxFrac or .5),opts.MaxAlong or 170)
 local best,score
 for i,s in samples do
  local w=math.max(s.Width,(samples[i-1]or s).Width,(samples[i+1]or s).Width)
  if s.Along>=(opts.MinAlong or 35)and s.Along<=maxAlong and w<=(opts.Narrow or 30)then
   local v=w+s.Along*.03 -- nearly as narrow but closer to home wins
   if not score or v<score then best,score=i,v end
  end
 end
 return best
end
-- Where the defenders stand: the first sample behind the choke (toward home) where the ground opens up again,
-- so the line covers the mouth of the choke. Returns a sample index.
function T.chokeMouth(samples,i,back)
 for j=i-1,1,-1 do
  if samples[i].Along-samples[j].Along>(back or 30)then return j+1 end
  if samples[j].Width>=samples[i].Width+8 then return j end
 end
 return math.max(1,i-1)
end
-- Troops that stay home on the choke while the rest attack (tier: see T.fortTier).
function T.homeGuard(count,tier)
 return count<8 and 0 or math.min((tier or 0)>=3 and 6 or 4,math.floor(count/((tier or 0)>=3 and 3 or 4)))
end
-- Pass 233: the bot's fortress, in building order. Frame: F = toward the enemy, L = sideways, in studs.
-- At="Line": the choke (or a line 34 studs out on open ground). At="Castle": around the Castle.
-- Wall Towers of one Side link into a wall; the two sides never link, so an 11-stud gate gap stays open between them:
-- our own troops walk through it and attackers are funnelled into it. Shooting towers cover the gap from behind.
T.Fort={
 {Kind="SentryTower",At="Line",F=-11,L=10},
 {Kind="WallTower",At="Line",F=0,L=9,Side="R"},
 {Kind="WallTower",At="Line",F=0,L=-9,Side="L"},
 {Kind="SentryTower",At="Line",F=-11,L=-10},
 {Kind="SentryTower",At="Castle",F=6,L=25},
 {Kind="WallTower",At="Line",F=0,L=27,Side="R"},
 {Kind="WallTower",At="Line",F=0,L=-27,Side="L"},
 {Kind="IronboltTower",At="Line",F=-22,L=12},
 {Kind="SentryTower",At="Castle",F=6,L=-25},
 {Kind="WizardTower",At="Line",F=-22,L=-12},
 {Kind="SentryTower",At="Line",F=-11,L=25},
 {Kind="SentryTower",At="Line",F=-11,L=-25},
 {Kind="SentryTower",At="Castle",F=-25,L=8},
 {Kind="WallTower",At="Line",F=-4,L=45,Side="R"},
 {Kind="WallTower",At="Line",F=-4,L=-45,Side="L"},
 {Kind="IronboltTower",At="Castle",F=22,L=12},
 {Kind="WizardTower",At="Castle",F=22,L=-12},
 {Kind="SentryTower",At="Castle",F=-25,L=-10},
 {Kind="SentryTower",At="Line",F=-24,L=28},
 {Kind="SentryTower",At="Line",F=-24,L=-28},
}
-- How hard a bot fortifies: 1 = the old light defence (Easy and a player's first matches), 4 = the story boss.
function T.fortTier(difficulty,rookie)
 return rookie and 1 or({Easy=1,Normal=2,Hard=3,Boss=4})[difficulty]or 2
end
-- How many entries of T.Fort the bot wants by now.
function T.fortSize(tier,phase)
 local row=({[2]={Early=4,Mid=9,Late=14},[3]={Early=4,Mid=13,Late=20},[4]={Early=7,Mid=16,Late=20}})[tier]
 return row and row[phase]or 0
end
-- The next entry to build: the first missing one. has(i,entry)=standing, blocked(i,entry)=no room or under fire now.
-- Siege in sight moves the Ironbolt Towers to the front of the list.
function T.nextFort(size,has,blocked,siege)
 local first
 for i=1,math.min(size,#T.Fort)do local e=T.Fort[i]
  if not has(i,e)and not blocked(i,e)then
   if not siege then return i end
   if e.Kind=="IronboltTower"then return i end
   first=first or i
  end
 end
 return first
end
-- Pass 234: the front line walks up the road toward the enemy. FrontFrac = how far along the road (0 home, 1 = the
-- staging ground in front of the enemy Castle) each stage stands; every stage is fortified before the next one.
T.FrontFrac={[2]={.35,.5,.62},[3]={.38,.54,.68},[4]={.4,.58,.72}}
-- The best road sample near that fraction: narrow ground first, further forward between equals. nil = no road there.
function T.linePick(samples,total,frac)
 local best,score
 for i,s in samples do
  local at=s.Along/math.max(1,total)
  if math.abs(at-frac)<=.08 then
   local w=math.max(s.Width,(samples[i-1]or s).Width,(samples[i+1]or s).Width)
   local v=math.min(w,36)-at*60
   if not score or v<score then best,score=i,v end
  end
 end
 return best
end
-- Move the line? f={Stage,Max,Since,Core,Army,Ours,Seen,Near,Local}: Core = standing towers of the first four on the
-- line, Near/Local = enemy/our strength at the line. +1 = push on, -1 = fall back to the line behind, 0 = stay.
function T.frontMove(f)
 if f.Near>0 then return f.Stage>1 and f.Core<=1 and f.Since>=20 and f.Near>f.Local*1.6 and -1 or 0 end
 local ready=f.Core>=4 and f.Since>=25 or f.Core>=2 and f.Since>=90 -- a spot without room must not stop the advance
 return ready and f.Stage<f.Max and f.Army>=4+2*f.Stage and f.Ours>=f.Seen*.9 and 1 or 0
end
-- Farms a bot wants once it holds the land behind its line, and how many of them get their own Sentry Tower.
T.LandFarms={[2]=6,[3]=8,[4]=10}
T.FarmGuards={[2]=2,[3]=4,[4]=6}
-- Far ahead of the army we have seen: strike now instead of waiting for the full wave.
function T.pressAdvantage(ours,seen,count,size)
 return seen>0 and count>=math.max(8,math.ceil(size*.6))and ours>=seen*1.8
end
-- Who answers an attack on our base. groups = {{Strength,Distance,Home}}: the troops at home always go, then the
-- nearest groups away from home are called back until we outweigh the attackers by 20%. Returns {[index]=true}.
function T.responders(groups,threat)
 local away,have,out={},0,{}
 for i,g in groups do if g.Home then out[i]=true;have+=g.Strength else away[#away+1]=i end end
 table.sort(away,function(a,b)return groups[a].Distance<groups[b].Distance end)
 for _,i in away do if have>=threat*1.2 then break end;out[i]=true;have+=groups[i].Strength end
 return out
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
 -- pass 230
 local S={}
 for k=0,30 do S[#S+1]={Along=k*6,Width=40}end -- an open field 180 studs long
 assert(T.chokePoint(S,180)==nil)
 S[13].Width=8 -- one rock beside the road at 72 studs: not a choke
 assert(T.chokePoint(S,180)==nil)
 for k=12,15 do S[k].Width=10 end -- a bridge from 66 to 84 studs
 local c=T.chokePoint(S,180);assert(c and S[c].Along>=66 and S[c].Along<=84)
 assert(T.chokeMouth(S,c)==11) -- the defenders stand where the road opens again on our side
 for k=3,6 do S[k].Width=12 end -- a narrow gate right by our Castle (12-30 studs): too close to hold
 c=T.chokePoint(S,180);assert(S[c].Along>=66)
 for k=24,27 do S[k].Width=6 end -- a narrower pass on the enemy's half: not ours to hold
 c=T.chokePoint(S,180);assert(S[c].Along<=90)
 assert(T.chokePoint(S,100)==nil) -- a short map: the bridge at 72 studs is past half way
 assert(T.homeGuard(7)==0 and T.homeGuard(8)==2 and T.homeGuard(13)==3 and T.homeGuard(40)==4)
 local r=T.responders({{Home=true,Strength=100},{Strength=50,Distance=200},{Strength=80,Distance=90}},150)
 assert(r[1]and r[3]and not r[2]) -- home plus the nearer group is enough
 r=T.responders({{Home=true,Strength=200},{Strength=50,Distance=10}},150);assert(r[1]and not r[2]) -- home alone wins
 r=T.responders({{Home=true,Strength=0},{Strength=50,Distance=200},{Strength=80,Distance=90}},500);assert(r[1]and r[2]and r[3])
 -- pass 233
 assert(T.homeGuard(24,3)==6 and T.homeGuard(24,2)==4 and T.homeGuard(7,4)==0)
 assert(T.fortTier("Hard",true)==1 and T.fortTier("Hard")==3 and T.fortSize(1,"Late")==0 and T.fortSize(4,"Late")==#T.Fort and T.fortSize(3,"Early")<T.fortSize(3,"Mid"))
 local none=function()return false end
 assert(T.nextFort(4,none,none)==1 and T.nextFort(0,none,none)==nil and T.nextFort(20,none,none,true)==8 and T.nextFort(4,none,none,true)==1)
 assert(T.nextFort(4,function(n)return n~=2 end,none)==2) -- a destroyed tower is rebuilt first
 assert(T.nextFort(4,none,function(n)return n==1 end)==2 and T.nextFort(4,function()return true end,none)==nil)
 for a,x in T.Fort do for b,y in T.Fort do if a<b and x.At==y.At then
  assert((Vector2.new(x.F,x.L)-Vector2.new(y.F,y.L)).Magnitude>=11,"fort entries overlap: "..a.."/"..b)
 end end;assert(x.At~="Line"or math.abs(x.L)>=9,"the gate gap must stay open")end
 -- pass 234
 local road={};for i=0,20 do road[#road+1]={Along=i*10,Width=i==11 and 12 or i==10 and 12 or i==12 and 12 or 48}end
 assert(road[T.linePick(road,200,.54)].Along==110 and T.linePick(road,200,2)==nil and road[T.linePick(road,200,.3)].Along==70)
 local f={Stage=1,Max=3,Since=30,Core=4,Army=8,Ours=100,Seen=80,Near=0,Local=0}
 local function move(change)local g=table.clone(f);for k,v in change do g[k]=v end;return T.frontMove(g)end
 assert(move{}==1 and move{Core=3}==0 and move{Core=2,Since=95}==1 and move{Army=5}==0 and move{Seen=200}==0 and move{Stage=3}==0)
 assert(move{Near=50,Local=60}==0 and move{Near=200,Local=60,Core=0,Stage=2}==-1 and move{Near=200,Local=60,Core=0}==0 and move{Near=200,Local=60,Core=3,Stage=2}==0)
 for tier=2,4 do local last=0;for _,x in T.FrontFrac[tier]do assert(x>last and x<.8);last=x end end
 assert(T.pressAdvantage(200,100,8,12)and not T.pressAdvantage(200,0,20,12)and not T.pressAdvantage(150,100,20,12)and not T.pressAdvantage(900,10,5,12))
 return "RTSBotTactics: 46/46 checks passed"
end
return T
