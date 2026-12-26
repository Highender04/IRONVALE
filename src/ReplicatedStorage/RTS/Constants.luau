-- Shared gameplay definitions for Ironvale. Server, UI, AI and balance reports use this catalog.

local C = {}

C.Version = "10.2.74"

-- =========================================================
-- FEATURE FLAGS
-- =========================================================

C.Features = {
	Hospital = true,
	Blacksmith = true,
	Market = true,
	Gatehouse = true,
	Outpost = true,
	Armory = true,
	Keep = true,
	Chapel = true,
	TrebuchetWorkshop = true,
	TrainingYard = true,
	StableYard = true,
	Well = true,

	AttackMove = true,
	ControlGroups = true,
	DoubleClickSelect = true,
	ShiftQueue = true,
	ProductionQueues = true,
	RallyPoints = false,
	IdleBuilder = true,
	UnitStances = true,
	Patrol = true,
	Follow = true,

	KingPaths = false,
	KingPerks = true,
	KingDeathPenalty = false,
	Veterancy = true,
	Garrisoning = true,
	FogOfWar = true,
	Minimap = true,
	BuildingHotkeys = true,
	PlacementFeedback = true,
	EconomyBreakdown = true,
	UnitTooltips = true,
	WoundedState = true,
}

-- =========================================================
-- CORE ECONOMY / CAPS
-- =========================================================

C.GateControls={
 Order={"Auto","Open","Locked"},
 Modes={
  Auto={DisplayName="Auto",Description="Opens for your troops and closes behind them. Enemies can sneak through while it's open."},
  Open={DisplayName="Hold Open",Description="Keeps the gate open for everyone, enemies too."},
  Locked={DisplayName="Locked",Description="Keeps the gate shut, even for your own troops."},
 },
}

C.Capacity = {
	BaseBuild = 0,
	BaseHousing = 0,
}

C.Economy = {
	StartingGold = 180,
	IncomeInterval = 1,

	FarmIncome = 0.8,
	CastleIncome = 1,
	MarketIncome = 0,
	FullIncomeMarkets = 0,
	ExtraMarketIncomeMultiplier = 0,


	-- UI conversion only.
	IntervalsPerMinute = 60,
}

C.Research={CancelRefund=0.80}

C.Building = {
	BuildRange = 26,
	GridSize = 2, -- Legacy editor/tuning compatibility; gameplay positions are unsnapped.
	FreePlacement = true,

	MaxAssistBuilders = 5,
	ExtraBuilderSpeed = 0.45,

	CancelAfterNoBuilder = 25,
	RefundOnCancel = 0.50,

	-- Unit production queue.
	QueueLimit = 5,
	QueueCancelRefund = 0.80,
}

-- =========================================================
-- BUILDINGS
-- =========================================================

C.Buildings = {
	Farm = {
		DisplayName = "Farm",
		GoldCost = 120,
		BuildTime = 20,
		BuildWeight = 1,
		MaxHealth = 300,
		Size = Vector3.new(12, 1, 12),
		RequiresFarmSpot = true,
		Factory = "Farm",

		GoldIncome = 2,

		Description = "15 gold/min before bonuses. Claim an empty Farm plot and protect it from raids. Maximum level 2.",
	},

	House = {
		DisplayName = "House",
		GoldCost = 70,
		BuildTime = 12,
		BuildWeight = 1,
		MaxHealth = 575,
		Size = Vector3.new(12, 8, 10),
		HousingBonus = 6,
		Factory = "House",

		Description = "+6 Housing when completed.",
	},

	BuildHut = {
		DisplayName = "Building Hut",
		GoldCost = 90,
		BuildTime = 15,
		BuildWeight = 0,
		MaxHealth = 475,
		Size = Vector3.new(9, 7, 8),
		BuildCapacityBonus = 5,
		Factory = "BuildHut",

		Description = "+5 Build Capacity. Costs no Build Capacity.",
	},


	Hospital = {
		DisplayName = "Hospital",
		GoldCost = 130,
		BuildTime = 24,
		BuildWeight = 1.5,
		MaxHealth = 700,
		Size = Vector3.new(16, 9, 14),
		Factory = "Hospital",

		-- Units enter the Hospital to recover.
		GarrisonCapacity = 6,
		HealPerSecond = 16,
		EntryRange = 10,
		AutoReleaseHealthFraction = 1.0,

		-- Surgeon is produced here.
		Trains = {"Surgeon"},

		Description = "Garrisons up to 6 wounded troops and heals them quickly.",
	},

	Blacksmith = {
		DisplayName = "Blacksmith",
		GoldCost = 160,
		BuildTime = 30,
		BuildWeight = 2,
		MaxHealth = 850,
		Size = Vector3.new(14, 9, 12),
		Factory = "Blacksmith",

		ProvidesUpgrades = true,

		Description = "Researches permanent military upgrades.",
	},

	Market = {
		DisplayName = "Market",
		GoldCost = 140,
		BuildTime = 30,
		BuildWeight = 1.5,
		MaxHealth = 650,
		Size = Vector3.new(15, 8, 13),
		Factory = "Market",

		GoldIncome = 1,

		Description = "No passive income. Invest gold for 3.5 minutes for principal plus profit. Contracts are managed in the Economy tab.",
	},

	Barracks = {
		DisplayName = "Barracks",
		GoldCost = 140,
		BuildTime = 24,
		BuildWeight = 2,
		MaxHealth = 900,
		Size = Vector3.new(16, 9, 14),
		Factory = "Barracks",

		Trains = {
			"Swordsman",
			"Spearman",
			"Shieldman",
			"Halberdier",
		},

		Description = "Trains infantry.",
	},

	ArcheryRange = {
		DisplayName = "Archery Range",
		GoldCost = 150,
		BuildTime = 24,
		BuildWeight = 2,
		MaxHealth = 825,
		Size = Vector3.new(16, 8, 14),
		Factory = "ArcheryRange",

		Trains = {
			"Bowman",
			"Crossbowman",
			"Longbowman",
		},

		Description = "Trains ranged infantry.",
	},

	Stable = {
		DisplayName = "Stable",
		GoldCost = 210,
		BuildTime = 36,
		BuildWeight = 2,
		MaxHealth = 950,
		Size = Vector3.new(18, 9, 15),
		Factory = "Stable",

		Trains = {
			"Scout",
			"LightCavalry",
			"Knight",
			"MountedArcher",
		},

		Description = "Trains scouts and cavalry.",
	},

	SiegeWorkshop = {
		DisplayName = "Siege Workshop",
		GoldCost = 230,
		BuildTime = 48,
		BuildWeight = 2,
		MaxHealth = 1000,
		Size = Vector3.new(18, 10, 16),
		Factory = "SiegeWorkshop",

		Trains = {
			"BatteringRam",
			"Catapult",
		},

		Description = "Produces rams and catapults.",
	},

	TrebuchetWorkshop = {
		DisplayName = "Trebuchet Workshop",
		GoldCost = 280,
		BuildTime = 65,
		BuildWeight = 2.5,
		MaxHealth = 1050,
		Size = Vector3.new(20, 11, 18),
		Factory = "TrebuchetWorkshop",

		Trains = {"Trebuchet"},
		RequiresBuilding = "Armory",

		Description = "Builds long-range Trebuchets. Needs an Armory.",
	},

	Armory = {
		DisplayName = "Armory",
		GoldCost = 190,
		BuildTime = 40,
		BuildWeight = 2,
		MaxHealth = 950,
		Size = Vector3.new(15, 10, 14),
		Factory = "Armory",

		UnlocksUnits = {
			"Halberdier",
			"Longbowman",
			"MountedArcher",
			"Trebuchet",
		},

		Description = "Unlocks advanced troops and siege weapons.",
	},

	TrainingYard = {
		DisplayName = "Training Yard",
		GoldCost = 120,
		BuildTime = 20,
		BuildWeight = 1,
		MaxHealth = 500,
		Size = Vector3.new(14, 2, 14),
		Factory = "TrainingYard",

		Radius = 44,
		ProductionSpeedMultiplier = 1.20,
		AffectsBuildingTypes = {
			Barracks = true,
			ArcheryRange = true,
		},

		Description = "Nearby Barracks and Archery Ranges train units 20% faster.",
	},

	StableYard = {
		DisplayName = "Stable Yard",
		GoldCost = 150,
		BuildTime = 24,
		BuildWeight = 1,
		MaxHealth = 525,
		Size = Vector3.new(16, 2, 14),
		Factory = "StableYard",

		Radius = 44,
		ProductionSpeedMultiplier = 1.20,
		AffectsBuildingTypes = {
			Stable = true,
		},

		Description = "Nearby Stables train cavalry 20% faster.",
	},

	Chapel = {
		DisplayName = "Chapel",
		GoldCost = 170,
		BuildTime = 30,
		BuildWeight = 1.5,
		MaxHealth = 675,
		Size = Vector3.new(13, 12, 12),
		Factory = "Chapel",

		KingAuraRadiusBonus = 5,

		Description = "Unlocks a second royal perk and extends your King's command radius by 5 studs.",
	},

	Well = {
		DisplayName = "Well",
		GoldCost = 85,
		BuildTime = 18,
		BuildWeight = 0.75,
		MaxHealth = 450,
		Size = Vector3.new(7, 5, 7),
		Factory = "Well",

		HealingRadius = 24,
		HealingPerSecond = 3,
		CombatLockSeconds = 5,

		Description = "Heals nearby troops when they are out of combat. Wells don't stack.",
	},

	Outpost = {
		DisplayName = "Outpost",
		GoldCost = 80,
		BuildTime = 18,
		BuildWeight = 0.75,
		MaxHealth = 450,
		Size = Vector3.new(7, 11, 7),
		Factory = "Outpost",

		VisionRadius = 65,

		Description = "Cheap vision structure. Does not attack.",
	},

	Watchtower = {
		DisplayName = "Watchtower",
		GoldCost = 120,
		BuildTime = 24,
		BuildWeight = 1.5,
		MaxHealth = 725,
		Size = Vector3.new(8, 16, 8),
		Factory = "Watchtower",

		AttackRange = 42,
		Damage = 14,
		AttackCooldown = 1.15,
		ProjectileSpeed = 105,

		VisionRadius = 55,

		GarrisonCapacity = 2,
		GarrisonAllowedClasses = {
			Ranged = true,
		},
		AttackSpeedBonusPerGarrison = 0.12,

		Description = "Defensive tower. Up to 2 ranged troops can garrison inside.",
	},

	Gatehouse = {
		DisplayName = "Gatehouse",
		GoldCost = 90,
		BuildTime = 22,
		BuildWeight = 1,
		MaxHealth = 1600,
		Size = Vector3.new(12, 10, 6),
		Factory = "Gatehouse",

		LinkRange = 38,
		AutoOpenRange = 14,
		CloseDelay = 1.5,
		PassageClearance = 2.8,
		OpenSeconds = 0.45,
		OpenForAllies = true,

		Description = "Place over a straight allied wall. Select the gate for Auto, Hold Open or Locked controls. An open gate lets enemies through too.",
	},

	WallTower = {
		DisplayName = "Wall Tower",
		GoldCost = 65,
		BuildTime = 15,
		BuildWeight = 0.45,
		MaxHealth = 950,
		Size = Vector3.new(7, 11, 7),
		Factory = "WallTower",
		ContinuousPlacement = true,

		LinkRange = 38,
		WallHeight = 8,
		WallThickness = 2.2,
		WallEndInset = 3.0,
		WallMaxHealth = 950,

		AttackRange = 28,
		Damage = 6,
		AttackCooldown = 1.6,
		ProjectileSpeed = 100,

		VisionRadius = 42,

		Description = "Towers link to two neighbors and snap beside natural cliffs. Use rock faces to close a defensive line; leave room in a straight wall for a Gatehouse.",
	},

	Keep = {
		DisplayName = "Keep",
		GoldCost = 350,
		BuildTime = 60,
		BuildWeight = 3.5,
		MaxHealth = 2400,
		Size = Vector3.new(20, 18, 20),
		Factory = "Keep",

		HousingBonus = 8,
		BuildCapacityBonus = 2,

		AttackRange = 36,
		Damage = 12,
		AttackCooldown = 1.35,
		ProjectileSpeed = 105,

		GarrisonCapacity = 6,

		Description = "Expensive secondary stronghold. It does not replace your Castle.",
	},

	-- Automatically generated wall section.
	LinkedWall = {
		DisplayName = "Stone Wall",
		GoldCost = 0,
		BuildTime = 0,
		BuildWeight = 0,
		MaxHealth = 950,
		Size = Vector3.new(2.2, 8, 12),
		Factory = "LinkedWall",
		Hidden = true,

		Description = "Connects your towers automatically.",
	},

	Wall = {
		DisplayName = "Legacy Stone Wall",
		GoldCost = 15,
		BuildTime = 6,
		BuildWeight = 0.15,
		MaxHealth = 1100,
		Size = Vector3.new(12, 8, 2),
		Factory = "Wall",
		Hidden = true,

		Description = "Legacy wall kept for old maps.",
	},
}

