-- Match-long sidegrades. IDs retain existing lobby choices and reservations.
local D={Version=1}
D.Order={"WarDrums","MarchingOrders","RoyalEngineers","MusterRolls","HarvestCharter","RoyalGuard","EmberCovenant"}
D.Perks={
 WarDrums={Name="Vanguard Oath",Playstyle="King-led assault",Summary="Fast infantry assaults; weaker towers",Icon="Army",
  Description="Your melee foot soldiers attack 20% faster everywhere. Take the initiative, force a fight and bring the King with the army.",
  Tradeoff="All your defensive buildings, including the Castle, deal 25% less damage. Holding behind towers is less efficient.",
  Counterplay="Kite the infantry, spread against its advance and raid its weaker defenses while the King is committed.",
  KingRule="Within the deployed King's aura, melee foot soldiers deal 15% more damage to enemy troops. The global attack-speed bonus remains if the King falls.",
  Modifiers={{Effect="AttackSpeed",Group="MeleeFoot",Multiplier=1.20},{Effect="Damage",Group="Defenses",Multiplier=.75},{Effect="Damage",Group="MeleeFoot",Multiplier=1.15,Scope="Aura",Target="Unit"}},
  AIPreference={"Swordsman","Spearman","Bowman"}},
 MarchingOrders={Name="Border Raiders",Playstyle="Raids and interception",Summary="Faster raiders and stronger theft",Icon="Army",
  Description="Scouts, Bandits and Thieves move 20% faster. Thieves channel for 4.5 seconds instead of 6 and can steal 50% more treasury gold. Hit exposed fields and leave before reinforcements arrive.",
  Tradeoff="Siege takes 35% longer to recruit. Your military deals 20% less damage to fortifications; Farms retain their normal damage rules.",
  Counterplay="Scout the approaches, intercept Thieves during their channel and protect Farms with troops. A defended wall is difficult for raiders to break.",
  KingRule="Scouts and Bandits within the deployed King's aura deal 15% more damage to enemy troops. Thieves still cannot attack troops.",
  TheftDuration=.75,TheftGold=1.50,
  Modifiers={{Effect="MoveSpeed",Group="Raiders",Multiplier=1.20},{Effect="TrainTime",Group="Siege",Multiplier=1.35},{Effect="Damage",Group="Military",Multiplier=.80,Target="Fortification"},{Effect="Damage",Group="RaidFighters",Multiplier=1.15,Scope="Aura",Target="Unit"}},
  AIPreference={"Bandit","Thief","Scout","Bola"}},
 RoyalEngineers={Name="Siegewright Guild",Playstyle="Forward bases and siege",Summary="Fast fieldworks and siege power",Icon="House",UnlockBuilding="Warhorn",
  Description="Builders construct 35% faster everywhere. Siege deals 25% more damage to buildings. Unlock the Warhorn and establish a protected forward Keep before advancing your engines.",
  Tradeoff="Non-siege military takes 25% longer to recruit. Siege still needs an escort, and Repairmen gain no faster repairs or shorter wall-repair lockouts.",
  Counterplay="Flank the engines, kill the Hornbearer and attack before the forward position is established. Normal anti-siege and tower range rules remain.",
  KingRule="Siege within the deployed King's aura reloads 15% faster. Construction and building-damage bonuses remain if the King falls.",
  Modifiers={{Effect="BuildSpeed",Group="Builder",Multiplier=1.35},{Effect="Damage",Group="Siege",Multiplier=1.25,Target="Building"},{Effect="TrainTime",Group="NonSiegeMilitary",Multiplier=1.25},{Effect="AttackSpeed",Group="Siege",Multiplier=1.15,Scope="Aura"}},
  AIPreference={"Spearman","Swordsman","Ballista","BatteringRam"}},
 MusterRolls={Name="Citizen Levy",Playstyle="Mass infantry and recovery",Summary="Cheap, fast recruits; weaker soldiers",Icon="Army",
  Description="Swordsmen, Spearmen and Archers cost 25% less gold (rounded) and take 35% less time to train. Reinforce quickly, occupy several routes and replace losses instead of relying on a small elite army.",
  Tradeoff="Those three troop types have 20% less maximum health and deal 10% less damage. Housing and all per-type caps still apply. Commanders are available to every covenant.",
  Counterplay="Splash, strong chokepoints and efficient mixed armies punish concentrated levies. Their individual troops lose equal-number fights.",
  KingRule="Levy troops within the deployed King's aura move 10% faster. Keep him close to a reinforcement route; he does not remove their health or damage penalties.",
  Modifiers={{Effect="GoldCost",Group="Levy",Multiplier=.75},{Effect="TrainTime",Group="Levy",Multiplier=.65},{Effect="MaxHealth",Group="Levy",Multiplier=.80},{Effect="Damage",Group="Levy",Multiplier=.90},{Effect="MoveSpeed",Group="Levy",Multiplier=1.10,Scope="Aura"}},
  AIPreference={"Swordsman","Spearman","Bowman"}},
 HarvestCharter={Name="Merchant Charter",Playstyle="Investment and expansion",Summary="Better contracts; slower armies",Icon="House",
  Description="Farm upgrades cost 30% less. Market investments return 35% profit, or 40% after Trade Routes, at the normal 3.5-minute maturity. Commit resources now for a stronger later economy.",
  Tradeoff="Military takes 20% longer to recruit. Investments still risk their principal, share the two-contract limit and give only a 50% principal refund when cancelled.",
  Counterplay="Pressure before contracts mature, raid the Farms and destroy the Market. Unspent future returns cannot defend a Castle.",
  KingRule="Farms within the deployed King's aura earn 15% more before the existing kingdom-yield reductions. Base Farm income remains 15/25 gold per minute.",
  FarmUpgradeCost=.70,InvestmentProfit=.35,InvestmentResearchProfit=.40,
  Modifiers={{Effect="TrainTime",Group="Military",Multiplier=1.20},{Effect="FarmIncome",Group="Farm",Multiplier=1.15,Scope="Aura"}},
  AIPreference={"Spearman","Bowman","Knight"}},
 RoyalGuard={Name="Ironbound Order",Playstyle="A protected elite core",Summary="Stronger Knights and Shieldmen; fewer recruits",Icon="Army",
  Description="Knights and Shieldmen gain 25% maximum health and deal 15% more damage. Build an elite core, support it carefully and preserve expensive veterans.",
  Tradeoff="Knights and Shieldmen cost 25% more, train 20% slower and move 10% slower. Spears still counter Knights; Wizard and siege splash still punish Shieldmen.",
  Counterplay="Use cost-effective Spears against Knights, splash against Shieldmen and multiple attacks to pull the slower elite core apart.",
  KingRule="Knights and Shieldmen within the deployed King's aura take 10% less DIRECT damage. Splash bypasses this aura reduction, including ranged splash projectiles.",
  Modifiers={{Effect="GoldCost",Group="Elite",Multiplier=1.25},{Effect="TrainTime",Group="Elite",Multiplier=1.20},{Effect="MaxHealth",Group="Elite",Multiplier=1.25},{Effect="Damage",Group="Elite",Multiplier=1.15},{Effect="MoveSpeed",Group="Elite",Multiplier=.90},{Effect="DamageTaken",Group="Elite",Multiplier=.90,Scope="Aura",Category="Direct"}},
  AIPreference={"Knight","Shieldman","Bowman","Spearman"}},
 EmberCovenant={Name="Ember Covenant",Playstyle="Magic and area control",Summary="Wider Wizard splash and rapid spell preparation",Icon="House",UnlockBuilding="WizardTower",
  Description="Wizards have 35% wider splash radius. Spells take 35% less time to prepare. Unlock the fragile Wizard Tower and use spells and spacing to control where armies can fight.",
  Tradeoff="Non-mage military has 10% less maximum health, and siege deals 15% less damage. Spell costs, cooldowns and anti-stacking rules remain unchanged.",
  Counterplay="Spread formations, flank Wizards and focus them with ranged fire. Use siege against Wizard Towers; catch the fragile screening troops.",
  KingRule="Wizards within the deployed King's aura cast attacks 15% faster. Their wider splash and quicker spell preparation remain if the King falls.",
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
