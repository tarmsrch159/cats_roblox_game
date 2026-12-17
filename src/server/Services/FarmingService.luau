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
local ZoneConfig = require(Shared:WaitForChild("ZoneConfig"))

local DataService = require(script.Parent.DataService)

type ZoneSettings = ZoneConfig.ZoneDefinition

type NodeTemplate = {
	NodeType: Types.FarmNodeType,
	DisplayName: string,
	Weight: number,
	BaseHP: number,
	BaseCoins: number,
	GemChance: number,
	Color: Color3,
	Size: Vector3,
	Shape: Enum.PartType,
}

type ActiveNode = {
	State: Types.FarmNodeState,
	Model: Model,
	PrimaryPart: BasePart,
	HPFill: Frame?,
	HPLabel: TextLabel?,
}

local ZONE_ORDER: { ZoneSettings } = ZoneConfig.Zones

local NODE_TEMPLATES: { NodeTemplate } = {
	{
		NodeType = "YarnBall",
		DisplayName = "Yarn Ball",
		Weight = 60,
		BaseHP = 25,
		BaseCoins = 12,
		GemChance = 0.05,
		Color = Color3.fromRGB(244, 114, 182),
		Size = Vector3.new(4, 4, 4),
		Shape = Enum.PartType.Ball,
	},
	{
		NodeType = "ScratchingPost",
		DisplayName = "Scratching Post",
		Weight = 32,
		BaseHP = 60,
		BaseCoins = 30,
		GemChance = 0.12,
		Color = Color3.fromRGB(180, 120, 70),
		Size = Vector3.new(3, 6, 3),
		Shape = Enum.PartType.Cylinder,
	},
	{
		NodeType = "GoldenMouse",
		DisplayName = "Golden Mouse",
		Weight = 8,
		BaseHP = 120,
		BaseCoins = 100,
		GemChance = 0.40,
		Color = Color3.fromRGB(250, 204, 21),
		Size = Vector3.new(3.2, 2.2, 4.2),
		Shape = Enum.PartType.Block,
	},
}

local COMBAT_LOOP_STEP = 0.15
local PET_TICK_NORMAL = 0.5
local PET_TICK_HYPER = 0.35
local AUTO_CLICK_INTERVAL_NORMAL = 0.5
local AUTO_CLICK_INTERVAL_HYPER = 0.15
local AUTO_CLICK_UNLOCK_SECONDS = 300
local MAX_PET_RANGE = 45
local MAX_PLAYER_CLICK_RANGE = 22
local REMOTE_COOLDOWN = 0.2
local CLICK_COOLDOWN = 0.12
local NODE_RESPAWN_DELAY = 2.0

local FarmingService = {}

local activeNodes: { [string]: ActiveNode } = {}
local playerTargets: { [Player]: string } = {}
local rateLimits: { [Player]: number } = {}
local clickRateLimits: { [Player]: number } = {}
local teleportRateLimits: { [Player]: number } = {}
local autoClickEnabled: { [Player]: boolean } = {}
local lastPetAttackTime: { [Player]: number } = {}
local lastAutoClickTime: { [Player]: number } = {}
local rng = Random.new()
local initialized = false

local zonesFolder: Folder
local farmNodesFolder: Folder

local function getZoneSettings(zoneId: string): ZoneSettings?
	return ZoneConfig.GetZone(zoneId)
end

local function hasUnlockedZone(profile: Types.PlayerProfile, zoneId: string): boolean
	for _, unlocked in ipairs(profile.UnlockedZones) do
		if unlocked == zoneId then
			return true
		end
	end
	return false
end

