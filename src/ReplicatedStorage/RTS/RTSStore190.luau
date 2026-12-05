-- Pass 190: Robux store. Nothing here changes battles: only voting weight in the lobby, cosmetic effects and
-- Season Pass progress (cosmetic rewards). Fill Id with the real game pass / developer product id (0 = not live yet).
local S={}
S.Passes={
 {Key="DoubleVote",Id=2093080734,Price=99,Name="Double Vote",Blurb="Your map vote counts twice in every lobby vote.",Accent={150,110,40}},
 {Key="EmberTrail",Id=2092588855,Price=79,Name="Ember Trail",Effect="EmberTrail",Blurb="Glowing embers follow your commander and your King in battle.",Accent={150,60,24}},
 {Key="FrostAura",Id=2092678814,Price=79,Name="Frost Aura",Effect="FrostAura",Blurb="A ring of drifting snow around your commander and your King.",Accent={60,110,160}},
 {Key="RoyalSparkle",Id=2092762952,Price=149,Name="Royal Sparkle",Effect="RoyalSparkle",Blurb="Gold sparkles and a royal trail everywhere you walk.",Accent={160,120,40}},
 {Key="ShadowWisps",Id=2093338805,Price=149,Name="Shadow Wisps",Effect="ShadowWisps",Blurb="Violet wisps curl around your commander and your King.",Accent={80,50,120}},
}
S.Products={
 {Key="SeasonTier1",Id=3733895414,Price=39,Name="+1 Season Tier",Tiers=1,Blurb="Jump one tier ahead on the Season Pass."},
 {Key="SeasonTier5",Id=3733895419,Price=149,Name="+5 Season Tiers",Tiers=5,Blurb="Jump five tiers ahead on the Season Pass. Best value."},
}
-- Skin bundles: one-time developer products shown in the Skins menu "Bundles" tab. Skins = RTSCosmetics189 ids
-- (entries with Robux=<Key>), granted by RTSMonetization190.ProcessReceipt. Id 0 = "Coming soon".
S.Bundles={
 {Key="BrainrotBundle",Id=0,Price=1200,Name="Brainrot Bundle",Skins={"BrainrotSquad","BrainrotCastle"},Accent={214,72,170},
  Blurb="Brainrot skins for all 16 troop types and all 13 buildings: shark, cappuccino and toast heads, googly-eyed toast houses and cappuccino towers. Looks only."},
}
S.PassByKey={};S.PassById={};S.ProductById={};S.ProductByKey={};S.BundleByKey={}
for _,p in S.Passes do S.PassByKey[p.Key]=p;if p.Id>0 then S.PassById[p.Id]=p end end
for _,p in S.Products do S.ProductByKey[p.Key]=p;if p.Id>0 then S.ProductById[p.Id]=p end end
for _,p in S.Bundles do S.BundleByKey[p.Key]=p;if p.Id>0 then S.ProductById[p.Id]=p end end
-- effect cosmetics are owned through their game pass
S.EffectPass={};for _,p in S.Passes do if p.Effect then S.EffectPass[p.Effect]=p end end
return S
