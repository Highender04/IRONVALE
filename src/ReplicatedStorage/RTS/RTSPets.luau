-- Pets (shared rules, server and client). One pet equipped. Each species gives one in-match perk (the species are
-- sidegrades); rarer pets give a stronger version of it (P.RarityPower) and look fancier. Pets come from chests:
--  * Pet Chest: match rewards, the daily login reward, Royal Gold in the shop and a Robux developer product (RTSStore190.PetChests).
--  * Royal Pet Chest: Royal Gold only; it never drops a Common pet.
-- Stored in profile Data.Pets = {Owned={[petId]=true}, Equipped=petId|nil, Chests=n, RoyalChests=n}.
local P={}
-- In a match the pet follows its owner's King, or stays where it was told to (RTSKingPerks:petCommand). Its perk only
-- reaches troops and buildings within P.Radius studs of the pet (Income: while the pet is near the Castle).
P.Radius=30
P.MaxChests=999 -- high enough that a Robux purchase never hits the cap
P.ChestGoldPrice=250 -- kept for older callers: the Pet Chest price
-- Effect keys are read through RTSKingPerks:modifier (FarmIncome, BuildSpeed, ProductionSpeed, MoveSpeed, AttackSpeed, Damage,
-- DamageTaken, SplashRadius) plus Income and Vision, which RTSServer applies to the economy breakdown and to new units and buildings.
-- DamageTaken multiplies incoming damage, so below 1 is the good direction.
P.Species={
 {Id="Hen",Name="Hen",Effect="FarmIncome",Mult=1.08,Perk="Farms near your pet produce 8% more gold."},
 {Id="Beaver",Name="Beaver",Effect="BuildSpeed",Mult=1.08,Perk="Builders near your pet build 8% faster."},
 {Id="Owl",Name="Owl",Effect="Vision",Mult=1.10,Perk="Troops and buildings near your pet see 10% farther."},
 {Id="Piglet",Name="Piglet",Effect="Income",Mult=1.04,Perk="+4% gold from every source while your pet is near your Castle."},
 {Id="Fox",Name="Fox",Effect="MoveSpeed",Mult=1.04,Perk="Troops near your pet march 4% faster."},
 {Id="Ram",Name="Ram",Effect="ProductionSpeed",Mult=1.06,Perk="Buildings near your pet train troops 6% faster."},
 {Id="Tortoise",Name="Tortoise",Effect="DamageTaken",Mult=.95,Perk="Troops and buildings near your pet take 5% less damage."},
 {Id="Hawk",Name="Hawk",Effect="AttackSpeed",Mult=1.04,Perk="Troops near your pet attack 4% faster."},
 {Id="Cat",Name="Cat",Effect="Damage",Mult=1.03,Perk="Troops and towers near your pet deal 3% more damage."},
 {Id="Dragonling",Name="Dragonling",Effect="SplashRadius",Mult=1.12,Perk="Splash attacks (wizards, siege) near your pet cover 12% more area."},
}
P.Rarities={"Common","Rare","Epic","Legendary"}
-- Perk strength by rarity: the species' Common bonus times this (Hen: 8% / 11% / 14% / 20% more farm gold).
P.RarityPower={Common=1,Rare=1.4,Epic=1.8,Legendary=2.5}
P.RarityLook={
 Common="Natural colours.",Rare="Rare coat and a ribbon collar.",Epic="Golden collar and drifting sparkles.",Legendary="A little crown and a soft golden glow.",
}
-- Chest kinds. Odds are percent per rarity, shown in the shop (Roblox requires odds for paid random items); each species is
-- equally likely. Field = the stored count in Data.Pets.
P.ChestKinds={"Pet","Royal"}
P.Chests={
 Pet={Kind="Pet",Name="Pet Chest",Field="Chests",Gold=250,Odds={Common=60,Rare=28,Epic=10,Legendary=2},
  Blurb="Any pet. Free from most wins, some losses and daily rewards."},
 Royal={Kind="Royal",Name="Royal Pet Chest",Field="RoyalChests",Gold=900,Odds={Common=0,Rare=55,Epic=35,Legendary=10},
  Blurb="Never a Common pet. Best chance at stronger Epic and Legendary pets."},
}
P.Odds=P.Chests.Pet.Odds -- older callers read the Pet Chest odds here
-- A duplicate pet turns into Royal Gold.
P.DuplicateGold={Common=15,Rare=40,Epic=100,Legendary=300}
-- After a finished match: a win drops a chest 60% of the time, a loss sometimes.
P.WinChestChance=.6
P.LossChestChance=.25
P.Pets={};P.ById={};P.SpeciesById={}
for _,s in ipairs(P.Species)do
 P.SpeciesById[s.Id]=s
 for _,r in ipairs(P.Rarities)do
  -- the bonus is a whole percent so the perk text and the real multiplier always agree
  local pct=math.floor(math.abs(s.Mult-1)*100*P.RarityPower[r]+.5)
  local mult=s.Mult<1 and 1-pct/100 or 1+pct/100
  local perk=(s.Perk:gsub("%d+%%",pct.."%%",1))
  local pet={Id=s.Id.."_"..r,Species=s.Id,Rarity=r,Name=(r=="Common"and""or r.." ")..s.Name,Effect=s.Effect,Mult=mult,Perk=perk}
  P.Pets[#P.Pets+1]=pet;P.ById[pet.Id]=pet
 end
end
-- Multiplier this pet gives to one effect (1 when the pet does not touch it).
function P.modifier(petId,effect)
 local pet=typeof(petId)=="string"and P.ById[petId]
 return pet and pet.Effect==effect and pet.Mult or 1
end
local function n(v)return typeof(v)=="number"and v==v and v~=math.huge and v~=-math.huge and math.floor(v)or nil end
local function chest(kind)return P.Chests[kind or"Pet"]end
function P.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local s={Owned={},Equipped=nil,Chests=math.clamp(n(raw.Chests)or 0,0,P.MaxChests),RoyalChests=math.clamp(n(raw.RoyalChests)or 0,0,P.MaxChests)}
 if typeof(raw.Owned)=="table"then for id,v in pairs(raw.Owned)do if v==true and P.ById[id]then s.Owned[id]=true end end end
 if typeof(raw.Equipped)=="string"and s.Owned[raw.Equipped]then s.Equipped=raw.Equipped end
 return s
end
function P.addChests(state,count,kind)
 local field=(chest(kind)or P.Chests.Pet).Field
 local before=state[field]or 0
 state[field]=math.clamp(before+math.max(0,math.floor(count or 0)),0,P.MaxChests)
 return state[field]-before
end
-- Rolls one pet from a chest's rarity odds and a uniform species.
function P.roll(rng,kind)
 local odds=(chest(kind)or P.Chests.Pet).Odds
 local pick=rng:NextNumber()*100;local rarity
 for _,r in ipairs(P.Rarities)do if odds[r]>0 then rarity=rarity or r;if pick<odds[r]then rarity=r;break end;pick-=odds[r]end end
 local species=P.Species[rng:NextInteger(1,#P.Species)]
 return P.ById[species.Id.."_"..rarity]
end
-- Opens one stored chest of `kind` ("Pet" default, "Royal"). Returns ok, {Id,Name,Rarity,New,Gold,Kind} or ok=false, message.
function P.open(state,progression,rng,kind)
 local c=chest(kind);if not c then return false,"Unknown chest."end
 if(state[c.Field]or 0)<1 then
  return false,c.Kind=="Royal"and"No Royal Pet Chests to open. Buy one with Royal Gold."or"No Pet Chests to open. Win matches, claim daily rewards or buy one."
 end
 state[c.Field]-=1
 local pet=P.roll(rng or Random.new(),c.Kind)
 local result={Id=pet.Id,Name=pet.Name,Rarity=pet.Rarity,New=not state.Owned[pet.Id],Gold=0,Kind=c.Kind}
 if result.New then state.Owned[pet.Id]=true;if not state.Equipped then state.Equipped=pet.Id end
 else
  result.Gold=P.DuplicateGold[pet.Rarity]
  progression.Gold=math.min(100000000,(progression.Gold or 0)+result.Gold)
  progression.LifetimeGold=math.min(100000000,(progression.LifetimeGold or 0)+result.Gold)
 end
 return true,result
end
function P.buyChest(state,progression,kind)
 local c=chest(kind);if not c then return false,"Unknown chest."end
 if(state[c.Field]or 0)>=P.MaxChests then return false,"You can hold at most "..P.MaxChests.." chests. Open some first."end
 local gold=progression.Gold or 0
 if gold<c.Gold then return false,"You need "..(c.Gold-gold).." more Royal Gold."end
 progression.Gold=gold-c.Gold;P.addChests(state,1,c.Kind)
 return true,{Kind=c.Kind}
end
-- id "" or nil unequips. The caller must refuse this during a match (perks lock at match start).
function P.equip(state,id)
 if id==nil or id==""then state.Equipped=nil;return true end
 if typeof(id)~="string"or not P.ById[id]then return false,"Unknown pet."end
 if not state.Owned[id]then return false,"You don't own this pet yet."end
 state.Equipped=id;return true
end
function P.ownedCount(state)
 local count=0;for _ in pairs(state and state.Owned or{})do count+=1 end;return count
end
function P.snapshot(state)
 return{Owned=table.clone(state.Owned),Equipped=state.Equipped,Chests=state.Chests,RoyalChests=state.RoyalChests or 0}
end
do -- self-check: odds add to 100, every species can roll every rarity, Royal never rolls Common
 for _,kind in ipairs(P.ChestKinds)do
  local total=0;for _,r in ipairs(P.Rarities)do total+=P.Chests[kind].Odds[r]end
  assert(total==100,"RTSPets: "..kind.." odds must add to 100")
 end
 assert(#P.Pets==#P.Species*#P.Rarities,"RTSPets: pet table incomplete")
 local st=P.normalize({Chests=2});local prog={Gold=0}
 local ok,a=P.open(st,prog,Random.new(1));assert(ok and a.New and st.Equipped==a.Id and st.Chests==1,"RTSPets: open failed")
 local rng=Random.new(7)
 for _=1,200 do assert(P.roll(rng,"Royal").Rarity~="Common","RTSPets: Royal Chest rolled a Common pet")end
 local royal=P.normalize({RoyalChests=1});ok,a=P.open(royal,prog,Random.new(3),"Royal")
 assert(ok and royal.RoyalChests==0 and a.Kind=="Royal","RTSPets: Royal open failed")
 local buyer=P.normalize(nil);local purse={Gold=900}
 assert(P.buyChest(buyer,purse,"Royal")and purse.Gold==0 and buyer.RoyalChests==1,"RTSPets: Royal buy failed")
 assert(not P.buyChest(buyer,purse,"Pet"),"RTSPets: bought without gold")
end
return P
