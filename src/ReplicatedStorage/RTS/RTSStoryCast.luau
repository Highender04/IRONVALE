-- Pass 212: the people of "The Ironvale Chronicle". Speakers in cutscenes, in-battle dialogue and the tutorial.
-- Allies (Ally=true) can command an allied bot in a 2v2 or 3v3 chapter: the bot takes their name and Covenant.
-- Barks: default in-battle lines for story events (RTSStoryDirector): AllyHurt, EnemyDown, CastleLow.
local Cast={}
Cast.People={
 Brenna={Name="Captain Brenna Hale",Title="Marshal of Ironvale",Color=Color3.fromRGB(96,150,214),Icon="Sword",
  Barks={CastleLow="They're at our walls! Bring your troops home, commander!",EnemyDown="One down. Keep the pressure on."}},
 Tamsin={Name="Tamsin Reed",Title="Border Scout",Color=Color3.fromRGB(124,196,112),Icon="Flag"},
 Aldric={Name="Lord Aldric Varn",Title="Lord of Eastmarch",Color=Color3.fromRGB(232,172,70),Icon="Horse",Ally=true,Covenant="MarchingOrders",
  Barks={AllyHurt="They're at my gates, commander! I could use a hand over here!",EnemyDown="Ha! One banner down. Who's next?"}},
 Isolde={Name="Lady Isolde Wren",Title="Warden of Kingsreach",Color=Color3.fromRGB(176,136,226),Icon="Bow",Ally=true,Covenant="RoyalGuard",
  Barks={AllyHurt="My walls are holding. Barely. Send what you can.",EnemyDown="One stronghold down. Don't celebrate yet."}},
 Grask={Name="Grask the Burner",Title="Raider Chief",Color=Color3.fromRGB(200,96,60),Icon="Flame"},
 Hollis={Name="Sir Hollis Crane",Title="Turncoat Lord",Color=Color3.fromRGB(150,120,90),Icon="Castle"},
 Vane={Name="Lady Mira Vane",Title="Turncoat Lady",Color=Color3.fromRGB(160,100,120),Icon="Castle"},
 Gorza={Name="Gorza Ironhand",Title="Forgemaster of the Orcs",Color=Color3.fromRGB(214,116,52),Icon="Siege"},
 Urzag={Name="Urzag Tuskcrown",Title="King of the Orcs",Color=Color3.fromRGB(128,150,72),Icon="Crown"},
 Sable={Name="Captain Sable",Title="Raven Captain",Color=Color3.fromRGB(110,110,140),Icon="Wing"},
 Morvane={Name="Duke Corvin Morvane",Title="The Raven Duke",Color=Color3.fromRGB(96,92,132),Icon="Wing"},
 Fenn={Name="Fenn",Title="The Duke's courier",Color=Color3.fromRGB(150,170,190),Icon="Hourglass"},
 Selka={Name="Marshal Selka",Title="Marshal of the Ash",Color=Color3.fromRGB(156,150,146),Icon="Tower"},
 Edric={Name="Edric Hale",Title="Warden of Last Light",Color=Color3.fromRGB(184,186,206),Icon="Ward"},
 Gull={Name="Black Gull",Title="Raider of the Bay",Color=Color3.fromRGB(70,118,150),Icon="Flag"}, -- side story S1
 Vhar={Name="Vhar",Title="The Ashen King",Color=Color3.fromRGB(236,96,44),Icon="Magic"},
}
-- The tutorial (the guided first match) is the Chronicle's prologue: Brenna teaches the new commander.
-- Pass 213: what is on the line. The old king died without an heir; the lords will crown whoever holds the realm
-- together. Every chapter won brings a pledge (RTSCampaign Pledge) to your claim; the last one brings the crown.
Cast.Premise="Last winter King Aldwin died without an heir. The crown of Ironvale lies in the old castle, and the council of lords will give it to whoever holds the realm together. Raiders, orcs and traitors have smelled the empty throne."
Cast.Prologue={Kicker="PROLOGUE",Title="The Levy",Goal="Build your kingdom and destroy the raiders' Castle.",
 Intro={
  {Shot="Overview",Text="Last winter, King Aldwin died without an heir. His crown lies in the old castle, and no one wears it."},
  {Shot="Home",Speaker="Brenna",Text="So you're the commander the council sent. The lords will crown whoever holds this realm together. Raiders and worse have smelled the empty throne."},
  {Shot="Enemy",Speaker="Tamsin",Text="Raider camp across the field, Captain. A small one. They're burning our hay."},
  {Shot="Front",Speaker="Brenna",Text="A small enemy is the best teacher. Do as I say, commander, and we'll have them gone by supper."}}}
-- Brenna's reason for each opening step (RTSOpeningGuide actions). The step card keeps the exact instruction.
Cast.Lessons={
 ["Guide:Train:Builder"]="A kingdom is built by hands, not banners. Select your Castle and train a Builder.",
 ["Guide:Build:Farm"]="Gold grows in fields. Send the Builder to an empty Farm plot. Every Farm pays you for the whole battle.",
 ["Guide:Site:Farm"]="Good. A Builder works faster with nobody standing on the plot.",
 ["Guide:Build:House"]="No roof, no soldiers. A House makes room for more troops.",
 ["Guide:Train:Swordsman"]="Now steel. Train a Swordsman at the Castle. One soldier is a start. Five is an army.",
 ["Guide:Pass"]="See the pass in the middle? Whoever holds it chooses where the fight happens. Send your Swordsman there.",
 ["Guide:Army"]="Select your troops and give them an order. A soldier standing still is gold wasted.",
 ["Guide:Train:Spearman"]="Horsemen! Spears beat cavalry. Train Spearmen and keep them in front of everyone else.",
 ["Guide:Research"]="A Blacksmith! Open research and see what it can teach your soldiers.",
 ["Guide:Build:Blacksmith"]="Steel needs a forge. Build a Blacksmith and our smiths will teach the troops new tricks.",
 ["Guide:Boats"]="Rivers are roads too. A River Dock on the shore trains ferries and warships.",
 Complete="That's all of it, commander. Grow, gather, strike. Now go and burn that camp.",
 Won="Well fought. The border needs a commander like you. The Chronicle begins in Story mode.",
}
function Cast.get(id)return id and Cast.People[id]end
-- The lesson for a guide action ("Guide:Site:Farm" also matches "Guide:Site:*" style keys by exact id only).
function Cast.lesson(action)return action and Cast.Lessons[action]end
function Cast.test()
 for id,p in Cast.People do assert(p.Name and p.Title and typeof(p.Color)=="Color3"and p.Icon,id)end
 for _,s in Cast.Prologue.Intro do assert(s.Speaker==nil or Cast.get(s.Speaker),s.Speaker)end
 assert(#Cast.Premise>40)
 assert(Cast.People.Aldric.Ally and Cast.People.Isolde.Ally and Cast.People.Aldric.Barks.AllyHurt)
 assert(Cast.lesson("Guide:Train:Builder")and not Cast.lesson(nil))
 return "RTSStoryCast: 4/4 checks passed"
end
return Cast
