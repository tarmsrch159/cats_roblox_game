--!strict

export type ProductDefinition = {
	Id: string,
	ProductId: number,
	DisplayName: string,
	Description: string,
	RobuxPrice: number,
	AccentColor: Color3,
}

export type PlaytimeMilestone = {
	Index: number,
	Label: string,
	SecondsRequired: number,
	RewardDescription: string,
	Coins: number,
	Gems: number,
	SuperLuckSeconds: number,
	TraitRerolls: number,
}

local MonetizationConfig = {}

-- Placeholder Developer Product IDs (0000001 - 0000006)
MonetizationConfig.Products = {
	{
		Id = "SuperLuck_30m",
		ProductId = 1,
		DisplayName = "Super Luck (30m)",
		Description = "5x Luck for rare cats for 30 minutes (stacks!).",
		RobuxPrice = 79,
		AccentColor = Color3.fromRGB(34, 197, 94),
	},
	{
		Id = "DoubleCoins_30m",
		ProductId = 2,
		DisplayName = "2x Coins (30m)",
		Description = "Double all Coin gains for 30 minutes (stacks!).",
		RobuxPrice = 69,
		AccentColor = Color3.fromRGB(250, 204, 21),
	},
	{
		Id = "TraitReroll_1x",
		ProductId = 3,
		DisplayName = "1x Trait Reroll",
		Description = "Grants 1 Trait Reroll Token.",
		RobuxPrice = 29,
		AccentColor = Color3.fromRGB(168, 85, 247),
	},
	{
		Id = "TraitReroll_5x",
		ProductId = 4,
		DisplayName = "5x Trait Rerolls",
		Description = "Grants 5 Trait Reroll Tokens.",
		RobuxPrice = 119,
		AccentColor = Color3.fromRGB(192, 132, 252),
	},
	{
		Id = "ServerLuck_15m",
		ProductId = 5,
		DisplayName = "2x Server Luck (15m)",
		Description = "Activates 2x Luck for everyone in the server!",
		RobuxPrice = 149,
		AccentColor = Color3.fromRGB(245, 158, 11),
	},
	{
		Id = "ExclusiveEgg_1x",
		ProductId = 6,
		DisplayName = "Exclusive Galaxy Egg",
		Description = "Instant hatch from the Exclusive Galaxy Egg pool!",
		RobuxPrice = 199,
		AccentColor = Color3.fromRGB(6, 182, 212),
	},
	{
		Id = "HyperSpeed_30m",
		ProductId = 7,
		DisplayName = "Hyper Speed (30m)",
		Description = "3x faster Auto-Click & +35% Pet Attack Speed for 30m!",
		RobuxPrice = 99,
		AccentColor = Color3.fromRGB(244, 63, 94),
	},
} :: { ProductDefinition }

MonetizationConfig.ProductByNumericId = {} :: { [number]: ProductDefinition }
for _, product in ipairs(MonetizationConfig.Products) do
	MonetizationConfig.ProductByNumericId[product.ProductId] = product
end

MonetizationConfig.PlaytimeMilestones = {
	{
		Index = 1,
		Label = "3 Min",
		SecondsRequired = 180,
		RewardDescription = "+250 Coins",
		Coins = 250,
		Gems = 0,
		SuperLuckSeconds = 0,
		TraitRerolls = 0,
	},
	{
		Index = 2,
		Label = "7 Min",
		SecondsRequired = 420,
		RewardDescription = "+600 Coins & +10 Gems",
		Coins = 600,
		Gems = 10,
		SuperLuckSeconds = 0,
		TraitRerolls = 0,
	},
	{
		Index = 3,
		Label = "15 Min",
		SecondsRequired = 900,
		RewardDescription = "5m Super Luck Boost",
		Coins = 0,
		Gems = 0,
		SuperLuckSeconds = 300,
		TraitRerolls = 0,
	},
	{
		Index = 4,
		Label = "30 Min",
		SecondsRequired = 1800,
		RewardDescription = "+2,500 Coins & +25 Gems",
		Coins = 2500,
		Gems = 25,
		SuperLuckSeconds = 0,
		TraitRerolls = 0,
	},
	{
		Index = 5,
		Label = "45 Min",
		SecondsRequired = 2700,
		RewardDescription = "1x Free Trait Reroll",
		Coins = 0,
		Gems = 0,
		SuperLuckSeconds = 0,
		TraitRerolls = 1,
	},
	{
		Index = 6,
		Label = "60 Min",
		SecondsRequired = 3600,
		RewardDescription = "+10,000 Coins, +50 Gems & 5m Luck",
		Coins = 10000,
		Gems = 50,
		SuperLuckSeconds = 300,
		TraitRerolls = 0,
	},
} :: { PlaytimeMilestone }

return MonetizationConfig
