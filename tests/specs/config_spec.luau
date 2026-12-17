--!strict
local CatConfig = require("./CatConfig")
local UpgradeConfig = require("./UpgradeConfig")
local DailyStreakConfig = require("./DailyStreakConfig")
local MonetizationConfig = require("./MonetizationConfig")
local SoundConfig = require("./SoundConfig")

return {
	name = "Configs",
	cases = {
		{
			name = "cat roster has 8 breeds with unique ids",
			fn = function()
				local count = 0
				local seen: { [string]: boolean } = {}
				for catId, def in CatConfig.Cats do
					count += 1
					assert(def.Id == catId, `cat key {catId} does not match Id {def.Id}`)
					assert(seen[catId] == nil, `duplicate cat id {catId}`)
					seen[catId] = true
					assert(def.BasePower > 0, `cat {catId} must have positive power`)
					assert(CatConfig.Rarities[def.Rarity] ~= nil, `cat {catId} has invalid rarity`)
				end
				assert(count >= 8, `expected at least 8 cats, got {count}`)
			end,
		},
		{
			name = "every egg pool entry references a real cat",
			fn = function()
				for eggId, egg in CatConfig.Eggs do
					assert(#egg.Pool > 0, `egg {eggId} has an empty pool`)
					local totalWeight = 0
					for _, entry in ipairs(egg.Pool) do
						assert(CatConfig.Cats[entry.CatId] ~= nil, `egg {eggId} references unknown cat {entry.CatId}`)
						assert(entry.Weight > 0, `egg {eggId} entry {entry.CatId} must have positive weight`)
						totalWeight += entry.Weight
					end
					assert(totalWeight > 0, `egg {eggId} weights must sum above zero`)
				end
			end,
		},
		{
			name = "trait weights sum to 100",
			fn = function()
				local total = 0
				for _, trait in CatConfig.Traits do
					total += trait.Weight
				end
				assert(total == 100, `trait weights should sum to 100, got {total}`)
			end,
		},
		{
			name = "upgrade costs follow cost growth",
			fn = function()
				for _, def in UpgradeConfig.Upgrades do
					local first = UpgradeConfig.GetCost(def.Id, 0)
					local second = UpgradeConfig.GetCost(def.Id, 1)
					assert(first == def.BaseCost, `upgrade {def.Id} base cost wrong`)
					assert(second == math.floor(def.BaseCost * def.CostGrowth), `upgrade {def.Id} growth wrong`)
					assert(
						UpgradeConfig.GetCost(def.Id, def.MaxLevel) == math.huge,
						`upgrade {def.Id} must be unpurchasable at max level`
					)
				end
			end,
		},
		{
			name = "walk speed upgrade stays within 16-40",
			fn = function()
				assert(UpgradeConfig.GetWalkSpeed(0) == 16, "base walk speed should be 16")
				assert(UpgradeConfig.GetWalkSpeed(100) <= 40, "walk speed must cap at 40")
			end,
		},
		{
			name = "click multiplier grows 8% per level",
			fn = function()
				assert(math.abs(UpgradeConfig.GetClickMultiplier(0) - 1) < 1e-9, "level 0 multiplier wrong")
				assert(math.abs(UpgradeConfig.GetClickMultiplier(2) - 1.16) < 1e-9, "level 2 multiplier wrong")
			end,
		},
		{
			name = "daily streak rewards cycle over 7 days",
			fn = function()
				assert(DailyStreakConfig.GetReward(1).Day == 1, "streak 1 should map to day 1")
				assert(DailyStreakConfig.GetReward(7).Day == 7, "streak 7 should map to day 7")
				assert(DailyStreakConfig.GetReward(8).Day == 1, "streak 8 should wrap to day 1")
				assert(DailyStreakConfig.GetReward(15).Day == 1, "streak 15 should wrap to day 1")
			end,
		},
		{
			name = "streak is claimable when never claimed",
			fn = function()
				local state = DailyStreakConfig.GetStreakState(0, 0, 1000)
				assert(state.Claimable == true, "first claim should be available")
				assert(state.NextStreak == 1, "first claim should be streak 1")
			end,
		},
		{
			name = "streak is locked within 24 hours",
			fn = function()
				local now = 1000000
				local state = DailyStreakConfig.GetStreakState(now - 3600, 3, now)
				assert(state.Claimable == false, "should not be claimable within 24h")
				assert(state.SecondsRemaining > 0, "countdown should be positive")
				assert(state.NextStreak == 4, "next streak should be 4")
			end,
		},
		{
			name = "streak continues between 24 and 48 hours",
			fn = function()
				local now = 1000000
				local state = DailyStreakConfig.GetStreakState(now - 90000, 3, now)
				assert(state.Claimable == true, "should be claimable after 24h")
				assert(state.StreakReset == false, "streak should not reset within 48h")
				assert(state.NextStreak == 4, "next streak should be 4")
			end,
		},
		{
			name = "streak resets after 48 hours",
			fn = function()
				local now = 1000000
				local state = DailyStreakConfig.GetStreakState(now - 200000, 6, now)
				assert(state.Claimable == true, "should be claimable again")
				assert(state.StreakReset == true, "streak should reset after 48h")
				assert(state.NextStreak == 1, "streak should restart at 1")
			end,
		},
		{
			name = "monetization product ids are unique",
			fn = function()
				local seen: { [number]: boolean } = {}
				for _, product in MonetizationConfig.Products do
					assert(seen[product.ProductId] == nil, `duplicate product id {product.ProductId}`)
					seen[product.ProductId] = true
					assert(product.RobuxPrice > 0, `product {product.Id} needs a price`)
				end
			end,
		},
		{
			name = "playtime milestones are ordered and complete",
			fn = function()
				assert(#MonetizationConfig.PlaytimeMilestones == 6, "expected 6 playtime milestones")
				local last = 0
				for _, milestone in ipairs(MonetizationConfig.PlaytimeMilestones) do
					assert(milestone.SecondsRequired > last, "milestones must be ordered by time")
					last = milestone.SecondsRequired
				end
				assert(last == 3600, "last milestone should be 60 minutes")
			end,
		},
		{
			name = "every sound has a guaranteed fallback asset",
			fn = function()
				for name, definition in SoundConfig.Sounds do
					assert(definition.Name == name, `sound key {name} must match Name field`)
					assert(
						definition.FallbackAssetId:find("^rbxasset://") ~= nil,
						`sound {name} fallback must be a Roblox core asset`
					)
					assert(definition.Volume > 0 and definition.Volume <= 1, `sound {name} volume out of range`)
				end
			end,
		},
	},
}
