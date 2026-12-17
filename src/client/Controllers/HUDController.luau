--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local CatConfig = require(Shared:WaitForChild("CatConfig"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UpgradeConfig = require(Shared:WaitForChild("UpgradeConfig"))
local ZoneConfig = require(Shared:WaitForChild("ZoneConfig"))
local DailyStreakConfig = require(Shared:WaitForChild("DailyStreakConfig"))

local HatchAnimationController = require(script.Parent.HatchAnimationController)

local HUDController = {}

local localPlayer = Players.LocalPlayer
local currentProfile: Types.PlayerProfile? = nil
local initialized = false
local activeModalName: string? = nil

-- UI References
local coinsValueLabel: TextLabel
local gemsValueLabel: TextLabel
local rebirthsValueLabel: TextLabel
local dpsValueLabel: TextLabel
local boostBannerLabel: TextLabel
local boostPillFrame: Frame

local inventoryModal: Frame
local inventoryGrid: ScrollingFrame
local inventoryStatsLabel: TextLabel
local fusionBar: ScrollingFrame

local shopModal: Frame
local rebirthModal: Frame
local rebirthInfoLabel: TextLabel
local rebirthCostLabel: TextLabel

local playtimeModal: Frame
local playtimeList: ScrollingFrame

local fusionModal: Frame
local fusionList: ScrollingFrame
local fusionInfoLabel: TextLabel

local indexModal: Frame
local indexStatsLabel: TextLabel
local indexMilestonesFrame: Frame
local indexGrid: ScrollingFrame

local upgradeModal: Frame
local upgradeList: ScrollingFrame
local upgradeGemsLabel: TextLabel

local zoneModal: Frame
local zoneList: ScrollingFrame

local dailyModal: Frame
local dailyStreakFrame: Frame
local dailyInfoLabel: TextLabel
local dailyClaimBtn: TextButton
local dailyAutoBtn: TextButton
local dailyBtn: TextButton

local eggPreviewPanel: Frame
local eggPreviewTitle: TextLabel
local eggPreviewLuckLabel: TextLabel
local eggPreviewList: ScrollingFrame
local eggHatchBtn: TextButton
local eggAutoBtn: TextButton

local currentPreviewEggId: string? = nil
local autoHatchEggId: string? = nil
local lastAutoHatchTime = 0
local lastOddsFetchLuckKey = ""

local announcementBanner: Frame
local announcementLabel: TextLabel
local toastLabel: TextLabel
local autoClickBtn: TextButton

local AUTO_CLICK_UNLOCK_SECONDS = 300
local EGG_PREVIEW_RANGE = 16
local AUTO_HATCH_MAX_RANGE = 22
local AUTO_HATCH_INTERVAL = 1.25

local function formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local mins = math.floor(s / 60)
	local secs = s % 60
	return string.format("%02d:%02d", mins, secs)
end

local function formatNumber(n: number): string
	if n >= 1e9 then
		return string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.floor(n))
end

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function createPill(parent: Instance, title: string, accentColor: Color3): TextLabel
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(122, 36)
	pill.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	pill.BackgroundTransparency = 0.1
	pill.BorderSizePixel = 0
	pill.Parent = parent
	addCorner(pill, 18)

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 2
	stroke.Parent = pill

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -12, 1, 0)
	label.Position = UDim2.fromOffset(6, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = `{title}: 0`
	label.Parent = pill

	return label
end

local function createSideButton(parent: Instance, text: string, color: Color3, onClick: () -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(120, 46)
	btn.BackgroundColor3 = color
	btn.Text = text
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 15
	btn.AutoButtonColor = true
	btn.Parent = parent
	addCorner(btn, 14)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.65
	stroke.Thickness = 1.5
	stroke.Parent = btn

	btn.MouseButton1Click:Connect(onClick)
	return btn
end

local function createModalBase(parent: Instance, titleText: string, width: number, height: number): (Frame, Frame)
	local modal = Instance.new("Frame")
	modal.Size = UDim2.fromOffset(width, height)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 5
	modal.Parent = parent
	addCorner(modal, 18)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(71, 85, 105)
	stroke.Thickness = 2
	stroke.Parent = modal

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 52)
	header.BackgroundColor3 = Color3.fromRGB(30, 34, 48)
	header.BorderSizePixel = 0
	header.ZIndex = 6
	header.Parent = modal
	addCorner(header, 18)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -70, 1, 0)
	title.Position = UDim2.fromOffset(18, 0)
	title.BackgroundTransparency = 1
	title.Text = titleText
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 22
	title.TextColor3 = Color3.new(1, 1, 1)
	title.ZIndex = 7
	title.Parent = header

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(36, 36)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.Font = Enum.Font.GothamBlack
	closeBtn.TextSize = 18
	closeBtn.ZIndex = 7
	closeBtn.Parent = header
	addCorner(closeBtn, 10)

	closeBtn.MouseButton1Click:Connect(function()
		modal.Visible = false
		activeModalName = nil
	end)

	local body = Instance.new("Frame")
	body.Size = UDim2.new(1, -24, 1, -66)
	body.Position = UDim2.fromOffset(12, 58)
	body.BackgroundTransparency = 1
	body.ZIndex = 6
	body.Parent = modal

	return modal, body
end

local refreshFusionModal: () -> ()
local refreshIndexModal: () -> ()
local refreshUpgradeModal: () -> ()
local refreshZoneModal: () -> ()
local refreshDailyModal: () -> ()
local refreshEggPreviewOdds: (eggId: string) -> ()

local function toggleModal(name: string, targetModal: Frame)
	inventoryModal.Visible = false
	shopModal.Visible = false
	rebirthModal.Visible = false
	playtimeModal.Visible = false
	fusionModal.Visible = false
	indexModal.Visible = false
	upgradeModal.Visible = false
	zoneModal.Visible = false
	dailyModal.Visible = false

	if activeModalName == name then
		activeModalName = nil
	else
		activeModalName = name
		targetModal.Visible = true
		if name == "Fusion" then
			refreshFusionModal()
		elseif name == "Index" then
			refreshIndexModal()
		elseif name == "Upgrades" then
			refreshUpgradeModal()
		elseif name == "Zones" then
			refreshZoneModal()
		elseif name == "Daily" then
			refreshDailyModal()
		end
	end
end

local function openFusionModal()
	activeModalName = "Fusion"
	inventoryModal.Visible = false
	shopModal.Visible = false
	rebirthModal.Visible = false
	playtimeModal.Visible = false
	indexModal.Visible = false
	upgradeModal.Visible = false
	zoneModal.Visible = false
	dailyModal.Visible = false
	fusionModal.Visible = true
	refreshFusionModal()
end

refreshFusionModal = function()
	local profile = currentProfile
	if not profile or not fusionList then
		return
	end

	for _, child in ipairs(fusionList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local requiredCount = CatConfig.FUSION_REQUIRED_COUNT

	-- Count unlocked normal duplicates per CatId
	local counts: { [string]: number } = {}
	local highestLevels: { [string]: number } = {}
	for _, cat in ipairs(profile.Inventory) do
		if not cat.IsShiny and not cat.Locked then
			counts[cat.CatId] = (counts[cat.CatId] or 0) + 1
			highestLevels[cat.CatId] = math.max(highestLevels[cat.CatId] or 0, cat.Level)
		end
	end

	local catIds: { string } = {}
	for catId in pairs(counts) do
		table.insert(catIds, catId)
	end
	table.sort(catIds, function(a: string, b: string)
		local countA = counts[a] or 0
		local countB = counts[b] or 0
		if countA ~= countB then
			return countA > countB
		end
		return a < b
	end)

	if #catIds == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, 0, 0, 60)
		empty.BackgroundTransparency = 1
		empty.Text = "No duplicate cats yet — hatch more eggs to start fusing!"
		empty.TextColor3 = Color3.fromRGB(148, 163, 184)
		empty.Font = Enum.Font.GothamBold
		empty.TextSize = 14
		empty.TextWrapped = true
		empty.ZIndex = 8
		empty.Parent = fusionList
		return
	end

	for _, catId in ipairs(catIds) do
		local catDef = CatConfig.GetCat(catId)
		if catDef then
			local count = counts[catId] or 0
			local rarityInfo = CatConfig.GetRarity(catDef.Rarity)
			local ready = count >= requiredCount

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -12, 0, 66)
			row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
			row.BorderSizePixel = 0
			row.ZIndex = 7
			row.Parent = fusionList
			addCorner(row, 12)

			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = if ready then Color3.fromRGB(245, 158, 11) else rarityInfo.Color
			rowStroke.Thickness = if ready then 2 else 1
			rowStroke.Transparency = if ready then 0 else 0.5
			rowStroke.Parent = row

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(0.45, 0, 0, 22)
			nameLbl.Position = UDim2.fromOffset(12, 6)
			nameLbl.BackgroundTransparency = 1
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = `{catDef.DisplayName} ({rarityInfo.DisplayName})`
			nameLbl.TextColor3 = rarityInfo.Color
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 14
			nameLbl.ZIndex = 8
			nameLbl.Parent = row

			local progressLbl = Instance.new("TextLabel")
			progressLbl.Size = UDim2.new(0.45, 0, 0, 18)
			progressLbl.Position = UDim2.fromOffset(12, 30)
			progressLbl.BackgroundTransparency = 1
			progressLbl.TextXAlignment = Enum.TextXAlignment.Left
			progressLbl.Text = `Duplicates: {count}/{requiredCount}  •  Best Lv.{highestLevels[catId] or 1}`
			progressLbl.TextColor3 = if ready then Color3.fromRGB(134, 239, 172) else Color3.fromRGB(203, 213, 225)
			progressLbl.Font = Enum.Font.GothamSemibold
			progressLbl.TextSize = 12
			progressLbl.ZIndex = 8
			progressLbl.Parent = row

			local barBg = Instance.new("Frame")
			barBg.Size = UDim2.new(0.45, 0, 0, 8)
			barBg.Position = UDim2.fromOffset(12, 50)
			barBg.BackgroundColor3 = Color3.fromRGB(15, 17, 24)
			barBg.BorderSizePixel = 0
			barBg.ZIndex = 8
			barBg.Parent = row
			addCorner(barBg, 4)

			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.fromScale(math.clamp(count / requiredCount, 0, 1), 1)
			barFill.BackgroundColor3 = if ready then Color3.fromRGB(245, 158, 11) else rarityInfo.Color
			barFill.BorderSizePixel = 0
			barFill.ZIndex = 9
			barFill.Parent = barBg
			addCorner(barFill, 4)

			local fuseBtn = Instance.new("TextButton")
			fuseBtn.Size = UDim2.fromOffset(130, 40)
			fuseBtn.Position = UDim2.new(1, -12, 0.5, 0)
			fuseBtn.AnchorPoint = Vector2.new(1, 0.5)
			fuseBtn.BackgroundColor3 = if ready then Color3.fromRGB(245, 158, 11) else Color3.fromRGB(71, 85, 105)
			fuseBtn.Text = if ready then "FUSE ✨" else `Need {requiredCount - count} more`
			fuseBtn.TextColor3 = if ready then Color3.fromRGB(20, 15, 5) else Color3.fromRGB(203, 213, 225)
			fuseBtn.Font = Enum.Font.GothamBlack
			fuseBtn.TextSize = 13
			fuseBtn.AutoButtonColor = ready
			fuseBtn.Active = ready
			fuseBtn.ZIndex = 8
			fuseBtn.Parent = row
			addCorner(fuseBtn, 10)

			if ready then
				fuseBtn.MouseButton1Click:Connect(function()
					Remotes.GetEvent("RequestFuseCats"):FireServer(catId)
				end)
			end
		end
	end
