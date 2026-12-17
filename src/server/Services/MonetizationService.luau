--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local DailyStreakConfig = require(Shared:WaitForChild("DailyStreakConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)
local EggService = require(script.Parent.EggService)

local MAX_STORED_RECEIPTS = 50

local MonetizationService = {}

local playerJoinClock: { [Player]: number } = {}
local claimedPlaytime: { [Player]: { [number]: boolean } } = {}
local initialized = false

local function notify(player: Player, title: string, message: string, isError: boolean)
	Remotes.GetEvent("Notification"):FireClient(player, title, message, isError)
end

local function recordReceiptId(processedReceipts: { [string]: boolean }, purchaseId: string)
	processedReceipts[purchaseId] = true

	-- Keep map bounded to avoid unbounded DataStore growth
	local count = 0
	local firstKey: string? = nil
	for key in pairs(processedReceipts) do
		count += 1
		if not firstKey and key ~= purchaseId then
			firstKey = key
		end
	end
	if count > MAX_STORED_RECEIPTS and firstKey then
		processedReceipts[firstKey] = nil
	end
end

local function processReceipt(receiptInfo: {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
}): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if profile.ProcessedReceipts[receiptInfo.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local product = MonetizationConfig.ProductByNumericId[receiptInfo.ProductId]
	if not product then
		warn(`[MonetizationService] Unknown ProductId: {receiptInfo.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local now = os.time()

	if product.Id == "SuperLuck_30m" then
		local base = math.max(now, profile.ActiveBoosts.SuperLuck)
		profile.ActiveBoosts.SuperLuck = base + 1800
		notify(player, "Boost Activated!", "Super Luck (5x) added +30 minutes!", false)
	elseif product.Id == "DoubleCoins_30m" then
		local base = math.max(now, profile.ActiveBoosts.DoubleCoins)
		profile.ActiveBoosts.DoubleCoins = base + 1800
		notify(player, "Boost Activated!", "2x Coins added +30 minutes!", false)
	elseif product.Id == "TraitReroll_1x" then
		profile.TraitRerollTokens += 1
		notify(player, "Purchase Complete!", "Received +1 Trait Reroll Token!", false)
	elseif product.Id == "TraitReroll_5x" then
		profile.TraitRerollTokens += 5
		notify(player, "Purchase Complete!", "Received +5 Trait Reroll Tokens!", false)
	elseif product.Id == "ServerLuck_15m" then
		local currentExpiry = Workspace:GetAttribute("ServerLuckExpiry")
		local base = if type(currentExpiry) == "number" then math.max(now, currentExpiry) else now
		Workspace:SetAttribute("ServerLuckExpiry", base + 900)
		Remotes.GetEvent("GlobalAnnouncement"):FireAllClients(
			`{player.Name} activated 2x SERVER LUCK for 15 minutes!`,
			8
		)
	elseif product.Id == "ExclusiveEgg_1x" then
		EggService.ExecuteHatch(player, "ExclusiveRobuxEgg", true)
	elseif product.Id == "HyperSpeed_30m" then
		local base = math.max(now, profile.ActiveBoosts.HyperSpeed)
		profile.ActiveBoosts.HyperSpeed = base + 1800
		notify(player, "Hyper Speed!", "3x Auto-Click & +35% Pet Speed for 30 minutes!", false)
	end

	recordReceiptId(profile.ProcessedReceipts, receiptInfo.PurchaseId)
	DataService.Replicate(player)
	DataService.SavePlayer(player)

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function handleRebirth(player: Player)
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local cost = Formulas.GetRebirthCost(profile.Rebirths)
	if profile.Coins < cost then
		notify(player, "Not Enough Coins", `Need {cost} Coins to Rebirth!`, true)
		return
	end

	profile.Coins -= cost
	profile.Rebirths += 1
	profile.AutoClickUnlocked = true
	DataService.Replicate(player)
	notify(
		player,
		"Rebirth Complete!",
		`You are now Rebirth {profile.Rebirths}! (+50% DPS & +25% Coins per Rebirth)`,
		false
	)
end

local function applyDailyReward(profile: Types.PlayerProfile, streak: number): DailyStreakConfig.DailyStreakReward
	local reward = DailyStreakConfig.GetReward(streak)
	if reward.Coins > 0 then
		profile.Coins += reward.Coins
	end
	if reward.Gems > 0 then
		profile.Gems += reward.Gems
	end
	if reward.SuperLuckSeconds > 0 then
		local now = os.time()
		profile.ActiveBoosts.SuperLuck = math.max(now, profile.ActiveBoosts.SuperLuck) + reward.SuperLuckSeconds
	end
	if reward.DoubleCoinsSeconds > 0 then
		local now = os.time()
		profile.ActiveBoosts.DoubleCoins = math.max(now, profile.ActiveBoosts.DoubleCoins) + reward.DoubleCoinsSeconds
	end
	if reward.TraitRerolls > 0 then
		profile.TraitRerollTokens += reward.TraitRerolls
	end
	return reward
end

-- Authoritative daily gift claim. `isAuto` is used for the join-time auto-claim.
local function claimDailyReward(player: Player, profile: Types.PlayerProfile, isAuto: boolean): boolean
	local now = os.time()
	local state = DailyStreakConfig.GetStreakState(
		profile.DailyReward.LastClaimTime,
		profile.DailyReward.Streak,
		now
	)

	if not state.Claimable then
		if not isAuto then
			local hours = math.floor(state.SecondsRemaining / 3600)
			local mins = math.floor((state.SecondsRemaining % 3600) / 60)
			notify(player, "Daily Gift", `Come back in {hours}h {mins}m!`, true)
		end
		return false
	end

	local newStreak = state.NextStreak
	profile.DailyReward.Streak = newStreak
	profile.DailyReward.LastClaimTime = now
	profile.DailyReward.TotalClaims += 1

	local reward = applyDailyReward(profile, newStreak)
	DataService.Replicate(player)

	local autoText = if isAuto then " (auto-claimed)" else ""
	local resetText = if state.StreakReset then " — streak reset, welcome back!" else ""
	notify(
		player,
		`🎁 Daily Gift — Day {newStreak}{resetText}`,
		`Claimed {DailyStreakConfig.GetRewardText(reward)}{autoText}!`,
		false
	)
	return true
end

local function handleClaimDailyReward(player: Player)
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end
	claimDailyReward(player, profile, false)
end

local function handleToggleAutoClaimDaily(player: Player)
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	profile.DailyReward.AutoClaim = not profile.DailyReward.AutoClaim
	DataService.Replicate(player)

	if profile.DailyReward.AutoClaim then
		notify(player, "Auto-Claim ON", "Your daily gift is now claimed automatically when you join!", false)
	else
		notify(player, "Auto-Claim OFF", "Claim your daily gift manually from the Daily Gift menu.", false)
	end
end

-- Offline-safe: the streak is derived from the stored claim timestamp on the server clock,
-- so returning after a break keeps (or resets) the streak correctly without needing to be online.
local function tryAutoClaimDaily(player: Player)
	local profile = DataService.WaitForProfile(player, 15)
	if not profile then
		return
	end
	if not profile.DailyReward.AutoClaim then
		return
	end
	claimDailyReward(player, profile, true)
end

local function handleClaimPlaytimeReward(player: Player, milestoneIndex: unknown)
	if type(milestoneIndex) ~= "number" then
		return
	end

	local milestone = MonetizationConfig.PlaytimeMilestones[milestoneIndex]
	if not milestone then
		return
	end

	local claimed = claimedPlaytime[player]
	if claimed and claimed[milestone.Index] then
		notify(player, "Already Claimed", "You already claimed this playtime reward!", true)
		return
	end

	local joinClock = playerJoinClock[player] or os.clock()
	local sessionSeconds = os.clock() - joinClock
	if sessionSeconds < milestone.SecondsRequired then
		local remaining = math.ceil(milestone.SecondsRequired - sessionSeconds)
		notify(player, "Not Ready Yet", `Play {remaining}s longer to unlock this reward!`, true)
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	if not claimed then
		claimed = {}
		claimedPlaytime[player] = claimed
	end
	claimed[milestone.Index] = true

	if milestone.Coins > 0 then
		profile.Coins += milestone.Coins
	end
	if milestone.Gems > 0 then
		profile.Gems += milestone.Gems
	end
	if milestone.SuperLuckSeconds > 0 then
		local now = os.time()
		profile.ActiveBoosts.SuperLuck = math.max(now, profile.ActiveBoosts.SuperLuck) + milestone.SuperLuckSeconds
	end
	if milestone.TraitRerolls > 0 then
		profile.TraitRerollTokens += milestone.TraitRerolls
	end

	DataService.Replicate(player)
	notify(player, `Playtime Reward ({milestone.Label})`, milestone.RewardDescription, false)
end

local function trackPlayer(player: Player)
	playerJoinClock[player] = os.clock()
	claimedPlaytime[player] = {}
	player:SetAttribute("SessionJoinTime", os.time())
	task.spawn(tryAutoClaimDaily, player)
end

function MonetizationService.Init()
	if initialized then
		return
	end
	initialized = true

	MarketplaceService.ProcessReceipt = processReceipt

	Remotes.GetEvent("RequestRebirth").OnServerEvent:Connect(handleRebirth)
	Remotes.GetEvent("RequestClaimDailyReward").OnServerEvent:Connect(handleClaimDailyReward)
	Remotes.GetEvent("RequestToggleAutoClaimDaily").OnServerEvent:Connect(handleToggleAutoClaimDaily)
	Remotes.GetEvent("RequestClaimPlaytimeReward").OnServerEvent:Connect(handleClaimPlaytimeReward)

	for _, player in ipairs(Players:GetPlayers()) do
		trackPlayer(player)
	end
	Players.PlayerAdded:Connect(trackPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		playerJoinClock[player] = nil
		claimedPlaytime[player] = nil
	end)
end

return MonetizationService
