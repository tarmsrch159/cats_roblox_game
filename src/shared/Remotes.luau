--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type RemoteEventName =
	"DataUpdated"
	| "RequestTargetNode"
	| "RequestPlayerAttack"
	| "RequestToggleAutoClick"
	| "RequestEquipCat"
	| "RequestUnequipCat"
	| "RequestToggleLockCat"
	| "RequestDeleteCat"
	| "RequestTraitReroll"
	| "RequestFuseCats"
	| "OpenFusionMachine"
	| "RequestBuyUpgrade"
	| "RequestTeleportZone"
	| "RequestClaimIndexMilestone"
	| "RequestHatchEgg"
	| "HatchResult"
	| "RequestRebirth"
	| "RequestUnlockZone"
	| "RequestClaimDailyReward"
	| "RequestToggleAutoClaimDaily"
	| "RequestClaimPlaytimeReward"
	| "NodeDamaged"
	| "GlobalAnnouncement"
	| "Notification"

export type RemoteFunctionName = "GetInitialProfile" | "GetEggProbabilities"

local REMOTE_EVENT_NAMES: { RemoteEventName } = {
	"DataUpdated",
	"RequestTargetNode",
	"RequestPlayerAttack",
	"RequestToggleAutoClick",
	"RequestEquipCat",
	"RequestUnequipCat",
	"RequestToggleLockCat",
	"RequestDeleteCat",
	"RequestTraitReroll",
	"RequestFuseCats",
	"OpenFusionMachine",
	"RequestBuyUpgrade",
	"RequestTeleportZone",
	"RequestClaimIndexMilestone",
	"RequestHatchEgg",
	"HatchResult",
	"RequestRebirth",
	"RequestUnlockZone",
	"RequestClaimDailyReward",
	"RequestToggleAutoClaimDaily",
	"RequestClaimPlaytimeReward",
	"NodeDamaged",
	"GlobalAnnouncement",
	"Notification",
}

local REMOTE_FUNCTION_NAMES: { RemoteFunctionName } = {
	"GetInitialProfile",
	"GetEggProbabilities",
}

local REMOTES_FOLDER_NAME = "Remotes"

local Remotes = {}

local cachedFolder: Folder? = nil

local function getOrCreateRemotesFolder(): Folder
	if cachedFolder then
		return cachedFolder
	end

	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(REMOTES_FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			cachedFolder = existing
			return existing
		end

		local folder = Instance.new("Folder")
		folder.Name = REMOTES_FOLDER_NAME
		folder.Parent = ReplicatedStorage
		cachedFolder = folder
		return folder
	else
		local folder = ReplicatedStorage:WaitForChild(REMOTES_FOLDER_NAME)
		assert(folder:IsA("Folder"), "ReplicatedStorage.Remotes must be a Folder")
		cachedFolder = folder
		return folder
	end
end

function Remotes.Init()
	if not RunService:IsServer() then
		return
	end

	local folder = getOrCreateRemotesFolder()

	for _, eventName in ipairs(REMOTE_EVENT_NAMES) do
		if not folder:FindFirstChild(eventName) then
			local remoteEvent = Instance.new("RemoteEvent")
			remoteEvent.Name = eventName
			remoteEvent.Parent = folder
		end
	end

	for _, funcName in ipairs(REMOTE_FUNCTION_NAMES) do
		if not folder:FindFirstChild(funcName) then
			local remoteFunction = Instance.new("RemoteFunction")
			remoteFunction.Name = funcName
			remoteFunction.Parent = folder
		end
	end
end

function Remotes.GetEvent(name: RemoteEventName): RemoteEvent
	local folder = getOrCreateRemotesFolder()
	local instance = if RunService:IsServer()
		then folder:FindFirstChild(name)
		else folder:WaitForChild(name)

	assert(instance and instance:IsA("RemoteEvent"), `RemoteEvent '{name}' not found in ReplicatedStorage.Remotes`)
	return instance
end

function Remotes.GetFunction(name: RemoteFunctionName): RemoteFunction
	local folder = getOrCreateRemotesFolder()
	local instance = if RunService:IsServer()
		then folder:FindFirstChild(name)
		else folder:WaitForChild(name)

	assert(
		instance and instance:IsA("RemoteFunction"),
		`RemoteFunction '{name}' not found in ReplicatedStorage.Remotes`
	)
	return instance
end

if RunService:IsServer() then
	Remotes.Init()
end

return Remotes