end

local function refreshInventoryModal()
	local profile = currentProfile
	if not profile then
		return
	end

	for _, child in ipairs(inventoryGrid:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for _, child in ipairs(fusionBar:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	-- Count unlocked normal duplicates per CatId for Fusion Machine
	local fusableCounts: { [string]: number } = {}
	for _, cat in ipairs(profile.Inventory) do
		if not cat.IsShiny and not cat.Locked then
			fusableCounts[cat.CatId] = (fusableCounts[cat.CatId] or 0) + 1
		end
	end

	local hasFusable = false
	for catId, count in pairs(fusableCounts) do
		if count >= CatConfig.FUSION_REQUIRED_COUNT then
			hasFusable = true
			local catDef = CatConfig.GetCat(catId)
			local displayName = if catDef then catDef.DisplayName else catId
			local fuseBtn = Instance.new("TextButton")
			fuseBtn.Size = UDim2.fromOffset(185, 30)
			fuseBtn.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
			fuseBtn.Text = `Fuse {CatConfig.FUSION_REQUIRED_COUNT}x {displayName} → ✨`
			fuseBtn.TextColor3 = Color3.fromRGB(20, 15, 5)
			fuseBtn.Font = Enum.Font.GothamBlack
			fuseBtn.TextSize = 12
			fuseBtn.ZIndex = 8
			fuseBtn.Parent = fusionBar
			addCorner(fuseBtn, 8)
			fuseBtn.MouseButton1Click:Connect(function()
				Remotes.GetEvent("RequestFuseCats"):FireServer(catId)
			end)
		end
	end

	fusionBar.Visible = hasFusable
	if hasFusable then
		inventoryGrid.Size = UDim2.new(1, 0, 1, -74)
		inventoryGrid.Position = UDim2.fromOffset(0, 72)
	else
		inventoryGrid.Size = UDim2.new(1, 0, 1, -34)
		inventoryGrid.Position = UDim2.fromOffset(0, 32)
	end

	local equippedSet: { [string]: boolean } = {}
	for _, uid in ipairs(profile.EquippedUIDs) do
		equippedSet[uid] = true
	end

	local topLevel = 1
	for _, cat in ipairs(profile.Inventory) do
		if cat.Level > topLevel then
			topLevel = cat.Level
		end
	end

	inventoryStatsLabel.Text =
		`Equipped: {#profile.EquippedUIDs}/{profile.MaxEquip}  |  Bag: {#profile.Inventory}/{profile.MaxInventory}  |  Best Lv: {topLevel}  |  Reroll Tokens: {profile.TraitRerollTokens}`

	local sorted = table.clone(profile.Inventory)
	table.sort(sorted, function(a: Types.CatInstance, b: Types.CatInstance)
		return Formulas.GetCatEffectivePower(a) > Formulas.GetCatEffectivePower(b)
	end)

	for _, cat in ipairs(sorted) do
		local catDef = CatConfig.GetCat(cat.CatId) or CatConfig.Cats.OrangeTabby
		local rarityInfo = CatConfig.GetRarity(catDef.Rarity)
		local isEquipped = equippedSet[cat.UID] == true
		local power = math.floor(Formulas.GetCatEffectivePower(cat))

		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		card.BorderSizePixel = 0
		card.ZIndex = 7
		card.Parent = inventoryGrid
		addCorner(card, 12)

		local stroke = Instance.new("UIStroke")
		stroke.Color = if isEquipped then Color3.fromRGB(34, 197, 94) else rarityInfo.Color
		stroke.Thickness = if isEquipped then 3 else 1.5
		stroke.Parent = card

		local nameText = if cat.IsShiny then `✨ {catDef.DisplayName}` else catDef.DisplayName
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(1, -10, 0, 24)
		nameLbl.Position = UDim2.fromOffset(5, 6)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = nameText
		nameLbl.TextColor3 = rarityInfo.Color
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextScaled = true
		nameLbl.ZIndex = 8
		nameLbl.Parent = card

		local traitText = if cat.Trait then CatConfig.GetTrait(cat.Trait).DisplayName else "No Trait"
		local nextXP = Formulas.GetXPForNextLevel(cat.Level)
		local lvText = if cat.Level >= CatConfig.MAX_CAT_LEVEL
			then `Lv.{cat.Level} (MAX)`
			else `Lv.{cat.Level} ({cat.XP}/{nextXP})`
		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, -10, 0, 32)
		infoLbl.Position = UDim2.fromOffset(5, 30)
		infoLbl.BackgroundTransparency = 1
		infoLbl.Text = `PWR: {formatNumber(power)} | {lvText}\n{traitText}{if cat.Locked then " 🔒" else ""}`
		infoLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
		infoLbl.Font = Enum.Font.GothamSemibold
		infoLbl.TextSize = 11
		infoLbl.ZIndex = 8
		infoLbl.Parent = card

		-- XP progress bar toward the next level (1-50)
		local xpBg = Instance.new("Frame")
		xpBg.Size = UDim2.new(1, -10, 0, 5)
		xpBg.Position = UDim2.fromOffset(5, 64)
		xpBg.BackgroundColor3 = Color3.fromRGB(15, 17, 24)
		xpBg.BorderSizePixel = 0
		xpBg.ZIndex = 8
		xpBg.Parent = card
		addCorner(xpBg, 3)

		local xpFill = Instance.new("Frame")
		xpFill.Size = UDim2.fromScale(Formulas.GetCatXPProgress(cat), 1)
		xpFill.BackgroundColor3 = if cat.Level >= CatConfig.MAX_CAT_LEVEL
			then Color3.fromRGB(250, 204, 21)
			else Color3.fromRGB(56, 189, 248)
		xpFill.BorderSizePixel = 0
		xpFill.ZIndex = 9
		xpFill.Parent = xpBg
		addCorner(xpFill, 3)

		local equipBtn = Instance.new("TextButton")
		equipBtn.Size = UDim2.new(0.46, 0, 0, 26)
		equipBtn.Position = UDim2.new(0.03, 0, 1, -60)
		equipBtn.BackgroundColor3 = if isEquipped
			then Color3.fromRGB(234, 179, 8)
			else Color3.fromRGB(34, 197, 94)
		equipBtn.Text = if isEquipped then "Unequip" else "Equip"
		equipBtn.TextColor3 = Color3.new(1, 1, 1)
		equipBtn.Font = Enum.Font.GothamBold
		equipBtn.TextSize = 11
		equipBtn.ZIndex = 8
		equipBtn.Parent = card
		addCorner(equipBtn, 6)
		equipBtn.MouseButton1Click:Connect(function()
			local ev = if isEquipped then "RequestUnequipCat" else "RequestEquipCat"
			Remotes.GetEvent(ev :: any):FireServer(cat.UID)
		end)

		local rerollBtn = Instance.new("TextButton")
		rerollBtn.Size = UDim2.new(0.46, 0, 0, 26)
		rerollBtn.Position = UDim2.new(0.51, 0, 1, -60)
		rerollBtn.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
		rerollBtn.Text = "Reroll"
		rerollBtn.TextColor3 = Color3.new(1, 1, 1)
		rerollBtn.Font = Enum.Font.GothamBold
		rerollBtn.TextSize = 11
		rerollBtn.ZIndex = 8
		rerollBtn.Parent = card
		addCorner(rerollBtn, 6)
		rerollBtn.MouseButton1Click:Connect(function()
			Remotes.GetEvent("RequestTraitReroll"):FireServer(cat.UID)
		end)

		local lockBtn = Instance.new("TextButton")
		lockBtn.Size = UDim2.new(0.46, 0, 0, 24)
		lockBtn.Position = UDim2.new(0.03, 0, 1, -30)
		lockBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
		lockBtn.Text = if cat.Locked then "Unlock" else "Lock"
		lockBtn.TextColor3 = Color3.new(1, 1, 1)
		lockBtn.Font = Enum.Font.GothamBold
		lockBtn.TextSize = 11
		lockBtn.ZIndex = 8
		lockBtn.Parent = card
		addCorner(lockBtn, 6)
		lockBtn.MouseButton1Click:Connect(function()
			Remotes.GetEvent("RequestToggleLockCat"):FireServer(cat.UID)
		end)

		local sellBtn = Instance.new("TextButton")
		sellBtn.Size = UDim2.new(0.46, 0, 0, 24)
		sellBtn.Position = UDim2.new(0.51, 0, 1, -30)
		sellBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
		sellBtn.Text = "Sell"
		sellBtn.TextColor3 = Color3.new(1, 1, 1)
		sellBtn.Font = Enum.Font.GothamBold
		sellBtn.TextSize = 11
		sellBtn.ZIndex = 8
		sellBtn.Parent = card
		addCorner(sellBtn, 6)
		sellBtn.MouseButton1Click:Connect(function()
			Remotes.GetEvent("RequestDeleteCat"):FireServer(cat.UID)
		end)
	end
end

local function syncZoneDoors(profile: Types.PlayerProfile)
	local zones = Workspace:FindFirstChild("Zones")
	if not zones then
		return
	end

	local unlockedSet: { [string]: boolean } = {}
	for _, zoneId in ipairs(profile.UnlockedZones) do
		unlockedSet[zoneId] = true
	end

	for _, zoneFolder in ipairs(zones:GetChildren()) do
		local door = zoneFolder:FindFirstChild("Door")
		if door and door:IsA("BasePart") then
			local unlocked = unlockedSet[zoneFolder.Name] == true
			door.CanCollide = not unlocked
			door.Transparency = if unlocked then 0.88 else 0.45

			local billboard = door:FindFirstChild("DoorBillboard")
			if billboard and billboard:IsA("BillboardGui") then
				billboard.Enabled = not unlocked
			end

			local prompt = door:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not unlocked
			end
		end
	end
end

local function applyWalkSpeed(profile: Types.PlayerProfile)
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then
		humanoid.WalkSpeed = Formulas.GetProfileWalkSpeed(profile)
	end
end

local function upgradeEffectText(def: UpgradeConfig.UpgradeDefinition, level: number): string
	if def.Id == "MaxEquip" then
		return `+{math.floor(level * def.ValuePerLevel)} equip slots`
	elseif def.Id == "MaxInventory" then
		return `+{math.floor(level * def.ValuePerLevel)} bag slots`
	elseif def.Id == "ClickPower" then
		return `+{math.floor(level * def.ValuePerLevel * 100)}% click damage`
	end
	return `+{string.format("%.1f", level * def.ValuePerLevel)} walk speed`
end

refreshUpgradeModal = function()
	local profile = currentProfile
	if not profile or not upgradeList then
		return
	end

	for _, child in ipairs(upgradeList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	upgradeGemsLabel.Text = `💎 Gems: {formatNumber(profile.Gems)}  •  Permanent upgrades (kept through Rebirth)`

	for _, def in ipairs(UpgradeConfig.Upgrades) do
		local level = profile.UpgradeLevels[def.Id] or 0
		local maxed = level >= def.MaxLevel
		local cost = UpgradeConfig.GetCost(def.Id, level)
		local affordable = profile.Gems >= cost

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -12, 0, 76)
		row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		row.BorderSizePixel = 0
		row.ZIndex = 7
		row.Parent = upgradeList
		addCorner(row, 12)

		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = def.AccentColor
		rowStroke.Thickness = if maxed then 1 else 2
		rowStroke.Transparency = if maxed then 0.5 else 0
		rowStroke.Parent = row

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.62, 0, 0, 22)
		nameLbl.Position = UDim2.fromOffset(12, 6)
		nameLbl.BackgroundTransparency = 1
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Text = `{def.DisplayName}  Lv.{level}/{def.MaxLevel}`
		nameLbl.TextColor3 = def.AccentColor
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 15
		nameLbl.ZIndex = 8
		nameLbl.Parent = row

		local effectLbl = Instance.new("TextLabel")
		effectLbl.Size = UDim2.new(0.62, 0, 0, 18)
		effectLbl.Position = UDim2.fromOffset(12, 29)
		effectLbl.BackgroundTransparency = 1
		effectLbl.TextXAlignment = Enum.TextXAlignment.Left
		effectLbl.Text = if maxed
			then `{upgradeEffectText(def, level)}  •  MAXED OUT`
			else `{upgradeEffectText(def, level)}  →  {upgradeEffectText(def, level + 1)}`
		effectLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
		effectLbl.Font = Enum.Font.GothamSemibold
		effectLbl.TextSize = 12
		effectLbl.ZIndex = 8
		effectLbl.Parent = row

		local costLbl = Instance.new("TextLabel")
		costLbl.Size = UDim2.new(0.62, 0, 0, 18)
		costLbl.Position = UDim2.fromOffset(12, 50)
		costLbl.BackgroundTransparency = 1
		costLbl.TextXAlignment = Enum.TextXAlignment.Left
		costLbl.Text = if maxed then def.Description else `{def.Description}  •  Cost: {formatNumber(cost)} Gems`
		costLbl.TextColor3 = if maxed
			then Color3.fromRGB(148, 163, 184)
			elseif affordable then Color3.fromRGB(250, 204, 21)
			else Color3.fromRGB(248, 113, 113)
		costLbl.Font = Enum.Font.Gotham
		costLbl.TextSize = 11
		costLbl.ZIndex = 8
		costLbl.Parent = row

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.fromOffset(126, 42)
		buyBtn.Position = UDim2.new(1, -12, 0.5, 0)
		buyBtn.AnchorPoint = Vector2.new(1, 0.5)
		buyBtn.BackgroundColor3 = if maxed
			then Color3.fromRGB(71, 85, 105)
			elseif affordable then def.AccentColor
			else Color3.fromRGB(120, 53, 15)
		buyBtn.Text = if maxed then "MAX" else `💎 {formatNumber(cost)}`
		buyBtn.TextColor3 = Color3.new(1, 1, 1)
		buyBtn.Font = Enum.Font.GothamBlack
		buyBtn.TextSize = 13
		buyBtn.AutoButtonColor = not maxed
		buyBtn.ZIndex = 8
		buyBtn.Parent = row
		addCorner(buyBtn, 10)

		if not maxed then
			buyBtn.MouseButton1Click:Connect(function()
				Remotes.GetEvent("RequestBuyUpgrade"):FireServer(def.Id)
			end)
		end
	end
