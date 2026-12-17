--!strict

export type DailyStreakReward = {
	Day: number,
	Coins: number,
	Gems: number,
	SuperLuckSeconds: number,
	DoubleCoinsSeconds: number,
	TraitRerolls: number,
}

export type DailyStreakState = {
	Claimable: boolean,
	NextStreak: number,
	SecondsRemaining: number,
	StreakReset: boolean,
}

local DailyStreakConfig = {}

DailyStreakConfig.DAY_SECONDS = 86400
DailyStreakConfig.CycleDays = 7

DailyStreakConfig.Rewards = {
	{ Day = 1, Coins = 250, Gems = 5, SuperLuckSeconds = 0, DoubleCoinsSeconds = 0, TraitRerolls = 0 },
	{ Day = 2, Coins = 400, Gems = 10, SuperLuckSeconds = 0, DoubleCoinsSeconds = 0, TraitRerolls = 0 },
	{ Day = 3, Coins = 700, Gems = 15, SuperLuckSeconds = 300, DoubleCoinsSeconds = 0, TraitRerolls = 0 },
	{ Day = 4, Coins = 1000, Gems = 20, SuperLuckSeconds = 0, DoubleCoinsSeconds = 300, TraitRerolls = 0 },
	{ Day = 5, Coins = 1500, Gems = 30, SuperLuckSeconds = 300, DoubleCoinsSeconds = 0, TraitRerolls = 1 },
	{ Day = 6, Coins = 2500, Gems = 50, SuperLuckSeconds = 600, DoubleCoinsSeconds = 600, TraitRerolls = 0 },
	{ Day = 7, Coins = 5000, Gems = 100, SuperLuckSeconds = 1800, DoubleCoinsSeconds = 1800, TraitRerolls = 2 },
} :: { DailyStreakReward }

function DailyStreakConfig.GetReward(streak: number): DailyStreakReward
	local cycleDay = ((math.floor(streak) - 1) % DailyStreakConfig.CycleDays) + 1
	for _, reward in ipairs(DailyStreakConfig.Rewards) do
		if reward.Day == cycleDay then
			return reward
		end
	end
	return DailyStreakConfig.Rewards[1]
end

function DailyStreakConfig.GetRewardText(reward: DailyStreakReward): string
	local parts: { string } = {}
	if reward.Coins > 0 then
		table.insert(parts, `{reward.Coins} Coins`)
	end
	if reward.Gems > 0 then
		table.insert(parts, `{reward.Gems} Gems`)
	end
	if reward.SuperLuckSeconds > 0 then
		table.insert(parts, `{math.floor(reward.SuperLuckSeconds / 60)}m Luck`)
	end
	if reward.DoubleCoinsSeconds > 0 then
		table.insert(parts, `{math.floor(reward.DoubleCoinsSeconds / 60)}m 2x Coins`)
	end
	if reward.TraitRerolls > 0 then
		table.insert(parts, `{reward.TraitRerolls} Reroll`)
	end
	if #parts == 0 then
		return "Bonus Coins"
	end
	return table.concat(parts, " + ")
end

-- Offline-safe streak logic shared by server (authoritative) and client (preview).
-- The streak continues while the player returns within 2 days and resets to Day 1 otherwise.
function DailyStreakConfig.GetStreakState(
	lastClaimTime: number,
	currentStreak: number,
	now: number
): DailyStreakState
	local daySeconds = DailyStreakConfig.DAY_SECONDS

	if lastClaimTime <= 0 then
		return {
			Claimable = true,
			NextStreak = 1,
			SecondsRemaining = 0,
			StreakReset = false,
		}
	end

	local elapsed = now - lastClaimTime
	if elapsed < daySeconds then
		return {
			Claimable = false,
			NextStreak = currentStreak + 1,
			SecondsRemaining = daySeconds - elapsed,
			StreakReset = false,
		}
	end

	if elapsed < daySeconds * 2 then
		return {
			Claimable = true,
			NextStreak = currentStreak + 1,
			SecondsRemaining = 0,
			StreakReset = false,
		}
	end

	return {
		Claimable = true,
		NextStreak = 1,
		SecondsRemaining = 0,
		StreakReset = true,
	}
end

return DailyStreakConfig
