--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local CatConfig = require(Shared:WaitForChild("CatConfig"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local ProceduralModelBuilder = require(Shared:WaitForChild("ProceduralModelBuilder"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local MAX_HATCH_DISTANCE = 25
local REMOTE_COOLDOWN = 0.25

local DEFAULT_EGG_POSITIONS: { [string]: Vector3 } = {
	BasicEgg = Vector3.new(-12, 0, -12),
	RoyalEgg = Vector3.new(0, 0, -12),
	ExclusiveRobuxEgg = Vector3.new(12, 0, -12),
}

local EggService = {}

local rateLimits: { [Player]: number } = {}
local rng = Random.new()
local initialized = false
local eggsFolder: Folder

local function getTotalLuckForProfile(profile: Types.PlayerProfile): number
	local now = os.time()
	local isSuperLuck = profile.ActiveBoosts.SuperLuck > now
	local serverLuckExpiry = Workspace:GetAttribute("ServerLuckExpiry")
	local isServerLuck = type(serverLuckExpiry) == "number" and serverLuckExpiry > now
	local equippedLuckBonus = Formulas.GetPlayerEquippedLuckBonus(profile)
	local indexLuckBonus = Formulas.GetProfileIndexLuckBonus(profile)
	return Formulas.GetTotalLuckMultiplier(isSuperLuck, isServerLuck, equippedLuckBonus + indexLuckBonus)
end

local function createEggBillboard(eggModel: Model, eggDef: Types.EggDefinition)
	local primary = eggModel.PrimaryPart
	if not primary then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "EggBillboard"
	billboard.Size = UDim2.fromOffset(170, 56)
	billboard.StudsOffset = Vector3.new(0, 4.2, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 45
	billboard.Parent = primary

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.55, 0)
	title.BackgroundTransparency = 1
	title.Text = eggDef.DisplayName
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.Parent = billboard

	local costLabel = Instance.new("TextLabel")
	costLabel.Size = UDim2.new(1, 0, 0.45, 0)
	costLabel.Position = UDim2.new(0, 0, 0.55, 0)
	costLabel.BackgroundTransparency = 1
	costLabel.Text = `{eggDef.Cost} {eggDef.Currency}`
	costLabel.TextColor3 = if eggDef.Currency == "Robux"
		then Color3.fromRGB(56, 189, 248)
		else Color3.fromRGB(250, 204, 21)
	costLabel.TextStrokeTransparency = 0.25
	costLabel.Font = Enum.Font.GothamBold
	costLabel.TextScaled = true
	costLabel.Parent = billboard
end

local function setupEggPrompt(eggModel: Model, eggDef: Types.EggDefinition)
	local primary = eggModel.PrimaryPart or eggModel:FindFirstChildWhichIsA("BasePart")
	if not primary then
		return
	end

	local existingPrompt = primary:FindFirstChildOfClass("ProximityPrompt")
	local prompt = existingPrompt or Instance.new("ProximityPrompt")
	prompt.ActionText = `Hatch {eggDef.DisplayName}`
	prompt.ObjectText = `{eggDef.Cost} {eggDef.Currency}`
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 15
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Enabled = true
	prompt.Parent = primary

	if not existingPrompt then
		prompt.Triggered:Connect(function(player: Player)
			EggService.TryHatchEgg(player, eggDef.Id, false)
		end)
	end
end

local function ensureEggCapsules()
	local existing = Workspace:FindFirstChild("Eggs")
	if existing and existing:IsA("Folder") then
		eggsFolder = existing
	else
		local folder = Instance.new("Folder")
		folder.Name = "Eggs"
		folder.Parent = Workspace
		eggsFolder = folder
	end

	for eggId, eggDef in pairs(CatConfig.Eggs) do
		local existingEgg = eggsFolder:FindFirstChild(eggId)
		local eggModel: Model
		if existingEgg and existingEgg:IsA("Model") then
			eggModel = existingEgg
		else
			eggModel = ProceduralModelBuilder.BuildEggModel(eggId, true)
			local spawnPos = DEFAULT_EGG_POSITIONS[eggId] or Vector3.new(0, 0, -12)
			local currentPivot = eggModel:GetPivot()
			local pedestal = eggModel:FindFirstChild("Pedestal")
			local yOffset = if pedestal and pedestal:IsA("BasePart")
				then currentPivot.Position.Y
				else 3.3
			eggModel:PivotTo(CFrame.new(spawnPos + Vector3.new(0, yOffset, 0)))
			eggModel.Parent = eggsFolder
			createEggBillboard(eggModel, eggDef)
		end

		eggModel:SetAttribute("EggId", eggId)
		setupEggPrompt(eggModel, eggDef)
	end
end

local function isPlayerNearEgg(player: Player, eggId: string): boolean
	local eggModel = eggsFolder:FindFirstChild(eggId)
	if not eggModel then
		return false
	end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return false
	end

	local eggPos = if eggModel:IsA("Model")
		then eggModel:GetPivot().Position
		elseif eggModel:IsA("BasePart") then eggModel.Position
		else nil
	if not eggPos then
		return false
	end

	return (root.Position - eggPos).Magnitude <= MAX_HATCH_DISTANCE
end

function EggService.ExecuteHatch(player: Player, eggId: string, bypassLimit: boolean): Types.HatchResult?
	local eggDef = CatConfig.GetEgg(eggId)
	if not eggDef then
		return nil
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return nil
	end

	local totalLuck = getTotalLuckForProfile(profile)
	local rolledCatId = Formulas.RollEgg(eggDef, totalLuck, rng)
	local isShiny = rng:NextNumber() <= CatConfig.SHINY_CHANCE
	local isNew = not profile.DiscoveredCats[rolledCatId]

	local addedCat = InventoryService.AddCat(player, rolledCatId, isShiny, nil, bypassLimit)
	if not addedCat then
		return nil
	end

	profile.TotalEggsHatched += 1
	DataService.Replicate(player)

	local catDef = CatConfig.GetCat(rolledCatId)
	if catDef and (catDef.Rarity == "Mythic" or catDef.Rarity == "Secret") then
		local shinyPrefix = if isShiny then "SHINY " else ""
		Remotes.GetEvent("GlobalAnnouncement"):FireAllClients(
			`{player.Name} hatched a {shinyPrefix}{string.upper(catDef.Rarity)} {catDef.DisplayName}!`,
			7
		)
	end

	local hatchResult: Types.HatchResult = {
		Cat = addedCat,
		EggId = eggId,
		IsNew = isNew,
	}

	Remotes.GetEvent("HatchResult"):FireClient(player, hatchResult)
	return hatchResult
end

function EggService.TryHatchEgg(player: Player, eggId: string, skipDistanceCheck: boolean?): boolean
	local now = os.clock()
	if now - (rateLimits[player] or 0) < REMOTE_COOLDOWN then
		return false
	end
	rateLimits[player] = now

	local eggDef = CatConfig.GetEgg(eggId)
	if not eggDef then
		return false
	end

	if eggDef.Currency == "Robux" then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Robux Exclusive Egg",
			"Purchase Exclusive Galaxy Egg from the Shop!",
			false
		)
		return false
	end

	if not skipDistanceCheck and not isPlayerNearEgg(player, eggId) then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Too Far",
			`Walk closer to {eggDef.DisplayName} to hatch it!`,
			true
		)
		return false
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return false
	end

	if #profile.Inventory >= profile.MaxInventory then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Inventory Full",
			"Sell or delete some cats before hatching more!",
			true
		)
		return false
	end

	if eggDef.Currency == "Coins" then
		if not DataService.SpendCoins(player, eggDef.Cost) then
			Remotes.GetEvent("Notification"):FireClient(
				player,
				"Not Enough Coins",
				`Need {eggDef.Cost} Coins to hatch {eggDef.DisplayName}!`,
				true
			)
			return false
		end
	elseif eggDef.Currency == "Gems" then
		if not DataService.SpendGems(player, eggDef.Cost) then
			Remotes.GetEvent("Notification"):FireClient(
				player,
				"Not Enough Gems",
				`Need {eggDef.Cost} Gems to hatch {eggDef.DisplayName}!`,
				true
			)
			return false
		end
	end

	local result = EggService.ExecuteHatch(player, eggId, false)
	return result ~= nil
end

function EggService.Init()
	if initialized then
		return
	end
	initialized = true

	ensureEggCapsules()

	Remotes.GetEvent("RequestHatchEgg").OnServerEvent:Connect(function(player: Player, eggId: unknown)
		if type(eggId) ~= "string" then
			return
		end
		EggService.TryHatchEgg(player, eggId, false)
	end)

	Remotes.GetFunction("GetEggProbabilities").OnServerInvoke = function(player: Player, eggId: unknown)
		if type(eggId) ~= "string" then
			return { TotalLuck = 1.0, Entries = {} }
		end
		local eggDef = CatConfig.GetEgg(eggId)
		if not eggDef then
			return { TotalLuck = 1.0, Entries = {} }
		end
		local profile = DataService.GetProfile(player)
		local totalLuck = if profile then getTotalLuckForProfile(profile) else 1.0
		return {
			TotalLuck = totalLuck,
			Entries = Formulas.GetNormalizedEggWeights(eggDef, totalLuck),
		}
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		rateLimits[player] = nil
	end)
end

return EggService