end

refreshZoneModal = function()
	local profile = currentProfile
	if not profile or not zoneList then
		return
	end

	for _, child in ipairs(zoneList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local unlockedSet: { [string]: boolean } = {}
	for _, zoneId in ipairs(profile.UnlockedZones) do
		unlockedSet[zoneId] = true
	end

	for _, zone in ipairs(ZoneConfig.Zones) do
		local unlocked = unlockedSet[zone.ZoneId] == true

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -12, 0, 64)
		row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		row.BorderSizePixel = 0
		row.ZIndex = 7
		row.Parent = zoneList
		addCorner(row, 12)

		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = if unlocked then zone.AccentColor else Color3.fromRGB(71, 85, 105)
		rowStroke.Thickness = if unlocked then 2 else 1
		rowStroke.Transparency = if unlocked then 0 else 0.4
		rowStroke.Parent = row

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.6, 0, 0, 22)
		nameLbl.Position = UDim2.fromOffset(12, 7)
		nameLbl.BackgroundTransparency = 1
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Text = if unlocked then `{zone.DisplayName}  ✅` else `{zone.DisplayName}  🔒`
		nameLbl.TextColor3 = if unlocked then zone.AccentColor else Color3.fromRGB(148, 163, 184)
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 15
		nameLbl.ZIndex = 8
		nameLbl.Parent = row

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(0.6, 0, 0, 18)
		infoLbl.Position = UDim2.fromOffset(12, 32)
		infoLbl.BackgroundTransparency = 1
		infoLbl.TextXAlignment = Enum.TextXAlignment.Left
		infoLbl.Text = if unlocked
			then `HP x{zone.HPMultiplier}  •  Coins x{zone.CoinMultiplier}`
			else `Unlock at the door for {formatNumber(zone.DoorPrice)} Coins`
		infoLbl.TextColor3 = Color3.fromRGB(203, 213, 225)
		infoLbl.Font = Enum.Font.GothamSemibold
		infoLbl.TextSize = 11
		infoLbl.ZIndex = 8
		infoLbl.Parent = row

		local actionBtn = Instance.new("TextButton")
		actionBtn.Size = UDim2.fromOffset(120, 40)
		actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
		actionBtn.AnchorPoint = Vector2.new(1, 0.5)
		actionBtn.BackgroundColor3 = if unlocked then Color3.fromRGB(6, 182, 212) else Color3.fromRGB(71, 85, 105)
		actionBtn.Text = if unlocked then "Teleport" else "Locked"
		actionBtn.TextColor3 = Color3.new(1, 1, 1)
		actionBtn.Font = Enum.Font.GothamBlack
		actionBtn.TextSize = 13
		actionBtn.AutoButtonColor = unlocked
		actionBtn.ZIndex = 8
		actionBtn.Parent = row
		addCorner(actionBtn, 10)

		if unlocked then
			actionBtn.MouseButton1Click:Connect(function()
				Remotes.GetEvent("RequestTeleportZone"):FireServer(zone.ZoneId)
			end)
		end
	end
end