local function ensureWorldFolders()
	local existingZones = Workspace:FindFirstChild("Zones")
	if existingZones and existingZones:IsA("Folder") then
		zonesFolder = existingZones
	else
		local f = Instance.new("Folder")
		f.Name = "Zones"
		f.Parent = Workspace
		zonesFolder = f
	end

	local existingNodes = Workspace:FindFirstChild("FarmNodes")
	if existingNodes and existingNodes:IsA("Folder") then
		farmNodesFolder = existingNodes
	else
		local f = Instance.new("Folder")
		f.Name = "FarmNodes"
		f.Parent = Workspace
		farmNodesFolder = f
	end

	-- Create fallback zones if missing so the game runs out-of-the-box
	for _, zone in ipairs(ZONE_ORDER) do
		local zoneFolder = zonesFolder:FindFirstChild(zone.ZoneId)
		if not zoneFolder then
			local zf = Instance.new("Folder")
			zf.Name = zone.ZoneId
			zf.Parent = zonesFolder

			local spawnArea = Instance.new("Part")
			spawnArea.Name = "SpawnArea"
			spawnArea.Anchored = true
			spawnArea.CanCollide = false
			spawnArea.Transparency = 0.85
			spawnArea.Color = if zone.ZoneId == "Zone1_LivingRoom"
				then Color3.fromRGB(167, 243, 208)
				elseif zone.ZoneId == "Zone2_Backyard" then Color3.fromRGB(147, 197, 253)
				else Color3.fromRGB(216, 180, 254)
			spawnArea.Material = Enum.Material.SmoothPlastic
			spawnArea.Size = Vector3.new(56, 1, 56)
			spawnArea.Position = zone.FallbackOrigin + Vector3.new(0, 0.5, 0)
			spawnArea.Parent = zf

			if zone.DoorPrice > 0 then
				local door = Instance.new("Part")
				door.Name = "Door"
				door.Anchored = true
				door.CanCollide = true
				door.Transparency = 0.45
				door.Color = Color3.fromRGB(245, 158, 11)
				door.Material = Enum.Material.Neon
				door.Size = Vector3.new(56, 10, 2)
				door.Position = zone.FallbackOrigin + Vector3.new(0, 5, 30)
				door:SetAttribute("Price", zone.DoorPrice)
				door:SetAttribute("ZoneId", zone.ZoneId)
				door.Parent = zf

				local doorGui = Instance.new("BillboardGui")
				doorGui.Name = "DoorBillboard"
				doorGui.Size = UDim2.fromOffset(220, 64)
				doorGui.StudsOffset = Vector3.new(0, 2, 0)
				doorGui.AlwaysOnTop = true
				doorGui.MaxDistance = 55
				doorGui.Parent = door

				local doorLabel = Instance.new("TextLabel")
				doorLabel.Size = UDim2.fromScale(1, 1)
				doorLabel.BackgroundTransparency = 1
				doorLabel.Text = `🔒 {zone.DisplayName}\n{zone.DoorPrice} Coins (Press E)`
				doorLabel.TextColor3 = Color3.fromRGB(253, 224, 71)
				doorLabel.TextStrokeTransparency = 0.2
				doorLabel.Font = Enum.Font.GothamBlack
				doorLabel.TextScaled = true
				doorLabel.Parent = doorGui

				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = `Unlock {zone.DisplayName}`
				prompt.ObjectText = `{zone.DoorPrice} Coins`
				prompt.MaxActivationDistance = 14
				prompt.RequiresLineOfSight = false
				prompt.Parent = door

				prompt.Triggered:Connect(function(player: Player)
					FarmingService.TryUnlockZone(player, zone.ZoneId)
				end)
			end
		end
	end
end

local function pickRandomNodeTemplate(): NodeTemplate
	local totalWeight = 0
	for _, tmpl in ipairs(NODE_TEMPLATES) do
		totalWeight += tmpl.Weight
	end

	local roll = rng:NextNumber(0, totalWeight)
	local cumulative = 0
	for _, tmpl in ipairs(NODE_TEMPLATES) do
		cumulative += tmpl.Weight
		if roll <= cumulative then
			return tmpl
		end
	end

	return NODE_TEMPLATES[1]
end

local function getRandomPointInSpawnArea(spawnArea: BasePart): Vector3
	local size = spawnArea.Size
	local margin = 4
	local halfX = math.max(1, size.X * 0.5 - margin)
	local halfZ = math.max(1, size.Z * 0.5 - margin)
	local offset = Vector3.new(rng:NextNumber(-halfX, halfX), 0, rng:NextNumber(-halfZ, halfZ))
	local worldPos = spawnArea.CFrame:PointToWorldSpace(offset)
	return Vector3.new(worldPos.X, spawnArea.Position.Y + size.Y * 0.5, worldPos.Z)
