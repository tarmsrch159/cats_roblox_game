--!strict

local Types = require(script.Parent.Types)

export type GemUpgradeId = Types.GemUpgradeId

export type UpgradeDefinition = {
	Id: GemUpgradeId,
	DisplayName: string,
	Description: string,
	AccentColor: Color3,
	MaxLevel: number,
	BaseCost: number,
	CostGrowth: number,
	ValuePerLevel: number,
	ValueSuffix: string,
}

local UpgradeConfig = {}

UpgradeConfig.BASE_MAX_EQUIP = 3
UpgradeConfig.BASE_MAX_INVENTORY = 50

UpgradeConfig.Upgrades = {
	{
		Id = "MaxEquip",
		DisplayName = "Equip Slot",
		Description = "+1 cat equipped at a time",
		AccentColor = Color3.fromRGB(59, 130, 246),
		MaxLevel = 7,
		BaseCost = 250,
		CostGrowth = 1.75,
		ValuePerLevel = 1,
		ValueSuffix = " slot",
	},
	{
		Id = "MaxInventory",
		DisplayName = "Inventory Space",
		Description = "+15 cat storage slots",
		AccentColor = Color3.fromRGB(34, 197, 94),
		MaxLevel = 8,
		BaseCost = 150,
		CostGrowth = 1.5,
		ValuePerLevel = 15,
		ValueSuffix = " slots",
	},
	{
		Id = "ClickPower",
		DisplayName = "Click Power",
		Description = "+8% player click damage",
		AccentColor = Color3.fromRGB(248, 113, 113),
		MaxLevel = 15,
		BaseCost = 100,
		CostGrowth = 1.35,
		ValuePerLevel = 0.08,
		ValueSuffix = "% click",
	},
	{
		Id = "WalkSpeed",
		DisplayName = "Walk Speed",
		Description = "+1.5 walk speed",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MaxLevel = 10,
		BaseCost = 80,
		CostGrowth = 1.4,
		ValuePerLevel = 1.5,
		ValueSuffix = " speed",
	},
} :: { UpgradeDefinition }

UpgradeConfig.UpgradeById = {} :: { [GemUpgradeId]: UpgradeDefinition }
for _, upgrade in ipairs(UpgradeConfig.Upgrades) do
	UpgradeConfig.UpgradeById[upgrade.Id] = upgrade
end

function UpgradeConfig.GetUpgrade(upgradeId: GemUpgradeId): UpgradeDefinition?
	return UpgradeConfig.UpgradeById[upgradeId]
end

function UpgradeConfig.GetCost(upgradeId: GemUpgradeId, currentLevel: number): number
	local def = UpgradeConfig.GetUpgrade(upgradeId)
	if not def then
		return math.huge
	end
	local clampedLevel = math.clamp(currentLevel, 0, def.MaxLevel)
	if clampedLevel >= def.MaxLevel then
		return math.huge
	end
	return math.floor(def.BaseCost * (def.CostGrowth ^ clampedLevel))
end

function UpgradeConfig.GetMaxEquipBonus(level: number): number
	local def = UpgradeConfig.GetUpgrade("MaxEquip")
	local perLevel = if def then def.ValuePerLevel else 1
	return math.floor(math.max(0, level) * perLevel)
end

function UpgradeConfig.GetMaxInventoryBonus(level: number): number
	local def = UpgradeConfig.GetUpgrade("MaxInventory")
	local perLevel = if def then def.ValuePerLevel else 15
	return math.floor(math.max(0, level) * perLevel)
end

function UpgradeConfig.GetClickMultiplier(level: number): number
	local def = UpgradeConfig.GetUpgrade("ClickPower")
	local perLevel = if def then def.ValuePerLevel else 0.08
	return 1 + math.max(0, level) * perLevel
end

function UpgradeConfig.GetWalkSpeed(level: number): number
	local def = UpgradeConfig.GetUpgrade("WalkSpeed")
	local perLevel = if def then def.ValuePerLevel else 1.5
	return math.clamp(16 + math.max(0, level) * perLevel, 16, 40)
end

return UpgradeConfig