local function formatCountdown(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local hours = math.floor(s / 3600)
	local mins = math.floor((s % 3600) / 60)
	local secs = s % 60
	return string.format("%02d:%02d:%02d", hours, mins, secs)
end

local function updateDailyLabels(profile: Types.PlayerProfile, state: DailyStreakConfig.DailyStreakState)
	if not dailyInfoLabel or not dailyClaimBtn or not dailyAutoBtn then
		return
	end

	local upcomingReward = DailyStreakConfig.GetReward(state.NextStreak)
	dailyInfoLabel.Text =
		`Streak: {profile.DailyReward.Streak} day(s)  •  Total claims: {profile.DailyReward.TotalClaims}\nNext (Day {upcomingReward.Day}): {DailyStreakConfig.GetRewardText(upcomingReward)}`

	if state.Claimable then
		dailyClaimBtn.Text = `🎁 Claim Day {upcomingReward.Day}`
		dailyClaimBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
		dailyClaimBtn.AutoButtonColor = true
		dailyClaimBtn.Active = true
	else
		dailyClaimBtn.Text = `Next in {formatCountdown(state.SecondsRemaining)}`
		dailyClaimBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
		dailyClaimBtn.AutoButtonColor = false
		dailyClaimBtn.Active = false
	end

	dailyAutoBtn.Text = if profile.DailyReward.AutoClaim then "Auto-Claim: ON ✅" else "Auto-Claim: OFF"
	dailyAutoBtn.BackgroundColor3 = if profile.DailyReward.AutoClaim
		then Color3.fromRGB(22, 163, 74)
		else Color3.fromRGB(71, 85, 105)
end

refreshDailyModal = function()
	local profile = currentProfile
	if not profile or not dailyStreakFrame then
		return
	end

	for _, child in ipairs(dailyStreakFrame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local state = DailyStreakConfig.GetStreakState(
		profile.DailyReward.LastClaimTime,
		profile.DailyReward.Streak,
		os.time()
	)
	updateDailyLabels(profile, state)

	local upcomingDay = ((state.NextStreak - 1) % DailyStreakConfig.CycleDays) + 1

	for _, reward in ipairs(DailyStreakConfig.Rewards) do
		local isDone = reward.Day < upcomingDay
		local isToday = reward.Day == upcomingDay

		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(128, 118)
		card.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		card.BorderSizePixel = 0
		card.ZIndex = 7
		card.Parent = dailyStreakFrame
		addCorner(card, 12)

		local stroke = Instance.new("UIStroke")
		stroke.Color = if isToday then Color3.fromRGB(250, 204, 21) elseif isDone then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(71, 85, 105)
		stroke.Thickness = if isToday then 3 else 1.5
		stroke.Transparency = if isDone then 0.35 else 0
		stroke.Parent = card

		local dayLbl = Instance.new("TextLabel")
		dayLbl.Size = UDim2.new(1, 0, 0, 26)
		dayLbl.Position = UDim2.fromOffset(0, 6)
		dayLbl.BackgroundTransparency = 1
		dayLbl.Text = if isToday then `⭐ Day {reward.Day}` else `Day {reward.Day}`
		dayLbl.TextColor3 = if isToday then Color3.fromRGB(253, 224, 71) else Color3.fromRGB(226, 232, 240)
		dayLbl.Font = Enum.Font.GothamBlack
		dayLbl.TextSize = 16
		dayLbl.ZIndex = 8
		dayLbl.Parent = card

		local rewardLbl = Instance.new("TextLabel")
		rewardLbl.Size = UDim2.new(1, -12, 0, 46)
		rewardLbl.Position = UDim2.fromOffset(6, 32)
		rewardLbl.BackgroundTransparency = 1
		rewardLbl.TextWrapped = true
		rewardLbl.Text = DailyStreakConfig.GetRewardText(reward)
		rewardLbl.TextColor3 = Color3.fromRGB(203, 213, 225)
		rewardLbl.Font = Enum.Font.GothamSemibold
		rewardLbl.TextSize = 11
		rewardLbl.ZIndex = 8
		rewardLbl.Parent = card

		local stateLbl = Instance.new("TextLabel")
		stateLbl.Size = UDim2.new(1, 0, 0, 20)
		stateLbl.Position = UDim2.fromOffset(0, 84)
		stateLbl.BackgroundTransparency = 1
		stateLbl.Text = if isDone then "✓ Claimed" elseif isToday then "TODAY" else "🔒 Locked"
		stateLbl.TextColor3 = if isDone then Color3.fromRGB(134, 239, 172) elseif isToday then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(100, 116, 139)
		stateLbl.Font = Enum.Font.GothamBold
		stateLbl.TextSize = 12
		stateLbl.ZIndex = 8
		stateLbl.Parent = card
	end
end

local function refreshHUD()
	local profile = currentProfile
	if not profile then
		return
	end

	localPlayer:SetAttribute("TotalEggsHatched", profile.TotalEggsHatched)
	syncZoneDoors(profile)

	coinsValueLabel.Text = `Coins: {formatNumber(profile.Coins)}`
	gemsValueLabel.Text = `Gems: {formatNumber(profile.Gems)}`
	rebirthsValueLabel.Text = `Rebirths: {profile.Rebirths}`
	dpsValueLabel.Text = `DPS: {formatNumber(Formulas.GetPlayerTotalDPS(profile))}`

	local cost = Formulas.GetRebirthCost(profile.Rebirths)
	rebirthInfoLabel.Text =
		`Current Rebirths: {profile.Rebirths}\nBonus: +{profile.Rebirths * 50}% DPS & +{profile.Rebirths * 25}% Coins`
	rebirthCostLabel.Text = `Next Rebirth Cost: {formatNumber(cost)} Coins`

	refreshInventoryModal()
	if fusionModal.Visible then
		refreshFusionModal()
	end
	if indexModal.Visible then
		refreshIndexModal()
	end
	if upgradeModal.Visible then
		refreshUpgradeModal()
	end
	if zoneModal.Visible then
		refreshZoneModal()
	end
	if dailyModal.Visible then
		refreshDailyModal()
	end
	if dailyBtn then
		local dailyState = DailyStreakConfig.GetStreakState(
			profile.DailyReward.LastClaimTime,
			profile.DailyReward.Streak,
			os.time()
		)
		dailyBtn.Text = if dailyState.Claimable then "Daily Gift ✅" else "Daily Gift 🎁"
		dailyBtn.BackgroundColor3 = if dailyState.Claimable
			then Color3.fromRGB(34, 197, 94)
			else Color3.fromRGB(245, 158, 11)
	end
	applyWalkSpeed(profile)
	if currentPreviewEggId then
		refreshEggPreviewOdds(currentPreviewEggId)
	end
end

refreshIndexModal = function()
	local profile = currentProfile
	if not profile or not indexGrid then
		return
	end

	for _, child in ipairs(indexMilestonesFrame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for _, child in ipairs(indexGrid:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local normalCount = 0
	local shinyCount = 0
	local totalCats = 0
	local allCats: { Types.CatDefinition } = {}

	for _, catDef in pairs(CatConfig.Cats) do
		totalCats += 1
		table.insert(allCats, catDef)
		if profile.DiscoveredCats[catDef.Id] then
			normalCount += 1
		end
		if profile.DiscoveredShinyCats[catDef.Id] then
			shinyCount += 1
		end
	end

	local permLuckPct = math.floor(Formulas.GetProfileIndexLuckBonus(profile) * 100 + 0.5)
	indexStatsLabel.Text =
		`Discovered: {normalCount}/{totalCats}  |  Shiny: {shinyCount}/{totalCats}  |  Index Luck: +{permLuckPct}%`

	-- Milestone Reward Rows
	for _, milestone in ipairs(CatConfig.IndexMilestones) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 38)
		row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		row.ZIndex = 7
		row.Parent = indexMilestonesFrame
		addCorner(row, 8)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.68, 0, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Text = `{milestone.Label} → {milestone.RewardText}`
		lbl.ZIndex = 8
		lbl.Parent = row

		local progress = if milestone.IsShiny then shinyCount else normalCount
		local claimed = profile.ClaimedIndexMilestones[milestone.Id] == true
		local ready = not claimed and progress >= milestone.RequiredCount

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(92, 26)
		btn.Position = UDim2.new(1, -8, 0.5, 0)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.BackgroundColor3 = if claimed
			then Color3.fromRGB(71, 85, 105)
			elseif ready then Color3.fromRGB(34, 197, 94)
			else Color3.fromRGB(51, 65, 85)
		btn.Text = if claimed
			then "Claimed ✓"
			elseif ready then "Claim!"
			else `{progress}/{milestone.RequiredCount}`
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Font = Enum.Font.GothamBlack
		btn.TextSize = 12
		btn.AutoButtonColor = ready
		btn.ZIndex = 8
		btn.Parent = row
		addCorner(btn, 6)

		if ready then
			btn.MouseButton1Click:Connect(function()
				Remotes.GetEvent("RequestClaimIndexMilestone"):FireServer(milestone.Id)
			end)
		end
	end

	-- Sort all 8 breeds by Rarity Order then BasePower
	table.sort(allCats, function(a: Types.CatDefinition, b: Types.CatDefinition)
		local orderA = CatConfig.GetRarity(a.Rarity).Order
		local orderB = CatConfig.GetRarity(b.Rarity).Order
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.BasePower < b.BasePower
	end)

	for _, catDef in ipairs(allCats) do
		local rarityInfo = CatConfig.GetRarity(catDef.Rarity)
		local discovered = profile.DiscoveredCats[catDef.Id] == true
		local shinyDiscovered = profile.DiscoveredShinyCats[catDef.Id] == true

		local card = Instance.new("Frame")
		card.BackgroundColor3 = if discovered
			then Color3.fromRGB(30, 33, 46)
			else Color3.fromRGB(20, 22, 30)
		card.ZIndex = 7
		card.Parent = indexGrid
		addCorner(card, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Color = if discovered then rarityInfo.Color else Color3.fromRGB(51, 65, 85)
		stroke.Thickness = if discovered then 2 else 1
		stroke.Parent = card

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -10, 0, 26)
		title.Position = UDim2.fromOffset(5, 8)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.TextColor3 = if discovered then rarityInfo.Color else Color3.fromRGB(100, 116, 139)
		title.Text = if discovered then catDef.DisplayName else "???"
		title.ZIndex = 8
		title.Parent = card

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -10, 0, 46)
		sub.Position = UDim2.fromOffset(5, 36)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamSemibold
		sub.TextSize = 11
		sub.TextColor3 = if discovered then Color3.fromRGB(226, 232, 240) else Color3.fromRGB(100, 116, 139)
		sub.Text = if discovered
			then `{rarityInfo.DisplayName}\nBase PWR: {catDef.BasePower}\n{if shinyDiscovered then "✨ Shiny Found" else "Shiny: ???"}`
			else `{rarityInfo.DisplayName}\nUndiscovered`
		sub.ZIndex = 8
		sub.Parent = card
	end
end

local function showToast(title: string, message: string, isError: boolean?)
	toastLabel.Text = `{title}: {message}`
	toastLabel.BackgroundColor3 = if isError
		then Color3.fromRGB(185, 28, 28)
		else Color3.fromRGB(22, 163, 74)
	toastLabel.Visible = true
	task.delay(3, function()
		if toastLabel.Text == `{title}: {message}` then
			toastLabel.Visible = false
		end
	end)
end

local function showGlobalAnnouncement(message: string, duration: number?)
	announcementLabel.Text = `★ {message} ★`
	announcementBanner.Visible = true
	announcementBanner.Position = UDim2.fromScale(0.5, -0.08)

	local slideIn = TweenService:Create(
		announcementBanner,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.13) }
	)
	slideIn:Play()

	task.delay(duration or 7, function()
		local slideOut = TweenService:Create(
			announcementBanner,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, -0.1) }
		)
		slideOut:Play()
		slideOut.Completed:Connect(function()
			announcementBanner.Visible = false
		end)
	end)