end

local function updateNodeBillboard(node: ActiveNode)
	local ratio = math.clamp(node.State.CurrentHP / math.max(1, node.State.MaxHP), 0, 1)
	if node.HPFill then
		node.HPFill.Size = UDim2.fromScale(ratio, 1)
	end
	if node.HPLabel then
		node.HPLabel.Text = `{math.ceil(node.State.CurrentHP)} / {node.State.MaxHP}`
	end
	node.Model:SetAttribute("CurrentHP", node.State.CurrentHP)
end

local function spawnNodeInZone(zone: ZoneSettings)
	local zoneFolder = zonesFolder:FindFirstChild(zone.ZoneId)
	if not zoneFolder then
		return
	end

	local spawnArea = zoneFolder:FindFirstChild("SpawnArea")
	if not spawnArea or not spawnArea:IsA("BasePart") then
		return
	end

	local tmpl = pickRandomNodeTemplate()
	local uid = HttpService:GenerateGUID(false)
	local basePos = getRandomPointInSpawnArea(spawnArea)
	local centerPos = basePos + Vector3.new(0, tmpl.Size.Y * 0.5, 0)

	local maxHP = math.floor(tmpl.BaseHP * zone.HPMultiplier)
	local baseCoins = math.floor(tmpl.BaseCoins * zone.CoinMultiplier)

	local model, part = ProceduralModelBuilder.BuildFarmNodeModel(tmpl.NodeType, centerPos)
	model.Name = `{tmpl.NodeType}_{string.sub(uid, 1, 6)}`
	model:SetAttribute("UID", uid)
	model:SetAttribute("NodeType", tmpl.NodeType)
	model:SetAttribute("ZoneId", zone.ZoneId)
	model:SetAttribute("MaxHP", maxHP)
	model:SetAttribute("CurrentHP", maxHP)
	model:SetAttribute("BaseCoins", baseCoins)

	-- Billboard HP Bar
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HPBillboard"
	billboard.Size = UDim2.fromOffset(120, 38)
	billboard.StudsOffset = Vector3.new(0, tmpl.Size.Y * 0.5 + 1.8, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 70
	billboard.Parent = part

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(1, 0.5)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = tmpl.DisplayName
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.3
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.Parent = billboard

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.fromScale(1, 0.42)
	barBg.Position = UDim2.fromScale(0, 0.55)
	barBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	barBg.BorderSizePixel = 0
	barBg.Parent = billboard

	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 6)
	bgCorner.Parent = barBg

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = hpFill

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Text = `{maxHP} / {maxHP}`
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextStrokeTransparency = 0.4
	hpLabel.Font = Enum.Font.GothamBold
	hpLabel.TextScaled = true
	hpLabel.ZIndex = 2
	hpLabel.Parent = barBg

	model.Parent = farmNodesFolder

	local nodeState: Types.FarmNodeState = {
		UID = uid,
		NodeType = tmpl.NodeType,
		ZoneId = zone.ZoneId,
		Position = centerPos,
		MaxHP = maxHP,
		CurrentHP = maxHP,
		BaseCoins = baseCoins,
		GemChance = tmpl.GemChance,
	}

	activeNodes[uid] = {
		State = nodeState,
		Model = model,
		PrimaryPart = part,
		HPFill = hpFill,
		HPLabel = hpLabel,
	}
end

function FarmingService.TryUnlockZone(player: Player, zoneId: string): boolean
	local zone = getZoneSettings(zoneId)
	if not zone then
		return false
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return false
	end

	if hasUnlockedZone(profile, zoneId) then
		return true
	end

	if profile.Coins < zone.DoorPrice then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Zone Locked",
			`Need {zone.DoorPrice} Coins to unlock {zone.DisplayName}!`,
			true
		)
		return false
	end

	profile.Coins -= zone.DoorPrice
	table.insert(profile.UnlockedZones, zoneId)
	DataService.Replicate(player)

	Remotes.GetEvent("Notification"):FireClient(
		player,
		"Zone Unlocked!",
		`Welcome to {zone.DisplayName}!`,
		false
	)
	return true
end

local function clearPlayerTarget(player: Player)
	playerTargets[player] = nil
	player:SetAttribute("TargetNodeUID", nil)
