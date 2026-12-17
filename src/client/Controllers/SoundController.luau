--!strict

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SoundConfig = require(Shared:WaitForChild("SoundConfig"))

local SoundController = {}

local sfxFolder: Folder? = nil
local rng = Random.new()
local initialized = false

-- Preloaded templates keyed by logical sound name.
local preloadedTemplates: { [string]: Sound } = {}

local function getCustomSound(name: string): Sound?
	-- Highest priority: a Sound instance dropped into ReplicatedStorage.Assets.Sounds.
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local sounds = if assets then assets:FindFirstChild("Sounds") else nil
	local custom = if sounds then sounds:FindFirstChild(name) else nil
	if custom and custom:IsA("Sound") then
		return custom
	end
	return nil
end

local function applyWarmFilter(sound: Sound)
	-- Roll off harsh/tinny high frequencies and boost warm low-mid thump
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain = 5
	eq.MidGain = -2
	eq.HighGain = -10
	eq.Parent = sound
end

local function applySparkleReverb(sound: Sound)
	local reverb = Instance.new("ReverbSoundEffect")
	reverb.DecayTime = 0.7
	reverb.DryLevel = 0
	reverb.WetLevel = -8
	reverb.Parent = sound
end

local function playTemplate(
	template: Sound,
	volume: number,
	playbackSpeed: number,
	warmFilter: boolean?,
	sparkleReverb: boolean?
)
	local folder = sfxFolder
	if not folder then
		return
	end

	local clone = template:Clone()
	clone.Volume = volume
	clone.PlaybackSpeed = playbackSpeed
	if warmFilter then
		applyWarmFilter(clone)
	end
	if sparkleReverb then
		applySparkleReverb(clone)
	end
	clone.Parent = folder
	clone:Play()
	clone.Ended:Connect(function()
		clone:Destroy()
	end)
	task.delay(5, function()
		if clone.Parent then
			clone:Destroy()
		end
	end)
end

local function playSound(name: string, volumeScale: number?, pitchScale: number?)
	local definition = SoundConfig.Get(name)
	if not definition then
		warn(`[SoundController] Unknown sound '{name}'`)
		return
	end

	local volume = definition.Volume * (volumeScale or 1)
	local playbackSpeed = definition.Pitch * (pitchScale or 1)

	-- 1) User-provided Sound instance inside ReplicatedStorage.Assets.Sounds
	local custom = getCustomSound(definition.Name)
	if custom then
		playTemplate(custom, custom.Volume * volume, custom.PlaybackSpeed * playbackSpeed, false, false)
		return
	end

	-- 2) User-provided asset id in SoundConfig
	if definition.CustomAssetId ~= "" then
		local template = preloadedTemplates[definition.Name]
		if template and template.IsLoaded and template.TimeLength > 0 then
			playTemplate(template, volume, playbackSpeed, definition.WarmFilter, definition.SparkleReverb)
			return
		end
	end

	-- 3) Guaranteed fallback: Roblox core sound (never muted by third parties)
	local folder = sfxFolder
	if not folder then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = definition.Name
	sound.SoundId = definition.FallbackAssetId
	sound.Volume = volume
	sound.PlaybackSpeed = playbackSpeed
	if definition.WarmFilter then
		applyWarmFilter(sound)
	end
	if definition.SparkleReverb then
		applySparkleReverb(sound)
	end
	sound.Parent = folder
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	task.delay(3, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

function SoundController.PlayHit()
	playSound("Hit", 1, rng:NextNumber(0.95, 1.15))
end

function SoundController.PlayCoin()
	playSound("Coin", 1, rng:NextNumber(0.98, 1.08))
end

function SoundController.PlayEggTick(progressRatio: number?)
	local boost = progressRatio or 0
	playSound("EggTick", 1, 0.85 + boost * 0.75)
end

function SoundController.PlayHatchReveal(isRareOrBetter: boolean)
	playSound("HatchBurst", 1, 0.85)
	task.delay(0.06, function()
		if isRareOrBetter then
			playSound("HatchRare", 1, 1.0)
		else
			playSound("HatchCommon", 1, 1.05)
		end
	end)
end

function SoundController.Init()
	if initialized then
		return
	end
	initialized = true

	local folder = SoundService:FindFirstChild("CatSimSFX")
	if not folder or not folder:IsA("Folder") then
		local f = Instance.new("Folder")
		f.Name = "CatSimSFX"
		f.Parent = SoundService
		folder = f
	end
	sfxFolder = folder :: Folder

	task.spawn(function()
		local toPreload: { Instance } = {}
		for _, definition in SoundConfig.Sounds do
			if definition.CustomAssetId ~= "" then
				local sound = Instance.new("Sound")
				sound.Name = `Template_{definition.Name}`
				sound.SoundId = definition.CustomAssetId
				sound.Parent = sfxFolder
				preloadedTemplates[definition.Name] = sound
				table.insert(toPreload, sound)
			end
		end
		if #toPreload > 0 then
			pcall(function()
				ContentProvider:PreloadAsync(toPreload)
			end)
		end
	end)
end

return SoundController
