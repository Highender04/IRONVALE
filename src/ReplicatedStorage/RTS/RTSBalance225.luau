-- Pass 225: a real counter to splash, and spells worth casting. Runs last in Constants, after pass 214.
-- * Spread formation: was 5 ranks deep at 5-stud spacing, so a Catapult blast (radius 10) still hit about a dozen
--   troops. It is now one wide line at 6-stud spacing, and troops holding it take half damage from every splash hit
--   (catapults, trebuchets, wizards, ships, splash spells). Enforced in RTSServer damageObject. The cost is width:
--   the line needs room, and it reaches a fight one troop at a time.
-- * Spells (unit HP for scale: Swordsman 15, Knight 30, Wizard 20; House 35): damage spells did 4-14, heals 3,
--   buffs 12%. Each spell now has one clear job and a number that changes a fight:
--   Lightning = fast, small, kills an archer; Fire Rain = wide burn on a blob; Meteor = slow, huge, also hits
--   buildings; Frost Nova = halves speed; Rally = +25% speed; Battle Cry = +25% damage; Mending = burst heal that
--   now works in combat; Healing Aura = heal over time.
local B={}
B.SpreadSpacing=6
B.Spread={Columns=10,SplashTaken=.5,Description="One wide, loose line: troops take half damage from splash. Needs room; reaches a fight one troop at a time."}
B.Spells={
 Lightning={Cost=60,Prepare=15,Cooldown=30,Radius=5,Delay=.5,Damage=13,Description="0.5s warning, then 13 damage in a small circle: kills an archer, cripples a wizard. No building damage."},
 Cinder={Name="Fire Rain",Cost=80,Prepare=24,Cooldown=45,Radius=10,Delay=1.2,Damage=9,Description="1.2s warning, then 9 damage across a wide circle. Breaks up tight blobs; Spread lines take half. No building damage."},
 Meteor={Cost=130,Prepare=32,Cooldown=90,Radius=12,Delay=2.5,Damage=24,BuildingDamage=40,Description="2.5s warning. Up to 24 damage to troops and 40 to buildings, falling to 35% at the edge. Get out of the circle."},
 FrostNova={Cost=55,Prepare=16,Cooldown=40,Radius=13,Duration=6,SlowMultiplier=.5,Description="Enemy ground troops move at half speed for 6s. Catch a charge or stop a retreat."},
 Rally={Cost=50,Prepare=16,Cooldown=35,Radius=14,Duration=8,SpeedMultiplier=1.25,Description="Friendly ground troops move 25% faster for 8s. Does not stack with itself."},
 BattleCry={Cost=70,Prepare=18,Cooldown=50,Radius=15,Duration=10,DamageMultiplier=1.25,Description="Allied combat troops deal 25% more damage for 10s. Multiple cries never stack."},
 Mending={Cost=70,Prepare=20,Cooldown=40,Radius=12,Heal=10,Description="Instantly restore 10 HP to friendly troops, even mid-fight. Each troop can be mended once every 8s."},
 HealingAura={Cost=60,Prepare=16,Cooldown=45,Radius=12,Duration=8,HealPerSecond=1.5,Description="Eight-second healing zone: 1.5 HP/s, halved for troops under fire. Overlapping zones do not add up."},
}
-- New spell: the only answer to a siege line that is not "send cavalry". Very slow (40s to prepare, 5s fall), so a
-- siege player who watches the warning can pack up and roll out of the circle.
-- Siege HP for scale: Catapult and Ballista 30, Trebuchet 50, War Wagon 204, Battering Ram 240.
B.NewSpells={
 SiegeBreaker={Name="Siegebreaker",Cost=110,Prepare=40,Cooldown=75,Range=90,Radius=9,Delay=5,SiegeDamage=70,Damage=4,Description="A giant lance falls for 5s, then deals 70 damage to siege engines (kills catapults, ballistas and trebuchets) and 4 to other troops. No building damage."},
}
-- Navy (2026-12-20): pass 77 shrank ship HP to the land scale but missed the Patrol Ship (420 HP, more than two
-- Battleships for 105 g) and kept the Scout Ship's old 6 damage (most damage per gold in the game). docs/navy-review.
B.Units={PatrolShip={MaxHealth=45},RiverScout={AttackDamage=1}}
B.BattleshipDesignText="Unlock Battleships at the Dockyard and the two final fleet doctrines. Choose only one final doctrine per match."
function B.apply(C)
 if C.Balance225 then return end
 C.Balance225=true
 local spread=C.Formations and C.Formations.Spread
 if spread then
  for k,v in B.Spread do spread[k]=v end
  C.TerrainControls.SpreadFormationSpacing=B.SpreadSpacing
  spread.SpacingMultiplier=B.SpreadSpacing/C.Pathfinding.FormationSpacing
 end
 for id,fields in B.Spells do
  local s=C.Spells and C.Spells[id]
  if s then for k,v in fields do s[k]=v end end
 end
 if C.Spells and C.SpellOrder then
  for id,def in B.NewSpells do C.Spells[id]=table.clone(def);if not table.find(C.SpellOrder,id)then table.insert(C.SpellOrder,id)end end
 end
 for id,fields in B.Units do
  local u=C.Units and C.Units[id]
  if u then for k,v in fields do u[k]=v end end
 end
 local bd=C.Upgrades and C.Upgrades.BattleshipDesign76
 if bd then bd.Description=B.BattleshipDesignText end
end
function B.test()
 local C={Formations={Spread={Columns=5,SpacingMultiplier=1.65}},TerrainControls={SpreadFormationSpacing=4.95},Pathfinding={FormationSpacing=1.8},
  Spells={Cinder={Name="Cinder Warning",Damage=3.8,Range=90},Mending={Heal=3.2},Rally={Cost=65}},SpellOrder={"Rally","Cinder"}}
 B.apply(C);B.apply(C) -- applying twice changes nothing; spells the game does not have are skipped
 local sp=C.Formations.Spread
 assert(sp.Columns==10 and sp.SplashTaken==.5 and C.TerrainControls.SpreadFormationSpacing==6)
 assert(math.abs(sp.SpacingMultiplier*C.Pathfinding.FormationSpacing-6)<1e-9)
 assert(C.Spells.Cinder.Name=="Fire Rain"and C.Spells.Cinder.Damage==9 and C.Spells.Cinder.Range==90 and C.Spells.Mending.Heal==10)
 assert(C.Spells.Rally.SpeedMultiplier==1.25 and C.Spells.Meteor==nil)
 for id,s in B.Spells do assert(s.Description and s.Cost and s.Cost>0,id)end
 local N={Units={PatrolShip={MaxHealth=420},RiverScout={AttackDamage=6,VisionRadius=58}},Upgrades={BattleshipDesign76={Description="...Admiral Ship..."}}}
 B.apply(N);assert(N.Units.PatrolShip.MaxHealth==45 and N.Units.RiverScout.AttackDamage==1 and N.Units.RiverScout.VisionRadius==58)
 assert(not N.Upgrades.BattleshipDesign76.Description:find("Admiral"))
 local sb=C.Spells.SiegeBreaker;assert(sb and sb.SiegeDamage>=50 and sb.Delay>=4 and C.SpellOrder[3]=="SiegeBreaker"and #C.SpellOrder==3)
 return "RTSBalance225: 7/7 checks passed"
end
return B