end

local function setPlayerTarget(player: Player, nodeUID: string)
	playerTargets[player] = nodeUID
	player:SetAttribute("TargetNodeUID", nodeUID)
end

local function findNearestValidNode(player: Player, profile: Types.PlayerProfile, maxRange: number?): ActiveNode?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return nil
	end

	local bestNode: ActiveNode? = nil
	local bestDist = maxRange or MAX_PET_RANGE

	for _, node in pairs(activeNodes) do
		if node.State.CurrentHP > 0 and hasUnlockedZone(profile, node.State.ZoneId) then
			local dist = (root.Position - node.State.Position).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestNode = node
			end
		end
	end

	return bestNode
end

local function applyDamageToNode(
	player: Player,
	node: ActiveNode,
	damage: number,
	profile: Types.PlayerProfile
)
	if node.State.CurrentHP <= 0 or damage <= 0 then
		return
	end

	local nowUnix = os.time()
	node.State.CurrentHP = math.max(0, node.State.CurrentHP - damage)
	updateNodeBillboard(node)

	local nodeBroken = node.State.CurrentHP <= 0
	local coinsEarned = 0
	local gemsEarned = 0

	if nodeBroken then
		local isDoubleCoins = profile.ActiveBoosts.DoubleCoins > nowUnix
		local traitCoinBonus = Formulas.GetPlayerTraitCoinBonus(profile)
		coinsEarned = Formulas.GetFinalCoins(node.State.BaseCoins, profile.Rebirths, isDoubleCoins, traitCoinBonus)
		profile.Coins += coinsEarned

		if rng:NextNumber() <= node.State.GemChance then
			gemsEarned = rng:NextInteger(1, 3)
			profile.Gems += gemsEarned
		end

		-- Grant XP to all equipped cats (Levels 1-50)
		local xpGain = math.max(10, math.floor(node.State.BaseCoins * 0.8))
		local equippedCats = Formulas.GetEquippedCats(profile)
		for _, cat in ipairs(equippedCats) do
			local levelsGained = Formulas.AddXPToCat(cat, xpGain)
			if levelsGained > 0 then
				local catDef = CatConfig.GetCat(cat.CatId)
				local catName = if catDef then catDef.DisplayName else cat.CatId
				local levelText = if cat.Level >= CatConfig.MAX_CAT_LEVEL
					then `{catName} reached MAX Lv.{cat.Level}!`
					else `{catName} reached Lv.{cat.Level}!`
				Remotes.GetEvent("Notification"):FireClient(player, "Level Up!", levelText, false)
			end
		end

		DataService.Replicate(player)

		local brokenZone = getZoneSettings(node.State.ZoneId)
		local brokenUID = node.State.UID
		local brokenModel = node.Model

		activeNodes[brokenUID] = nil
		for p, targetUID in pairs(playerTargets) do
			if targetUID == brokenUID then
				clearPlayerTarget(p)
			end
		end

		brokenModel:Destroy()

		if brokenZone then
			task.delay(NODE_RESPAWN_DELAY, function()
				spawnNodeInZone(brokenZone)
			end)
		end
	end

	local popupData: Types.DamagePopupData = {
		NodeUID = node.State.UID,
		WorldPosition = node.State.Position,
		Damage = damage,
		CoinsEarned = coinsEarned,
		GemsEarned = gemsEarned,
		NodeBroken = nodeBroken,
	}
	Remotes.GetEvent("NodeDamaged"):FireClient(player, popupData)
end

local function handleRequestTargetNode(player: Player, nodeUID: unknown)
	local now = os.clock()
	if now - (rateLimits[player] or 0) < REMOTE_COOLDOWN then
		return
	end
	rateLimits[player] = now

	if nodeUID == nil then
		clearPlayerTarget(player)
		return
	end

	if type(nodeUID) ~= "string" then
		return
	end

	local node = activeNodes[nodeUID]
	if not node then
		clearPlayerTarget(player)
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	if not hasUnlockedZone(profile, node.State.ZoneId) then
		local zone = getZoneSettings(node.State.ZoneId)
		local zoneName = if zone then zone.DisplayName else node.State.ZoneId
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Zone Locked",
			`Unlock {zoneName} before farming here!`,
			true
		)
		return
	end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return
	end

	if (root.Position - node.State.Position).Magnitude > MAX_PET_RANGE then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Too Far",
			"Move closer to the target to attack it!",
			true
		)
		return
	end

	setPlayerTarget(player, nodeUID)
