--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local UpgradeConfig = require(Shared:WaitForChild("UpgradeConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)

local REMOTE_COOLDOWN = 0.3

local UpgradeService = {}

local rateLimits: { [Player]: number } = {}
local initialized = false

local function notify(player: Player, title: string, message: string, isError: boolean)
	Remotes.GetEvent("Notification"):FireClient(player, title, message, isError)
end

local function toUpgradeId(value: string): Types.GemUpgradeId?
	for _, upgrade in ipairs(UpgradeConfig.Upgrades) do
		if upgrade.Id == value then
			return upgrade.Id
		end
	end
	return nil
end

local function handleRequestBuyUpgrade(player: Player, requestedId: unknown)
	local now = os.clock()
	if now - (rateLimits[player] or 0) < REMOTE_COOLDOWN then
		return
	end
	rateLimits[player] = now

	if type(requestedId) ~= "string" then
		return
	end

	local upgradeId = toUpgradeId(requestedId)
	if not upgradeId then
		return
	end

	local def = UpgradeConfig.GetUpgrade(upgradeId)
	if not def then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local currentLevel = profile.UpgradeLevels[upgradeId] or 0
	if currentLevel >= def.MaxLevel then
		notify(player, "Max Level", `{def.DisplayName} is already maxed!`, true)
		return
	end

	local cost = UpgradeConfig.GetCost(upgradeId, currentLevel)
	if profile.Gems < cost then
		notify(
			player,
			"Not Enough Gems",
			`Need {cost} Gems to buy {def.DisplayName} Lv.{currentLevel + 1}!`,
			true
		)
		return
	end

	profile.Gems -= cost
	profile.UpgradeLevels[upgradeId] = currentLevel + 1

	if upgradeId == "MaxEquip" then
		profile.MaxEquip += math.floor(def.ValuePerLevel)
	elseif upgradeId == "MaxInventory" then
		profile.MaxInventory += math.floor(def.ValuePerLevel)
	end

	DataService.Replicate(player)

	local effectText = if upgradeId == "MaxEquip"
		then `MaxEquip is now {profile.MaxEquip}`
		elseif upgradeId == "MaxInventory" then `Bag size is now {profile.MaxInventory}`
		elseif upgradeId == "ClickPower" then `Click damage x{string.format("%.2f", UpgradeConfig.GetClickMultiplier(currentLevel + 1))}`
		else `Walk speed is now {UpgradeConfig.GetWalkSpeed(currentLevel + 1)}`

	notify(player, "Upgrade Purchased!", `{def.DisplayName} Lv.{currentLevel + 1} — {effectText}`, false)
end

function UpgradeService.Init()
	if initialized then
		return
	end
	initialized = true

	Remotes.GetEvent("RequestBuyUpgrade").OnServerEvent:Connect(handleRequestBuyUpgrade)

	Players.PlayerRemoving:Connect(function(player: Player)
		rateLimits[player] = nil
	end)
end

return UpgradeService