end

local function buildUI()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CatSimHUD"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 5
	screenGui.Parent = playerGui

	-- Top Currency Bar (centered to avoid Roblox top-left CoreGui icons)
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.fromOffset(740, 40)
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Position = UDim2.fromScale(0.5, 0.02)
	topBar.BackgroundTransparency = 1
	topBar.Parent = screenGui

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	topLayout.Padding = UDim.new(0, 8)
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.Parent = topBar

	coinsValueLabel = createPill(topBar, "Coins", Color3.fromRGB(250, 204, 21))
	gemsValueLabel = createPill(topBar, "Gems", Color3.fromRGB(56, 189, 248))
	rebirthsValueLabel = createPill(topBar, "Rebirths", Color3.fromRGB(168, 85, 247))
	dpsValueLabel = createPill(topBar, "DPS", Color3.fromRGB(248, 113, 113))

	-- Active Boost Timers Pill
	boostPillFrame = Instance.new("Frame")
	boostPillFrame.Size = UDim2.fromOffset(210, 36)
	boostPillFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	boostPillFrame.BackgroundTransparency = 0.1
	boostPillFrame.Visible = false
	boostPillFrame.Parent = topBar
	addCorner(boostPillFrame, 18)

	local boostStroke = Instance.new("UIStroke")
	boostStroke.Color = Color3.fromRGB(34, 197, 94)
	boostStroke.Thickness = 2
	boostStroke.Parent = boostPillFrame

	boostBannerLabel = Instance.new("TextLabel")
	boostBannerLabel.Size = UDim2.new(1, -16, 1, 0)
	boostBannerLabel.Position = UDim2.fromOffset(8, 0)
	boostBannerLabel.BackgroundTransparency = 1
	boostBannerLabel.Font = Enum.Font.GothamBold
	boostBannerLabel.TextSize = 13
	boostBannerLabel.TextColor3 = Color3.fromRGB(134, 239, 172)
	boostBannerLabel.Text = ""
	boostBannerLabel.Parent = boostPillFrame

	-- Right-Side Action Buttons
	local sideBar = Instance.new("Frame")
	sideBar.Size = UDim2.fromOffset(268, 290)
	sideBar.Position = UDim2.new(1, -16, 0.5, 0)
	sideBar.AnchorPoint = Vector2.new(1, 0.5)
	sideBar.BackgroundTransparency = 1
	sideBar.Parent = screenGui

	local sideLayout = Instance.new("UIGridLayout")
	sideLayout.CellSize = UDim2.fromOffset(126, 46)
	sideLayout.CellPadding = UDim2.fromOffset(8, 8)
	sideLayout.FillDirection = Enum.FillDirection.Horizontal
	sideLayout.FillDirectionMaxCells = 2
	sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sideLayout.Parent = sideBar

	-- Modals
	local invBody: Frame
	inventoryModal, invBody = createModalBase(screenGui, "Cat Inventory", 620, 440)
	inventoryStatsLabel = Instance.new("TextLabel")
	inventoryStatsLabel.Size = UDim2.new(1, 0, 0, 26)
	inventoryStatsLabel.BackgroundTransparency = 1
	inventoryStatsLabel.Font = Enum.Font.GothamBold
	inventoryStatsLabel.TextSize = 14
	inventoryStatsLabel.TextColor3 = Color3.fromRGB(203, 213, 225)
	inventoryStatsLabel.ZIndex = 7
	inventoryStatsLabel.Parent = invBody

	fusionBar = Instance.new("ScrollingFrame")
	fusionBar.Size = UDim2.new(1, 0, 0, 36)
	fusionBar.Position = UDim2.fromOffset(0, 30)
	fusionBar.BackgroundTransparency = 1
	fusionBar.ScrollingDirection = Enum.ScrollingDirection.X
	fusionBar.AutomaticCanvasSize = Enum.AutomaticSize.X
	fusionBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	fusionBar.ScrollBarThickness = 4
	fusionBar.Visible = false
	fusionBar.ZIndex = 7
	fusionBar.Parent = invBody

	local fusionLayout = Instance.new("UIListLayout")
	fusionLayout.FillDirection = Enum.FillDirection.Horizontal
	fusionLayout.Padding = UDim.new(0, 8)
	fusionLayout.Parent = fusionBar

	inventoryGrid = Instance.new("ScrollingFrame")
	inventoryGrid.Size = UDim2.new(1, 0, 1, -34)
	inventoryGrid.Position = UDim2.fromOffset(0, 32)
	inventoryGrid.BackgroundTransparency = 1
	inventoryGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	inventoryGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
	inventoryGrid.ScrollBarThickness = 6
	inventoryGrid.ZIndex = 7
	inventoryGrid.Parent = invBody

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(138, 138)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.Parent = inventoryGrid

	-- Shop Modal
	local shopBody: Frame
	shopModal, shopBody = createModalBase(screenGui, "Robux Shop & Boosts", 520, 400)
	local shopScroll = Instance.new("ScrollingFrame")
	shopScroll.Size = UDim2.fromScale(1, 1)
	shopScroll.BackgroundTransparency = 1
	shopScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	shopScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	shopScroll.ScrollBarThickness = 6
	shopScroll.ZIndex = 7
	shopScroll.Parent = shopBody

	local shopListLayout = Instance.new("UIListLayout")
	shopListLayout.Padding = UDim.new(0, 10)
	shopListLayout.Parent = shopScroll

	for _, product in ipairs(MonetizationConfig.Products) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -12, 0, 72)
		row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		row.BorderSizePixel = 0
		row.ZIndex = 7
		row.Parent = shopScroll
		addCorner(row, 12)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(0.68, 0, 0, 28)
		title.Position = UDim2.fromOffset(14, 8)
		title.BackgroundTransparency = 1
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 17
		title.TextColor3 = product.AccentColor
		title.Text = product.DisplayName
		title.ZIndex = 8
		title.Parent = row

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(0.68, 0, 0, 28)
		desc.Position = UDim2.fromOffset(14, 36)
		desc.BackgroundTransparency = 1
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 13
		desc.TextColor3 = Color3.fromRGB(203, 213, 225)
		desc.Text = product.Description
		desc.ZIndex = 8
		desc.Parent = row

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.fromOffset(115, 42)
		buyBtn.Position = UDim2.new(1, -14, 0.5, 0)
		buyBtn.AnchorPoint = Vector2.new(1, 0.5)
		buyBtn.BackgroundColor3 = product.AccentColor
		buyBtn.Text = `R$ {product.RobuxPrice}`
		buyBtn.TextColor3 = Color3.new(1, 1, 1)
		buyBtn.Font = Enum.Font.GothamBlack
		buyBtn.TextSize = 16
		buyBtn.ZIndex = 8
		buyBtn.Parent = row
		addCorner(buyBtn, 10)
		buyBtn.MouseButton1Click:Connect(function()
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
		end)
	end

	-- Rebirth Modal
	local rebirthBody: Frame
	rebirthModal, rebirthBody = createModalBase(screenGui, "Rebirth", 400, 260)
	rebirthInfoLabel = Instance.new("TextLabel")
	rebirthInfoLabel.Size = UDim2.new(1, 0, 0, 64)
	rebirthInfoLabel.Position = UDim2.fromOffset(0, 12)
	rebirthInfoLabel.BackgroundTransparency = 1
	rebirthInfoLabel.Font = Enum.Font.GothamBold
	rebirthInfoLabel.TextSize = 16
	rebirthInfoLabel.TextColor3 = Color3.new(1, 1, 1)
	rebirthInfoLabel.ZIndex = 7
	rebirthInfoLabel.Parent = rebirthBody

	rebirthCostLabel = Instance.new("TextLabel")
	rebirthCostLabel.Size = UDim2.new(1, 0, 0, 32)
	rebirthCostLabel.Position = UDim2.fromOffset(0, 82)
	rebirthCostLabel.BackgroundTransparency = 1
	rebirthCostLabel.Font = Enum.Font.GothamBlack
	rebirthCostLabel.TextSize = 18
	rebirthCostLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
	rebirthCostLabel.ZIndex = 7
	rebirthCostLabel.Parent = rebirthBody

	local rebirthBtn = Instance.new("TextButton")
	rebirthBtn.Size = UDim2.fromOffset(220, 48)
	rebirthBtn.Position = UDim2.new(0.5, 0, 1, -20)
	rebirthBtn.AnchorPoint = Vector2.new(0.5, 1)
	rebirthBtn.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
	rebirthBtn.Text = "Rebirth Now!"
	rebirthBtn.TextColor3 = Color3.new(1, 1, 1)
	rebirthBtn.Font = Enum.Font.GothamBlack
	rebirthBtn.TextSize = 18
	rebirthBtn.ZIndex = 7
	rebirthBtn.Parent = rebirthBody
	addCorner(rebirthBtn, 12)
	rebirthBtn.MouseButton1Click:Connect(function()
		Remotes.GetEvent("RequestRebirth"):FireServer()
	end)

	-- Playtime Rewards Modal
	local playtimeBody: Frame
	playtimeModal, playtimeBody = createModalBase(screenGui, "Playtime Rewards", 480, 390)
	playtimeList = Instance.new("ScrollingFrame")
	playtimeList.Size = UDim2.fromScale(1, 1)
	playtimeList.BackgroundTransparency = 1
	playtimeList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	playtimeList.CanvasSize = UDim2.new(0, 0, 0, 0)
	playtimeList.ScrollBarThickness = 6
	playtimeList.ZIndex = 7
	playtimeList.Parent = playtimeBody

	local ptLayout = Instance.new("UIListLayout")
	ptLayout.Padding = UDim.new(0, 8)
	ptLayout.Parent = playtimeList

	for _, milestone in ipairs(MonetizationConfig.PlaytimeMilestones) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -12, 0, 56)
		row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
		row.ZIndex = 7
		row.Parent = playtimeList
		addCorner(row, 10)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.65, 0, 1, 0)
		lbl.Position = UDim2.fromOffset(12, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 14
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Text = `[{milestone.Label}] {milestone.RewardDescription}`
		lbl.ZIndex = 8
		lbl.Parent = row

		local claimBtn = Instance.new("TextButton")
		claimBtn.Size = UDim2.fromOffset(105, 36)
		claimBtn.Position = UDim2.new(1, -12, 0.5, 0)
		claimBtn.AnchorPoint = Vector2.new(1, 0.5)
		claimBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
		claimBtn.Text = "Claim"
		claimBtn.TextColor3 = Color3.new(1, 1, 1)
		claimBtn.Font = Enum.Font.GothamBlack
		claimBtn.TextSize = 14
		claimBtn.ZIndex = 8
		claimBtn.Parent = row
		addCorner(claimBtn, 8)
		claimBtn.MouseButton1Click:Connect(function()
			Remotes.GetEvent("RequestClaimPlaytimeReward"):FireServer(milestone.Index)
		end)
	end

	-- Fusion Machine Modal
	local fusionBody: Frame
	fusionModal, fusionBody = createModalBase(screenGui, "⚡ Cat Fusion Machine", 520, 430)

	fusionInfoLabel = Instance.new("TextLabel")
	fusionInfoLabel.Size = UDim2.new(1, 0, 0, 54)
	fusionInfoLabel.BackgroundTransparency = 1
	fusionInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
	fusionInfoLabel.TextYAlignment = Enum.TextYAlignment.Top
	fusionInfoLabel.TextWrapped = true
	fusionInfoLabel.Font = Enum.Font.GothamSemibold
	fusionInfoLabel.TextSize = 13
	fusionInfoLabel.TextColor3 = Color3.fromRGB(203, 213, 225)
	fusionInfoLabel.Text =
		`Fuse {CatConfig.FUSION_REQUIRED_COUNT} identical unlocked normal cats into 1 ✨ SHINY cat (2.5x Power)! The fused cat inherits the best level, +{CatConfig.FUSION_LEVEL_BONUS} bonus levels and the first trait found.`
	fusionInfoLabel.ZIndex = 7
	fusionInfoLabel.Parent = fusionBody

	fusionList = Instance.new("ScrollingFrame")
	fusionList.Size = UDim2.new(1, 0, 1, -60)
	fusionList.Position = UDim2.fromOffset(0, 60)
	fusionList.BackgroundTransparency = 1
	fusionList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	fusionList.CanvasSize = UDim2.new(0, 0, 0, 0)
	fusionList.ScrollBarThickness = 6
	fusionList.ZIndex = 7
	fusionList.Parent = fusionBody

	local fusionListLayout = Instance.new("UIListLayout")
	fusionListLayout.Padding = UDim.new(0, 8)
	fusionListLayout.Parent = fusionList

	-- Gem Upgrade Shop Modal
	local upgradeBody: Frame
	upgradeModal, upgradeBody = createModalBase(screenGui, "💎 Gem Upgrade Shop", 560, 430)

	upgradeGemsLabel = Instance.new("TextLabel")
	upgradeGemsLabel.Size = UDim2.new(1, 0, 0, 26)
	upgradeGemsLabel.BackgroundTransparency = 1
	upgradeGemsLabel.TextXAlignment = Enum.TextXAlignment.Left
	upgradeGemsLabel.Font = Enum.Font.GothamBold
	upgradeGemsLabel.TextSize = 14
	upgradeGemsLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
	upgradeGemsLabel.Text = "💎 Gems: 0"
	upgradeGemsLabel.ZIndex = 7
	upgradeGemsLabel.Parent = upgradeBody

	upgradeList = Instance.new("ScrollingFrame")
	upgradeList.Size = UDim2.new(1, 0, 1, -30)
	upgradeList.Position = UDim2.fromOffset(0, 30)
	upgradeList.BackgroundTransparency = 1
	upgradeList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	upgradeList.CanvasSize = UDim2.new(0, 0, 0, 0)
	upgradeList.ScrollBarThickness = 6
	upgradeList.ZIndex = 7
	upgradeList.Parent = upgradeBody

	local upgradeListLayout = Instance.new("UIListLayout")
	upgradeListLayout.Padding = UDim.new(0, 8)
	upgradeListLayout.Parent = upgradeList

	-- Zone Quick Teleport Modal
	local zoneBody: Frame
	zoneModal, zoneBody = createModalBase(screenGui, "🗺️ Zone Quick Teleport", 480, 320)

	zoneList = Instance.new("ScrollingFrame")
	zoneList.Size = UDim2.fromScale(1, 1)
	zoneList.BackgroundTransparency = 1
	zoneList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	zoneList.CanvasSize = UDim2.new(0, 0, 0, 0)
	zoneList.ScrollBarThickness = 6
	zoneList.ZIndex = 7
	zoneList.Parent = zoneBody

	local zoneListLayout = Instance.new("UIListLayout")
	zoneListLayout.Padding = UDim.new(0, 8)
	zoneListLayout.Parent = zoneList

	-- Daily Login Streak Modal
	local dailyBody: Frame
	dailyModal, dailyBody = createModalBase(screenGui, "🎁 Daily Login Streak", 600, 440)

	dailyInfoLabel = Instance.new("TextLabel")
	dailyInfoLabel.Size = UDim2.new(1, 0, 0, 52)
	dailyInfoLabel.BackgroundTransparency = 1
	dailyInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
	dailyInfoLabel.TextYAlignment = Enum.TextYAlignment.Top
	dailyInfoLabel.TextWrapped = true
	dailyInfoLabel.Font = Enum.Font.GothamSemibold
	dailyInfoLabel.TextSize = 13
	dailyInfoLabel.TextColor3 = Color3.fromRGB(203, 213, 225)
	dailyInfoLabel.Text = "Streak: 0 day(s)"
	dailyInfoLabel.ZIndex = 7
	dailyInfoLabel.Parent = dailyBody

	dailyStreakFrame = Instance.new("Frame")
	dailyStreakFrame.Size = UDim2.new(1, 0, 0, 250)
	dailyStreakFrame.Position = UDim2.fromOffset(0, 56)
	dailyStreakFrame.BackgroundTransparency = 1
	dailyStreakFrame.ZIndex = 7
	dailyStreakFrame.Parent = dailyBody

	local dailyGrid = Instance.new("UIGridLayout")
	dailyGrid.CellSize = UDim2.fromOffset(128, 118)
	dailyGrid.CellPadding = UDim2.fromOffset(10, 10)
	dailyGrid.FillDirectionMaxCells = 4
	dailyGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dailyGrid.SortOrder = Enum.SortOrder.LayoutOrder
	dailyGrid.Parent = dailyStreakFrame

	dailyClaimBtn = Instance.new("TextButton")
	dailyClaimBtn.Size = UDim2.new(0.5, -8, 0, 46)
	dailyClaimBtn.Position = UDim2.new(0, 0, 1, -52)
	dailyClaimBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	dailyClaimBtn.Text = "🎁 Claim"
	dailyClaimBtn.TextColor3 = Color3.new(1, 1, 1)
	dailyClaimBtn.Font = Enum.Font.GothamBlack
	dailyClaimBtn.TextSize = 16
	dailyClaimBtn.ZIndex = 7
	dailyClaimBtn.Parent = dailyBody
	addCorner(dailyClaimBtn, 12)
	dailyClaimBtn.MouseButton1Click:Connect(function()
		Remotes.GetEvent("RequestClaimDailyReward"):FireServer()
	end)

	dailyAutoBtn = Instance.new("TextButton")
	dailyAutoBtn.Size = UDim2.new(0.5, -8, 0, 46)
	dailyAutoBtn.Position = UDim2.new(0.5, 8, 1, -52)
	dailyAutoBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
	dailyAutoBtn.Text = "Auto-Claim: ON"
	dailyAutoBtn.TextColor3 = Color3.new(1, 1, 1)
	dailyAutoBtn.Font = Enum.Font.GothamBold
	dailyAutoBtn.TextSize = 15
	dailyAutoBtn.ZIndex = 7
	dailyAutoBtn.Parent = dailyBody
	addCorner(dailyAutoBtn, 12)
	dailyAutoBtn.MouseButton1Click:Connect(function()
		Remotes.GetEvent("RequestToggleAutoClaimDaily"):FireServer()
	end)

	-- Cat Index Book Modal
	local indexBody: Frame
	indexModal, indexBody = createModalBase(screenGui, "📖 Cat Index Book", 620, 470)

	indexStatsLabel = Instance.new("TextLabel")
	indexStatsLabel.Size = UDim2.new(1, 0, 0, 26)
	indexStatsLabel.BackgroundTransparency = 1
	indexStatsLabel.Font = Enum.Font.GothamBold
	indexStatsLabel.TextSize = 14
	indexStatsLabel.TextColor3 = Color3.fromRGB(253, 224, 71)
	indexStatsLabel.ZIndex = 7
	indexStatsLabel.Parent = indexBody

	indexMilestonesFrame = Instance.new("Frame")
	indexMilestonesFrame.Size = UDim2.new(1, 0, 0, 170)
	indexMilestonesFrame.Position = UDim2.fromOffset(0, 30)
	indexMilestonesFrame.BackgroundTransparency = 1
	indexMilestonesFrame.ZIndex = 7
	indexMilestonesFrame.Parent = indexBody

	local indexMsLayout = Instance.new("UIListLayout")
	indexMsLayout.Padding = UDim.new(0, 5)
	indexMsLayout.Parent = indexMilestonesFrame

	indexGrid = Instance.new("ScrollingFrame")
	indexGrid.Size = UDim2.new(1, 0, 1, -206)
	indexGrid.Position = UDim2.fromOffset(0, 206)
	indexGrid.BackgroundTransparency = 1
	indexGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	indexGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
	indexGrid.ScrollBarThickness = 6
	indexGrid.ZIndex = 7
	indexGrid.Parent = indexBody

	local indexGridLayout = Instance.new("UIGridLayout")
	indexGridLayout.CellSize = UDim2.fromOffset(138, 92)
	indexGridLayout.CellPadding = UDim2.fromOffset(10, 10)
	indexGridLayout.Parent = indexGrid

	-- Egg Odds Preview & Auto-Hatch Panel (Bottom-Left when near any Egg)
	eggPreviewPanel = Instance.new("Frame")
	eggPreviewPanel.Size = UDim2.fromOffset(275, 290)
	eggPreviewPanel.Position = UDim2.new(0, 16, 1, -16)
	eggPreviewPanel.AnchorPoint = Vector2.new(0, 1)
	eggPreviewPanel.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
	eggPreviewPanel.BackgroundTransparency = 0.06
	eggPreviewPanel.Visible = false
	eggPreviewPanel.ZIndex = 6
	eggPreviewPanel.Parent = screenGui
	addCorner(eggPreviewPanel, 16)

	local eggStroke = Instance.new("UIStroke")
	eggStroke.Color = Color3.fromRGB(250, 204, 21)
	eggStroke.Thickness = 2
	eggStroke.Parent = eggPreviewPanel

	eggPreviewTitle = Instance.new("TextLabel")
	eggPreviewTitle.Size = UDim2.new(1, -20, 0, 28)
	eggPreviewTitle.Position = UDim2.fromOffset(10, 8)
	eggPreviewTitle.BackgroundTransparency = 1
	eggPreviewTitle.TextXAlignment = Enum.TextXAlignment.Left
	eggPreviewTitle.Font = Enum.Font.GothamBlack
	eggPreviewTitle.TextSize = 16
	eggPreviewTitle.TextColor3 = Color3.new(1, 1, 1)
	eggPreviewTitle.Text = "Basic Egg"
	eggPreviewTitle.ZIndex = 7
	eggPreviewTitle.Parent = eggPreviewPanel

	eggPreviewLuckLabel = Instance.new("TextLabel")
	eggPreviewLuckLabel.Size = UDim2.new(1, -20, 0, 20)
	eggPreviewLuckLabel.Position = UDim2.fromOffset(10, 34)
	eggPreviewLuckLabel.BackgroundTransparency = 1
	eggPreviewLuckLabel.TextXAlignment = Enum.TextXAlignment.Left
	eggPreviewLuckLabel.Font = Enum.Font.GothamBold
	eggPreviewLuckLabel.TextSize = 12
	eggPreviewLuckLabel.TextColor3 = Color3.fromRGB(134, 239, 172)
	eggPreviewLuckLabel.Text = "Luck: 1.0x"
	eggPreviewLuckLabel.ZIndex = 7
	eggPreviewLuckLabel.Parent = eggPreviewPanel

	eggPreviewList = Instance.new("ScrollingFrame")
	eggPreviewList.Size = UDim2.new(1, -16, 1, -112)
	eggPreviewList.Position = UDim2.fromOffset(8, 58)
	eggPreviewList.BackgroundTransparency = 1
	eggPreviewList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	eggPreviewList.CanvasSize = UDim2.new(0, 0, 0, 0)
	eggPreviewList.ScrollBarThickness = 4
	eggPreviewList.ZIndex = 7
	eggPreviewList.Parent = eggPreviewPanel

	local eggListLayout = Instance.new("UIListLayout")
	eggListLayout.Padding = UDim.new(0, 4)
	eggListLayout.Parent = eggPreviewList

	eggHatchBtn = Instance.new("TextButton")
	eggHatchBtn.Size = UDim2.new(0.46, 0, 0, 38)
	eggHatchBtn.Position = UDim2.new(0.03, 0, 1, -46)
	eggHatchBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	eggHatchBtn.Text = "Hatch 1x"
	eggHatchBtn.TextColor3 = Color3.new(1, 1, 1)
	eggHatchBtn.Font = Enum.Font.GothamBlack
	eggHatchBtn.TextSize = 14
	eggHatchBtn.ZIndex = 7
	eggHatchBtn.Parent = eggPreviewPanel
	addCorner(eggHatchBtn, 10)
	eggHatchBtn.MouseButton1Click:Connect(function()
		if currentPreviewEggId then
			local eggDef = CatConfig.GetEgg(currentPreviewEggId)
			if eggDef and eggDef.Currency == "Robux" then
				for _, product in ipairs(MonetizationConfig.Products) do
					if product.Id == "ExclusiveEgg_1x" then
						MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
						return
					end
				end
			else
				Remotes.GetEvent("RequestHatchEgg"):FireServer(currentPreviewEggId)
			end
		end
	end)

	eggAutoBtn = Instance.new("TextButton")
	eggAutoBtn.Size = UDim2.new(0.46, 0, 0, 38)
	eggAutoBtn.Position = UDim2.new(0.51, 0, 1, -46)
	eggAutoBtn.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
	eggAutoBtn.Text = "Auto: OFF"
	eggAutoBtn.TextColor3 = Color3.new(1, 1, 1)
	eggAutoBtn.Font = Enum.Font.GothamBlack
	eggAutoBtn.TextSize = 14
	eggAutoBtn.ZIndex = 7
	eggAutoBtn.Parent = eggPreviewPanel
	addCorner(eggAutoBtn, 10)
	eggAutoBtn.MouseButton1Click:Connect(function()
		if not currentPreviewEggId then
			return
		end
		local eggDef = CatConfig.GetEgg(currentPreviewEggId)
		if eggDef and eggDef.Currency == "Robux" then
			showToast("Auto-Hatch", "Auto-Hatch is only for Coin/Gem eggs!", true)
			return
		end
		if autoHatchEggId == currentPreviewEggId then
			autoHatchEggId = nil
			HatchAnimationController.SetFastMode(false)
			eggAutoBtn.Text = "Auto: OFF"
			eggAutoBtn.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
		else
			autoHatchEggId = currentPreviewEggId
			lastAutoHatchTime = 0
			HatchAnimationController.SetFastMode(true)
			eggAutoBtn.Text = "Auto: ON"
			eggAutoBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
		end
	end)

	-- Side Action Buttons
	createSideButton(sideBar, "Cats", Color3.fromRGB(59, 130, 246), function()
		toggleModal("Inventory", inventoryModal)
	end)
	createSideButton(sideBar, "Index 📖", Color3.fromRGB(249, 115, 22), function()
		toggleModal("Index", indexModal)
	end)
	createSideButton(sideBar, "Shop", Color3.fromRGB(34, 197, 94), function()
		toggleModal("Shop", shopModal)
	end)
	createSideButton(sideBar, "Rebirth", Color3.fromRGB(168, 85, 247), function()
		toggleModal("Rebirth", rebirthModal)
	end)
	dailyBtn = createSideButton(sideBar, "Daily Gift 🎁", Color3.fromRGB(245, 158, 11), function()
		toggleModal("Daily", dailyModal)
	end)
	createSideButton(sideBar, "Playtime", Color3.fromRGB(6, 182, 212), function()
		toggleModal("Playtime", playtimeModal)
	end)
	createSideButton(sideBar, "Fusion ⚡", Color3.fromRGB(217, 70, 239), function()
		toggleModal("Fusion", fusionModal)
	end)
	createSideButton(sideBar, "Upgrades 💎", Color3.fromRGB(192, 132, 252), function()
		toggleModal("Upgrades", upgradeModal)
	end)
	createSideButton(sideBar, "Zones 🗺️", Color3.fromRGB(20, 184, 166), function()
		toggleModal("Zones", zoneModal)
	end)
	autoClickBtn = createSideButton(sideBar, "Auto: 05:00", Color3.fromRGB(71, 85, 105), function()
		Remotes.GetEvent("RequestToggleAutoClick"):FireServer()
	end)

	-- Global Announcement Banner
	announcementBanner = Instance.new("Frame")
	announcementBanner.Size = UDim2.fromOffset(560, 48)
	announcementBanner.Position = UDim2.fromScale(0.5, 0.13)
	announcementBanner.AnchorPoint = Vector2.new(0.5, 0.5)
	announcementBanner.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
	announcementBanner.Visible = false
	announcementBanner.ZIndex = 15
	announcementBanner.Parent = screenGui
	addCorner(announcementBanner, 14)

	announcementLabel = Instance.new("TextLabel")
	announcementLabel.Size = UDim2.fromScale(1, 1)
	announcementLabel.BackgroundTransparency = 1
	announcementLabel.Font = Enum.Font.GothamBlack
	announcementLabel.TextSize = 18
	announcementLabel.TextColor3 = Color3.fromRGB(20, 15, 5)
	announcementLabel.ZIndex = 16
	announcementLabel.Parent = announcementBanner

	-- Toast Notification
	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(420, 40)
	toastLabel.Position = UDim2.fromScale(0.5, 0.92)
	toastLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	toastLabel.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
	toastLabel.TextColor3 = Color3.new(1, 1, 1)
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 15
	toastLabel.Visible = false
	toastLabel.ZIndex = 15
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 12)
end

