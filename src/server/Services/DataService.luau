--!strict

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DATASTORE_NAME = "CatSim_Prod_v1"
local AUTO_SAVE_INTERVAL = 120
local MAX_RETRIES = 3
local BASE_RETRY_DELAY = 1

local DataService = {}

local dataStore: DataStore? = nil
do
	local ok, storeOrErr = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		dataStore = storeOrErr
	else
		warn(`[DataService] Could not initialize DataStore '{DATASTORE_NAME}': {storeOrErr}`)
	end
end

local profiles: { [Player]: Types.PlayerProfile } = {}
local canSaveToStore: { [Player]: boolean } = {}
local savingPlayers: { [Player]: boolean } = {}
local initialized = false

local function createDefaultProfile(): Types.PlayerProfile
	local starterCatUID = HttpService:GenerateGUID(false)
	local starterCat: Types.CatInstance = {
		UID = starterCatUID,
		CatId = "OrangeTabby",
		Level = 1,
		XP = 0,
		Trait = nil,
		IsShiny = false,
		Locked = false,
	}

	return {
		DataVersion = 1,
		Coins = 500,
		Gems = 0,
		Rebirths = 0,
		MaxEquip = 3,
		MaxInventory = 50,
		TotalEggsHatched = 0,
		TraitRerollTokens = 0,
		AutoClickUnlocked = false,
		Inventory = { starterCat },
		EquippedUIDs = { starterCatUID },
		UnlockedZones = { "Zone1_LivingRoom" },
		UpgradeLevels = {
			MaxEquip = 0,
			MaxInventory = 0,
			ClickPower = 0,
			WalkSpeed = 0,
		},
		DiscoveredCats = { OrangeTabby = true },
		DiscoveredShinyCats = {},
		ClaimedIndexMilestones = {},
		ActiveBoosts = {
			SuperLuck = 0,
			DoubleCoins = 0,
			HyperSpeed = 0,
		},
		DailyReward = {
			LastClaimTime = 0,
			Streak = 0,
			AutoClaim = true,
			TotalClaims = 0,
		},
		ProcessedReceipts = {},
	}
end

local function deepCopy(tbl: { [any]: any }): { [any]: any }
	local copy: { [any]: any } = {}
	for k, v in pairs(tbl) do
		if type(v) == "table" then
			copy[k] = deepCopy(v)
		else
			copy[k] = v
		end
	end
	return copy
end

local function reconcileTable(target: { [any]: any }, template: { [any]: any })
	for key, defaultValue in pairs(template) do
		local currentValue = target[key]
		if currentValue == nil then
			if type(defaultValue) == "table" then
				target[key] = deepCopy(defaultValue)
			else
				target[key] = defaultValue
			end
		elseif type(defaultValue) == "table" and type(currentValue) == "table" then
			-- Only recurse into dictionary templates (skip array templates like Inventory/EquippedUIDs)
			if #defaultValue == 0 and next(defaultValue) ~= nil then
				reconcileTable(currentValue, defaultValue)
			end
		end
	end
end

local function reconcileProfile(rawData: any): Types.PlayerProfile
	local defaultProfile = createDefaultProfile()
	if type(rawData) ~= "table" then
		return defaultProfile
	end

	local profile = deepCopy(rawData)
	reconcileTable(profile, defaultProfile :: { [any]: any })

	local typedProfile = (profile :: any) :: Types.PlayerProfile
	for _, cat in ipairs(typedProfile.Inventory) do
		typedProfile.DiscoveredCats[cat.CatId] = true
		if cat.IsShiny then
			typedProfile.DiscoveredShinyCats[cat.CatId] = true
		end
	end
	return typedProfile
end

local function getStoreKey(userId: number): string
	return `Player_{userId}`
end

local function retryWithBackoff<T>(operationName: string, fn: () -> T): (boolean, T?)
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end

		local errStr = tostring(result)
		if RunService:IsStudio() and string.find(errStr, "StudioAccessToApisNotAllowed", 1, true) then
			return false, nil
		end

		warn(`[DataService] {operationName} failed (attempt {attempt}/{MAX_RETRIES}): {result}`)
		if attempt < MAX_RETRIES then
			task.wait(BASE_RETRY_DELAY * (2 ^ (attempt - 1)))
		end
	end
	return false, nil
end

local function setupLeaderstats(player: Player, profile: Types.PlayerProfile)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		local folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
		leaderstats = folder
	end

	local function ensureStat(name: string, value: number)
		local existing = (leaderstats :: Folder):FindFirstChild(name)
		if existing and existing:IsA("IntValue") then
			existing.Value = math.floor(value)
		else
			local intVal = Instance.new("IntValue")
			intVal.Name = name
			intVal.Value = math.floor(value)
			intVal.Parent = leaderstats
		end
	end

	ensureStat("Coins", profile.Coins)
	ensureStat("Gems", profile.Gems)
	ensureStat("Rebirths", profile.Rebirths)
end

