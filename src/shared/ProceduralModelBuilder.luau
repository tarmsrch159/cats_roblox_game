--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(script.Parent.Types)
local CatConfig = require(script.Parent.CatConfig)

local ProceduralModelBuilder = {}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	anchored: boolean,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Shape = shape or Enum.PartType.Block
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = if canCollide == true then true else false
	part.Massless = true
	part.Anchored = anchored
	part.Parent = parent
	return part
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	anchored: boolean
): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	wedge.Material = material or Enum.Material.SmoothPlastic
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.CanCollide = false
	wedge.Massless = true
	wedge.Anchored = anchored
	wedge.Parent = parent
	return wedge
end

local function weldTo(root: BasePart, part: BasePart)
	if root == part then
		return
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = root
end

local function addTagBillboard(adornPart: BasePart, catDef: Types.CatDefinition, isShiny: boolean, level: number?)
	local rarityInfo = CatConfig.GetRarity(catDef.Rarity)

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PetTag"
	billboard.Size = UDim2.fromOffset(150, 42)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 60
	billboard.Parent = adornPart

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(1, 0.55)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = if isShiny then `✨ {catDef.DisplayName}` else catDef.DisplayName
	nameLabel.TextColor3 = if isShiny then Color3.fromRGB(253, 224, 71) else Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.25
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.Parent = billboard

	local rarityText = rarityInfo.DisplayName
	if level and level > 0 then
		rarityText = `{rarityText} • Lv.{level}`
	end

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Size = UDim2.fromScale(1, 0.45)
	rarityLabel.Position = UDim2.fromScale(0, 0.55)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Text = rarityText
	rarityLabel.TextColor3 = rarityInfo.Color
	rarityLabel.TextStrokeTransparency = 0.3
	rarityLabel.Font = Enum.Font.GothamMedium
	rarityLabel.TextScaled = true
	rarityLabel.Parent = billboard
end

local function addCollar(
	model: Model,
	root: BasePart,
	collarColor: Color3,
	bellColor: Color3?,
	anchored: boolean
)
	local collar = makePart(
		model,
		"Collar",
		Vector3.new(1.56, 0.2, 1.15),
		root.CFrame * CFrame.new(0, 0.48, -0.55),
		collarColor,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		anchored
	)
	weldTo(root, collar)

	if bellColor then
		local bell = makePart(
			model,
			"CollarBell",
			Vector3.new(0.28, 0.28, 0.28),
			root.CFrame * CFrame.new(0, 0.34, -1.16),
			bellColor,
			Enum.Material.Metal,
			Enum.PartType.Ball,
			anchored
		)
		weldTo(root, bell)
	end
end

