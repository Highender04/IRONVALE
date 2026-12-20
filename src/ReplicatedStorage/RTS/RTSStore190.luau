-- Pass 190: Robux store. Nothing here changes battles: only voting weight in the lobby, cosmetic effects and
-- Season Pass progress (cosmetic rewards). Fill Id with the real game pass / developer product id (0 = not live yet).
local S={}
S.Passes={
 {Key="DoubleVote",Id=2093080734,Price=99,Name="Double Vote",Blurb="Your map vote counts twice in every lobby vote.",Accent={150,110,40}},
 {Key="EmberTrail",Id=2092588855,Price=79,Name="Ember Trail",Effect="EmberTrail",Blurb="Glowing embers follow your commander and your King in battle.",Accent={150,60,24}},
 {Key="FrostAura",Id=2092678814,Price=79,Name="Frost Aura",Effect="FrostAura",Blurb="A ring of drifting snow around your commander and your King.",Accent={60,110,160}},
 {Key="RoyalSparkle",Id=2092762952,Price=149,Name="Royal Sparkle",Effect="RoyalSparkle",Blurb="Gold sparkles and a royal trail everywhere you walk.",Accent={160,120,40}},
 {Key="ShadowWisps",Id=2093338805,Price=149,Name="Shadow Wisps",Effect="ShadowWisps",Blurb="Violet wisps curl around your commander and your King.",Accent={80,50,120}},
 -- pass 213: skin pack. Skins = cosmetics the pass owns (RTSCosmetics189 entries with Robux="BrainrotPack")
 {Key="BrainrotPack",Id=2109637760,Price=1200,Name="Brainrot Pack",Skins={"BrainrotBrigade","BrainrotBorgo"},Blurb="Brainrot skins for every unit and building. Same weapons, shapes and team colours.",Accent={60,170,90}},
}
S.Products={
 {Key="SeasonTier1",Id=3733895414,Price=39,Name="+1 Season Tier",Tiers=1,Blurb="Jump one tier ahead on the Season Pass."},
 {Key="SeasonTier5",Id=3733895419,Price=149,Name="+5 Season Tiers",Tiers=5,Blurb="Jump five tiers ahead on the Season Pass. Best value."},
}
-- Skin bundles: one-time developer products shown in the Skins menu "Bundles" tab. Skins = RTSCosmetics189 ids
-- (entries with Robux=<Key>), granted by RTSMonetization190.ProcessReceipt. Id 0 = "Coming soon".
-- pass 216: skin packs of Royal Gold skins (still buyable with gold). OWNER: create each developer product, then fill Id.
S.Bundles={
 {Key="OrcPack",Id=3748993076,Price=250,Name="Orc Pack",Skins={"OrcWarband","OrcStronghold"},Accent={78,100,52},Blurb="Orc Warband units and the Orc Stronghold buildings. Looks only."},
 {Key="FrostPack",Id=3748993333,Price=400,Name="Frost Pack",Skins={"FrostVanguard","FrostHold"},Accent={70,104,140},Blurb="Frost Vanguard units and the Frost Hold buildings. Looks only."},
 {Key="SunPack",Id=3748993686,Price=500,Name="Sun Pack",Skins={"SunLegion","SunCourt"},Accent={150,104,40},Blurb="Sun Legion units and the Sun Court buildings. Looks only."},
 {Key="GrandArmoury",Id=3748993904,Price=1250,Name="Grand Armoury",Skins={"OrcWarband","OrcStronghold","FrostVanguard","FrostHold","SunLegion","SunCourt","ArmouryCrest"},Accent={80,70,60},Blurb="All three Orc, Frost and Sun sets plus the Grand Armoury crest. Looks only."},
}
-- pass 216: one-time Starter Pack (developer product), offered for 24 h after the first finished match. OWNER: fill Id.
S.StarterPack={Key="StarterPack",Id=3748992128,Price=49,Name="Starter Pack",Skins={"StarterBanner"},Gold=300,Starter=true,Blurb="The Starter Banner crest and 300 Royal Gold."}
-- pass 216: Royal Patron subscription. OWNER: create it in the Creator Hub and paste its id ("EXP-...").
S.Patron={Id="EXP-2762049791144886890",Price=199,Name="Royal Patron",Blurb="40 Royal Gold every day, +50% Season XP and the Royal Patron crest. Looks and rewards only."}
-- retired 6 Dec 2026 (the owner sells the Brainrot Pack game pass instead); kept, not sold. Move back into S.Bundles to sell.
S.RetiredBundles={
 {Key="BrainrotBundle",Id=0,Price=1200,Name="Brainrot Bundle",Skins={"BrainrotSquad","BrainrotCastle"},Accent={214,72,170},
  Blurb="Brainrot skins for all 16 troop types and all 13 buildings: shark, cappuccino and toast heads, googly-eyed toast houses and cappuccino towers. Looks only."},
}
-- Pet Chests (developer products, consumable): Chests = how many stored chests a purchase adds (RTSPets odds apply).
-- Id 0 = not on sale yet; the owner creates the products and fills the ids.
S.PetChests={
 {Key="PetChest1",Id=3748994102,Price=99,Name="Pet Chest",Chests=1,Blurb="One Pet Chest. Each pet gives a small match perk; rarer pets have a stronger perk and a fancier look."},
 {Key="PetChest5",Id=3748994282,Price=399,Name="5 Pet Chests",Chests=5,Blurb="Five Pet Chests. Best value."},
}
S.PassByKey={};S.PassById={};S.ProductById={};S.ProductByKey={};S.BundleByKey={}
for _,p in S.Passes do S.PassByKey[p.Key]=p;if p.Id>0 then S.PassById[p.Id]=p end end
for _,p in S.Products do S.ProductByKey[p.Key]=p;if p.Id>0 then S.ProductById[p.Id]=p end end
for _,p in S.Bundles do S.BundleByKey[p.Key]=p;if p.Id>0 then S.ProductById[p.Id]=p end end
S.ProductByKey.StarterPack=S.StarterPack;if S.StarterPack.Id>0 then S.ProductById[S.StarterPack.Id]=S.StarterPack end
for _,p in S.PetChests do S.ProductByKey[p.Key]=p;if p.Id>0 then S.ProductById[p.Id]=p end end
-- effect cosmetics are owned through their game pass
S.EffectPass={};for _,p in S.Passes do if p.Effect then S.EffectPass[p.Effect]=p end end
return S
