-- Pass 196: shorter matches by the owner's rules. Runs last in Constants (after the Balance Workshop values).
-- * Troops train 20% faster in every battle (Swiftplay keeps its own 50%).
-- * Houses give more housing: +10 instead of +6, and each House upgrade +5 instead of +3.
-- * Buildings have less health so defending is not as easy: fortifications (Castle, Keep, walls, towers,
--   Outposts, coastal defences) 70%, most other buildings 85%. Farms, Houses and traps keep their health.
-- * To compensate, everything that shoots (towers, Castle, Keep, Outpost, coastal battery) deals 25% more damage
--   and fires 15% sooner.
local B={}
B.TrainTime=.8
B.HouseHousing=10
B.HouseLevelHousing=5
B.Fortification=.7
B.Other=.85
B.ShooterDamage=1.25
B.ShooterCooldown=.85
B.FortificationKinds={Keep=true,WallTower=true,LinkedWall=true,Gatehouse=true,Outpost=true,Watchtower=true,SentryTower=true,
 IronboltTower=true,SkywardTower=true,WizardTower=true,CoastalBattery=true,HarborChainPost=true}
B.Unchanged={Farm=true,House=true,CaltropTrap=true,SnareTrap=true,SeaMine=true}
local function round(v)return math.floor(v*10+.5)/10 end
function B.apply(C)
 if C.Balance196 then return end
 C.Balance196=true
 C.Match.BattleTrainTimeMultiplier=B.TrainTime
 local house=C.Buildings.House
 house.HousingBonus=B.HouseHousing
 house.Description="+"..B.HouseHousing.." Housing when completed."
 for i,row in C.BuildingLevels.House or{}do
  row.Housing=B.HouseLevelHousing
  row.Summary=string.format("+%d housing; %s",B.HouseLevelHousing,i==1 and"timber upper floor"or"stone hall and dormers")
 end
 C.Castle.MaxHealth=round(C.Castle.MaxHealth*B.Fortification)
 for id,b in C.Buildings do
  if not B.Unchanged[id]and typeof(b.MaxHealth)=="number"then
   local k=B.FortificationKinds[id]and B.Fortification or B.Other
   b.MaxHealth=round(b.MaxHealth*k)
   if typeof(b.WallMaxHealth)=="number"then b.WallMaxHealth=round(b.WallMaxHealth*k)end
   for _,row in C.BuildingLevels[id]or{}do if typeof(row.HP)=="number"then row.HP=round(row.HP*k)end end
  end
 end
 if C.Buildings.LinkedWall and C.Buildings.WallTower then C.Buildings.LinkedWall.MaxHealth=C.Buildings.WallTower.WallMaxHealth end
 if C.Buildings.ChainBuoy and C.Buildings.LinkedWall then C.Buildings.ChainBuoy.MaxHealth=C.Buildings.LinkedWall.MaxHealth end -- a buoy is as tough as a wall
 local function shooter(b)
  if typeof(b.Damage)=="number"and b.Damage>0 then
   b.Damage=math.floor(b.Damage*B.ShooterDamage*100+.5)/100
   if typeof(b.AttackCooldown)=="number"then b.AttackCooldown=math.floor(b.AttackCooldown*B.ShooterCooldown*100+.5)/100 end
   return true
  end
 end
 shooter(C.Castle)
 for id,b in C.Buildings do
  if shooter(b)then for _,row in C.BuildingLevels[id]or{}do if typeof(row.Damage)=="number"then row.Damage=math.floor(row.Damage*B.ShooterDamage*100+.5)/100 end end end
 end
end
function B.test()
 local C={Match={},Castle={MaxHealth=250,Damage=10,AttackCooldown=1.5},BuildingLevels={House={{Housing=3,HP=17.5},{Housing=3,HP=22.5}},Watchtower={{HP=15}},SentryTower={{Damage=.4}}},
  Buildings={House={HousingBonus=6,MaxHealth=35},Farm={MaxHealth=30},Barracks={MaxHealth=35},Watchtower={MaxHealth=50},
   WallTower={MaxHealth=100,WallMaxHealth=100},LinkedWall={MaxHealth=100},CaltropTrap={MaxHealth=5},SentryTower={MaxHealth=40,Damage=4,AttackCooldown=2}}}
 B.apply(C);B.apply(C) -- applying twice changes nothing
 assert(C.Match.BattleTrainTimeMultiplier==.8 and C.Buildings.House.HousingBonus==10 and C.BuildingLevels.House[2].Housing==5)
 assert(C.Castle.MaxHealth==175 and C.Buildings.Watchtower.MaxHealth==35 and C.BuildingLevels.Watchtower[1].HP==10.5)
 assert(C.Buildings.Barracks.MaxHealth==29.8 and C.Buildings.Farm.MaxHealth==30 and C.Buildings.House.MaxHealth==35 and C.Buildings.CaltropTrap.MaxHealth==5)
 assert(C.Buildings.WallTower.WallMaxHealth==70 and C.Buildings.LinkedWall.MaxHealth==70)
 assert(C.Castle.Damage==12.5 and math.abs(C.Castle.AttackCooldown-1.275)<.01 and C.Buildings.SentryTower.Damage==5 and C.Buildings.SentryTower.AttackCooldown==1.7 and C.BuildingLevels.SentryTower[1].Damage==.5)
 assert(C.Buildings.Barracks.Damage==nil) -- buildings that do not shoot are untouched
 return "RTSBalance196: 6/6 checks passed"
end
return B