-- =========================================================
-- CASTLE
-- =========================================================

C.Castle = {
	DisplayName = "Castle",

	MaxHealth = 3200,

	BuildCapacityBonus = 8,
	HousingBonus = 10,
	GoldIncome = 5,

	Trains = {
		"Builder",
		"Swordsman",
		"Bowman",
		"Repairman",
	},

	AttackRange = 30,
	Damage = 10,
	AttackCooldown = 1.4,
	ProjectileSpeed = 100,

	GarrisonCapacity = 10,

	VisionRadius = 70,
}

-- =========================================================
-- BUILD MENU
-- =========================================================

C.BuildMenuOrder = {
	-- Economy / population.
	"Farm",
	"House",
	"BuildHut",
	"Market",

	-- Recovery / support.
	"Hospital",
	"Well",
	"Chapel",

	-- Production.
	"Barracks",
	"ArcheryRange",
	"Stable",
	"SiegeWorkshop",
	"TrebuchetWorkshop",

	-- Military support / tech.
	"Blacksmith",
	"Armory",
	"TrainingYard",
	"StableYard",

	-- Defense / vision.
	"Outpost",
	"Watchtower",
	"WallTower",
	"Gatehouse",
	"Keep",
}

-- Suggested default build hotkeys.
C.BuildHotkeys = {
	Farm = "F",
	House = "H",
	BuildHut = "U",
	Market = "K",

	Hospital = "O",
	Well = "L",
	Chapel = "C",

	Barracks = "B",
	ArcheryRange = "A",
	Stable = "S",
	SiegeWorkshop = "G",
	TrebuchetWorkshop = "T",

	Blacksmith = "X",
	Armory = "R",
	TrainingYard = "Y",
	StableYard = "J",

	Outpost = "I",
	Watchtower = "W",
	WallTower = "V",
	Gatehouse = "D",
	Keep = "E",
}

-- =========================================================
-- KING
-- =========================================================

C.King = {
 AuraRadius = 30,
 CanRespawn = false,
 -- Perks replace the old blanket buffs and bundled king paths.
 MoveSpeedMultiplier = 1, AttackSpeedMultiplier = 1, BuildSpeedMultiplier = 1,
 DeathPenalty = {MoveSpeedMultiplier=1, AttackSpeedMultiplier=1},
 Paths = {}, MaxPerks = 1,
 PerkOrder = {"WarDrums","MarchingOrders","RoyalEngineers","MusterRolls","HarvestCharter","RoyalGuard"},
 Perks = {
  WarDrums = {Name="War Drums",Effect="AttackSpeed",Target="MeleeFoot",Multiplier=1.10,Summary="+10% attack speed",Description="Your melee foot soldiers attack 10% faster near the King."},
  MarchingOrders = {Name="Marching Orders",Effect="MoveSpeed",Target="Foot",Multiplier=1.08,Summary="+8% movement speed",Description="Your foot soldiers move 8% faster near the King. Mounted units keep their normal speed."},
  RoyalEngineers = {Name="Royal Engineers",Effect="BuildSpeed",Target="Builder",Multiplier=1.20,Summary="+20% construction speed",Description="Your Builders construct 20% faster near the King. Multiple Builders do not stack this perk."},
  MusterRolls = {Name="Muster Rolls",Effect="ProductionSpeed",Target="Production",Multiplier=1.15,Summary="+15% recruitment speed",Description="Your production buildings train units 15% faster while the King stays nearby."},
  HarvestCharter = {Name="Harvest Charter",Effect="FarmIncome",Target="Farm",Multiplier=1.10,Summary="+10% farm income",Description="Your Farms earn 10% more while the King stays nearby. Markets receive no bonus."},
  RoyalGuard = {Name="Royal Guard",Effect="DamageTaken",Target="Foot",Multiplier=0.92,Summary="8% less damage taken",Description="Your foot soldiers take 8% less damage near the King. Kings, cavalry and siege are excluded."},
 },
}

-- =========================================================
-- AVATAR
-- =========================================================

C.Avatar = {
	DefaultWalkSpeed = 16,
	MinWalkSpeed = 8,
	MaxWalkSpeed = 30,
	Step = 2,
}

-- =========================================================
-- UNITS
-- =========================================================

