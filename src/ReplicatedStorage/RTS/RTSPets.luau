-- Pets (shared rules, server and client). One pet equipped. Each species gives one small in-match perk; the perks are
-- equal sidegrades. Rarity changes looks and effects only, never strength. Pets come from Pet Chests: match rewards,
-- the daily login reward, Royal Gold in the shop and a Robux developer product (RTSStore190.PetChests).
-- Stored in profile Data.Pets = {Owned={[petId]=true}, Equipped=petId|nil, Chests=n}.
local P={}
P.MaxChests=999 -- high enough that a Robux purchase never hits the cap
P.ChestGoldPrice=250
-- Effect keys match RTSKingPerks:modifier (FarmIncome, BuildSpeed, ProductionSpeed, MoveSpeed) plus Income and Vision,
-- which RTSServer applies to the economy breakdown and to new units and buildings.
P.Species={
 {Id="Hen",Name="Hen",Effect="FarmIncome",Mult=1.08,Perk="Farms produce 8% more gold."},
 {Id="Beaver",Name="Beaver",Effect="BuildSpeed",Mult=1.08,Perk="Builders build 8% faster."},
 {Id="Owl",Name="Owl",Effect="Vision",Mult=1.10,Perk="Your troops and buildings see 10% farther."},
 {Id="Piglet",Name="Piglet",Effect="Income",Mult=1.04,Perk="+4% gold from every source."},
 {Id="Fox",Name="Fox",Effect="MoveSpeed",Mult=1.04,Perk="Your troops march 4% faster."},
 {Id="Ram",Name="Ram",Effect="ProductionSpeed",Mult=1.06,Perk="Buildings train troops 6% faster."},
}
P.Rarities={"Common","Rare","Epic","Legendary"}
P.RarityLook={
 Common="Natural colours.",Rare="Rare coat and a ribbon collar.",Epic="Golden collar and drifting sparkles.",Legendary="A little crown and a soft golden glow.",
}
-- Drop odds in percent, shown in the shop (Roblox requires odds for paid random items). Each species is equally likely.
P.Odds={Common=60,Rare=28,Epic=10,Legendary=2}
-- A duplicate pet turns into Royal Gold.
P.DuplicateGold={Common=15,Rare=40,Epic=100,Legendary=300}
-- After a finished match: a win always drops a chest, a loss sometimes.
P.LossChestChance=.25
P.Pets={};P.ById={};P.SpeciesById={}
for _,s in ipairs(P.Species)do
 P.SpeciesById[s.Id]=s
 for _,r in ipairs(P.Rarities)do
  local pet={Id=s.Id.."_"..r,Species=s.Id,Rarity=r,Name=(r=="Common"and""or r.." ")..s.Name,Effect=s.Effect,Mult=s.Mult,Perk=s.Perk}
  P.Pets[#P.Pets+1]=pet;P.ById[pet.Id]=pet
 end
end
-- Multiplier this pet gives to one effect (1 when the pet does not touch it).
function P.modifier(petId,effect)
 local pet=typeof(petId)=="string"and P.ById[petId]
 return pet and pet.Effect==effect and pet.Mult or 1
end
local function n(v)return typeof(v)=="number"and v==v and v~=math.huge and v~=-math.huge and math.floor(v)or nil end
function P.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local s={Owned={},Equipped=nil,Chests=math.clamp(n(raw.Chests)or 0,0,P.MaxChests)}
 if typeof(raw.Owned)=="table"then for id,v in pairs(raw.Owned)do if v==true and P.ById[id]then s.Owned[id]=true end end end
 if typeof(raw.Equipped)=="string"and s.Owned[raw.Equipped]then s.Equipped=raw.Equipped end
 return s
end
function P.addChests(state,count)
 local before=state.Chests
 state.Chests=math.clamp(state.Chests+math.max(0,math.floor(count or 0)),0,P.MaxChests)
 return state.Chests-before
end
-- Rolls one pet from P.Odds (rarity) and a uniform species.
function P.roll(rng)
 local pick=rng:NextNumber()*100;local rarity="Common"
 for _,r in ipairs(P.Rarities)do if pick<P.Odds[r]then rarity=r;break end;pick-=P.Odds[r]end
 local species=P.Species[rng:NextInteger(1,#P.Species)]
 return P.ById[species.Id.."_"..rarity]
end
-- Opens one stored chest. Returns ok, {Id,Name,Rarity,New,Gold} or ok=false, message.
function P.open(state,progression,rng)
 if state.Chests<1 then return false,"No Pet Chests to open. Win matches, claim daily rewards or buy one."end
 state.Chests-=1
 local pet=P.roll(rng or Random.new())
 local result={Id=pet.Id,Name=pet.Name,Rarity=pet.Rarity,New=not state.Owned[pet.Id],Gold=0}
 if result.New then state.Owned[pet.Id]=true;if not state.Equipped then state.Equipped=pet.Id end
 else
  result.Gold=P.DuplicateGold[pet.Rarity]
  progression.Gold=math.min(100000000,(progression.Gold or 0)+result.Gold)
  progression.LifetimeGold=math.min(100000000,(progression.LifetimeGold or 0)+result.Gold)
 end
 return true,result
end
function P.buyChest(state,progression)
 if state.Chests>=P.MaxChests then return false,"You can hold at most "..P.MaxChests.." chests. Open some first."end
 local gold=progression.Gold or 0
 if gold<P.ChestGoldPrice then return false,"You need "..(P.ChestGoldPrice-gold).." more Royal Gold."end
 progression.Gold=gold-P.ChestGoldPrice;P.addChests(state,1)
 return true
end
-- id "" or nil unequips. The caller must refuse this during a match (perks lock at match start).
function P.equip(state,id)
 if id==nil or id==""then state.Equipped=nil;return true end
 if typeof(id)~="string"or not P.ById[id]then return false,"Unknown pet."end
 if not state.Owned[id]then return false,"You don't own this pet yet."end
 state.Equipped=id;return true
end
function P.snapshot(state)
 return{Owned=table.clone(state.Owned),Equipped=state.Equipped,Chests=state.Chests}
end
do -- self-check: odds add to 100 and every species can roll every rarity
 local total=0;for _,r in ipairs(P.Rarities)do total+=P.Odds[r]end
 assert(total==100,"RTSPets: odds must add to 100")
 assert(#P.Pets==#P.Species*#P.Rarities,"RTSPets: pet table incomplete")
 local st=P.normalize({Chests=2});local prog={Gold=0}
 local ok,a=P.open(st,prog,Random.new(1));assert(ok and a.New and st.Equipped==a.Id and st.Chests==1,"RTSPets: open failed")
end
return P
