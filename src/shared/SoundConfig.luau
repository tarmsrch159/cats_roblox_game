--!strict

-- Central SFX registry.
--
-- Why this file exists:
--   Public/community `rbxassetid://` sound IDs can be muted or removed by their
--   original uploader at any time, which silently breaks the game's audio.
--   To avoid that risk the game ships with Roblox *core* sounds
--   (`rbxasset://sounds/...`) as the guaranteed fallback: those are owned by the
--   engine, always available, and can never be muted by a third party.
--
-- To use your own uploaded sounds (recommended for a published game):
--   1. Upload the .mp3/.ogg files in Creator Dashboard > Audio.
--   2. Paste their asset IDs into `CustomAssetId` below.
--   3. Or drop `Sound` instances into `ReplicatedStorage.Assets.Sounds`
--      (see `assets/Sounds/README.md`) using the exact `Name` of the entry.
--      Objects in that folder always win over `CustomAssetId`.

export type SoundDefinition = {
	-- Logical name. Also the folder/object name under `ReplicatedStorage.Assets.Sounds`.
	Name: string,
	-- Optional user-provided asset id. Empty string = use the engine fallback.
	CustomAssetId: string,
	-- Roblox core sound. Guaranteed to exist and cannot be muted.
	FallbackAssetId: string,
	Volume: number,
	-- Playback speed multiplier applied on top of the random pitch jitter.
	Pitch: number,
	-- Applies a warm low-pass EQ so the hit sound is not harsh/metallic.
	WarmFilter: boolean,
	-- Applies a short reverb so pickups/reveals feel more magical.
	SparkleReverb: boolean,
}

local SoundConfig = {}

SoundConfig.Sounds = {
	Hit = {
		Name = "Hit",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/impact_water.mp3",
		Volume = 0.32,
		Pitch = 1.0,
		WarmFilter = true,
		SparkleReverb = false,
	},
	Coin = {
		Name = "Coin",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/electronicpingshort.wav",
		Volume = 0.42,
		Pitch = 1.0,
		WarmFilter = false,
		SparkleReverb = true,
	},
	EggTick = {
		Name = "EggTick",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/switch.wav",
		Volume = 0.4,
		Pitch = 1.0,
		WarmFilter = false,
		SparkleReverb = false,
	},
	HatchBurst = {
		Name = "HatchBurst",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/snap.mp3",
		Volume = 0.45,
		Pitch = 1.0,
		WarmFilter = true,
		SparkleReverb = false,
	},
	HatchCommon = {
		Name = "HatchCommon",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/ding.mp3",
		Volume = 0.5,
		Pitch = 1.0,
		WarmFilter = false,
		SparkleReverb = true,
	},
	HatchRare = {
		Name = "HatchRare",
		CustomAssetId = "",
		FallbackAssetId = "rbxasset://sounds/uuhhh.mp3",
		Volume = 0.55,
		Pitch = 1.0,
		WarmFilter = false,
		SparkleReverb = true,
	},
} :: { [string]: SoundDefinition }

function SoundConfig.Get(name: string): SoundDefinition?
	return SoundConfig.Sounds[name]
end

return SoundConfig
