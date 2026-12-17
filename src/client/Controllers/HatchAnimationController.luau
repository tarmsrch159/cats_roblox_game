--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local CatConfig = require(Shared:WaitForChild("CatConfig"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local ProceduralModelBuilder = require(Shared:WaitForChild("ProceduralModelBuilder"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SoundController = require(script.Parent.SoundController)

local HatchAnimationController = {}

local initialized = false
local isAnimating = false
local fastMode = false
local hatchQueue: { Types.HatchResult } = {}

local function clearWorldModel(worldModel: WorldModel)
	for _, child in ipairs(worldModel:GetChildren()) do
		child:Destroy()
	end
end

local function createHatchGui(): (
	ScreenGui,
	Frame,
	ViewportFrame,
	WorldModel,
	Camera,
	Frame,
	Frame,
	TextLabel,
	TextLabel,
	TextLabel,
	TextButton
)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "HatchAnimationGui"
	screenGui.DisplayOrder = 20
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false
	screenGui.Parent = playerGui

	local overlay = Instance.new("Frame")
	overlay.Name = "DimOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
	overlay.BackgroundTransparency = 0.25
	overlay.BorderSizePixel = 0
	overlay.Parent = screenGui

	local glowBackdrop = Instance.new("Frame")
	glowBackdrop.Name = "RarityGlow"
	glowBackdrop.Size = UDim2.fromOffset(380, 380)
	glowBackdrop.Position = UDim2.fromScale(0.5, 0.44)
	glowBackdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	glowBackdrop.BackgroundColor3 = Color3.new(1, 1, 1)
	glowBackdrop.BackgroundTransparency = 0.85
	glowBackdrop.BorderSizePixel = 0
	glowBackdrop.Visible = false
	glowBackdrop.Parent = overlay

	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(1, 0)
	glowCorner.Parent = glowBackdrop

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "ShowcaseViewport"
	viewport.Size = UDim2.fromOffset(420, 420)
	viewport.Position = UDim2.fromScale(0.5, 0.44)
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(190, 190, 210)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = overlay

	local worldModel = Instance.new("WorldModel")
	worldModel.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = 45
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 1.5, 6.5), Vector3.new(0, 0.5, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "BurstFlash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 10
	flashFrame.Parent = overlay

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "CatName"
	nameLabel.Size = UDim2.new(0.8, 0, 0, 48)
	nameLabel.Position = UDim2.fromScale(0.5, 0.72)
	nameLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Visible = false
	nameLabel.Parent = overlay

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Name = "RarityBadge"
	rarityLabel.Size = UDim2.new(0.5, 0, 0, 34)
	rarityLabel.Position = UDim2.fromScale(0.5, 0.785)
	rarityLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Font = Enum.Font.GothamBold
	rarityLabel.TextScaled = true
	rarityLabel.TextStrokeTransparency = 0.25
	rarityLabel.Visible = false
	rarityLabel.Parent = overlay

	local powerLabel = Instance.new("TextLabel")
	powerLabel.Name = "PowerInfo"
	powerLabel.Size = UDim2.new(0.6, 0, 0, 28)
	powerLabel.Position = UDim2.fromScale(0.5, 0.84)
	powerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	powerLabel.BackgroundTransparency = 1
	powerLabel.Font = Enum.Font.GothamSemibold
	powerLabel.TextScaled = true
	powerLabel.TextColor3 = Color3.fromRGB(226, 232, 240)
	powerLabel.Visible = false
	powerLabel.Parent = overlay

	local continueBtn = Instance.new("TextButton")
	continueBtn.Name = "ContinueButton"
	continueBtn.Size = UDim2.fromOffset(200, 48)
	continueBtn.Position = UDim2.fromScale(0.5, 0.92)
	continueBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	continueBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	continueBtn.Text = "Awesome!"
	continueBtn.TextColor3 = Color3.new(1, 1, 1)
	continueBtn.Font = Enum.Font.GothamBlack
	continueBtn.TextSize = 22
	continueBtn.Visible = false
	continueBtn.Parent = overlay

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 14)
	btnCorner.Parent = continueBtn

	return screenGui, overlay, viewport, worldModel, camera, glowBackdrop, flashFrame, nameLabel, rarityLabel, powerLabel, continueBtn
end

local function playHatchSequence(result: Types.HatchResult)
	local gui, _overlay, _viewport, worldModel, camera, glowBackdrop, flashFrame, nameLabel, rarityLabel, powerLabel, continueBtn =
		createHatchGui()

	local catDef = CatConfig.GetCat(result.Cat.CatId) or CatConfig.Cats.OrangeTabby
	local rarityInfo = CatConfig.GetRarity(catDef.Rarity)

	gui.Enabled = true

	-- Phase 1: Egg Shake inside ViewportFrame
	clearWorldModel(worldModel)
	local eggModel = ProceduralModelBuilder.BuildEggModel(result.EggId, true)
	eggModel:PivotTo(CFrame.new(0, 0, 0))
	eggModel.Parent = worldModel
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 3.2, 8.5), Vector3.new(0, 2.8, 0))

	local basePivot = eggModel:GetPivot()
	local isFast = fastMode or #hatchQueue > 0
	local shakeSteps = if isFast then 4 else 10
	for step = 1, shakeSteps do
		local dir = if step % 2 == 0 then 1 else -1
		local angle = math.rad(6 + step * 1.8) * dir
		local duration = if isFast then 0.045 else math.max(0.05, 0.14 - step * 0.009)
		eggModel:PivotTo(basePivot * CFrame.Angles(0, 0, angle))
		SoundController.PlayEggTick(step / shakeSteps)
		task.wait(duration)
	end
	eggModel:PivotTo(basePivot)

	-- Phase 2: Burst Flash
	SoundController.PlayHatchReveal(
		catDef.Rarity == "Epic"
			or catDef.Rarity == "Legendary"
			or catDef.Rarity == "Mythic"
			or catDef.Rarity == "Secret"
			or result.Cat.IsShiny
	)
	flashFrame.BackgroundTransparency = 0.05
	local flashOut = TweenService:Create(
		flashFrame,
		TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	)
	flashOut:Play()

	-- Phase 3: Reveal Hatched Cat
	clearWorldModel(worldModel)
	local catModel = ProceduralModelBuilder.BuildCatModel(result.Cat.CatId, result.Cat.IsShiny, false, true)
	catModel:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(25), 0))
	catModel.Parent = worldModel
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 1.3, 4.6), Vector3.new(0, 0.5, 0))

	glowBackdrop.BackgroundColor3 = rarityInfo.Color
	glowBackdrop.Visible = true

	local prefix = if result.Cat.IsShiny then "✨ SHINY " else ""
	local newTag = if result.IsNew then " [NEW!]" else ""
	nameLabel.Text = `{prefix}{catDef.DisplayName}{newTag}`
	nameLabel.TextColor3 = if result.Cat.IsShiny then Color3.fromRGB(253, 224, 71) else Color3.new(1, 1, 1)
	nameLabel.Visible = true

	rarityLabel.Text = rarityInfo.DisplayName
	rarityLabel.TextColor3 = rarityInfo.Color
	rarityLabel.Visible = true

	local effectivePower = math.floor(Formulas.GetCatEffectivePower(result.Cat))
	powerLabel.Text = `Power: {effectivePower}`
	powerLabel.Visible = true
	continueBtn.Visible = true

	-- Spin the revealed cat smoothly while waiting for dismiss
	local dismissed = false
	local spinConn: RBXScriptConnection
	local startSpin = os.clock()
	spinConn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startSpin
		catModel:PivotTo(CFrame.new(0, math.sin(elapsed * 3) * 0.12, 0) * CFrame.Angles(0, elapsed * 1.4, 0))
	end)

	local btnConn: RBXScriptConnection
	btnConn = continueBtn.MouseButton1Click:Connect(function()
		dismissed = true
	end)

	local timeoutAt = os.clock() + (if isFast then 0.65 else 6)
	while not dismissed and os.clock() < timeoutAt do
		task.wait(0.05)
	end

	spinConn:Disconnect()
	btnConn:Disconnect()
	gui:Destroy()
end

local function processQueue()
	if isAnimating then
		return
	end
	isAnimating = true

	while #hatchQueue > 0 do
		local nextResult = table.remove(hatchQueue, 1)
		if nextResult then
			playHatchSequence(nextResult)
		end
	end

	isAnimating = false
end

function HatchAnimationController.SetFastMode(enabled: boolean)
	fastMode = enabled
end

function HatchAnimationController.Init()
	if initialized then
		return
	end
	initialized = true

	Remotes.GetEvent("HatchResult").OnClientEvent:Connect(function(result: Types.HatchResult)
		table.insert(hatchQueue, result)
		task.spawn(processQueue)
	end)
end

return HatchAnimationController
