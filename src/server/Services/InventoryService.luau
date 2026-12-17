--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local CatConfig = require(Shared:WaitForChild("CatConfig"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)

local REMOTE_COOLDOWN = 0.2
local GEM_REROLL_COST = 50

local InventoryService = {}

local rateLimits: { [Player]: { [string]: number } } = {}
local initialized = false

local function checkRateLimit(player: Player, actionName: string): boolean
	local playerLimits = rateLimits[player]
	if not playerLimits then
		playerLimits = {}
		rateLimits[player] = playerLimits
	end

	local now = os.clock()
	local lastTime = playerLimits[actionName] or 0
	if now - lastTime < REMOTE_COOLDOWN then
		return false
	end

	playerLimits[actionName] = now
	return true
end

local function notifyPlayer(player: Player, title: string, message: string, isError: boolean)
	Remotes.GetEvent("Notification"):FireClient(player, title, message, isError)
end

function InventoryService.FindCatByUID(
	profile: Types.PlayerProfile,
	catUID: string
): (Types.CatInstance?, number?)
	for index, cat in ipairs(profile.Inventory) do
		if cat.UID == catUID then
			return cat, index
		end
	end
	return nil, nil
end

function InventoryService.IsEquipped(profile: Types.PlayerProfile, catUID: string): number?
	for index, uid in ipairs(profile.EquippedUIDs) do
		if uid == catUID then
			return index
		end
	end
	return nil
end

function InventoryService.AddCat(
	player: Player,
	catId: string,
	isShiny: boolean?,
	trait: Types.TraitId?,
	bypassLimit: boolean?
): Types.CatInstance?
	local profile = DataService.GetProfile(player)
	if not profile then
		return nil
	end

	local catDef = CatConfig.GetCat(catId)
	if not catDef then
		return nil
	end

	if not bypassLimit and #profile.Inventory >= profile.MaxInventory then
		notifyPlayer(player, "Inventory Full", "Delete or sell some cats to make room!", true)
		return nil
	end

	local newCat: Types.CatInstance = {
		UID = HttpService:GenerateGUID(false),
		CatId = catId,
		Level = 1,
		XP = 0,
		Trait = trait,
		IsShiny = if isShiny then true else false,
		Locked = false,
	}

	table.insert(profile.Inventory, newCat)
	profile.DiscoveredCats[catId] = true
	if newCat.IsShiny then
		profile.DiscoveredShinyCats[catId] = true
	end
	DataService.Replicate(player)
	return newCat
end

local function handleEquipCat(player: Player, catUID: unknown)
	if not checkRateLimit(player, "RequestEquipCat") then
		return
	end
	if type(catUID) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local cat = InventoryService.FindCatByUID(profile, catUID)
	if not cat then
		return
	end

	if InventoryService.IsEquipped(profile, catUID) then
		return
	end

	if #profile.EquippedUIDs >= profile.MaxEquip then
		notifyPlayer(player, "Equip Limit Reached", `You can only equip {profile.MaxEquip} cats!`, true)
		return
	end

	table.insert(profile.EquippedUIDs, catUID)
	DataService.Replicate(player)
end

local function handleUnequipCat(player: Player, catUID: unknown)
	if not checkRateLimit(player, "RequestUnequipCat") then
		return
	end
	if type(catUID) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local equippedIndex = InventoryService.IsEquipped(profile, catUID)
	if not equippedIndex then
		return
	end

	table.remove(profile.EquippedUIDs, equippedIndex)
	DataService.Replicate(player)
end

local function handleToggleLockCat(player: Player, catUID: unknown)
	if not checkRateLimit(player, "RequestToggleLockCat") then
		return
	end
	if type(catUID) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local cat = InventoryService.FindCatByUID(profile, catUID)
	if not cat then
		return
	end

	cat.Locked = not cat.Locked
	DataService.Replicate(player)
end

local function handleDeleteCat(player: Player, catUID: unknown)
	if not checkRateLimit(player, "RequestDeleteCat") then
		return
	end
	if type(catUID) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local cat, invIndex = InventoryService.FindCatByUID(profile, catUID)
	if not cat or not invIndex then
		return
	end

	if cat.Locked then
		notifyPlayer(player, "Cat Locked", "Unlock this cat before selling or deleting it.", true)
		return
	end

	local equippedIndex = InventoryService.IsEquipped(profile, catUID)
	if equippedIndex then
		table.remove(profile.EquippedUIDs, equippedIndex)
	end

	table.remove(profile.Inventory, invIndex)

	local catDef = CatConfig.GetCat(cat.CatId)
	local basePower = if catDef then catDef.BasePower else 1
	local shinyMult = if cat.IsShiny then CatConfig.SHINY_POWER_MULTIPLIER else 1
	local sellValue = math.max(10, math.floor(basePower * 5 * shinyMult))
	profile.Coins += sellValue

	DataService.Replicate(player)
	notifyPlayer(player, "Cat Sold", `Sold for +{sellValue} Coins!`, false)
end

local function handleTraitReroll(player: Player, catUID: unknown)
	if not checkRateLimit(player, "RequestTraitReroll") then
		return
	end
	if type(catUID) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local cat = InventoryService.FindCatByUID(profile, catUID)
	if not cat then
		return
	end

	if profile.TraitRerollTokens >= 1 then
		profile.TraitRerollTokens -= 1
	elseif profile.Gems >= GEM_REROLL_COST then
		profile.Gems -= GEM_REROLL_COST
	else
		notifyPlayer(
			player,
			"Cannot Reroll",
			`Need 1 Trait Reroll Token or {GEM_REROLL_COST} Gems!`,
			true
		)
		return
	end

	local newTrait = Formulas.RollTrait()
	if newTrait == cat.Trait then
		newTrait = Formulas.RollTrait()
	end

	cat.Trait = newTrait
	local traitInfo = CatConfig.GetTrait(newTrait)
	DataService.Replicate(player)
	notifyPlayer(
		player,
		"Trait Rerolled!",
		`Rolled {traitInfo.DisplayName} ({traitInfo.Description})`,
		false
	)
end

local function countDiscovered(map: { [string]: boolean }): number
	local count = 0
	for catId in pairs(CatConfig.Cats) do
		if map[catId] then
			count += 1
		end
	end
	return count
end

local function handleClaimIndexMilestone(player: Player, milestoneId: unknown)
	if not checkRateLimit(player, "RequestClaimIndexMilestone") then
		return
	end
	if type(milestoneId) ~= "string" then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	if profile.ClaimedIndexMilestones[milestoneId] then
		notifyPlayer(player, "Already Claimed", "You already claimed this Index reward!", true)
		return
	end

	local targetMilestone: Types.IndexMilestone? = nil
	for _, milestone in ipairs(CatConfig.IndexMilestones) do
		if milestone.Id == milestoneId then
			targetMilestone = milestone
			break
		end
	end
	if not targetMilestone then
		return
	end

	local discoveredCount = if targetMilestone.IsShiny
		then countDiscovered(profile.DiscoveredShinyCats)
		else countDiscovered(profile.DiscoveredCats)

	if discoveredCount < targetMilestone.RequiredCount then
		notifyPlayer(
			player,
			"Not Unlocked Yet",
			`Discover {targetMilestone.RequiredCount} {if targetMilestone.IsShiny then "Shiny " else ""}cats first!`,
			true
		)
		return
	end

	profile.ClaimedIndexMilestones[milestoneId] = true
	if targetMilestone.BonusEquip > 0 then
		profile.MaxEquip += targetMilestone.BonusEquip
	end

	DataService.Replicate(player)
	notifyPlayer(
		player,
		"Index Reward Claimed!",
		`Unlocked: {targetMilestone.RewardText}!`,
		false
	)
end

function InventoryService.Init()
	if initialized then
		return
	end
	initialized = true

	Remotes.GetEvent("RequestEquipCat").OnServerEvent:Connect(handleEquipCat)
	Remotes.GetEvent("RequestUnequipCat").OnServerEvent:Connect(handleUnequipCat)
	Remotes.GetEvent("RequestToggleLockCat").OnServerEvent:Connect(handleToggleLockCat)
	Remotes.GetEvent("RequestDeleteCat").OnServerEvent:Connect(handleDeleteCat)
	Remotes.GetEvent("RequestTraitReroll").OnServerEvent:Connect(handleTraitReroll)
	Remotes.GetEvent("RequestClaimIndexMilestone").OnServerEvent:Connect(handleClaimIndexMilestone)

	Players.PlayerRemoving:Connect(function(player: Player)
		rateLimits[player] = nil
	end)
end

return InventoryService
