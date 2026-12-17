--!strict

local Types = require(script.Parent.Types)

local CatConfig = {}

CatConfig.MAX_CAT_LEVEL = 50
CatConfig.SHINY_CHANCE = 0.02
CatConfig.SHINY_POWER_MULTIPLIER = 2.5

-- Cat Fusion Machine tuning
CatConfig.FUSION_REQUIRED_COUNT = 5
CatConfig.FUSION_LEVEL_BONUS = 2
CatConfig.FUSION_XP_BONUS_PER_LEVEL = 25

CatConfig.Rarities = {
	Common = {
		Id = "Common",
		DisplayName = "Common",
		Color = Color3.fromHex("#A0A0A0"),
		HexColor = "#A0A0A0",
		Order = 1,
	},
	Rare = {
		Id = "Rare",
		DisplayName = "Rare",
		Color = Color3.fromHex("#3B82F6"),
		HexColor = "#3B82F6",
		Order = 2,
	},
	Epic = {
		Id = "Epic",
		DisplayName = "Epic",
		Color = Color3.fromHex("#A855F7"),
		HexColor = "#A855F7",
		Order = 3,
	},
	Legendary = {
		Id = "Legendary",
		DisplayName = "Legendary",
		Color = Color3.fromHex("#F59E0B"),
		HexColor = "#F59E0B",
		Order = 4,
	},
	Mythic = {
		Id = "Mythic",
		DisplayName = "Mythic",
		Color = Color3.fromHex("#EF4444"),
		HexColor = "#EF4444",
		Order = 5,
	},
	Secret = {
		Id = "Secret",
		DisplayName = "Secret",
		Color = Color3.fromHex("#06B6D4"),
		HexColor = "#06B6D4",
		Order = 6,
	},
} :: { [Types.Rarity]: Types.RarityInfo }

CatConfig.Traits = {
	GoldenPaw = {
		Id = "GoldenPaw",
		DisplayName = "Golden Paw",
		Description = "+25% Coins",
		Weight = 35,
		PowerMultiplier = 1.0,
		CoinMultiplier = 1.25,
		AttackSpeedMultiplier = 1.0,
		LuckBonus = 0,
		Color = Color3.fromHex("#FBBF24"),
	},
	Speedy = {
		Id = "Speedy",
		DisplayName = "Speedy",
		Description = "+30% Attack Speed",
		Weight = 35,
		PowerMultiplier = 1.0,
		CoinMultiplier = 1.0,
		AttackSpeedMultiplier = 1.30,
		LuckBonus = 0,
		Color = Color3.fromHex("#38BDF8"),
	},
	LuckyWhiskers = {
		Id = "LuckyWhiskers",
		DisplayName = "Lucky Whiskers",
		Description = "+15% Luck while equipped",
		Weight = 20,
		PowerMultiplier = 1.0,
		CoinMultiplier = 1.0,
		AttackSpeedMultiplier = 1.0,
		LuckBonus = 0.15,
		Color = Color3.fromHex("#34D399"),
	},
	SharpenedClaws = {
		Id = "SharpenedClaws",
		DisplayName = "Sharpened Claws",
		Description = "+50% Power",
		Weight = 9,
		PowerMultiplier = 1.50,
		CoinMultiplier = 1.0,
		AttackSpeedMultiplier = 1.0,
		LuckBonus = 0,
		Color = Color3.fromHex("#F87171"),
	},
	Godly = {
		Id = "Godly",
		DisplayName = "Godly",
		Description = "+100% Power, +50% Coins, +25% Speed",
		Weight = 1,
		PowerMultiplier = 2.0,
		CoinMultiplier = 1.50,
		AttackSpeedMultiplier = 1.25,
		LuckBonus = 0,
		Color = Color3.fromHex("#C084FC"),
	},
} :: { [Types.TraitId]: Types.TraitInfo }