local function addBreedDetails(
	model: Model,
	root: BasePart,
	head: BasePart,
	catId: string,
	anchored: boolean
)
	local origin = root.CFrame
	local headCF = head.CFrame

	if catId == "OrangeTabby" then
		local stripeColor = Color3.fromRGB(194, 92, 22)
		for _, zOff in ipairs({ -0.2, 0.25, 0.65 }) do
			local stripe = makePart(
				model,
				"TabbyStripe",
				Vector3.new(1.54, 0.14, 0.22),
				origin * CFrame.new(0, 0.56, zOff),
				stripeColor,
				nil,
				nil,
				anchored
			)
			weldTo(root, stripe)
		end
		local belly = makePart(
			model,
			"WhiteBelly",
			Vector3.new(1.0, 0.85, 0.15),
			origin * CFrame.new(0, -0.1, -0.88),
			Color3.fromRGB(255, 250, 245),
			nil,
			nil,
			anchored
		)
		weldTo(root, belly)
		addCollar(model, root, Color3.fromRGB(220, 38, 38), Color3.fromRGB(250, 204, 21), anchored)
	elseif catId == "TuxedoCat" then
		local bib = makePart(
			model,
			"TuxedoBib",
			Vector3.new(0.95, 0.9, 0.16),
			origin * CFrame.new(0, -0.05, -0.88),
			Color3.fromRGB(245, 245, 250),
			nil,
			nil,
			anchored
		)
		weldTo(root, bib)
		local bowLeft = makeWedge(
			model,
			"BowLeft",
			Vector3.new(0.12, 0.24, 0.26),
			origin * CFrame.new(-0.18, 0.42, -1.0) * CFrame.Angles(0, math.rad(90), math.rad(90)),
			Color3.fromRGB(220, 38, 38),
			nil,
			anchored
		)
		weldTo(root, bowLeft)
		local bowRight = makeWedge(
			model,
			"BowRight",
			Vector3.new(0.12, 0.24, 0.26),
			origin * CFrame.new(0.18, 0.42, -1.0) * CFrame.Angles(0, math.rad(-90), math.rad(-90)),
			Color3.fromRGB(220, 38, 38),
			nil,
			anchored
		)
		weldTo(root, bowRight)
		local bowCenter = makePart(
			model,
			"BowCenter",
			Vector3.new(0.16, 0.16, 0.14),
			origin * CFrame.new(0, 0.42, -1.02),
			Color3.fromRGB(185, 28, 28),
			nil,
			nil,
			anchored
		)
		weldTo(root, bowCenter)
	elseif catId == "CalicoCat" then
		local patch1 = makePart(
			model,
			"OrangePatch",
			Vector3.new(0.7, 0.65, 0.8),
			origin * CFrame.new(-0.46, 0.35, 0.25),
			Color3.fromRGB(234, 128, 46),
			nil,
			nil,
			anchored
		)
		weldTo(root, patch1)
		local patch2 = makePart(
			model,
			"DarkPatch",
			Vector3.new(0.65, 0.55, 0.7),
			origin * CFrame.new(0.48, 0.38, -0.15),
			Color3.fromRGB(72, 52, 42),
			nil,
			nil,
			anchored
		)
		weldTo(root, patch2)
		local headPatch = makePart(
			model,
			"HeadPatch",
			Vector3.new(0.75, 0.65, 0.65),
			headCF * CFrame.new(-0.52, 0.42, -0.42),
			Color3.fromRGB(234, 128, 46),
			nil,
			nil,
			anchored
		)
		weldTo(root, headPatch)
		addCollar(model, root, Color3.fromRGB(244, 114, 182), Color3.fromRGB(253, 224, 71), anchored)
	elseif catId == "SiameseCat" then
		local mask = makePart(
			model,
			"SiameseMask",
			Vector3.new(1.1, 0.85, 0.16),
			headCF * CFrame.new(0, -0.08, -0.74),
			Color3.fromRGB(82, 58, 44),
			nil,
			nil,
			anchored
		)
		weldTo(root, mask)
		addCollar(model, root, Color3.fromRGB(59, 130, 246), Color3.fromRGB(224, 242, 254), anchored)
	elseif catId == "ScottishFold" then
		local muzzle = makePart(
			model,
			"Muzzle",
			Vector3.new(0.68, 0.36, 0.2),
			headCF * CFrame.new(0, -0.28, -0.74),
			Color3.fromRGB(240, 242, 246),
			nil,
			nil,
			anchored
		)
		weldTo(root, muzzle)
		addCollar(model, root, Color3.fromRGB(168, 85, 247), nil, anchored)
	elseif catId == "MaineCoon" then
		local mane = makePart(
			model,
			"ChestMane",
			Vector3.new(1.68, 0.85, 0.9),
			origin * CFrame.new(0, 0.32, -0.58),
			Color3.fromRGB(228, 198, 162),
			nil,
			nil,
			anchored
		)
		weldTo(root, mane)
		local maneTuft = makePart(
			model,
			"ManeTuft",
			Vector3.new(1.25, 0.5, 0.45),
			origin * CFrame.new(0, 0.05, -0.88),
			Color3.fromRGB(238, 214, 182),
			nil,
			nil,
			anchored
		)
		weldTo(root, maneTuft)
	elseif catId == "SphynxPharaoh" then
		local gold = Color3.fromRGB(245, 195, 45)
		local crownBase = makePart(
			model,
			"PharaohCrownBase",
			Vector3.new(1.45, 0.35, 1.35),
			headCF * CFrame.new(0, 0.85, 0),
			gold,
			Enum.Material.Metal,
			nil,
			anchored
		)
		weldTo(root, crownBase)
		local crownPeak = makePart(
			model,
			"PharaohCrownPeak",
			Vector3.new(0.95, 0.55, 0.95),
			headCF * CFrame.new(0, 1.2, 0.05),
			gold,
			Enum.Material.Metal,
			nil,
			anchored
		)
		weldTo(root, crownPeak)
		local jewel = makePart(
			model,
			"CrownJewel",
			Vector3.new(0.28, 0.35, 0.16),
			headCF * CFrame.new(0, 0.92, -0.7),
			Color3.fromRGB(6, 182, 212),
			Enum.Material.Neon,
			nil,
			anchored
		)
		weldTo(root, jewel)
		addCollar(model, root, gold, Color3.fromRGB(239, 68, 68), anchored)
	elseif catId == "CosmicNyanCat" then
		local shell = makePart(
			model,
			"CosmicShell",
			Vector3.new(1.65, 0.36, 1.55),
			origin * CFrame.new(0, 0.55, 0.12),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.Neon,
			nil,
			anchored
		)
		weldTo(root, shell)
		local sprinkleColors = {
			Color3.fromRGB(250, 204, 21),
			Color3.fromRGB(56, 189, 248),
			Color3.fromRGB(168, 85, 247),
		}
		for idx, pos in ipairs({
			Vector3.new(-0.4, 0.76, -0.2),
			Vector3.new(0.35, 0.76, 0.1),
			Vector3.new(-0.15, 0.76, 0.45),
		}) do
			local sprinkle = makePart(
				model,
				`Sprinkle_{idx}`,
				Vector3.new(0.22, 0.1, 0.22),
				origin * CFrame.new(pos),
				sprinkleColors[idx],
				Enum.Material.Neon,
				nil,
				anchored
			)
			weldTo(root, sprinkle)
		end

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(56, 189, 248)
		light.Range = 10
		light.Brightness = 1.6
		light.Parent = root

		local cosmicAura = Instance.new("ParticleEmitter")
		cosmicAura.Name = "CosmicAura"
		cosmicAura.Rate = 14
		cosmicAura.Lifetime = NumberRange.new(0.5, 0.9)
		cosmicAura.Speed = NumberRange.new(1, 2.5)
		cosmicAura.Size = NumberSequence.new(0.35, 0)
		cosmicAura.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(244, 114, 182)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(56, 189, 248)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247)),
		})
		cosmicAura.SpreadAngle = Vector2.new(180, 180)
		cosmicAura.Parent = root
	end