local function updateLeaderstats(player: Player, profile: Types.PlayerProfile)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end

	local coins = leaderstats:FindFirstChild("Coins")
	if coins and coins:IsA("IntValue") then
		coins.Value = math.floor(profile.Coins)
	end

	local gems = leaderstats:FindFirstChild("Gems")
	if gems and gems:IsA("IntValue") then
		gems.Value = math.floor(profile.Gems)
	end

	local rebirths = leaderstats:FindFirstChild("Rebirths")
	if rebirths and rebirths:IsA("IntValue") then
		rebirths.Value = math.floor(profile.Rebirths)
	end
end

function DataService.Replicate(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end

	updateLeaderstats(player, profile)

	local equippedCats = Formulas.GetEquippedCats(profile)
	local publicEquipped = {}
	for _, cat in ipairs(equippedCats) do
		table.insert(publicEquipped, {
			UID = cat.UID,
			CatId = cat.CatId,
			Level = cat.Level,
			IsShiny = cat.IsShiny,
			Trait = cat.Trait,
		})
	end
	player:SetAttribute("EquippedCatsJSON", HttpService:JSONEncode(publicEquipped))

	Remotes.GetEvent("DataUpdated"):FireClient(player, profile)
end

function DataService.GetProfile(player: Player): Types.PlayerProfile?
	return profiles[player]
end

function DataService.WaitForProfile(player: Player, timeoutSeconds: number?): Types.PlayerProfile?
	local deadline = os.clock() + (timeoutSeconds or 10)
	while player.Parent == Players and os.clock() < deadline do
		local profile = profiles[player]
		if profile then
			return profile
		end
		task.wait(0.1)
	end
	return profiles[player]
end

function DataService.AddCoins(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount <= 0 then
		return false
	end

	profile.Coins += math.floor(amount)
	DataService.Replicate(player)
	return true
end

function DataService.SpendCoins(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount < 0 or profile.Coins < amount then
		return false
	end

	profile.Coins -= math.floor(amount)
	DataService.Replicate(player)
	return true
end

function DataService.AddGems(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount <= 0 then
		return false
	end

	profile.Gems += math.floor(amount)
	DataService.Replicate(player)
	return true
end

function DataService.SpendGems(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount < 0 or profile.Gems < amount then
		return false
	end

	profile.Gems -= math.floor(amount)
	DataService.Replicate(player)
	return true
end

function DataService.SavePlayer(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end

	if not canSaveToStore[player] then
		return false
	end

	local store = dataStore
	if not store then
		return false
	end

	if savingPlayers[player] then
		return false
	end
	savingPlayers[player] = true

	local snapshot = deepCopy(profile :: { [any]: any })
	local key = getStoreKey(player.UserId)

	local ok = retryWithBackoff(`UpdateAsync({key})`, function()
		return store:UpdateAsync(key, function(_oldData)
			return snapshot
		end)
	end)

	savingPlayers[player] = nil
	return ok
end

local function loadPlayer(player: Player)
	local store = dataStore
	local loadedData: any = nil
	local loadSucceeded = false

	if store then
		local ok, result = retryWithBackoff(`GetAsync({getStoreKey(player.UserId)})`, function()
			return store:GetAsync(getStoreKey(player.UserId))
		end)
		if ok then
			loadedData = result
			loadSucceeded = true
		elseif RunService:IsStudio() then
			warn(`[DataService] Using temporary in-memory profile in Studio for {player.Name}`)
		else
			player:Kick("Failed to load your save data. Please rejoin to prevent data loss.")
			return
		end
	elseif RunService:IsStudio() then
		warn(`[DataService] DataStore unavailable in Studio; using temporary profile for {player.Name}`)
	end

	-- Player may have left while GetAsync was yielding
	if player.Parent ~= Players then
		return
	end

	local profile = reconcileProfile(loadedData)
	profiles[player] = profile
	canSaveToStore[player] = loadSucceeded

	setupLeaderstats(player, profile)
	DataService.Replicate(player)
end

local function onPlayerRemoving(player: Player)
	DataService.SavePlayer(player)
	profiles[player] = nil
	canSaveToStore[player] = nil
	savingPlayers[player] = nil
end

function DataService.Init()
	if initialized then
		return
	end
	initialized = true

	Remotes.GetFunction("GetInitialProfile").OnServerInvoke = function(player: Player): Types.PlayerProfile?
		return DataService.WaitForProfile(player, 10)
	end

	Players.PlayerAdded:Connect(loadPlayer)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayer, player)
	end

	-- Periodic auto-save loop
	task.spawn(function()
		while true do
			task.wait(AUTO_SAVE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				if profiles[player] then
					task.spawn(DataService.SavePlayer, player)
				end
			end
		end
	end)

	game:BindToClose(function()
		local activeThreads = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if profiles[player] and canSaveToStore[player] then
				activeThreads += 1
				task.spawn(function()
					DataService.SavePlayer(player)
					activeThreads -= 1
				end)
			end
		end

		local deadline = os.clock() + 15
		while activeThreads > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
