-- Pass 196: shorter matches by the owner's rules. Runs last in Constants (after the Balance Workshop values).
-- * Troops train 20% faster in every battle (Swiftplay keeps its own 50%).
-- * Houses give more housing: +10 instead of +6, and each House upgrade +5 instead of +3.
-- * Buildings have less health so defending is not as easy: fortifications (Castle, Keep, walls, towers,
--   Outposts, coastal defences) 70%, most other buildings 85%. Farms, Houses and traps keep their health.
local B={}
B.TrainTime=.8
B.HouseHousing=10
B.HouseLevelHousing=5
B.Fortification=.7
B.Other=.85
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
end
function B.test()
 local C={Match={},Castle={MaxHealth=250},BuildingLevels={House={{Housing=3,HP=17.5},{Housing=3,HP=22.5}},Watchtower={{HP=15}}},
  Buildings={House={HousingBonus=6,MaxHealth=35},Farm={MaxHealth=30},Barracks={MaxHealth=35},Watchtower={MaxHealth=50},
   WallTower={MaxHealth=100,WallMaxHealth=100},LinkedWall={MaxHealth=100},CaltropTrap={MaxHealth=5}}}
 B.apply(C);B.apply(C) -- applying twice changes nothing
 assert(C.Match.BattleTrainTimeMultiplier==.8 and C.Buildings.House.HousingBonus==10 and C.BuildingLevels.House[2].Housing==5)
 assert(C.Castle.MaxHealth==175 and C.Buildings.Watchtower.MaxHealth==35 and C.BuildingLevels.Watchtower[1].HP==10.5)
 assert(C.Buildings.Barracks.MaxHealth==29.8 and C.Buildings.Farm.MaxHealth==30 and C.Buildings.House.MaxHealth==35 and C.Buildings.CaltropTrap.MaxHealth==5)
 assert(C.Buildings.WallTower.WallMaxHealth==70 and C.Buildings.LinkedWall.MaxHealth==70)
 return "RTSBalance196: 4/4 checks passed"
end
return B
