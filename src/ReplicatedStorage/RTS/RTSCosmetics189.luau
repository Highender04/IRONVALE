-- Pass 189: daily login rewards + cosmetic skins (shared rules, used by server and client).
-- Cosmetic only: skins never change stats, hitboxes or team readability (team colour always stays).
-- Paid with Royal Gold (the existing out-of-match currency). Stored in profile Data.Cosmetics.
local C={}
local DAY=86400
C.Version=1
C.Skins={
 {Id="DefaultUnits",Default=true,Accent={70,90,140},Target="Units",Name="Standard Issue",Rarity="Common",Price=0,Blurb="Your kingdom's everyday colours."},
 {Id="OrcWarband",Models={Swordsman="OrcSwordsman",Bowman="OrcBowman",Spearman="OrcSpearman",Builder="OrcBuilder"},Accent={78,100,52},Target="Units",Name="Orc Warband",Rarity="Epic",Price=300,Blurb="New models: your Swordsmen, Bowmen, Spearmen and Builders become a tusked orc warband."},
 {Id="SkeletonLegion",Models={Swordsman="SkelSwordsman",Bowman="SkelBowman",Spearman="SkelSpearman",Builder="SkelBuilder"},Accent={60,72,78},Target="Units",Name="Skeleton Legion",Rarity="Legendary",Price=0,Season="S1",SeasonTier=30,Blurb="Season 1 final reward. New models: your Swordsmen, Bowmen, Spearmen and Builders rise as a skeleton legion."},
 -- pass 191: two more model sets per side
 {Id="FrostVanguard",Models={Swordsman="FrostSwordsman",Bowman="FrostBowman",Spearman="FrostSpearman",Builder="FrostBuilder"},Accent={70,104,140},Target="Units",Name="Frost Vanguard",Rarity="Epic",Price=350,Blurb="New models: horned northern warriors in white fur and pale steel, with ice-blue crystal blades."},
 {Id="SunLegion",Models={Swordsman="SunSwordsman",Bowman="SunBowman",Spearman="SunSpearman",Builder="SunBuilder"},Accent={150,104,40},Target="Units",Name="Sun Legion",Rarity="Legendary",Price=450,Blurb="New models: gilded legionaries with crested helms, tower shields and sun-disc hoplons."},
 {Id="DefaultBuildings",Default=true,Models={Castle="KeepCastle"},Accent={70,90,140},Target="Buildings",Name="Kingdom Stone",Rarity="Common",Price=0,Blurb="Warm lanterns and plain banners."},
 {Id="OrcStronghold",Models={Castle="OrcCastle",House="OrcHouse",Barracks="OrcBarracks",Farm="OrcFarm",Watchtower="OrcWatchtower"},Accent={92,74,52},Target="Buildings",Name="Orc Stronghold",Rarity="Legendary",Price=400,Blurb="New models: your Castle, Houses, Barracks, Farms and Watchtowers become a log-and-hide orc stronghold."},
 {Id="Necropolis",Models={Castle="CryptCastle",House="CryptHouse",Barracks="CryptBarracks",Farm="CryptFarm",Watchtower="CryptWatchtower"},Accent={70,96,92},Target="Buildings",Name="Necropolis",Rarity="Legendary",Price=0,Season="S1",SeasonTier=30,Blurb="Season 1 final reward. New models: pale-stone crypts, bone towers and grave-fields lit by ghostfire."},
 {Id="FrostHold",Models={Castle="FrostCastle",House="FrostHouse",Barracks="FrostBarracks",Farm="FrostFarm",Watchtower="FrostWatchtower"},Accent={74,96,120},Target="Buildings",Name="Frost Hold",Rarity="Epic",Price=400,Blurb="New models: snow-capped granite halls, timber longhouses and spired towers lit by caged ice crystals."},
 {Id="SunCourt",Models={Castle="SunCastle",House="SunHouse",Barracks="SunBarracks",Farm="SunFarm",Watchtower="SunWatchtower"},Accent={160,120,50},Target="Buildings",Name="Sun Court",Rarity="Legendary",Price=500,Blurb="New models: a sandstone palace under a golden dome, minarets, colonnades and palm-shaded fields."},
 -- pass 201: story reward, never sold. A crowned, caped King in gold for winning every chapter of the Chronicle.
 {Id="HeroKing",Models={King="HeroKing"},Accent={150,110,40},Target="Units",Name="Hero of Ironvale",Rarity="Legendary",Price=0,Story=true,Blurb="Story reward: win every chapter of The Ironvale Chronicle. Your King wears a tall gold crown, gold pauldrons and a crimson cape."},
 -- pass 190: portrait crests (frame around your commander portrait). Rim = gradient, Gem = jewel colour
 {Id="PlainCrest",Default=true,Target="Crest",Crest={Rim={110,92,66},Rim2={70,58,42},Gem={150,130,100}},Accent={60,52,42},Name="Plain Frame",Rarity="Common",Price=0,Blurb="A simple wooden frame."},
 {Id="BronzeRim",Target="Crest",Crest={Rim={196,128,70},Rim2={120,70,36},Gem={200,80,50}},Accent={110,70,40},Name="Bronze Rim",Rarity="Common",Price=0,Season="S1",SeasonTier=4,Blurb="Season 1 crest. Hammered bronze with a garnet."},
 {Id="OakWreath",Target="Crest",Crest={Rim={120,156,70},Rim2={170,140,70},Gem={240,200,90}},Accent={70,96,48},Name="Oak Wreath",Rarity="Uncommon",Price=0,Season="S1",SeasonTier=8,Blurb="Season 1 crest. Oak leaves bound with gold thread."},
 {Id="SilverRim",Target="Crest",Crest={Rim={220,224,232},Rim2={120,126,136},Gem={80,130,220}},Accent={90,96,110},Name="Silver Rim",Rarity="Rare",Price=0,Season="S1",SeasonTier=13,Blurb="Season 1 crest. Polished silver set with a sapphire."},
 {Id="EmberCrown",Target="Crest",Crest={Rim={240,140,50},Rim2={150,40,20},Gem={255,200,90}},Accent={130,50,24},Name="Ember Crown",Rarity="Rare",Price=0,Season="S1",SeasonTier=18,Blurb="Season 1 crest. Forge-hot iron with a sunstone."},
 {Id="RavenSigil",Target="Crest",Crest={Rim={70,70,84},Rim2={24,24,30},Gem={150,100,220}},Accent={50,44,66},Name="Raven Sigil",Rarity="Epic",Price=0,Season="S1",SeasonTier=23,Blurb="Season 1 crest. Black iron feathers around an amethyst."},
 {Id="GoldRim",Target="Crest",Crest={Rim={250,210,100},Rim2={170,120,30},Gem={200,40,40}},Accent={150,110,40},Name="Royal Gold Rim",Rarity="Epic",Price=0,Season="S1",SeasonTier=27,Blurb="Season 1 crest. Royal gold with a ruby."},
 {Id="RecruiterLaurel",Target="Crest",Crest={Rim={232,200,120},Rim2={70,120,60},Gem={120,200,255}},Accent={70,96,60},Name="Recruiter's Laurel",Rarity="Epic",Price=0,Referral=3,Blurb="Friend referral reward: invite 3 friends who finish their first match."},
 {Id="GraveCrown",Target="Crest",Crest={Rim={176,230,212},Rim2={40,72,66},Gem={90,240,200}},Accent={40,80,72},Name="Grave Crown",Rarity="Legendary",Price=0,Season="S1",SeasonTier=30,Blurb="Season 1 final crest. Pale bone and ghostfire."},
 -- pass 192: War Chest prizes only (never sold)
 {Id="LuckyClover",Target="Crest",Crest={Rim={90,190,110},Rim2={30,96,52},Gem={250,230,120}},Accent={40,96,52},Name="Lucky Clover",Rarity="Rare",Price=0,Season="S1",Chest=true,Blurb="War Chest prize. Four green leaves and a gold coin."},
 {Id="StormRim",Target="Crest",Crest={Rim={140,170,230},Rim2={40,52,96},Gem={250,250,140}},Accent={40,52,96},Name="Storm Rim",Rarity="Epic",Price=0,Season="S1",Chest=true,Blurb="War Chest prize. Thunderclouds around a spark of lightning."},
 {Id="DragonEye",Target="Crest",Crest={Rim={200,50,40},Rim2={70,14,14},Gem={255,170,40}},Accent={96,20,20},Name="Dragon's Eye",Rarity="Epic",Price=0,Season="S1",Chest=true,Blurb="War Chest prize. Red scales around a burning amber eye."},
 {Id="TreasureCrown",Target="Crest",Crest={Rim={255,220,110},Rim2={150,90,20},Gem={80,230,255}},Accent={150,100,30},Name="Treasure Crown",Rarity="Legendary",Price=0,Season="S1",Chest=true,Blurb="War Chest prize. Heaped gold set with a diamond."},
 -- pass 216 (RTSLive216): Event = earned at a live event; Robux = sold as a developer product / subscription (RTSStore190)
 {Id="SiegeNight",Target="Crest",Crest={Rim={120,130,150},Rim2={40,44,60},Gem={255,120,60}},Accent={48,52,70},Name="Siege Night",Rarity="Epic",Price=0,Event=true,Blurb="Event crest. Finish the weekly siege during Siege Night."},
 {Id="StarterBanner",Target="Crest",Crest={Rim={90,140,220},Rim2={40,60,120},Gem={250,220,120}},Accent={40,60,120},Name="Starter Banner",Rarity="Rare",Price=0,Robux="StarterPack",RobuxLabel="Starter Pack",Blurb="Starter Pack crest. Royal blue with a gold star."},
 {Id="PatronCrest",Target="Crest",Crest={Rim={150,60,170},Rim2={70,24,90},Gem={255,215,90}},Accent={70,24,90},Name="Royal Patron",Rarity="Legendary",Price=0,Robux="Patron",RobuxLabel="Royal Patron",Blurb="Royal Patron crest. Yours to keep."},
 {Id="ArmouryCrest",Target="Crest",Crest={Rim={170,176,186},Rim2={90,60,30},Gem={230,60,40}},Accent={80,70,60},Name="Grand Armoury",Rarity="Legendary",Price=0,Robux="GrandArmoury",RobuxLabel="Grand Armoury pack",Blurb="Grand Armoury crest. Steel and oak around a ruby."},
 -- pass 190: walking / battle effects (owned through Robux game passes, see RTSStore190)
 {Id="NoEffect",Default=true,Target="Effect",Name="No Effect",Rarity="Common",Price=0,Accent={60,52,42},Blurb="No trail."},
 {Id="EmberTrail",Target="Effect",Robux="EmberTrail",Name="Ember Trail",Rarity="Rare",Price=0,Accent={150,60,24},Blurb="Glowing embers follow you."},
 {Id="FrostAura",Target="Effect",Robux="FrostAura",Name="Frost Aura",Rarity="Rare",Price=0,Accent={60,110,160},Blurb="Drifting snow around you."},
 {Id="RoyalSparkle",Target="Effect",Robux="RoyalSparkle",Name="Royal Sparkle",Rarity="Epic",Price=0,Accent={160,120,40},Blurb="Gold sparkles and a royal trail."},
 {Id="ShadowWisps",Target="Effect",Robux="ShadowWisps",Name="Shadow Wisps",Rarity="Epic",Price=0,Accent={80,50,120},Blurb="Violet wisps curl around you."},
}
-- pass 202: themed packs that dress every unit type (models built by tools/skins/unit_packs.lua)
C.PackKinds={"King","Swordsman","Spearman","Bowman","Builder","Shieldman","Halberdier","Crossbowman","Longbowman",
 "Knight","LightCavalry","MountedArcher","Scout","Repairman","Surgeon","Commander"}
