--!strict

local Types = require(script.Parent.Types)
local CatConfig = require(script.Parent.CatConfig)
local UpgradeConfig = require(script.Parent.UpgradeConfig)

local Formulas = {}

local defaultRng = Random.new()

function Formulas.CalculateEffectivePower(
	basePower: number,
	level: number,
	traitMultiplier: number,
	isShiny: boolean
): number
	local clampedLevel = math.max(1, level)
	local shinyMult = if isShiny then CatConfig.SHINY_POWER_MULTIPLIER else 1
	local levelMult = 1 + (clampedLevel - 1) * 0.15
	return (basePower * shinyMult) * levelMult * traitMultiplier
end

function Formulas.GetCatEffectivePower(cat: Types.CatInstance): number
	local catDef = CatConfig.GetCat(cat.CatId)
	if not catDef then
		return 0
	end

	local traitMultiplier = 1.0
	if cat.Trait then
		local traitInfo = CatConfig.GetTrait(cat.Trait)
		if traitInfo then
			traitMultiplier = traitInfo.PowerMultiplier
		end
	end

	return Formulas.CalculateEffectivePower(catDef.BasePower, cat.Level, traitMultiplier, cat.IsShiny)
end

function Formulas.GetCatAttackInterval(cat: Types.CatInstance): number
	local catDef = CatConfig.GetCat(cat.CatId)
	local baseInterval = if catDef then catDef.AttackInterval else 1.0

	local speedMultiplier = 1.0
	if cat.Trait then
		local traitInfo = CatConfig.GetTrait(cat.Trait)
		if traitInfo then
			speedMultiplier = traitInfo.AttackSpeedMultiplier
		end
	end

	return baseInterval / math.max(0.1, speedMultiplier)
end

function Formulas.GetEquippedCats(profile: Types.PlayerProfile): { Types.CatInstance }
	local byUID: { [string]: Types.CatInstance } = {}
	for _, cat in ipairs(profile.Inventory) do
		byUID[cat.UID] = cat
	end

	local equipped: { Types.CatInstance } = {}
	for _, uid in ipairs(profile.EquippedUIDs) do
		local cat = byUID[uid]
		if cat then
			table.insert(equipped, cat)
		end
	end

	return equipped
end

function Formulas.GetPlayerTotalDPS(profile: Types.PlayerProfile): number
	local equippedCats = Formulas.GetEquippedCats(profile)
	local sumPower = 0
	for _, cat in ipairs(equippedCats) do
		sumPower += Formulas.GetCatEffectivePower(cat)
	end

	local rebirthMult = 1 + profile.Rebirths * 0.50
	return sumPower * rebirthMult
end

function Formulas.GetPlayerClickDamage(profile: Types.PlayerProfile): number
	local totalDPS = Formulas.GetPlayerTotalDPS(profile)
	local clickLevel = profile.UpgradeLevels.ClickPower or 0
	local clickMult = UpgradeConfig.GetClickMultiplier(clickLevel)
	return math.max(1, math.floor(((1 + profile.Rebirths) + totalDPS * 0.15) * clickMult))
end

function Formulas.GetProfileWalkSpeed(profile: Types.PlayerProfile): number
	local walkLevel = profile.UpgradeLevels.WalkSpeed or 0
	return UpgradeConfig.GetWalkSpeed(walkLevel)
end

function Formulas.GetPlayerTraitCoinBonus(profile: Types.PlayerProfile): number
	local equippedCats = Formulas.GetEquippedCats(profile)
	local bonus = 1.0
	for _, cat in ipairs(equippedCats) do
		if cat.Trait then
			local traitInfo = CatConfig.GetTrait(cat.Trait)
			if traitInfo then
				bonus += (traitInfo.CoinMultiplier - 1.0)
			end
		end
	end
	return bonus
end

function Formulas.GetPlayerEquippedLuckBonus(profile: Types.PlayerProfile): number
	local equippedCats = Formulas.GetEquippedCats(profile)
	local bonus = 0
	for _, cat in ipairs(equippedCats) do
		if cat.Trait then
			local traitInfo = CatConfig.GetTrait(cat.Trait)
			if traitInfo then
				bonus += traitInfo.LuckBonus
			end
		end
	end
	return bonus
end

function Formulas.GetProfileIndexLuckBonus(profile: Types.PlayerProfile): number
	local bonus = 0
	for _, milestone in ipairs(CatConfig.IndexMilestones) do
		if profile.ClaimedIndexMilestones[milestone.Id] then
			bonus += milestone.BonusLuck
		end
	end
	return bonus
end

function Formulas.GetFinalCoins(
	nodeBaseCoins: number,
	rebirths: number,
	isDoubleCoinsActive: boolean,
	traitCoinBonus: number
): number
	local rebirthMult = 1 + rebirths * 0.25
	local doubleCoinsBoost = if isDoubleCoinsActive then 2 else 1
	return math.floor(nodeBaseCoins * rebirthMult * doubleCoinsBoost * traitCoinBonus)
