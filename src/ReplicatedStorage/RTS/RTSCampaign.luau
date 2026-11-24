-- Story mode: "The Ironvale Chronicle". Each chapter is a Singleplayer battle against bots with a
-- fixed map, difficulty and twist. Chapters unlock in order; the first win pays Royal Gold.
-- Progress lives in profile Data.Campaign as {[chapterId]=true}.
local K={}
K.Name="The Ironvale Chronicle"
K.FinalTitle="StoryHero" -- medal granted by the last chapter (RTSEarnedTitles / RTSProgressionRules87)
K.RewardSkin="HeroKing" -- King skin granted once every chapter is won (RTSCosmetics189)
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
 {Id="C5",Title="Fire Mountain",Mode="Singleplayer",Difficulty="Hard",Map="Story: Fire Mountain",Reward=120,
  Story="The warband's forge burns inside the volcano. Its smiths arm every soldier the orcs send.",
  Goal="Cross the lava fields and destroy the forge Castle."},
 {Id="C6",Title="The Iron Crown",Mode="Singleplayer",Difficulty="Hard",Map="Story: The Iron Crown",Reward=200,
  EnemyUnits={"Swordsman","Swordsman","Swordsman","Swordsman","Spearman","Spearman","Bowman","Bowman","Bowman"},
  Story="The orc king waits behind his walls with his royal guard. End the war here, and Ironvale is safe.",
  Goal="Break the royal guard and destroy the orc king's Castle.",Final=true},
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
   {Shot="Enemy",Text="Here the orc smiths arm every soldier the warband sends. Their guards are the best they have."},
   {Shot="Front",Text="Cross the lava fields. Silence the forge, and the war machine starves."}},
  Outro={
   {Shot="Ruins",Text="The forge falls silent. Its fires gutter and die for the first time in a hundred years."},
   {Shot="Rise",Text="Only the orc king remains, waiting behind his walls with his royal guard. It ends there."}}},
 C6={Intro={
   {Shot="Overview",Text="The last stronghold of the orc king. Every warrior he has left stands on these walls."},
   {Shot="Enemy",Text="His royal guard is already in the field: nine veterans of every war he has fought."},
   {Shot="Front",Text="Everything you built led here. Every farm, every soldier, every battle won."},
   {Shot="Home",Text="End the war, commander. Ironvale is watching."}},
  Outro={
   {Shot="Ruins",Text="The orc king's castle falls. His crown lies in the ashes of his throne room."},
   {Shot="Front",Text="The warbands scatter into the wild lands. They will not return for a generation."},
   {Shot="Rise",Text="From the border farms to the fire mountain, they speak one name. Hero of Ironvale."}}},
}
K.ById={};for i,c in ipairs(K.Chapters)do c.Number=i;K.ById[c.Id]=c;c.Intro=scenes[c.Id].Intro;c.Outro=scenes[c.Id].Outro end

-- Keeps only known chapter ids (profile data is untrusted after load).
function K.normalize(raw)
 local out={}
 if typeof(raw)=="table"then for id,v in raw do if K.ById[id]and v==true then out[id]=true end end end
 return out
end
function K.unlocked(done,id)
 local c=K.ById[id];if not c then return false end
 return c.Number==1 or done[K.Chapters[c.Number-1].Id]==true
end
-- Marks a chapter won. Returns true the first time only.
function K.complete(done,id)
 if not K.ById[id]or done[id]then return false end
 done[id]=true;return true
end

function K.allWon(done)
 for _,c in K.Chapters do if done[c.Id]~=true then return false end end
 return true
end
function K.test()
 local done=K.normalize({C1=true,Nope=true,C2="yes"})
 assert(done.C1 and not done.Nope and not done.C2)
 assert(K.unlocked(done,"C1")and K.unlocked(done,"C2")and not K.unlocked(done,"C3")and not K.unlocked(done,"X"))
 assert(K.complete(done,"C2")and not K.complete(done,"C2")and K.unlocked(done,"C3"))
 assert(#K.Chapters==6 and K.Chapters[6].Final)
 assert(not K.allWon(done)and K.allWon({C1=true,C2=true,C3=true,C4=true,C5=true,C6=true}))
 for _,c in K.Chapters do assert(#c.Intro>=(c.Id=="C1"and 2 or 3)and #c.Outro>=2,c.Id)end
 return "RTSCampaign: 6/6 checks passed"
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
