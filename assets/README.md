# Asset Pipeline (`ReplicatedStorage.Assets`)

This folder is synced by Rojo into `ReplicatedStorage.Assets` (see `default.project.json`).
Drop real 3D assets here and the game will use them **automatically** — no code changes needed.

| Folder | Expected file/instance name | Used by |
|---|---|---|
| `CatModels/` | `OrangeTabby`, `TuxedoCat`, `CalicoCat`, `SiameseCat`, `ScottishFold`, `MaineCoon`, `SphynxPharaoh`, `CosmicNyanCat` (`.rbxm` / `.rbxmx`) | `ProceduralModelBuilder.BuildCatModel` |
| `Eggs/` | `BasicEgg`, `RoyalEgg`, `ExclusiveRobuxEgg` (`.rbxm` / `.rbxmx`) | `ProceduralModelBuilder.BuildEggModel` |
| `Sounds/` | `Hit`, `Coin`, `EggTick`, `HatchBurst`, `HatchCommon`, `HatchRare` (`Sound` instances) | `SoundController` |

## How the fallback works

Every spawner asks the procedural builder first. The builder looks for a matching model in
`ReplicatedStorage.Assets`:

* **Model found** → it is cloned, massless/anchored flags are applied, and the rarity tag
  billboard is re-created so every custom model still shows Name + Rarity.
* **Model missing** → the fully procedural chibi cat / egg is generated at runtime.

This means the game is playable with **zero** binary assets in the repo, and you can upgrade
one breed at a time without breaking anything.

## Importing a model

1. In Roblox Studio, build or import your cat/egg model.
2. Save it as an `.rbxm` (or `.rbxmx`) file **named exactly** as the target above
   (e.g. `MaineCoon.rbxm`) and drop it into the matching folder in this repo.
3. Run `rojo serve` — the model appears in `ReplicatedStorage.Assets.CatModels.MaineCoon`.

### Model requirements

* One `Model` per breed. The first `BasePart` found (or `Model.PrimaryPart`) becomes the
  attachment point for the pet rig and for attack particles.
* Meshes should be roughly **2 studs tall** and **1.5 studs wide** so the formation spacing
  in `PetRenderController` still looks correct.
* Do not weld the model to a `Humanoid`; the pet renderer handles its own physics.

## Audio

Sound assets are **not** committed to this repository for two reasons: they are large binaries
and public `rbxassetid://` IDs can be muted or deleted by their original uploader at any time.

The game therefore ships with Roblox **core** sounds (`rbxasset://sounds/...`) as a guaranteed
fallback that no third party can mute. To use your own audio:

1. Upload the files in Creator Dashboard → Audio.
2. Either paste the asset ids into `src/shared/SoundConfig.luau` (`CustomAssetId`), or
3. Add `Sound` instances to `ReplicatedStorage.Assets.Sounds` with the exact names above.

Priority order: `Assets.Sounds` instance → `SoundConfig.CustomAssetId` → core sound.