for _,p in ipairs({
 {"PirateCrew","Pirate Crew","Epic",380,{36,32,40},"Every unit sails under the black flag: tricorn hats with a skull badge, an eyepatch and a red sash. Yo ho!"},
 {"PumpkinPatch","Pumpkin Patch","Legendary",450,{120,60,20},"Every unit gets a glowing carved pumpkin for a head and a midnight-purple cape. Spooky season, all season."},
 {"PartyAnimals","Party Animals","Epic",320,{150,60,120},"Every unit brings the party: striped party hats with a pom-pom and a dapper bow tie."},
 {"VikingRaiders","Viking Raiders","Epic",360,{96,78,60},"Every unit raids in style: horned helmets, a big ginger beard and a fur cape."},
 {"ArcaneOrder","Arcane Order","Legendary",480,{44,40,120},"Every unit joins the mages: tall star-spangled wizard hats and capes trimmed with glowing runes."},
})do
 local models={};for _,k in ipairs(C.PackKinds)do models[k]=p[1]..k end
 table.insert(C.Skins,{Id=p[1],Models=models,Accent=p[5],Target="Units",Name=p[2],Rarity=p[3],Price=p[4],Pack=true,Blurb=p[6]})
end
-- pass 213: Brainrot Pack (Robux game pass BrainrotPack in RTSStore190). Every unit is an Italian brainrot character but
-- keeps its body, weapon, shield, horse and team colours; every building keeps its shape with a brainrot mascot on top.
-- Cast: tools/skins/brainrot_chars.lua. Models: tools/skins/unit_packs.lua and tools/skins/brainrot_buildings.lua.
do
 local units={};for _,k in ipairs(C.PackKinds)do units[k]="BrainrotBrigade"..k end
 table.insert(C.Skins,{Id="BrainrotBrigade",Models=units,Accent={60,170,90},Target="Units",Name="Brainrot Brigade",Rarity="Legendary",Price=0,Pack=true,Robux="BrainrotPack",
  Blurb="Brainrot Pack. Tung Tung Tung Sahur builds, Tralalero Tralala swings the sword, Bombardiro Crocodilo is King, and 13 more. Same weapons, same team colours."})
 local blds={};for _,k in ipairs({"Castle","House","Barracks","Farm","Watchtower","ArcheryRange","Stable","Blacksmith","Market","Chapel","Keep","Outpost","Well"})do blds[k]="BrainrotBorgo"..k end
 table.insert(C.Skins,{Id="BrainrotBorgo",Models=blds,Accent={200,90,150},Target="Buildings",Name="Brainrot Borgo",Rarity="Legendary",Price=0,Robux="BrainrotPack",
  Blurb="Brainrot Pack. A brainrot on every roof, and a giant Tung Tung Tung Sahur guards your Castle. Same shapes, same team colours."})