CatConfig.Cats = {
	OrangeTabby = {
		Id = "OrangeTabby",
		DisplayName = "Orange Tabby",
		Rarity = "Common",
		BasePower = 2,
		AttackInterval = 1.0,
		BodyColor = Color3.fromRGB(245, 158, 66),
		EarColor = Color3.fromRGB(217, 119, 36),
		Description = "A friendly orange tabby who loves yarn balls.",
	},
	TuxedoCat = {
		Id = "TuxedoCat",
		DisplayName = "Tuxedo Cat",
		Rarity = "Common",
		BasePower = 3,
		AttackInterval = 1.0,
		BodyColor = Color3.fromRGB(45, 45, 52),
		EarColor = Color3.fromRGB(235, 235, 240),
		Description = "Always dressed sharp for a day of scratching.",
	},
	CalicoCat = {
		Id = "CalicoCat",
		DisplayName = "Calico Cat",
		Rarity = "Rare",
		BasePower = 6,
		AttackInterval = 0.95,
		BodyColor = Color3.fromRGB(250, 235, 215),
		EarColor = Color3.fromRGB(214, 114, 41),
		Description = "Tri-colored coat said to bring good fortune.",
	},
	SiameseCat = {
		Id = "SiameseCat",
		DisplayName = "Siamese Cat",
		Rarity = "Rare",
		BasePower = 9,
		AttackInterval = 0.9,
		BodyColor = Color3.fromRGB(238, 224, 200),
		EarColor = Color3.fromRGB(92, 68, 52),
		Description = "Sleek, vocal, and surprisingly fast on its paws.",
	},
	ScottishFold = {
		Id = "ScottishFold",
		DisplayName = "Scottish Fold",
		Rarity = "Epic",
		BasePower = 20,
		AttackInterval = 0.85,
		BodyColor = Color3.fromRGB(165, 175, 190),
		EarColor = Color3.fromRGB(130, 140, 155),
		Description = "Adorable folded ears hide fierce pouncing power.",
	},
	MaineCoon = {
		Id = "MaineCoon",
		DisplayName = "Maine Coon",
		Rarity = "Legendary",
		BasePower = 55,
		AttackInterval = 0.85,
		BodyColor = Color3.fromRGB(139, 98, 66),
		EarColor = Color3.fromRGB(210, 170, 130),
		Description = "A gentle giant among felines with massive strength.",
	},
	SphynxPharaoh = {
		Id = "SphynxPharaoh",
		DisplayName = "Sphynx Pharaoh",
		Rarity = "Mythic",
		BasePower = 150,
		AttackInterval = 0.75,
		BodyColor = Color3.fromRGB(228, 190, 168),
		EarColor = Color3.fromRGB(245, 195, 66),
		Description = "Ancient royal guardian crowned in desert gold.",
	},
	CosmicNyanCat = {
		Id = "CosmicNyanCat",
		DisplayName = "Cosmic Nyan Cat",
		Rarity = "Secret",
		BasePower = 500,
		AttackInterval = 0.65,
		BodyColor = Color3.fromRGB(56, 189, 248),
		EarColor = Color3.fromRGB(244, 114, 182),
		Description = "Soars through galaxies leaving a trail of starlight.",
	},
} :: { [string]: Types.CatDefinition }

CatConfig.Eggs = {
	BasicEgg = {
		Id = "BasicEgg",
		DisplayName = "Basic Egg",
		Cost = 100,
		Currency = "Coins",
		ZoneId = "Zone1_LivingRoom",
		Color = Color3.fromRGB(255, 224, 160),
		Pool = {
			{ CatId = "OrangeTabby", Weight = 45 },
			{ CatId = "TuxedoCat", Weight = 35 },
			{ CatId = "CalicoCat", Weight = 14 },
			{ CatId = "SiameseCat", Weight = 5 },
			{ CatId = "ScottishFold", Weight = 0.9 },
			{ CatId = "CosmicNyanCat", Weight = 0.1 },
		},
	},
	RoyalEgg = {
		Id = "RoyalEgg",
		DisplayName = "Royal Egg",
		Cost = 1500,
		Currency = "Coins",
		ZoneId = "Zone2_Backyard",
		Color = Color3.fromRGB(168, 85, 247),
		Pool = {
			{ CatId = "CalicoCat", Weight = 35 },
			{ CatId = "SiameseCat", Weight = 35 },
			{ CatId = "ScottishFold", Weight = 20 },
			{ CatId = "MaineCoon", Weight = 8.5 },
			{ CatId = "SphynxPharaoh", Weight = 1.4 },
			{ CatId = "CosmicNyanCat", Weight = 0.1 },
		},
	},
	ExclusiveRobuxEgg = {
		Id = "ExclusiveRobuxEgg",
		DisplayName = "Exclusive Galaxy Egg",
		Cost = 199,
		Currency = "Robux",
		Color = Color3.fromRGB(6, 182, 212),
		Pool = {
			{ CatId = "ScottishFold", Weight = 40 },
			{ CatId = "MaineCoon", Weight = 40 },
			{ CatId = "SphynxPharaoh", Weight = 17 },
			{ CatId = "CosmicNyanCat", Weight = 3 },
		},
	},
} :: { [string]: Types.EggDefinition }

CatConfig.IndexMilestones = {
	{
		Id = "Normal_4",
		Label = "Discover 4 Cat Breeds",
		RequiredCount = 4,
		IsShiny = false,
		RewardText = "+1 Max Equip Slot",
		BonusEquip = 1,
		BonusLuck = 0,
	},
	{
		Id = "Normal_8",
		Label = "Discover All 8 Cat Breeds",
		RequiredCount = 8,
		IsShiny = false,
		RewardText = "+20% Permanent Luck",
		BonusEquip = 0,
		BonusLuck = 0.20,
	},
	{
		Id = "Shiny_4",
		Label = "Discover 4 Shiny Cats",
		RequiredCount = 4,
		IsShiny = true,
		RewardText = "+1 Max Equip Slot",
		BonusEquip = 1,
		BonusLuck = 0,
	},
	{
		Id = "Shiny_8",
		Label = "Discover All 8 Shiny Cats",
		RequiredCount = 8,
		IsShiny = true,
		RewardText = "+35% Permanent Luck",
		BonusEquip = 0,
		BonusLuck = 0.35,
	},
} :: { Types.IndexMilestone }

function CatConfig.GetCat(catId: string): Types.CatDefinition?
	return CatConfig.Cats[catId]
end

function CatConfig.GetEgg(eggId: string): Types.EggDefinition?
	return CatConfig.Eggs[eggId]
end

function CatConfig.GetRarity(rarity: Types.Rarity): Types.RarityInfo
	return CatConfig.Rarities[rarity]
end

function CatConfig.GetTrait(traitId: Types.TraitId): Types.TraitInfo
	return CatConfig.Traits[traitId]
end

return CatConfig
