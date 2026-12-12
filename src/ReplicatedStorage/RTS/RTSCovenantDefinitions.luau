-- Match-long sidegrades. IDs retain existing lobby choices and reservations.
local D={Version=1}
D.Order={"WarDrums","MarchingOrders","RoyalEngineers","MusterRolls","HarvestCharter","RoyalGuard","EmberCovenant"}
D.Perks={
 WarDrums={Name="Vanguard Oath",Playstyle="King-led assault",Summary="Fast infantry assaults; weaker towers",Icon="Army",
  Description="Your melee foot troops attack 20% faster.",
  Tradeoff="Your towers and Castle deal 25% less damage.",
  Counterplay="Kite their infantry, spread out and raid their weaker defenses.",
  KingRule="Melee foot troops near your King deal 15% more damage to troops. The speed bonus stays even if the King dies.",
  Modifiers={{Effect="AttackSpeed",Group="MeleeFoot",Multiplier=1.20},{Effect="Damage",Group="Defenses",Multiplier=.75},{Effect="Damage",Group="MeleeFoot",Multiplier=1.15,Scope="Aura",Target="Unit"}},
  AIPreference={"Swordsman","Spearman","Bowman"}},
 MarchingOrders={Name="Border Raiders",Playstyle="Raids and interception",Summary="Faster raiders and stronger theft",Icon="Army",
  Description="Scouts, Bandits and Thieves move 20% faster. Thieves steal in 4.5 seconds instead of 6 and take 50% more gold.",
  Tradeoff="Siege takes 35% longer to train and your army deals 20% less damage to defenses (not Farms).",
  Counterplay="Scout the roads, catch Thieves while they steal and guard your Farms. Raiders struggle against defended walls.",
  KingRule="Scouts and Bandits near your King deal 15% more damage to troops.",
  TheftDuration=.75,TheftGold=1.50,
  Modifiers={{Effect="MoveSpeed",Group="Raiders",Multiplier=1.20},{Effect="TrainTime",Group="Siege",Multiplier=1.35},{Effect="Damage",Group="Military",Multiplier=.80,Target="Fortification"},{Effect="Damage",Group="RaidFighters",Multiplier=1.15,Scope="Aura",Target="Unit"}},
  AIPreference={"Bandit","Thief","Scout","Bola"}},
 RoyalEngineers={Name="Siegewright Guild",Playstyle="Forward bases and siege",Summary="Fast fieldworks and siege power",Icon="House",UnlockBuilding="Warhorn",
  Description="Builders work 35% faster and siege deals 25% more damage to buildings. Unlocks the Warhorn.",
  Tradeoff="Other troops take 25% longer to train.",
  Counterplay="Flank the siege engines, take out the Hornbearer and attack before their forward base is up.",
  KingRule="Siege near your King reloads 15% faster. The other bonuses stay even if the King dies.",
  Modifiers={{Effect="BuildSpeed",Group="Builder",Multiplier=1.35},{Effect="Damage",Group="Siege",Multiplier=1.25,Target="Building"},{Effect="TrainTime",Group="NonSiegeMilitary",Multiplier=1.25},{Effect="AttackSpeed",Group="Siege",Multiplier=1.15,Scope="Aura"}},
  AIPreference={"Spearman","Swordsman","Ballista","BatteringRam"}},
 MusterRolls={Name="Citizen Levy",Playstyle="Mass infantry and recovery",Summary="Cheap, fast recruits; weaker soldiers",Icon="Army",
  Description="Swordsmen, Spearmen and Archers cost 25% less and train 35% faster.",
  Tradeoff="Those three troops have 20% less health and deal 10% less damage.",
  Counterplay="Splash and chokepoints wreck big groups of cheap troops. One on one, their troops lose.",
  KingRule="Swordsmen, Spearmen and Archers near your King move 10% faster.",
  Modifiers={{Effect="GoldCost",Group="Levy",Multiplier=.75},{Effect="TrainTime",Group="Levy",Multiplier=.65},{Effect="MaxHealth",Group="Levy",Multiplier=.80},{Effect="Damage",Group="Levy",Multiplier=.90},{Effect="MoveSpeed",Group="Levy",Multiplier=1.10,Scope="Aura"}},
  AIPreference={"Swordsman","Spearman","Bowman"}},
 HarvestCharter={Name="Merchant Charter",Playstyle="Investment and expansion",Summary="Better contracts; slower armies",Icon="House",
  Description="Farm upgrades cost 30% less. Market investments earn 35% profit after 3½ minutes.",
  Tradeoff="Troops take 20% longer to train.",
  Counterplay="Attack early, raid their Farms and destroy the Market before it pays out.",
  KingRule="Farms near your King earn 15% more.",
  FarmUpgradeCost=.70,InvestmentProfit=.35,InvestmentResearchProfit=.40,
  Modifiers={{Effect="TrainTime",Group="Military",Multiplier=1.20},{Effect="FarmIncome",Group="Farm",Multiplier=1.15,Scope="Aura"}},
  AIPreference={"Spearman","Bowman","Knight"}},
 RoyalGuard={Name="Ironbound Order",Playstyle="A protected elite core",Summary="Stronger Knights and Shieldmen; fewer recruits",Icon="Army",
  Description="Knights and Shieldmen get 25% more health and deal 15% more damage.",
  Tradeoff="Knights and Shieldmen cost 25% more, train 20% slower and move 10% slower.",
  Counterplay="Spearmen beat Knights and splash beats Shieldmen. Attack from several sides to split them up.",
  KingRule="Knights and Shieldmen near your King take 10% less damage from direct hits (not splash).",
  Modifiers={{Effect="GoldCost",Group="Elite",Multiplier=1.25},{Effect="TrainTime",Group="Elite",Multiplier=1.20},{Effect="MaxHealth",Group="Elite",Multiplier=1.25},{Effect="Damage",Group="Elite",Multiplier=1.15},{Effect="MoveSpeed",Group="Elite",Multiplier=.90},{Effect="DamageTaken",Group="Elite",Multiplier=.90,Scope="Aura",Category="Direct"}},
  AIPreference={"Knight","Shieldman","Bowman","Spearman"}},
 EmberCovenant={Name="Ember Covenant",Playstyle="Magic and area control",Summary="Wider Wizard splash and rapid spell preparation",Icon="House",UnlockBuilding="WizardTower",
  Description="Wizards splash 35% wider and spells prepare 35% faster. Unlocks the Wizard Tower.",
  Tradeoff="Your other troops have 10% less health and siege deals 15% less damage.",
  Counterplay="Spread out, flank the Wizards and focus them with archers. Use siege on Wizard Towers and pick off their weaker troops.",
  KingRule="Wizards near your King attack 15% faster. The other bonuses stay even if the King dies.",
  SpellPrepare=.65,
  Modifiers={{Effect="SplashRadius",Group="Wizard",Multiplier=1.35},{Effect="MaxHealth",Group="NonMageMilitary",Multiplier=.90},{Effect="Damage",Group="Siege",Multiplier=.85},{Effect="AttackSpeed",Group="Wizard",Multiplier=1.15,Scope="Aura"}},
  AIPreference={"Wizard","Shieldman","Bowman","Spearman"}},
}
table.insert(D.Order,"AdmiraltyCharter76")
D.Perks.AdmiraltyCharter76=require(script.Parent.RTSNavyResearch76).Covenant
function D.apply(C)
 C.King.MaxPerks=1;C.King.PerkOrder=table.clone(D.Order);C.King.Perks=D.Perks
 C.Units.King.Tooltip="Your covenant is chosen before queuing and locked for the match. Its doctrine remains active; deploy and protect the King to add his covenant's royal aura. Chapels extend the aura, never change the covenant."
 C.Units.Commander.Tooltip="Available with every covenant. Leads up to 24 assigned troops; assign, regroup and order armies without sacrificing individual control."
 C.Buildings.Warhorn.Description..=" Requires the Siegewright Guild covenant."
 C.Buildings.WizardTower.Description..=" Requires the Ember Covenant. Wizards remain available with every covenant."
end
return D
