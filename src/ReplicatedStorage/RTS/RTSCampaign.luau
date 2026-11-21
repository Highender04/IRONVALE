-- Story mode: "The Ironvale Chronicle". Each chapter is a Singleplayer battle against bots with a
-- fixed map, difficulty and twist. Chapters unlock in order; the first win pays Royal Gold.
-- Progress lives in profile Data.Campaign as {[chapterId]=true}.
local K={}
K.Name="The Ironvale Chronicle"
K.FinalTitle="StoryHero" -- medal granted by the last chapter (RTSEarnedTitles / RTSProgressionRules87)
-- Map: preferred battlefield (falls back to any map of the mode). EnemyUnits: free head start for enemy bots.
K.Chapters={
 {Id="C1",Title="The Border Farms",Mode="Singleplayer",Difficulty="Easy",Map="Pine Highlands",Reward=40,
  Story="Raiders from the north are burning the border farms. Raise a Builder, plant your fields and drive them back.",
  Goal="Destroy the raiders' Castle."},
 {Id="C2",Title="Snowbound Watch",Mode="Singleplayer",Difficulty="Normal",Map="Snowy Valley",Reward=60,
  Story="The raiders fled into the mountains. Their winter camp hides in the snow valley. Follow them before the passes close.",
  Goal="Destroy the winter camp's Castle."},
 {Id="C3",Title="The Orc Vanguard",Mode="Singleplayer",Difficulty="Normal",Map="Map by quinten200411",Reward=80,
  EnemyUnits={"Swordsman","Swordsman","Swordsman","Bowman","Bowman"},
  Story="The raiders were scouts. An orc warband marches behind them, and its vanguard is already on the field.",
  Goal="Survive the vanguard's first push, then take their Castle."},
 {Id="C4",Title="Brothers in Arms",Mode="Singleplayer2v2",Difficulty="Normal",Reward=100,
  Story="A neighbouring lord rides to your side. Together you face two warlords who have joined the orcs.",
  Goal="Fight beside your ally and destroy both enemy Castles."},
 {Id="C5",Title="Fire Mountain",Mode="Singleplayer",Difficulty="Hard",Map="Volcano 1v1 By lightburt",Reward=120,
  Story="The warband's forge burns inside the volcano. Its smiths arm every soldier the orcs send.",
  Goal="Cross the lava fields and destroy the forge Castle."},
 {Id="C6",Title="The Iron Crown",Mode="Singleplayer",Difficulty="Hard",Reward=200,
  EnemyUnits={"Swordsman","Swordsman","Swordsman","Swordsman","Spearman","Spearman","Bowman","Bowman","Bowman"},
  Story="The orc king waits behind his walls with his royal guard. End the war here, and Ironvale is safe.",
  Goal="Break the royal guard and destroy the orc king's Castle.",Final=true},
}
K.ById={};for i,c in ipairs(K.Chapters)do c.Number=i;K.ById[c.Id]=c end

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

function K.test()
 local done=K.normalize({C1=true,Nope=true,C2="yes"})
 assert(done.C1 and not done.Nope and not done.C2)
 assert(K.unlocked(done,"C1")and K.unlocked(done,"C2")and not K.unlocked(done,"C3")and not K.unlocked(done,"X"))
 assert(K.complete(done,"C2")and not K.complete(done,"C2")and K.unlocked(done,"C3"))
 assert(#K.Chapters==6 and K.Chapters[6].Final)
 return "RTSCampaign: 4/4 checks passed"
end
return K