end

function ProceduralModelBuilder.BuildCatModel(
	catId: string,
	isShiny: boolean?,
	includeTag: boolean?,
	anchored: boolean?,
	level: number?
): Model
	local catDef = CatConfig.GetCat(catId) or CatConfig.Cats.OrangeTabby
	local isAnchored = if anchored == true then true else false
	local shiny = if isShiny == true then true else false

	local model = Instance.new("Model")
	model.Name = catDef.Id

	-- Check custom asset override first
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local catModels = if assets then assets:FindFirstChild("CatModels") else nil
	local customTemplate = if catModels then catModels:FindFirstChild(catDef.Id) else nil
	if customTemplate and customTemplate:IsA("Model") then
		local cloned = customTemplate:Clone()
		for _, desc in ipairs(cloned:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.CanCollide = false
				desc.Massless = true
				desc.Anchored = isAnchored
			end
		end
		local primary = cloned.PrimaryPart or cloned:FindFirstChildWhichIsA("BasePart")
		if primary and includeTag ~= false then
			addTagBillboard(primary, catDef, shiny, level)
		end
		return cloned
	end

	-- 1. Chubby Body (PrimaryPart)
	local body = makePart(
		model,
		"Body",
		Vector3.new(1.55, 1.18, 1.85),
		CFrame.new(0, 0, 0),
		catDef.BodyColor,
		nil,
		nil,
		isAnchored
	)
	local bodyMesh = Instance.new("SpecialMesh")
	bodyMesh.MeshType = Enum.MeshType.Sphere
	bodyMesh.Scale = Vector3.new(1.05, 0.95, 1.05)
	bodyMesh.Parent = body
	model.PrimaryPart = body

	-- 2. Rounded Chibi Head
	local head = makePart(
		model,
		"Head",
		Vector3.new(1.72, 1.48, 1.56),
		body.CFrame * CFrame.new(0, 0.9, -0.72),
		catDef.BodyColor,
		nil,
		nil,
		isAnchored
	)
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Sphere
	headMesh.Scale = Vector3.new(1.04, 1.0, 1.02)
	headMesh.Parent = head
	weldTo(body, head)

	-- 3. Triangular Ears with Pink Inner Ears
	local isFolded = catDef.Id == "ScottishFold"
	local earSize = if catDef.Id == "MaineCoon"
		then Vector3.new(0.45, 0.78, 0.55)
		else Vector3.new(0.42, 0.58, 0.5)

	for _, side in ipairs({ -1, 1 }) do
		local earName = if side < 0 then "LeftEar" else "RightEar"
		local earCF = if isFolded
			then head.CFrame * CFrame.new(side * 0.68, 0.65, -0.1) * CFrame.Angles(math.rad(65), math.rad(180), math.rad(side * -25))
			else head.CFrame * CFrame.new(side * 0.54, 0.92, -0.15) * CFrame.Angles(0, math.rad(180), 0)

		local ear = makeWedge(model, earName, earSize, earCF, catDef.EarColor, nil, isAnchored)
		weldTo(body, ear)

		local innerEar = makeWedge(
			model,
			earName .. "Inner",
			earSize * Vector3.new(0.55, 0.65, 0.5),
			earCF * CFrame.new(0, -0.05, 0.14),
			Color3.fromRGB(249, 168, 212),
			nil,
			isAnchored
		)
		weldTo(body, innerEar)
	end

	-- 4. Expressive Eyes, Pink Nose & Whiskers
	local eyeColor = if catDef.Id == "SiameseCat"
		then Color3.fromRGB(59, 130, 246)
		elseif catDef.Id == "ScottishFold" then Color3.fromRGB(245, 158, 11)
		elseif catDef.Id == "SphynxPharaoh" then Color3.fromRGB(250, 204, 21)
		elseif catDef.Id == "CosmicNyanCat" then Color3.fromRGB(255, 255, 255)
		else Color3.fromRGB(20, 20, 26)
	local eyeMaterial = if catDef.Id == "CosmicNyanCat" or catDef.Id == "SphynxPharaoh"
		then Enum.Material.Neon
		else Enum.Material.SmoothPlastic

	for _, side in ipairs({ -1, 1 }) do
		local eye = makePart(
			model,
			if side < 0 then "LeftEye" else "RightEye",
			Vector3.new(0.28, 0.34, 0.18),
			head.CFrame * CFrame.new(side * 0.4, 0.1, -0.74),
			eyeColor,
			eyeMaterial,
			Enum.PartType.Ball,
			isAnchored
		)
		weldTo(body, eye)

		local glint = makePart(
			model,
			"EyeGlint",
			Vector3.new(0.11, 0.11, 0.08),
			head.CFrame * CFrame.new(side * 0.44, 0.18, -0.81),
			Color3.new(1, 1, 1),
			Enum.Material.Neon,
			Enum.PartType.Ball,
			isAnchored
		)
		weldTo(body, glint)

		-- Two whiskers per side
		for wIdx, yOff in ipairs({ -0.1, -0.22 }) do
			local whisker = makePart(
				model,
				`Whisker_{side}_{wIdx}`,
				Vector3.new(0.55, 0.04, 0.04),
				head.CFrame * CFrame.new(side * 0.72, yOff, -0.68) * CFrame.Angles(0, 0, math.rad(side * (wIdx == 1 and 8 or -8))),
				Color3.fromRGB(240, 240, 245),
				nil,
				nil,
				isAnchored
			)
			weldTo(body, whisker)
		end
	end

	local noseColor = if catDef.Id == "TuxedoCat" or catDef.Id == "SiameseCat"
		then Color3.fromRGB(35, 35, 42)
		else Color3.fromRGB(244, 114, 182)
	local nose = makePart(
		model,
		"Nose",
		Vector3.new(0.22, 0.16, 0.14),
		head.CFrame * CFrame.new(0, -0.14, -0.79),
		noseColor,
		nil,
		Enum.PartType.Ball,
		isAnchored
	)
	weldTo(body, nose)

	-- 5. Four Paws
	local pawColor = if catDef.Id == "TuxedoCat" or catDef.Id == "OrangeTabby"
		then Color3.fromRGB(245, 245, 250)
		elseif catDef.Id == "SiameseCat" then Color3.fromRGB(82, 58, 44)
		else catDef.BodyColor

	local pawOffsets = {
		{ Name = "FrontLeftPaw", Offset = Vector3.new(-0.48, -0.72, -0.58) },
		{ Name = "FrontRightPaw", Offset = Vector3.new(0.48, -0.72, -0.58) },
		{ Name = "BackLeftPaw", Offset = Vector3.new(-0.48, -0.72, 0.58) },
		{ Name = "BackRightPaw", Offset = Vector3.new(0.48, -0.72, 0.58) },
	}
	for _, info in ipairs(pawOffsets) do
		local paw = makePart(
			model,
			info.Name,
			Vector3.new(0.42, 0.45, 0.46),
			body.CFrame * CFrame.new(info.Offset),
			pawColor,
			nil,
			nil,
			isAnchored
		)
		weldTo(body, paw)
	end

	-- 6. Angled Tail
	local tailColor = if catDef.Id == "SiameseCat" then Color3.fromRGB(82, 58, 44) else catDef.EarColor
	local tailSize = if catDef.Id == "MaineCoon"
		then Vector3.new(0.45, 0.45, 1.25)
		else Vector3.new(0.3, 0.3, 1.05)
	local tail = makePart(
		model,
		"Tail",
		tailSize,
		body.CFrame * CFrame.new(0, 0.35, 1.15) * CFrame.Angles(math.rad(42), 0, 0),
		tailColor,
		nil,
		nil,
		isAnchored
	)
	weldTo(body, tail)

	-- 7. Breed-specific markings & accessories
	addBreedDetails(model, body, head, catDef.Id, isAnchored)

	-- 8. Shiny Aura
	if shiny then
		local shinyEmitter = Instance.new("ParticleEmitter")
		shinyEmitter.Name = "ShinySparkles"
		shinyEmitter.Rate = 10
		shinyEmitter.Lifetime = NumberRange.new(0.6, 1.0)
		shinyEmitter.Speed = NumberRange.new(1.5, 3)
		shinyEmitter.Size = NumberSequence.new(0.28, 0)
		shinyEmitter.Color = ColorSequence.new(Color3.fromRGB(253, 224, 71), Color3.fromRGB(255, 255, 255))
		shinyEmitter.SpreadAngle = Vector2.new(180, 180)
		shinyEmitter.Parent = body
	end

	-- 9. Tag Billboard
	if includeTag ~= false then
		addTagBillboard(head, catDef, shiny, level)
	end

	return model
end

function ProceduralModelBuilder.BuildEggModel(eggId: string, anchored: boolean?): Model
	local eggDef = CatConfig.GetEgg(eggId) or CatConfig.Eggs.BasicEgg
	local isAnchored = if anchored == nil then true else anchored

	local model = Instance.new("Model")
	model.Name = eggDef.Id

	-- Custom asset override first (see assets/README.md)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggModels = if assets then assets:FindFirstChild("Eggs") else nil
	local customTemplate = if eggModels then eggModels:FindFirstChild(eggDef.Id) else nil
	if customTemplate and customTemplate:IsA("Model") then
		local cloned = customTemplate:Clone()
		for _, desc in ipairs(cloned:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.CanCollide = false
				desc.Massless = true
				desc.Anchored = isAnchored
			end
		end
		local primary = cloned.PrimaryPart or cloned:FindFirstChildWhichIsA("BasePart")
		if primary then
			cloned.PrimaryPart = primary
		end
		return cloned
	end

	-- Pedestal base
	local pedestal = makePart(
		model,
		"Pedestal",
		Vector3.new(5.2, 0.9, 5.2),
		CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(45, 45, 55),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Cylinder,
		isAnchored
	)

	-- Glowing Neon Ring Base
	local ring = makePart(
		model,
		"NeonRingBase",
		Vector3.new(5.6, 0.35, 5.6),
		CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)),
		eggDef.Color,
		Enum.Material.Neon,
		Enum.PartType.Cylinder,
		isAnchored
	)
	weldTo(pedestal, ring)

	-- Smooth Egg Shell
	local shell = makePart(
		model,
		"EggShell",
		Vector3.new(3.6, 4.7, 3.6),
		CFrame.new(0, 3.3, 0),
		eggDef.Color,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball,
		isAnchored
	)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 1.25, 1)
	mesh.Parent = shell
	weldTo(pedestal, shell)

	-- Cute Cat Ears on Top of Egg
	for _, side in ipairs({ -1, 1 }) do
		local earCF = CFrame.new(side * 1.1, 5.65, 0) * CFrame.Angles(0, math.rad(180), math.rad(side * -14))
		local ear = makeWedge(
			model,
			if side < 0 then "EggLeftEar" else "EggRightEar",
			Vector3.new(0.7, 1.15, 0.8),
			earCF,
			eggDef.Color,
			nil,
			isAnchored
		)
		weldTo(pedestal, ear)

		local innerEar = makeWedge(
			model,
			if side < 0 then "EggLeftInnerEar" else "EggRightInnerEar",
			Vector3.new(0.38, 0.72, 0.42),
			earCF * CFrame.new(0, -0.08, 0.22),
			Color3.fromRGB(249, 168, 212),
			nil,
			isAnchored
		)
		weldTo(pedestal, innerEar)
	end

	-- Decorative Crown Band for Royal & Exclusive Eggs
	if eggDef.Id == "RoyalEgg" or eggDef.Id == "ExclusiveRobuxEgg" then
		local crownRing = makePart(
			model,
			"EggBand",
			Vector3.new(3.85, 0.45, 3.85),
			CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(250, 204, 21),
			Enum.Material.Neon,
			Enum.PartType.Cylinder,
			isAnchored
		)
		weldTo(pedestal, crownRing)
	end

	model.PrimaryPart = shell
	return model