end

local function handlePlayerAttack(player: Player, optionalNodeUID: unknown)
	local now = os.clock()
	if now - (clickRateLimits[player] or 0) < CLICK_COOLDOWN then
		return
	end
	clickRateLimits[player] = now

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return
	end

	-- If player clicked directly on a node within pet range, command pets to target it
	if type(optionalNodeUID) == "string" then
		local candidate = activeNodes[optionalNodeUID]
		if
			candidate
			and candidate.State.CurrentHP > 0
			and hasUnlockedZone(profile, candidate.State.ZoneId)
			and (root.Position - candidate.State.Position).Magnitude <= MAX_PET_RANGE
		then
			setPlayerTarget(player, optionalNodeUID)
		end
	end

	-- Player's own click damage ONLY hits if the player is within MAX_PLAYER_CLICK_RANGE
	local clickTarget: ActiveNode? = nil
	local currentUID = playerTargets[player]
	local current = if currentUID then activeNodes[currentUID] else nil
	if
		current
		and current.State.CurrentHP > 0
		and (root.Position - current.State.Position).Magnitude <= MAX_PLAYER_CLICK_RANGE
	then
		clickTarget = current
	else
		local nearby = findNearestValidNode(player, profile, MAX_PLAYER_CLICK_RANGE)
		if nearby then
			clickTarget = nearby
			setPlayerTarget(player, nearby.State.UID)
		end
	end

	if not clickTarget then
		return
	end

	local clickDamage = Formulas.GetPlayerClickDamage(profile)
	applyDamageToNode(player, clickTarget, clickDamage, profile)
end

local function isAutoClickUnlocked(player: Player, profile: Types.PlayerProfile): (boolean, number)
	if profile.AutoClickUnlocked or profile.Rebirths >= 1 then
		return true, 0
	end

	local joinTime = player:GetAttribute("SessionJoinTime")
	local elapsed = if type(joinTime) == "number" then os.time() - joinTime else 0
	if elapsed >= AUTO_CLICK_UNLOCK_SECONDS then
		return true, 0
	end

	return false, math.max(1, AUTO_CLICK_UNLOCK_SECONDS - elapsed)
end

local function handleToggleAutoClick(player: Player)
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local unlocked, remaining = isAutoClickUnlocked(player, profile)
	if not unlocked then
		local mins = math.floor(remaining / 60)
		local secs = remaining % 60
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Auto-Click Locked",
			string.format("Unlock in %02d:%02d or Rebirth 1!", mins, secs),
			true
		)
		return
	end

	if not profile.AutoClickUnlocked then
		profile.AutoClickUnlocked = true
		DataService.Replicate(player)
	end

	local nextState = not (autoClickEnabled[player] == true)
	autoClickEnabled[player] = nextState
	player:SetAttribute("AutoClickEnabled", nextState)
end

local function handleRequestUnlockZone(player: Player, zoneId: unknown)
	if type(zoneId) ~= "string" then
		return
	end
	FarmingService.TryUnlockZone(player, zoneId)
end

local TELEPORT_COOLDOWN = 0.75

local function handleRequestTeleportZone(player: Player, zoneId: unknown)
	if type(zoneId) ~= "string" then
		return
	end

	local now = os.clock()
	if now - (teleportRateLimits[player] or 0) < TELEPORT_COOLDOWN then
		return
	end
	teleportRateLimits[player] = now

	local zone = getZoneSettings(zoneId)
	if not zone then
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	if not hasUnlockedZone(profile, zoneId) then
		Remotes.GetEvent("Notification"):FireClient(
			player,
			"Zone Locked",
			`Unlock {zone.DisplayName} before teleporting there!`,
			true
		)
		return
	end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return
	end

	local zoneFolder = zonesFolder:FindFirstChild(zoneId)
	local spawnArea = if zoneFolder then zoneFolder:FindFirstChild("SpawnArea") else nil
	local destination: Vector3
	if spawnArea and spawnArea:IsA("BasePart") then
		destination = spawnArea.Position + Vector3.new(0, spawnArea.Size.Y * 0.5 + 4, 0)
	else
		destination = zone.FallbackOrigin + Vector3.new(0, 5, 0)
	end

	clearPlayerTarget(player)
	root.CFrame = CFrame.new(destination)

	Remotes.GetEvent("Notification"):FireClient(
		player,
		"Teleported!",
		`Welcome to {zone.DisplayName}!`,
		false
	)