C.Units = {
	King = {
		DisplayName = "King",
		GoldCost = 0,
		TrainTime = 0,
		Housing = 0,

		MaxHealth = 420,
		WalkSpeed = 15,

		AttackDamage = 22,
		AttackRange = 5,
		AttackCooldown = 1.10,
		AggroRange = 20,

		VisionRadius = 45,

		CanBuild = false,
		CanRepair = false,
		CanHeal = false,
		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "King",

		Tooltip = "Choose two royal perks each match. Your living King grants their buffs nearby; a Chapel unlocks the second choice.",
	},

	Builder = {
		DisplayName = "Builder",
		GoldCost = 45,
		TrainTime = 8,
		Housing = 1,

		MaxHealth = 100,
		WalkSpeed = 13,

		AttackDamage = 4,
		AttackRange = 4,
		AttackCooldown = 1.50,
		AggroRange = 8,

		VisionRadius = 30,

		CanBuild = true,
		CanRepair = false,
		CanHeal = false,
		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Worker",

		Tooltip = "Constructs buildings. Very weak in combat.",
	},

	Repairman = {
		DisplayName = "Repairman",
		GoldCost = 60,
		TrainTime = 10,
		Housing = 1,

		MaxHealth = 115,
		WalkSpeed = 13,

		AttackDamage = 0,
		AttackRange = 0,
		AttackCooldown = 999,
		AggroRange = 0,

		VisionRadius = 30,

		RepairRange = 8,
		RepairPerSecond = 42,
		AutoRepairRadius = 28,

		CanBuild = false,
		CanRepair = true,
		CanHeal = false,
		CanAttackBuildings = false,
		CanAttackUnits = false,
		CanCrossWater = false,

		CombatClass = "Support",

		MaxRepairersPerTarget = 2,
		Tooltip = "Repairs friendly buildings for free. Up to two workers can repair a building. Cannot attack.",
	},

	Surgeon = {
		DisplayName = "Surgeon",
		GoldCost = 95,
		TrainTime = 16,
		Housing = 1,

		MaxHealth = 95,
		WalkSpeed = 14,

		AttackDamage = 0,
		AttackRange = 0,
		AttackCooldown = 999,
		AggroRange = 0,

		VisionRadius = 32,

		HealRange = 7,
		HealPerSecond = 9,
		AutoHealRadius = 20,
		CannotHealTargetInCombatFor = 3,

		CanBuild = false,
		CanRepair = false,
		CanHeal = true,
		CanAttackBuildings = false,
		CanAttackUnits = false,
		CanCrossWater = false,

		CombatClass = "Support",

		Tooltip = "Slowly heals friendly troops outside heavy combat.",
	},

	Scout = {
		DisplayName = "Scout",
		GoldCost = 45,
		TrainTime = 8,
		Housing = 1,

		MaxHealth = 80,
		WalkSpeed = 21,

		AttackDamage = 6,
		AttackRange = 4,
		AttackCooldown = 1.10,
		AggroRange = 12,

		VisionRadius = 68,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Scout",

		Tags = { Cavalry=true },
		BuildingDamageMultiplier = .35,
		Tooltip = "Very fast reconnaissance unit with excellent vision and weak combat stats.",
	},

	Swordsman = {
		DisplayName = "Swordsman",
		GoldCost = 75,
		TrainTime = 12,
		Housing = 1,

		MaxHealth = 210,
		WalkSpeed = 14,

		AttackDamage = 22,
		AttackRange = 5,
		AttackCooldown = 1.05,
		AggroRange = 20,

		VisionRadius = 34,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "HeavyInfantry",
		BonusDamage = {
			Worker = 4,
			Spearman = 8,
			HeavyPolearm = 8,
		},

		Tags = { Infantry=true, Armored=true },
		BuildingDamageMultiplier = .65,
		Tooltip = "Reliable frontline infantry with balanced damage and durability.",
	},

	Shieldman = {
		DisplayName = "Shieldman",
		GoldCost = 115,
		TrainTime = 14,
		Housing = 2,

		MaxHealth = 240,
		WalkSpeed = 11.5,

		AttackDamage = 8,
		AttackRange = 5,
		AttackCooldown = 1.20,
		AggroRange = 18,

		VisionRadius = 32,

		RangedDamageTakenMultiplier = 1,
  DirectDamageTakenMultiplier = .22,
  SplashDamageTakenMultiplier = 1.5,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "ShieldInfantry",

		Tags = { Infantry=true, Armored=true },
		BuildingDamageMultiplier = .5,
		Tooltip = "Slow tank: ordinary direct damage is heavily reduced; splash bypasses the shield wall.",
	},

	Spearman = {
		DisplayName = "Spearman",
		GoldCost = 65,
		TrainTime = 10,
		Housing = 1,

		MaxHealth = 190,
		WalkSpeed = 14,

		AttackDamage = 16,
		AttackRange = 6,
		AttackCooldown = 1.10,
		AggroRange = 20,

		VisionRadius = 34,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Spearman",
		BonusDamage = {
			Cavalry = 32,
			RangedCavalry = 24,
		},

		Tags = { Infantry=true, Polearm=true },
		BuildingDamageMultiplier = .4,
		Tooltip = "Cost-effective anti-cavalry infantry.",
	},

	Halberdier = {
		DisplayName = "Halberdier",
		GoldCost = 120,
		TrainTime = 18,
		Housing = 1,
		RequiresBuilding = "Armory",

		MaxHealth = 220,
		WalkSpeed = 13,

		AttackDamage = 20,
		AttackRange = 6,
		AttackCooldown = 1.15,
		AggroRange = 21,

		VisionRadius = 35,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "HeavyPolearm",
		BonusDamage = {
			Cavalry = 40,
			RangedCavalry = 32,
		},

		Tags = { Infantry=true, Polearm=true, Armored=true },
		BuildingDamageMultiplier = .45,
		Tooltip = "Advanced anti-cavalry infantry. Requires an Armory.",
	},

	Bowman = {
		DisplayName = "Bowman",
		GoldCost = 80,
		TrainTime = 12,
		Housing = 1,

		MaxHealth = 125,
		WalkSpeed = 14,

		AttackDamage = 15,
		AttackRange = 27,
		AttackCooldown = 1.25,
		ProjectileSpeed = 110,
		AggroRange = 31,

		VisionRadius = 39,
		Ranged = true,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Ranged",
		BonusDamage = {
			Spearman = 10,
			HeavyPolearm = 10,
			RangedCavalry = 8,
			Worker = 4,
		},

		BuildingDamageMultiplier = .3,
		Tooltip = "Basic ranged unit. Strong when protected by a frontline.",
	},

	Crossbowman = {
		DisplayName = "Crossbowman",
		GoldCost = 110,
		TrainTime = 18,
		Housing = 1,

		MaxHealth = 145,
		WalkSpeed = 13,

		AttackDamage = 22,
		AttackRange = 25,
		AttackCooldown = 1.55,
		ProjectileSpeed = 125,
		AggroRange = 30,

		VisionRadius = 38,
		Ranged = true,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Ranged",
		BonusDamage = {
			Armored = 16,
			Cavalry = 6,
			RangedCavalry = 8,
		},

		BuildingDamageMultiplier = .3,
		ShieldPenetration = .65,
		Tooltip = "Slower firing ranged unit that punishes armored infantry.",
	},

	Longbowman = {
		DisplayName = "Longbowman",
		GoldCost = 130,
		TrainTime = 20,
		Housing = 1,
		RequiresBuilding = "Armory",

		MaxHealth = 105,
		WalkSpeed = 12.5,

		AttackDamage = 20,
		AttackRange = 36,
		AttackCooldown = 1.70,
		ProjectileSpeed = 135,
		AggroRange = 41,

		VisionRadius = 45,
		Ranged = true,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Ranged",

		BonusDamage = { Spearman=10, HeavyPolearm=10, RangedCavalry=6 },
		BuildingDamageMultiplier = .25,
		Tooltip = "Extreme-range archer. Fragile and slow firing. Requires an Armory.",
	},

	LightCavalry = {
		DisplayName = "Light Cavalry",
		GoldCost = 120,
		TrainTime = 18,
		Housing = 1,

		MaxHealth = 205,
		WalkSpeed = 22,

		AttackDamage = 20,
		AttackRange = 5,
		AttackCooldown = 1.05,
		AggroRange = 22,

		VisionRadius = 42,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Cavalry",
		BonusDamage = {
			Worker = 10,
			Siege = 8,
		},

		BuildingDamageMultiplier = .5,
		Tooltip = "Fast raider for attacking workers and exposed siege.",
	},

	Knight = {
		DisplayName = "Knight",
		GoldCost = 180,
		TrainTime = 25,
		Housing = 2,

		MaxHealth = 300,
		WalkSpeed = 19,

		AttackDamage = 28,
		AttackRange = 5,
		AttackCooldown = 1.15,
		AggroRange = 24,

		VisionRadius = 40,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Cavalry",
		BonusDamage = {
			Ranged = 12,
		},

		Tags = { Cavalry=true, Armored=true },
		BuildingDamageMultiplier = .65,
		Tooltip = "Heavy cavalry. Excellent against ranged troops, vulnerable to polearms.",
	},

	MountedArcher = {
		DisplayName = "Mounted Archer",
		GoldCost = 165,
		TrainTime = 24,
		Housing = 2,
		RequiresBuilding = "Armory",

		MaxHealth = 180,
		WalkSpeed = 20,

		AttackDamage = 14,
		AttackRange = 24,
		AttackCooldown = 1.20,
		ProjectileSpeed = 120,
		AggroRange = 29,

		VisionRadius = 44,
		Ranged = true,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "RangedCavalry",

		BuildingDamageMultiplier = .25,
		Tooltip = "Mobile ranged cavalry for harassment. Requires an Armory.",
	},

	BatteringRam = {
		DisplayName = "Battering Ram",
		GoldCost = 200,
		TrainTime = 30,
		Housing = 3,

		MaxHealth = 560,
		WalkSpeed = 9,

		AttackDamage = 8,
		AttackRange = 6,
		AttackCooldown = 2.00,
		AggroRange = 0,

		VisionRadius = 28,

		CanAttackBuildings = true,
		CanAttackUnits = false,
		CanCrossWater = false,

		CombatClass = "Siege",
		BonusDamage = {
			Building = 72,
			Fortification = 96,
		},

		RangedDamageTakenMultiplier = .35,
		Tooltip = "Durable close-range siege unit. Cannot attack soldiers.",
	},

	Catapult = {
		DisplayName = "Catapult",
		GoldCost = 250,
		TrainTime = 35,
		Housing = 3,

		MaxHealth = 420,
		WalkSpeed = 8,

		AttackDamage = 38,
		AttackRange = 45,
		MinAttackRange = 8,
		AttackCooldown = 3.20,
		ProjectileSpeed = 72,
		AggroRange = 48,

		VisionRadius = 48,
		Ranged = true,

		SplashRadius = 10,
		SplashDamageMultiplier = 0.65,

		CanAttackBuildings = true,
		CanAttackUnits = true,
		CanCrossWater = false,

		CombatClass = "Siege",
		BonusDamage = {
			Building = 35,
		},

		RangedDamageTakenMultiplier = .8,
		Tooltip = "Area-damage siege weapon. Excellent against clustered troops.",
	},

	Trebuchet = {
		DisplayName = "Trebuchet",
		GoldCost = 320,
		TrainTime = 50,
		Housing = 4,
		RequiresBuilding = "TrebuchetWorkshop",

		MaxHealth = 380,
		WalkSpeed = 6,

		AttackDamage = 10,
		AttackRange = 70,
		MinAttackRange = 18,
		AttackCooldown = 5.00,
		ProjectileSpeed = 58,
		AggroRange = 74,

		VisionRadius = 60,
		Ranged = true,

		DeployTime = 4,
		PackTime = 2,

		CanAttackBuildings = true,
		CanAttackUnits = false,
		CanCrossWater = false,

		CombatClass = "Siege",
		BonusDamage = {
			Building = 150,
			Fortification = 200,
		},

		RangedDamageTakenMultiplier = .8,
		Tooltip = "Very long-range anti-building siege weapon. Slow and vulnerable.",
	},
}

-- =========================================================
-- BLACKSMITH UPGRADES
-- =========================================================

C.Upgrades = {
	InfantryWeapons1 = {
		DisplayName = "Infantry Weapons I",
		GoldCost = 100,
		ResearchTime = 45,
		Building = "Blacksmith",

		Effects = {
			MeleeDamageMultiplier = 1.08,
		},

		Description = "+8% melee infantry damage.",
	},

	InfantryArmor1 = {
		DisplayName = "Infantry Armor I",
		GoldCost = 120,
		ResearchTime = 50,
		Building = "Blacksmith",

		Effects = {
			InfantryHealthMultiplier = 1.08,
		},

		Description = "+8% infantry maximum health.",
	},

	Fletching = {
		DisplayName = "Fletching",
		GoldCost = 100,
		ResearchTime = 45,
		Building = "Blacksmith",

		Effects = {
			RangedAttackRangeBonus = 2,
		},

		Description = "+2 attack range for ranged infantry.",
	},

	ReinforcedShields = {
		DisplayName = "Reinforced Shields",
		GoldCost = 140,
		ResearchTime = 55,
		Building = "Blacksmith",

		Effects = {
			InfantryRangedDamageTakenMultiplier = 0.90,
		},

		Description = "Infantry takes 10% less ranged damage.",
	},

	HorseArmor = {
		DisplayName = "Horse Armor",
		GoldCost = 160,
		ResearchTime = 65,
		Building = "Blacksmith",

		Effects = {
			CavalryHealthMultiplier = 1.10,
		},

		Description = "+10% cavalry maximum health.",
	},

	SiegeEngineering = {
		DisplayName = "Siege Engineering",
		GoldCost = 180,
		ResearchTime = 75,
		Building = "Blacksmith",

		Effects = {
			SiegeBuildingDamageMultiplier = 1.15,
		},

		Description = "+15% siege damage against buildings.",
	},
}

