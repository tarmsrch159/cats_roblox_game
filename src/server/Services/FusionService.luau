--!strict

local HttpService = game:GetService("HttpService")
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

local MACHINE_NAME = "CatFusionMachine"
local MACHINE_SPAWN_POSITION = Vector3.new(-20, 0, -12)
local REMOTE_COOLDOWN = 0.3

local FusionService = {}

local rateLimits: { [Player]: number } = {}
local initialized = false

local function notify(player: Player, title: string, message: string, isError: boolean)
	Remotes.GetEvent("Notification"):FireClient(player, title, message, isError)
end

local function bindMachinePrompt(machine: Model)
	local primary = machine.PrimaryPart or machine:FindFirstChildWhichIsA("BasePart")
	if not primary then
		return
	end
	local prompt = primary:FindFirstChildOfClass("ProximityPrompt")
	if not prompt or prompt:GetAttribute("FusionPromptBound") then
		return
	end
	prompt:SetAttribute("FusionPromptBound", true)
	prompt.Triggered:Connect(function(player: Player)
		Remotes.GetEvent("OpenFusionMachine"):FireClient(player)
	end)
end

local function ensureFusionMachine(): Model
	local existing = Workspace:FindFirstChild(MACHINE_NAME)
	if existing and existing:IsA("Model") then
		bindMachinePrompt(existing)
		return existing
	end

	local model = ProceduralModelBuilder.BuildFusionMachineModel(MACHINE_SPAWN_POSITION)
	bindMachinePrompt(model)
	model.Parent = Workspace
	return model
end

local function handleFuseCats(player: Player, catId: unknown)
	local now = os.clock()
	if now - (rateLimits[player] or 0) < REMOTE_COOLDOWN then
		return
	end
	rateLimits[player] = now

	if type(catId) ~= "string" then
		return
	end

	local catDef = CatConfig.GetCat(catId)
	if not catDef then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local requiredCount = CatConfig.FUSION_REQUIRED_COUNT

	-- Collect all unlocked, non-Shiny duplicates of this CatId
	local candidates: { Types.CatInstance } = {}
	for _, cat in ipairs(profile.Inventory) do
		if cat.CatId == catId and not cat.IsShiny and not cat.Locked then
			table.insert(candidates, cat)
		end
	end

	if #candidates < requiredCount then
		notify(
			player,
			"Not Enough Cats",
			`Need {requiredCount} unlocked normal {catDef.DisplayName} to fuse!`,
			true
		)
		return
	end

	-- Prefer consuming unequipped, lowest-level cats first
	table.sort(candidates, function(a: Types.CatInstance, b: Types.CatInstance)
		local aEq = if InventoryService.IsEquipped(profile, a.UID) then 1 else 0
		local bEq = if InventoryService.IsEquipped(profile, b.UID) then 1 else 0
		if aEq ~= bEq then
			return aEq < bEq
		end
		return a.Level < b.Level
	end)

	local consumeSet: { [string]: boolean } = {}
	local highestLevel = 1
	local inheritedTrait: Types.TraitId? = nil

	for i = 1, requiredCount do
		local c = candidates[i]
		consumeSet[c.UID] = true
		if c.Level > highestLevel then
			highestLevel = c.Level
		end
		if c.Trait and not inheritedTrait then
			inheritedTrait = c.Trait
		end
	end

	-- Remove consumed cats from EquippedUIDs & Inventory
	for i = #profile.EquippedUIDs, 1, -1 do
		if consumeSet[profile.EquippedUIDs[i]] then
			table.remove(profile.EquippedUIDs, i)
		end
	end
	for i = #profile.Inventory, 1, -1 do
		if consumeSet[profile.Inventory[i].UID] then
			table.remove(profile.Inventory, i)
		end
	end

	-- Create the fused Shiny Cat (inherits the best level + fusion bonus levels)
	local fusedLevel = Formulas.GetFusedCatLevel(highestLevel)
	local fusedCat: Types.CatInstance = {
		UID = HttpService:GenerateGUID(false),
		CatId = catId,
		Level = fusedLevel,
		XP = 0,
		Trait = inheritedTrait,
		IsShiny = true,
		Locked = false,
	}
	Formulas.AddXPToCat(fusedCat, CatConfig.FUSION_XP_BONUS_PER_LEVEL * requiredCount)
	table.insert(profile.Inventory, fusedCat)
	profile.DiscoveredCats[catId] = true
	profile.DiscoveredShinyCats[catId] = true

	-- Auto-equip if there's an open slot
	if #profile.EquippedUIDs < profile.MaxEquip then
		table.insert(profile.EquippedUIDs, fusedCat.UID)
	end

	DataService.Replicate(player)

	local traitText = if inheritedTrait then CatConfig.GetTrait(inheritedTrait).DisplayName else "No Trait"
	notify(
		player,
		"Fusion Success!",
		`Fused {requiredCount}x {catDef.DisplayName} into ✨ SHINY Lv.{fusedCat.Level} {catDef.DisplayName} ({traitText})!`,
		false
	)

	if catDef.Rarity == "Mythic" or catDef.Rarity == "Secret" then
		Remotes.GetEvent("GlobalAnnouncement"):FireAllClients(
			`{player.Name} fused a ✨ SHINY {string.upper(catDef.Rarity)} {catDef.DisplayName}!`,
			7
		)
	end
end

function FusionService.Init()
	if initialized then
		return
	end
	initialized = true

	ensureFusionMachine()

	Remotes.GetEvent("RequestFuseCats").OnServerEvent:Connect(handleFuseCats)

	Players.PlayerRemoving:Connect(function(player: Player)
		rateLimits[player] = nil
	end)
end

return FusionService