end
-- retired 6 Dec 2026: the owner sells the Brainrot Pack instead; kept (not sold, hidden unless owned)
-- Brainrot Bundle (Robux developer product "BrainrotBundle" in RTSStore190.Bundles): every unit plus the Castle. Models built by
-- tools/skins/unit_packs.lua (BrainrotSquad) and tools/skins/brainrot_buildings.lua (every building type).
C.ShipKinds={"FishingBoat","RiverScout","ArrowGalley","FireBarge","Ferry","PatrolShip","Destroyer","Cruiser","Battleship","AdmiralShip"}
do
 local models={};for _,k in ipairs(C.PackKinds)do models[k]="BrainrotSquad"..k end
 -- ships wear a whole brainrot boat (RTSSkinView189 swapShip); they stay out of KindOrder so the selector skips them
 for _,k in ipairs(C.ShipKinds)do models[k]="Brainrot"..k end
 table.insert(C.Skins,{Id="BrainrotSquad",Models=models,Accent={214,72,170},Target="Units",Name="Brainrot Squad",Rarity="Legendary",Price=0,Pack=true,Robux="BrainrotBundle",Retired=true,
  Blurb="Part of the Brainrot Bundle (Robux, Bundles tab). Every troop becomes a famous brainrot (Tung Tung Tung Sahur, Tralalero Tralala, Bombardino Crocodilo, Cappuccino Assassino and more) and every ship turns into a brainrot boat."})
 local buildings={};for _,k in ipairs({"Castle","House","Barracks","Farm","Watchtower","ArcheryRange","Stable","Blacksmith","Market","Chapel","Keep","Outpost","Well"})do buildings[k]="Brainrot"..k end
 -- Id kept as BrainrotCastle (already in profiles); it now dresses every building type
 table.insert(C.Skins,{Id="BrainrotCastle",Models=buildings,Accent={90,190,200},Target="Buildings",Name="Brainrot Kingdom",Rarity="Legendary",Price=0,Robux="BrainrotBundle",Retired=true,
  Blurb="Part of the Brainrot Bundle (Robux, Bundles tab). Every building goes brainrot: googly eyes, toothy grins, shark fins, toast houses and cappuccino towers."})