C.Upgrades.CropRotation = {DisplayName="Crop Rotation",GoldCost=180,ResearchTime=90,Building="Market",Effects={FarmIncomeMultiplier=1.15},Description="Farms generate 15% more gold, before kingdom yield."}
C.Upgrades.TradeRoutes = {DisplayName="Trade Routes",GoldCost=160,ResearchTime=75,Building="Market",Effects={InvestmentProfit=.25},Description="New investments return 25% profit instead of 20%."}
C.Formations = {Box={Columns=0},Line={Columns=8},Column={Columns=2}}
C.UpgradeOrder = {"CropRotation","TradeRoutes",
	"InfantryWeapons1",
	"InfantryArmor1",
	"Fletching",
	"ReinforcedShields",
	"HorseArmor",
	"SiegeEngineering",
}

-- =========================================================
-- WOUNDED / HEALING
-- =========================================================

C.Wounded = {
	Enabled = true,

	TriggerHealthFraction = 0.25,
	ClearHealthFraction = 0.50,

	MoveSpeedMultiplier = 0.85,
}

C.Healing = {
	-- Surgeon / Well do not heal units recently damaged.
	DefaultCombatLockSeconds = 4,

	-- Hospital can still heal garrisoned troops because they are removed
	-- from active combat while inside.
	HospitalIgnoresCombatLock = true,
}

-- =========================================================
-- VETERANCY
-- =========================================================

C.Veterancy = {
	Enabled = true,

	Levels = {
		{
			Name = "Recruit",
			RequiredKills = 0,
			HealthMultiplier = 1.00,
			DamageMultiplier = 1.00,
			MoveSpeedMultiplier = 1.00,
			Stars = 0,
		},

		{
			Name = "Veteran",
			RequiredKills = 2,
			HealthMultiplier = 1.05,
			DamageMultiplier = 1.05,
			MoveSpeedMultiplier = 1.00,
			Stars = 1,
		},

		{
			Name = "Elite",
			RequiredKills = 5,
			HealthMultiplier = 1.10,
			DamageMultiplier = 1.10,
			MoveSpeedMultiplier = 1.05,
			Stars = 2,
		},
	},
}

-- =========================================================
-- UNIT STANCES
-- =========================================================

C.Stances = {
	Default = "Defensive",

	Aggressive = {
		DisplayName = "Aggressive",
		ChaseMultiplier = 1.80,
		ReturnToPosition = false,
	},

	Defensive = {
		DisplayName = "Defensive",
		ChaseMultiplier = 1.00,
		ReturnToPosition = true,
	},

	Hold = {
		DisplayName = "Hold Position",
		ChaseMultiplier = 0,
		ReturnToPosition = true,
	},
}

-- =========================================================
-- ORDER / CONTROL QOL
-- =========================================================

C.Controls = {
	AttackMoveKey = "Q",
	PatrolKey = "P",
	FollowKey = "F",

	IdleBuilderKey = "Period",

	ControlGroupModifier = "LeftControl",
	ControlGroupKeys = {
		"One",
		"Two",
		"Three",
		"Four",
		"Five",
		"Six",
		"Seven",
		"Eight",
		"Nine",
	},

	QueueModifier = "LeftShift",

	DoubleClickWindow = 0.40,
	-- false: double-click selects every owned unit/building of that type; Ctrl+double-click limits it to the screen.
	DoubleClickVisibleOnly = false,

	DragThresholdPixels = 8,
}

C.OrderQueue = {
	MaxOrdersPerUnit = 10,
}

C.Patrol = {
	ArrivalDistance = 3,
}

C.Follow = {
	DefaultDistance = 8,
	KingGuardDistance = 10,
}

-- =========================================================
-- PRODUCTION / RALLY
-- =========================================================

C.Production = {
	QueueLimit = 5,
	CancelRefund = 0.80,

	RallyMarkerLifetime = math.huge,

	TrainingYardMultiplier = 1.20,
	StableYardMultiplier = 1.20,
}

-- =========================================================
-- GARRISONING
-- =========================================================

C.Garrison = {
	Enabled = true,

	Buildings = {
		Castle = {
			Capacity = 10,
			Allowed = "AnyMilitary",
		},

		Watchtower = {
			Capacity = 2,
			Allowed = "Ranged",
			AttackSpeedBonusPerUnit = 0.12,
		},

		Keep = {
			Capacity = 6,
			Allowed = "AnyMilitary",
		},

		Hospital = {
			Capacity = 6,
			Allowed = "HealEligible",
		},
	},

	ExitScatterRadius = 7,
}

-- =========================================================
-- FOG OF WAR / VISION
-- =========================================================

C.FogOfWar = {
	Enabled = true,

	DefaultUnitVision = 34,
	DefaultBuildingVision = 38,

	MemorySeconds = 0,

	-- How often visibility is recomputed.
	UpdateInterval = 0.20,

	-- Enemy objects outside vision are hidden.
	HideEnemyUnits = true,
	HideEnemyBuildings = true,
}

-- =========================================================
-- MINIMAP
-- =========================================================

C.Minimap = {
	Enabled = true,

	Width = 220,
	Height = 220,

	UpdateInterval = 0.15,

	ShowFriendlyUnits = true,
	ShowFriendlyBuildings = true,
	ShowVisibleEnemies = true,
	ShowKing = true,
	ShowCastle = true,

	ClickToMoveCamera = true,
}

-- =========================================================
-- PLACEMENT FEEDBACK
-- =========================================================

C.PlacementFeedback = {
	Reasons = {
		NotEnoughGold = "NOT ENOUGH GOLD",
		BuildCapacityFull = "BUILD CAPACITY FULL",
		BuilderTooFar = "BUILDER TOO FAR AWAY",
		OnWater = "CANNOT BUILD ON WATER",
		Blocked = "TOO CLOSE TO ANOTHER OBJECT",
		NeedsFarmPlot = "FARM REQUIRES AN EMPTY FARM PLOT",
		FarmPlotOccupied = "FARM PLOT ALREADY OCCUPIED",
		RequiresBuilding = "REQUIRED BUILDING NOT COMPLETE",
		OutsideMap = "OUTSIDE PLAYABLE MAP",
	},
}

-- =========================================================
-- UI / TOOLTIP DATA
-- =========================================================

C.UI = {
	ShowEconomyBreakdown = true,
	ShowUnitComposition = true,
	ShowAverageSelectedHealth = true,
	ShowIdleBuilderButton = true,
	ShowStanceButtons = true,
	ShowProductionQueue = true,
	ShowVeterancyStars = true,
	ShowWoundedStatus = true,
	ShowGarrisonCount = true,
	ShowBuildHotkeys = true,
}

-- =========================================================
-- SINGLEPLAYER AI
-- =========================================================

C.SingleplayerAI = {
	OwnerUserId = -900001,

	StartingGold = 100,

	ThinkInterval = 0.5,
	EconomyInterval = 5,
	CommandInterval = 0.75,
	BuildDecisionInterval = 2.0,
	TrainDecisionInterval = 1.0,

	AssaultDelay = 3,

	EarlyAttackSize = 2,
	MidAttackSize = 3,
	LateAttackSize = 4,
	MaxArmySize = 28,

	DefenseRadius = 70,

	KingFollowDistance = 18,
	KingRetreatHealth = 0.38,

	MinimumGoldReserve = 25,

	-- AI will eventually use the expanded roster.
	PreferredCounters = {
		Cavalry = "Halberdier",
		Ranged = "LightCavalry",
		HeavyInfantry = "Crossbowman",
		ShieldInfantry = "Crossbowman",
		Fortification = "Trebuchet",
		LargeArmy = "Catapult",
	},

	Early = {
		Farms = 3,
		BuildHuts = 1,
		Houses = 1,
		Hospitals = 0,
		Markets = 0,

		Barracks = 1,
		ArcheryRanges = 1,
		Stables = 0,
		SiegeWorkshops = 0,

		Blacksmiths = 0,
		Armories = 0,

		Watchtowers = 1,
		SentryTowers = 1,
		WallTowers = 0,
		Outposts = 1,
	},

	Mid = {
		Farms = 3,
		BuildHuts = 2,
		Houses = 2,
		Hospitals = 1,
		Markets = 1,

		Barracks = 1,
		ArcheryRanges = 1,
		Stables = 1,
		SiegeWorkshops = 0,

		Blacksmiths = 1,
		Armories = 1,

		Watchtowers = 1, -- scouting only since the Watchtower stopped shooting
		SentryTowers = 2,
		WallTowers = 2, -- a linked pair forms a wall across the enemy approach
		Outposts = 1,
	},

	Late = {
		Farms = 4,
		BuildHuts = 3,
		Houses = 4,
		Hospitals = 1,
		Markets = 1,

		Barracks = 2,
		ArcheryRanges = 2,
		Stables = 1,
		SiegeWorkshops = 1,
		TrebuchetWorkshops = 1,

		Blacksmiths = 1,
		Armories = 1,

		Watchtowers = 1,
		SentryTowers = 3,
		WallTowers = 4,
		Outposts = 1,
		Keeps = 1,
	},
}

-- =========================================================
-- MATCHES
-- =========================================================

