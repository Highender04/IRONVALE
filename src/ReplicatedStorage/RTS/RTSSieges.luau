-- Pass 210: "Beat This Siege". Short tactical challenges with a fixed army, one prepared spell and a clock.
-- A siege is a solo match on its own map (built by tools/maps/story_maps.lua): the player gets Army and a Spell
-- Maker holding a ready Spell, no gold; the enemy is a scripted director that sends Waves at the player's Castle.
-- Hold until the clock runs out. The score rewards troops saved, Castle health and enemies defeated, so players
-- can compare and retry.
local S={}
S.List={
 {Id="T1",Siege=true,Title="The Last Bridge",Mode="Singleplayer",Difficulty="Normal",Map="Siege: The Last Bridge",Seconds=180,
  Pitch="An enemy army is about to cross the river. Keep your Castle standing for three minutes.",
  Question="You get one spell. Where do you cast it?",
  Plans="Hold the bridge with shields, use the spell to split the enemy army, or fall back and make your stand at the gate.",
  Army={{"Shieldman",6},{"Crossbowman",4}},Spell="Meteor",MakerAt={-72,26}, -- the map's spell ledge, in Meteor range of the bridge
  -- the attackers' march: down the enemy road, over the bridge, through the gate (straight legs inside the valleys)
  Route={{84,8},{64,-22},{30,-34},{8,-2},{-24,0},{-50,0},{-74,-4},{-90,4}},
  Muster=4, -- each wave gathers at this route point (the far bridgehead) and crosses as one block
  Waves={
   {At=6,Units={{"Swordsman",10},{"Bowman",6}}},
   {At=50,Units={{"Knight",6},{"Spearman",6},{"Crossbowman",4}}},
   {At=100,Units={{"Swordsman",12},{"Crossbowman",6},{"BatteringRam",2}}},
   {At=145,Units={{"Knight",6},{"Swordsman",8},{"BatteringRam",2}}},
  }},
 -- pass 193: weekly rotation. T2-T4 reuse the Last Bridge (its route, spell ledge and gate) with new armies, spells
 -- and attackers, so each week asks a different question on a battlefield players already know.
 {Id="T2",Siege=true,Title="Cavalry Storm",Mode="Singleplayer",Difficulty="Normal",Map="Siege: The Last Bridge",Seconds=180,
  Pitch="Horsemen are coming over the bridge, wave after wave. Spears stop horses. Can you hold the line?",
  Question="Do you hold the bridge, or the gate?",
  Plans="Plant spears on the bridge so the charge stops in the narrow, freeze the big wave, or pull back to the gate and let them come to you.",
  Army={{"Spearman",6},{"Halberdier",4},{"Crossbowman",2}},Spell="FrostNova",MakerAt={-72,26},
  Route={{84,8},{64,-22},{30,-34},{8,-2},{-24,0},{-50,0},{-74,-4},{-90,4}},Muster=4,
  Waves={
   {At=6,Units={{"LightCavalry",8},{"MountedArcher",4}}},
   {At=50,Units={{"Knight",8},{"LightCavalry",4}}},
   {At=100,Units={{"MountedArcher",8},{"Knight",6}}},
   {At=145,Units={{"Knight",10},{"LightCavalry",6}}},
  }},
 {Id="T3",Siege=true,Title="Wall of Arrows",Mode="Singleplayer",Difficulty="Normal",Map="Siege: The Last Bridge",Seconds=180,
  Pitch="You have archers and almost nothing else. The enemy has shields. Make every volley count.",
  Question="Where do your archers stand?",
  Plans="Shoot them on the bridge, call lightning on the shield wall, or keep your two shields at the gate and fire over them.",
  Army={{"Shieldman",2},{"Longbowman",6},{"Crossbowman",4}},Spell="Lightning",MakerAt={-72,26},
  Route={{84,8},{64,-22},{30,-34},{8,-2},{-24,0},{-50,0},{-74,-4},{-90,4}},Muster=4,
  Waves={
   {At=6,Units={{"Swordsman",8},{"Shieldman",4}}},
   {At=50,Units={{"Shieldman",8},{"Spearman",6}}},
   {At=100,Units={{"Swordsman",10},{"Shieldman",6},{"Bowman",4}}},
   {At=145,Units={{"Knight",6},{"Shieldman",8}}},
  }},
 {Id="T4",Siege=true,Title="Rams at the Gate",Mode="Singleplayer",Difficulty="Normal",Map="Siege: The Last Bridge",Seconds=180,
  Pitch="They brought battering rams. Every ram that reaches your Castle hurts. Knights can catch them on the road.",
  Question="Do you chase the rams, or guard the Castle?",
  Plans="Ride out and hit the rams on the bridge, rally your army with a battle cry, or hold at the gate and let the crossbows work.",
  Army={{"Knight",4},{"Swordsman",6},{"Crossbowman",4}},Spell="BattleCry",MakerAt={-72,26},
  Route={{84,8},{64,-22},{30,-34},{8,-2},{-24,0},{-50,0},{-74,-4},{-90,4}},Muster=4,
  Waves={
   {At=6,Units={{"BatteringRam",2},{"Swordsman",8}}},
   {At=50,Units={{"BatteringRam",3},{"Spearman",6},{"Bowman",4}}},
   {At=100,Units={{"BatteringRam",3},{"Knight",4},{"Crossbowman",6}}},
   {At=145,Units={{"BatteringRam",4},{"Swordsman",10},{"Knight",4}}},
  }},
}
S.ById={};for i,s in S.List do s.Number=i;S.ById[s.Id]=s end
S.ById.SANDBOX=require(script.Parent.RTSSandbox).Def -- pass 211: queues and loads like a siege; not listed, never scored
-- pass 197/198: Survival, its own mode on its own maps (tools/maps/story_maps.lua V1-V3). Always open: endless waves
-- walk one long road to the player's Castle, each wave bigger than the last; every cleared wave pays gold to build and
-- train. The score is the number of waves cleared, with a leaderboard per map.
local function survival(id,title,map,pitch,route,muster,maker)
 return {Id=id,Siege=true,Survival=true,Title=title,Mode="Singleplayer",Difficulty="Normal",Map=map,Seconds=0,Pitch=pitch,
  Question="How many waves can you hold?",
  Plans="Build farms, barracks and towers with your gold, keep your Meteor for the big waves, and do not let the Castle fall.",
  Army={{"Shieldman",4},{"Swordsman",4},{"Crossbowman",4}},Spell="Meteor",MakerAt=maker,StartGold=150,Route=route,Muster=muster,Waves={}}