end

function Formulas.GetRebirthCost(currentRebirths: number): number
	return math.floor(10000 * (1.85 ^ math.max(0, currentRebirths)))
end

function Formulas.GetXPForNextLevel(currentLevel: number): number
	local clamped = math.max(1, currentLevel)
	return math.floor(50 * (1.2 ^ (clamped - 1)))
end

-- Grants XP to a cat (Levels 1-50) and returns how many levels were gained.
function Formulas.AddXPToCat(cat: Types.CatInstance, xpAmount: number): number
	if xpAmount <= 0 or cat.Level >= CatConfig.MAX_CAT_LEVEL then
		return 0
	end

	cat.XP += math.floor(xpAmount)
	local levelsGained = 0
	while cat.Level < CatConfig.MAX_CAT_LEVEL do
		local needed = Formulas.GetXPForNextLevel(cat.Level)
		if cat.XP < needed then
			break
		end
		cat.XP -= needed
		cat.Level += 1
		levelsGained += 1
	end

	if cat.Level >= CatConfig.MAX_CAT_LEVEL then
		cat.Level = CatConfig.MAX_CAT_LEVEL
		cat.XP = 0
	end

	return levelsGained
end

function Formulas.GetCatXPProgress(cat: Types.CatInstance): number
	if cat.Level >= CatConfig.MAX_CAT_LEVEL then
		return 1
	end
	local needed = Formulas.GetXPForNextLevel(cat.Level)
	if needed <= 0 then
		return 1
	end
	return math.clamp(cat.XP / needed, 0, 1)
end

-- Highest level among a fused batch, plus the fusion level bonus (capped at max level).
function Formulas.GetFusedCatLevel(highestLevel: number): number
	local boosted = math.max(1, highestLevel) + CatConfig.FUSION_LEVEL_BONUS
	return math.min(CatConfig.MAX_CAT_LEVEL, boosted)
end

function Formulas.GetTotalLuckMultiplier(
	isSuperLuckActive: boolean,
	isServerLuckActive: boolean,
	equippedLuckBonus: number?
): number
	local luckMult = 1.0
	if isSuperLuckActive then
		luckMult *= 5.0
	end
	if isServerLuckActive then
		luckMult *= 2.0
	end
	if equippedLuckBonus and equippedLuckBonus > 0 then
		luckMult *= (1.0 + equippedLuckBonus)
	end
	return luckMult
end

function Formulas.GetNormalizedEggWeights(
	egg: Types.EggDefinition,
	totalLuckMultiplier: number
): { Types.NormalizedEggEntry }
	local adjusted: { { CatId: string, Weight: number } } = {}
	local totalWeight = 0
	local effectiveLuck = math.max(1.0, totalLuckMultiplier)

	for _, entry in ipairs(egg.Pool) do
		local catDef = CatConfig.GetCat(entry.CatId)
		local weight = entry.Weight
		if catDef and catDef.Rarity ~= "Common" then
			weight *= effectiveLuck
		end
		totalWeight += weight
		table.insert(adjusted, {
			CatId = entry.CatId,
			Weight = weight,
		})
	end

	local normalized: { Types.NormalizedEggEntry } = {}
	if totalWeight <= 0 then
		return normalized
	end

	for _, item in ipairs(adjusted) do
		table.insert(normalized, {
			CatId = item.CatId,
			Weight = item.Weight,
			Probability = item.Weight / totalWeight,
		})
	end

	return normalized
end

function Formulas.RollEgg(
	egg: Types.EggDefinition,
	totalLuckMultiplier: number,
	rng: Random?
): string
	local entries = Formulas.GetNormalizedEggWeights(egg, totalLuckMultiplier)
	if #entries == 0 then
		return egg.Pool[1].CatId
	end

	local generator = rng or defaultRng
	local roll = generator:NextNumber()
	local cumulative = 0

	for _, entry in ipairs(entries) do
		cumulative += entry.Probability
		if roll <= cumulative then
			return entry.CatId
		end
	end

	return entries[#entries].CatId
end

function Formulas.RollTrait(rng: Random?): Types.TraitId
	local totalWeight = 0
	local orderedTraits: { Types.TraitInfo } = {}
	for _, traitInfo in pairs(CatConfig.Traits) do
		totalWeight += traitInfo.Weight
		table.insert(orderedTraits, traitInfo)
	end

	local generator = rng or defaultRng
	local roll = generator:NextNumber(0, totalWeight)
	local cumulative = 0

	for _, traitInfo in ipairs(orderedTraits) do
		cumulative += traitInfo.Weight
		if roll <= cumulative then
			return traitInfo.Id
		end
	end

	return "GoldenPaw"
end

return Formulas