end

local function stepCombatTick()
	local nowClock = os.clock()
	local nowUnix = os.time()

	for _, player in ipairs(Players:GetPlayers()) do
		local profile = DataService.GetProfile(player)
		if not profile then
			continue
		end

		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not root or not root:IsA("BasePart") then
			clearPlayerTarget(player)
			continue
		end

		local isHyper = profile.ActiveBoosts.HyperSpeed > nowUnix
		local isAuto = autoClickEnabled[player] == true

		-- Validate or acquire target
		local nodeUID = playerTargets[player]
		local node = if nodeUID then activeNodes[nodeUID] else nil
		if not node or node.State.CurrentHP <= 0 or (root.Position - node.State.Position).Magnitude > MAX_PET_RANGE then
			if nodeUID then
				clearPlayerTarget(player)
				node = nil
			end
			if isAuto then
				node = findNearestValidNode(player, profile, MAX_PET_RANGE)
				if node then
					setPlayerTarget(player, node.State.UID)
				end
			end
		end

		if not node or node.State.CurrentHP <= 0 then
			continue
		end

		-- 1. Pet DPS tick (works within MAX_PET_RANGE)
		local petInterval = if isHyper then PET_TICK_HYPER else PET_TICK_NORMAL
		if nowClock - (lastPetAttackTime[player] or 0) >= petInterval then
			lastPetAttackTime[player] = nowClock
			local dps = Formulas.GetPlayerTotalDPS(profile)
			if dps > 0 then
				local petDamage = math.max(1, math.floor(dps * PET_TICK_NORMAL))
				applyDamageToNode(player, node, petDamage, profile)
			end
		end

		-- 2. Player Auto-Click tick (only when within MAX_PLAYER_CLICK_RANGE)
		if
			isAuto
			and node.State.CurrentHP > 0
			and (root.Position - node.State.Position).Magnitude <= MAX_PLAYER_CLICK_RANGE
		then
			local autoInterval = if isHyper then AUTO_CLICK_INTERVAL_HYPER else AUTO_CLICK_INTERVAL_NORMAL
			if nowClock - (lastAutoClickTime[player] or 0) >= autoInterval then
				lastAutoClickTime[player] = nowClock
				local clickDamage = Formulas.GetPlayerClickDamage(profile)
				applyDamageToNode(player, node, clickDamage, profile)
			end
		end
	end
end

function FarmingService.Init()
	if initialized then
		return
	end
	initialized = true

	ensureWorldFolders()

	for _, zone in ipairs(ZONE_ORDER) do
		for _ = 1, zone.MaxNodes do
			spawnNodeInZone(zone)
		end
	end

	Remotes.GetEvent("RequestTargetNode").OnServerEvent:Connect(handleRequestTargetNode)
	Remotes.GetEvent("RequestPlayerAttack").OnServerEvent:Connect(handlePlayerAttack)
	Remotes.GetEvent("RequestToggleAutoClick").OnServerEvent:Connect(handleToggleAutoClick)
	Remotes.GetEvent("RequestUnlockZone").OnServerEvent:Connect(handleRequestUnlockZone)
	Remotes.GetEvent("RequestTeleportZone").OnServerEvent:Connect(handleRequestTeleportZone)

	Players.PlayerRemoving:Connect(function(player: Player)
		playerTargets[player] = nil
		rateLimits[player] = nil
		clickRateLimits[player] = nil
		teleportRateLimits[player] = nil
		autoClickEnabled[player] = nil
		lastPetAttackTime[player] = nil
		lastAutoClickTime[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(COMBAT_LOOP_STEP)
			stepCombatTick()
		end
	end)
end

return FarmingService