end

function ProceduralModelBuilder.BuildFarmNodeModel(
	nodeType: Types.FarmNodeType,
	centerPos: Vector3
): (Model, BasePart)
	local model = Instance.new("Model")

	if nodeType == "YarnBall" then
		local core = makePart(
			model,
			"Body",
			Vector3.new(4.2, 4.2, 4.2),
			CFrame.new(centerPos),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.Fabric,
			Enum.PartType.Ball,
			true,
			true
		)
		model.PrimaryPart = core

		-- Criss-crossing yarn bands
		for idx, angles in ipairs({
			CFrame.Angles(math.rad(25), 0, math.rad(15)),
			CFrame.Angles(math.rad(-35), math.rad(45), 0),
			CFrame.Angles(0, math.rad(-30), math.rad(55)),
		}) do
			local band = makePart(
				model,
				`YarnBand_{idx}`,
				Vector3.new(4.35, 0.55, 4.35),
				CFrame.new(centerPos) * angles,
				Color3.fromRGB(236, 72, 153),
				Enum.Material.Fabric,
				Enum.PartType.Cylinder,
				true,
				false
			)
			weldTo(core, band)
		end

		-- Two wooden knitting needles
		for _, side in ipairs({ -1, 1 }) do
			local needleCF = CFrame.new(centerPos + Vector3.new(side * 0.6, 1.3, 0))
				* CFrame.Angles(math.rad(25), 0, math.rad(side * 38))
			local needle = makePart(
				model,
				if side < 0 then "NeedleLeft" else "NeedleRight",
				Vector3.new(0.24, 5.2, 0.24),
				needleCF,
				Color3.fromRGB(217, 160, 102),
				Enum.Material.Wood,
				Enum.PartType.Cylinder,
				true,
				false
			)
			needle.CFrame = needleCF * CFrame.Angles(0, 0, math.rad(90))
			weldTo(core, needle)

			local knob = makePart(
				model,
				"NeedleKnob",
				Vector3.new(0.48, 0.48, 0.48),
				needleCF * CFrame.new(0, 2.6, 0),
				Color3.fromRGB(250, 204, 21),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball,
				true,
				false
			)
			weldTo(core, knob)
		end

		return model, core
	elseif nodeType == "ScratchingPost" then
		local baseY = centerPos.Y - 2.6
		local base = makePart(
			model,
			"WoodenBase",
			Vector3.new(4.4, 0.6, 4.4),
			CFrame.new(centerPos.X, baseY, centerPos.Z),
			Color3.fromRGB(139, 90, 43),
			Enum.Material.Wood,
			Enum.PartType.Block,
			true,
			true
		)

		local pillar = makePart(
			model,
			"Body",
			Vector3.new(5.0, 1.8, 1.8),
			CFrame.new(centerPos) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(214, 180, 132),
			Enum.Material.Fabric,
			Enum.PartType.Cylinder,
			true,
			true
		)
		model.PrimaryPart = pillar
		weldTo(pillar, base)

		local perch = makePart(
			model,
			"TopPerch",
			Vector3.new(3.6, 0.5, 3.6),
			CFrame.new(centerPos.X, centerPos.Y + 2.6, centerPos.Z),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.Fabric,
			Enum.PartType.Block,
			true,
			false
		)
		weldTo(pillar, perch)

		local stringPart = makePart(
			model,
			"DangleString",
			Vector3.new(0.12, 1.4, 0.12),
			CFrame.new(centerPos.X + 1.4, centerPos.Y + 1.7, centerPos.Z),
			Color3.fromRGB(245, 245, 245),
			Enum.Material.SmoothPlastic,
			nil,
			true,
			false
		)
		weldTo(pillar, stringPart)

		local toyBall = makePart(
			model,
			"DanglingToy",
			Vector3.new(0.85, 0.85, 0.85),
			CFrame.new(centerPos.X + 1.4, centerPos.Y + 0.9, centerPos.Z),
			Color3.fromRGB(56, 189, 248),
			Enum.Material.Neon,
			Enum.PartType.Ball,
			true,
			false
		)
		weldTo(pillar, toyBall)

		return model, pillar
	else
		-- GoldenMouse
		local body = makePart(
			model,
			"Body",
			Vector3.new(2.8, 2.0, 3.8),
			CFrame.new(centerPos),
			Color3.fromRGB(250, 204, 21),
			Enum.Material.Neon,
			Enum.PartType.Ball,
			true,
			true
		)
		model.PrimaryPart = body

		for _, side in ipairs({ -1, 1 }) do
			local ear = makePart(
				model,
				if side < 0 then "LeftEar" else "RightEar",
				Vector3.new(0.95, 0.95, 0.3),
				CFrame.new(centerPos + Vector3.new(side * 0.85, 1.0, -1.1)),
				Color3.fromRGB(253, 224, 71),
				Enum.Material.Neon,
				Enum.PartType.Ball,
				true,
				false
			)
			weldTo(body, ear)
		end

		local nose = makePart(
			model,
			"MouseNose",
			Vector3.new(0.45, 0.45, 0.45),
			CFrame.new(centerPos + Vector3.new(0, 0, -1.9)),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball,
			true,
			false
		)
		weldTo(body, nose)

		local tail = makePart(
			model,
			"MouseTail",
			Vector3.new(0.24, 0.24, 2.2),
			CFrame.new(centerPos + Vector3.new(0, 0.2, 2.5)) * CFrame.Angles(math.rad(18), 0, 0),
			Color3.fromRGB(244, 114, 182),
			Enum.Material.SmoothPlastic,
			nil,
			true,
			false
		)
		weldTo(body, tail)

		return model, body
	end