C.Match = {
	DefaultMode = "1v1",
	VoteSeconds = 15, -- the ballot closes earlier as soon as every commander has voted
	VoteOptions = 4,
	TargetDurationMinutes = {30,45},
	-- Player research 2026-12: a player who surrenders after this long still earns the loss rewards for what they did,
	-- and the match client offers Surrender openly once their castles drop below SurrenderPromptShare of full health.
	SurrenderRewardSeconds = 300,
	SurrenderPromptShare = 0.35,
	CountdownSeconds = 5,

	Modes = {
		["1v1"] = {
			RequiredPlayers = 2,
			Teams = {
				[1] = 1,
				[2] = 2,
			},
		},

		["2v2"] = {
			RequiredPlayers = 4,
			Teams = {
				[1] = 1,
				[2] = 1,
				[3] = 2,
				[4] = 2,
			},
		},

		["3v3"] = {
			RequiredPlayers = 6,
			HousingLimit = 32, -- Six armies plus their Kings fit the existing 200-unit target.
			Teams = {
				[1] = 1,
				[2] = 1,
				[3] = 1,
				[4] = 2,
				[5] = 2,
				[6] = 2,
			},
		},

		-- Swiftplay free-for-all: six players, one per team, seated on the 3v3 battlefields.
		FFA = {
			RequiredPlayers = 6,
			FreeForAll = true,
			MapMode = "3v3",
			HousingLimit = 32,
			Teams = {
				[1] = 1,
				[2] = 2,
				[3] = 3,
				[4] = 4,
				[5] = 5,
				[6] = 6,
			},
		},
	},

	-- Pass 231: every other battle ends too. Story chapters, sieges and the sandbox keep their own goals (MatchModes.clock).
	Standard = { SuddenDeathMinutes = 30, TimeLimitMinutes = 40, SuddenDeathCastleDamage = 2 },

	-- Swiftplay (Swift1v1, Swift2v2, SwiftFFA): shorter matches on the normal battlefields.
	Swiftplay = {
		-- Player research 2026-12: Roblox sessions are short, so a Swiftplay match always ends. From minute 12 castles take
		-- double damage; at minute 15 the team whose castles keep the most health wins (RTSMatchService:tick).
		SuddenDeathMinutes = 12,
		TimeLimitMinutes = 15,
		SuddenDeathCastleDamage = 2,
		TrainTimeMultiplier = 0.5, -- troops train twice as fast
		IncomeMultiplier = 2, -- twice the gold from every income source
		StartingGoldMultiplier = 2,
		-- Starting army beside the King. Their housing is added on top of the normal cap.
		StartingUnits = {
			{ Type = "Builder", Count = 2 },
			{ Type = "Swordsman", Count = 3 },
			{ Type = "Spearman", Count = 2 },
			{ Type = "Bowman", Count = 2 },
		},
	},
}

-- =========================================================
-- PATHFINDING
-- =========================================================

C.Pathfinding = {
	AgentRadius = 2.2,
	AgentHeight = 5,
	AgentCanJump = false,

	WaypointSpacing = 6,
	WaypointAdvanceDistance = 2.8,

	StuckTimeout = 2.25,

	WaterPadding = 0.75,
	WaterCheckSpacing = 1.5,

	FormationSpacing = 4.5,

	Costs = {
		Water = math.huge,
		Road = 0.55,
		Bridge = 0.35,
	},
}

-- =========================================================
-- MAP BUILDER
-- =========================================================

C.MapBuilder = {
	Grid = 4,

	MapSizes = {
		Small = 320,
		Medium = 420,
		Large = 560,
	},

	BrushSizes = {
		Small = 24,
		Medium = 48,
		Large = 80,
	},

	MinimumFarmPlotsPerPlayer = 4,
}

-- Difficulty changes decisions and preparation time; unit stats and income stay identical.
C.SingleplayerAI.Difficulties = {
 -- pass 192: waves grow by WaveGrowth troops; RetreatAt = share of a wave's strength left before it regroups;
 -- RaidAfter = seconds before fast troops start raiding enemy farms (nil: never).
 -- pass 193: CentreRush = King escorts the first Builder to claim the central farm; TechBeforeAttack = researches
 -- finished before the first wave (TechWaitCap = seconds after which it attacks anyway); StrengthMargin = how much
 -- stronger than the enemy army it has seen the bot must be before it launches.
 Easy = { ThinkInterval = 1.2, AssaultDelay = 360, AttackSize = 6, WaveGrowth = 1, RetreatAt = 0.25, CentreRush = true, TechBeforeAttack = 0, StrengthMargin = 1.0, StartingUnits = {} },
 Normal = { ThinkInterval = 0.6, AssaultDelay = 240, AttackSize = 10, WaveGrowth = 2, RetreatAt = 0.4, RaidAfter = 300, CentreRush = true, TechBeforeAttack = 2, TechWaitCap = 600, StrengthMargin = 1.25, StartingUnits = {} },
 Hard = { ThinkInterval = 0.35, AssaultDelay = 180, AttackSize = 12, WaveGrowth = 3, RetreatAt = 0.45, RaidAfter = 180, CentreRush = true, TechBeforeAttack = 3, TechWaitCap = 540, StrengthMargin = 1.4, StartingUnits = {} },
}
-- pass 209: CentreGuard = troops a bot keeps on the middle farms all game (defend, retake, claim).
-- Boss = the story boss (every fifth chapter): thinks fastest, keeps a big middle guard, fights for every plot,
-- starts with a free army and earns IncomeBonus times the normal farm income (story-only; allies stay Hard).
C.SingleplayerAI.Difficulties.Easy.CentreGuard=0
C.SingleplayerAI.Difficulties.Normal.CentreGuard=3
C.SingleplayerAI.Difficulties.Hard.CentreGuard=4
C.SingleplayerAI.Difficulties.Boss={ThinkInterval=.25,AssaultDelay=150,AttackSize=12,WaveGrowth=4,RetreatAt=.5,RaidAfter=120,CentreRush=true,
 TechBeforeAttack=2,TechWaitCap=420,StrengthMargin=1.1,CentreGuard=6,IncomeBonus=1.6,FreeStart=true,
 StartingUnits={"Swordsman","Swordsman","Spearman","Bowman","Bowman"}}
C.SingleplayerAI.PlanTimes={EarlyUntil=240,MidUntil=720}
C.SingleplayerAI.Mid.Farms=4
C.SingleplayerAI.Late.Farms=6
C.SingleplayerAI.Late.Markets=2
C.SingleplayerAI.StartingGold = C.Economy.StartingGold
C.SingleplayerAI.EconomyInterval = C.Economy.IncomeInterval
C.Launch = { Title = "IRONVALE", Subtitle = "Medieval RTS", Version = "1.2", UnitTarget = 200, MaxParty = 3 }

-- Matchup guidance is shared with recruitment tooltips and the balance export.
C.UnitRoles = {
	Builder = {Role="Construction", StrongAgainst="Expanding your economy", WeakAgainst="Raids; protect with soldiers"},
	Repairman = {Role="Building recovery", StrongAgainst="Repairing damaged defenses", WeakAgainst="Raids and sustained siege interrupt recovery"},
	Surgeon = {Role="Army recovery", StrongAgainst="Healing survivors outside combat", WeakAgainst="Fast raids, focus fire and continued damage"},
	Scout = {Role="Reconnaissance", StrongAgainst="Finding routes and unguarded expansions", WeakAgainst="Spears, arrows and almost any fighting unit"},
	Swordsman = {Role="Frontline infantry", StrongAgainst="Spearmen, Halberdiers and exposed workers", WeakAgainst="Crossbows, ranged focus fire and supported heavy cavalry"},
	Spearman = {Role="Anti-cavalry", StrongAgainst="Light Cavalry, Knights and cavalry caught in melee", WeakAgainst="Swordsmen, Bowmen and Longbowmen"},
	Shieldman = {Role="Arrow-resistant frontline", StrongAgainst="Bowmen, Longbowmen and screening allies", WeakAgainst="Crossbows, siege splash and melee damage"},
	Halberdier = {Role="Advanced anti-cavalry", StrongAgainst="Knights and cavalry in chokepoints", WeakAgainst="Swordsmen, ranged focus fire and siege splash"},
	Bowman = {Role="Early ranged support", StrongAgainst="Polearms, workers and exposed mounted archers", WeakAgainst="Cavalry closing the distance, shields and siege splash"},
	Crossbowman = {Role="Armor-piercing support", StrongAgainst="Shieldmen, Swordsmen, Halberdiers and armored cavalry", WeakAgainst="Fast melee raids, longbows and siege splash"},
	Longbowman = {Role="Long-range support", StrongAgainst="Polearms and shorter-range archers", WeakAgainst="Flanking cavalry, siege splash and close combat"},
	LightCavalry = {Role="Raiding", StrongAgainst="Workers, support troops and exposed siege", WeakAgainst="Spears, Halberdiers and protected ranged lines"},
	Knight = {Role="Heavy shock cavalry", StrongAgainst="Archers and isolated infantry", WeakAgainst="Spears, Halberdiers and protected Crossbows"},
	MountedArcher = {Role="Mobile harassment", StrongAgainst="Exposed slow troops and undefended workers", WeakAgainst="Foot archers, ranged defenses and polearms when cornered"},
	BatteringRam = {Role="Protected building assault", StrongAgainst="Castles, walls and towers", WeakAgainst="Melee infantry and cavalry raids"},
	Catapult = {Role="Anti-formation siege", StrongAgainst="Clustered troops and dense defenses", WeakAgainst="Flanking cavalry, spread formations and close melee"},
	Trebuchet = {Role="Long-range siege", StrongAgainst="Fortifications beyond defensive range", WeakAgainst="Raids, close combat and its deployment delay"},
	King = {Role="Command support", StrongAgainst="Improving nearby armies and builders", WeakAgainst="Focus fire, encirclement and siege splash; guard the King"},
}
for id,info in pairs(C.UnitRoles) do
 local def=C.Units[id]
 def.Role=info.Role
 def.CounterHint="Strong: "..info.StrongAgainst.."\nCountered by: "..info.WeakAgainst
end