local function updateBoostTimers()
	local now = os.time()
	local parts: { string } = {}

	if currentProfile then
		local superLuckLeft = currentProfile.ActiveBoosts.SuperLuck - now
		if superLuckLeft > 0 then
			table.insert(parts, `Luck {formatTime(superLuckLeft)}`)
		end
		local doubleCoinsLeft = currentProfile.ActiveBoosts.DoubleCoins - now
		if doubleCoinsLeft > 0 then
			table.insert(parts, `2xCoins {formatTime(doubleCoinsLeft)}`)
		end
		local hyperSpeedLeft = currentProfile.ActiveBoosts.HyperSpeed - now
		if hyperSpeedLeft > 0 then
			table.insert(parts, `Speed {formatTime(hyperSpeedLeft)}`)
		end
	end

	-- Update Auto-Click button state & unlock countdown
	if autoClickBtn then
		local joinTime = localPlayer:GetAttribute("SessionJoinTime")
		local elapsed = if type(joinTime) == "number" then now - joinTime else 0
		local unlocked = (currentProfile and (currentProfile.AutoClickUnlocked or currentProfile.Rebirths >= 1))
			or elapsed >= AUTO_CLICK_UNLOCK_SECONDS

		if not unlocked then
			local remaining = math.max(1, AUTO_CLICK_UNLOCK_SECONDS - elapsed)
			autoClickBtn.Text = `Auto: {formatTime(remaining)}`
			autoClickBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
		else
			local enabled = localPlayer:GetAttribute("AutoClickEnabled") == true
			autoClickBtn.Text = if enabled then "Auto: ON" else "Auto: OFF"
			autoClickBtn.BackgroundColor3 = if enabled
				then Color3.fromRGB(34, 197, 94)
				else Color3.fromRGB(100, 116, 139)
		end
	end

	local serverLuckExpiry = Workspace:GetAttribute("ServerLuckExpiry")
	if type(serverLuckExpiry) == "number" then
		local serverLuckLeft = serverLuckExpiry - now
		if serverLuckLeft > 0 then
			table.insert(parts, `ServerLuck {formatTime(serverLuckLeft)}`)
		end
	end

	if #parts > 0 then
		boostPillFrame.Visible = true
		boostBannerLabel.Text = table.concat(parts, " | ")
	else
		boostPillFrame.Visible = false
	end

	-- Live countdown for the Daily Login Streak modal
	if dailyModal.Visible and currentProfile then
		local dailyState = DailyStreakConfig.GetStreakState(
			currentProfile.DailyReward.LastClaimTime,
			currentProfile.DailyReward.Streak,
			os.time()
		)
		updateDailyLabels(currentProfile, dailyState)
	end
