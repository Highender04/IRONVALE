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
-- Pass 212 (characters, RTSStoryCast): Allies = cast ids commanding the allied bots in slot order (they take that
-- character's name and Covenant); Foes = cast ids for the enemy bots. Beat.Speaker / Beat.LaunchSpeaker voice the
-- warning and the launch. Lines = in-battle dialogue by event (RTSStoryDirector): Start (when control returns),
-- EnemyHalf (an enemy Castle drops below half), EnemyDown, AllyHurt, CastleLow; each a list of {speaker, text}.
-- Events without lines use the speaker's Barks.
K.Chapters={
 {Id="C1",Title="The Border Farms",Mode="Singleplayer",Difficulty="Easy",Map="Story: The Border Farms",Reward=40,Foes={"Grask"},
  Story="Grask the Burner's raiders are burning Ironvale's border farms. Captain Brenna gives you the old castle: plant your fields and drive them out.",
  Goal="Destroy the raiders' Castle.",
  Beat={At=80,Warn=25,Units={"Swordsman","Swordsman","Spearman"},Target="Field",Speaker="Tamsin",LaunchSpeaker="Grask",
   Warning="Three of Grask's raiders are heading for the central farmland! Hold the crossing with troops, or plant a second Farm at home while they pass.",
   Launch="Torches up, lads! Burn the middle!"},
  Lines={Start={{"Grask","Ironvale sends a child to guard its fields? I'll burn them slowly, just for you."}},
   EnemyHalf={{"Grask","Fine, fine! Keep your turnips!"}}}},
 {Id="C2",Title="Snowbound Watch",Mode="Singleplayer",Difficulty="Normal",Map="Story: Snowbound Watch",Reward=60,Foes={"Grask"},
  Role="Guard",EnemyUnits={"Spearman","Spearman","Shieldman","Bowman","Bowman"},
  PlayerUnits={{Type="BatteringRam",Count=1},{Type="Swordsman",Count=2},{Type="Spearman",Count=1}},
  Story="Grask fled into the mountains and holds the only pass to his winter camp. You march with a battering ram and a small escort.",
  Goal="Break the guarded pass and destroy the winter camp's Castle.",
  Lines={Start={{"Grask","You followed me up here? The mountain will kill you before I do."}},
   EnemyHalf={{"Grask","This was never my war! They paid me to scout your border!"},{"Brenna","Who paid you, Grask? Who?"}}}},
 {Id="C3",Title="The Orc Vanguard",Mode="Singleplayer",Difficulty="Normal",Map="Story: The Orc Vanguard",Reward=80,Foes={"Grask"},
  EnemyUnits={"Knight","Knight","Swordsman","Swordsman","Bowman"},PlayerUnits={{Type="Spearman",Count=2}},
  Beat={At=120,Warn=35,Speaker="Tamsin",LaunchSpeaker="Grask",
   Warning="Orc riders are gathering! They charge the Castle in 35 seconds, Knights in front. Spearmen beat cavalry: keep yours at home and train more.",
   Launch="Ride them down!"},
  Story="Grask was a scout for something bigger. An orc warband has crossed the river, and he rides with its vanguard.",
  Goal="Survive the vanguard's first push, then take their Castle.",
  Lines={Start={{"Grask","Told you, Ironvale. The orcs are here, and I'm on the winning side now."}},
   EnemyHalf={{"Grask","No, no, no. The warlords promised me this would be easy!"}}}},
 {Id="C4",Title="Brothers in Arms",Mode="Singleplayer2v2",Difficulty="Normal",Map="Story: Brothers in Arms",Reward=100,Allies={"Aldric"},Foes={"Hollis","Vane"},
  Story="Lord Aldric of Eastmarch rides to your side. Together you face Sir Hollis Crane and Lady Mira Vane, two lords who sold their swords to the orcs.",
  Goal="Fight beside Lord Aldric and destroy both enemy Castles.",
  Lines={Start={{"Aldric","Riders, with me! Commander, let's see who reaches a traitor's gate first."},{"Hollis","Aldric Varn. Still playing at knights?"}},
   EnemyHalf={{"Vane","Hollis! They're on my walls! Where are your men?"}}}},
 {Id="C5",Title="Fire Mountain",Mode="Singleplayer",Difficulty="Boss",Map="Story: Fire Mountain",Reward=160,Foes={"Gorza"},
  Boss={Name="Gorza Ironhand",Title="Forgemaster of the Orcs",Style="builds a fortress economy, then rolls out siege behind heavy infantry",Covenant="RoyalEngineers"},
  Story="Every orc blade comes from one forge inside Fire Mountain, and Gorza Ironhand runs it.",
  Goal="Defeat Gorza Ironhand and destroy the forge Castle.",
  Lines={Start={{"Gorza","Another little lord come to see my forge? Stay a while. I'll make you into nails."}},
   EnemyHalf={{"Gorza","You dent my walls? I'll forge thicker ones!"}}}},
 {Id="C6",Title="The Iron Crown",Mode="Singleplayer",Difficulty="Hard",Map="Story: The Iron Crown",Reward=140,Foes={"Urzag"},
  EnemyUnits={"Swordsman","Swordsman","Swordsman","Swordsman","Spearman","Spearman","Bowman","Bowman","Bowman"},
  Story="Urzag Tuskcrown, king of the orcs, waits behind his walls with his royal guard. Break him and the warbands scatter.",
  Goal="Break the royal guard and destroy the orc king's Castle.",
  Lines={Start={{"Urzag","My royal guard has eaten better armies than yours, little kingdom."}},
   EnemyHalf={{"Urzag","You fight like an orc. Who taught you that?"}}}},
 {Id="C7",Title="Ravens over the Moor",Mode="Singleplayer2v2",Difficulty="Hard",Map="Ravenmoor",Reward=150,Allies={"Aldric"},Foes={"Sable"},
  Story="The orc king's crown bore a raven seal: Duke Morvane, Lord Aldric's own uncle, armed the orcs. His captains hold the fen.",
  Goal="With Lord Aldric, destroy both of the Duke's moorland Castles.",
  Lines={Start={{"Aldric","No mercy for ravens today. Not even familiar ones."},{"Sable","Young Lord Aldric. Your uncle sends his regards, and his knights."}},
   EnemyHalf={{"Sable","Hold the fen! The Duke will hang anyone who runs!"}},
   EnemyDown={{"Aldric","Captain Sable taught me to ride. I hope he learned something today."}}}},
 {Id="C8",Title="Millbrook Burning",Mode="Singleplayer2v2",Difficulty="Hard",Map="Millbrook Downs",Reward=160,Allies={"Isolde"},Foes={"Morvane"},
  Story="Morvane's men are burning the mill country to starve the capital. Lady Isolde Wren, Warden of Kingsreach, joins you at the lake.",
  Goal="With Lady Isolde, take the middle of the lake and destroy both enemy Castles.",
  Lines={Start={{"Isolde","Archers to the walls. Commander, the island is yours to take."},{"Morvane","The Warden of Kingsreach? Isolde, you of all people should know which side wins."}},
   EnemyHalf={{"Morvane","Burn the mills! If I can't have the capital, it starves!"}}}},
 {Id="C9",Title="The Frozen Pass",Mode="Singleplayer",Difficulty="Hard",Map="Frostfang Pass",Reward=170,Foes={"Fenn"},
  Story="Morvane's courier flees through the frozen pass with orders for his last army. Tamsin is on his trail.",
  Goal="Fight through the pass and destroy the courier's Castle.",
  Lines={Start={{"Fenn","Turn back! The pass is closing, and the Duke pays his garrison well!"}},
   EnemyHalf={{"Tamsin","He's burning papers in the fort! Hurry, commander!"}}}},
 {Id="C10",Title="The Raven Duke",Mode="Singleplayer",Difficulty="Boss",Map="Amberleaf Hollow",Reward=260,Foes={"Morvane"},
  Boss={Name="Duke Morvane",Title="The Raven Duke",Style="raids every unguarded field, steals the middle and hits with fast cavalry",Covenant="MarchingOrders"},
  Story="Cornered in his own hunting grounds, the Raven Duke fights like no orc ever did: fast, cruel and everywhere at once.",
  Goal="Defeat Duke Morvane and destroy his Castle.",
  Lines={Start={{"Morvane","Every field you leave alone is mine. Shall we begin?"}},
   EnemyHalf={{"Morvane","Clever. My nephew chose his friends well, for once."}}}},
 {Id="C11",Title="Banners of Kingsreach",Mode="Singleplayer3v3",Difficulty="Hard",Map="Kingsreach Plains",Reward=180,Allies={"Aldric","Isolde"},Foes={"Selka"},
  Story="Morvane's last words named his master: the Ashen King, waking in the burnt east. Aldric and Isolde rally the lords of Kingsreach to your banner.",
  Goal="Lead Lord Aldric and Lady Isolde and destroy all three enemy Castles.",
  Lines={Start={{"Aldric","Eastmarch rides on the left!"},{"Isolde","Kingsreach holds the right."},{"Selka","Burn it all. The Ashen King wants only ash."}},
   EnemyHalf={{"Selka","Fall back to the next valley. Make them pay for every step."}}}},
 {Id="C12",Title="The Saltwind Coast",Mode="Singleplayer2v2",Difficulty="Hard",Map="saltwind coast",Reward=190,Allies={"Aldric"},
  Story="Ash-sailed ships land raiders along the coast. Burn their beachheads with Lord Aldric before the Ashen King has a harbour.",
  Goal="With Lord Aldric, destroy both coastal Castles.",
  Lines={Start={{"Aldric","Hit them before they finish digging in! My horses hate sand, so let's be quick."}}}},
 {Id="C13",Title="The Cinder Divide",Mode="Singleplayer3v3",Difficulty="Hard",Map="Cinder Divide",Reward=210,Allies={"Aldric","Isolde"},Foes={"Selka"},
  Story="The road east crosses the Cinder Divide, where Marshal Selka has dug in. Every valley is a fortress.",
  Goal="Break the marshals' line and destroy all three Castles.",
  Lines={Start={{"Isolde","Patience. Let them come to our archers first."},{"Selka","Three strongholds. You'll break on the first."}},
   EnemyHalf={{"Selka","Hold! The King is watching!"}}}},
 {Id="C14",Title="Last Light",Mode="Singleplayer",Difficulty="Hard",Map="Snowy Valley",Reward=230,Foes={"Edric"},
  Story="The last free valley before the steppe. Its warden is Edric Hale, Captain Brenna's brother, and the ash has taken him.",
  Goal="Take the valley and destroy the warden's Castle.",
  Lines={Start={{"Edric","Brenna? You shouldn't have come. The ash remembers everything I ever knew."}},
   EnemyHalf={{"Edric","Sister... the King's voice is so loud. Make it stop."},{"Brenna","Hold on, Edric. We're coming."}}}},
 {Id="C15",Title="The Ashen King",Mode="Singleplayer3v3",Difficulty="Boss",Map="Ashen Steppes",Reward=400,Allies={"Aldric","Isolde"},Foes={"Vhar","Selka"},
  Boss={Name="Vhar",Title="the Ashen King",Style="wizards and siege behind an elite guard, with two marshals who fight just as well",Covenant="EmberCovenant"},
  Story="On the burnt steppe the Ashen King waits with his marshals. Aldric, Isolde and every lord of Ironvale ride with you.",
  Goal="Defeat the Ashen King and destroy all three enemy Castles.",Final=true,
  Lines={Start={{"Brenna","End this war, commander. Ironvale is watching."},{"Vhar","Come, then. Burn with the rest."}},
   EnemyHalf={{"Vhar","You... are not like the others."}}}},
 -- Side story: optional, opens after chapter III, outside the Hero of Ironvale count (Side=true).
 -- After: the chapter that unlocks it. AltMaps: fallbacks when Map is missing. PlayerGold/EnemyGold: extra
 -- starting gold. NavalFocus: the enemy bot goes navy first (Dockyard, chain, coastal guns).
 {Id="S1",Title="The Harbour of Ironvale",Mode="Singleplayer",Difficulty="Normal",Map="Story: The Harbour of Ironvale",AltMaps={"Pine Highlands","Map by quinten200411"},Reward=70,
  Side=true,After="C3",PlayerGold=150,EnemyGold=180,NavalFocus=true,Role="Guard",Foes={"Gull"},
  Beat={At=180,Warn=30,Units={"PatrolShip","PatrolShip"},Target="Harbour",Speaker="Tamsin",LaunchSpeaker="Gull",
   Warning="Black Gull's warships are coming out of the channel in 30 seconds! A Coastal Battery guards your quay; a Fire Ship burns through a packed fleet.",
   Launch="Out through the chain, lads! Sink their quay!"},
  Story="While the orcs march, Black Gull's raiders have taken Ironvale's old harbour. They chained the narrow channel and their warships rule the bay. You hold the fishing coast: build a Dockyard and take the harbour back.",
  Goal="Win the open sea, burn the chain across the harbour channel and destroy the raiders' harbour Castle.",
  Lines={Start={{"Brenna","Ships are just castles that float, commander. Build a Dockyard on the quay and show them."},{"Gull","Fishermen with a Dockyard? My chain has held better fleets than yours."}},
   EnemyHalf={{"Gull","The chain's gone? Cut the moorings, we're leaving!"},{"Tamsin","They're running for the open sea! Finish the harbour fort!"}},
   EnemyDown={{"Brenna","The harbour of Ironvale is ours again."}}}},
}
-- Cutscenes (RTSCutscene): Intro plays as the chapter's battle opens, Outro after a win. Speaker: a cast id (none = narration).
-- Shots: Overview (whole field) | Enemy (their Castle) | Home (yours) | Front (between) | Ruins (their fallen Castle) | Rise (up from yours)
local function S(shot,speaker,text)return{Shot=shot,Speaker=speaker,Text=text}end
local scenes={
 C1={Intro={ -- two shots: the first chapter hands over control fast
   S("Enemy","Tamsin","Smoke over the border farms, Captain. Grask the Burner's raiders have built a camp on our own fields."),
   S("Home","Brenna","Then we take the fields back. Plant your Farms, raise the levy and drive them out, commander.")},
  Outro={
   S("Ruins","Brenna","The camp burns. The border farms are safe tonight."),
   S("Rise","Tamsin","Grask got away, Captain. His tracks lead north, into the mountains.")}},
 C2={Intro={
   S("Overview","Tamsin","Grask's winter camp is up this valley. Spears and shields hold the only pass."),
   S("Enemy","Brenna","Arrows won't crack a shield wall. That's what the ram is for."),
   S("Front","Brenna","Keep the escort around the ram, break the pass, then hit the camp.")},
  Outro={
   S("Ruins","Tamsin","Strange banners in the ruins, Captain. Black iron and orc tusks."),
   S("Rise","Brenna","Grask was only a scout. Something bigger is marching behind him.")}},
 C3={Intro={
   S("Enemy","Tamsin","Orcs, Captain! A whole warband across the river, and their riders are already on the field."),
   S("Front","Brenna","They won't wait for you to be ready. Spears to the front. Horses hate spears."),
   S("Home","Brenna","Break their first charge, then march on their camp. Ironvale does not kneel.")},
  Outro={
   S("Ruins","Brenna","The vanguard breaks. The orcs flee across the river, howling for their warlords."),
   S("Rise","Aldric","Hail, Ironvale! Lord Aldric of Eastmarch, and two hundred riders who'd rather fight beside you than watch.")}},
 C4={Intro={
   S("Overview","Brenna","Two lords of our own realm sold their swords to the orcs: Sir Hollis Crane and Lady Mira Vane."),
   S("Home","Aldric","I've hunted with Hollis. He cheats at that too. Guard my flank and I'll guard yours."),
   S("Enemy","Brenna","Two castles, two traitors. Bring both down and the orcs lose their friends.")},
  Outro={
   S("Ruins","Aldric","Their banners are down and their soldiers kneel. Not bad for a border commander."),
   S("Rise","Tamsin","A prisoner talked: every orc blade comes from one forge, deep inside Fire Mountain.")}},
 C5={Intro={
   S("Overview","Tamsin","Fire Mountain. Rivers of lava, ash in the air, and that hammer never stops."),
   S("Enemy","Brenna","Gorza Ironhand. She out-builds everyone and walls in everything. Then her siege engines come."),
   S("Front","Brenna","Don't let her grow. Take the middle, burn her fields and strike before the rams roll out.")},
  Outro={
   S("Ruins","Brenna","Gorza's forge falls silent. Its fires die for the first time in a hundred years."),
   S("Rise","Tamsin","Only the orc king is left, Captain. Urzag, behind his walls.")}},
 C6={Intro={
   S("Overview","Brenna","Urzag Tuskcrown's last stronghold. Every warrior he has left stands on those walls."),
   S("Enemy","Urzag","Come, little kingdom. Nine of my royal guard wait outside the gate. They are hungry."),
   S("Front","Brenna","Break the guard and the king breaks with it.")},
  Outro={
   S("Ruins","Brenna","Urzag falls. In the ashes of his throne room lies his crown."),
   S("Front","Aldric","Let me see that. This raven, stamped inside it... that's my uncle's seal."),
   S("Rise","Brenna","Duke Morvane. The orcs were never the real enemy. They were armed, paid and sent.")}},
 C7={Intro={
   S("Overview","Tamsin","Ravenmoor. Mist on the fen and black banners on every hill."),
   S("Enemy","Aldric","My uncle's captains. I grew up with these men. They taught me to ride."),
   S("Home","Brenna","Then you know how they fight. Take the fen together and the Duke goes blind in the west.")},
  Outro={
   S("Ruins","Aldric","The moor is ours. I thought I'd feel better than this."),
   S("Rise","Tamsin","Smoke on the southern sky! The Duke is burning the mill country to starve the capital.")}},
 C8={Intro={
   S("Overview","Brenna","Millbrook. The mills that feed the capital stand on one lake, and the Duke's torches are already lit."),
   S("Home","Isolde","Isolde Wren, Warden of Kingsreach. Lord Aldric speaks well of you. Let's see if he's right."),
   S("Front","Isolde","Whoever holds the island holds the farms. I'll cover the bridges. You take the middle.")},
  Outro={
   S("Ruins","Isolde","The mills stand and the capital eats this winter. Aldric was right about you."),
   S("Rise","Tamsin","A rider is fleeing for the mountains with the Duke's orders! I'm after him!")}},
 C9={Intro={
   S("Overview","Tamsin","Frostfang Pass. One road through the ice. The courier's ahead, I can see his tracks."),
   S("Enemy","Tamsin","He made it to a mountain fort and called out the garrison. Sorry, Captain."),
   S("Front","Brenna","Every bend is a place to hold, or to be ambushed. Choose well.")},
  Outro={
   S("Ruins","Tamsin","Got the orders! They name the Duke's last refuge: Amberleaf Hollow."),
   S("Rise","Brenna","Then the Raven Duke waits there, and he doesn't intend to lose.")}},
 C10={Intro={
   S("Overview","Brenna","Amberleaf Hollow, the Duke's hunting grounds. He knows every path around that lake."),
   S("Enemy","Morvane","Aldric's little commander. Do you know why I armed the orcs? Because kingdoms are bought, not won."),
   S("Home","Brenna","Guard your farms, hold the causeway, and never leave an army idle. He won't give you a second chance.")},
  Outro={
   S("Ruins","Brenna","The Raven Duke falls."),
   S("Front","Morvane","Fools. I only ever served a greater master. The Ashen King wakes..."),
   S("Rise","Aldric","It's over, uncle. Commander, whatever he served, we finish it together.")}},
 C11={Intro={
   S("Overview","Isolde","Kingsreach. The lords of the realm muster here, and today they ride under your banner."),
   S("Enemy","Tamsin","The Ashen King's vanguard got here first. Three camps in three valleys, led by a Marshal Selka."),
   S("Front","Brenna","Win the cross valleys and the lanes will follow. Lead them, commander.")},
  Outro={
   S("Ruins","Isolde","The vanguard is gone, and Kingsreach marches with you."),
   S("Rise","Tamsin","Grey sails on the coast! The Ashen King wants a harbour.")}},
 C12={Intro={
   S("Overview","Tamsin","The Saltwind Coast. Raiders pour off grey ships and dig in on the beaches."),
   S("Enemy","Brenna","Two beachheads, growing by the hour. If they join up, the coast is lost."),
   S("Home","Aldric","My riders on sand. Well, horses have learned stranger things. Let's strike both before the next fleet lands.")},
  Outro={
   S("Ruins","Aldric","The beachheads burn and the grey fleet turns back to sea."),
   S("Rise","Brenna","Only the Cinder Divide stands between us and the steppe.")}},
 C13={Intro={
   S("Overview","Tamsin","The Cinder Divide. Black rock, red rivers, and every valley is a fortress."),
   S("Enemy","Selka","Three strongholds, three garrisons. Ironvale will break on the first."),
   S("Front","Isolde","Don't charge the walls. Starve them, flank them and take them one by one.")},
  Outro={
   S("Ruins","Brenna","The line is broken. The road east is open."),
   S("Rise","Brenna","One valley left before the steppe: Last Light. Its warden is my brother, Edric.")}},
 C14={Intro={
   S("Overview","Tamsin","Last Light, the final free valley before the burnt steppe."),
   S("Enemy","Brenna","Edric held this valley for the king for twenty years. Now ash runs in his veins."),
   S("Home","Brenna","Don't hold back on my account, commander. He wouldn't want you to.")},
  Outro={
   S("Ruins","Edric","Brenna... the ash is gone. I can think again."),
   S("Rise","Brenna","He told us what waits on the steppe: the Ashen King, his marshal, and everything they have left. It ends there.")}},
 C15={Intro={
   S("Overview","Brenna","The Ashen Steppes. Black valleys around a crown of basalt."),
   S("Enemy","Vhar","I burned kingdoms older than yours, little commander. Yours will be ash by nightfall."),
   S("Front","Aldric","Eastmarch is with you. To the end."),
   S("Home","Isolde","Kingsreach too. Every farm you built and every battle you won led here.")},
  Outro={
   S("Ruins","Brenna","The Ashen King falls, and the ash blows away on the wind."),
   S("Front","Aldric","From the border farms to the burnt steppe. Not bad, commander. Not bad at all."),
   S("Rise","Tamsin","They're saying one name across the whole kingdom, Captain. Hero of Ironvale.")}},
}
scenes.S1={Intro={
   S("Overview","Tamsin","The bay of Ironvale. Whoever holds the water holds the coast."),
   S("Enemy","Tamsin","Black Gull holds the old harbour. His chain closes the narrow channel, and his warships wait behind it."),
   S("Home","Brenna","Build a Dockyard on our quay and win the open sea first. A Fire Ship burns through that chain."),
   S("Front","Gull","Come and knock, fishermen. The chain doesn't open for anyone.")},
  Outro={
   S("Ruins","Brenna","The chain sinks, their fleet burns and the bay is ours again."),
   S("Rise","Tamsin","The fishing boats will be back in the harbour by morning!")}}
-- Pass 213: what is on the line. Stakes: what is lost if this battle is lost. Pledge: what joins your claim to the
-- empty throne when it is won (the Story page counts them; the last one is the crown).
local stakes={
 C1={"The border farms that feed half of Ironvale.","The border villages rally to your banner."},
 C2={"Grask escapes to raid again before spring.","The mountain watchmen swear to you."},
 C3={"The orcs break through to the old castle and the crown inside it.","Lord Aldric of Eastmarch and his riders."},
 C4={"Two traitor lords hand the orcs the eastern roads.","The soldiers of Hollis and Vane kneel to you."},
 C5={"Gorza's forge arms every orc in the north.","The free smiths of the mountain forge for you."},
 C6={"Urzag's warbands raid until the crown has no kingdom left.","The north is free of orcs."},
 C7={"Duke Morvane's spies see every move the realm makes.","The fenfolk of Ravenmoor."},
 C8={"The capital starves this winter if the mills burn.","Lady Isolde Wren and the banners of Kingsreach."},
 C9={"The Duke's last army marches if his orders arrive.","The Duke's secret letters."},
 C10={"Duke Morvane seizes the empty throne.","The Duke's lands and banners."},
 C11={"The lords of Kingsreach die before they can choose a ruler.","Every lord of Kingsreach backs your claim."},
 C12={"The Ashen King gains a harbour and an endless army.","The coast towns light their beacons for you."},
 C13={"The road east stays shut while the ash spreads west.","The road to the steppe."},
 C14={"Edric Hale stays a puppet of the ash forever.","Edric Hale, free again, and the valley of Last Light."},
 C15={"Ironvale burns to ash.","The crown of Ironvale."},
 S1={"The fishing towns starve behind the raiders' chain.","The harbour masters build you a fleet."},
}
-- Interludes: a quiet scene after the chapter's outro, to get to know the people fighting beside you.
local interludes={
 C1={Title="The Old Castle, Night",Lines={
  {"Tamsin","I counted the raiders' tents, Captain. Twenty. And they had maps of every farm we own."},
  {"Brenna","Raiders don't draw maps, Tamsin. Somebody drew them one."},
  {"Tamsin","Someone wants us burned? Why?"},
  {"Brenna","Because the king is dead, and when a king dies the crows come early. Get some sleep, both of you."}}},
 C2={Title="Fire in the Snow",Lines={
  {"Brenna","You did well up there, commander. My brother Edric would have liked you."},
  {"Tamsin","The Warden of Last Light? You never talk about him, Captain."},
  {"Brenna","Twenty years he's guarded the far east valley. He sends me one letter every winter."},
  {"Brenna","This winter, he didn't."}}},
 C3={Title="The Eastmarch Riders",Lines={
  {"Aldric","So this is the border commander everyone whispers about. Shorter than the songs."},
  {"Brenna","There are songs already?"},
  {"Aldric","There will be. I'm a terrible singer, but a loyal friend. Eastmarch rides with you, commander."},
  {"Aldric","My uncle the Duke says the crown should go to someone experienced. I say it should go to someone who shows up."}}},
 C4={Title="Spoils of Treason",Lines={
  {"Aldric","Hollis kept saying 'he promised us lands'. He wouldn't say who."},
  {"Brenna","Someone is buying lords with a crown they don't own yet."},
  {"Aldric","Then they'll have to outbid all of us. Starting with me."}}},
 C6={Title="The Raven Seal",Lines={
  {"Aldric","My uncle taught me to ride. He paid for my first sword. And he paid for those orcs."},
  {"Brenna","You can stay behind, my lord. No one would blame you."},
  {"Aldric","I would. If Morvane wants the crown, he'll have to take it through Eastmarch. Through me."}}},
 C8={Title="Two Wardens",Lines={
  {"Isolde","Kingsreach has backed three claimants to the throne in my lifetime. All three are dead."},
  {"Aldric","Cheerful, isn't she?"},
  {"Isolde","Practical. Win the lakes and you win the lords. Win the lords and the council crowns you, commander."},
  {"Isolde","This time I intend to back someone who lives."}}},
 C10={Title="Ashes of a Raven",Lines={
  {"Aldric","He was my family. Whatever else he was."},
  {"Brenna","Grieve tomorrow, my lord. Tonight we read his letters."},
  {"Tamsin","Captain... the Duke's letters are addressed to Last Light. To your brother."},
  {"Brenna","...Edric."}}},
 C13={Title="Before Last Light",Lines={
  {"Brenna","Tomorrow we march on my brother's valley. If the ash has him, commander, don't spare him for my sake."},
  {"Isolde","And if he can be saved?"},
  {"Brenna","Then I'll owe this commander more than I can ever repay."}}},
 C14={Title="Brother and Sister",Lines={
  {"Edric","I heard his voice for months, Brenna. Vhar. He promised the realm peace, if it would burn first."},
  {"Brenna","You're home now. That's all that matters."},
  {"Edric","No. He's marching west. End it on the steppe, commander, or there won't be a throne left to crown anyone on."}}},
 C15={Title="The Crowning",Lines={
  {"Brenna","The council has chosen, commander. Every banner in the realm stands behind you."},
  {"Aldric","I told them you'd show up. You always did."},
  {"Isolde","Long may you reign."},
  {"Tamsin","I'm writing all of this down. Somebody has to tell the story right."}}},
}
K.ById={};for i,c in ipairs(K.Chapters)do c.Number=i;c.Act=not c.Side and math.floor((i-1)/5)+1 or nil;K.ById[c.Id]=c;c.Intro=scenes[c.Id].Intro;c.Outro=scenes[c.Id].Outro
 c.Stakes,c.Pledge=stakes[c.Id][1],stakes[c.Id][2];c.Interlude=interludes[c.Id]end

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
-- Pass 213: banners pledged to your claim (main chapters won) and what they are, in story order.
function K.pledges(done)local n=0;for _,c in K.main()do if done[c.Id]then n+=1 end end;return n end
function K.pledgeList(done)local t={};for _,c in K.Chapters do if done[c.Id]then t[#t+1]=c.Pledge end end;return t end
-- Pass 212: the lines for a story event, or the speaker's own bark ({{speaker,text}} or nil).
function K.lines(chapter,event,speaker)
 local list=chapter and chapter.Lines and chapter.Lines[event]
 if list then return list end
 local who=require(script.Parent.RTSStoryCast).get(speaker)
 local bark=who and who.Barks and who.Barks[event]
 return bark and{{speaker,bark}}or nil
end
function K.test()
 local Cast=require(script.Parent.RTSStoryCast)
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
 -- pass 212: every speaker is in the cast; allied bots are ally characters, one per allied slot
 for _,c in K.Chapters do
  for _,s in c.Intro do assert(s.Speaker==nil or Cast.get(s.Speaker),c.Id.." intro "..tostring(s.Speaker))end
  for _,s in c.Outro do assert(s.Speaker==nil or Cast.get(s.Speaker),c.Id.." outro "..tostring(s.Speaker))end
  for _,list in c.Lines or{}do for _,l in list do assert(Cast.get(l[1])and typeof(l[2])=="string",c.Id.." line "..tostring(l[1]))end end
  for _,id in c.Foes or{}do assert(Cast.get(id),c.Id.." foe "..id)end
  local allies=c.Mode=="Singleplayer2v2"and 1 or c.Mode=="Singleplayer3v3"and 2 or 0
  assert(#(c.Allies or{})==allies,c.Id.." allies for "..c.Mode)
  for _,id in c.Allies or{}do assert(Cast.get(id)and Cast.get(id).Ally,c.Id.." ally "..id)end
  if c.Beat then assert(Cast.get(c.Beat.Speaker)and(c.Beat.LaunchSpeaker==nil or Cast.get(c.Beat.LaunchSpeaker)),c.Id.." beat speaker")end
  -- pass 213: every chapter says what is at stake and what it wins; interludes are spoken by the cast
  assert(typeof(c.Stakes)=="string"and typeof(c.Pledge)=="string",c.Id.." stakes")
  if c.Interlude then assert(c.Interlude.Title and #c.Interlude.Lines>=3,c.Id.." interlude");for _,l in c.Interlude.Lines do assert(Cast.get(l[1]),c.Id.." interlude "..l[1])end end
 end
 local n=0;for _,c in K.Chapters do if c.Interlude then n+=1 end end;assert(n>=10,"interludes")
 assert(K.pledges({C1=true,C3=true,S1=true})==2 and #K.pledgeList({C3=true})==1)
 assert(K.lines(K.ById.C4,"AllyHurt","Aldric")[1][1]=="Aldric"and K.lines(K.ById.C1,"Start")[1][1]=="Grask"and K.lines(K.ById.C1,"AllyHurt","Nobody")==nil)
 return "RTSCampaign: 14/14 checks passed"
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
  for _,id in c.Allies or{}do local cov=require(script.Parent.RTSStoryCast).get(id).Covenant;assert(cov==nil or table.find(C.King.PerkOrder,cov),c.Id.." covenant "..tostring(cov))end
 end
 return "RTSCampaign: story units valid"
end
return K
