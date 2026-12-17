--!strict

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"

export type TraitId = "GoldenPaw" | "Speedy" | "LuckyWhiskers" | "SharpenedClaws" | "Godly"

export type CurrencyType = "Coins" | "Gems" | "Robux"

export type GemUpgradeId = "MaxEquip" | "MaxInventory" | "ClickPower" | "WalkSpeed"

export type UpgradeLevels = {
	[GemUpgradeId]: number,
}

export type FarmNodeType = "YarnBall" | "ScratchingPost" | "GoldenMouse"

export type CatInstance = {
	UID: string,
	CatId: string,
	Level: number,
	XP: number,
	Trait: TraitId?,
	IsShiny: boolean,
	Locked: boolean,
}

export type ActiveBoosts = {
	SuperLuck: number,
	DoubleCoins: number,
	HyperSpeed: number,
}

export type DailyRewardState = {
	LastClaimTime: number,
	Streak: number,
	AutoClaim: boolean,
	TotalClaims: number,
}

export type PlayerProfile = {
	DataVersion: number,
	Coins: number,
	Gems: number,
	Rebirths: number,
	MaxEquip: number,
	MaxInventory: number,
	TotalEggsHatched: number,
	TraitRerollTokens: number,
	AutoClickUnlocked: boolean,
	Inventory: { CatInstance },
	EquippedUIDs: { string },
	UnlockedZones: { string },
	UpgradeLevels: UpgradeLevels,
	DiscoveredCats: { [string]: boolean },
	DiscoveredShinyCats: { [string]: boolean },
	ClaimedIndexMilestones: { [string]: boolean },
	ActiveBoosts: ActiveBoosts,
	DailyReward: DailyRewardState,
	ProcessedReceipts: { [string]: boolean },
}

export type IndexMilestone = {
	Id: string,
	Label: string,
	RequiredCount: number,
	IsShiny: boolean,
	RewardText: string,
	BonusEquip: number,
	BonusLuck: number,
}

export type RarityInfo = {
	Id: Rarity,
	DisplayName: string,
	Color: Color3,
	HexColor: string,
	Order: number,
}

export type TraitInfo = {
	Id: TraitId,
	DisplayName: string,
	Description: string,
	Weight: number,
	PowerMultiplier: number,
	CoinMultiplier: number,
	AttackSpeedMultiplier: number,
	LuckBonus: number,
	Color: Color3,
}

export type CatDefinition = {
	Id: string,
	DisplayName: string,
	Rarity: Rarity,
	BasePower: number,
	AttackInterval: number,
	BodyColor: Color3,
	EarColor: Color3,
	Description: string,
}

export type EggPoolEntry = {
	CatId: string,
	Weight: number,
}

export type EggDefinition = {
	Id: string,
	DisplayName: string,
	Cost: number,
	Currency: CurrencyType,
	ZoneId: string?,
	Color: Color3,
	Pool: { EggPoolEntry },
}

export type NormalizedEggEntry = {
	CatId: string,
	Weight: number,
	Probability: number,
}

export type FarmNodeState = {
	UID: string,
	NodeType: FarmNodeType,
	ZoneId: string,
	Position: Vector3,
	MaxHP: number,
	CurrentHP: number,
	BaseCoins: number,
	GemChance: number,
}

export type HatchResult = {
	Cat: CatInstance,
	EggId: string,
	IsNew: boolean,
}

export type DamagePopupData = {
	NodeUID: string,
	WorldPosition: Vector3,
	Damage: number,
	CoinsEarned: number,
	GemsEarned: number,
	NodeBroken: boolean,
}

export type ActionResponse = {
	Success: boolean,
	Message: string?,
}

return {}
