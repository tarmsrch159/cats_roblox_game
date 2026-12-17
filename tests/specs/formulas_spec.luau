--!strict
local Formulas = require("./Formulas")
local CatConfig = require("./CatConfig")

local function makeProfile(overrides: any?): any
	local profile = {
		DataVersion = 1,
		Coins = 100,
		Gems = 0,
		Rebirths = 0,
		MaxEquip = 3,
		MaxInventory = 50,
		TotalEggsHatched = 0,
		TraitRerollTokens = 0,
		AutoClickUnlocked = false,
		Inventory = {},
		EquippedUIDs = {},
		UnlockedZones = { "Zone1_LivingRoom" },
		UpgradeLevels = { MaxEquip = 0, MaxInventory = 0, ClickPower = 0, WalkSpeed = 0 },
		DiscoveredCats = {},
		DiscoveredShinyCats = {},
		ClaimedIndexMilestones = {},
		ActiveBoosts = { SuperLuck = 0, DoubleCoins = 0, HyperSpeed = 0 },
		DailyReward = { LastClaimTime = 0, Streak = 0, AutoClaim = true, TotalClaims = 0 },
		ProcessedReceipts = {},
	}
	if overrides then
		for key, value in overrides do
			profile[key] = value
		end
	end
	return profile
end

local function makeCat(catId: string, level: number, isShiny: boolean?, trait: string?): any
	return {
		UID = catId .. "-1",
		CatId = catId,
		Level = level,
		XP = 0,
		Trait = trait,
		IsShiny = isShiny == true,
		Locked = false,
	}
end

