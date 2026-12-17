--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local CatConfig = require(Shared:WaitForChild("CatConfig"))
local ProceduralModelBuilder = require(Shared:WaitForChild("ProceduralModelBuilder"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SoundController = require(script.Parent.SoundController)

type PublicCatData = {
	UID: string,
	CatId: string,
	Level: number?,
	IsShiny: boolean,
	Trait: Types.TraitId?,
}

type RenderedPet = {
	UID: string,
	CatId: string,
	IsShiny: boolean,
	AttackInterval: number,
	Model: Model,
	PrimaryPart: BasePart,
	AlignPos: AlignPosition,
	AlignOri: AlignOrientation,
	SlashEmitter: ParticleEmitter?,
	LastAttackTime: number,
}

local PetRenderController = {}

local renderedPetsByPlayer: { [Player]: { RenderedPet } } = {}
local petsContainer: Folder
local guideBeam: Beam? = nil
local guideTargetAttachment: Attachment? = nil
local guideSourceAttachment: Attachment? = nil
local initialized = false

local function ensurePetsContainer(): Folder
	local existing = Workspace:FindFirstChild("ClientPets")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientPets"
	folder.Parent = Workspace
	return folder
end

local function buildPetModel(catData: PublicCatData): (Model, BasePart, ParticleEmitter?)
	local finalModel = ProceduralModelBuilder.BuildCatModel(catData.CatId, catData.IsShiny, true, false, catData.Level)
	local primary = finalModel.PrimaryPart or finalModel:FindFirstChildWhichIsA("BasePart")
	assert(primary, `Cat model '{catData.CatId}' has no BasePart`)
	finalModel.PrimaryPart = primary

	local slashEmitter = Instance.new("ParticleEmitter")
	slashEmitter.Name = "PawSlash"
	slashEmitter.Rate = 0
	slashEmitter.Lifetime = NumberRange.new(0.2, 0.35)
	slashEmitter.Speed = NumberRange.new(4, 7)
	slashEmitter.Size = NumberSequence.new(0.4, 0)
	slashEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(250, 204, 21))
	slashEmitter.SpreadAngle = Vector2.new(60, 60)
	slashEmitter.Parent = primary

	return finalModel, primary, slashEmitter
end

local function clearPlayerPets(player: Player)
	local existing = renderedPetsByPlayer[player]
	if existing then
		for _, pet in ipairs(existing) do
			pet.Model:Destroy()
		end
	end
	renderedPetsByPlayer[player] = nil
end

local function rebuildPlayerPets(player: Player)
	clearPlayerPets(player)

	local rawJson = player:GetAttribute("EquippedCatsJSON")
	if type(rawJson) ~= "string" or rawJson == "" then
		return
	end

	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(rawJson)
	end)
	if not ok or type(decoded) ~= "table" then
		return
	end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local startPos = if root and root:IsA("BasePart") then root.Position else Vector3.new(0, 5, 0)

	local list: { RenderedPet } = {}
	for index, item in ipairs(decoded :: { PublicCatData }) do
		local catDef = CatConfig.GetCat(item.CatId)
		local baseInterval = if catDef then catDef.AttackInterval else 1.0
		local speedMult = 1.0
		if item.Trait then
			local traitInfo = CatConfig.GetTrait(item.Trait)
			if traitInfo then
				speedMult = traitInfo.AttackSpeedMultiplier
			end
		end

		local model, primary, slashEmitter = buildPetModel(item)
		model:PivotTo(CFrame.new(startPos + Vector3.new(index * 2, 1, 3)))

		local attachment = Instance.new("Attachment")
		attachment.Name = "PetRootAttachment"
		attachment.Parent = primary

		local alignPos = Instance.new("AlignPosition")
		alignPos.Mode = Enum.PositionAlignmentMode.OneAttachment
		alignPos.Attachment0 = attachment
		alignPos.MaxForce = 50000
		alignPos.Responsiveness = 18
		alignPos.Position = primary.Position
		alignPos.Parent = primary

		local alignOri = Instance.new("AlignOrientation")
		alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
		alignOri.Attachment0 = attachment
		alignOri.MaxTorque = 50000
		alignOri.Responsiveness = 18
		alignOri.CFrame = primary.CFrame
		alignOri.Parent = primary

		model.Parent = petsContainer

		table.insert(list, {
			UID = item.UID,
			CatId = item.CatId,
			IsShiny = item.IsShiny,
			AttackInterval = baseInterval / math.max(0.1, speedMult),
			Model = model,
			PrimaryPart = primary,
			AlignPos = alignPos,
			AlignOri = alignOri,
			SlashEmitter = slashEmitter,
			LastAttackTime = 0,
		})
	end

	renderedPetsByPlayer[player] = list
end

