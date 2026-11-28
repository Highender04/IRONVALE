-- Story mode: "The Ironvale Chronicle". Each chapter is a Singleplayer battle against bots with a
-- fixed map, difficulty and twist. Chapters unlock in order; the first win pays Royal Gold.
-- Progress lives in profile Data.Campaign as {[chapterId]=true}.
local K={}
K.Name="The Ironvale Chronicle"
K.FinalTitle="StoryHero" -- medal granted by the last chapter (RTSEarnedTitles / RTSProgressionRules87)
K.RewardSkin="HeroKing" -- King skin granted once every chapter is won (RTSCosmetics189)
-- Pass 209: three acts of five main chapters. Every fifth main chapter is a boss battle (Difficulty="Boss"): the enemy
-- bots play at the Boss level (Constants.SingleplayerAI.Difficulties.Boss) with the boss's own playstyle; allies stay Hard.
-- Boss: {Name,Title,Style,Covenant (playstyle id)}.
K.Acts={"Act I · The Orc War","Act II · The Raven Conspiracy","Act III · The Ashen King"}
-- Map: the chapter's own story-only battlefield, built in Studio by tools/maps/story_maps.lua (falls back to any map of the mode). EnemyUnits: free head start for enemy bots.
-- PlayerUnits: free force for the player ({Type,Count}). Role: enemy bot plan ("Guard" holds its approach for bigger waves).
-- Beat: one warned event At seconds after control (Warn seconds of notice): Units spawn as a raid, or the EnemyUnits
-- vanguard charges when Units is nil; Target "Field" = the central farmland, else the player's Castle.
K.Chapters={
 {Id="C1",Title="The Border Farms",Mode="Singleplayer",Difficulty="Easy",Map="Story: The Border Farms",Reward=40,
  Story="Raiders from the north are burning the border farms. Raise a Builder, plant your fields and drive them back.",
  Goal="Destroy the raiders' Castle.",
  Beat={At=80,Warn=25,Units={"Swordsman","Swordsman","Spearman"},Target="Field",
   Warning="Scouts report three raiders heading for the central farmland. Hold the crossing with troops, or plant a second Farm at home while they pass. Either works.",
   Launch="The raiders are marching on the central farmland."}},
 {Id="C2",Title="Snowbound Watch",Mode="Singleplayer",Difficulty="Normal",Map="Story: Snowbound Watch",Reward=60,
  Role="Guard",EnemyUnits={"Spearman","Spearman","Shieldman","Bowman","Bowman"},
  PlayerUnits={{Type="BatteringRam",Count=1},{Type="Swordsman",Count=2},{Type="Spearman",Count=1}},
  Story="The raiders fled into the mountains and hold the only pass to their winter camp. You march with a battering ram and a small escort.",
  Goal="Break the guarded pass and destroy the winter camp's Castle."},
 {Id="C3",Title="The Orc Vanguard",Mode="Singleplayer",Difficulty="Normal",Map="Story: The Orc Vanguard",Reward=80,
  EnemyUnits={"Knight","Knight","Swordsman","Swordsman","Bowman"},PlayerUnits={{Type="Spearman",Count=2}},
  Beat={At=120,Warn=35,
   Warning="The orc vanguard charges your Castle in 35 seconds, with Knights in front. Spearmen beat cavalry: keep yours at home and train more.",
   Launch="The orc vanguard is charging!"},
  Story="The raiders were scouts. An orc warband marches behind them, and its vanguard is already on the field.",
  Goal="Survive the vanguard's first push, then take their Castle."},
 {Id="C4",Title="Brothers in Arms",Mode="Singleplayer2v2",Difficulty="Normal",Map="Story: Brothers in Arms",Reward=100,
  Story="A neighbouring lord rides to your side. Together you face two warlords who have joined the orcs.",
  Goal="Fight beside your ally and destroy both enemy Castles."},
 {Id="C5",Title="Fire Mountain",Mode="Singleplayer",Difficulty="Boss",Map="Story: Fire Mountain",Reward=160,
  Boss={Name="Gorza Ironhand",Title="Forgemaster of the Orcs",Style="builds a fortress economy, then rolls out siege behind heavy infantry",Covenant="RoyalEngineers"},
  Story="The warband's forge burns inside the volcano, and Gorza Ironhand runs it. Every orc blade passes through her hands.",
  Goal="Defeat Gorza Ironhand and destroy the forge Castle."},
 {Id="C6",Title="The Iron Crown",Mode="Singleplayer",Difficulty="Hard",Map="Story: The Iron Crown",Reward=140,
  EnemyUnits={"Swordsman","Swordsman","Swordsman","Swordsman","Spearman","Spearman","Bowman","Bowman","Bowman"},
  Story="The orc king waits behind his walls with his royal guard. Break him and the warbands scatter.",
  Goal="Break the royal guard and destroy the orc king's Castle."},
 {Id="C7",Title="Ravens over the Moor",Mode="Singleplayer2v2",Difficulty="Hard",Map="Ravenmoor",Reward=150,
  Story="The orc king's crown bore a raven seal: Duke Morvane, a lord of our own kingdom, armed the orcs. His soldiers hold the fen.",
  Goal="With your ally, destroy both of the Duke's moorland Castles."},
 {Id="C8",Title="Millbrook Burning",Mode="Singleplayer2v2",Difficulty="Hard",Map="Millbrook Downs",Reward=160,
  Story="Morvane's men are burning the mill country to starve the capital. Hold the island farms and break their camps.",
  Goal="Take the middle of the lake and destroy both enemy Castles."},
 {Id="C9",Title="The Frozen Pass",Mode="Singleplayer",Difficulty="Hard",Map="Frostfang Pass",Reward=170,
  Story="Morvane's courier flees through the frozen pass with orders for his last army. Catch him before the snow closes in.",
  Goal="Fight through the pass and destroy the courier's Castle."},
 {Id="C10",Title="The Raven Duke",Mode="Singleplayer",Difficulty="Boss",Map="Amberleaf Hollow",Reward=260,
  Boss={Name="Duke Morvane",Title="The Raven Duke",Style="raids every unguarded field, steals the middle and hits with fast cavalry",Covenant="MarchingOrders"},
  Story="Cornered in his own hunting grounds, the Raven Duke fights like no orc ever did: fast, cruel and everywhere at once.",
  Goal="Defeat Duke Morvane and destroy his Castle."},
 {Id="C11",Title="Banners of Kingsreach",Mode="Singleplayer3v3",Difficulty="Hard",Map="Kingsreach Plains",Reward=180,
  Story="Morvane's last words named his master: the Ashen King, waking in the burnt east. Rally the lords of Kingsreach to your banner.",
  Goal="Lead two allied lords and destroy all three enemy Castles."},
 {Id="C12",Title="The Saltwind Coast",Mode="Singleplayer2v2",Difficulty="Hard",Map="saltwind coast",Reward=190,
  Story="Ash-sailed ships land raiders along the coast. Burn their beachheads before the Ashen King has a harbour.",
  Goal="Destroy both coastal Castles."},
 {Id="C13",Title="The Cinder Divide",Mode="Singleplayer3v3",Difficulty="Hard",Map="Cinder Divide",Reward=210,
  Story="The road east crosses the Cinder Divide, where the Ashen King's marshals dig in. Every valley is a fortress.",
  Goal="Break the marshals' line and destroy all three Castles."},
 {Id="C14",Title="Last Light",Mode="Singleplayer",Difficulty="Hard",Map="Snowy Valley",Reward=230,
  Story="The last free valley before the steppe. Its warden has turned to ash and sworn himself to the enemy.",
  Goal="Take the valley and destroy the warden's Castle."},
 {Id="C15",Title="The Ashen King",Mode="Singleplayer3v3",Difficulty="Boss",Map="Ashen Steppes",Reward=400,
  Boss={Name="Vhar",Title="the Ashen King",Style="wizards and siege behind an elite guard, with two marshals who fight just as well",Covenant="EmberCovenant"},
  Story="On the burnt steppe the Ashen King waits with his two marshals. Everything you built and every battle you won led here.",
  Goal="Defeat the Ashen King and destroy all three enemy Castles.",Final=true},
 -- Side story: optional, opens after chapter III, outside the Hero of Ironvale count (Side=true).
 -- After: the chapter that unlocks it. AltMaps: fallbacks when Map is missing. PlayerGold/EnemyGold: extra
 -- starting gold. NavalFocus: the enemy bot goes navy first (Dockyard, chain, coastal guns).
 {Id="S1",Title="The Harbour of Ironvale",Mode="Singleplayer",Difficulty="Normal",Map="Pine Highlands",AltMaps={"Map by quinten200411"},Reward=70,
  Side=true,After="C3",PlayerGold=150,EnemyGold=180,NavalFocus=true,Role="Guard",
  Beat={At=180,Warn=30,Units={"PatrolShip","PatrolShip"},Target="Harbour",
   Warning="The enemy fleet sails on your harbour in 30 seconds. A Fire Ship burns through a chain or a packed fleet; a Coastal Battery guards your shore.",
   Launch="Enemy warships are sailing on your harbour!"},
  Story="Raiders have chained off the bay and their warships rule the water. Build a Dockyard, launch your own fleet and take the harbour back.",
  Goal="Break their harbour chain, win the bay and destroy the enemy Castle."},
}
-- Cutscenes (RTSCutscene): Intro plays as the chapter's battle opens, Outro after a win.
-- Shots: Overview (whole field) | Enemy (their Castle) | Home (yours) | Front (between) | Ruins (their fallen Castle) | Rise (up from yours)
local scenes={
 C1={Intro={ -- two shots: the first chapter hands over control fast
   {Shot="Enemy",Text="Smoke rises over Ironvale's border farms. Raiders have built a camp on our own fields."},
   {Shot="Home",Text="The old castle is yours, commander. Plant the fields, raise the levy and drive them out."}},
  Outro={
   {Shot="Ruins",Text="The raiders' camp burns. The border farms are safe tonight."},
   {Shot="Rise",Text="But their tracks lead north, into the mountains. This was only the beginning."}}},
 C2={Intro={
   {Shot="Overview",Text="Snow closes the mountain passes. Somewhere in this valley, the raiders wait out the winter."},
   {Shot="Enemy",Text="Spears and shields hold the pass in front of their camp. Arrows do little against that wall."},
   {Shot="Front",Text="Our ram can break their walls. Keep the escort close, crack the pass, then strike the camp."}},
  Outro={
   {Shot="Ruins",Text="The winter camp is ash. Among the ruins lie banners we have never seen: black iron and orc tusks."},
   {Shot="Rise",Text="The raiders were scouts. Something larger is marching behind them."}}},
 C3={Intro={
   {Shot="Enemy",Text="The orc warband has crossed the river. Its vanguard is already on the field, blades drawn."},
   {Shot="Front",Text="They will not wait for you to be ready. Hold the line when they charge."},
   {Shot="Home",Text="Break their first push, then march on their castle. Show them Ironvale does not kneel."}},
  Outro={
   {Shot="Ruins",Text="The vanguard is broken. Orcs flee across the river, howling for their warlords."},
   {Shot="Rise",Text="Riders arrive from the east under a friendly banner. You will not fight alone."}}},
 C4={Intro={
   {Shot="Overview",Text="Two human warlords have sold their swords to the orcs, and their armies stand together."},
   {Shot="Home",Text="Lord Aldric of the east rides at your side. Trust him, and guard his flank as he guards yours."},
   {Shot="Enemy",Text="Two castles, two traitors. Bring down both, and the orcs lose their allies."}},
  Outro={
   {Shot="Ruins",Text="The traitors' banners fall. Their soldiers lay down their arms and swear to Ironvale."},
   {Shot="Rise",Text="A prisoner talks: every orc blade comes from one forge, deep inside the fire mountain."}}},
 C5={Intro={
   {Shot="Overview",Text="Fire Mountain. Rivers of lava, ash in the air, and the hammer of the forge never stops."},
   {Shot="Enemy",Text="Gorza Ironhand, Forgemaster of the Orcs. She fortifies, she out-builds you, then her siege engines come."},
   {Shot="Front",Text="Do not let her grow. Take the middle, strike her fields and hit before the rams roll out."}},
  Outro={
   {Shot="Ruins",Text="Gorza's forge falls silent. Its fires gutter and die for the first time in a hundred years."},
   {Shot="Rise",Text="Only the orc king remains, waiting behind his walls with his royal guard."}}},
 C6={Intro={
   {Shot="Overview",Text="The last stronghold of the orc king. Every warrior he has left stands on these walls."},
   {Shot="Enemy",Text="His royal guard is already in the field: nine veterans of every war he has fought."},
   {Shot="Front",Text="Break the guard, break the king. The warbands will not fight on without him."}},
  Outro={
   {Shot="Ruins",Text="The orc king's castle falls. In the ashes of his throne room lies his crown."},
   {Shot="Front",Text="Stamped inside it is a raven: the seal of Duke Morvane, a lord of our own kingdom."},
   {Shot="Rise",Text="The orcs were never the real enemy. They were armed, paid and sent."}}},
 C7={Intro={
   {Shot="Overview",Text="Ravenmoor. Mist over the fen, and the Duke's black banners on every hill."},
   {Shot="Enemy",Text="Two of Morvane's captains hold the moor. They expect us to come one at a time."},
   {Shot="Home",Text="Lord Aldric rides with you again. Take the fen together and the Duke loses his eyes in the west."}},
  Outro={
   {Shot="Ruins",Text="The moorland camps are broken. Their ravens scatter into the mist."},
   {Shot="Rise",Text="Smoke on the southern sky: the Duke is burning the mill country to starve the capital."}}},
 C8={Intro={
   {Shot="Overview",Text="Millbrook. The mills that feed the capital stand on one lake, and the Duke's torches are already lit."},
   {Shot="Front",Text="Whoever holds the island holds the farms. Take the bridges, take the middle."},
   {Shot="Enemy",Text="Two camps guard the far shore. Break them before the harvest burns."}},
  Outro={
   {Shot="Ruins",Text="The mill country is saved, and the capital will eat this winter."},
   {Shot="Rise",Text="A rider breaks for the mountains with the Duke's orders. Catch him."}}},
 C9={Intro={
   {Shot="Overview",Text="Frostfang Pass. One winding road through the ice, and the Duke's courier somewhere ahead."},
   {Shot="Enemy",Text="He has reached a mountain fort and called its garrison to arms."},
   {Shot="Front",Text="Every bend of this pass is a place to hold, or to be ambushed. Choose well."}},
  Outro={
   {Shot="Ruins",Text="The fort falls and the orders are ours. They name the Duke's last refuge: Amberleaf Hollow."},
   {Shot="Rise",Text="The Raven Duke waits there, and he does not intend to lose."}}},
 C10={Intro={
   {Shot="Overview",Text="Amberleaf Hollow, the Duke's hunting grounds. He knows every path around the lake."},
   {Shot="Enemy",Text="Duke Morvane, the Raven Duke. He raids every field you leave alone and strikes where you are weakest."},
   {Shot="Home",Text="Guard your farms, hold the causeway and never leave your army idle. He will not give you a second chance."}},
  Outro={
   {Shot="Ruins",Text="The Raven Duke falls. With his last breath he laughs: he only ever served a greater master."},
   {Shot="Rise",Text="In the east, the burnt steppe is stirring. The Ashen King has woken."}}},
 C11={Intro={
   {Shot="Overview",Text="Kingsreach, where the lords of the realm muster. Today they ride under your banner."},
   {Shot="Enemy",Text="The Ashen King's vanguard came first: three camps at the end of three valleys."},
   {Shot="Front",Text="Lead your two allied lords. Win the cross valleys and the lanes will follow."}},
  Outro={
   {Shot="Ruins",Text="The vanguard is gone and the lords of Kingsreach march with you."},
   {Shot="Rise",Text="On the coast, ash-grey sails: the Ashen King wants a harbour."}}},
 C12={Intro={
   {Shot="Overview",Text="The Saltwind Coast. Raiders pour off grey ships and dig in on the beaches."},
   {Shot="Enemy",Text="Two beachheads, growing by the hour. If they join, the coast is lost."},
   {Shot="Home",Text="Strike both before the next fleet lands."}},
  Outro={
   {Shot="Ruins",Text="The beachheads burn and the grey fleet turns back to sea."},
   {Shot="Rise",Text="Only the Cinder Divide stands between us and the Ashen King's steppe."}}},
 C13={Intro={
   {Shot="Overview",Text="The Cinder Divide. Black rock, red rivers, and every valley turned into a fortress."},
   {Shot="Enemy",Text="Three of the Ashen King's marshals hold the line, each in a stronghold of their own."},
   {Shot="Front",Text="Do not charge the walls. Starve them, flank them, and break them one by one."}},
  Outro={
   {Shot="Ruins",Text="The marshals' line is broken. The road east lies open."},
   {Shot="Rise",Text="One valley remains before the steppe, and its warden has sworn himself to ash."}}},
 C14={Intro={
   {Shot="Overview",Text="Last Light: the final free valley before the burnt steppe."},
   {Shot="Enemy",Text="Its warden once guarded this land for the king. Now ash runs in his veins."},
   {Shot="Home",Text="Free the valley, and the whole kingdom stands behind you for the last battle."}},
  Outro={
   {Shot="Ruins",Text="The warden is free of the ash at last. He tells you what waits on the steppe."},
   {Shot="Rise",Text="The Ashen King, his two marshals, and every soldier he has left. It ends there."}}},
 C15={Intro={
   {Shot="Overview",Text="The Ashen Steppes. Valleys of black ash around a crown of basalt."},
   {Shot="Enemy",Text="Vhar, the Ashen King. Wizards, siege and an elite guard, and two marshals who fight as well as he does."},
   {Shot="Front",Text="Everything you built led here. Every farm, every soldier, every battle won."},
   {Shot="Home",Text="End the war, commander. Ironvale is watching."}},
  Outro={
   {Shot="Ruins",Text="The Ashen King falls, and the ash blows away on the wind."},
   {Shot="Front",Text="From the border farms to the burnt steppe, every enemy of Ironvale is broken."},
   {Shot="Rise",Text="They speak one name across the kingdom. Hero of Ironvale."}}},
}
scenes.S1={Intro={
   {Shot="Overview",Text="The bay of Ironvale. Whoever holds the water holds the coast."},
   {Shot="Enemy",Text="The raiders stretched an iron chain across the harbour and moored their warships behind it."},
   {Shot="Home",Text="Build a Dockyard. A Work Boat raises water works; a Fire Ship can burn their chain."}},
  Outro={
   {Shot="Ruins",Text="The chain sinks, the raiders' fleet burns and the bay is ours again."},
   {Shot="Rise",Text="Fishing boats return to the harbour by morning."}}}