return {
	name = "Formulas",
	cases = {
		{
			name = "effective power scales with level",
			fn = function()
				local base = Formulas.CalculateEffectivePower(10, 1, 1, false)
				local lv10 = Formulas.CalculateEffectivePower(10, 10, 1, false)
				assert(base == 10, `expected base power 10, got {base}`)
				assert(lv10 == 10 * (1 + 9 * 0.15), `unexpected level 10 power {lv10}`)
			end,
		},
		{
			name = "shiny multiplier is 2.5x",
			fn = function()
				local normal = Formulas.CalculateEffectivePower(10, 1, 1, false)
				local shiny = Formulas.CalculateEffectivePower(10, 1, 1, true)
				assert(shiny == normal * CatConfig.SHINY_POWER_MULTIPLIER, `shiny {shiny} != {normal} * 2.5`)
			end,
		},
		{
			name = "rebirth cost grows by 1.85x",
			fn = function()
				assert(Formulas.GetRebirthCost(0) == 10000, "rebirth 0 should cost 10000")
				local first = Formulas.GetRebirthCost(1)
				local second = Formulas.GetRebirthCost(2)
				assert(first == math.floor(10000 * 1.85), `rebirth 1 wrong: {first}`)
				assert(second == math.floor(10000 * 1.85 ^ 2), `rebirth 2 wrong: {second}`)
				assert(second > first, "rebirth cost must increase")
			end,
		},
		{
			name = "xp curve is 50 * 1.2^(level-1)",
			fn = function()
				assert(Formulas.GetXPForNextLevel(1) == 50, "level 1 should need 50 xp")
				assert(Formulas.GetXPForNextLevel(2) == 60, "level 2 should need 60 xp")
				assert(Formulas.GetXPForNextLevel(11) == math.floor(50 * 1.2 ^ 10), "level 11 wrong")
			end,
		},
		{
			name = "AddXPToCat overflows into multiple levels",
			fn = function()
				local cat = makeCat("OrangeTabby", 1, false, nil)
				local needed = Formulas.GetXPForNextLevel(1) + Formulas.GetXPForNextLevel(2)
				local gained = Formulas.AddXPToCat(cat, needed)
				assert(gained == 2, `expected 2 levels gained, got {gained}`)
				assert(cat.Level == 3, `expected level 3, got {cat.Level}`)
				assert(cat.XP == 0, `expected 0 leftover xp, got {cat.XP}`)
			end,
		},
		{
			name = "AddXPToCat clamps at max level",
			fn = function()
				local cat = makeCat("OrangeTabby", CatConfig.MAX_CAT_LEVEL, false, nil)
				local gained = Formulas.AddXPToCat(cat, 999999)
				assert(gained == 0, "no levels should be gained at max level")
				assert(cat.Level == CatConfig.MAX_CAT_LEVEL, "level must stay at max")
				assert(cat.XP == 0, "xp must be reset at max level")
			end,
		},
		{
			name = "coins apply rebirth and double coin boosts",
			fn = function()
				assert(Formulas.GetFinalCoins(100, 0, false, 1) == 100, "base coins wrong")
				assert(Formulas.GetFinalCoins(100, 1, false, 1) == 125, "rebirth boost wrong")
				assert(Formulas.GetFinalCoins(100, 0, true, 1) == 200, "double coins wrong")
				assert(
					Formulas.GetFinalCoins(100, 1, true, 1.25) == math.floor(100 * 1.25 * 2 * 1.25),
					"combined wrong"
				)
			end,
		},
		{
			name = "total DPS applies the 50% rebirth multiplier",
			fn = function()
				local cat = makeCat("CosmicNyanCat", 1, false, nil)
				local profile = makeProfile({ Inventory = { cat }, EquippedUIDs = { cat.UID } })
				local base = Formulas.GetPlayerTotalDPS(profile)
				profile.Rebirths = 2
				local withRebirths = Formulas.GetPlayerTotalDPS(profile)
				assert(withRebirths == base * 2, `expected 2x dps, got {withRebirths} vs {base}`)
			end,
		},
		{
			name = "equipped luck bonus sums trait luck",
			fn = function()
				local cat = makeCat("OrangeTabby", 1, false, "LuckyWhiskers")
				local profile = makeProfile({ Inventory = { cat }, EquippedUIDs = { cat.UID } })
				assert(Formulas.GetPlayerEquippedLuckBonus(profile) == 0.15, "luck bonus wrong")
			end,
		},
		{
			name = "egg weights normalize to probability 1",
			fn = function()
				local entries = Formulas.GetNormalizedEggWeights(CatConfig.Eggs.BasicEgg, 1)
				local total = 0
				for _, entry in ipairs(entries) do
					total += entry.Probability
				end
				assert(math.abs(total - 1) < 1e-9, `probabilities should sum to 1, got {total}`)
			end,
		},
		{
			name = "luck multiplies non common weights",
			fn = function()
				local normal = Formulas.GetNormalizedEggWeights(CatConfig.Eggs.BasicEgg, 1)
				local lucky = Formulas.GetNormalizedEggWeights(CatConfig.Eggs.BasicEgg, 5)
				local normalRare = 0
				local luckyRare = 0
				for _, entry in ipairs(normal) do
					if entry.CatId == "CalicoCat" then
						normalRare = entry.Probability
					end
				end
				for _, entry in ipairs(lucky) do
					if entry.CatId == "CalicoCat" then
						luckyRare = entry.Probability
					end
				end
				assert(luckyRare > normalRare, "luck must raise rare cat chance")
			end,
		},
		{
			name = "roll egg always returns a cat inside the pool",
			fn = function()
				local egg = CatConfig.Eggs.RoyalEgg
				local valid: { [string]: boolean } = {}
				for _, entry in ipairs(egg.Pool) do
					valid[entry.CatId] = true
				end
				for _ = 1, 50 do
					local rolled = Formulas.RollEgg(egg, 3)
					assert(valid[rolled] == true, `rolled invalid cat {rolled}`)
				end
			end,
		},
		{
			name = "roll trait returns a valid trait id",
			fn = function()
				for _ = 1, 50 do
					local trait = Formulas.RollTrait()
					assert(CatConfig.Traits[trait] ~= nil, `rolled invalid trait {trait}`)
				end
			end,
		},
		{
			name = "fused cat level is highest level plus bonus, capped",
			fn = function()
				assert(Formulas.GetFusedCatLevel(10) == 12, "fusion level bonus wrong")
				assert(
					Formulas.GetFusedCatLevel(CatConfig.MAX_CAT_LEVEL) == CatConfig.MAX_CAT_LEVEL,
					"fusion must cap at max level"
				)
			end,
		},
	},
}