local function findFarmNodeByUID(nodeUID: string): Model?
	local farmNodes = Workspace:FindFirstChild("FarmNodes")
	if not farmNodes then
		return nil
	end
	for _, child in ipairs(farmNodes:GetChildren()) do
		if child:IsA("Model") and child:GetAttribute("UID") == nodeUID then
			return child
		end
	end
	return nil
end

local function flashHitNode(nodeUID: string)
	local nodeModel = findFarmNodeByUID(nodeUID)
	if not nodeModel then
		return
	end

	local existing = nodeModel:FindFirstChild("HitHighlight")
	if existing then
		existing:Destroy()
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "HitHighlight"
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.3
	highlight.OutlineColor = Color3.fromRGB(250, 204, 21)
	highlight.OutlineTransparency = 0.1
	highlight.Parent = nodeModel

	local fade = TweenService:Create(
		highlight,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ FillTransparency = 1, OutlineTransparency = 1 }
	)
	fade:Play()
	fade.Completed:Connect(function()
		highlight:Destroy()
	end)
end

local function spawnDamagePopup(data: Types.DamagePopupData)
	SoundController.PlayHit()
	if data.NodeBroken and data.CoinsEarned > 0 then
		SoundController.PlayCoin()
	end
	if not data.NodeBroken then
		flashHitNode(data.NodeUID)
	end

	local anchor = Instance.new("Part")
	anchor.Name = "DamagePopupAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = data.WorldPosition + Vector3.new(math.random(-2, 2), 2.5, math.random(-2, 2))
	anchor.Parent = Workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 54)
	billboard.AlwaysOnTop = true
	billboard.Parent = anchor

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.GothamBlack
	textLabel.TextScaled = true
	textLabel.TextStrokeTransparency = 0.2

	if data.NodeBroken and data.CoinsEarned > 0 then
		local gemText = if data.GemsEarned > 0 then `  +{data.GemsEarned} Gems` else ""
		textLabel.Text = `+{data.CoinsEarned} Coins{gemText}`
		textLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
	else
		textLabel.Text = `-{data.Damage}`
		textLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
	end
	textLabel.Parent = billboard

	local riseTween = TweenService:Create(
		anchor,
		TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = anchor.Position + Vector3.new(0, 4.5, 0) }
	)
	local fadeTween = TweenService:Create(
		textLabel,
		TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)

	riseTween:Play()
	fadeTween:Play()
	fadeTween.Completed:Connect(function()
		anchor:Destroy()
	end)
end

local function handleNodeClick(screenPos: Vector2)
	local camera = Workspace.CurrentCamera
	local farmNodes = Workspace:FindFirstChild("FarmNodes")
	local clickedNodeUID: string? = nil

	if camera and farmNodes then
		local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { farmNodes }

		local result = Workspace:Raycast(ray.Origin, ray.Direction * 250, params)
		if result and result.Instance then
			local nodeModel = result.Instance:FindFirstAncestorOfClass("Model")
			if nodeModel then
				local uid = nodeModel:GetAttribute("UID")
				if type(uid) == "string" then
					clickedNodeUID = uid
				end
			end
		end
	end

	-- Clicking anywhere on screen triggers a Player Attack (and switches target if clicked on a specific node)
	Remotes.GetEvent("RequestPlayerAttack"):FireServer(clickedNodeUID)
end

local function cleanupStarterGuide()
	if guideBeam then
		guideBeam:Destroy()
		guideBeam = nil
	end
	if guideSourceAttachment then
		guideSourceAttachment:Destroy()
		guideSourceAttachment = nil
	end
	if guideTargetAttachment then
		guideTargetAttachment:Destroy()
		guideTargetAttachment = nil
	end
end

local function updateStarterGuide()
	local localPlayer = Players.LocalPlayer
	local hatched = localPlayer:GetAttribute("TotalEggsHatched")
	if type(hatched) == "number" and hatched >= 1 then
		cleanupStarterGuide()
		return
	end

	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return
	end

	local leaderstats = localPlayer:FindFirstChild("leaderstats")
	local coinsVal = if leaderstats then leaderstats:FindFirstChild("Coins") else nil
	local coins = if coinsVal and coinsVal:IsA("IntValue") then coinsVal.Value else 0

	local targetPart: BasePart? = nil
	if coins >= 100 then
		local eggs = Workspace:FindFirstChild("Eggs")
		local basicEgg = if eggs then eggs:FindFirstChild("BasicEgg") else nil
		if basicEgg and basicEgg:IsA("Model") then
			targetPart = basicEgg.PrimaryPart
		end
	else
		local farmNodes = Workspace:FindFirstChild("FarmNodes")
		if farmNodes then
			local bestDist = math.huge
			for _, node in ipairs(farmNodes:GetChildren()) do
				if node:IsA("Model") and node.PrimaryPart then
					local dist = (root.Position - node.PrimaryPart.Position).Magnitude
					if dist < bestDist then
						bestDist = dist
						targetPart = node.PrimaryPart
					end
				end
			end
		end
	end

	if not targetPart then
		cleanupStarterGuide()
		return
	end

	if not guideSourceAttachment or guideSourceAttachment.Parent ~= root then
		cleanupStarterGuide()
		local src = Instance.new("Attachment")
		src.Name = "GuideSrc"
		src.Parent = root
		guideSourceAttachment = src

		local dst = Instance.new("Attachment")
		dst.Name = "GuideDst"
		dst.Parent = targetPart
		guideTargetAttachment = dst

		local beam = Instance.new("Beam")
		beam.Name = "StarterGuideBeam"
		beam.Attachment0 = src
		beam.Attachment1 = dst
		beam.Width0 = 0.6
		beam.Width1 = 0.6
		beam.Color = ColorSequence.new(Color3.fromRGB(250, 204, 21), Color3.fromRGB(56, 189, 248))
		beam.FaceCamera = true
		beam.LightEmission = 0.8
		beam.Parent = root
		guideBeam = beam
	elseif guideTargetAttachment and guideTargetAttachment.Parent ~= targetPart then
		guideTargetAttachment.Parent = targetPart
	end
