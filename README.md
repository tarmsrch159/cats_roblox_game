# 🐱 cats_game — Cat Incremental Simulator (Roblox)

An incremental / gacha pet simulator built with **Rojo + Luau** (`--!strict` everywhere).
The whole game is procedural: models, UI and animations are generated from code, so the
project runs immediately after `rojo serve` with **zero binary assets** committed.

---

## Quick start

```bash
# 1. Install tooling (rojo is managed by aftman/rokit)
aftman install rojo

# 2. Live-sync into Roblox Studio
rojo serve
```

Then in Studio: open the place, press **Play**. The HUD, pet renderer, eggs, farming
nodes and the fusion machine are all spawned at runtime — no manual setup required.

To produce a standalone place file:

```bash
rojo build -o cats_game.rbxlx
```

## Project layout

| Path | Purpose |
|---|---|
| `src/shared/` | Configs, formulas, types, procedural model builder, remote registry → `ReplicatedStorage.Shared` |
| `src/server/` | DataStore services, farming, eggs, fusion, monetization → `ServerScriptService.Server` |
| `src/client/` | HUD, pet renderer, hatch animation, sound → `StarterPlayer.StarterPlayerScripts.Client` |
| `assets/` | Optional real 3D models / audio → `ReplicatedStorage.Assets` (see `assets/README.md`) |
| `tests/` | Headless unit-test specs (pure logic) |
| `tools/` | Test runner and maintenance scripts |

See `GAME_SPEC.md` for the full design and `AI_ROLE.md` for the product/monetization brief.

---

## Quality gates

Everything below runs **without Roblox Studio**.

```bash
npm test        # unit tests (Luau CLI)
npm run lint    # Selene lint
npm run build   # Rojo build
npm run check   # lint + test
```

### Unit tests

`tools/run-tests.mjs` takes the pure-logic shared modules, rewrites the Roblox-only
`require(script.Parent.X)` calls into plain relative requires, injects a small shim for
`Color3` / `Random` / `Vector3`, and executes the specs with the standalone
[Luau CLI](https://github.com/luau-lang/luau/releases).

```bash
# one-time: download the Luau CLI and drop it in .tools/luau/luau(.exe)
# or pass an explicit path
node tools/run-tests.mjs --luau /path/to/luau
```

Specs live in `tests/specs/` and are listed in `tests/specs/index.txt`. A spec file
returns a table of `{ name, cases }` where each case is `{ name, fn }`:

```lua
return {
    name = "MySpec",
    cases = {
        { name = "does the thing", fn = function() assert(true) end },
    },
}
```

Current coverage: power/XP/rebirth formulas, weighted egg RNG + luck, trait rolls,
cat roster & egg pool integrity, gem upgrade cost curves, daily-streak state machine,
monetization product ids, playtime milestones and the sound registry.

### Lint

`selene.toml` configures Selene with the Roblox standard library. Generate the std lib
once with `selene generate-roblox-std` (it produces `roblox.yml`, which is git-ignored).

### CI

`.github/workflows/ci.yml` runs three independent jobs on every push/PR to `main`:

1. **build** – `rojo build` (catches project.json / sync errors)
2. **test** – installs the Luau CLI and runs `tools/run-tests.mjs`
3. **lint** – installs Selene, generates the Roblox std lib, lints `src` and `tests`

---

## 3D assets

The game ships with **fully procedural chibi cats and eggs**. Real models are optional:

* Drop a `.rbxm` / `.rbxmx` into `assets/CatModels/<CatId>.rbxm` (or `assets/Eggs/…`).
* `ProceduralModelBuilder` picks it up automatically, applies massless/anchored flags
  and re-creates the rarity tag billboard.
* If the model is missing, the procedural version is generated instead — the game never
  breaks and you can upgrade breeds one at a time.

Full details, naming conventions and model requirements: **`assets/README.md`**.

## Audio

Public `rbxassetid://` sounds can be muted or deleted by their uploader at any time, which
silently breaks a game's audio. To avoid that:

* The default sounds are Roblox **core** assets (`rbxasset://sounds/…`), owned by the
  engine — they always exist and cannot be muted by a third party.
* To use your own audio, upload it in Creator Dashboard and either
  * paste the ids into `src/shared/SoundConfig.luau` (`CustomAssetId`), or
  * add `Sound` instances to `ReplicatedStorage.Assets.Sounds` with the exact names
    (`Hit`, `Coin`, `EggTick`, `HatchBurst`, `HatchCommon`, `HatchRare`).

Resolution order: `Assets.Sounds` instance → `SoundConfig.CustomAssetId` → core sound.

## Before publishing

* [ ] Replace the placeholder developer-product ids (`1`–`7`) in
      `src/shared/MonetizationConfig.luau` with the real ids from Creator Dashboard.
* [ ] Swap the DataStore name `CatSim_Prod_v1` if you want a separate namespace.
* [ ] Upload your own audio (see above) and models (see above).
* [ ] Publish with `rojo build` output or via the Rojo Studio plugin.