end

refreshEggPreviewOdds = function(eggId: string)
	local eggDef = CatConfig.GetEgg(eggId)
	if not eggDef or not eggPreviewPanel then
		return
	end

	eggPreviewTitle.Text = `{eggDef.DisplayName} ({eggDef.Cost} {eggDef.Currency})`

	task.spawn(function()
		local ok, response = pcall(function()
			return Remotes.GetFunction("GetEggProbabilities"):InvokeServer(eggId)
		end)
		if not ok or type(response) ~= "table" or currentPreviewEggId ~= eggId then
			return
		end

		local totalLuck = if type(response.TotalLuck) == "number" then response.TotalLuck else 1.0
		local entries = response.Entries :: { Types.NormalizedEggEntry }?
		if not entries then
			return
		end

		eggPreviewLuckLabel.Text = string.format("Active Luck: %.2fx", totalLuck)
		eggPreviewLuckLabel.TextColor3 = if totalLuck > 1.05
			then Color3.fromRGB(74, 222, 128)
			else Color3.fromRGB(203, 213, 225)

		for _, child in ipairs(eggPreviewList:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end

		local sorted = table.clone(entries)
		table.sort(sorted, function(a: Types.NormalizedEggEntry, b: Types.NormalizedEggEntry)
			return a.Probability > b.Probability
		end)

		for _, entry in ipairs(sorted) do
			local catDef = CatConfig.GetCat(entry.CatId)
			local rarityInfo = if catDef then CatConfig.GetRarity(catDef.Rarity) else CatConfig.Rarities.Common
			local pct = entry.Probability * 100
			local pctStr = if pct < 1 then string.format("%.2f%%", pct) else string.format("%.1f%%", pct)

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -6, 0, 26)
			row.BackgroundColor3 = Color3.fromRGB(30, 33, 46)
			row.ZIndex = 7
			row.Parent = eggPreviewList
			addCorner(row, 6)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(0.68, 0, 1, 0)
			nameLbl.Position = UDim2.fromOffset(8, 0)
			nameLbl.BackgroundTransparency = 1
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 12
			nameLbl.TextColor3 = rarityInfo.Color
			nameLbl.Text = if catDef then catDef.DisplayName else entry.CatId
			nameLbl.ZIndex = 8
			nameLbl.Parent = row

			local pctLbl = Instance.new("TextLabel")
			pctLbl.Size = UDim2.new(0.3, -6, 1, 0)
			pctLbl.Position = UDim2.new(0.7, 0, 0, 0)
			pctLbl.BackgroundTransparency = 1
			pctLbl.TextXAlignment = Enum.TextXAlignment.Right
			pctLbl.Font = Enum.Font.GothamBlack
			pctLbl.TextSize = 12
			pctLbl.TextColor3 = Color3.new(1, 1, 1)
			pctLbl.Text = pctStr
			pctLbl.ZIndex = 8
			pctLbl.Parent = row
		end
	end)