end
C.ById={};for _,s in ipairs(C.Skins)do C.ById[s.Id]=s end
C.Defaults={Units="DefaultUnits",Buildings="DefaultBuildings",Crest="PlainCrest",Effect="NoEffect"}
-- Skin selector: the unit and building types any model skin re-models, in display order.
C.KindOrder={Units={"King","Swordsman","Spearman","Bowman","Builder","Shieldman","Halberdier","Crossbowman","Longbowman","Knight","LightCavalry","MountedArcher","Scout","Repairman","Surgeon","Commander"},
 Buildings={"Castle","House","Barracks","Farm","Watchtower","ArcheryRange","Stable","Blacksmith","Market","Chapel","Keep","Outpost","Well"}}
C.Kinds={Units={},Buildings={}}
for target,order in pairs(C.KindOrder)do
 for _,kind in ipairs(order)do
  for _,skin in ipairs(C.Skins)do if skin.Target==target and skin.Models and skin.Models[kind]then table.insert(C.Kinds[target],kind);break end end
 end
end
-- Does this skin change the look of this one unit/building type? (default skins cover everything)
function C.covers(skin,kind)
 return skin~=nil and(skin.Default==true or(skin.Models~=nil and skin.Models[kind]~=nil))
end
local function validKind(target,kind)return C.Kinds[target]~=nil and table.find(C.Kinds[target],kind)~=nil end
local function typeKey(target,kind)return target..":"..kind end
C.RarityColor={Common={177,189,201},Rare={109,172,243},Epic={187,143,239},Legendary={244,192,91}}
C.Daily={
 {Gold=15},{Gold=20},{Gold=25},{Gold=30,PetChest=1},{Gold=40},{Gold=50},
 {Gold=100,PetChest=1}, -- PetChest: granted by RTSProfileService (RTSPets)
}
local function n(v)return typeof(v)=="number"and v==v and v~=math.huge and v~=-math.huge and math.floor(v)or nil end
function C.today(now)return math.floor((now or os.time())/DAY)end
function C.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local s={Version=C.Version,Owned={},Equipped={Units=C.Defaults.Units,Buildings=C.Defaults.Buildings},PerType={},Daily={LastDay=-1,Streak=0,Total=0}}
 for _,skin in ipairs(C.Skins)do s.Owned[skin.Id]=skin.Default==true or(typeof(raw.Owned)=="table"and raw.Owned[skin.Id]==true)end
 if typeof(raw.Equipped)=="table"then
  for target,def in pairs(C.Defaults)do
   local id=raw.Equipped[target];local skin=typeof(id)=="string"and C.ById[id]
   s.Equipped[target]=(skin and skin.Target==target and s.Owned[id])and id or def
  end
 end
 -- per-type picks ("Units:Swordsman"="OrcWarband"); only owned skins that re-model that type survive
 if typeof(raw.PerType)=="table"then
  for key,id in pairs(raw.PerType)do
   local target,kind
   if typeof(key)=="string"then target,kind=key:match("^(%a+):(%a+)$")end
   local skin=typeof(id)=="string"and C.ById[id]
   if target and validKind(target,kind)and skin and skin.Target==target and s.Owned[id]and C.covers(skin,kind)then s.PerType[key]=id end
  end
 end
 if typeof(raw.Daily)=="table"then
  s.Daily.LastDay=n(raw.Daily.LastDay)or -1
  s.Daily.Streak=math.clamp(n(raw.Daily.Streak)or 0,0,100000)
  s.Daily.Total=math.clamp(n(raw.Daily.Total)or 0,0,100000)
 end
 return s