C.Units.LightCavalry.BonusDamage.Siege=16
C.Units.Longbowman.GoldCost=120
C.Units.Longbowman.MaxHealth=130
C.Units.Longbowman.AttackDamage=26
C.Units.Longbowman.AttackCooldown=1.5
C.Units.Longbowman.Tooltip="Long-range archer. Best behind infantry or on defenses. Requires an Armory."
C.UnitRoles.Bowman.StrongAgainst="Polearms and exposed mounted archers; protect with infantry"
C.UnitRoles.Crossbowman.StrongAgainst="Armored troops; protect with infantry"
C.UnitRoles.Longbowman.StrongAgainst="Long-range fire from protected positions"
for id,role in pairs(C.UnitRoles)do
 C.Units[id].CounterHint="Strong: "..role.StrongAgainst.."\nCountered by: "..role.WeakAgainst
end
C.Selection = { MaxUnitsPerOrder = 128 }
-- StartZoomDistance 72 (was 96): player research 2026-12, units must read at the default battle zoom on a phone.
C.Camera = {MinZoomDistance=10, MaxZoomDistance=560, StartZoomDistance=72}
-- WASD always moves the avatar; these construction shortcuts avoid movement keys.
C.BuildHotkeys.ArcheryRange = "Q"
C.BuildHotkeys.Stable = "N"
C.BuildHotkeys.Watchtower = nil
C.BuildHotkeys.Gatehouse = nil
-- Keep the shared income definitions tied to the economy settings.
C.Economy.IntervalsPerMinute=60/C.Economy.IncomeInterval
C.Buildings.Farm.GoldIncome=C.Economy.FarmIncome
C.Buildings.Market.GoldIncome=C.Economy.MarketIncome
C.Castle.GoldIncome=C.Economy.CastleIncome
C.TerrainControls={
 CliffSnapDistance=6,CliffSnapGap=.15,
 FormationSpacing=C.Pathfinding.FormationSpacing or 4.5,
 FormationSeparation=3.6,MaxSurfaceProbes=384,SurfaceProbesPerUnit=8,
 ProbeRise=7,MaxHeightDifference=5,MaxSlopeDegrees=50,
}

-- Army and fortification pass 36.
C.UnitLimits={NormalPerType=25,SiegeTotal=5,Overrides={Repairman=4,Hornbearer=1,King=1}}
C.Army={SquadCapacity=24,HornRadius=24,HornDuration=6,HornCooldown=22,HornDamage=1.08,WarhornRadius=44,WarhornDamageTaken=.82,BolaSeconds=3,BolaImmunitySeconds=3,WallRepairSeconds=30,SquadRangedTaken=.9,SquadGatherRadius=40}
C.ConstructionExclusion={Units=16,Buildings=28}
C.Loading={AssetTimeout=30,ClientTimeout=45,CountdownSeconds=3}
C.Units.Commander=table.clone(C.Units.Swordsman)
for k,v in {DisplayName="Commander",GoldCost=140,TrainTime=22,Housing=1,MaxHealth=240,AttackDamage=15,Role="Army management",Tooltip="Leads up to 24 assigned troops. Select with troops to Assign; select alone to select or regroup the army."}do C.Units.Commander[k]=v end
C.Units.Commander.BonusDamage={}
C.Units.Hornbearer={DisplayName="Hornbearer",GoldCost=130,TrainTime=22,Housing=1,MaxHealth=115,WalkSpeed=13,AttackDamage=0,AttackRange=0,AttackCooldown=999,AggroRange=0,VisionRadius=32,CanAttackBuildings=false,CanAttackUnits=false,CanCrossWater=false,CombatClass="Support",Role="Battle signals",Tooltip="Unique. Sound a field horn: +8% troop damage for 6s, 22s cooldown. Operate a Warhorn to protect nearby defenses instead."}
C.Units.Bola=table.clone(C.Units.Crossbowman)
for k,v in {DisplayName="Bola Thrower",GoldCost=100,TrainTime=16,Housing=1,MaxHealth=110,AttackDamage=6,AttackRange=19,AttackCooldown=4.5,ProjectileSpeed=65,AggroRange=25,WalkSpeed=14,VisionRadius=34,CanAttackBuildings=false,Role="Cavalry control",Tooltip="A hit roots a ground unit for 3 seconds. Afterwards it resists bolas for 3 seconds. Fragile, short ranged; protect from arrows."}do C.Units.Bola[k]=v end
C.Units.Bola.BonusDamage={};C.Units.Bola.ShieldPenetration=nil
C.Units.Ballista=table.clone(C.Units.Catapult)
for k,v in {DisplayName="Ballista",GoldCost=260,TrainTime=38,Housing=3,MaxHealth=320,WalkSpeed=7.5,AttackDamage=68,AttackRange=40,MinAttackRange=6,AttackCooldown=3.8,ProjectileSpeed=135,AggroRange=44,VisionRadius=44,Role="Direct-fire siege",Tooltip="Powerful single-target bolts against armored ground troops and siege. No splash or anti-air. Slow and vulnerable to flanking."}do C.Units.Ballista[k]=v end
C.Units.Ballista.SplashRadius=nil;C.Units.Ballista.SplashDamageMultiplier=nil
C.Units.Ballista.BonusDamage={Armored=24,Siege=24,Building=8};C.Units.Ballista.BuildingDamageMultiplier=.55;C.Units.Ballista.ShieldPenetration=.6
table.insert(C.Buildings.Barracks.Trains,"Commander");table.insert(C.Buildings.Barracks.Trains,"Hornbearer")
table.insert(C.Buildings.ArcheryRange.Trains,"Bola");table.insert(C.Buildings.SiegeWorkshop.Trains,"Ballista")
C.Buildings.SiegeWorkshop.Description="Produces Rams, Catapults and direct-fire Ballistas. Siege limit: five total."
C.Buildings.Warhorn={DisplayName="Warhorn",GoldCost=180,BuildTime=30,BuildWeight=1.5,MaxHealth=750,Size=Vector3.new(11,10,11),Factory="Warhorn",VisionRadius=36,Description="Put your Hornbearer on it and your defenses within 44 studs take 18% less damage. Does nothing when empty. Only one allowed."}
table.insert(C.BuildMenuOrder,"Warhorn")
C.Garrison.Buildings.Warhorn={Capacity=1,Allowed="Hornbearer"}
C.Buildings.Keep.Trains={"Builder","Repairman","Swordsman","Spearman","Commander"}
C.Buildings.Keep.Radius=36;C.Buildings.Keep.ProductionSpeedMultiplier=1.15
C.Buildings.Keep.AffectsBuildingTypes={Barracks=true,ArcheryRange=true,Stable=true,SiegeWorkshop=true}
C.Buildings.Keep.Description="Forward muster point: trains basic reinforcements and speeds nearby military production by 15%. Research Fortified Muster for 25% support and a reinforced upper keep. Does not replace your Castle."
C.Upgrades.KeepMuster2={DisplayName="Fortified Muster",GoldCost=220,ResearchTime=60,Building="Keep",Effects={},Description="Your Keeps gain 500 maximum health, a reinforced upper keep, and improve nearby military production from +15% to +25%."}
table.insert(C.UpgradeOrder,"KeepMuster2")
C.Units.Repairman.Tooltip="Repairs friendly buildings for free. Four Repairmen maximum. Linked walls take 30 seconds of active work."
for id in {Commander=true,Hornbearer=true,Bola=true,Ballista=true}do
 local d=C.Units[id];C.UnitRoles[id]={Role=d.Role,StrongAgainst=d.Tooltip,WeakAgainst=id=="Ballista"and"Flanking cavalry and close melee"or id=="Bola"and"Ranged focus fire and spread attacks"or"Focused attacks; protect with troops"}
 d.CounterHint=C.UnitRoles[id].StrongAgainst.."\nWeakness: "..C.UnitRoles[id].WeakAgainst
end

require(script.Parent.RTSDevelopmentDefinitions).apply(C)
require(script.Parent.RTSGameplayDefinitions).apply(C)
require(script.Parent.RTSBeastDefinitions).apply(C)
require(script.Parent.RTSFieldDefinitions).apply(C)
require(script.Parent.RTSExpansionDefinitions).apply(C)
require(script.Parent.RTSCovenantDefinitions).apply(C)
-- 10.2.77: deliberate construction pacing and credible Castle defense.
local construction77={Farm=10,House=8,BuildHut=9,Hospital=16,Blacksmith=20,Market=20,Barracks=14,ArcheryRange=14,Stable=20,SiegeWorkshop=28,TrebuchetWorkshop=40,Armory=26,TrainingYard=13,StableYard=15,Chapel=18,Well=11,Outpost=24,Watchtower=16,Gatehouse=14,WallTower=9,Keep=38,Wall=4,Warhorn=19,WizardTower=15,SpellFactory=24,Dock=16,Aviary=22,SkywardTower=13,Bank=22,SnareTrap=5,CaltropTrap=6,OceanDock=27}
for kind,seconds in construction77 do C.Buildings[kind].BuildTime=seconds end
C.Castle.Damage=32
C.Castle.AttackCooldown=1.25
C.Castle.CanTargetAir=true
C.Castle.Description="Your team's main base. Destroy every enemy Castle to win. Shoots arrows at troops, boats and flyers, and troops inside make it fire faster. Siege with an escort is the best way to break it."
C.Version="10.2.77"


require(script.Parent.RTSNavyResearch76).apply(C)
require(script.Parent.RTSResearchDefinitions78).apply(C)
C.Version="10.2.78"
require(script.Parent.RTSReferenceDefinitions105).apply(C)