end

local function stopAutoHatch(reason: string?)
	if autoHatchEggId then
		autoHatchEggId = nil
		HatchAnimationController.SetFastMode(false)
		if eggAutoBtn then
			eggAutoBtn.Text = "Auto: OFF"
			eggAutoBtn.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
		end
		if reason then
			showToast("Auto-Hatch Stopped", reason, true)
		end
	end
end

local function updateEggProximityAndAutoHatch()
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local eggsFolder = Workspace:FindFirstChild("Eggs")

	local nearestEggId: string? = nil
	local nearestDist = math.huge

	if root and root:IsA("BasePart") and eggsFolder then
		for _, eggModel in ipairs(eggsFolder:GetChildren()) do
			local eggPos = if eggModel:IsA("Model")
				then eggModel:GetPivot().Position
				elseif eggModel:IsA("BasePart") then eggModel.Position
				else nil
			if eggPos then
				local dist = (root.Position - eggPos).Magnitude
				if dist <= EGG_PREVIEW_RANGE and dist < nearestDist then
					nearestDist = dist
					nearestEggId = eggModel.Name
				end
			end
		end
	end

	-- Refresh odds when approaching a new egg or when boost state changes
	local serverLuckAttr = Workspace:GetAttribute("ServerLuckExpiry")
	local serverLuckActive = type(serverLuckAttr) == "number" and serverLuckAttr > os.time()
	local luckKey = `{nearestEggId or ""}_{tostring(serverLuckActive)}`

	if nearestEggId ~= currentPreviewEggId or (nearestEggId and luckKey ~= lastOddsFetchLuckKey) then
		currentPreviewEggId = nearestEggId
		lastOddsFetchLuckKey = luckKey
		if nearestEggId then
			eggPreviewPanel.Visible = true
			local eggDef = CatConfig.GetEgg(nearestEggId)
			local isRobux = eggDef ~= nil and eggDef.Currency == "Robux"
			eggAutoBtn.Visible = not isRobux
			if autoHatchEggId == nearestEggId then
				eggAutoBtn.Text = "Auto: ON"
				eggAutoBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
			else
				eggAutoBtn.Text = "Auto: OFF"
				eggAutoBtn.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
			end
			refreshEggPreviewOdds(nearestEggId)
		else
			eggPreviewPanel.Visible = false
		end
	end

	-- Auto-Hatch loop
	if autoHatchEggId then
		local targetEgg = if eggsFolder then eggsFolder:FindFirstChild(autoHatchEggId) else nil
		local targetPos = if targetEgg and targetEgg:IsA("Model")
			then targetEgg:GetPivot().Position
			elseif targetEgg and targetEgg:IsA("BasePart") then targetEgg.Position
			else nil

		if not root or not root:IsA("BasePart") or not targetPos or (root.Position - targetPos).Magnitude > AUTO_HATCH_MAX_RANGE then
			stopAutoHatch("Walked too far from the egg!")
			return
		end

		local profile = currentProfile
		local eggDef = CatConfig.GetEgg(autoHatchEggId)
		if not profile or not eggDef then
			stopAutoHatch(nil)
			return
		end

		if #profile.Inventory >= profile.MaxInventory then
			stopAutoHatch("Inventory is full!")
			return
		end

		if eggDef.Currency == "Coins" and profile.Coins < eggDef.Cost then
			stopAutoHatch("Not enough Coins!")
			return
		elseif eggDef.Currency == "Gems" and profile.Gems < eggDef.Cost then
			stopAutoHatch("Not enough Gems!")
			return
		end

		local nowClock = os.clock()
		if nowClock - lastAutoHatchTime >= AUTO_HATCH_INTERVAL then
			lastAutoHatchTime = nowClock
			Remotes.GetEvent("RequestHatchEgg"):FireServer(autoHatchEggId)
		end
	end
end

function HUDController.Init()
	if initialized then
		return
	end
	initialized = true

	buildUI()

	local function onCharacterAdded()
		task.defer(function()
			local profile = currentProfile
			if profile then
				applyWalkSpeed(profile)
			end
		end)
	end
	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		onCharacterAdded()
	end

	Remotes.GetEvent("DataUpdated").OnClientEvent:Connect(function(profile: Types.PlayerProfile)
		currentProfile = profile
		refreshHUD()
	end)

	Remotes.GetEvent("Notification").OnClientEvent:Connect(showToast)
	Remotes.GetEvent("GlobalAnnouncement").OnClientEvent:Connect(showGlobalAnnouncement)
	Remotes.GetEvent("OpenFusionMachine").OnClientEvent:Connect(openFusionModal)

	task.spawn(function()
		local initial = Remotes.GetFunction("GetInitialProfile"):InvokeServer() :: Types.PlayerProfile?
		if initial then
			currentProfile = initial
			refreshHUD()
		end
	end)

	local lastTimerCheck = 0
	local lastEggCheck = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastTimerCheck >= 1 then
			lastTimerCheck = now
			updateBoostTimers()
		end
		if now - lastEggCheck >= 0.2 then
			lastEggCheck = now
			updateEggProximityAndAutoHatch()
		end
	end)
end

return HUDController
