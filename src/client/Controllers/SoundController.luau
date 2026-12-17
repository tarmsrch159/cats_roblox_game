--!strict

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SoundController = {}

local sfxFolder: Folder? = nil
local rng = Random.new()
local initialized = false

-- Curated Roblox Simulator SFX IDs
local SIMULATOR_SFX = {
	Hit = "rbxassetid://5835032207",         -- Warm punch/bop (filtered to remove harsh metallic highs)
	Coin = "rbxassetid://1508145469",        -- Crisp coin collect chime
	EggTick = "rbxassetid://6927468309",     -- Clean soft pop for egg shake
	HatchBurst = "rbxassetid://411946349",   -- Egg pop burst
	HatchCommon = "rbxassetid://2686079706", -- Magic chime reveal
	HatchRare = "rbxassetid://8176818052",   -- Mythic/Secret fanfare reveal
}

local FALLBACK_SFX = {
	Hit = "rbxasset://sounds/action_jump_land.mp3",
	Pop = "rbxasset://sounds/impact_explosion_03.mp3",
	Tick = "rbxasset://sounds/action_jump.mp3",
	Chime = "rbxasset://sounds/volume_slider.ogg",
}

local preloadedTemplates: { [string]: Sound } = {}

local function getCustomSound(name: string): Sound?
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

local function playSound(
	name: string,
	volume: number,
	playbackSpeed: number,
	fallbackId: string,
	warmFilter: boolean?,
	sparkleReverb: boolean?
)
	local custom = getCustomSound(name)
	if custom then
		playTemplate(custom, custom.Volume, custom.PlaybackSpeed * playbackSpeed, false, false)
		return
	end

	local preloaded = preloadedTemplates[name]
	if preloaded and preloaded.IsLoaded and preloaded.TimeLength > 0 then
		playTemplate(preloaded, volume, playbackSpeed, warmFilter, sparkleReverb)
		return
	end

	local folder = sfxFolder
	if not folder then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = fallbackId
	s.Volume = volume
	s.PlaybackSpeed = playbackSpeed
	if warmFilter then
		applyWarmFilter(s)
	end
	if sparkleReverb then
		applySparkleReverb(s)
	end
	s.Parent = folder
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(3, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

function SoundController.PlayHit()
	local pitch = rng:NextNumber(0.95, 1.15)
	playSound("Hit", 0.32, pitch, FALLBACK_SFX.Hit, true, false)
end

function SoundController.PlayCoin()
	playSound("Coin", 0.42, rng:NextNumber(0.98, 1.08), FALLBACK_SFX.Chime, false, true)
end

function SoundController.PlayEggTick(progressRatio: number?)
	local boost = progressRatio or 0
	playSound("EggTick", 0.4, 0.85 + boost * 0.75, FALLBACK_SFX.Tick, false, false)
end

function SoundController.PlayHatchReveal(isRareOrBetter: boolean)
	playSound("HatchBurst", 0.45, 0.85, FALLBACK_SFX.Pop, true, false)
	task.delay(0.06, function()
		if isRareOrBetter then
			playSound("HatchRare", 0.55, 1.0, FALLBACK_SFX.Chime, false, true)
		else
			playSound("HatchCommon", 0.5, 1.05, FALLBACK_SFX.Chime, false, true)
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
		for key, assetId in pairs(SIMULATOR_SFX) do
			local s = Instance.new("Sound")
			s.Name = `Template_{key}`
			s.SoundId = assetId
			s.Parent = sfxFolder
			preloadedTemplates[key] = s
			table.insert(toPreload, s)
		end
		pcall(function()
			ContentProvider:PreloadAsync(toPreload)
		end)
	end)
end

return SoundController
