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
}
S.ById={};for i,s in S.List do s.Number=i;S.ById[s.Id]=s end
S.ById.SANDBOX=require(script.Parent.RTSSandbox).Def -- pass 211: queues and loads like a siege; not listed, never scored
S.Points={Saved=100,Castle=500,Kill=20}
-- Score: every troop saved, the Castle's remaining health and every enemy defeated. A fallen Castle keeps only kills.
function S.score(won,saved,castleShare,kills)
 if not won then return kills*S.Points.Kill end
 return saved*S.Points.Saved+math.floor(math.clamp(castleShare,0,1)*S.Points.Castle+.5)+kills*S.Points.Kill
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
 return "RTSSieges: 4/4 checks passed"
end
return S
