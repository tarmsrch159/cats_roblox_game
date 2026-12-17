# Project Specification: Cat Incremental Simulator & RNG (Roblox) - Production Blueprint

## 1. Tech Stack, Folder Structure & Strict Coding Standards
- **Engine:** Roblox Studio (Luau)
- **Sync Tool:** Rojo (`default.project.json` standard mapping)
  - `src/server/` -> `ServerScriptService.Server` (Authoritative game logic, DataStore, economy validation, RNG, receipt processing)
  - `src/client/` -> `StarterPlayer.StarterPlayerScripts.Client` (Procedural UI, TweenService animations, sound SFX, client-side pet physics/rendering)
  - `src/shared/` -> `ReplicatedStorage.Shared` (Static configs, Type definitions, Math formulas, Remote network registry)
- **Luau Standards:**
  - Every file MUST begin with `--!strict`.
  - Use explicit Type exports (`export type CatInstance = ...`) in `src/shared/Types.luau`.
  - Use decoupled Service/Controller pattern: Services in `src/server/Services/` initialized by `src/server/init.server.luau`; Controllers in `src/client/Controllers/` initialized by `src/client/init.client.luau`.
- **Zero-Trust Security Architecture:**
  - Client NEVER sends damage values, coin amounts, or RNG results.
  - Client only sends *intents* (e.g., `RequestHatchEgg(eggId)`, `RequestTargetNode(nodeUID)`, `RequestEquipCat(catUID)`).
  - Server enforces rate-limiting (debounce per player per remote, e.g., 0.2s cooldown) and distance checks (e.g., player must be within 25 studs of an Egg Capsule to hatch it).

---

## 2. Workspace & 3D Asset Expectations (Fallback-Ready)
Since 3D models may be added incrementally, all spawning scripts must support **Procedural Fallback Primitives** if custom models are missing in `ReplicatedStorage.Assets`:
- `Workspace.Zones`: Folder containing zone folders (`Zone1_LivingRoom`, `Zone2_Backyard`, `Zone3_CatCastle`). Each zone contains:
  - `SpawnArea` (BasePart defining bounding box where farmable nodes spawn).
  - `Door` (BasePart with `Price` and `ZoneId` attributes blocking progression).
- `Workspace.Eggs`: Folder containing Egg Capsule models (`BasicEgg`, `RoyalEgg`, `ExclusiveRobuxEgg`) with a `ProximityPrompt` or `BillboardGui` trigger.
- `Workspace.FarmNodes`: Folder dynamically populated by the server with active farmable objects (`YarnBall`, `ScratchingPost`, `GoldenMouse`).
- `Workspace.CatFusionMachine`: Model auto-spawned by `FusionService` near the starting eggs. Its `ProximityPrompt` opens the client Cat Fusion Machine UI.
- `ReplicatedStorage.Assets.CatModels`: Folder of cat models named by `CatId`. If a model is not found, code must procedurally generate a cute placeholder cat model (colored Part body + two wedge ears + BillboardGui displaying Name & Rarity).

---

## 3. Core Mathematical Formulas & Economy Balancing (`src/shared/Formulas.luau`)
Implement deterministic, shared formulas so both Server (calculation) and Client (UI preview) display identical numbers:

1. **Cat Effective Power:**
   $$\text{EffectivePower} = \text{BasePower} \times (1 + (\text{Level} - 1) \times 0.15) \times \text{TraitMultiplier}$$
2. **Total Player DPS (Damage Per Second):**
   $$\text{TotalDPS} = \sum (\text{EquippedCats EffectivePower}) \times (1 + \text{Rebirths} \times 0.50)$$
3. **Coin Gain per Hit / Node Break:**
   $$\text{FinalCoins} = \lfloor \text{NodeBaseCoins} \times (1 + \text{Rebirths} \times 0.25) \times \text{DoubleCoinsBoost} \times \text{TraitCoinBonus} \rfloor$$
   *(Where `DoubleCoinsBoost` is `2` if active, else `1`)*