end

local function updateAllPets(dt: number)
	updateStarterGuide()
	local now = os.clock()

	for player, pets in pairs(renderedPetsByPlayer) do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not root or not root:IsA("BasePart") then
			continue
		end

		local targetUID = player:GetAttribute("TargetNodeUID")
		local targetNode: Model? = if type(targetUID) == "string" then findFarmNodeByUID(targetUID) else nil
		local targetPart = if targetNode then targetNode.PrimaryPart else nil

		local count = #pets
		for index, pet in ipairs(pets) do
			if not pet.Model.Parent then
				continue
			end

			if targetPart then
				-- Surround node and dash/hop on attack interval
				local angle = ((index - 1) / math.max(1, count)) * math.pi * 2
				local radius = 3.6
				local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
				local attackBasePos = Vector3.new(
					targetPart.Position.X + offset.X,
					targetPart.Position.Y - targetPart.Size.Y * 0.5 + 1.0,
					targetPart.Position.Z + offset.Z
				)

				local elapsed = now - pet.LastAttackTime
				local hopOffset = Vector3.zero
				if elapsed >= pet.AttackInterval then
					pet.LastAttackTime = now
					if pet.SlashEmitter then
						pet.SlashEmitter:Emit(6)
					end
				end

				local animProgress = math.clamp((now - pet.LastAttackTime) / 0.25, 0, 1)
				if animProgress < 1 then
					local arc = math.sin(animProgress * math.pi)
					local dirToNode = (targetPart.Position - attackBasePos) * Vector3.new(1, 0, 1)
					local unitDir = if dirToNode.Magnitude > 0.01 then dirToNode.Unit else Vector3.zero
					hopOffset = unitDir * (arc * 1.4) + Vector3.new(0, arc * 1.2, 0)
				end

				local finalPos = attackBasePos + hopOffset
				local lookAt = Vector3.new(targetPart.Position.X, finalPos.Y, targetPart.Position.Z)
				pet.AlignPos.Position = finalPos
				pet.AlignOri.CFrame = CFrame.lookAt(finalPos, lookAt)
			else
				-- Follow formation in an arc behind HumanoidRootPart
				local spreadAngle = if count > 1
					then math.rad(-50 + ((index - 1) / (count - 1)) * 100)
					else 0
				local radius = 5.2
				local localOffset = Vector3.new(math.sin(spreadAngle) * radius, 0, math.cos(spreadAngle) * radius)
				local bob = math.sin(now * 4 + index) * 0.25
				local worldPos = root.CFrame:PointToWorldSpace(localOffset)
				local finalPos = Vector3.new(worldPos.X, root.Position.Y - 1.4 + bob, worldPos.Z)

				pet.AlignPos.Position = finalPos
				pet.AlignOri.CFrame = CFrame.lookAt(finalPos, finalPos + root.CFrame.LookVector)
			end
		end
	end
end

local function hookPlayer(player: Player)
	player:GetAttributeChangedSignal("EquippedCatsJSON"):Connect(function()
		rebuildPlayerPets(player)
	end)

	player.CharacterAdded:Connect(function()
		task.defer(function()
			rebuildPlayerPets(player)
		end)
	end)

	rebuildPlayerPets(player)
end

function PetRenderController.Init()
	if initialized then
		return
	end
	initialized = true

	petsContainer = ensurePetsContainer()

	for _, player in ipairs(Players:GetPlayers()) do
		hookPlayer(player)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	Players.PlayerRemoving:Connect(clearPlayerPets)

	Remotes.GetEvent("NodeDamaged").OnClientEvent:Connect(spawnDamagePopup)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			handleNodeClick(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)

	RunService.RenderStepped:Connect(updateAllPets)
end

return PetRenderController