end
function C.dailyStatus(state,now)
 now=now or os.time();local today=C.today(now)
 local d=state.Daily
 local claimed=d.LastDay==today
 local continuing=d.LastDay==today-1
 local streakIfClaim=continuing and d.Streak+1 or 1
 local nextSlot=claimed and(d.Streak%7)+1 or((streakIfClaim-1)%7)+1
 local currentSlot=claimed and((d.Streak-1)%7)+1 or nil
 return{Available=not claimed,Slot=claimed and currentSlot or nextSlot,NextSlot=nextSlot,Streak=d.Streak,Total=d.Total,
  Broken=not claimed and not continuing and d.Streak>0,SecondsToReset=(today+1)*DAY-now}
end
function C.claim(state,progression,now)
 now=now or os.time();local today=C.today(now)
 local d=state.Daily
 if d.LastDay==today then return false,"Already claimed today. Come back tomorrow!"end
 d.Streak=(d.LastDay==today-1)and d.Streak+1 or 1
 d.LastDay=today;d.Total+=1
 local slot=((d.Streak-1)%7)+1
 local row=C.Daily[slot]
 local reward={Slot=slot,Gold=row.Gold,Streak=d.Streak}
 if row.Skin then
  if state.Owned[row.Skin]then reward.Gold+=row.FallbackGold or 0
  else state.Owned[row.Skin]=true;reward.Skin=row.Skin end
 end
 progression.Gold=math.min(100000000,(progression.Gold or 0)+reward.Gold)
 progression.LifetimeGold=math.min(100000000,(progression.LifetimeGold or 0)+reward.Gold)
 return true,reward