4. **Rebirth Cost Scaling:**
   $$\text{RebirthCost} = \lfloor 10,000 \times (1.85^{\text{CurrentRebirths}}) \rfloor$$
5. **Weighted RNG with Luck Multiplier:**
   - For any rarity tier worse than `Common` (i.e., `Rare`, `Epic`, `Legendary`, `Mythic`, `Secret`), multiply its base weight by `TotalLuckMultiplier` (`SuperLuckPotion (5x) * ServerLuck (2x)`), then normalize probabilities across all items in the egg pool.
6. **Cat XP & Leveling (Levels 1–50):**
   $$\\text{XPForNextLevel} = \\lfloor 50 \\times 1.2^{\\text{Level} - 1} \\rfloor$$
   - Every equipped cat gains XP when a farm node is destroyed: `XP = max(10, floor(NodeBaseCoins * 0.8))`.
   - `Formulas.AddXPToCat(cat, xp)` applies overflow XP across multiple levels and clamps at `CatConfig.MAX_CAT_LEVEL` (50).
7. **Cat Fusion Machine (5 duplicates → 1 Shiny):**
   $$\\text{FusedLevel} = \\min(50, \\text{HighestLevel of consumed batch} + 2)$$
   - Consumes `CatConfig.FUSION_REQUIRED_COUNT` (5) unlocked, non-Shiny cats of the same `CatId`.
   - Output is always Shiny (2.5x Power), inherits the best level, `+2` bonus levels, the first Trait found, and bonus XP (`FUSION_XP_BONUS_PER_LEVEL * 5`).
   - Unequipped cats are consumed before equipped ones, lowest level first.

---