K.ById={};for i,c in ipairs(K.Chapters)do c.Number=i;c.Act=not c.Side and math.floor((i-1)/5)+1 or nil;K.ById[c.Id]=c;c.Intro=scenes[c.Id].Intro;c.Outro=scenes[c.Id].Outro end

-- Keeps only known chapter ids (profile data is untrusted after load).
function K.normalize(raw)
 local out={}
 if typeof(raw)=="table"then for id,v in raw do if K.ById[id]and v==true then out[id]=true end end end
 return out
end
function K.unlocked(done,id)
 local c=K.ById[id];if not c then return false end
 if c.After then return done[c.After]==true end
 return c.Number==1 or done[K.Chapters[c.Number-1].Id]==true
end
-- "Chapter III" or "Side story", for title cards and messages.
local ROMAN={"I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV"}
function K.label(c)
 if c.Side then return "Side story" end
 local n=0;for _,x in K.Chapters do if not x.Side then n+=1 end;if x==c then break end end
 return "Chapter "..(ROMAN[n]or tostring(n))
end
-- The main story (side stories excluded): the board's progress and the Hero of Ironvale reward.
function K.main()
 local list={};for _,c in K.Chapters do if not c.Side then list[#list+1]=c end end
 return list
end
-- Marks a chapter won. Returns true the first time only.
function K.complete(done,id)
 if not K.ById[id]or done[id]then return false end
 done[id]=true;return true
end

function K.allWon(done)
 for _,c in K.main()do if done[c.Id]~=true then return false end end
 return true
end
function K.test()
 local done=K.normalize({C1=true,Nope=true,C2="yes"})
 assert(done.C1 and not done.Nope and not done.C2)
 assert(K.unlocked(done,"C1")and K.unlocked(done,"C2")and not K.unlocked(done,"C3")and not K.unlocked(done,"X"))
 assert(K.complete(done,"C2")and not K.complete(done,"C2")and K.unlocked(done,"C3"))
 assert(#K.main()==15 and K.main()[15].Final)
 local all={};for _,c in K.main()do all[c.Id]=true end
 assert(not K.allWon(done)and K.allWon(all))
 for i,c in K.main()do
  assert((i%5==0)==(c.Boss~=nil)and(c.Boss==nil)==(c.Difficulty~="Boss"),c.Id.." boss every fifth chapter")
  assert(c.Final==(i==15 or nil),c.Id.." only the last chapter is final")
 end
 for _,c in K.Chapters do assert(#c.Intro>=(c.Id=="C1"and 2 or 3)and #c.Outro>=2,c.Id)end
 -- side story: opens after chapter III, does not gate chapter IV or the Hero reward
 assert(not K.unlocked({C1=true,C2=true},"S1")and K.unlocked({C1=true,C2=true,C3=true},"S1"))
 assert(K.unlocked({C1=true,C2=true,C3=true},"C4"))
 return "RTSCampaign: 10/10 checks passed"
end
-- Story data refers to real units (pass the assembled Constants).
function K.validate(C)
 for _,c in K.Chapters do
  for _,kind in c.EnemyUnits or{}do assert(C.Units[kind],c.Id.." enemy "..kind)end
  for _,e in c.PlayerUnits or{}do assert(C.Units[e.Type]and e.Count>0,c.Id.." player "..tostring(e.Type))end
  local b=c.Beat
  if b then
   assert(b.At>b.Warn and b.Warn>0 and typeof(b.Warning)=="string",c.Id.." beat timing")
   assert(b.Units or c.EnemyUnits,c.Id.." beat needs units")
   for _,kind in b.Units or{}do assert(C.Units[kind],c.Id.." beat "..kind)end
  end
  assert(c.Role==nil or c.Role=="Guard"or c.Role=="Raider",c.Id.." role")
 end
 return "RTSCampaign: story units valid"
end
return K