end
function C.buy(state,progression,id)
 local skin=typeof(id)=="string"and C.ById[id]
 if not skin then return false,"Unknown skin."end
 if state.Owned[id]then return false,"You already own this skin."end
 if skin.Robux then return false,"Get this in the Royal Store (Robux)."end
 if skin.Story then return false,"Story reward: win every chapter of The Ironvale Chronicle."end
 if skin.Chest then return false,"War Chest prize: open War Chests in the Season Pass for a chance at it."end
 if skin.Referral then return false,"Referral reward: invite "..skin.Referral.." friends who finish their first match."end
 if skin.Event then return false,"Event reward: finish the weekly siege during Siege Night."end
 if skin.Season then return false,"Season reward: reach tier "..(skin.SeasonTier or"?").." of the Season Pass to unlock it."end
 local gold=progression.Gold or 0
 if gold<skin.Price then return false,"You need "..(skin.Price-gold).." more Royal Gold. Finish matches and claim daily rewards."end
 progression.Gold=gold-skin.Price;state.Owned[id]=true
 return true
end
-- Equipping a whole set dresses every type in it and clears that target's per-type picks.
function C.equip(state,id)
 local skin=typeof(id)=="string"and C.ById[id]
 if not skin then return false,"Unknown skin."end
 if not state.Owned[id]then return false,"Buy this skin first."end
 state.Equipped[skin.Target]=id
 state.PerType=state.PerType or{}
 for key in pairs(state.PerType)do if key:sub(1,#skin.Target+1)==skin.Target..":"then state.PerType[key]=nil end end
 return true
end
-- The skin a single unit/building type wears: its own pick, else the equipped set when that set covers it.
function C.resolve(state,target,kind)
 local pick=state.PerType and state.PerType[typeKey(target,kind)]
 if pick then return pick end
 local set=state.Equipped and state.Equipped[target]
 if set and C.covers(C.ById[set],kind)then return set end
 return C.Defaults[target]
end
-- Skin selector: pick a skin for one type. Picking what the equipped set already gives clears the override.
function C.equipType(state,target,kind,id)
 if target~="Units"and target~="Buildings"then return false,"Unknown skin slot."end
 if not validKind(target,kind)then return false,"That type has no alternative skins."end
 local skin=typeof(id)=="string"and C.ById[id]
 if not skin or skin.Target~=target then return false,"Unknown skin."end
 if not state.Owned[id]then return false,"Buy this skin first."end
 if not C.covers(skin,kind)then return false,skin.Name.." has no "..kind.." model."end
 state.PerType=state.PerType or{}
 local set=state.Equipped[target]
 local fromSet=set and C.covers(C.ById[set],kind)and set or C.Defaults[target]
 state.PerType[typeKey(target,kind)]=(id~=fromSet)and id or nil
 return true
end
-- "Units:Swordsman=OrcWarband;Buildings:Castle=Necropolis" for every type, carried on a player attribute.
function C.encodeTypes(state)
 local parts={}
 for target,kinds in pairs(C.Kinds)do for _,kind in ipairs(kinds)do
  -- every type, Standard included: a missing entry would fall back to the equipped set
  parts[#parts+1]=typeKey(target,kind).."="..C.resolve(state,target,kind)
 end end
 table.sort(parts)
 return table.concat(parts,";")
end
function C.decodeTypes(text)
 local t={}
 for key,id in string.gmatch(typeof(text)=="string"and text or"","([%a]+:[%a]+)=([%w_]+)")do t[key]=id end
 return t
end
function C.snapshot(state,now)
 return {Owned=table.clone(state.Owned),Equipped=table.clone(state.Equipped),PerType=table.clone(state.PerType or{}),Daily=C.dailyStatus(state,now)}
end
return C