## 4. Detailed Data Schema & Persistence (`src/shared/Types.luau` & `src/server/Services/DataService.luau`)
- **Profile Structure (`PlayerProfile`):**
  ```luau
  export type CatInstance = {
      UID: string,          -- HttpService:GenerateGUID(false)
      CatId: string,        -- e.g., "OrangeTabby", "Siamese", "Calico", "CyberCat"
      Level: number,        -- Starts at 1, max 50
      XP: number,
      Trait: string?,       -- nil or "GoldenPaw" | "Speedy" | "LuckyWhiskers" | "Godly"
      IsShiny: boolean,     -- 2% base chance on hatch; multiplies BasePower by 2.5x
      Locked: boolean,      -- Prevents accidental deletion/fusion
  }

  export type PlayerProfile = {
      DataVersion: number,  -- For future schema migrations (default: 1)
      Coins: number,        -- Default: 100
      Gems: number,         -- Default: 0
      Rebirths: number,     -- Default: 0
      MaxEquip: number,     -- Default: 3 (expandable via GamePass/Upgrades)
      MaxInventory: number, -- Default: 50
      TotalEggsHatched: number,
      Inventory: { CatInstance },
      EquippedUIDs: { string },
      UnlockedZones: { string }, -- Default: { "Zone1_LivingRoom" }
      ActiveBoosts: {
          SuperLuck: number,     -- Unix timestamp (os.time()) when boost expires
          DoubleCoins: number,   -- Unix timestamp (os.time()) when boost expires
      },
      DailyReward: {
          LastClaimTime: number,
          Streak: number,
      },
      ProcessedReceipts: { [string]: boolean }, -- Store last 50 PurchaseIds for idempotency
  }
DataStore Reliability Requirements:

Use DataStoreService:GetDataStore("CatSim_Prod_v1").

Implement retry loop (up to 3 attempts with exponential backoff) on GetAsync and UpdateAsync.

Auto-save every 120 seconds + save on Players.PlayerRemoving + game:BindToClose handler to prevent data loss on server shutdown.

Deep-reconcile loaded data against DefaultProfile so newly added fields in updates never cause nil index errors.

Replicate state changes to the owning client via a DataUpdated RemoteEvent (sending delta patches or full state sync).

5. Content Configuration (src/shared/CatConfig.luau & EggConfig.luau)
Define at least 8 distinct cats and 2 eggs for MVP:

Rarities & Color Codes (for UI & Particle Glows):

Common (Grey #A0A0A0), Rare (Blue #3B82F6), Epic (Purple #A855F7), Legendary (Gold #F59E0B), Mythic (Crimson #EF4444), Secret (Rainbow/Cyan #06B6D4).

Initial Cat Roster:

OrangeTabby (Common, BasePower: 2)

TuxedoCat (Common, BasePower: 3)

CalicoCat (Rare, BasePower: 6)

SiameseCat (Rare, BasePower: 9)

ScottishFold (Epic, BasePower: 20)

MaineCoon (Legendary, BasePower: 55)

SphynxPharaoh (Mythic, BasePower: 150)

CosmicNyanCat (Secret, BasePower: 500)

Traits Configuration (TraitConfig.luau):

GoldenPaw (35% roll weight): +25% Coins

Speedy (35% roll weight): +30% Attack Speed

LuckyWhiskers (20% roll weight): +15% Luck while equipped

SharpenedClaws (9% roll weight): +50% Power

Godly (1% roll weight): +100% Power, +50% Coins, +25% Speed

6. Game Feel, UI & Client Controllers (src/client/)
Build all UI procedurally via Luau scripts (no manual Studio UI setup required) so the entire game runs immediately upon Rojo sync:

HUDController:

Top-center/left sleek rounded pill bars for Coins, Gems, Rebirths, and active Boost Countdown Timers (Super Luck 29:45).

Right-side large mobile-friendly action buttons: Cats (Inventory), Shop (Robux/Boosts), Rebirth, Daily Gift.

Floating damage numbers & coin popups (+25 Coins) using BillboardGui + TweenService whenever a node takes damage or breaks.

PetRenderController:

Renders equipped cats for ALL players in the workspace smoothly on the client (avoiding server physics lag).

Formation logic: Arranges equipped cats in a neat arc/grid behind the player's HumanoidRootPart using AlignPosition and AlignOrientation.

Attack state: When the player clicks a farmable node (or enables Auto-Farm nearby), cats smoothly dash toward the node, bob/hop in a scratching animation every AttackInterval seconds, and emit paw-slash particles.

HatchAnimationController:

Full-screen dimmed overlay with camera zoom or 3D ViewportFrame showcase.

Egg shakes violently (increasing frequency via TweenService), bursts open with colored rarity rays/confetti, plays a chime sound, and displays the hatched cat's Name, Rarity badge, Power, and Shiny status.

7. Recurring Monetization & Retention (src/server/Services/MonetizationService.luau)
Developer Products (MarketplaceService.ProcessReceipt):

Strictly check profile.ProcessedReceipts[receiptInfo.PurchaseId] before granting rewards to guarantee idempotency. Return Enum.ProductPurchaseDecision.PurchaseGranted ONLY after data is updated and queued for save.

Product Map (Use placeholder IDs 0000001–0000005 in a dedicated MonetizationConfig.luau):

SuperLuck_30m: Adds 1800 seconds to ActiveBoosts.SuperLuck (stacks if already active).

DoubleCoins_30m: Adds 1800 seconds to ActiveBoosts.DoubleCoins (stacks if already active).

TraitReroll_1x & TraitReroll_5x: Grants reroll tokens (or immediately rerolls a target cat's trait).

ServerLuck_15m: Sets global server luck attribute Workspace:SetAttribute("ServerLuckExpiry", ...) and fires GlobalAnnouncement remote to show a golden banner on every player's screen ("[PlayerName] activated 2x SERVER LUCK for 15 minutes!").

ExclusiveEgg_1x: Immediately executes a server-side roll on the ExclusiveRobuxEgg pool (bypassing inventory limits) and triggers the client hatch animation.

Retention Hooks:

Playtime Rewards: 6 milestones (3m, 7m, 15m, 30m, 45m, 60m per session) granting Coins, Gems, a free 5-min Luck Boost, and a Free Trait Reroll.

Daily Login Streak (`src/shared/DailyStreakConfig.luau`): 7-day repeating reward track (Coins, Gems, Super Luck, 2x Coins, Trait Rerolls). Streak state lives in `profile.DailyReward` (`LastClaimTime`, `Streak`, `AutoClaim`, `TotalClaims`). `GetStreakState` is shared by server and client so the countdown matches: a claim is available every 24h, the streak continues while the player returns within 48h, and it resets to Day 1 after a longer break (offline-safe, based on server clock). `AutoClaim` (default ON) claims the gift automatically on join; the client exposes a Daily Gift modal with the 7-day track, live countdown, Claim button and Auto-Claim toggle.

Gem Sinks & Navigation (Permanent Progression):

Gem Upgrade Shop (`src/shared/UpgradeConfig.luau` + `src/server/Services/UpgradeService.luau`): Spends Gems on permanent upgrades stored in `profile.UpgradeLevels`: MaxEquip (+1 slot), MaxInventory (+15 slots), ClickPower (+8% per level), WalkSpeed (+1.5 per level). Costs scale by `BaseCost * CostGrowth^level`; purchases are server-authoritative and survive Rebirth.

Zone Quick Teleport (`src/shared/ZoneConfig.luau`): Single shared zone definition used by both server spawning and the client Zones modal. `RequestTeleportZone` validates that the zone is unlocked and no recent teleport occurred, then moves the character to that zone's `SpawnArea` (fallback: `FallbackOrigin`).

8. Incremental Execution Plan for AI
Execute this specification strictly one step at a time. Generate Step 1 completely, verify all --!strict types match, and STOP to ask for confirmation before proceeding to Step 2:

Step 1: Shared Types, Configs & Network Registry

Create src/shared/Types.luau

Create src/shared/CatConfig.luau (Cats, Eggs, Rarities, Traits)

Create src/shared/Formulas.luau

Create src/shared/Remotes.luau (Auto-creates RemoteEvents and RemoteFunctions inside ReplicatedStorage.Remotes on server start and provides typed getters for client/server).

Step 2: Authoritative DataStore & Core Server Services

Create src/server/Services/DataService.luau (Session management, auto-save, reconciliation, leaderstats, client state replication).

Create src/server/Services/InventoryService.luau (Equip/Unequip validation, Lock/Unlock, Delete/Sell cats, Trait Reroll logic).

Create src/server/init.server.luau to bootstrap Step 2 services.

Step 3: World Spawner, Farming Combat & Pet Rendering

Create src/server/Services/FarmingService.luau (Spawns YarnBall/ScratchingPost nodes in zones with HP, validates player attacks, calculates DPS via Formulas, distributes Coins/Gems).

Create src/client/Controllers/PetRenderController.luau (Procedural fallback cat models, smooth follow formation, node attack dash animation, floating damage/coin numbers).

Step 4: Gacha Hatching System (Server RNG + Client Animation)

Create src/server/Services/EggService.luau (Distance check, coin deduction, weighted RNG with Luck multipliers, Shiny roll, inventory insertion).

Create src/client/Controllers/HatchAnimationController.luau (Egg capsule proximity trigger + ViewportFrame 3D egg shake & reveal animation).

Step 5: Complete Procedural HUD, Inventory, Shop & Monetization

Create src/server/Services/MonetizationService.luau (ProcessReceipt, Boost timers, Server-wide Luck broadcast, Playtime Rewards).

Create src/client/Controllers/HUDController.luau (Top currency/boost bars, Inventory grid with Equip/Trait Reroll buttons, Robux Shop modal, Rebirth modal, Global announcement banner).

Wire everything cleanly in src/server/init.server.luau and src/client/init.client.luau.