-- A light, independent lookout. Defined after reference scaling and before research.
C.Buildings.SentryTower = {
 DisplayName = "Sentry Tower", Factory = "SentryTower",
 GoldCost = 40, BuildTime = 12, BuildWeight = 1,
 MaxHealth = 40, MaxLevel = 1,
 Size = Vector3.new(6.1, 12, 6.1), PlacementPivotHeight = .5,
 VisionRadius = 55, Ranged = true, AttackRange = 40,
 Damage = 4, AttackCooldown = 2, ProjectileSpeed = 105,
 CanTargetGround = true, CanTargetSea = true, CanTargetAir = false,
 Description = "Cheap wooden lookout with wide vision. Shoots arrows at troops and boats. Breaks easily and doesn't connect to walls.",
}
C.Features.SentryTower = true
C.BuildingPrices.SentryTower = C.Buildings.SentryTower.GoldCost
table.insert(C.BuildMenuOrder, (table.find(C.BuildMenuOrder, "Watchtower") or #C.BuildMenuOrder) + 1, "SentryTower")

require(script.Parent.RTSModelDefinitions99).apply(C)
C.Version="10.2.106"
-- Counter descriptions must reflect direct-damage resistance.
C.Units.Crossbowman.Tooltip="Armor-piercing support against heavy cavalry and other armored targets. Shieldmen still resist direct bolts; use splash against shield walls."
C.Units.Crossbowman.CounterHint="Strong: Armored cavalry and exposed heavy targets; protect with infantry\nWeakness: Flanks, longbows and splash; Shieldmen resist direct bolts"
require(script.Parent.RTSNavalFeatures107).apply(C)
-- Wall controls 108: gates are retired from construction; saved scenes remain compatible.
C.Walls=C.Walls or{};C.Walls.ManualPlayerLinks=false
C.Features.Gatehouse=false;C.Buildings.Gatehouse.Hidden=true;C.BuildHotkeys.Gatehouse=nil
for i=#C.BuildMenuOrder,1,-1 do if C.BuildMenuOrder[i]=="Gatehouse"then table.remove(C.BuildMenuOrder,i)end end
C.Buildings.WallTower.Description="Links walls to up to two nearby Towers within 38 studs. Select a wall or Tower to disconnect it. Your troops walk through walls, enemies have to break them."
C.Buildings.Wall.Description="Fortification that blocks enemies. Friendly troops can pass through."
C.WallControlsRevision="108"
-- Battle usability111: shared values, applied after all catalog extensions.
C.Pathfinding.FormationSpacing=3
C.Pathfinding.AgentRadius=1.5
C.TerrainControls.FormationSpacing=3
C.TerrainControls.FormationSeparation=2.6
C.TerrainControls.FormationBodyRadii=C.TerrainControls.FormationBodyRadii or{Foot=1.8,Mounted=2.4,Siege=3.4}
C.TerrainControls.FormationBodyRadii.Foot=1.3
C.TerrainControls.FormationBodyRadii.Mounted=2
-- Siege radii and authored siege footprints deliberately retain their physical clearance.
C.Research.Instant=true
for _,r in C.Upgrades do
 r.ResearchTime=0
 if r.Building=="Barracks"then r.Building="Blacksmith"end
 if r.Buildings and table.find(r.Buildings,"Barracks")then
  for i=#r.Buildings,1,-1 do if r.Buildings[i]=="Barracks"then table.remove(r.Buildings,i)end end
  if r.Building~="Blacksmith"and not table.find(r.Buildings,"Blacksmith")then table.insert(r.Buildings,"Blacksmith")end
 end
end
for id,r in C.SpecialistResearch do local u=C.Upgrades[id];r.Time=0;if u then r.Building=u.Building end end
for _,rows in C.BuildingLevels do for _,row in rows do row.Time=0 end end
C.Buildings.Barracks.Description="Trains infantry and raiders. Buy their upgrades at the Blacksmith."
C.Buildings.Blacksmith.Description="Military and economic research tree, including infantry doctrines and Thief techniques. Purchases apply instantly; costs, prerequisites and exclusive doctrines still matter."
C.Version="10.2.111"
-- Close ranks123: personal spacing only; physical navigation/attack bounds remain unchanged.
C.TerrainControls.SpreadFormationSpacing=C.Pathfinding.FormationSpacing*(C.Formations.Spread.SpacingMultiplier or 1.65)
C.Pathfinding.FormationSpacing=1.8
C.TerrainControls.FormationSpacing=1.8
C.TerrainControls.FormationSeparation=1.7
C.TerrainControls.FormationBodyRadii.Foot=.85
C.TerrainControls.FormationBodyRadii.Mounted=1.45
C.Formations.Spread.SpacingMultiplier=C.TerrainControls.SpreadFormationSpacing/C.Pathfinding.FormationSpacing
C.Version="10.2.132"
-- Tactical capabilities share the existing Constants and precede owner balance overrides.
require(script.Parent.RTSTacticalResearchDefinitions142).apply(C)
require(script.Parent.RTSFocusDefinitions145).apply(C)

require(script.Parent.RTSTransportDefinitions).apply(C)

-- Roster balance 169. Keep the Workshop block last so owner overrides still apply.
C.Units.Knight.GoldCost=35
C.Units.LightCavalry.GoldCost=45
C.Units.LightCavalry.MaxHealth=22
C.Units.LightCavalry.BonusDamage.Siege=2.5
C.Units.LightCavalry.BonusDamage.Worker=1.5
C.Units.MountedArcher.GoldCost=55
C.Units.MountedArcher.MaxHealth=19
C.Units.MountedArcher.AttackDamage=1.8

C.Units.Shieldman.GoldCost=20
C.Units.Shieldman.MaxHealth=38
C.Units.Shieldman.DirectDamageTakenMultiplier=.32
C.Units.Shieldman.Tooltip="Passive shield carrier. Screens allies from direct fire. Vulnerable to Wizard and siege splash. Cannot attack."
C.UnitRoles.Shieldman.StrongAgainst="Ordinary direct damage while screening allies"
C.UnitRoles.Shieldman.WeakAgainst="Wizard and siege splash; flanking its protected allies"
C.UnitRoles.Crossbowman.StrongAgainst="Armored cavalry and other exposed heavy targets"
C.UnitRoles.Ballista.StrongAgainst="Exposed armored troops and enemy siege"
C.UnitRoles.Ballista.WeakAgainst="Shieldmen, fast flanks and close melee"

C.Units.Halberdier.GoldCost=45
C.Units.Halberdier.MaxHealth=26
C.Units.Halberdier.AttackDamage=2.5
C.Units.Halberdier.AttackCooldown=1.25
C.Units.Halberdier.BonusDamage.Cavalry=5
C.Units.Halberdier.BonusDamage.RangedCavalry=4
C.Units.Halberdier.Tooltip="Advanced polearm infantry. Devastating against cavalry. Screen it from ranged fire and massed swordsmen. Requires an Armory."
for _,id in {"Shieldman","Crossbowman","Ballista","Halberdier"}do
 local role=C.UnitRoles[id]
 C.Units[id].CounterHint="Strong: "..role.StrongAgainst.."\nWeakness: "..role.WeakAgainst
end
C.SingleplayerAI.PreferredCounters.Ranged="Knight"
C.SingleplayerAI.PreferredCounters.ShieldInfantry="Wizard"
C.UnitPrices.Knight=C.Units.Knight.GoldCost
C.UnitPrices.Shieldman=C.Units.Shieldman.GoldCost
C.Units.Battleship.AttackRange=42
C.Units.Battleship.Tooltip="Heavy bombardment ship that just outranges shore towers. Slow, expensive and weak to flanking. Unlocked by Battleship Design at Naval Research."



-- Ironbolt is a short-range, single-target counter to ground siege.
C.Buildings.IronboltTower={
 DisplayName="Ironbolt Tower",Factory="IronboltTower",GoldCost=165,BuildTime=26,BuildWeight=1.5,
 MaxHealth=110,MaxLevel=1,Size=Vector3.new(9.2,7.4,9.2),PlacementPivotHeight=.5,VisionRadius=36,
 Ranged=true,AttackRange=32,AttackCooldown=6,ProjectileSpeed=92,Damage=4,SiegeDamage=48,PiercesSiegeArmor=true,
 CanTargetGround=true,CanTargetAir=false,CanTargetSea=false,
 Description="Fires heavy bolts and goes after siege engines first. Slow to reload with short range, so infantry and long-range siege can take it down.",
}
C.Features.IronboltTower=true
C.BuildingLimits.IronboltTower=2
C.BuildingPrices.IronboltTower=165
table.insert(C.BuildMenuOrder,(table.find(C.BuildMenuOrder,"Watchtower") or #C.BuildMenuOrder)+1,"IronboltTower")

-- The Watchtower is a scouting structure with shelter for ranged troops.
do
 local watchtower=C.Buildings.Watchtower
 watchtower.VisionRadius=62
 watchtower.Description="Scouting tower with extended vision. Shelters up to two ranged troops."
 watchtower.AttackRange=nil
 watchtower.Damage=nil
 watchtower.AttackCooldown=nil
 watchtower.ProjectileSpeed=nil
 watchtower.Ranged=nil
 watchtower.CanTargetGround=false
 watchtower.CanTargetSea=false
 watchtower.CanTargetAir=false
 watchtower.AttackSpeedBonusPerGarrison=nil

 local garrison=C.Garrison.Buildings.Watchtower
 garrison.AttackSpeedBonusPerUnit=nil
 garrison.Benefit="Shelters up to two ranged troops."

 for _,level in C.BuildingLevels.Watchtower do
  level.Damage=nil
  level.Summary=string.format("+%g HP; developed architecture",level.HP or 0)
 end
end

require(script.Parent.RTSUnitTexts201).apply(C) -- final unit texts (before owner overrides)





-- BEGIN IRONVALE BALANCE WORKSHOP 77
-- BALANCE_DATA77 {"Units/FishingBoat/MaxHealth":{"Value":9,"Path":["Units","FishingBoat","MaxHealth"]},"Units/Wyvern/GoldCost":{"Value":100,"Path":["Units","Wyvern","GoldCost"]},"Units/ArrowGalley/MaxHealth":{"Value":16,"Path":["Units","ArrowGalley","MaxHealth"]},"Units/PatrolShip/GoldCost":{"Value":105,"Path":["Units","PatrolShip","GoldCost"]},"Units/Cruiser/BuildingDamageMultiplier":{"Value":1,"Path":["Units","Cruiser","BuildingDamageMultiplier"]},"Units/Destroyer/GoldCost":{"Value":180,"Path":["Units","Destroyer","GoldCost"]},"Units/Battleship/MaxHealth":{"Value":170,"Path":["Units","Battleship","MaxHealth"]},"Units/Destroyer/BuildingDamageMultiplier":{"Value":1,"Path":["Units","Destroyer","BuildingDamageMultiplier"]},"Units/Destroyer/MaxHealth":{"Value":70,"Path":["Units","Destroyer","MaxHealth"]},"Units/Wizard/AttackDamage":{"Value":5.5,"Path":["Units","Wizard","AttackDamage"]},"Units/PatrolShip/AttackDamage":{"Value":3.2,"Path":["Units","PatrolShip","AttackDamage"]},"Units/AdmiralShip/BuildingDamageMultiplier":{"Value":1,"Path":["Units","AdmiralShip","BuildingDamageMultiplier"]},"Units/Crossbowman/CanTargetAir":{"Value":true,"Path":["Units","Crossbowman","CanTargetAir"]},"Units/FishingBoat/GoldCost":{"Value":18,"Path":["Units","FishingBoat","GoldCost"]},"Units/ArrowGalley/BuildingDamageMultiplier":{"Value":1,"Path":["Units","ArrowGalley","BuildingDamageMultiplier"]},"Units/FishingBoat/BuildingDamageMultiplier":{"Value":1,"Path":["Units","FishingBoat","BuildingDamageMultiplier"]},"Units/RiverScout/GoldCost":{"Value":24,"Path":["Units","RiverScout","GoldCost"]},"Units/Ferry/GoldCost":{"Value":40,"Path":["Units","Ferry","GoldCost"]},"Units/FireBarge/GoldCost":{"Value":70,"Path":["Units","FireBarge","GoldCost"]},"Units/AdmiralShip/AttackDamage":{"Value":22,"Path":["Units","AdmiralShip","AttackDamage"]},"Units/Battleship/GoldCost":{"Value":430,"Path":["Units","Battleship","GoldCost"]},"Units/RiverScout/MaxHealth":{"Value":8,"Path":["Units","RiverScout","MaxHealth"]},"Units/Battleship/BuildingDamageMultiplier":{"Value":1,"Path":["Units","Battleship","BuildingDamageMultiplier"]},"Units/ArrowGalley/GoldCost":{"Value":44,"Path":["Units","ArrowGalley","GoldCost"]},"Units/AdmiralShip/MaxHealth":{"Value":145,"Path":["Units","AdmiralShip","MaxHealth"]},"Units/RiverScout/BuildingDamageMultiplier":{"Value":1,"Path":["Units","RiverScout","BuildingDamageMultiplier"]},"Units/Battleship/AttackDamage":{"Value":17,"Path":["Units","Battleship","AttackDamage"]},"Units/FireBarge/MaxHealth":{"Value":21,"Path":["Units","FireBarge","MaxHealth"]},"Units/Wyvern/AttackDamage":{"Value":5,"Path":["Units","Wyvern","AttackDamage"]},"Units/Cruiser/MaxHealth":{"Value":105,"Path":["Units","Cruiser","MaxHealth"]},"Units/Ferry/MaxHealth":{"Value":20,"Path":["Units","Ferry","MaxHealth"]},"Units/Wyvern/AttackCooldown":{"Value":3,"Path":["Units","Wyvern","AttackCooldown"]},"Units/Destroyer/AttackDamage":{"Value":7.5,"Path":["Units","Destroyer","AttackDamage"]},"Units/Cruiser/GoldCost":{"Value":280,"Path":["Units","Cruiser","GoldCost"]},"Units/PatrolShip/BuildingDamageMultiplier":{"Value":1,"Path":["Units","PatrolShip","BuildingDamageMultiplier"]},"Units/Wyvern/CanTargetAir":{"Value":true,"Path":["Units","Wyvern","CanTargetAir"]},"Units/Ballista/CanTargetAir":{"Value":true,"Path":["Units","Ballista","CanTargetAir"]},"Units/Ferry/BuildingDamageMultiplier":{"Value":1,"Path":["Units","Ferry","BuildingDamageMultiplier"]},"Units/AdmiralShip/GoldCost":{"Value":540,"Path":["Units","AdmiralShip","GoldCost"]},"Buildings/WallTower/CanTargetAir":{"Value":true,"Path":["Buildings","WallTower","CanTargetAir"]},"Units/FireBarge/BuildingDamageMultiplier":{"Value":1,"Path":["Units","FireBarge","BuildingDamageMultiplier"]},"Units/Cruiser/AttackDamage":{"Value":11,"Path":["Units","Cruiser","AttackDamage"]},"Units/AdmiralShip/AttackCooldown":{"Value":4.4,"Path":["Units","AdmiralShip","AttackCooldown"]}}
C["Buildings"]["WallTower"]["CanTargetAir"] = true
C["Units"]["AdmiralShip"]["AttackCooldown"] = 4.4
C["Units"]["AdmiralShip"]["AttackDamage"] = 22
C["Units"]["AdmiralShip"]["BuildingDamageMultiplier"] = 1
C["Units"]["AdmiralShip"]["GoldCost"] = 540
C["Units"]["AdmiralShip"]["MaxHealth"] = 145
C["Units"]["ArrowGalley"]["BuildingDamageMultiplier"] = 1
C["Units"]["ArrowGalley"]["GoldCost"] = 44
C["Units"]["ArrowGalley"]["MaxHealth"] = 16
C["Units"]["Ballista"]["CanTargetAir"] = true
C["Units"]["Battleship"]["AttackDamage"] = 17
C["Units"]["Battleship"]["BuildingDamageMultiplier"] = 1
C["Units"]["Battleship"]["GoldCost"] = 430
C["Units"]["Battleship"]["MaxHealth"] = 170
C["Units"]["Crossbowman"]["CanTargetAir"] = true
C["Units"]["Cruiser"]["AttackDamage"] = 11
C["Units"]["Cruiser"]["BuildingDamageMultiplier"] = 1
C["Units"]["Cruiser"]["GoldCost"] = 280
C["Units"]["Cruiser"]["MaxHealth"] = 105
C["Units"]["Destroyer"]["AttackDamage"] = 7.5
C["Units"]["Destroyer"]["BuildingDamageMultiplier"] = 1
C["Units"]["Destroyer"]["GoldCost"] = 180
C["Units"]["Destroyer"]["MaxHealth"] = 70
C["Units"]["Ferry"]["BuildingDamageMultiplier"] = 1
C["Units"]["Ferry"]["GoldCost"] = 40
C["Units"]["Ferry"]["MaxHealth"] = 20
C["Units"]["FireBarge"]["BuildingDamageMultiplier"] = 1
C["Units"]["FireBarge"]["GoldCost"] = 70
C["Units"]["FireBarge"]["MaxHealth"] = 21
C["Units"]["FishingBoat"]["BuildingDamageMultiplier"] = 1
C["Units"]["FishingBoat"]["GoldCost"] = 18
C["Units"]["FishingBoat"]["MaxHealth"] = 9
C["Units"]["PatrolShip"]["AttackDamage"] = 3.2
C["Units"]["PatrolShip"]["BuildingDamageMultiplier"] = 1
C["Units"]["PatrolShip"]["GoldCost"] = 105
C["Units"]["RiverScout"]["BuildingDamageMultiplier"] = 1
C["Units"]["RiverScout"]["GoldCost"] = 24
C["Units"]["RiverScout"]["MaxHealth"] = 8
C["Units"]["Wizard"]["AttackDamage"] = 5.5
C["Units"]["Wyvern"]["AttackCooldown"] = 3
C["Units"]["Wyvern"]["AttackDamage"] = 5
C["Units"]["Wyvern"]["CanTargetAir"] = true
C["Units"]["Wyvern"]["GoldCost"] = 100
C.Economy.FarmIncome=C.Buildings.Farm.GoldIncome
C.Economy.CastleIncome=C.Castle.GoldIncome
C.Economy.KeepIncome=C.Buildings.Keep.GoldIncome
C.SingleplayerAI.StartingGold=C.Economy.StartingGold
for id in C.UnitPrices do if C.Units[id]then C.UnitPrices[id]=C.Units[id].GoldCost end end
for id in C.BuildingPrices do if C.Buildings[id]then C.BuildingPrices[id]=C.Buildings[id].GoldCost end end
for id,r in C.Garrison.Buildings do local d=id=="Castle"and C.Castle or C.Buildings[id];if d and d.GarrisonCapacity then r.Capacity=d.GarrisonCapacity end end
for id,r in C.SpecialistResearch do local u=C.Upgrades[id];if u then r.Cost=u.GoldCost;r.Time=u.ResearchTime end end
C.Pathfinding.FormationSpacing=C.TerrainControls.FormationSpacing
C.Formations.Spread.SpacingMultiplier=C.TerrainControls.SpreadFormationSpacing/C.Pathfinding.FormationSpacing
C.Outpost.Limit=C.BuildingLimits.Outpost
C.Army.WallRepairSeconds=C.Repair.WallSeconds

-- END IRONVALE BALANCE WORKSHOP 77
require(script.Parent.RTSShipyardDefinitions).apply(C)
require(script.Parent.RTSMarineDefinitions).apply(C)
require(script.Parent.RTSHarborDefinitions).apply(C)
require(script.Parent.RTSWarWagonDefinitions).apply(C)
require(script.Parent.RTSBalance196).apply(C) -- pass 196: faster training, more housing, lighter buildings
require(script.Parent.RTSBalance214).apply(C) -- pass 214: unit prices and counters (docs/balance)
-- Owner, 2026-12-15: the Admiral Ship and the Fishing Harbor are out of the game. Their definitions stay (balance data,
-- ship art and older code still name them); nothing trains or builds them, and the server's limit of 0 refuses a request.
local function noAdmiral(b)local i=b.Trains and table.find(b.Trains,"AdmiralShip");if i then table.remove(b.Trains,i)end end
noAdmiral(C.Castle);for _,b in C.Buildings do noAdmiral(b)end
do local i=table.find(C.BuildMenuOrder,"FishingHarbor");if i then table.remove(C.BuildMenuOrder,i)end end
C.Features.FishingHarbor=false;C.BuildingLimits.FishingHarbor=0;C.UnitLimits.Overrides.AdmiralShip=0
C.Units.WorkBoat.Tooltip=C.Units.WorkBoat.Tooltip:gsub("Fishing Harbor, ","")
require(script.Parent.RTSBalance225).apply(C) -- pass 225: Spread line counters splash; spell rework
require(script.Parent.RTSForge36).apply(C) -- pass 236: six simple gear tracks at the Blacksmith
return C