end

function ProceduralModelBuilder.BuildFusionMachineModel(centerPos: Vector3): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "CatFusionMachine"

	local base = makePart(
		model,
		"Base",
		Vector3.new(7.5, 1.0, 7.5),
		CFrame.new(centerPos),
		Color3.fromRGB(45, 48, 62),
		Enum.Material.Metal,
		Enum.PartType.Block,
		true,
		true
	)

	local body = makePart(
		model,
		"Body",
		Vector3.new(5.2, 4.6, 5.2),
		CFrame.new(centerPos + Vector3.new(0, 2.8, 0)),
		Color3.fromRGB(30, 33, 46),
		Enum.Material.Metal,
		Enum.PartType.Block,
		true,
		true
	)
	model.PrimaryPart = body
	weldTo(base, body)

	-- Glowing fusion core window
	local core = makePart(
		model,
		"FusionCore",
		Vector3.new(3.0, 3.0, 0.5),
		CFrame.new(centerPos + Vector3.new(0, 2.8, -2.7)),
		Color3.fromRGB(168, 85, 247),
		Enum.Material.Neon,
		Enum.PartType.Ball,
		true,
		false
	)
	weldTo(base, core)

	local coreLight = Instance.new("PointLight")
	coreLight.Color = Color3.fromRGB(168, 85, 247)
	coreLight.Range = 14
	coreLight.Brightness = 1.8
	coreLight.Parent = core

	-- Rotating neon ring
	local ring = makePart(
		model,
		"NeonRing",
		Vector3.new(0.5, 6.2, 6.2),
		CFrame.new(centerPos + Vector3.new(0, 5.3, 0)),
		Color3.fromRGB(34, 211, 238),
		Enum.Material.Neon,
		Enum.PartType.Cylinder,
		true,
		false
	)
	weldTo(base, ring)

	-- Funnel / hopper on top
	local funnel = makePart(
		model,
		"Funnel",
		Vector3.new(2.6, 1.4, 2.6),
		CFrame.new(centerPos + Vector3.new(0, 5.9, 0)),
		Color3.fromRGB(71, 85, 105),
		Enum.Material.Metal,
		Enum.PartType.Ball,
		true,
		false
	)
	weldTo(base, funnel)

	-- Cat ears on top for flavor
	for _, side in ipairs({ -1, 1 }) do
		local ear = makeWedge(
			model,
			if side < 0 then "LeftEar" else "RightEar",
			Vector3.new(0.9, 1.2, 0.7),
			CFrame.new(centerPos + Vector3.new(side * 2.0, 5.9, 0)) * CFrame.Angles(0, math.rad(180), math.rad(side * -18)),
			Color3.fromRGB(168, 85, 247),
			Enum.Material.Neon,
			true
		)
		weldTo(base, ear)
	end

	-- Five cat slots around the base (visual "5x fuse" hint)
	for slotIndex = 1, 5 do
		local angle = ((slotIndex - 1) / 5) * math.pi * 2
		local slot = makePart(
			model,
			`FusionSlot_{slotIndex}`,
			Vector3.new(0.8, 0.35, 0.8),
			CFrame.new(centerPos + Vector3.new(math.cos(angle) * 3, 1.1, math.sin(angle) * 3)),
			Color3.fromRGB(250, 204, 21),
			Enum.Material.Neon,
			Enum.PartType.Ball,
			true,
			false
		)
		weldTo(base, slot)
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FusionBillboard"
	billboard.Size = UDim2.fromOffset(220, 64)
	billboard.StudsOffset = Vector3.new(0, 5.0, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 55
	billboard.Parent = body

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.Text = "⚡ CAT FUSION MACHINE"
	title.TextColor3 = Color3.fromRGB(216, 180, 254)
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.Parent = billboard

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.fromScale(1, 0.45)
	subtitle.Position = UDim2.fromScale(0, 0.55)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = `Fuse {CatConfig.FUSION_REQUIRED_COUNT}x duplicates → ✨ SHINY`
	subtitle.TextColor3 = Color3.fromRGB(253, 224, 71)
	subtitle.TextStrokeTransparency = 0.3
	subtitle.Font = Enum.Font.GothamBold
	subtitle.TextScaled = true
	subtitle.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open Fusion Machine"
	prompt.ObjectText = "Cat Fusion"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Parent = body

	return model, body
end

return ProceduralModelBuilder