end
S.SurvivalMaps={
 survival("SV1","The Crossroads","Survival: The Crossroads","Green farmland. The road winds past a crossroads to your gate: plenty of room to build.",
  {{130,0},{100,30},{60,40},{30,0},{-10,-40},{-60,-30},{-104,0}},3,{-100,34}),
 survival("SV2","Frostfang Gate","Survival: Frostfang Gate","A frozen canyon that switches back twice. Narrow, slow and perfect for towers.",
  {{130,0},{100,-30},{50,-50},{10,-10},{-20,50},{-70,40},{-104,0}},3,{-100,-34}),
 survival("SV3","Ravenmoor Fen","Survival: Ravenmoor Fen","One causeway over a black mere is the only way in. Hold the far end, or the near one.",
  {{130,0},{110,-10},{70,-30},{34,0},{-14,0},{-60,10},{-104,0}},4,{-100,34}),
}
for _,d in S.SurvivalMaps do S.ById[d.Id]=d end
S.SurvivalPools={{"Swordsman","Bowman"},{"Spearman","Crossbowman"},{"Knight","Swordsman"},{"Shieldman","Longbowman"}}
-- wave n: 45 s apart, 6 + 3n troops (at most 40), every fifth wave adds battering rams and knights
function S.survivalWave(n)
 local size=math.min(40,6+n*3);local pool=S.SurvivalPools[(n-1)%#S.SurvivalPools+1]
 local units={{pool[1],math.ceil(size*.6)},{pool[2],math.floor(size*.4)}}
 if n%5==0 then table.insert(units,{"BatteringRam",math.min(4,n//5+1)});table.insert(units,{"Knight",math.min(12,n)})end
 return {At=6+(n-1)*45,Units=units}
end
function S.survivalGold(n)return 40+n*10 end
S.Points={Saved=100,Castle=500,Kill=20}
-- Score: every troop saved, the Castle's remaining health and every enemy defeated. A fallen Castle keeps only kills.
function S.score(won,saved,castleShare,kills)
 if not won then return kills*S.Points.Kill end
 return saved*S.Points.Saved+math.floor(math.clamp(castleShare,0,1)*S.Points.Castle+.5)+kills*S.Points.Kill
end
-- pass 193: one challenge is open each week (UTC, from Monday 30 November 2026). Week 0 opens T2: T1 came first.
S.WeekStart=1795996800;S.Week=7*24*3600
function S.week(now)return math.floor(((now or os.time())-S.WeekStart)/S.Week)end
function S.current(now)return S.List[(S.week(now)+1)%#S.List+1]end
function S.isOpen(id,now)local c=S.current(now);return c~=nil and c.Id==id end
function S.secondsLeft(now)now=now or os.time();return S.WeekStart+(S.week(now)+1)*S.Week-now end
function S.timeLeft(now)
 local s=math.max(0,S.secondsLeft(now));local d,h=s//86400,(s%86400)//3600
 return d>0 and string.format("%dd %dh",d,h)or string.format("%dh %dm",h,(s%3600)//60)
end
function S.armySize(def)local n=0;for _,u in def.Army do n+=u[2]end;return n end
function S.enemyCount(def)local n=0;for _,w in def.Waves do for _,u in w.Units do n+=u[2]end end;return n end
function S.clock(seconds)seconds=math.max(0,math.ceil(seconds));return string.format("%d:%02d",seconds//60,seconds%60)end
function S.test()
 local t=S.ById.T1
 assert(t and S.armySize(t)==10 and S.enemyCount(t)==68)
 for i=2,#t.Waves do assert(t.Waves[i].At>t.Waves[i-1].At and t.Waves[i].At<t.Seconds)end
 assert(S.score(true,10,1,68)==10*100+500+68*20 and S.score(false,10,1,5)==100 and S.score(true,0,.5,0)==250)
 assert(S.clock(180)=="3:00"and S.clock(61.2)=="1:02"and S.clock(-3)=="0:00")
 -- weekly rotation: T2 this week, then T3, T4, T1, T2...; exactly one open; the countdown ends at the next Monday
 assert(S.current(S.WeekStart+5).Id=="T2"and S.current(S.WeekStart+S.Week).Id=="T3"and S.current(S.WeekStart+3*S.Week).Id=="T1"and S.current(S.WeekStart+4*S.Week+1).Id=="T2")
 local open=0;for _,d in S.List do if S.isOpen(d.Id,S.WeekStart+100)then open+=1 end end;assert(open==1)
 assert(S.secondsLeft(S.WeekStart+S.Week-60)==60 and S.timeLeft(S.WeekStart)=="7d 0h")
 for _,d in S.List do assert(S.armySize(d)>0 and #d.Waves==4 and d.Waves[4].At<d.Seconds)end
 -- survival: always outside the rotation, waves grow, every fifth brings rams, size is capped
 assert(#S.SurvivalMaps==3)
 for _,d in S.SurvivalMaps do assert(S.ById[d.Id]==d and d.Survival and not S.isOpen(d.Id,S.WeekStart)and #d.Route>=4 and d.Route[d.Muster])end
 local w1,w2,w5,w60=S.survivalWave(1),S.survivalWave(2),S.survivalWave(5),S.survivalWave(60)
 local function n(w)local c=0;for _,u in w.Units do c+=u[2]end;return c end
 assert(w1.At==6 and w2.At==51 and n(w2)>n(w1)and w5.Units[3][1]=="BatteringRam"and n(w60)<=40+4+12 and S.survivalGold(3)==70)
 return "RTSSieges: 10/10 checks passed"
end
return S
