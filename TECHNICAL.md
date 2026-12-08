# Technical research

## Focused research reports

- [Vanilla meal happiness and seasoning](research/vanilla-meal-happiness.md) records Build 42.23.0-RC1 source evidence, the prepared disposable SP capture, and the pending item and consumption matrices.

Research began 2026-11-24 using the local Steam installation at `C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid`. Subsequent local logs identify Build 42.22.2 revision `3d39148846`. Milestone handoffs below are historical snapshots; the 2026-11-26 runtime findings at the end are the current test status.

## Food nutritional properties

## Finding: Food nutrition fields are data-driven and readable from Lua

### Status
Verified (calories, carbohydrates, lipids, proteins); Unverified (vitamins).

### Findings
Vanilla generated food definitions use `Calories`, `Carbohydrates`, `Lipids`, and `Proteins`. Vanilla Lua calls `item:getCalories()`, `getCarbohydrates()`, `getLipids()`, and `getProteins()`, and mutates them with matching setters. No `Vitamins` field or getter was found in the inspected vanilla Lua/item definitions.

### Evidence
- File: `media/scripts/generated/items/food.txt` (e.g. `PanFriedVegetablesForged`, `RedRadish`, `Tomato`, `Bacon`)
- API / method: `item:getCalories()`, `getLipids()`, `getCarbohydrates()`, `getProteins()` and matching `set...()`.
- Vanilla usage: `media/lua/shared/Fishing/Fish.lua:188-191` and `Fishing/fishing_properties.lua:729-732` scale all four fields.
- Context: shared Lua; field definitions are script data.

### Proposed implementation
Read the consumed item’s live values immediately before consumption, multiplied by the actually consumed fraction only after the consumption hook is verified.

### Limitations
Values may be altered at runtime (foraging/fishing/butchering scripts demonstrate this). Vitamins must not be assumed available.

### Design implications
The vitamin proposal needs an approved alternate source or must wait for API verification.

### Questions requiring approval
None yet; research first.

## Food consumption events

## Finding: The vanilla timed eat action delegates consumption to `IsoPlayer:Eat`

### Status
Partially verified.

### Findings
`ISEatFoodAction:complete()` and `:eat()` call `self.character:Eat(self.item, percentage, self.useUtensil)`. It also reports `EventEating` when the action starts. This is an implementation path, not evidence of a safe public mod event after nutrition application.

### Evidence
- File: `media/lua/shared/TimedActions/ISEatFoodAction.lua:98-101, 151-153, 174-182`.
- API / method: `IsoPlayer:Eat(item, percentage, useUtensil)`; `character:reportEvent("EventEating")`.
- Context: shared timed action; client inventory identity is refreshed in `start()` when `isClient()`.

### Proposed implementation
Do not hook `EventEating` or replace `Eat` until SP/MP coverage is tested. Find a supported post-consumption event or server-side interception point.

### Limitations
Drinking uses a separate `ISDrinkFluidAction.lua` path. Script inspection alone does not prove ordering, partial-consumption behavior, or server authority.

### Design implications
Duplicate prevention is a mandatory architecture item.

### Questions requiring approval
None.

## Evolved recipes

## Finding: Recipe eligibility and meal templates are script-defined

### Status
Verified for definitions; Unverified for final nutrient aggregation/provenance.

### Findings
`evolvedrecipe` entries declare `BaseItem`, `ResultItem`, `MaxItems`, cooking properties, and a `Template`. Food items declare `EvolvedRecipe` mappings with ingredient values and optional conditions such as `|Cooked`; some also use `Spice = true` and `EvolvedRecipeName`.

### Evidence
- File: `media/scripts/generated/evolvedrecipes.txt` (Soup, Pie, Sandwich, Salad entries).
- File: `media/scripts/generated/items/food.txt` (`RedRadish`, `Tomato`, `Potato`, `Bacon`, `BaconBits`).
- Properties: `EvolvedRecipe`, `EvolvedRecipeName`, `Spice`, `CanAddSpicesEmpty`, `AddIngredientIfCooked`.
- Context: parsed game script data; execution/aggregation code has not yet been located.

### Proposed implementation
Prefer final, live meal nutrition for base effects. Only add provenance/variety bonuses after testing whether ingredient data survives recipe construction.

### Limitations
No conclusion is recorded about how the engine sums nutrients or preserves constituents.

### Design implications
Ingredient-sensitive effects need a compatible fallback when provenance is unavailable.

### Questions requiring approval
None.

## Ingredient identification and item tags

## Finding: Item tags can be queried, but food-seasoning tag taxonomy is not established

### Status
Verified for querying registered tags; Partially verified for food classification; Unverified for runtime custom registration.

### Findings
Vanilla Lua uses `item:hasTag(ItemTag.CONSTANT)` and also resolves tag resources through `ItemTag.get(ResourceLocation.of(tag))`. Item definitions contain `Tags =` values (often namespaced, e.g. `base:herbaltea`), while spices are explicitly marked `Spice = true` in food definitions.

### Evidence
- File: `media/lua/server/Animal/ISScytheGrassCursor.lua:153` (`hasTag(ItemTag.HAND_SCYTHE)`).
- File: `media/lua/server/BuildingObjects/ISBuildIsoEntity.lua:724` (`ItemTag.get(ResourceLocation.of(tag))`).
- File: `media/scripts/generated/items/food.txt` (`TestHotDrink` tags `base:herbaltea`; `BaconBits` has `Spice = true`).
- Context: client/server/shared usages exist. `hasTag` is an item API.

### Proposed implementation
Classify compatible ingredients first by explicit food properties (`Spice`, `EvolvedRecipe`, nutrition) and recognized tags only when their semantics are verified. Provide a small opt-in compatibility definition layer for mods.

### Limitations
No evidence yet that arbitrary tags can be registered at runtime or that all herbs/seasonings share a stable tag.

### Design implications
Avoid assuming a universal `seasoning` tag or using a hard-coded vanilla-ID catalog.

### Questions requiring approval
None.

## Custom moodlets and notifications

## Finding: Native custom moodle extension is not yet evidenced

### Status
Unverified.

### Findings
The shared eating action reads vanilla `MoodleType.FOOD_EATEN`; no vanilla Lua moodle-registration script was located in the inspected media. Therefore custom moodle type registration, custom icons, and dynamic tooltip support are not claimed.

### Evidence
- File: `media/lua/shared/TimedActions/ISEatFoodAction.lua:14`.
- API / method: `character:getMoodles():getMoodleLevel(MoodleType.FOOD_EATEN)`.
- Context: shared Lua.

### Proposed implementation
Research/experiment with native extension first. If unsupported, use a narrowly scoped client presentation that consumes server-authoritative effect state.

### Limitations
Dynamic numbers and remaining duration in native moodle tooltips require an in-game test.

### Design implications
Discoverability presentation is a design gate, not an implementation assumption.

### Questions requiring approval
If custom moodles are unsupported, approve the allowed custom UI/notification level.

## Character stats, temporary effects, and expiration

## Finding: No safe temporary stat modifier selected

### Status
Unverified.

### Findings
No verified local Lua evidence yet identifies a reversible carrying-capacity, endurance-recovery, illness-resistance, or XP-rate modifier appropriate for this mod.

### Evidence
- File: `media/lua/shared/TimedActions/ISRestAction.lua` and player/stat Java APIs are candidates for targeted inspection; no API is asserted here.

### Proposed implementation
Store namespaced, versioned effect records with absolute world-time expiry, validate values on load, and derive effects at runtime rather than permanently altering character base stats.

### Limitations
Storage, replication, and the stat surface must be proven in-game before implementation.

### Design implications
Do not approve specific nutrient-to-stat promises yet.

### Questions requiring approval
Choose balance/stacking/stat targets only after an API feasibility report.

## Cooking proficiency and XP

## Finding: Cooking-related script data is present; effect hooks are not verified

### Status
Partially verified.

### Findings
Evolved recipes encode cooking constraints, but no verified vanilla Lua evidence yet shows a mod-safe hook to alter their quality or preserve custom ingredient metadata.

### Evidence
- File: `media/scripts/generated/evolvedrecipes.txt`.
- File: `media/lua/shared/Entity/TimedActions/ISHandcraftAction.lua:242` obtains `resItem:getModData()` in a craft path.
- Context: shared; this is not proof that it applies to evolved recipes.

### Proposed implementation
Treat cooking level as a calculation input only after consumption/recipe provenance is technically established.

### Limitations
XP award logic and evolved-recipe completion behavior need focused inspection/testing.

### Questions requiring approval
None.

## Multiplayer synchronization and persistence

## Finding: Vanilla demonstrates client-command/server-handler and mod-data patterns

### Status
Partially verified.

### Findings
Vanilla server scripts subscribe to `Events.OnClientCommand`; server code commonly uses `getModData()`, and world objects call `transmitModData()` after changes. This proves patterns, not automatic character-data replication nor food-effect authority.

### Evidence
- File: `media/lua/server/ClientCommands.lua:1346-1357` (`ClientCommands.OnClientCommand`; `Events.OnClientCommand.Add`).
- File: `media/lua/server/Camping/SCampfireGlobalObject.lua:263,286` (`isoObject:transmitModData()`).
- File: `media/lua/server/XpSystem/XpUpdate.lua:63,333` uses `owner:getModData()`/`playerObj:getModData()`.
- Context: server Lua.

### Proposed implementation
Make application/expiry server-authoritative in MP, persist only a namespaced/versioned effect record, and explicitly synchronize a display-safe projection to clients after proving the transport.

### Limitations
Player mod-data persistence and replication, clock consistency, reconnect behavior, and removal/reinstall behavior are untested.

### Design implications
Client-only buffs are unacceptable for MP.

### Questions requiring approval
None.

## Mod folder structure and loading behavior

## Finding: Static local templates establish the basic mod layout, not its runtime contract

### Status
Partially verified.

### Findings
The installation includes `mods/examplemod/mod.info` and `Workshop/ModTemplate/Contents/mods/ModTemplate/mod.info`. Both use a root `mod.info` containing at least `name` and `id`; the example mod places Lua below `media/lua`. The installation's vanilla Lua is separated into `media/lua/shared`, `client`, and `server`. This is static layout evidence only: it does not prove load order, every accepted `mod.info` key, or dedicated-server behavior for a new mod.

### Proposed implementation
Before gameplay implementation, create a no-gameplay diagnostic mod using the observed layout and validate loading in SP and a dedicated server.

### Limitations
The exact installed Build 42 revision remains unknown. `ProjectZomboid64.json` names `zombie/gameStates/MainScreenState` and `projectzomboid.jar`, but contains no revision number.

### Evidence
- File: `mods/examplemod/mod.info` (`name`, `id`, and optional descriptive fields); `mods/examplemod/media/lua/defines.lua`.
- File: `Workshop/ModTemplate/Contents/mods/ModTemplate/mod.info`.
- File: `media/lua/{shared,client,server}` directory layout.

## Follow-up consumption-path research

## Finding: Food, legacy bottle drinking, and fluid drinking have distinct application timing

### Status
Partially verified; no supported mod post-consumption event found.

### Findings
`ISEatFoodAction:complete()` calls `IsoPlayer:Eat(item, percentage, useUtensil)`. Its cancellation route calls the same method through `:serverStop()`/`:eat()` with progress-derived percentage. The action reports `EventEating` in `:start()`, before either path, so it cannot establish consumption. `ISDrinkFromBottle` calls its own `:drink()` in `:complete()` and cancellation; it changes thirst and fluid amount itself. `ISDrinkFluidAction` calls `IsoPlayer:DrinkFluid()` repeatedly from `:updateEat()`; on a server it is driven at the `drinkFluid` animation event, and it records a consumed ratio. Therefore a completed action is not a universal post-consumption boundary.

### Evidence
- File: `media/lua/shared/TimedActions/ISEatFoodAction.lua:98-101, 128-140, 151-153, 174-182, 246-259`.
- File: `media/lua/shared/TimedActions/ISDrinkFromBottle.lua:35-39, 52-89, 92-95`.
- File: `media/lua/shared/TimedActions/ISDrinkFluidAction.lua:22-37, 91-103, 113-123`.

### Design implications
Do not hook `EventEating`; it is an animation/reporting signal. Do not replace these vanilla actions or `IsoPlayer:Eat` on the basis of inspection alone. A future diagnostic must prove the authoritative engine-side observation point and measure actual deltas for each path.

## Temporary effect targets and time

## Finding: Read access to carrying capacity and direct endurance mutation are visible, but no safe temporary modifier contract is established

### Status
Partially verified.

### Findings
Vanilla reads `player:getMaxWeight()` in server XP code and exposes endurance through `player:getStats():get(CharacterStat.ENDURANCE)`; shared foraging code writes it with `:set(CharacterStat.ENDURANCE, value)`. These demonstrate availability, not a reversible modifier layer, an endurance-recovery-rate API, or multiplayer-safe synchronization for FoodEffects. `getGameTime():getWorldAgeHours()` is used by vanilla shared and server systems as world-relative time.

### Evidence
- File: `media/lua/server/XpSystem/XpUpdate.lua:16,33,72`.
- File: `media/lua/shared/Foraging/forageSystem.lua:1812,2202-2205`.
- File: `media/lua/shared/Farming/TimedActions/ISPlowAction.lua:160`; `media/lua/shared/Foraging/forageSystem.lua:874-875`.

### Recommendation
Use world-age hours for effect expiry if the diagnostic proves server consistency and player state persistence. Do not select carrying-capacity or endurance-recovery implementation until a reversible, server-authoritative surface is demonstrated. Directly topping up endurance is a transient state write, not evidence of a sustainable recovery-rate effect.

## Architecture proposal (conditional; no gameplay implementation approved)

The preconditions below apply to production. FE-011 allows an individually approved experiment in disposable saves. See `DECISIONS.md` and the proposed first slice in `HANDOFF.md`.

### Preconditions
This architecture may proceed only after diagnostics prove (1) an authoritative observation adapter for each supported consumption path, (2) player-record persistence and explicit client transport, (3) a reversible stat target, and (4) a minimal presentation route. No single universal hook is required. If a path cannot be supported, present any proposed gameplay scope reduction for approval.

### Proposed modules
- `shared/FoodEffects_Definitions.lua`: effect definitions, numeric validation, configurable duration caps, nutrient-to-effect mapping, and opt-in third-party compatibility definitions. No vanilla item-ID catalog.
- `server/FoodEffects_Consumption.lua`: the later-verified authoritative hook, live nutrition snapshot/delta calculation, idempotency guard, and rejection logging.
- `server/FoodEffects_State.lua`: versioned player record migration, expiry, additive-duration stacking, bounded variety history, and stat-target application/removal.
- `server/FoodEffects_Network.lua`: explicit display projection sent only after authoritative state changes and on join/reconnect.
- `client/FoodEffects_Presentation.lua`: notifications and the smallest approved display; never calculates gameplay authority.
- `shared/FoodEffects_Validation.lua`: finite-number checks, schema migration, cap enforcement, malformed-data recovery, and safe no-op behavior.

### Authoritative data model
Store one namespaced record per player, conceptually:

`{ version = 1, effects = { protein = { expiresAt = worldHours, strength = fixedOrDefined } }, variety = { entries = { { at = worldHours, categories = { protein = true, carbohydrate = true } } } }, processed = { token = worldHours } }`.

`expiresAt` is absolute world time. On a new contribution, server logic calculates `remaining = max(0, expiresAt - now)`, then `expiresAt = now + min(capHours, remaining + contributionHours)`. Strength is either constant per effect definition or omitted; it never grows through stacking. `processed` must be bounded and keyed only by a proven stable consumption transaction/item-delta identity. It must not rely on an item ID after the item can be destroyed.

### Nutrients, quality, and variety
Read live calories, carbohydrates, lipids, and proteins from the consumed object immediately around the verified consumption point. Calculate contribution from an observed delta or an observed engine fraction, not the requested percentage. Treat absent, non-finite, negative, or incompatible values as zero and skip safely. Base effects use final food nutrition, so they can work without provenance. `Spice = true` and verified tag semantics are candidates for meal-quality signals, but not a universal taxonomy. Cooking level may be captured as an input only after the supported skill/read path and evolved-meal provenance are proven. No formula is proposed yet.

Earlier draft (superseded by architecture review): nutrition-derived categories alone are not a proposed final dietary-variety classification. Investigate ingredient identity, food properties, tags, and evolved-recipe provenance before proposing a model; the category scheme and window remain subject to approval.

### Multiplayer, persistence, and failure behavior
In SP, the authoritative path and state manager run locally. In MP, the server alone validates consumption, mutates persistent state, expires effects, and applies/removes verified modifiers. The client receives a display-safe projection (effect key, expiry, fixed tier if approved) and may request a resync on login; it never submits nutrition or duration claims. Absolute world-age expiry is a candidate; expiry while disconnected as server time advances requires approval (FE-009). Unknown versions, malformed records, missing definitions, and removal/reinstallation must result in validation, pruning, or safe no-op—not permanent base-stat edits. The exact player-data persistence and transport calls remain unverified.

### Presentation
Native custom moodles remain unverified. First test registration, icon, and dynamic tooltip capabilities. If unsupported, request approval for a minimal client panel or tooltip plus server-triggered notifications; it should show effect name, source/change, and remaining duration. Do not build a large UI.

### Testing gate
The diagnostic matrix must cover full/partial food, cancelled food, legacy bottle drinking, fluid drinking over time, evolved meals, SP, listen-server MP, dedicated MP, duplicate packets/actions, reconnect, save/load, offline expiry, malformed records, third-party nutrition-only foods, and removal/reinstallation. It must also verify that the selected modifier is applied and removed exactly once.

### Questions requiring approval
None.

## Milestone handoff

**Milestone:** Agreed design direction recorded; second local Build 42 source-inspection pass and conditional architecture proposal complete; no gameplay code written.

**Findings:** Live Lua-readable calories/carbs/lipids/proteins; data-driven evolved recipes and `Spice`/`EvolvedRecipe` properties; queryable item tags; and separate food, bottle-drink, and incremental-fluid consumption paths. World-age hours are used by vanilla as a world-relative time source. Static templates establish the basic mod layout. Custom moodles, a supported post-consumption hook, player persistence/replication, reversible stat modifiers, evolved-meal provenance, and exact Build revision remain unverified.

**Files changed:** `DESIGN.md`, `TECHNICAL.md`, `DECISIONS.md`, `TODO.md`, `CHANGELOG.md`.

**Verified functionality:** Static local-source inspection only, including the shipped Lua actions and templates. No in-game, SP, MP, save/load, or mod-loading test has run.

**Unverified assumptions:** Exact Build revision; vitamins; native moodle extension; authoritative consumption interception; effect stat APIs; player-data persistence/replication; evolved ingredient provenance; and mod removal behavior.

**Decisions required:** After diagnostics, approve a verified stat target, balance values/caps, variety window/categories/thresholds, any Cooking-quality formula, and the fallback presentation if custom moodles are unavailable. Duration stacking itself is approved.

**Next steps:** Validate a no-gameplay diagnostic mod's loader contract; identify and test the authoritative consumption surface in SP and dedicated MP; then verify persistence/transport and one reversible target before seeking approval to implement gameplay.

## Milestone 3: local environment and diagnostic candidate

### Development environment

### Finding: the installed client is Build 42.22.2, revision `3d39148846`

### Status
Verified from local installation metadata and the most recent local game log. Runtime execution of this diagnostic mod is not yet verified.

### Findings

- Game installation: `C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid`.
- Steam application manifest: `C:\Program Files (x86)\Steam\steamapps\appmanifest_108600.acf`; `buildid` is `26486631`, and both `UserConfig.BetaKey` and `MountedConfig.BetaKey` are `pre-release`.
- Game-reported version: `%USERPROFILE%\Zomboid\version.txt` contains `42.22.2 3d39148846`; `%USERPROFILE%\Zomboid\console.txt:58,155` reports the same version.
- Bundled runtime: `jre64\bin\java.exe -version` reports OpenJDK `25.0.5+8-LTS`, Zulu25.38+107-CA.
- Dedicated-server launcher: `ProjectZomboidServer.bat` invokes `zombie.network.GameServer` using the bundled runtime and `projectzomboid.jar`. This confirms that a server launcher is installed alongside the client; it does not prove that a dedicated server has been configured or started.
- User mod directory: `%USERPROFILE%\Zomboid\mods`. Its installed `examplemod` confirms the observed root `mod.info` plus `media/lua` layout. Vanilla/template evidence remains `mods\examplemod\mod.info` and `Workshop\ModTemplate\Contents\mods\ModTemplate\mod.info`.

### Current logs

The existing `%USERPROFILE%\Zomboid\console.txt` was inspected before this diagnostic candidate was installed. It contains normal startup/version material and logs for pre-existing mods, but no `FoodEffectsDiagnostics` prefix. It is therefore not runtime evidence for this work.

### Targeted Java class inspection

### Finding: key engine surfaces exist, but their mod-safe authority and timing are still unproven

### Status
Partially verified by local `projectzomboid.jar` class metadata inspection. No decompiled source is redistributed; class names and JVM signatures only are recorded.

### Consumption and nutrition

- `zombie.characters.IsoGameCharacter` contains `Eat(zombie.inventory.InventoryItem, float, boolean): boolean`. `IsoPlayer` inherits this surface rather than declaring `Eat` directly. This corrects the shorthand `IsoPlayer:Eat` used by the Lua action discussion.
- Shipped Lua calls it from `media/lua/shared/TimedActions/ISEatFoodAction.lua:174` and from `:eat()` at lines 193-200. The cancelled SP route is `:serverStop()` at lines 141-152. `EventEating` is reported earlier in `:start()` at line 123.
- Shipped Lua calls `character:DrinkFluid(item, deltaToConsume, useUtensil)` from `media/lua/shared/TimedActions/ISDrinkFluidAction.lua:109-120`. That action calls `updateEat()` during non-client updates (lines 26-30), server `drinkFluid` animation events (42-47), and completion (104-106). Its observed `consumedRatio` is set at line 119.
- Legacy bottles use distinct Lua mutation in `media/lua/shared/TimedActions/ISDrinkFromBottle.lua:70-109`, including `stop()` at lines 48-56 and `complete()` at 111-114. It is not a `DrinkFluid` adapter.
- `zombie.inventory.types.Food` declares `getCalories(): float`, `getCarbohydrates(): float`, `getLipids(): float`, `getProteins(): float`, `getSpices(): ArrayList`, `hasSpices(): boolean`, `isSpice(): boolean`, and paired macro setters. These support live-value observation, not a conclusion about consumed deltas or evolved-meal provenance.

### Temporary targets and moodles

- `zombie.characters.IsoPlayer` declares `getMaxWeight(): float`, `getMaxWeightDelta(): float`, and `setMaxWeightDelta(float): void`. This is an available candidate surface only; it does not establish a reversible, multiplayer-safe modifier contract.
- `zombie.characters.Stats` declares `get(CharacterStat): float`, `set(CharacterStat, float): boolean`, and `isEnduranceRecharging(): boolean`. This confirms that direct endurance mutation is a resource write, not an endurance recovery-rate modifier.
- `zombie.scripting.objects.MoodleType` declares `get(ResourceLocation): MoodleType`, `register(String): MoodleType`, `register(boolean, String): MoodleType`, and `registerBase(String): MoodleType`. `zombie.characters.Moodles.Moodles` provides level/display/description accessors. No local evidence yet proves that a mod-registered type is rendered, persists correctly, can supply an icon/tooltip, or is safely Lua-accessible; custom native moodles remain unverified.

### Evolved recipes

- `zombie.scripting.objects.EvolvedRecipe` declares `getItemRecipe(InventoryItem)`, `getItemsList()`, `getPossibleItems()`, `isSpiceAdded(InventoryItem, InventoryItem)`, and two `useSpice(...)` overloads, one accepting a `Food` result. `Food` exposes its spices collection.
- These signatures demonstrate engine-level recipe/spice structures, but no inspected call path proves that completed evolved meals retain an ingredient list accessible to Lua. Ingredient-based variety remains deferred.

### Lua accessibility limitation

Lua call syntax in the shipped scripts proves accessibility only for the specific methods used there. Class metadata alone does not prove a method is exposed to Lua on every execution side. The diagnostic uses only methods already seen in local Lua (`getID`, `getFullType`, macro getters, `getWorldAgeHours`, `getModData`) plus player identity methods whose signatures were locally inspected, and it guards failed calls.

## Diagnostic mod: `FoodEffectsDiagnostics`

### Purpose and scope

`FoodEffectsDiagnostics` is a separate mod ID and is not the future production `FoodEffects` mod. Its files are in this repository at `FoodEffectsDiagnostics/`. It provides no buffs, presentation, stat writes, inventory mutation, recipes, item definitions, or vanilla-file changes.

The module logs with the stable prefix `[FoodEffectsDiagnostics]`. Shared, client, and server scripts log their own load marker. The shared script then experimentally wraps source-evidenced timed-action methods:

- food: `ISEatFoodAction.complete`, `eat`, `serverStop`;
- legacy bottle: `ISDrinkFromBottle.complete`, `drink`, `stop`;
- fluid: `ISDrinkFluidAction.animEvent`, `complete`, `updateEat`.

The wrappers log side, hook, before/after ordering, invocation counter, world-age clock, player username/online ID when available, item type/ID, live nutrition before/after, requested fraction, and the action's `consumedRatio` when that action exposes one. Each wrapper delegates the original arguments unchanged and returns its observed single return value unchanged. They are diagnostic instrumentation only, not a post-consumption API recommendation.

On a non-client wrapper invocation, the module writes only `player:getModData().FoodEffectsDiagnostics_v1`, containing a schema, last hook, world age, and side. It logs the prior Lua type and replaces absent or malformed prior values with this fresh disposable record. It deliberately has no consumer and affects no base stats or inventory. Persistence, server ownership, replication, malformed-record recovery, and safe removal have not been runtime tested.

### Consumption architecture proposal after review

The production design must not require one hook for all paths. Subject to diagnostic evidence, it should have separate Food, LegacyBottle, and Fluid consumption adapters. Each adapter may emit only fields it actually observes into one internal record:

`{ playerIdentity?, itemType?, itemInstanceId?, nutritionDelta?, consumedFraction?, executionContext, transactionIdentity?, worldAgeHours?, ingredientMetadata?, qualityMetadata? }`.

Question-marked fields are optional because they have not all been proven. The shared domain layer validates finite values, rejects malformed records, computes nutrients/duration/variety, and deduplicates only with a stable identity proven by tests. Authority-specific code observes actions, stores state, synchronizes display data, and applies a later-approved reversible target. Shared code must make no client-authority assumption.

Nutrition-derived macro categories are insufficient for dietary variety: a repeatedly consumed balanced meal could satisfy them without actual variety. Ingredient identity, food properties, tags, `Food:getSpices()`, and evolved-recipe provenance are investigation inputs, not a finalized taxonomy. A classification model requires later evidence and approval.

Absolute world-age expiry remains technically plausible because `getGameTime():getWorldAgeHours()` is locally used by vanilla and exposed in class metadata. Whether a disconnected player's effects expire while a server world advances is explicitly proposed in FE-009 and requires human gameplay approval.

### Human runtime test workflow

Do not install this into a valued save. Use a disposable save and back it up before the test.

1. With the game closed, copy the repository's `FoodEffectsDiagnostics` directory to `%USERPROFILE%\Zomboid\mods\FoodEffectsDiagnostics`. Confirm that it contains both `mod.info` and `42\mod.info`, with scripts under `42\media\lua`. If replacing the earlier copied candidate, remove or rename that old copy first so stale files do not remain. A junction to the repository folder also exposes this layout.
2. Start Project Zomboid, enable **FoodEffects Diagnostics** in the Mods screen, create a new disposable single-player sandbox, and load it. Do not enable it alongside a future production FoodEffects mod.
3. Quit after reaching the world. In `%USERPROFILE%\Zomboid\console.txt`, find `[FoodEffectsDiagnostics]`. Expected loader evidence is `shared-load=true`, `client-load=true`, and wrapper `installed=true` records. A missing marker or Lua error stops the test; collect the complete log before changing the candidate.
4. In that same save, first eat one ordinary food completely. Record all diagnostic lines between the first `ISEatFoodAction` `before` and last matching `after` record. Verify whether the macro values or item state change, whether `complete` and/or `eat` runs, which side logs it, and whether the test record is written once or more.
5. Repeat separately for a quarter, half, and multiple actions on the same food; cancellation before any consumption; cancellation after partial consumption; and an item that disappears after consumption. Compare requested and observed values; do not equate them without matching deltas.
6. Only after ordinary food is understood, test one evolved meal, a legacy bottle, and incremental fluid drinking. For fluids, preserve the complete sequence of `animEvent`, `updateEat`, and `complete` records so duplicate observation can be assessed.
7. Save, quit, reload, and repeat one food observation. Inspect the player `modData` only through available debugging tools; do not hand-edit production saves. Then remove the diagnostic mod from the disposable save, load it once, reinstall it, and record warnings/errors. This is a test for safety, not proof of a production migration plan.
8. For dedicated MP, copy the same folder to the server's `Zomboid/mods` location, configure the server to load mod ID `FoodEffectsDiagnostics` through the normal server mod configuration, restart it, connect a client with the matching mod, and repeat steps 3-7. Collect both the server console/log and connecting client's `console.txt`; compare side, player identity, world age, and duplicate invocation ordering.

For the expanded diagnostic, save the `record-before` and `created-or-updated` lines after a food action. Disconnect/reconnect, or save and restart the server, then perform one food action and compare its first `record-before` fields to the last record written before the restart. The first action will replace that record after logging it. This tests an observed read on the side that invokes the wrapper; it does not by itself prove client synchronization. Use disposable saves. Do not inject malformed records without a separate controlled test.

The local standard client log is `%USERPROFILE%\Zomboid\console.txt`. Dedicated-server log locations depend on the configured server profile; use the server console output and its profile's `Zomboid\Server`/`Logs` files, then report the exact path used. `%USERPROFILE%\Zomboid\logs.zip` may be included with the raw `console.txt` when sharing evidence.

### Tests executed by Codex at the initial candidate handoff (historical)

- Static layout comparison against local template/example and user-mod directory: passed.
- Static scan that the candidate has one root `mod.info` and shared/client/server Lua files: passed.
- Local source/class metadata inspection: passed.
- Game loading, SP consumption, dedicated server, persistence, transport, mod removal, and runtime log generation: not executed. No diagnostic output exists yet.

## Milestone 3 handoff

**Milestone:** Technical proof-of-concept candidate prepared; runtime validation pending human execution.

**Findings:** Exact installed version, branch, runtime, game path, local mod layout, and server launcher are now evidenced. Food, bottle, and fluid paths have distinct source-evidenced observation points. Class metadata exposes food macro/spice accessors, a possible max-weight delta surface, direct stat resource writes, and moodle registration methods, but none alone establishes a production-safe effect target or custom moodle.

**Files changed:** `FoodEffectsDiagnostics/mod.info`; `FoodEffectsDiagnostics/media/lua/shared/FoodEffectsDiagnostics/{Diagnostics,Consumption}.lua`; `FoodEffectsDiagnostics/media/lua/client/FoodEffectsDiagnostics_Client.lua`; `FoodEffectsDiagnostics/media/lua/server/FoodEffectsDiagnostics_Server.lua`; `TECHNICAL.md`; `TODO.md`; `DECISIONS.md`; `CHANGELOG.md`.

**Verified functionality:** Static diagnostic layout and source references only. The candidate has not loaded in-game.

**Unverified assumptions:** Timed-action wrapping is loadable and preserves behavior in Build 42.22.2; wrappers execute in the authoritative context; records persist/replicate; player identity methods are Lua-accessible; item snapshots reflect actual nutritional contribution; ingredient provenance survives; native moodles render; a max-weight delta is a safe reversible modifier; and offline expiry semantics are acceptable.

**Failed experiments:** No runtime experiment was attempted. An external Java decompiler/JDK `javap` binary was not installed; class-file metadata inspection was used instead and only signatures are recorded.

**Remaining blockers:** Human SP/MP logs; authoritative post-consumption and deduplication proof; persistence/transport proof; evolved-provenance proof; reversible target proof; moodle/presentation proof; third-party/malformed-data tests; and approval of offline expiry behavior, variety classification, balance values, and any fallback UI.

**Decisions required:** Approve or reject FE-009 after server/offline-time evidence. Review FE-008 once adapter results exist. No new stat target, balance, variety categories, or presentation route is ready for approval.

**Historical decision correction:** FE-003 says stacking remains undecided, while FE-004 already approves duration stacking. FE-003 is preserved as the earlier broad effect-model record; FE-004 is the controlling approved decision for stacking. Only numeric values, caps, and target effects remain undecided.

**Next steps:** Run the smallest SP ordinary-food test, attach the raw diagnostic excerpts, and review their ordering before enabling any drink, persistence, or dedicated-MP test. Do not begin production gameplay implementation.

## Diagnostic layout correction handoff

**Milestone:** Repository candidate reorganized into the Build 42 versioned layout after the user reported the original root-only layout did not appear in the Mods menu, both as a junction and a copy.

**Findings:** Locally installed Workshop mod `steamapps\workshop\content\108600\2142622992\mods\RepairAnyClothes` has root `mod.info` and `42\mod.info` with versioned content. This is supporting evidence, not proof that the new candidate loads. The earlier template comparison was insufficient to establish the Build 42 loader contract.

**Changed files:** Diagnostic Lua files moved from `FoodEffectsDiagnostics\media` to `FoodEffectsDiagnostics\42\media`; identical `42\mod.info` added; installation instructions, TODO and changelog updated.

**Verified functionality:** Layout and metadata can be checked statically. Runtime discovery and script loading have not been verified.

**Unverified assumptions:** The versioned layout resolves discovery and all diagnostic scripts load correctly.

**Decisions required:** None; this is a diagnostic packaging correction.

**Next steps:** Restart the game with the corrected folder or junction, verify the mod appears, then conduct the smallest SP loading and consumption test and inspect the log.

## Diagnostic instrumentation follow-up (2026-11-26)

**Milestone:** Expanded diagnostic candidate prepared for the next test round.

**Findings:** The human-hosted multiplayer server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_09-23_DebugLog-server.txt:1279` shows server loading. At lines 1951-1953 a requested quarter of minced meat reduced live calories 225 to 150; at 1974-1976 a removed sausage returned NaN food values; at 1986-1991 the user-confirmed interrupted bun action nested `eat` within `serverStop`, producing two observations of one partial change. The test record was observed within the same session; persistence is not established. Client `console.txt` shows connected client-side loading. Missing animation-directory exceptions were also logged and their significance is unverified.

**Changed files:** `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Consumption.lua` and `Diagnostics.lua`, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`.

**Verified functionality:** Local vanilla `ISEatFoodAction.lua:141-152,193-199` supports logging the `eat` argument and progress; `ISDrinkFromBottle.lua:70-105` and `ISDrinkFluidAction.lua:109-119` support fluid amount/ratio observation. Static checks only for the new changes; the prior version ran in hosted MP.

**Instrumentation:** Per-process weak-keyed action IDs and nested parent invocation IDs identify observations within an action object; they are not stable across client/server, reload, or suitable as production transaction IDs. `argumentFraction` is the value passed to `eat` or `drink`, not necessarily the engine-consumed fraction. Job/network progress and fluid amount/ratio are guarded best-effort snapshots. `record-before` prints the previous namespaced record before each replacement, including schema, hook, clock and side. No synchronization mechanism is added or assumed. Diagnostic snapshot and record failures are guarded; underlying vanilla methods are still called with unchanged arguments and their existing single return value.

**Unverified assumptions:** New logging loads and behaves as expected in the game; action identity spans relevant callbacks; fields survive reconnect/restart; fluid methods are available in all applicable cases. Calls absent from a path may log `nil`. No claim is made that item deltas equal player nutrition applied.

**Failed experiments / blockers:** No new runtime test executed. Client synchronization, dedicated standalone server, SP, cancellation at zero progress, portion/repeated-item coverage, drinks, evolved meals, and persistence remain unverified.

**Decisions required:** None for this diagnostic instrumentation; gameplay decisions remain gated.

**Next steps:** Install the updated candidate on client and server, restart, and run immediate cancellation, fresh quarter/half portions, repeated actions on one item, and complete removal. Capture both logs, then test the record before/after reconnect and server restart in a disposable save.

## Diagnostic progress lookup fix (2026-11-26)

**Milestone:** Corrected an instrumentation error found during hosted multiplayer testing.

**Findings:** `diagnostic-logs/2026-11-26-0937-multiplayer/server-debug.txt:1993` traces repeated errors to `actionSnapshot` calling vanilla `ISBaseTimedAction:getJobDelta()`. Installed `media/lua/shared/TimedActions/ISBaseTimedAction.lua:36-37` dereferences `self.action`, absent on the observed server path. `pcall` caught the failure but the engine still logged stack traces. The snapshot now checks `action.action` first; missing job progress logs as nil and network progress remains independently observed.

**Changed files:** `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Diagnostics.lua`, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`.

**Verified functionality:** Static inspection shows the new guard precedes the diagnostic `getJobDelta` call and leaves the original wrappers untouched. Previous hosted MP logs show network progress was available when job progress was nil.

**Tests and environments:** Local source/log inspection and static checks only; this fix has not been run in Project Zomboid.

**Unverified assumptions:** The guard removes the observed errors in-game and local job progress remains available in SP/client execution. Other diagnostic calls and unrelated missing animation-directory messages have not been proven error-free.

**Failed experiments:** The earlier `pcall` did not prevent engine error logging; it did not establish the getter was safe without `self.action`.

**Remaining blockers:** Runtime verification of the fix, subsequent SP and MP diagnostic tests, and the existing production gates remain outstanding.

**Decisions required:** None; no gameplay decision changed.

**Next steps:** Restart with the updated diagnostic on each participating installation, perform a small SP food action and an MP action, and inspect logs for progress and absence of the repeated `getJobDelta` error.

## SP and hosted multiplayer runtime findings (2026-11-26)

### Scope and evidence

The human developer ran a locally hosted multiplayer server and client on Build 42.22.2, followed by single-player tests with game debug mode enabled for spawning items. Debug-mode effects on the results have not been separately controlled. These are observations from the diagnostic mod, not proof of comprehensive consumption coverage or production safety. Saved evidence is in `diagnostic-logs/2026-11-26-0937-multiplayer/server-debug.txt`, `client-console.txt`, and `diagnostic-logs/2026-11-26-0952-singleplayer/client-console.txt` and `debug.txt`. These logs may include player names, server/network information, and other personal data; review before sharing.

### Food portions, removal, and cancellation

- In SP, the same beef jerky item went from 410 to 307.5 calories after requested `0.25`, then to approximately 102.5 after requested `0.5` (`client-console.txt:875-880`). The second item delta is approximately 205, or half its original 410, not half the 307.5 remaining. This is an observation for this item and sequence, not a universal formula or proof of nutrition applied to the player.
- In hosted MP, one `PanFriedVegetables` item went from approximately 121.02 to 90.765 to 60.51 calories across two `0.25` actions; the final requested `1` removed it (`server-debug.txt:8068-8355`). Each action had a separate process-local diagnostic action ID.
- Removed items returned `NaN` nutritional fields after the call: SP meat stick and fries (`client-console.txt:883-896`) and MP meal/hotdog (`server-debug.txt:8299-8471`). Presence and finite values must be checked; an invalid post-removal snapshot cannot independently prove the actual amount applied to the player.
- User-confirmed interrupted MP bun consumption nested `ISEatFoodAction.eat` inside `serverStop` in the earlier server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_09-23_DebugLog-server.txt:1986-1991`. The SP interrupted jerky action similarly logged action 7 with nested invocation 8, progress and `eat` argument approximately 0.0724, and calories 102.5 to 72.81 (`client-console.txt:899-905`). These are paired observations of one interrupted action, not separate consumption transactions. No true zero-consumption cancellation is established.

### Fluids and test record

- SP soda used incremental `ISDrinkFluidAction.updateEat` observations: fill ratio went from 1 to 0.75 for a requested quarter, with the final nested completion update showing no additional delta (`client-console.txt:907-916,1579-1588`). Several calls showed no change. Hosted MP beer also generated nested `animEvent`/`updateEat` observations (`server-debug.txt:2041-2224`). Neither case establishes nutrient application or the legacy bottle path.
- The first record-before in the later hosted server session reports the earlier `ISEatFoodAction.serverStop` and world age `4.138049125671387` (`server-debug.txt:2166`), matching the previous server session's bun record (`%USERPROFILE%\Zomboid\Logs\2026-11-26_09-23_DebugLog-server.txt:1991`). This is evidence that this player's diagnostic record survived that intervening hosted-server restart. It does not prove explicit replication, independent reconnect behavior, other characters, malformed-data recovery, or removal/reinstallation safety.
- The expanded diagnostic generated repeated `getJobDelta` errors in the hosted MP run because its server action lacked `self.action`. After the guard was added, the subsequent SP log contains job progress and no matching `getJobDelta` exception. The guarded server path has not yet been rerun; the fix is not verified in MP. The SP fluid test also generated many log and record writes, including calls with no observed change; instrumentation volume needs review before larger tests.

### Milestone handoff

**Milestone:** Initial human-run SP and hosted MP diagnostics reviewed; milestone remains partial.

**Findings:** Corrected packaging loaded on the tested client and hosted server. Observed food portions, cancellation nesting, item removal, incremental fluids, and one server-restart record read are documented above. Earlier handoff claims of no runtime tests describe their original dates only.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`. No gameplay or diagnostic code changed in this documentation update.

**Verified functionality:** The recorded diagnostic cases executed in SP and hosted MP; specific item snapshots and correlation fields appear in the referenced logs. SP job progress appears after the guard without the previously observed matching error.

**Tests executed and environments:** Human-run SP with debug mode enabled and locally hosted multiplayer on Build 42.22.2. Standalone dedicated-server, independent client synchronization, and controlled persistence tests were not executed.

**Unverified assumptions:** Item nutrition deltas equal the nutrition applied to the character; requested fractions generalize to all food; local action IDs identify network transactions; debug mode had no effect on action behavior; all consumption paths are observable and authoritative; and the progress fix prevents server errors.

**Failed experiments:** The prior diagnostic progress lookup caused repeated server error traces despite `pcall`; the guard is statically justified and SP-tested, but awaits an MP retest. Initial root-only packaging was not discovered. Missing diagnostic animation-directory exceptions remain unexplained.

**Remaining blockers:** Test zero-consumption cancellation, player nutrition application, evolved-meal provenance, legacy bottle path, standalone dedicated MP, reconnect and client transport, malformed/missing records, removal/reinstall, third-party foods, reversible stat targets, and presentation. Investigate high-volume fluid logging and record writes before scaling tests.

**Decisions required:** Gameplay and architecture gates remain as recorded: FE-008 is proposed; offline expiry FE-009 requires approval; no balance, target, variety taxonomy, or fallback UI has been approved.

**Next steps:** Retest the progress guard on hosted MP, then plan controlled player-nutrition, zero-progress cancellation, and persistence/transport experiments before expanding consumption coverage. Keep production gameplay implementation blocked.

## Milestone 4: separately enabled feasibility candidates (2026-11-26)

### Scope and evidence

All experiment switches in `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua` default to `false`. Set only the desired switch to `true` on every applicable installation and restart the game/server. Restore all switches to `false` after testing. Use disposable saves and characters, and record whether debug mode, instant actions, or administrative powers are active. The candidate is untested in-game. Earlier SP and hosted MP tests used Build 42.22.2 revision `3d39148846`; the human reported SP debug mode, but MP debug/admin settings were not established. Previous tested diagnostic versions predate this change; the checkout prior to this work was commit `c806506`, but no exact per-test code hash was captured and the earlier logs cannot be definitively assigned that revision. This candidate is uncommitted; identify the actual tested revision with `git rev-parse HEAD` and record SHA-256 hashes of the diagnostic Lua files as well as any local edits.

### 1. Consumption and player nutrition

`consumption=true` enables the experimental food and bottle wrappers and the narrower fluid `updateEat` wrapper. Shared snapshots now include player nutrition getters from `player:getNutrition()`. Installed `media/lua/shared/TimedActions/ISEatFoodAction.lua:14` references `getCalories()` in a comment; `media/lua/client/XpSystem/ISUI/ISCharacterScreen.lua:117` actively calls `getNutrition():getWeight()`. Local JAR `zombie.characters.BodyDamage.Nutrition` class metadata contains names `getCalories`, `getCarbohydrates`, `getLipids`, `getProteins`; exact signatures, Lua exposure, and server behavior are not established by these names. Values may be nil; a player delta can be affected by vanilla mechanics, clamping, timing, or replication and must not automatically be considered authoritative contribution.

Food `complete` directly calls `Eat` and cancellation `serverStop` delegates to `eat` (`ISEatFoodAction.lua:141-152,173-175,193-199`). Their wrappers are candidate boundaries, not unique production transactions: `serverStop` and `eat` nest. Legacy bottle `drink` is the mutation candidate (`ISDrinkFromBottle.lua:70-109`). Fluid `updateEat` is the narrowest Lua boundary located in this pass (`ISDrinkFluidAction.lua:104-120`); underlying Java may perform other paths. Its unchanged snapshots are suppressed only when both amount and ratio were available and unchanged; missing measurements are logged. Fluid pre-state is captured before the call and printed as `phase=before-saved` after the original call; if the original throws, no saved pre-state is printed. No automatic zero substitution for NaN or normalized production contributions exists. Food wrapper result is the Lua method's return, not the inner Java `Eat` result.

**Procedure:** Enable only `consumption`, restart, use a disposable player and ordinary food with known starting values. Eat one quarter, then half of the same item, then the remainder; repeat with immediate and later cancellation. Compare paired item and player fields, requested fraction, invocation/action IDs, item presence and `result`; retain before and after lines and separately record your actions. Repeat on hosted MP with server and client logs, then standalone dedicated MP. Success means the candidate logs comparable fields and return/control behavior remains unchanged in the specific case; it does not prove authority. Stop if there are Lua errors, missing hooks, unexplained changes, or interference with vanilla behavior. Finish with `consumption=false` and restart. The previously observed server `getJobDelta` error needs an explicit hosted MP retest.

### 2. Carrying-capacity preflight — mutation blocked

Local class metadata inspection previously found `IsoPlayer.getMaxWeight(): float`, `getMaxWeightDelta(): float`, and `setMaxWeightDelta(float): void`; class signatures alone do not establish Lua exposure. `capacity=true` exposes `FoodEffectsDiagnostics.inspectCapacity(getPlayer())` for a Lua debug evaluator. It logs `[FoodEffectsDiagnostics] experiment=capacity` with player, effective max weight and delta, without a setter. Run only with a disposable character. If values are nil or errors occur, record failure; disable and restart afterward.

No mutation or restoration code has been supplied: safe restoration across save/load, unexpected termination, concurrent writers, and mod removal is not demonstrated. Therefore there is no safe test value, no setter-based runtime test or cleanup guarantee yet. Investigate the setter, persistence and ownership before proposing a controlled reversible mutation protocol; stop rather than leave a changed value on a save. MaxWeightDelta is not approved as a production effect.

### 3. Moodle preflight — registration blocked

Local JAR class metadata reports `zombie.scripting.objects.MoodleType.register(String): MoodleType`, `register(boolean,String): MoodleType`, `registerBase(String): MoodleType`, and `get(ResourceLocation): MoodleType`; visibility, Lua exposure and registration timing are not established. `moodle=true` exposes `FoodEffectsDiagnostics.inspectMoodle()` in a Lua debug evaluator, logging `[FoodEffectsDiagnostics] experiment=moodle phase=inspect`. A non-nil registration member alone is not proof it can safely be called. Disable and restart after the check. No native type, level, icon, tooltip or duration is registered or controlled; source and timing evidence is insufficient for a safe, meaningful synthetic native registration test. No external framework was added or evaluated. The exact availability and entry point of a Lua debug evaluator in this installation remain to be confirmed by the human; these preflights cannot be claimed executed until then.

### 4. Persistence and synthetic transport

Enable only `persistenceTransport` on server and client and restart. For SP, invoke `FoodEffectsDiagnostics.probeSinglePlayerRecord(getPlayer())` from a Lua debug evaluator, save and quit, reload the same character and invoke again. Compare `experiment=persistence` `previousCount` and `count`; a second consecutive value is evidence only for that character/save path. For MP invoke `FoodEffectsDiagnostics.requestTransportProbe()` from the connected client's evaluator. The server handles the named request using the player supplied by `OnClientCommand`, increments a bounded synthetic namespaced record on that player, and sends the server-created count and world age only to that player via `sendServerCommand`. The client logs `experiment=transport phase=client` with both clocks. Local vanilla examples: `media/lua/shared/Util/LuaNet.lua:123,260-263`, `media/lua/server/ClientCommands.lua:1357`, `media/lua/client/ServerCommands.lua:218`, and `media/lua/shared/BuildingObjects/TimedActions/ISMultiStageBuild.lua:169`.

Compare the server `previousCount` and client count with reconnect, server restart, and a second disposable character, each separately. Repeat on standalone dedicated MP. A received matching server payload establishes only transport of synthetic data, not client trust, gameplay authority, or automatic mod-data synchronization. Stop on Lua errors, missing/misrouted response, or unexpected character crossover. Restore configuration and restart; removal/reinstallation and malformed records need separate disposable-save tests. No client nutrient or duration claim is accepted. Because the evaluator entry point has not been verified, command availability and this entire transport procedure remain experimental.

### Privacy review

`git ls-files diagnostic-logs` shows the four previous raw logs are already tracked at `c806506`. Static pattern review found usernames, network-address-like strings, machine-specific paths and Steam-ID references across them; the hosted server log also contains credential-related words, but the presence of an actual secret has not been established. Subsequent privacy cleanup retained hash-verified raw copies in Git-ignored `diagnostic-logs-private/` and replaced the tracked working copies with diagnostic-only lines, redacted usernames, and placeholders preserving line numbers. Non-diagnostic evidence such as stack traces is available in the local private copies, not those extracts. This is a conservative filter, not a guarantee of anonymity; review before sharing. Commit `c806506` and any copies of its history still contain unsanitized logs. No history was rewritten and no additional logs were committed.

### Milestone 4 handoff

**Milestone:** Partial: consumption and transport candidate instrumentation plus capacity and moodle read-only preflights prepared. No in-game Milestone 4 experiment was run by Codex.

**Findings:** Existing SP/hosted MP item observations remain valid for their tested revisions. Candidate nutrition access is source/class-name supported but not verified at runtime. Capacity mutation is stopped pending safe restoration; native moodle registration remains blocked on exposure and lifecycle evidence. Transport uses a server-generated synthetic record and requires human runtime verification.

**Files changed:** `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/{Config,Consumption,Diagnostics,Feasibility}.lua`, client/server diagnostic Lua files, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`.

**Tests executed:** Read-only local source, JAR-name metadata and Git log/privacy pattern inspection; static `git diff --check`. No Lua compiler was found and no game, dedicated server, stat mutation, moodle registration, persistence, or network probe was executed for this candidate.

**Tests requiring human execution:** Each independently enabled experiment as above, starting with SP food and then hosted MP; identify a functioning debug evaluator before manual probes. Repeat without debug/admin powers where practical and record revision and settings.

**Failed experiments and limitations:** Previous MP `getJobDelta` failure still awaits server retest. Capacity restoration and native registration are unproven, so their requested mutation/visible-moodle experiments are not implemented. Transport, elapsed world-age semantics, class Lua exposure, and contribution authority remain unverified. Debug probes depend on a not-yet-verified evaluator. No normalized contribution or production effect exists.

**Proposed architecture:** FE-008 remains proposed. Prefer observing the narrowest proven mutation boundary and structurally avoiding nested duplicates; local action IDs are diagnostic only. Validate any eventual contribution as finite and non-negative; do not treat NaN as zero or item disappearance as proof of consumption.

**Decisions required:** No new gameplay decision is approved. FE-009 offline expiration remains proposed; review capacity, presentation, nutrition scope and balance only after evidence exists.

**Recommendation:** The first production effect is not yet technically feasible to approve: reliable authoritative contribution, reversible modifier ownership, persistence/transport, and a presentation route remain unproven.

## Milestone 4 SP nutrition observation (2026-11-26)

**Milestone:** Human-run SP consumption probe captured player and item nutrition around repeated portions, removal, and two interruptions.

**Environment and revision:** Build 42.22.2 `3d39148846`; repository `82b6ffc` with local configuration changed to `consumption=true` and the other three flags false. The installed diagnostic directory is a junction to this repository. Debug mode, instant-action options, and administrator settings for this specific run were not established. Raw source evidence was copied to Git-ignored `diagnostic-logs-private/2026-11-26-1048-singleplayer/console.txt`; it contains player identity and should not be committed or shared unsanitized.

**Findings:** At log lines 834-839, the same `Base.BeefJerky` item was consumed as quarter, half, remainder. Immediately surrounding each `complete` wrapper, the player's calorie values increased by 102.5, 205, and 102.5 respectively; the first two correspond to the decreases in the item, and the final increase equals the finite pre-removal remainder, while post-removal item fields were NaN. Player carbohydrate/lipid/protein changes in these examples likewise match the corresponding finite item changes to floating-point precision. Between actions player nutrition values also changed, so compare each immediate before/after pair, not separate action timestamps.

At lines 840-847, the user attempted an immediate and a later cancellation. Both entered `serverStop` and nested `eat`, with observed progress/argument fractions approximately 0.07931 and 0.38966; both produced player and item changes. The early attempt therefore does not establish a zero-consumption cancellation. `serverStop` and `eat` bracket the same mutation, not two independent contributions. The Lua `complete` return was true; it is not the inner Java `Eat` return. These are observations for this SP sequence, not evidence that item deltas always equal player nutrition or that MP authority matches SP.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`; private raw log copy created, no gameplay or diagnostic code changed. User's existing `Config.lua` edit remains intact.

**Verified functionality:** In this SP run player nutrition getters returned values, correlation and progress fields appeared, and no matching diagnostic `snapshot-error`, `record-error`, or prior `getJobDelta` error was found in the captured console log. The log copy was hash-checked against its source.

**Unverified assumptions / failed experiments:** Zero-progress cancellation was not achieved. Other food properties, clamping, removal for non-consumption, debug-mode effects, multiplayer nutrition authority and synchronization, and the guarded getter on the server remain unverified. No production transaction identity or normalization algorithm is established.

**Decisions required:** None; FE-007 continues to block production gameplay implementation.

**Next steps:** Run the same controlled actions on hosted MP and inspect both server and client logs, including the guarded progress lookup; then separately examine cancellation without a mutation and nutrition clamping. Record debug/admin settings and preserve raw logs privately.

## Milestone 4 hosted MP nutrition observation (2026-11-26)

**Milestone:** Human-run hosted MP consumption probe compared server player nutrition and item snapshots and retested the guarded progress lookup.

**Environment and revision:** Build 42.22.2 `3d39148846`, repository `82b6ffc` with local `Config.lua` modified to `consumption=true` and other switches false. Diagnostic installation is a junction to the repository. Debug and admin settings during this run were not established. Raw server and client logs were copied and hash-checked to Git-ignored `diagnostic-logs-private/2026-11-26-1050-multiplayer/`; they contain identifying information and must not be committed unsanitized.

**Findings:** Server lines 2532-2547 show one beef jerky item consumed as quarter, half, remainder: player calorie gains of 102.5, 205, and approximately 102.5001; corresponding finite item decreases were 102.5 and approximately 205, followed by NaN on removal from a finite pre-state of approximately 102.5. Additional quarter consumption used a second item. Carbohydrate, lipid, and protein changes likewise match observed item decreases in these recorded actions to floating-point precision. This is evidence for the observed hosted server actions, not universal proof of authority or of player-nutrition deltas as contribution under clamping or concurrent effects.

Server lines 2549-2557 show two interrupted actions with `eat` arguments approximately 0.09030 and 0.51401 and matching player/item calorie changes. Both consumed food; a zero-consumption cancellation was not established. Nested `serverStop`/`eat` snapshots are one observed action each. Server progress was `networkProgress` while `jobProgress` was nil. Server and client captures contain no matching diagnostic snapshot/record errors or prior `getJobDelta` exception. The client loaded wrappers but had no `ISEatFoodAction` phase records in this capture, so client-side food nutrition changes and explicit synchronization are not established.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`; two raw logs copied privately. User's existing diagnostic config change remains intact.

**Verified functionality:** Specific SP and hosted MP tests returned player nutrition readings and the recorded values above; guarded progress logging did not produce the previous matching error in this hosted MP run. This does not establish standalone dedicated-server coverage or all invocation contexts.

**Unverified assumptions / failed experiments:** Zero-progress cancellation was not achieved; item removal unrelated to consumption, player nutrition clamping, other foods, debug/admin effects, replication, duplicates beyond these nested cases, and a production-safe observer remain unproven.

**Decisions required:** None; FE-007 still blocks production gameplay effects.

**Next steps:** Test controlled edge cases and nutrition limits; investigate verified access to a Lua evaluator for the independent persistence, transport, capacity and moodle preflights. Later run standalone dedicated MP and repeat without debug/admin powers as appropriate.

## Log privacy cleanup handoff

**Milestone:** Working copies of the four tracked logs filtered to diagnostic lines with usernames redacted; non-diagnostic lines replaced by placeholders to retain line numbers.

**Findings:** Previous commit `c806506` still contains raw logs. The raw local backups in `diagnostic-logs-private/` were copied and hash-checked before filtering and are excluded through `.gitignore`.

**Changed files:** Four tracked `diagnostic-logs/` files, `.gitignore`, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`. Raw private copies were created locally; no history was rewritten.

**Verified functionality:** The private backup paths are ignored, the filtered files have no matches for the configured username, credential-keyword, network address, Steam-ID, or local-user-path patterns, and `git diff --check` passed.

**Unverified assumptions:** Pattern filtering cannot guarantee complete anonymization or identify every sensitive value. The exposure of prior history on any remote has not been determined.

**Decisions required:** Human review of the extracts and of any history-rewriting or remote cleanup plan; neither requires deleting this working repository by default.

**Next steps:** Avoid sharing raw logs or existing history until reviewed; decide whether historical cleanup is required based on remote visibility and exposure.

## Milestone 5: targeted feasibility closure (in progress, 2026-11-26)

**Milestone:** Prepared the isolated capacity and consumption-boundary diagnostics; Java-body inspection is presently blocked by local tooling availability. No production gameplay code was introduced.

**Local-source and tooling findings:** The installed Build 42 Lua reads carrying capacity through `character:getMaxWeight()` in `media/lua/client/Hotbar/ISHotbar.lua:573`, `media/lua/client/ISUI/ISInventoryPage.lua:637`, and `media/lua/server/XpSystem/XpUpdate.lua:33`. These are readers, not writers. A local class-file inventory still confirms `IsoPlayer` declares `getMaxWeight`, `getMaxWeightDelta`, and `setMaxWeightDelta`; it does not prove their bodies, field ownership, recalculation paths, serialization, or synchronization. The game-bundled `jre64\\bin` contains `java.exe` but no `javap.exe`, `jar.exe`, or compiler. No system JDK/decompiler was found. An attempt to retrieve CFR 0.152 for local, tooling-only use failed because `www.benf.org` could not be resolved. Therefore no Java method body, caller, field-ownership, serialization, or network claim is made from metadata alone.

**Diagnostic changes:** `FoodEffectsDiagnosticsConfig.capacityMutation` defaults to `false` and additionally requires `capacity=true`. When both flags are deliberately enabled, `FoodEffectsDiagnostics.probeCapacityMutation(player)` records the baseline delta and effective capacity, calls the source/class-evidenced setter with the separately configured test delta, logs the resulting values, then immediately attempts to restore the baseline and logs the restoration result. It is a disposable-character experiment only; it has no deferred state, automatic persistence test, production ownership claim, or safe-removal guarantee. The capacity preflight remains read-only unless that second flag is enabled. Food instrumentation now writes a `candidate=food-observation-boundary` marker only after a changed `ISEatFoodAction.complete` or `ISEatFoodAction.eat` invocation. It deliberately does not mark the enclosing `serverStop`, avoiding a diagnostic duplicate for its nested `eat` path.

**Moodle, persistence, and transport status:** No local vanilla Lua registration call for `MoodleType` was found by the targeted scan. Native Moodle registration, initialization, rendering, icons, tooltips, and Lua exposure remain unverified; no synthetic moodle is registered. The existing independently guarded SP record and server-originated transport probe remain unchanged and require runtime tests. They continue to reject client-provided nutrition/effect values because the client request has no contribution fields and the server creates the record/count/world-age payload.

**Verified functionality:** Static review of the changed Lua confirms the mutation flag defaults off, the setter is only reached with both capacity flags enabled, and the restoration call uses the captured baseline. The local vanilla scan verifies the cited `getMaxWeight` readers. `git diff --check` is required before handoff; no game runtime, capacity write, moodle registration, persistence, reconnect, dedicated-MP, or Java decompilation test has run in this milestone.

**Unverified assumptions / blockers:** `setMaxWeightDelta` Lua exposure and semantics; its effective-capacity formula; all writers; update/recalculation timing; serialization and MP replication/enforcement; interaction with vanilla/third-party modifiers; restoration after crash/save/reload; nutrition clamping; zero-progress cancellation; third-party foods; and every native moodle lifecycle surface. The diagnostic's immediate restoration is a safety measure for a disposable test, not evidence of production-safe restoration.

**Decisions required:** None yet. Protein-based carrying capacity is not ready to approve as the first production vertical slice because the modifier's implementation and multiplayer lifecycle have not been inspected or runtime-tested. FE-007 remains active.

**Next steps:** Install or make available a local JDK/decompiler and inspect the target bytecode before interpreting the capacity experiment. Then run one consolidated disposable-character procedure: (1) record revision, diagnostic hash, debug/admin settings, and all enabled flags; (2) run capacity inspection followed by one immediate-restore mutation; (3) cause an ordinary vanilla capacity-affecting update and re-inspect; (4) run the existing SP persistence probe, save/load, malformed-record, and removal/reinstall cases; (5) repeat server-owned transport, capacity inspection/mutation, reconnect, restart, and character-separation cases in hosted then standalone dedicated MP; (6) run moodle exposure only, stopping before registration unless Java/lifecycle evidence exists. Keep raw logs private and commit only redacted evidence.

## Java tooling follow-up (2026-11-26)

**Milestone:** Local decompiler available. CFR 0.152 was downloaded to `tools/cfr-0.152.jar` and its version command succeeded using the game's bundled Java. Its SHA-256 is `F686E8F3DED377D7BC87D216A90E9E9512DF4156E75B06C655A16648AE8765B2`. `tools/` is Git-ignored; this tool is not a mod dependency.

**Findings and verified functionality:** The version command ran successfully; no game method bodies have yet been inspected with it. The earlier DNS failure no longer blocks acquiring the tool.

**Changed files:** `.gitignore`, `TODO.md`, `CHANGELOG.md`, and `TECHNICAL.md`; the local untracked tool was downloaded separately.

**Unverified assumptions:** Capacity formula and lifecycle, nutrition clamping, and native moodle lifecycle remain open as listed in the preceding handoff. No runtime experiment was performed.

**Decisions required:** None; FE-007 remains active.

**Next steps:** Inspect capacity method bodies, writers, serialization and network paths first; then consumption/nutrition and moodle lifecycle. Finish diagnostic controls and validation before presenting a consolidated disposable-save test procedure.

## Milestone 5 bytecode inspection handoff (2026-11-26)

**Milestone:** Initial local method-body inspection completed with CFR 0.152 and bundled Java. Source is the installed `projectzomboid.jar`, SHA-256 `3C4A7C5F149D784758C6FB5F8FA85F3A21D572E38BC081400E89035F8120D287`; repository HEAD `f0258205f6f5522dbadc6b1a451ee5a4f2c08133` with existing uncommitted diagnostic changes. Generated inspection output is local and ignored under `tools/decompiled/`.

**Findings:** `zombie/characters/IsoPlayer.class`, field `maxWeightDelta`, starts at 1.0; two constructors assign 1.5, 0.75, 0.9 or 1.25 for STRONG, WEAK, FEEBLE or STOUT respectively. `getMaxWeightDelta` returns the field and `setMaxWeightDelta` directly assigns it. This is a shared trait-related scalar, not a dedicated FoodEffects modifier. `zombie/characters/IsoGameCharacter.class` declares separate integer `maxWeight` and `maxWeightBase` fields initialized to 8; `getMaxWeight` returns the former and `setMaxWeight` assigns it. Thus the delta setter itself does not immediately recalculate `getMaxWeight`. The calculation and other-class writers, save/load, networking and enforcement still require tracing. A setter-based diagnostic that immediately restores the scalar cannot establish its effect after a later recalculation.

`IsoGameCharacter.Eat(InventoryItem,float,boolean)` rejects non-Food items, clamps the requested percentage, adjusts it using base/current hunger where applicable, and can round the remainder to full consumption. It adds live nutrients times the adjusted fraction to player nutrition; burnt food contributes one fifth of those amounts. It invokes the food's `OnEat` callback before full removal or partial `multiplyFoodValues`, so third-party callbacks can complicate snapshots. The server path sends player-stat and food-related packets. This is not proof of complete coverage or synchronization correctness. `zombie/characters/BodyDamage/Nutrition.class` setters clamp calories to [-2200, 3700] and each of carbohydrate, protein and lipid to [-500, 1000]. Player accumulator deltas can therefore understate food contribution at a bound, independent of the burnt-food difference.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`; generated local inspection output only. No gameplay or diagnostic code changed in this pass.

**Verified functionality:** Static decompilation of the named local classes and methods; no runtime experiment. `IsoPlayer` constructor assignments and direct delta accessor bodies were inspected. No assertion is made that the scanned classes contain all writers or network paths.

**Unverified assumptions / blockers:** Effective-capacity recalculation, external writers, serialization and client/server enforcement; mutation probe timing and Lua exposure; full consumption boundary coverage and callback interference; native moodle lifecycle; persistence and transport tests. Existing food observations remain valid for their tested cases but do not establish a universal normalization rule.

**Decisions required:** None. Protein-based carrying capacity remains unapproved and FE-007 remains active.

**Next steps:** Trace cross-class capacity writers and serialization/network paths, inspect moodle lifecycle, and improve diagnostic controls and record validation before requesting the consolidated runtime tests.

## Capacity calculation investigation (2026-11-26)

**Milestone:** Located the vanilla recalculation and one network packet carrying effective capacity. Investigation is incomplete; no runtime test was run.

**Findings:** In installed `projectzomboid.jar`, `zombie.characters.BodyDamage.BodyDamage.UpdateStrength` calculates `maxWeight = max(0, (int)(maxWeightBase * weightMod) - conditionReducers)` and, for an `IsoPlayer`, assigns `(int)(maxWeight * maxWeightDelta)`. Java integer conversion truncates each indicated stage. `IsoGameCharacter.getWeightMod` selects a multiplier from Strength perk level. The reducers depend on hunger, thirst, sickness, bleeding and injury moodle levels. `BodyDamage.Update` calls `UpdateStrength`, but returns early for living players on a multiplayer client and also returns early for god mode. `IsoGameCharacter`'s update calls `BodyDamage.Update` when character stats are enabled. This establishes execution guards, not complete multiplayer authority or timing.

`zombie.inventory.ItemContainer.getMaxWeight` delegates to its character parent's `getMaxWeight`; `getCapacityWeight` has unlimited-carry and debug ghost-mode exceptions. `zombie.network.packets.character.PlayerDamagePacket.write/parse` transmits and assigns the effective integer max weight alongside body damage. Its send frequency, recipients and complete direction/authority have not been established; `PlayerInventoryPacket` separately reports max weight for an administrative inventory inspection, which is not evidence of normal synchronization. No delta field serialization was found in the inspected `IsoPlayer`/`IsoGameCharacter` source, but a complete save/network audit remains open. Other mods can call the public setter or change related fields, so a saved baseline is not exclusive ownership.

**Changed files:** `TECHNICAL.md`, `TODO.md`, `CHANGELOG.md`; generated decompiler output remains Git-ignored. No game or diagnostic code changed.

**Verified functionality:** Static inspection of the named methods in the local installed jar. A broad CFR pass failed with an out-of-memory error after producing partial output, so searches of that output are not exhaustive. No runtime verification.

**Unverified assumptions / blockers:** Complete writers and serialization, packet trigger/direction and enforcement on all sides, third-party interactions, and behavior across reload/removal. The immediate-restore diagnostic does not hold the delta across an update and therefore cannot measure the recalculated capacity. Moodle lifecycle and diagnostic interface remain open.

**Decisions required:** None; FE-007 remains active. The shared scalar and execution-side differences prevent concluding production safety.

**Next steps:** Trace `PlayerDamagePacket` send/receive and character save/load with targeted decompilation; design a disposable, explicitly enabled delayed restoration experiment with conflict detection before runtime tests. Continue moodle and diagnostic usability investigation.

## Capacity packet and save follow-up (2026-11-26)

**Milestone:** Inspected the normal damage-sync caller and the player/character byte-buffer save methods. Static findings only; no experiment was run.

**Findings:** `zombie.network.NetworkPlayerManager.update` checks a 2,000 ms damage timer on the server and calls each player's `NetworkPlayerAI.syncDamage`. That method requires a fully connected, non-delayed-disconnect connection and sends `PlayerDamage` to the player; `PlayerDamagePacket.write/parse` writes and assigns the effective integer max weight. Other damage-triggered sends also exist. This supports periodic server-to-owning-client propagation of the calculated value, subject to runtime confirmation; it does not show scalar synchronization or prove every enforcement path. A living multiplayer client's `BodyDamage.Update` early return makes the server calculation particularly relevant.

The inspected `IsoPlayer.save/load(ByteBuffer,...)` and `IsoGameCharacter.save/load(ByteBuffer,...)` bodies do not directly serialize `maxWeightDelta`, `maxWeight`, or `maxWeightBase`; they delegate to superclass and component save/load methods, which have not been exhaustively audited. The constructors initialize the scalar based on traits available at their execution time. Do not infer exact values after reload until construction/load ordering and a runtime test are established.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`. Existing diagnostic files were not changed in this pass.

**Verified functionality:** Local CFR method-body inspection and `git diff --check`; no SP/MP execution or persistence test. The earlier broad decompilation failed with out-of-memory and its output is incomplete.

**Unverified assumptions / blockers:** Complete superclass/component serialization and character creation/load ordering, packet behavior in a live hosted or dedicated session, other writers, and safe modifier ownership. The current immediate-restore setter experiment remains insufficient to observe an update. Moodle lifecycle and usable diagnostic controls are still pending.

**Decisions required:** None; FE-007 remains active.

**Next steps:** Finish targeted load/creation and enforcement tracing, then prepare a guarded delayed mutation/restoration probe and consolidated tests; investigate moodle lifecycle and validation in parallel only as independent work permits.

## Capacity delayed probe preparation (2026-11-26)

**Milestone:** Prepared an explicitly enabled, disposable-character delayed scalar experiment. It is not yet runtime-tested or ready as a consolidated test handoff.

**Findings:** Local `zombie.savefile.ServerPlayerDB.serverLoadNetworkCharacter` constructs `IsoPlayer(IsoCell)` before invoking `load`; that constructor delegates to the descriptor constructor. The full later trait/load initialization path remains unresolved. `ItemContainer.hasRoomFor`-related paths include `canAccept`/`getAvailableWeightCapacity` checks, and `getAvailableWeightCapacity` subtracts occupied weight from character-derived maximum; complete server transfer enforcement remains unverified.

**Changed files:** `Config.lua` changes the experimental scalar default from 5 to 1.25; `Feasibility.lua` holds the explicitly enabled mutation for 120 `OnTick` callbacks, logs effective capacity, and attempts baseline restoration only if the observed scalar has not changed. Client-side initiation is rejected. `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md` updated.

**Verified functionality:** Static inspection only. The `OnTick` event is used in installed `media/lua/server/Foraging/forageServer.lua:502` and `media/lua/client/Chat/ISChat.lua:943`; event timing and this probe are not runtime-verified. `git diff --check` is pending at this handoff.

**Unverified assumptions / blockers:** 120 ticks do not guarantee a body-damage update; actual client/server execution, setter Lua exposure, signal timing, load behavior and enforcement are untested. Equality-based conflict detection cannot detect another writer that writes the same value. Process exit, Lua errors, or removal before restoration can leave the disposable character altered; restoration of effective capacity requires a subsequent vanilla update. Do not use on valued saves. The probe has no GUI or server command and needs further usability work.

**Decisions required:** None; FE-007 remains active.

**Next steps:** Add a post-restoration observation and a source-verified interface, review error/cleanup behavior, finish persistence and moodle investigation, and only then supply consolidated runtime instructions.

## Diagnostic usability follow-up (2026-11-26)

**Milestone:** Added a post-restoration sample and a minimal world context menu for independently enabled probes. This is an untested diagnostic candidate, not a production interface.

**Findings:** Installed `media/lua/client/DebugUIs/AdminContextMenu.lua:20-40,88` demonstrates `OnFillWorldObjectContextMenu`, `getSpecificPlayer`, `context:addOption`, `ISContextMenu:getNew` and `addSubMenu`. The diagnostic menu exposes enabled local capacity and moodle inspections, SP persistence, client transport request, and SP-only capacity mutation. It does not expose server-side capacity mutation; a secured server control path still needs design and verification.

**Changed files:** `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Feasibility.lua`, `FoodEffectsDiagnostics/42/media/lua/client/FoodEffectsDiagnostics_Client.lua`, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`.

**Verified functionality:** Static source comparison only. The capacity experiment now records effective capacity after a second 120-tick interval following a successful restoration call. Neither tick count guarantees a vanilla recalculation. `git diff --check` will be run at handoff. No in-game menu, mutation, persistence, or multiplayer test has been executed.

**Unverified assumptions / blockers:** Menu load and callback behavior, event scheduling, Lua setter access, same-value concurrent writes, interruption and restoration, server-side mutation controls, schema validation, moodle lifecycle and dedicated MP. A crash or shutdown before restoration may leave the disposable character altered. Do not run on valued saves. Existing notes describing the original immediate-restore probe are historical; this entry and the preceding delayed-probe handoff supersede them.

**Decisions required:** None. FE-007 remains active.

**Next steps:** Review malformed-record validation and server-side diagnostic authorization; investigate moodle registration and rendering before assembling a consolidated human test procedure.

## Moodle and synthetic-record investigation (2026-11-26)

**Milestone:** Inspected native moodle method bodies and tightened synthetic counter validation. No runtime test or native registration was performed.

**Findings:** In the installed jar, `zombie.scripting.objects.MoodleType` is annotated `@UsedFromLua` and its public `register(String)` delegates to the registry with a non-default namespace; the boolean overload and `registerBase` are private, correcting the earlier metadata-only description. `zombie.characters.Moodles.Moodles` snapshots registry values into its per-character map in its constructor; a late-registered type is absent from existing maps, and accessors dereference the map result. `Moodle.Update` starts at level zero, uses explicit native-type branches, and its level setter is private. No general custom-level callback was found in that method. `MoodlesUI` similarly snapshots registry values at construction, renders positive levels, and requests translated display and description strings from `Moodles`; those keys are built from the type translation name and level. Icon resolution and registry freeze/timing still need inspection. Annotation and public Java methods alone do not prove a working Lua registration path or custom display. A viable native custom-level route is not yet established; a minimal client display consuming server-owned state is a possible fallback requiring human approval, not a decision.

The synthetic persistence/transport counter formerly accepted unknown schema versions, fractional values, and the upper-bound value that then incremented beyond its bound. Shared `nextProbeCount` now accepts schema 1 and integer counts from 0 through 999999; absent, malformed, unknown-schema or exhausted records restart at 1 and log their status. This is a disposable diagnostic record, not a production migration policy. The server continues to construct its own response and ignores client payload fields.

**Changed files:** shared `Diagnostics.lua` and `Feasibility.lua`, server `FoodEffectsDiagnostics_Server.lua`, `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`.

**Verified functionality:** Static method-body inspection and validation review only; no Lua runtime, malformed-record, moodle or transport test. `git diff --check` is required at handoff.

**Unverified assumptions / blockers:** Registry initialization and freeze timing, icon lookup, possible source-available extension approaches, dynamic tooltip support, menu and record runtime behavior, secured server capacity controls, and dedicated MP. No custom moodle or fallback UI is implemented.

**Decisions required:** None now. Any fallback presentation requires human approval; FE-007 remains active.

**Next steps:** Inspect moodle texture and registry lifecycle, review the guarded capacity experiment and server-control design, then prepare and verify the consolidated test procedure.

## Moodle texture and probe ownership follow-up (2026-11-26)

**Milestone:** Inspected native icon and registry implementation and strengthened the delayed probe's ownership check. The test suite is not yet ready for human execution.

**Findings:** `zombie.ui.MoodleTextureSet` constructs a private map containing explicit vanilla MoodleType-to-texture mappings; `getTexture` returns its map lookup. `MoodlesUI.render` dereferences the returned texture without a null check. An arbitrary registered type therefore has no evidenced vanilla icon mapping and could fail if rendered. `zombie.scripting.objects.Registry.register` has no freeze check in the inspected body, but inserts before detecting duplicates; `RegistryReset.resetAll` removes non-base entries, and `IngameState` calls it. Exact Lua load and reinitialization timing remains unverified. Together with the private level setter and constructor snapshots, this prevents recommending a standalone native registration experiment on current evidence. A small client display for server-projected state remains a proposal requiring approval.

**Changed files:** `Feasibility.lua` now starts delayed ownership only when the successful setter readback matches the requested target within tolerance; otherwise it logs unconfirmed ownership and does not overwrite an unexpected value. `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md` updated.

**Verified functionality:** Static local bytecode and Lua inspection only. `git diff --check` is required at handoff. No runtime testing was performed.

**Unverified assumptions / blockers:** A failed setter could have partially changed the scalar; process interruption and same-value external writes remain indistinguishable. The delayed probe cannot promise restoration. Server-side mutation control needs a verified admin authorization and disconnect/cleanup design; client-provided values must never be accepted. Moodle registration timing and third-party extension mechanisms remain open. No human test procedure is ready yet.

**Decisions required:** None now; approving any fallback UI remains a human decision, and FE-007 is active.

**Next steps:** Research source-available custom moodle approaches and verified server authorization/cleanup APIs; complete diagnostic safeguards and test instructions before requesting runtime tests.

## Server guard and custom moodle research (2026-11-26)

**Milestone:** Located a vanilla server capability check and reviewed two source-available custom moodle project descriptions. No new server mutation endpoint or presentation was added.

**Findings:** Installed `media/lua/server/ClientCommands.lua:794,1330,1339` checks `player:getRole():hasCapability(Capability.UseDebugContextMenu)` on server command handlers. This is a source-evidenced candidate guard for a diagnostic request, in addition to a server-side configuration switch and server-selected value; it does not by itself address disconnect or cleanup. The inspected `LuaEventManager`/`GameClient` shows `OnDisconnect` triggered on the client; no equivalent server player-disconnect event was established by this targeted search. Absence from a partial search is not proof that no hook exists.

The source-available [Moodles in Lua](https://github.com/molecule31/moodlesinlua) project describes disabling vanilla moodle rendering and drawing a replacement; [Moodle Customization Framework](https://github.com/dreamweavevisuals/MoodleCustomizationFramework) likewise describes custom rendering. Both repositories identify GPL-3.0 licensing. These descriptions support the custom-rendering direction but are not a code-level compatibility audit or proof of compatibility with installed 42.22.2. No code or dependency was copied. A possible minimal alternative is a separate small client indicator and tooltip fed by server-projected effect state, leaving the native moodle HUD intact; its visual design and use remain subject to human approval.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md`; no diagnostic code changed.

**Verified functionality:** Static vanilla source and public repository descriptions only. No server authorization, disconnect, or presentation runtime test was performed. `git diff --check` is required at handoff.

**Unverified assumptions / blockers:** Server disconnect lifecycle, cleanup after process termination, capability behavior in hosted/dedicated MP, and compatibility of third-party renderers. A server mutation control must not accept client-provided values or target another character and needs explicit server enablement. The diagnostic experiment can be run only on disposable characters; this is not a production restoration guarantee.

**Decisions required:** Human approval is required before adopting a fallback presentation. FE-007 remains active.

**Next steps:** Trace server disconnect and player lifetime in Java, implement and statically review an independently guarded server probe if its cleanup behavior can be made explicit, and prepare one consolidated test procedure with exact revision, hashes and configuration.

## Guarded server capacity probe (2026-11-26)

**Milestone:** Added a separately enabled, capability-guarded server diagnostic request for the requesting disposable character. The human indicated dependency mods may be acceptable; no particular dependency or presentation is selected or approved.

**Findings:** Installed `zombie.network.GameServer.disconnect` calls `ServerPlayerDB.serverUpdateNetworkCharacter` before `disconnectPlayer`; `disconnectPlayer` removes the player from server maps and world. A later tick-based restoration is not guaranteed to precede this save/removal. The diagnostic therefore must not be used on valued characters or treated as evidence of a production lifecycle.

**Changed files:** `Config.lua` adds `capacityMutationServer=false`; server handler requires `capacity`, `capacityMutation`, and `capacityMutationServer`, plus the vanilla `Capability.UseDebugContextMenu` check. It takes the player from the server command event, ignores request data, and uses the server's configured scalar. The client menu sends an empty request when its matching switches are enabled. `TECHNICAL.md`, `TODO.md`, and `CHANGELOG.md` updated. No gameplay or dependency mod was added.

**Verified functionality:** Static inspection and `git diff --check` only. No server, client, authorization, disconnect or restoration runtime test. HEAD `f0258205f6f5522dbadc6b1a451ee5a4f2c08133`, with uncommitted diagnostic edits. Diagnostic SHA-256: client `9C7049246A8D5CEAB666FDA9AD56C05DDFF7242493E04A9B53690D9A5811AA0C`; server `B185495F3583938E4CBCF4453B8AA03C18743493E08A9F4AEC823E2C7A89DB15`; Config `B2038A0CFFC2E52859C5B099758A370E09639F21C8CD042012BCB9962978D532`; Consumption `EF556C235DD7FC0E69AB553056142F996D6C25501921FE67FE979BE6B9AC9BF4`; Diagnostics `44C2196F61D234C5B0A1B5C8342FDE5B39AE74A17F2761516AF1207946EC820F`; Feasibility `5C7B79C7386CBA3222472421AABD754159442A7D318C70954D189F0A961E11D9`; both mod.info files `E9976EFFEDF0EA4C9DAFFA687F100FA5A2674E1725209E64F13906E0A074EAB1`.

**Unverified assumptions / blockers:** Server `OnTick` scheduling, role/capability availability, UI callback, setter access, targeted packet timing, interruption, disconnect, restart, and same-value concurrent writes. Server saves can occur during the probe. One global active experiment per Lua process is permitted. This remains diagnostic-only and restoration is not guaranteed.

**Decisions required:** Evaluate prospective moodle dependencies for Build 42.22.2, SP/MP, lifecycle, license and maintenance before selecting one; the user's openness is not a choice of framework. FE-007 remains active.

**Next steps:** Review the entire candidate for fault handling and prepare a consolidated disposable-save procedure including disabled-by-default switches, admin/debug settings, server and client logs, persistence, malformed data, and removal/reinstallation.

## Multi-agent orchestration initialization (2026-11-26)

**Milestone:** Established project-scoped Codex role definitions and independently reviewed the latest research; no gameplay code or diagnostic behavior changed.

**Findings:** Review basis is committed HEAD `0f201a6f0d4463b7b984200b49967ece2fb563be` (`new research of game code done`) with a clean working tree and `git diff --check HEAD` passing. Installed Codex CLI `0.171.0-alpha.13.2` supports project `.codex/config.toml`, standalone role files in `.codex/agents/`, inherited parent permissions, inherited model settings when no override is configured, and `agents.max_concurrent_threads_per_session`. The project configuration enables agents and caps direct concurrent subagents at three. No documented configuration key was found to disable nested delegation, so role instructions prohibit it.

The independent researcher, planner, and reviewer agree that FE-007 remains active. The checked-in SP and hosted-MP logs support only observed partial-food cases; they do not prove a production-safe authoritative consumption hook, zero-progress cancellation behavior, standalone dedicated-server behavior, persistence/transport, or broad food/fluid coverage. Current capacity diagnostics remain disposable-character experiments because restoration cannot be guaranteed across failed mutation, disconnect, save, restart, process termination, or conflicting writers. Native custom moodles remain unfit for adoption on current evidence: registry maps are snapshotted, arbitrary icon mapping is not established, and rendering may dereference a missing texture.

**Changed files:** `.codex/config.toml`; `.codex/agents/researcher.toml`; `.codex/agents/planner.toml`; `.codex/agents/developer.toml`; `.codex/agents/reviewer.toml`; `AGENTS.md`; `TODO.md`; `CHANGELOG.md`; and this record.

**Verified functionality:** Codex configuration structure and role-file schema were checked against the official current Codex manual and local CLI help. The role files use documented required fields only. This milestone did not execute Project Zomboid, alter diagnostic Lua, or validate any game runtime behavior.

**Unverified assumptions / blockers:** Project configuration trust/loading must be confirmed in the developer's normal Codex desktop workflow; custom roles cannot impose a stronger sandbox than the parent session. No role-model override is selected. FE-007 remains blocked by authoritative consumption, reversible effect, persistence/replication, and presentation evidence. The tracked diagnostic captures predate the latest committed diagnostics and do not validate them.

**Decisions required:** Human approval is still required for FE-009 offline-expiry behavior, any fallback presentation or dependency, balance values, and an initial effect target after technical gates close. No new decision is requested to retain the current research-only course.

**Next steps:** Run a reviewed disposable-character diagnostic matrix: read-only capacity and current food observation in SP, then guarded mutation/restoration and transport/persistence checks in hosted MP and standalone dedicated MP; include zero-progress cancellation, evolved meals, legacy bottles, fluids, malformed records, reconnect/restart, and reviewed redacted logs. Reassess FE-007 before proposing a production vertical slice.

## Offline expiry decision and diagnostic readiness

**Milestone:** Human approved expiry against advancing server world time while disconnected, and requested a toggle if feasible (FE-009). The alternative mode's semantics remain to be proposed and approved.

**Findings:** The existing synthetic persistence probe records a counter and world age, but has no effect timer or offline-expiry simulation. It can test its own record's SP save/load behavior, not FE-009. The read-only capacity and synthetic persistence menu candidates exist but remain untested in-game. The delayed mutation probe has unresolved ownership and restoration risks and is not ready for a broad test handoff. A focused SP preflight could exercise the existing read-only and synthetic probes without updating diagnostic Lua, after preparing exact switch settings and confirming the installed mod points to this revision.

**Changed files:** `DECISIONS.md`, `TODO.md`, `CHANGELOG.md`, and `TECHNICAL.md`.

**Verified functionality:** Static review of diagnostic config, menu, persistence counter and capacity probe only. No game test performed.

**Unverified assumptions:** Menu loading, SP record persistence, optional offline-mode feasibility and semantics, MP clocks and reconnection behavior, and capacity restoration remain unverified.

**Decisions required:** Alternative toggle semantics and presentation choice remain subject to human approval. FE-007 remains active.

**Next steps:** Prepare and verify a narrowly scoped SP preflight and installation instructions, then design a dedicated synthetic offline-expiry experiment before requesting an MP expiry test.

## SP preflight and synthetic offline expiry candidate

**Milestone:** Prepared an SP preflight and a separate disabled-by-default server-only synthetic expiry candidate. No gameplay implementation was added.

**Findings:** `%USERPROFILE%\Zomboid\mods\FoodEffectsDiagnostics` is a junction to this repository's diagnostic mod. The expiry probe uses the existing `OnClientCommand` pattern and server world-age clock: start creates a namespaced synthetic record with a one-world-hour deadline; check logs the stored deadline and server-computed remaining time. Client requests carry no deadline, player identity, or duration. Starting again resets the record. This is a diagnostic value, not a balance decision. The server needs to continue running with another player connected or otherwise demonstrably advance world time while the test player is disconnected; a stopped or paused world cannot prove offline expiry.

**SP preflight procedure:** Use a disposable single-player save. Close the game. In `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua`, set only `capacity` and `persistenceTransport` to `true`; leave `consumption`, `capacityMutation`, `capacityMutationServer`, `moodle`, and `offlineExpiry` false. Start the game with FoodEffectsDiagnostics enabled, load the disposable character, right-click the world, and select `FoodEffects diagnostics > Inspect local capacity (log)` and `Probe SP persistence record` once each. Save and quit normally; preserve `%USERPROFILE%\Zomboid\console.txt` privately before reopening the game. Reload the same character and select `Probe SP persistence record` once more. Quit normally and preserve the new console log separately. Report if the menu is absent or an error appears. Restore both switches to false and restart before other play. The two persistence log records should show consecutive counts; this is evidence only for this character and save path. The capacity inspection does not invoke the mutation setter.

**Changed files:** Diagnostic `Config.lua`, `FoodEffectsDiagnostics_Client.lua`, `FoodEffectsDiagnostics_Server.lua`, `TODO.md`, `CHANGELOG.md`, and `TECHNICAL.md`.

**Verified functionality:** Static inspection against existing diagnostic command and context-menu patterns; junction target verified; `git diff --check` passed. No Lua interpreter or game runtime test was performed. Config/client/server SHA-256 at preparation: `3E75756D32AE3BE9243C239D37277952058E26D1D8454726049B5661BD51BF8B`, `00CB2C98189A1EE627FB97AA9F5B596304F886528EF368320B46C59CA9825E03`, `C89561C977973E8FC83926F2F5FFE10C710717AEBA5DA4DF442244FA713FB61E` respectively, with all switches defaulting to false.

**Unverified assumptions / blockers:** Menu callback/loading, client/server request delivery, synthetic record persistence, world-clock behavior, and Lua execution remain unverified. A check without a valid record logs failure; it does not create one. The candidate does not test optional paused-offline semantics, production timers, or safe capacity mutation.

**Decisions required:** None for this preflight. Optional offline-mode semantics and eventual presentation remain human decisions; FE-007 remains active.

**Next steps:** Human runs the SP preflight and preserves the private log; inspect the results before preparing the hosted/dedicated offline-expiry procedure and evaluating the mutation probe.

## SP preflight observation

**Milestone:** Human ran the read-only capacity and synthetic persistence preflight, returning to the main menu and reloading the same character without closing the game process.

**Findings:** The first provided console capture records capacity `maxWeight=12`, `maxWeightDelta=1` and a missing synthetic record becoming count 1. The second capture includes those lines and a later reload with the same capacity values and `recordStatus=valid previousCount=1 count=2`. The captures show mod/Lua loading on both world loads and `mutation=false`. This supports record survival across a world unload/reload in the same process; it does not establish survival across process termination, multiplayer, or restart. Both captures contain a vanilla mannequin-zone Lua error, without evidence linking it to this mod. The source logs contain player identity and remain outside the repository.

**Changed files:** Reset `Config.lua` capacity and persistence switches to false; updated `TODO.md`, `CHANGELOG.md`, and this handoff. All switches are now false on disk; the running game retains its loaded settings until restarted.

**Verified functionality:** Human-run SP context-menu callbacks, read-only capacity values, and synthetic counter across main-menu reload for one character. `git diff --check` to be run at handoff.

**Unverified assumptions:** Full process restart persistence, dedicated/hosted behavior, transport, offline expiry, mutation/restoration, and production safety remain unverified.

**Decisions required:** None for this observation; FE-007 remains active.

**Next steps:** Test persistence across a complete game restart, then prepare a separate server-world-time experiment with a demonstrably advancing world during disconnect.

## SP process restart persistence observation

**Milestone:** Human restarted the game completely and repeated the synthetic persistence probe with the same disposable character.

**Findings:** `%USERPROFILE%\Zomboid\console.txt:827` reports `recordStatus=valid previousCount=2 count=3`, supporting survival of this diagnostic character record across a full game-process restart. The log also contains the previously observed vanilla mannequin-zone error; no causal connection to the diagnostic mod is established. The raw log contains player identity and remains outside the repository.

**Changed files:** Reset `persistenceTransport` to false in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** Human-run SP synthetic counter persisted across a full process restart for one character/save. No gameplay effect, MP persistence, synchronization, or removal behavior was tested.

**Unverified assumptions:** Hosted/dedicated transport and persistence, expiry while disconnected, malformed data, other save paths, and production safety remain unverified.

**Decisions required:** None; FE-007 remains active.

**Next steps:** Prepare a hosted or dedicated server experiment in which another connected player or equivalent verified mechanism keeps world time advancing while the test character disconnects.

## Dedicated-server synthetic offline expiry observation

**Milestone:** Human ran the synthetic deadline probe on a standalone non-Steam dedicated server with `PauseEmpty=false`, disconnecting and reconnecting the same test player.

**Findings:** Server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_12-54_DebugLog-server.txt:1949` records start at world age 8.655592 with expiry 9.655592. The pre-disconnect check at line 1950 reports 8.686070 and remaining 0.969522. The connection log records disconnect at 13:01:06 and reconnect at 13:06:06; the post-reconnect check at server line 1952 reports world age 10.232069, the original deadline, and remaining 0. This supports both world advancement during the interval and survival of this synthetic record across this disconnect/reconnect. It does not isolate exactly how much advancement occurred between disconnect and reconnect or establish production effect behavior. Raw logs include identifying/network data and remain outside Git.

**Changed files:** `Config.lua` resets `offlineExpiry=false`; `TODO.md`, `CHANGELOG.md`, and this handoff updated.

**Verified functionality:** One human-run dedicated-server synthetic start/check/reconnect case and client-to-server diagnostic command handling. No server restart, second character, production state, or client display synchronization test.

**Unverified assumptions:** Broader persistence, server restart, malformed records, multiplayer authority of food consumption, configurable paused-offline semantics, and production expiry lifecycle remain open.

**Decisions required:** None for this observation. FE-007 remains active; the optional alternative expiry mode still requires feasibility and human approval.

**Next steps:** Review the consumption authority and reversible-effect blockers, and design the smallest next diagnostic to reduce one of them before proposing a production vertical slice.

## Dedicated transport and moodle preflight preparation

**Milestone:** Prepared the next Milestone 4 runtime checks: synthetic server transport/persistence and read-only moodle member exposure on the standalone dedicated server.

**Findings:** `Config.lua` enables `persistenceTransport` and `moodle` only. The client menu requests a server-owned counter, and the server responds with its own count and world age; the client payload does not determine the count. Moodle inspection only logs whether a member is visible and does not register a type. An accessible member will not establish that registration or rendering is safe.

**Changed files:** `Config.lua` and this handoff. This is a temporary test configuration, to be reset after the test.

**Verified functionality:** Static review of the existing diagnostic code; the prior synthetic expiry test established the context-menu and client-command route for that separate probe, not this transport handler. No new runtime test was performed.

**Unverified assumptions:** Server response, record persistence through server restart, moodle Lua exposure, and exact server/client clock relationships. No production-state or presentation behavior is established.

**Decisions required:** None. FE-007 remains active.

**Next steps:** Run one transport request and moodle inspection, stop the server normally, restart it, reconnect as the same disposable character, and request transport again. Compare server and client logs; reset both switches after inspection.

## Dedicated transport and moodle preflight observation

**Milestone:** Human ran synthetic transport before and after a dedicated-server restart and inspected moodle exposure on the client.

**Findings:** The first server log `%USERPROFILE%\Zomboid\Logs\logs_2026-11-26_14-03\2026-11-26_14-01_DebugLog-server.txt:1932` records a missing record becoming count 1; the subsequent server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_14-04_DebugLog-server.txt:1932` reports valid previous count 1 and count 2. Client `console.txt:770,1394` reports the matching respective counts and server world ages. The client inspection at `console.txt:771` reports `registerAccessible=true valueType=function`. This is visibility of a member, not evidence that it can be invoked safely or that custom levels, icons or rendering work. Raw logs contain identifying information and remain outside Git.

**Changed files:** Reset `persistenceTransport` and `moodle` to false in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** One dedicated-server player's synthetic counter survived server restart and matching responses were received by the client; a moodle registration member was visible as a Lua function in this client session. No registration was attempted.

**Unverified assumptions:** Multiple players, malformed records, production data, clock synchronization guarantees, actual moodle registration and lifecycle, and display behavior remain untested. FE-007 remains active.

**Decisions required:** No new decision; presentation choice remains subject to human approval.

**Next steps:** Investigate the production consumption authority and reversible modifier blockers; continue testing synthetic persistence across additional cases when useful.

## Consumption authority independent review

**Milestone:** Researcher and reviewer independently traced food action and network evidence; no implementation or runtime test was performed.

**Findings:** The current diagnostic marker is not evidence that food changed: `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Consumption.lua:72` assigns `changed=true` to every non-fluid invocation, so `candidate=food-observation-boundary` can appear even without consumption. This corrects the historical assertion in the Milestone 5 entry that the marker is emitted only for changed calls. The installed `media/lua/shared/TimedActions/ISEatFoodAction.lua:141-151,193-199` nests `eat` under `serverStop` and scales the requested amount by progress. Local decompiled `zombie.core.NetTimedAction` reconstructs an action using serialized constructor arguments; `NetTimedActionPacket.processServer` checks consistency and player/action identity, but the inspected path does not establish independent validation of the item and portion. Server-side execution is therefore not yet proof of trustworthy nutrition. `IsoGameCharacter.Eat` adjusts portions, applies burnt-food scaling, and invokes `OnEat` before food reduction; player nutrition clamping and removed-item NaNs further limit delta inference. The observed ordinary `Eat` path sends `EatFoodPacket` server-to-client, but the packet also declares server handling; neither establishes an authoritative post-consumption hook. See the later nutrition provenance review for this correction.

**Changed files:** `TODO.md` and `TECHNICAL.md`; no diagnostic or gameplay code changed.

**Verified functionality:** Static inspection of installed vanilla Lua, local decompiled Java and existing logs by independent agents. Existing interrupted-action evidence shows nonzero consumption and does not verify true zero-progress cancellation. No runtime test performed.

**Unverified assumptions:** Complete network validation and all possible engine consumption paths remain untraced; food and nutrition snapshots can be ambiguous. The marker must not be interpreted as a transaction or contribution.

**Decisions required:** None for further diagnostic research. FE-007 remains active.

**Next steps:** Correct the diagnostic marker to distinguish finite observed change, no observed change, and unknown; independently review it, then compare immediate cancellation and ordinary partial consumption on a disposable dedicated-server character. A cancellation request alone does not prove zero consumption.

## Food observation classification candidate

**Milestone:** Developer replaced the misleading food marker and an independent reviewer assessed the change. Prepared consumption-only configuration for a disposable dedicated-server test.

**Findings:** `Consumption.lua` compares six finite item fields and four finite player nutrition fields on the same item/player, requiring inventory membership on both sides. It emits `observed_change`, `observed_unchanged`, or `unknown`; missing, non-finite or removed data produces unknown. `serverStop` remains unclassified while nested `eat` retains parent/depth metadata. The reviewer found no blocking defect in the classification; observed change can have other causes and unchanged applies only to sampled fields. The wrapper's existing transparency and error behavior are not newly established.

**Changed files:** Diagnostic `Consumption.lua`, temporarily enabled `consumption` in `Config.lua`, `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** Static developer and independent reviewer inspection; `git diff --check` to be run. No Lua runtime or game test was run. No gameplay effects changed.

**Unverified assumptions:** Runtime getter availability, exact-zero cancellation, full removal, callbacks, nesting, authoritative inputs, and all other food/fluid paths remain open. No classification proves a consumed amount or secure authority.

**Decisions required:** None for diagnostics. FE-007 remains active.

**Next steps:** Human compares ordinary partial eating, immediate interruption and full removal on disposable dedicated-server character; capture both logs and exact actions. Restore configuration after examination.

## Dedicated food observation and test-item helper

**Milestone:** Human ran the three food cases on a dedicated server; developer prepared and reviewer independently inspected a configurable diagnostic item helper.

**Findings:** Server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_14-19_DebugLog-server.txt:1940-1950` records beef jerky quarter completion with calories 410 to 307.5 and classification `observed_change`. The human interrupted the second action by shoving (Ctrl+Space): `serverStop` encloses `eat`, progress approximately 0.06681 with requested portion 0.5, and item calories 410 to approximately 396.30; it is not a zero-consumption observation. Full consumption removed the item, producing non-finite post-item fields and `unknown` as intended. These are observations for this run, not proof of trusted authority. Raw logs remain private.

The disabled-by-default `giveTestItems` menu is multiplayer-only. The server selects `testItemType` and `testItemCount` (default `Base.BeefJerky`, 3), ignores client arguments and targets the requesting player; it validates registered type and integer count 1–10. While enabled, any connected player may repeatedly request the configured item, including a non-food item. The reviewer found the server item-add and synchronization pattern in installed `media/lua/server/ClientCommands.lua:230`; runtime operation and delivery are not established. A failed send may leave a partially added server inventory.

**Changed files:** Diagnostic `Config.lua`, client and server Lua; `TODO.md`, `CHANGELOG.md`, and this handoff. Consumption is reset to false, and the item helper defaults false.

**Verified functionality:** Human-run classification for these three dedicated-server food cases; static independent review of the item helper. No runtime test of the helper.

**Unverified assumptions:** Zero-progress cancellation, client receipt and reconnect persistence for helper items, invalid configurations and packet failures, server input trust, and production safety remain open.

**Decisions required:** None; FE-007 remains active.

**Next steps:** For a future disposable-server test, configure item type/count and enable `giveTestItems` on both sides before restart; verify receipt and reconnect, then disable it. Continue research into authoritative consumption and a reversible effect surface.

## Food action trust and modifier research

**Milestone:** Parallel researchers traced timed-action reconstruction and candidate modifier ownership; an independent reviewer checked the packet conclusions. No diagnostic or gameplay implementation changed.

**Findings:** `PZNetKahluaTableImpl.saveInventoryItem/loadInventoryItem` in local `tools/decompiled-all/zombie/network/PZNetKahluaTableImpl.java:291,560` transmits container and item references and resolves an item on the server. `ContainerID.java:238,343` resolves player inventories through the incoming connection, but also handles world/object/vehicle containers. `NetTimedAction.java:145` reconstructs the Lua action from serialized arguments; `NetTimedActionPacket.java:63` checks consistency and player identity. The inspected path does not establish independent validation of every food item/portion.

Resolving a server item does not alone establish server-originated nutrition: `ItemStatsPacket.java:359,470,515` parses food nutrient fields and applies them to a resolved item on the server. `PacketTypes.java:685-713` runs authorization, consistency and configured anti-cheat checks; the reviewed packet has no explicit anti-cheat list or consistency override, with the inherited default returning true. This is a static trust concern, not a demonstrated exploit: complete packet paths, effective policy, timing, and exploitability remain unverified. Vanilla `media/lua/shared/TimedActions/ISAddItemInRecipe.lua:68-85` is a candidate for studying legitimate meal changes and synchronization.

For reversible targets, direct `XP.addXpMultiplier` in `tools/decompiled/zombie/characters/IsoGameCharacter.java:15801,16117` uses a saved per-perk entry also used by vanilla `media/lua/shared/TimedActions/ISReadABook.lua:103-116`; overwriting/restoring it could conflict with book bonuses. This rules out treating that direct API as an independently owned modifier, not every possible XP design. No safe source-owned modifier was established.

**Changed files:** `TODO.md` and this handoff. No source code changed.

**Verified functionality:** Static local Lua/decompiled Java inspection, with independent review of packet claims; no game or network test performed.

**Unverified assumptions:** Item-state origin and validation across all paths, legitimate recipe sync timing, portion trust, all candidate modifier facilities, and runtime behavior. Existing game tests do not establish security or production safety.

**Decisions required:** None for further diagnostic research; FE-007 remains active. No gameplay target selected.

**Next steps:** Design a narrow evolved-meal diagnostic capturing server-side item identity and nutrition around ingredient addition and eating; include the configurable item helper in that future game test. In parallel, search for a truly source-owned reversible modifier facility.

## Evolved-meal diagnostic preparation

**Milestone:** Prepared a disposable-server salad experiment and configurable multi-item diagnostic kit. Independent reviewers examined both changes.

**Findings:** Installed `media/scripts/generated/evolvedrecipes.txt:220` defines a bowl-to-salad recipe; `media/scripts/generated/items/food.txt:91,14467` identifies tomato and lettuce as eligible. `ISAddItemInRecipe.lua:68-85` replaces the base with `recipe:addItem`'s result and sends item stats on the server. The diagnostic wraps `complete` once, logging before/after base and ingredient identity, nutrition, inventory status, and extra/spice counts. First addition may replace the bowl. It does not observe packet receipt or establish provenance, constituent lists, or authority.

The helper now supports an optional server-configured contiguous kit, validated completely before adding items and bounded to 20 total; the previous single-item configuration remains the fallback. Any connected player can repeatedly request the configured kit while enabled. A send failure can leave partial server-side additions. The current temporary test configuration enables `consumption`, `evolvedRecipe`, and `giveTestItems` with one bowl, tomato, and lettuce; all other switches are false.

**Changed files:** New shared `EvolvedRecipe.lua`, diagnostic `Config.lua` and server Lua, `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** Static local source and independent code reviews; `git diff --check` required at handoff. No Lua runtime or in-game test. Menu availability and recipe eligibility are source-supported, not runtime-confirmed.

**Unverified assumptions:** Module auto-load, non-food bowl snapshots, kit delivery, item identity and nutrition across addition and partial eating, packet synchronization and trustworthy provenance. The observation wrapper does not change gameplay decisions or prove production safety.

**Decisions required:** None for this diagnostic; FE-007 remains active.

**Next steps:** Restart server and client, request kit, make salad with tomato and lettuce, eat a quarter, preserve logs and inspect; reset switches after test.

## Future cook satisfaction proposal

**Milestone:** Recorded the human's proposed reward for the cook when an elaborate meal is completed.

**Findings:** Multiple meaningful ingredients and spices are candidate signals; ingredient provenance and a server-authoritative completion path are not yet verified. The cook, not necessarily the eater, is the proposed recipient. No implementation or balance was approved.

**Changed files:** `DESIGN.md`, `TODO.md`, and `TECHNICAL.md`.

**Verified functionality:** Documentation only; no game or code test.

**Unverified assumptions:** Completion hooks, ingredient provenance, happiness surface, duplicate prevention, and multiplayer/save behavior.

**Decisions required:** Qualification criteria, effect details, and implementation require human approval after feasibility research.

**Next steps:** Continue the current diagnostic milestone; research this future proposal when prioritized.

## Dedicated-server salad observation

**Milestone:** Human requested the configured diagnostic kit, added tomato and lettuce to a bowl, and ate one quarter of the resulting salad on a dedicated server.

**Findings:** `%USERPROFILE%\Zomboid\Logs\2026-11-26_14-36_DebugLog-server.txt:1939-1942` records server addition and send calls for one bowl, tomato and lettuce; subsequent actions support receipt in this case, not general packet reliability. At lines 1943-1944 the bowl is replaced by a different-ID salad: half the tomato's 14 calories moves to a 7-calorie salad, and the tomato retains 7. Lines 1945-1946 show lettuce falling from 54 to 36 calories while the same salad rises from 7 to approximately 25; extra-item count goes from 1 to 2. Lines 1947-1949 show a quarter salad action: salad calories approximately 25 to 18.75 and player calories rise by 6.25, with `observed_change`. These are immediate observations in one session, not evidence of complete ingredient provenance, all recipe behavior, packet origin, or trusted authority. Raw logs remain private.

**Changed files:** Reset `consumption`, `evolvedRecipe`, and `giveTestItems` to false in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** One kit request, two evolved-recipe observations including bowl replacement, and one partial eating action on a dedicated server. No server restart or helper failure test.

**Unverified assumptions:** Item-stat packet ordering/origin, malicious inputs, third-party recipes/foods, ingredient identities beyond counts, recipe cancellation, and broader compatibility. FE-007 remains active.

**Decisions required:** None for this observation.

**Next steps:** Trace legitimate item-stat synchronization and ownership validation further, and continue seeking a source-owned reversible effect surface before selecting a production vertical slice.

## Recipe synchronization and timed-action candidate research

**Milestone:** Independently researched legitimate evolved-recipe synchronization and candidate temporary-effect surfaces; reviewer checked the packet trust conclusions. No diagnostic or production code changed.

**Findings:** Installed `media/lua/shared/TimedActions/ISAddItemInRecipe.lua:68-85` executes `recipe:addItem` and calls `sendItemStats` under `isServer()`. Local `tools/decompiled-all/zombie/Lua/LuaManager.java:3779` delegates that Lua function to the server; `zombie/network/GameServer.java:2948` sends item stats to the owning player or relevant clients. `zombie/scripting/objects/EvolvedRecipe.java:265` also sends replacement and item-stat updates in certain server-side branches. The salad diagnostic captures server action snapshots, not client receipt or packet ordering. Separately, the client send and server apply paths in `GameClient.java:1999` and `ItemStatsPacket.java:470,515` remain a trust boundary, not a demonstrated exploit. `ISAddItemInRecipe:isValidStart` returns true on server and has client-side eligibility checks; that observation alone does not establish all validation.

No source-owned reversible modifier was found in the bounded search. A distinct exploratory candidate is per-action duration interposition: installed `media/lua/shared/TimedActions/ISBaseTimedAction.lua:78-80,99-124` adjusts duration during action creation, and `tools/decompiled-all/zombie/core/NetTimedAction.java:74-96` invokes adjustment on the server. This is shared-code interposition, not an established independent modifier API; composition with other mods, action coverage, duplicate adjustment, authority, interruption and runtime behavior remain unverified. Faster actions are not an approved FoodEffects benefit.

**Changed files:** `TODO.md` and this handoff; no diagnostic or gameplay code changed.

**Verified functionality:** Static local vanilla Lua and decompiled Java inspection, with independent review; no new game test.

**Unverified assumptions:** Client receipt/convergence and reconnect behavior for meals, packet ordering and complete validation, adversarial integrity, and availability of any independently owned modifier. Bounded search is not proof that none exists.

**Decisions required:** None for research. Any choice of a timed-action gameplay benefit and presentation route needs human approval; FE-007 remains active.

**Next steps:** Design a read-only paired server/client snapshot for the same server-selected meal after additions and reconnect, without trusting client-reported values; investigate duration interposition as a technical candidate only. The former tests observed convergence, not security.

## Validation and temporary-effect constraints

**Milestone:** Parallel source research assessed nutrition-validation strategies and timed-action duration; an independent reviewer checked the first-slice gate. No implementation or runtime test performed.

**Findings:** A server snapshot at eating time cannot alone establish nutrition origin because inspected `tools/decompiled-all/zombie/network/packets/ItemStatsPacket.java:470-488,515-539` can apply received fields. Finite/range validation and bounded contributions can limit extreme input but do not prove authenticity; fixed bounds may exclude legitimate third-party foods. Comparing against script defaults is insufficient: vanilla `media/lua/server/Fishing/BuildingObjects/FishingNet.lua:127-130`, `media/lua/shared/Definitions/animal/ButcheringUtil.lua:440-443`, and decompiled `zombie/scripting/objects/EvolvedRecipe.java:265,390-418` demonstrate dynamic values or cooking-level adjustments. A complete provenance ledger is not established. Fail-closed behavior, fixed caps or exclusions may change compatibility or gameplay and require a concrete proposal and human approval.

The timed-action duration candidate has a specific repeat-application risk: installed `media/lua/shared/TimedActions/ISWashClothing.lua:193-215,230` calls `adjustMaxTime` inside `getDuration`, while `ISBaseTimedAction.lua:78-80` and decompiled `zombie/core/NetTimedAction.java:74-96` also invoke adjustment on respective paths. `ISAttachItemHotbar.lua:127` and `ISEquipWeaponAction.lua:292` use it for animation calculations. Exact runtime call counts remain unverified. This is not a source-owned modifier and is not an approved gameplay benefit.

**Changed files:** `TODO.md` and this handoff; no diagnostic or gameplay code changed.

**Verified functionality:** Static inspection of local vanilla Lua and decompiled Java, with independent scope review. No new in-game test.

**Unverified assumptions:** Complete packet validation, nutrition provenance, runtime duration calls, all effect surfaces, and the impact of proposed bounds. FE-007 remains active. One universal hook is not required; any excluded path or compatibility trade-off must be presented for human approval.

**Decisions required:** No new decision at this research stage; first effect, balance, presentation, and any scope reduction require human approval after concrete evidence.

**Next steps:** Design and independently review a non-mutating duration-call observation for selected actions, and formulate concrete nutrition-validation options with their compatibility implications before proposing a vertical slice.

## Duration observation preparation and validation options

**Milestone:** Prepared and independently reviewed a diagnostic observer for `ISAddItemInRecipe` and `ISWashClothing` duration adjustment. Prepared the existing salad kit for a disposable dedicated-server test; no effect multiplier is applied.

**Findings:** `Duration.lua` wraps the selected classes' inherited `adjustMaxTime`, records process-local instance/invocation IDs and input/output, and calls the original once with returned values forwarded. It captures the inherited method at installation and assigns class-local wrappers, so later mods replacing the base method may be bypassed while enabled; run an isolated test. It does not capture call purpose, elapsed time, player identity, or cross-side action identity. Server lookup and module loading remain runtime-unverified. Washing is optional: local `ISWorldObjectContextMenu.lua:1772-1810` defines a callback, but the inspected Lua search did not establish a reachable UI call site.

Nutrition-validation options remain proposals: (1) finite/nonnegative checks, verified server-observed consumption and existing per-effect duration cap preserve broad compatibility but do not authenticate nutrition or independently satisfy FE-007; (2) additional item/rate caps limit extremes but can penalize legitimate dynamic or modded foods and require human balance/compatibility approval; (3) fail closed without verified provenance needs a ledger covering creation, transfers, crafting and synchronization, which has not been established and could exclude existing saves or foods; (4) audit-only shadow observation supports research without granting gameplay effects. Script-default equality or strict conservation is incompatible with observed dynamic vanilla foods and Cooking adjustments.

**Changed files:** New diagnostic `Duration.lua`, temporary `durationObservation` and `giveTestItems` configuration, `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** Static local source inspection and independent reviewer assessment; `git diff --check` required. No Lua runtime or game test, and no gameplay decision.

**Unverified assumptions:** Probe auto-load, actual server/client adjustment calls, wrapper composition, exact duration behavior, and all nutrition authenticity options. Logging calls does not prove a safe modifier or time effect. FE-007 remains active.

**Decisions required:** Any cap, exclusion, reduced scope, or timed-action benefit needs a concrete proposal and human approval.

**Next steps:** Run the isolated salad action with instant actions off; optionally wash a dirty garment only if the normal game UI permits it. Compare logs by side without assuming process-local IDs match; reset switches after inspection.

## Duration observation result and scope

**Milestone:** Human ran recipe and washing actions on a dedicated server. The duration mechanism was investigated as an exploratory possible reversible benefit, not as an approved FoodEffects mechanic.

**Findings:** Client `%USERPROFILE%\Zomboid\console.txt:774-785` and server `%USERPROFILE%\Zomboid\Logs\2026-11-26_14-59_DebugLog-server.txt:1938-1952` show recipe adjustment calls and three calls for the same locally tracked washing instance on each side. All washing inputs and outputs were 100 in this case. Instance numbers are process-local and do not prove cross-side action identity. The probe does not identify call purpose or actual elapsed duration, and equal output cannot establish what a hypothetical multiplier would do. Raw logs stay private.

**Changed files:** Reset `durationObservation` and `giveTestItems` to false; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** The diagnostic wrapper loaded and logged the observed selected action calls on client and server in one dedicated session. It did not apply a speed effect.

**Unverified assumptions:** Mod composition, exact call purpose, actual action duration, SP/hosted behavior, and production-safe interposition remain unverified. These observations do not establish a reversible gameplay surface.

**Decisions required:** Timed-action acceleration is not approved or necessary to the existing food-effect direction. Continue such research only if the human sees it as useful; FE-007 remains active.

**Next steps:** Focus on feasibility of the existing nutrition/cooking effect goals, their server authority, and safe reversible surfaces; do not assume timed-action acceleration is in scope.

## Carrying capacity and endurance alternatives

**Milestone:** Researchers independently inspected the previously discussed capacity and endurance targets; a reviewer checked the conclusions. No gameplay or diagnostic code changed.

**Findings:** Local decompiled `zombie/characters/BodyDamage/BodyDamage.java:1779-1785` recalculates the shared effective carrying capacity, which `zombie/inventory/ItemContainer.java:2155` reads. The direct effective/base capacity setters in `IsoGameCharacter.java:3625` are not source-owned; repeated writes or baseline restoration can conflict with recalculation or other writers. `PlayerDamagePacket.java:32` carries effective capacity to clients. Altering item weight would introduce item persistence/transfer risks (`InventoryItem.java:1585`). No independent capacity modifier was found in this bounded search.

`IsoPlayer.java:2983-3005,3074-3093` calculates endurance recovery directly into current endurance; `IsoGameCharacter.java:4345` computes recovery from game state rather than an identified source-owned mod multiplier. `Stats.java:35-57` saves/loads ordered stats, so direct top-ups alter a shared current value that can be saved; they do not demonstrate a reversible recovery-rate modifier. On the inspected multiplayer server path, `GameServer.java:2658` marks network players remote and `IsoPlayer.java:2163-2186` returns from the remote update branch before `OnPlayerUpdate` at line 2206, although it calls the endurance update there. This is static path evidence, not runtime proof or proof that no other event exists.

**Changed files:** `TODO.md` and this handoff.

**Verified functionality:** Static local Java/Lua inspection and independent review only; no runtime or Lua accessibility test.

**Unverified assumptions:** Other possible APIs/hooks, complete serialization and packet lifecycles, runtime event scheduling and mod interactions. Neither target currently satisfies FE-007's reversible-surface gate.

**Decisions required:** None for further research; selecting an effect or accepting compatibility/lifecycle trade-offs requires human approval.

**Next steps:** Search targeted character-effect and calculation APIs for an independently owned mechanism; do not claim that sampling or a disposable setter test proves safe removal. Continue consumption-authority investigation in parallel when useful.

## Capacity interoperability scope clarification

**Milestone:** Human clarified that interoperability with other mods changing carrying capacity is not required, and that a disclaimer is acceptable. Food-mod compatibility remains important; Vanilla Foods Expanded was given as an example, not a verified dependency or tested target.

**Findings:** FE-010 narrows the earlier research expectation of compatibility with competing capacity modifiers. It does not approve a specific carrying-capacity implementation or waive compatibility with vanilla recalculation, multiplayer authority, existing saves, reversible behavior, or safe removal. Therefore shared-scalar cleanup and disconnect/save risks remain relevant even with no other mods installed. FE-007 remains active.

**Changed files:** `DECISIONS.md`, `DESIGN.md`, `TODO.md`, and this handoff.

**Verified functionality:** Human decision documented; no code or runtime test.

**Unverified assumptions:** Availability and behavior of the named food mod, carrying-capacity cleanup, and multiplayer synchronization remain unverified.

**Decisions required:** A specific capacity implementation, balance, and presentation remain subject to human approval after feasibility review.

**Next steps:** Reassess the guarded capacity probe and lifecycle against the narrowed interoperability requirement, and plan a representative food-mod test if the mod is available.

## Paired salad snapshot test preparation

**Milestone:** Prepared independently reviewed diagnostic snapshots for server/client comparison across ingredient additions and reconnect.

**Findings:** When requested, server scans the requesting player's top-level inventory for one configured type, logs identity/nutrition, and sends a process-local sequence and player online ID only. Client scans its own top-level inventory after receiving the response and logs its own reading. Neither item identity nor nutrient values are sent from client to server. Missing, ambiguous or unavailable matches are reported instead of choosing one. The samples are not simultaneous; sequence resets on server restart, and unique type match does not imply all values are finite. Keep exactly one `Base.Salad` in main inventory and compare actual IDs and fields.

**Changed files:** Diagnostic client/server Lua and `Config.lua`, `TODO.md`, `CHANGELOG.md`, and this handoff. Temporarily enabled `pairedMealSnapshot`, `evolvedRecipe`, and `giveTestItems` with the salad kit; other probes remain false.

**Verified functionality:** Static inspection and independent review against installed vanilla inventory iteration and command APIs; no new runtime test. `git diff --check` required at handoff.

**Unverified assumptions:** Response handling, exact item IDs across reconnect, client/server convergence, nil or nonfinite fields, and packet timing. This cannot establish packet origin, trust or ordering.

**Decisions required:** None for diagnostic; FE-007 remains active.

**Next steps:** Restart server/client, request kit, create salad, take one comparison after each ingredient and another after reconnect; examine logs and reset test switches.

## Paired salad snapshot observation

**Milestone:** Human ran paired snapshots after each salad ingredient and after reconnect on the dedicated server.

**Findings:** Server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_14-48_DebugLog-server.txt:1938,1941,1943` and client `%USERPROFILE%\Zomboid\console.txt:771,773,1395` show unique matches for the same salad ID in all three pairs. After tomato both report 7 calories, 1.75 carbohydrates, 0.1 lipids and approximately 0.65 proteins; after lettuce and after reconnect both report approximately 25 calories, 5.193333 carbohydrates, 0.28 lipids and 2.283333 proteins. Sampled hunger and uses also match in each pair. The snapshots are sequential, not simultaneous; this supports convergence for the observed case, not packet order, data provenance, security, or general replication. Raw logs remain outside Git.

**Changed files:** Reset `evolvedRecipe`, `pairedMealSnapshot`, and `giveTestItems` to false in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** One dedicated-server/client salad, two ingredient additions and one reconnect with matching sampled item identity and values. No server restart, multiple players, malformed data, or adversarial case tested.

**Unverified assumptions:** Broader food and recipe synchronization, packet authorship/ordering, client input validation, and production authority remain open. FE-007 remains active.

**Decisions required:** None.

**Next steps:** Continue trust-boundary research and assess reversible effect surfaces; use the paired diagnostic for additional cases only if they answer a specific remaining question.

## Capacity probe reassessment under FE-010

**Milestone:** Reassessed the existing diagnostic against the narrowed capacity-mod compatibility requirement. No gameplay or diagnostic code changed.

**Findings:** Local decompiled `tools/decompiled-all/zombie/characters/BodyDamage/BodyDamage.java:1779-1785` rebuilds effective capacity from base weight, weight modifier and vanilla moodle reductions, then multiplies by `IsoPlayer.getMaxWeightDelta()` and truncates to an integer. The scalar therefore participates in vanilla recalculation, rather than being a separate owned modifier. `IsoPlayer.java:601-607,662-668` assigns trait-specific scalar values, including 1.25 for Stout; replacing it with a fixed 1.25 is not necessarily a bonus and may equal the baseline. The earlier SP preflight observed 1.0 for one character, but that is not a guarantee for another character. Even without competing mods, restoring a captured baseline does not establish safe behavior across character lifecycle, save, removal, or vanilla trait changes. The existing 120-tick windows do not prove that `UpdateStrength` ran.

**Changed files:** `TODO.md` and this handoff. All capacity diagnostic switches remain false on disk.

**Verified functionality:** Static inspection of the diagnostic and locally decompiled code; `git diff --check` run. No setter, runtime, multiplayer, or removal test was performed in this milestone.

**Unverified assumptions:** Setter exposure and scheduling, timing of effective-capacity recalculation, whether the scalar or effective value survives each save/load route, and server/client enforcement and synchronization. An interrupted or failed setter can leave the disposable character changed; a successful restoration call does not prove effective capacity has recalculated.

**Decisions required:** None for this diagnostic. A production mechanic, its balance and presentation still require human approval; FE-007 remains active.

**Next steps:** For a first focused SP experiment, use a disposable save and character, enable only `capacity` and `capacityMutation` in `Config.lua`, leave `capacityMutationServer` false, and restart the game. Inspect capacity first: proceed only if the logged baseline is finite and differs from the configured 1.25. Run the capacity mutation menu option once, remain in the world without saving, quitting or disconnecting until both delayed phases have logged, then inspect again and quit normally. Preserve the private console log, disable both switches and restart. Compare `mutation-before`, `mutation-applied`, `after-updates`, `restore-attempt`, `post-restore-updates`, and final inspection; missing phases, a rejected setter or no observed recalculation do not prove safety or failure of the mechanic. This experiment tests only one uninterrupted SP path; separate disposable tests and lifecycle analysis remain necessary before any production proposal.

## Capacity test configuration prepared

**Milestone:** Human requested that Codex configure diagnostic values before requesting tests; the working agreement now records this preference. Prepared the previously described disposable SP capacity test.

**Findings:** `capacity` and `capacityMutation` are true on disk, the test scalar is 1.25, and `capacityMutationServer` and all other experiment switches are false. The game must restart to load these settings.

**Changed files:** `AGENTS.md`, diagnostic `Config.lua`, and this handoff.

**Verified functionality:** Configuration inspected on disk; no in-game test executed.

**Unverified assumptions:** The test remains subject to the setter, scheduling, recalculation, and restoration limitations documented above.

**Decisions required:** None for the diagnostic; gameplay approval remains outstanding.

**Next steps:** Human runs the disposable SP procedure above. Codex will inspect the private log and reset the switches after the test.

## Disposable single-player capacity probe observation

**Milestone:** Human ran the guarded uninterrupted capacity mutation probe on a disposable SP character.

**Findings:** Private `%USERPROFILE%\Zomboid\console.txt:1207-1214` records baseline scalar 1 and effective capacity 12. The setter call succeeded and read back 1.25; after 120 ticks the effective capacity was 15. The restoration call succeeded and read back scalar 1, while effective capacity still read 15 immediately; later inspections and the 120-tick post-restoration sample read scalar 1 and capacity 12. This supports delayed recalculation and restoration in this particular uninterrupted session. The earlier multiplayer inspection in the same log did not execute the mutation. Raw log remains outside Git.

**Changed files:** Reset `capacity` and `capacityMutation` to false in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** One SP setter exposure, scalar readback, later capacity change, restoration call and later baseline readback. No code change or new runtime test by Codex; `git diff --check` required at handoff.

**Unverified assumptions:** Recalculation timing in general, trait changes, interruption, saving or loading during the mutation, restart, removal, multiplayer synchronization and enforcement. This observation does not establish safe lifecycle or a production effect.

**Decisions required:** None for recording the test; FE-007 and human approval of a specific mechanic remain in force.

**Next steps:** Restart the game to unload the enabled probes. Investigate and design a narrowly scoped lifecycle or dedicated-server test before drawing conclusions about production safety.

## Dedicated-server capacity probe preparation

**Milestone:** Prepared the existing guarded capacity probe for a disposable dedicated-server test, following the successful uninterrupted SP observation. Both server and client must load the prepared configuration.

**Findings:** Static local `tools/decompiled-all/zombie/network/packets/character/PlayerDamagePacket.java:36,51` writes and applies effective capacity. The previously inspected server sync path has a 2,000 ms timer, but the probe's 120 ticks do not guarantee a packet during its mutation window. The client menu supplies an empty request; `FoodEffectsDiagnostics_Server.lua:120-129` checks the server switch and debug capability and selects the requesting player. The local inspection samples only client state, not server baseline. A matching baseline or an absent client-side change is inconclusive.

**Changed files:** Enabled `capacity`, `capacityMutation`, and `capacityMutationServer` in diagnostic `Config.lua`; all other experiment switches remain false. Updated this handoff.

**Verified functionality:** Static inspection of current diagnostic and packet code; the server mutation handler, capability guard and multiplayer probe have not been runtime-verified. No gameplay code changed.

**Unverified assumptions:** Server/client load and authorization, server scalar baseline, server tick and recalculation timing, client packet arrival, restoration and all save, disconnect and removal paths. Server saves may happen during the experiment; a failed or interrupted probe can leave the disposable character altered.

**Decisions required:** None for diagnostic testing; FE-007 remains active.

**Next steps:** Restart the disposable dedicated server and client with the diagnostic mod enabled, connect with a debug-capable account and inspect local capacity. Request the server mutation once, remain connected long enough for the delayed restoration and post-restoration phases, inspect locally again, then quit normally. Preserve private client and server logs for comparison; reset switches after inspection. This first test does not deliberately interrupt or test saves, enforcement, or removal.

## Dedicated-server capacity requests denied

**Milestone:** Human tested the dedicated-server capacity control; both requests recorded in the logs were denied before mutation.

**Findings:** Client `%USERPROFILE%\Zomboid\console.txt:775-780` shows two requests and inspections at effective capacity 12 and scalar 1. Server `%USERPROFILE%\Zomboid\Logs\2026-11-26_20-45_DebugLog-server.txt:1935-1936` records two `server-request-denied` entries, with no mutation phases. The original conditional combined capability-check errors, a false capability result and an unavailable mutation function under one denial message, so the logs cannot distinguish the cause. Vanilla `media/lua/server/ClientCommands.lua:794,1330` uses the same capability check, but that does not establish the test account's capability or prove this check completed successfully. Separately, the inspected `PlayerDamagePacket` carries effective weight rather than proving scalar replication, so client scalar 1 alone would not disprove a server-side mutation.

**Changed files:** Reset the three capacity switches in `Config.lua`. The server diagnostic now logs a distinct denial reason without relaxing authorization; updated `TODO.md`, `CHANGELOG.md`, and this handoff.

**Verified functionality:** Two requests reached the server and were denied; no server mutation is logged. The reason change has static inspection only and needs runtime verification. `git diff --check` required at handoff.

**Unverified assumptions:** Exact denial cause, capability availability for the account, actual server mutation and client propagation. Private logs remain outside Git.

**Decisions required:** None; no gameplay changes.

**Next steps:** Restart server and client to unload the enabled probes. Before another mutation attempt, prepare the switches and use the improved denial reason to diagnose authorization; do not weaken the guard based on the present logs.

## Server denial diagnostic retest prepared

**Milestone:** Prepared the improved denial diagnostic for a single disposable dedicated-server request.

**Findings:** The server and client must both restart to load the revised diagnostic and configuration. If the guard accepts the request, the existing probe will run the same temporary mutation, so the disposable-character and uninterrupted-session requirements still apply.

**Changed files:** Enabled `capacity`, `capacityMutation`, and `capacityMutationServer` in `Config.lua`; unrelated switches remain false. Updated this handoff.

**Verified functionality:** Configuration reviewed on disk; revised denial reasons remain untested in-game.

**Unverified assumptions:** Whether the request will be denied or accepted and all multiplayer mutation and restoration behavior.

**Decisions required:** None for the diagnostic; gameplay remains gated.

**Next steps:** Restart server and client; request the server capacity probe once on a disposable character, remain connected for 30 seconds, inspect locally, then preserve logs for review. Reset switches after the test.

## Server denial diagnostic observation

**Milestone:** Human repeated the dedicated-server request with the improved denial diagnostic.

**Findings:** Private server log `%USERPROFILE%\Zomboid\Logs\2026-11-26_20-54_DebugLog-server.txt:1935` reports `server-request-denied reason=capability-not-granted`. The capability check returned without error but did not grant the required debug capability; the setter was not called. Client log `%USERPROFILE%\Zomboid\console.txt:774-777` shows one request and capacity 12, delta 1 in the inspections. This diagnoses this attempt only, not account configuration or an accepted request.

**Changed files:** Reset the three capacity switches in `Config.lua`; updated `TODO.md` and this handoff.

**Verified functionality:** Diagnostic request and denial reason in one dedicated-server session; no multiplayer capacity mutation occurred.

**Unverified assumptions:** How this account's role is configured, whether an authorized account succeeds, and server mutation, synchronization, or lifecycle behavior.

**Decisions required:** None. The test control is diagnostic only; server-authoritative production effects remain the intended direction under FE-007.

**Next steps:** Restart server and client to unload enabled probes. Investigate the server role configuration and prepare an authorized disposable test without weakening the capability guard.

## Project status and next-step review

**Milestone:** Reviewed the root project documentation against current findings and the human's request to focus on project goals. No gameplay or diagnostic code changed.

**Findings:** FE-007 still blocks production effects until the consumption path, reversible stat surface and presentation route are verified and reviewed. Existing evidence includes one uninterrupted SP capacity change and restoration, one dedicated-server salad consumption observation, and limited synthetic persistence/expiry observations; none establishes the complete production lifecycle. The latest dedicated-server capacity requests were denied by the diagnostic's debug-role guard, not by a failed capacity setter. Investigating player permissions is not a gameplay requirement; a controlled server-side diagnostic trigger can be researched instead. Existing salad snapshot and SP capacity TODO wording was stale; timed-action acceleration is an unapproved candidate and should not distract from the agreed goals.

**Changed files:** `TODO.md` now provides an ordered, goal-focused sequence and corrects stale task status; this handoff records the review.

**Verified functionality:** Documentation reconciliation against recorded local evidence only. No runtime test or new source investigation was performed.

**Unverified assumptions:** Server diagnostic trigger and multiplayer capacity lifecycle, trustworthy post-consumption processing, nutrition provenance, presentation, production persistence and third-party food support remain open. Existing logs are case-specific and do not establish broad compatibility.

**Decisions required:** After feasibility evidence, the human must approve a concrete first effect, its balance and presentation, and any compatibility or validation trade-offs. FE-009's alternative offline mode remains unspecified and unapproved.

**Next steps:** Research a safely bounded server-side capacity test without relying on a player's debug role; alongside that focus subsequent work on authoritative consumption and nutrition validation, then review the first-slice gate and present a concrete proposal. See the ordered `TODO.md` priorities for implementation and validation steps.

## Repository knowledge-base working agreement

**Milestone:** Human clarified that research and test knowledge must persist in repository documentation across agents and chats.

**Findings:** The existing working agreement already identifies repository documentation as durable context; it did not explicitly spell out how read-only specialists' findings become durable. The primary agent is responsible for recording their reports, and agents permitted to edit may be assigned documentation ownership without concurrent edits to the same files. A focused linked Markdown file can be added when appropriate; private raw logs stay out of Git.

**Changed files:** `AGENTS.md` and this handoff. No production or diagnostic implementation changed.

**Verified functionality:** Documentation review only; no automated enforcement or runtime test. The agreement relies on agents following it and the primary agent reviewing the result.

**Unverified assumptions:** Whether a future mechanical documentation check would be useful or capable of verifying research completeness; no harness has been added.

**Decisions required:** None for this documentation workflow. Existing gameplay and architectural approval gates remain in force.

**Next steps:** Follow the updated agreement during the capacity diagnostic research and subsequent milestones; review the relevant documentation against findings and open work before handoff.

## Human-test relevance agreement

**Milestone:** Human requested that manual tests stay focused on questions relevant to the mod and avoid unnecessary work on diagnostic-only mechanisms.

**Findings:** The dedicated-server capacity diagnostic was blocked by its own debug-role guard; player debug permissions are not a requirement for the intended gameplay. Any alternative test should have an explicit connection to the unresolved server capacity or lifecycle question and describe its limits.

**Changed files:** `AGENTS.md` and this handoff; no gameplay or diagnostic code changed.

**Verified functionality:** Documentation update only; no runtime test.

**Unverified assumptions:** A suitable server-side test trigger and production-safe capacity lifecycle remain unverified.

**Decisions required:** None; existing gameplay approval gates remain active.

**Next steps:** Use local evidence to assess useful server capacity research and propose a focused human test only if it answers a relevant unresolved question.

## Server-owned capacity diagnostic research

**Milestone:** Researched a possible dedicated-server capacity experiment that does not depend on player debug permissions. The research subtask is complete; a reviewed test implementation and runtime evidence remain open.

**Findings:** Installed `media/lua/server/Foraging/forageServer.lua:455-470,502` demonstrates a server `OnTick` handler using `getOnlinePlayers()` and its Java list `size()`/`get()` methods; `media/lua/server/XpSystem/XpUpdate.lua:294-298` also accesses connected server players. A diagnostic-only, explicitly enabled server tick could wait for one specifically configured disposable test account, require an unambiguous match, and run at most once per server process. It would supply the server's player object and configured value directly, without a client command or player debug permission. This is a candidate, not implemented or runtime-proven; server restart could re-arm it while enabled, and identity alone does not prove the character is disposable.

`tools/decompiled-all/zombie/network/NetworkPlayerManager.java:13,23-34` schedules damage synchronization using a 2,000 ms limit; `zombie/characters/NetworkPlayerAI.java:633-639` sends damage to a fully connected non-delayed-disconnect player, and `zombie/network/packets/character/PlayerDamagePacket.java:32-52` writes and applies effective max weight. A server-triggered test therefore needs client observations during the mutation as well as after restoration; the existing manual inspection after 30 seconds cannot establish what happened during the short window. Samples and server messages are asynchronous; a delayed or absent observed update is inconclusive. Client scalar equality does not establish server scalar state.

The current `FoodEffectsDiagnostics/Feasibility.lua` probe is an uninterrupted tick-based experiment with best-effort restoration. It can save during the test, cannot guarantee cleanup across interruption, and does not prove a safe production lifecycle. A candidate implementation needs explicit single-shot gating, server-selected target, finite baseline/readback checks, phase-correlated client samples over a sufficient bounded interval, and a documented disposable-only procedure; it must not relax existing request authorization or create a production gameplay trigger. Neither an extended sampling window nor a successful test guarantees a packet or safe removal.

**Changed files:** `AGENTS.md` records the human's request to report the active TODO item and completion status; `TODO.md` distinguishes completed source research from outstanding diagnostic implementation, review, and runtime testing; this handoff records the evidence.

**Verified functionality:** Static inspection of installed vanilla Lua and local decompiled Java; existing SP capacity evidence remains limited to its earlier test. No game test, diagnostic mutation, or code implementation was performed in this milestone.

**Unverified assumptions:** Automatic trigger scheduling and target identity, actual server/client timing, diagnostic observation and cleanup, save/restart and removal behavior, and production suitability. No new gameplay decision is approved.

**Decisions required:** None for this research. A specific effect and compatibility/lifecycle trade-offs still require human approval under FE-007.

**Next steps:** Implement and review a disabled-by-default, server-controlled diagnostic with bounded targeting and client observations before configuring any human test. Preserve the disposable-only limitation and independently assess interruption and cleanup risks.

## Public-safe documentation agreement

**Milestone:** Human requested portable, public-safe repository documentation for development across computers.

**Findings:** Local user-profile paths in this document have been replaced with a neutral Windows environment-variable reference while preserving evidence filenames and line references. Prior Git history is unchanged. Private logs and local tools remain ignored; the tracked diagnostic extracts and any remote exposure of older raw logs still require review. A pattern scan cannot establish that every possible identifier or secret has been found.

**Changed files:** `AGENTS.md` and this handoff; no gameplay or diagnostic code changed.

**Verified functionality:** Documentation edits and targeted pattern checks only; no runtime test.

**Unverified assumptions:** Complete anonymization of tracked extracts and exposure of older history on any remote.

**Decisions required:** Review any history-rewriting or remote-cleanup plan with the human before carrying it out.

**Next steps:** Continue the open privacy audit before sharing diagnostic extracts; review future Markdown changes for sensitive material before handoff.

## Server-owned capacity diagnostic prepared

**Milestone:** Implemented and independently reviewed an explicitly configured disposable-server capacity diagnostic; no in-game test has yet run.

**Findings:** A server-side tick selects one exact configured account, waits for a stable match, starts a five-second client observation window, attempts a configured scalar change, holds for 15 seconds, then attempts restoration and samples again. It runs at most once per server process, accepts no client mutation request or values, and rearms on restart while enabled. Client samples are independent and do not prove packet delivery or precise ordering. The reviewer identified cleanup on a setter error after a confirmed mutation, misleading restore labels, and lack of a baseline window; the revised candidate addresses the first two and provides a baseline window, although message delay can still make it inconclusive. The reviewer found no remaining blocking static defect for a disposable-only test.

**Changed files:** Diagnostic `Config.lua`, client Lua, new server `FoodEffectsDiagnostics_CapacityAuto.lua`, `TODO.md`, `CHANGELOG.md`, `AGENTS.md`, and this handoff. The three required diagnostic switches and previously observed test account are temporarily configured locally; the account must be reset before committing. The human also requested removing tracked log extracts at the next commit; this is recorded in `TODO.md` and `AGENTS.md` and does not rewrite existing history.

**Verified functionality:** Source-based implementation and independent static review; no Lua compiler or in-game test was available. `git diff --check` is required at handoff. No gameplay implementation or permission change.

**Unverified assumptions:** Runtime module loading, timer and message delivery, server/client capacity observations, and restoration. Account identity does not establish that a character is disposable; shutdown, saves, disconnected players, setter errors or unavailable readback can leave state altered. Successful sampling will not establish safe production lifecycle or enforceability.

**Decisions required:** None for this diagnostic. FE-007 and approval of gameplay design remain in force.

**Next steps:** Restart the disposable dedicated server and client, connect the previously used disposable test account with a disposable character, remain connected for at least one minute, and preserve private logs. Review both logs, then reset the switches and clear the account before any subsequent restart or commit.

## Dedicated-server capacity diagnostic observation

**Milestone:** Human completed one uninterrupted disposable dedicated-server capacity test, including independent client sampling.

**Findings:** Private server diagnostic log `2026-11-27_00-24_DebugLog-server.txt:1936-1944` records scalar 1 and effective capacity 12 before mutation, scalar 1.25 immediately after the setter, and effective capacity 15 before restoration. The restoration call reported success with scalar readback 1; a later sample reported effective capacity 12 and scalar 1. Private client `console.txt:776-798` records effective capacity 12 before, 15 during, and 12 afterward; the client's scalar remained 1. Samples are asynchronous; this supports propagation in this run without proving exact packet order or enforcement. Neither debug permission nor a client mutation request was used.

**Changed files:** Reset all three capacity diagnostic switches to false and cleared the configured account in `Config.lua`; updated `TODO.md`, `CHANGELOG.md`, and this handoff. The new diagnostic implementation remains in the working tree.

**Verified functionality:** One uninterrupted dedicated-server setter, recalculation, restoration attempt with baseline readback, later capacity restoration, and client effective-capacity observations. No gameplay effect, additional character or lifecycle test was performed.

**Unverified assumptions:** Save/load, disconnect or crash during an effect, server restart, mod removal/reinstallation, enforcement, other characters and production-safe ownership. The test alone does not satisfy FE-007.

**Decisions required:** None to record the observation; selecting gameplay effects and trade-offs still requires human approval.

**Next steps:** Restart server and client to unload the test configuration. Research capacity lifecycle and safe removal using local evidence before deciding whether another human test is needed; continue server-authoritative consumption research.

## Capacity lifecycle source investigation

**Milestone:** Two read-only researchers investigated capacity persistence, trait changes and disconnect ordering following the uninterrupted dedicated-server test. Production lifecycle safety remains unverified.

**Findings:** In local decompiled `zombie/network/GameServer.java:2854-2858`, disconnect initiates `serverUpdateNetworkCharacter` before player removal. `zombie/savefile/ServerPlayerDB.java:122-123,346-363` constructs the save record and calls `player.save` while constructing it, before the record is queued. `zombie/network/NetworkPlayerManager.java:23-29` also performs periodic player saves. Consequently a cleanup on a later tick cannot change an already-created snapshot; this does not establish that the capacity scalar is in that snapshot.

On the inspected reconnect path, `ServerPlayerDB.java:242-245` constructs a new player and then loads saved bytes. In the inspected partial decompilation, `zombie/characters/IsoPlayer.java:385,600-607,661-668,7259-7264` initializes and exposes the scalar, while saved traits are loaded later through `IsoGameCharacter.java:4938,16091-16092` and `CharacterTraits.java:71-97`. No direct scalar serialization was found in the inspected player and character save/load bodies, but the partial decompilation and component audit do not establish that no such path exists or what final scalar is reconstructed. Separately, installed `media/lua/server/XpSystem/XpUpdate.lua:196-216,389` can change Strength-related traits at level changes; the inspected branch does not call the scalar setter. `IsoGameCharacter.java:4408-4439` also calculates the weight modifier from Strength level, so effective capacity can change even if the scalar does not. Neither a captured baseline nor reconstruction from current traits should be assumed correct across that lifecycle.

`zombie/characters/BodyDamage/BodyDamage.java:1779-1785,1815-1824,1849` calculates effective capacity but skips the update for living multiplayer clients and god-mode characters, so restoring a scalar does not imply immediate effective-capacity recalculation everywhere. These are static findings, not proof of live cleanup, save corruption or permanent mutation.

**Changed files:** `TODO.md` and this handoff; no gameplay or diagnostic code changed.

**Verified functionality:** Local source and partial decompiled Java inspection by two researchers and an independent reviewer; no new runtime test. The reviewer confirmed the observed save ordering and cautioned that it proves neither scalar persistence nor a successful database write. Previous uninterrupted SP and dedicated-server observations remain limited to those sessions.

**Unverified assumptions:** Complete scalar serialization and initialization, trait-derived baselines on reconnect, save and crash behavior during an effect, mod removal, and any cleanup or source-owned modifier facility. The decompilation is incomplete.

**Decisions required:** None for continued research. FE-007 and human approval for a production mechanic and trade-offs remain active.

**Next steps:** Trace remaining serialization and trait initialization; design a narrowly relevant disposable lifecycle test only when its expected observations can distinguish competing explanations.

## Capacity save/load and trait initialization follow-up

**Milestone:** Continued read-only local save/load research and independently reviewed the scope of the resulting evidence. No in-game test was performed.

**Findings:** Inspected `tools/decompiled-all/zombie/characters/IsoPlayer.java:1226,1378`, `zombie/characters/IsoGameCharacter.java:4921,5044`, and `zombie/iso/IsoMovingObject.java:680,700`: their main load/save bodies do not directly serialize the scalar, effective capacity or base capacity. They delegate to components, so this is not a complete serialization proof. `IsoMovingObject` also saves an optional Lua table; persistence of mod data would not prove that the native scalar persisted.

The server reload path at `zombie/savefile/ServerPlayerDB.java:242-245` constructs the player before loading saved bytes. `zombie/characters/traits/CharacterTraits.java:62-66,72-109` initializes traits false and subsequently updates trait collections without directly setting the scalar. The constructor triggers `OnCreateLivingCharacter` before checking traits (`IsoPlayer.java:645,661-668`); later initialization and listeners remain relevant. The inspected new-character paths `zombie/network/packets/character/CreatePlayerPacket.java:262-268` and `zombie/iso/IsoWorld.java:2228-2237` also apply traits after construction. These observations do not establish the final scalar on creation or reload.

A read-only scan of every `.class` entry in the installed `projectzomboid.jar` for the exact case-sensitive byte strings `maxWeightDelta` or `setMaxWeightDelta` returned only `zombie/characters/IsoPlayer.class`. This supports a narrow conclusion about direct named references, not absence of persistence: `getMaxWeightDelta` is a different name and is used by `BodyDamage`, and reflection, native code, Lua/mod code, generated names, or indirect side effects may exist. The independent reviewer confirmed these limits.

**Changed files:** `TODO.md` and this handoff; no implementation or diagnostic settings changed.

**Verified functionality:** Local source inspection and installed JAR byte-string scan, with independent review. No runtime, reload, save-byte or removal experiment.

**Unverified assumptions:** Complete component save/load behavior, runtime scalar and traits after reload, indirect writes, and mod-removal behavior. The static evidence suggests a focused test could be useful but does not prove whether a value is persisted or reconstructed.

**Decisions required:** None for research. Gameplay implementation remains gated by FE-007 and human approval.

**Next steps:** Before asking for a human test, design and review a disposable control and mutation comparison with server-side traits, scalar and effective capacity sampled before and after a confirmed save and reload. A changed value that survives establishes only observed survival; a reset establishes only observed reset. Distinguishing serialized data from later reconstruction would require further load-boundary or save-byte evidence. Keep automatic mutation from rearming and never treat an unconfirmed save as evidence.

## Capacity lifecycle comparison: save-boundary review

**Milestone:** Continued the capacity serialization and trait-initialization TODO with a read-only review of the dedicated-server save boundary and existing diagnostic. No runtime test or implementation change was made.

**Findings:** In the inspected Build 42.22.2 decompilation, `zombie/commands/serverCommands/SaveCommand.java` queues a save and immediately returns `World saved`. `zombie/network/ServerMap.java:362-410` later calls `ServerPlayerDB.save()` during the queued operation; its normal non-quit path does not call `saveFinishWait()`. `zombie/savefile/ServerPlayerDB.java:101-123,339-370` constructs player bytes synchronously when enqueuing each connected player, but `process()` writes them later, with SQL commit or error handling in `serverUpdateNetworkCharacterInt` (`:86-93,126-195`). Thus the command response, `Saving players`, or `Saving finish` alone is not proof that the intended player snapshot committed. Even an empty queue is not by itself proof of a successful commit: processing removes an entry before the write and catches database errors.

`zombie/network/NetworkPlayerManager.java:24-31` also enqueues periodic player snapshots, and `zombie/network/GameServer.java:2850-2857` enqueues one during disconnect. Either can supersede an earlier snapshot. The existing `FoodEffectsDiagnostics/42/media/lua/server/FoodEffectsDiagnostics_CapacityAuto.lua` holds the mutation for 15 seconds, attempts restoration after that or on disconnect, and rearms after process restart. Its samples omit traits and do not establish a save boundary. It cannot support a reliable comparison as it stands.

**Candidate design, not yet approved for execution:** On separate disposable server/character copies, compare an unchanged control against a mutation with the same initial Strength-related traits. A diagnostic would need identifiable server samples of traits, scalar and effective capacity around a bounded save window, a demonstrable association between the intended snapshot and committed player data, protection from subsequent overwrites, and a read-only reload phase with mutation disabled before the server starts. A copied, closed database and an independently verifiable diagnostic marker in that same player snapshot may establish which snapshot was committed, subject to verifying marker serialization and identifying the correct row without publishing private identifiers. A marker alone cannot prove the scalar itself was serialized. The capture, shutdown and copy procedure must account for later saves, queue processing and database journals; no such procedure has been verified yet. A changed or reset post-reload scalar would report observed lifecycle behavior, not distinguish serialization from reconstruction. The experiment cannot establish safe removal, crash recovery, or production suitability on its own.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md`; documentation only.

**Verified functionality:** Static inspection of the cited local decompiled methods and existing diagnostic; no save, database copy, trait sample, reload or in-game test was performed. Decompiled sources are local ignored research artifacts and line numbers refer to this inspected build.

**Unverified assumptions:** Whether an instrumented marker can be correlated to the exact committed snapshot without affecting it; complete save ordering and journal handling; trait sampling API exposure; later initialization and indirect scalar writes; reliable read-only post-reload observation. The proposed comparison requires implementation and review before a useful human test can be requested.

**Decisions required:** None for this research. FE-007 and human approval still gate gameplay.

**Next steps:** Investigate a minimal marker and offline database verification procedure, including overwrite and shutdown ordering, and review the diagnostic design before implementing or requesting a test. Continue consumption provenance research separately.

## Capacity snapshot marker and shutdown follow-up

**Milestone:** Continued the same open capacity lifecycle TODO with local source inspection. No diagnostic was implemented or executed.

**Findings:** `zombie/iso/IsoObject.java:1139-1144` returns the object's Lua table from `getModData()`, and `zombie/iso/IsoMovingObject.java:680-696,700-718` loads and saves that table. The prior dedicated-server synthetic transport test observed a diagnostic record surviving a server restart (see the earlier runtime handoff). This supports investigating a unique diagnostic marker read back from the loaded player, without needing to decode the database blob. It does not establish that the scalar had any particular value when that marker was serialized: a marker left in place after restoration, or saved after an intervening scalar change, could produce a false inference. A marker and sampled value are observations, not an atomic save hook.

The dedicated-server quit path (`zombie/network/ServerMap.java:322-345,363-410`) performs a save and calls `saveFinishWait()` before stopping the player database worker. `zombie/network/ServerPlayersVehicles.java:15-32,49-61` runs database processing on a separate thread. However, the queue is polled before SQL work, database exceptions are caught, and the wait checks only whether the queue is empty (`ServerPlayerDB.java:86-93,111-119,126-195`). The wait alone does not prove a commit or exclude an in-flight write. Readback of a run-specific marker from the reloaded player would provide stronger evidence that a marked player record was loaded, but would still not establish uninterrupted scalar state or native scalar serialization. Avoid treating a console save or shutdown message as confirmation.

**Candidate comparison:** Use separate disposable control and mutation copies and a fresh run-specific marker, placed only after sampling the intended server scalar and traits. Keep the marker phase distinguishable from any restored or invalid phase; invalidate it on every observed loss of ownership or change before snapshot capture. Keep the changed scalar through a bounded orderly shutdown, with no automatic restore on that disposable experiment, and disable mutation before restarting. On reload, read the marker before any diagnostic write and sample server scalar, effective capacity, Strength level and the four Strength-related traits. Compare the control and mutation. This deliberately leaves cleanup uncertain and is unsuitable for real saves. It remains a proposal: event ordering, monitoring gaps, safe bounded shutdown, restart configuration, and a defensible link between the marker and actual scalar at serialization need further evidence and review. If these cannot be established, the result must be reported as inconclusive rather than a confirmed changed-scalar save.

Vanilla `media/lua/server/XpSystem/XpUpdate.lua:199-220` identifies `CharacterTrait.WEAK`, `FEEBLE`, `STOUT`, and `STRONG` as Strength-related and changes them on Strength level updates. Vanilla `media/lua/client/XpSystem/ISUI/ISCharacterScreen.lua:614` uses `getPerkLevel(Perks.Strength)`; server-side availability of the complete proposed sample still needs runtime verification.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md`. No code or switches changed.

**Verified functionality:** Local static source inspection and the previously documented synthetic-record observation only. No new runtime test, database inspection, marker experiment, shutdown or reload was performed.

**Unverified assumptions:** Atomicity and timing between marker, scalar and player serialization; whether a shutdown-only procedure keeps the target player connected and scalar unchanged until capture; loaded marker timing; behavior under errors and other mods. Marker readback cannot distinguish scalar persistence from reconstruction.

**Decisions required:** None for research; FE-007 and human gameplay approval remain in force.

**Next steps:** Trace the thread and ordering of periodic, disconnect and shutdown serialization against Lua diagnostic callbacks; assess whether a sound observation boundary is available before implementing a disposable probe. Independently review the final design. Continue the separate consumption-provenance investigation.

## Parallel review: save boundary and nutrition provenance

**Milestone:** Two read-only researchers and an independent reviewer investigated the open capacity lifecycle and consumption-provenance TODOs using local Build 42.22.2 evidence. No gameplay, diagnostic code or configuration changed. Both TODOs remain open.

**Capacity findings:** `GameServer.java:930-975,1043-1046,1163` handles queued network work before the game update and runs periodic player synchronization afterward; `IngameState.java:1679-1681` invokes `OnTick` inside that update. Disconnect serialization precedes player removal (`GameServer.java:2850-2861`), so the automatic probe's subsequent tick cannot observe the exact disconnect capture. Console `quit` queues termination (`QuitCommand.java:26-31`); `ServerMap.java:504-514` may process a queued save before exiting, and the JVM shutdown hook calls `QueuedQuit` (`GameServer.java:4077-4088`). A shutdown hook can run before the main thread has finished; do not assume atomicity with Lua callbacks. The inspected dedicated save path has no identified per-player Lua save callback. Exact-name JAR scans found `OnSave` only in `GameWindow` and `LuaEventManager`, and `OnPostSave` additionally in `IngameState`; this does not exclude alternative hooks. The previously proposed marker can identify a loaded marked record but cannot establish the scalar at capture, identify which marked save succeeded, or revoke an earlier successful marker if a later write fails.

`ServerMap.java:322-345` stops and waits for the database worker during shutdown, but SQL failures can still roll back. `PlayerDBHelper.java:75-87` requests SQLite TRUNCATE journaling, and `ServerPlayerDB.java:63-66` does not explicitly close its JDBC connection. Any copy procedure needs a consistent stopped database and journal handling; a full process exit and in-place disposable reload avoids assuming an in-process copy is consistent. A non-default traited control may reveal a baseline reset missed by a neutral control: `IsoPlayer.java:385,600-607,661-668` contains the default and trait-related scalar assignments, while `ServerPlayerDB.java:242-245` constructs the player before loading it. Sample Strength level, traits, scalar and effective capacity at initial and settled observations; effective capacity is affected by other conditions and integer truncation (`BodyDamage.java:1731-1785`). For a read-only absent-record check, `IsoObject.java:1139-1151` shows that `getModData()` can allocate a table, so check `hasModData()` first. These observations do not verify server Lua exposure or runtime timing.

For exact capture attribution, a candidate is direct observation at `player.save` and immediately after `player.load`, correlated with the loaded player record; it would still require separate serialization analysis to establish whether the scalar is encoded. The bundled JVM reports a JDWP agent. A local `Get-Command jdb` check and search of the game installation found no `jdb`; other debugger clients were not exhaustively searched, and no attachment or safe instrumentation has been tested. A lower-effort traited control could observe restart behavior, subject to the marker and boundary limits; it cannot independently prove serialization, removal safety or FE-007.

**Nutrition findings:** Local `RecipeManager.java:403-409`, `ItemRecipe.java:270-286`, and `ItemRecord.java:177-220` describe a recipe-use path that proportionally reduces food nutrients and can send item stats from the client for a partially used food outside player inventory. Its actual dedicated-session execution is unverified; indiscriminately rejecting client-origin changes could affect legitimate dynamic recipes. `InventoryItem.java:4178-4194` and `SyncItemFieldsPacket.java:507-560,595-596` show a client item-fields path and server processing that can wipe and repopulate a resolved item's mod-data when received data exists. Item mod-data alone is therefore not established as an authoritative provenance ledger; packet reachability, policy and exploitability remain unverified.

`ISDrinkFluidAction.lua:104-119`, `IsoGameCharacter.java:5494-5519`, `SyncItemFieldsPacket.java:308-352`, and `FluidContainer.java:533-560,1155-1202` show that fluid nutrition is derived from component properties and applied before fluid removal, while a packet parser can load component state. A future trace must sample action phase, actual removed amount and nutrition rather than assume they coincide. `IsoGameCharacter.java:5389-5398,5448-5451` and `EatFoodPacket.java:23,49-54,76-89` correct the earlier packet description: ordinary `Eat` sends the packet from the server, but the packet also declares server handling, whose handler delegates to a callback-only method rather than the consuming `Eat` body. A bounded source search found no normal caller of the client sender (`GameClient.java:1875-1882`); this is not evidence of a completed consumption transaction or an exploit.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md` only. Specialist reports were read-only.

**Verified functionality:** Static decompiled method and vanilla Lua inspection, installed archive checks, and bundled JVM module listing. No game, packet, database, debugger or new diagnostic test ran. The source paths and lines refer to the inspected build; local decompilation tools are ignored artifacts.

**Unverified assumptions:** Exact scalar at a captured save, debugger/tool availability and attachment, post-load initialization, production ownership and removal; live recipe/packet routing, effective validation and all fluid/food paths. No security outcome is claimed.

**Decisions required:** None for research. Gameplay, trust-policy and compatibility trade-offs still require human approval under FE-007.

**Next steps:** Investigate feasible direct serializer/load observation and an isolated traited control without assuming marker atomicity. Trace a concrete vanilla recipe or fluid action to its send site before designing a focused read-only provenance trace; paired snapshots alone demonstrate convergence only.

## Direct observation and vanilla recipe follow-up

**Milestone:** Parallel bounded research examined debugger feasibility, a read-only traited capacity control, and a concrete vanilla recipe. A separately disabled observer was implemented and independently reviewed. The capacity and provenance TODOs remain open; no game test has run.

**Debugger findings:** The bundled Java 25.0.5 runtime includes `jdk.jdwp.agent`, `jdwp.dll` and `dt_socket.dll`; `-agentlib:jdwp=help` succeeded without starting a game or listener. It does not include `jdk.jdi`, `jdk.compiler` or `jdk.attach`. Searches of the checked local locations found no ready `jdb` or Java debugger extension. Class-file inspection found line and local-variable metadata around `NetworkCharacterData`'s `IsoPlayer.save` call and `serverLoadNetworkCharacter`'s `IsoPlayer.load` call (`ServerPlayerDB.java:230-245,346-375` in the local decompilation). Direct read-only scalar and effective-capacity field observations and hashes of captured versus loaded bytes are candidates, not verified tooling. Identical hashes across distinct saves do not prove which database write succeeded; matching bytes also do not by themselves establish scalar encoding. A debugger must first be tested against a throwaway JVM, with safe suspension/resumption and isolated loopback binding, before proposing a disposable game experiment. No debugger client, attachment, listener or server launch was tested.

**Read-only control:** Existing capacity inspection is called by the client-local menu; server request and automatic paths require mutation (`Feasibility.lua:7-12`, `FoodEffectsDiagnostics_Client.lua:37-45`, `FoodEffectsDiagnostics_Server.lua:120-132`, `FoodEffectsDiagnostics_CapacityAuto.lua:8`). A separately gated server observer can sample the exact-account online player at first observation and later, without mutation or a marker. The online observation is after load, not the load boundary (`GameServer.java:2640-2674`). Vanilla server Lua uses Strength level and trait APIs (`media/lua/server/BuildingObjects/ISEmptyGraves.lua:19`, `ISBuildUtil.lua:48`, `XpSystem/XpUpdate.lua:199-216`). Runtime exposure and sampling remain unverified. Since dedicated creation applies traits after construction (`CreatePlayerPacket.java:262-279`, `IsoGameCharacter.java:10568-10614`), selecting a Strong or Stout character does not itself prove a non-default server scalar. If a settled pre-restart scalar is default or unavailable, a non-default baseline comparison is inconclusive; do not substitute a mutation without a separately reviewed experiment.

**Recipe findings and qualification:** Installed `media/scripts/generated/recipes/recipes_cooking.txt:1091-1107` defines `ScoopIceCream`; `media/scripts/generated/items/food.txt:12417-12436,12478-12498` describes its input and output. The modern handcraft route goes through `ISHandcraftAction.lua:195-250`, `CraftRecipeData.java:478-519`, `ItemUser.java:31-39,64-73`, and `Food.java:2018-2032`; the inspected surviving-input send sites are server-side. A scan found craft recipes but no legacy `recipe` declarations in the installed scripts. The legacy `ISCraftAction.lua:92-99` call is gated on MP clients by `LuaTimedActionNew.java:162-167`; other found direct callers were developer tests or custom-item dismantling. Thus the `ItemRecord` client-send branch described above is a static possible path, not a demonstrated normal vanilla dedicated recipe. `ScoopIceCream` may be useful for a read-only server/client input and output comparison, but matching snapshots cannot attribute packets or establish trusted provenance. No recipe was executed.

**Observer:** `FoodEffectsDiagnostics/42/media/lua/server/FoodEffectsDiagnostics_CapacityReadOnly.lua` independently gates an exact disposable-account match and samples scalar, effective capacity, Strength level and four trait flags on first online observation and after ten seconds. Missing, invalid and failed reads remain `unknown`; no character data is modified. It refuses to register while either configured server mutation route is active. Independent static review found no blocking defect, including in the conflict guard. `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua` defaults its switch to false and account to nil. Shared Lua configuration may need to match between server and client when checksums apply; avoid real account names in tracked files. The delayed sample is not proof initialization has finished, and no save boundary is observed.

**Changed files:** The new observer, diagnostic `Config.lua`, `TECHNICAL.md`, `TODO.md`, `HANDOFF.md`, and `CHANGELOG.md`.

**Verification and limitations:** Read-only source and class metadata inspection, module/agent help and local tool inventory. The installed Build 42 Kahlua compiler and interpreter loaded the actual observer and configuration in a mocked environment; assertions passed for defaults, startup and mutation guards, identity matching, ambiguous scans, timing, reconnects, and unknown versus boolean results. Independent static review and whitespace checks found no blocking defect. No real game API session, recipe, debugger attachment, database or reload test ran. Source paths refer to the inspected Build 42.22.2; class-file line metadata and decompiler line numbers are different mappings.

**Decisions required:** None for research. FE-007 and human approval still gate gameplay and compatibility trade-offs.

**Next steps:** Validate the observer only when a focused disposable baseline test is ready, with configuration set and checked on participating installations and reset afterward. Validate any debugger client against a throwaway JVM before a game test; trace modern recipe packet routing before selecting a provenance diagnostic.

## Focused recipe and tooling triage

**Milestone:** The open consumption-provenance and capacity-lifecycle TODOs were investigated with bounded source and tool searches. Neither item is complete. No implementation or in-game test was performed.

**Findings:** In installed `media/lua/shared/Entity/TimedActions/ISHandcraftAction.lua:225-250`, a modern handcraft output is transferred before ingredient processing and before consumed-item type counts are written to the output's mod-data. For an output placed in the player's inventory, `media/lua/shared/ActionManager.lua:4-23`, `LuaManager.java:9679-9682`, `GameServer.java:2256-2262`, and `AddInventoryItemToContainerPacket.java:42-76` support an initial item-send path before those writes. Subsequent synchronization and actual client visibility have not been tested. The counts describe applied non-kept item objects (`CraftRecipeData.java:1529-1555`), not consumed quantities or authenticated nutrition origin.

For `ScoopIceCream`, a focused comparison could correlate a single output ID and read the relevant keys on the server after recipe processing and on the client after arrival. A guarded `hasModData()` check avoids allocating an empty table merely to observe it. That comparison would answer ingredient-metadata visibility, distinct from the previous salad snapshots; it would not identify the later delivery path or prove nutrition authority. To attribute a nutrient update instead, sender and receiver/application observations need to correlate packet direction, item ID and fields with the surviving input's before/after state. Snapshot convergence alone cannot identify the cause. No test is requested until a supported observation route and its relevance to the next decision are established.

The local bounded debugger inventory found no `jdb` or `javac` in the checked common locations. The bundled JVM's JDWP agent exists but its Java debugging client modules do not. A portable JDK or another compatible debugger client may enable a throwaway-JVM breakpoint proof; no debugger was installed or attached, and availability elsewhere was not exhaustively checked. Debugger setup is not itself evidence of capacity safety.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md` only.

**Verified functionality:** Targeted inspection of the cited installed Lua and local decompiled methods, plus bounded tool inventory. No recipe, packet, debugger, database or game test ran.

**Unverified assumptions:** Client visibility or later synchronization of ingredient counts, exact packet routing, source ownership of nutrition, debugger availability and runtime behavior. The described ordering is limited to the inspected inventory-transfer path.

**Decisions required:** None for research. Production effect, provenance policy and compatibility trade-offs remain gated by FE-007 and human approval.

**Next steps:** Identify a low-overhead supported send/apply observation only if it can decide a production provenance question. Investigate a debugger client and validate any candidate on a throwaway JVM before considering an isolated game test. Avoid repeating broad source scans without a concrete decision or unresolved question.

## Reversible-surface and debugger-client triage

**Milestone:** Continued the open capacity lifecycle and source-owned modifier TODOs using two bounded read-only investigations. Neither TODO is complete; no new effect or game test was added.

**Findings:** The inspected `BodyDamage.java:1731-1785` capacity calculation uses existing base capacity, weight modifier, condition penalties and player scalar. `CharacterTraitDefinitionScript.java:36-127` parses trait metadata, granted traits/recipes and XP boosts; no capacity or endurance modifier field appears in that parser. `IsoGameCharacter.java:4345-4405` computes recovery from Fitness, selected vanilla weight traits and nutrient-deficit thresholds. In the inspected `Nutrition.java` setters the protein and lipid lower clamps are -500, above the recovery calculation's first deficit threshold of -1000. This limits what can be inferred from those branches under normal setter use; other writes, unusual state, runtime behavior and other extension facilities remain unverified. `SandboxOptions.java:377-385` describes a global endurance-regeneration setting, not a source-owned character modifier. These inspected paths do not establish a reversible owned surface, so no new gameplay test follows from them.

A targeted inventory of common local SDK, IDE and Java debugger locations did not find a ready JDWP client. The bundled runtime does contain the target-side agent; absence elsewhere is not established. The official [Eclipse Adoptium release page](https://adoptium.net/temurin/releases/?package=jdk&version=25) lists a portable Windows JDK candidate. A sandboxed request for release metadata failed name resolution; the subsequent approval request for the same metadata was rejected. No JDK was downloaded, installed, or executed and no debugger attached. A disposable JVM proof still requires a suitable client, then safe breakpoint, read, resume and cleanup validation before any game test.

**Changed files:** `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md` only.

**Verification and limits:** Targeted local source and tool inspection; no game, database, debugger, or runtime modifier test. The JDK release page establishes availability of a candidate, not suitability or safety of a specific downloaded binary. Decompiled references are scoped to the inspected Build 42.22.2.

**Decisions required:** No gameplay decision for research; FE-007 remains active. The rejected metadata request leaves external debugger acquisition unresolved.

**Next steps:** Continue source-owned surface and consumption research where a focused question can change the next decision. Revisit debugger acquisition only if permitted and justified; validate any client on a throwaway JVM before involving the game.

## Prepared combined dedicated-server diagnostic

**Milestone:** Prepared, source-checked and independently reviewed one disposable dedicated-server session combining open capacity, consumption and synthetic persistence questions. The human authorized a combined test. No new runtime observation has yet occurred; all related TODOs remain open.

**Configuration:** The local diagnostic enables `consumption`, `giveTestItems`, `offlineExpiry` and `capacityReadOnlyServer`, with a temporary exact disposable-account alias. The test kit contains three `Base.BeefJerky` and one `Base.Pop2`. All capacity mutation routes, automatic mutation, paired snapshots, evolved-recipe, duration, transport and moodle probes are disabled. The automatic mutation account is unset. The installed local mod is a junction to this workspace and the shared configuration hashes match; an independently installed server copy, if used, has not been verified. Both game client and dedicated-server processes must restart before this configuration is used. Afterward, disable the temporary switches, clear the account alias, restore the normal kit and verify the reset. Do not commit the temporary account or raw logs.

**Questions and limits:** First and ten-second-later server samples can describe a traited character's scalar, Strength, traits and effective capacity. Repeating after an orderly server restart observes the same character after loading; a default or unknown initial scalar is not a valid non-default comparison, and no result identifies the scalar at serialization. A synthetic deadline can be started before that same restart and checked afterward without starting it again; this tests record survival and the observed clock, not wall-time expiry while stopped. A bounded quick food cancellation and an ordinary quarter-food control may distinguish a server-observed zero input from positive progress or no observed action; exact zero may be impractical and is not proof of no vanilla callbacks. One full regular cola quarter-drink can compare server fluid and player nutrient changes. Installed `media/scripts/generated/items/normal.txt:7051-7074` defines the 0.3-L can; `media/scripts/generated/fluids_Beverages.txt:3-21` defines cola properties. A nominal 0.075 L is approximately 30 calories and 7.8 carbohydrate before clamps and rounding; compare measured deltas, not that expectation alone. The fluid wrapper suppresses some unchanged-volume samples and cannot exclude nutrition-only changes on those calls. None of these observations establishes trustworthy packet provenance, production effect behavior or safe removal.

**Changed files:** `Config.lua`, `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md`; temporary configuration only, no gameplay implementation.

**Verification:** Source and configuration review, independent test-plan review, local mod junction and matching shared configuration hash, explicit checks of enabled and disabled switches, kit, and account field. The user-supplied alias appeared in prior local logs; the live account match remains to be observed. No game session was run for this milestone.

**Unverified assumptions:** Dedicated server uses the linked local installation; the observer's real API exposure and account match; fluid and zero-progress results; deadline survival and clock behavior; startup and shutdown ordering. Raw logs may contain identifying data and must remain private.

**Decisions required:** None for this diagnostic; FE-007 and human approval remain in force for gameplay.

**Next steps:** Run the combined session, inspect the relevant private logs and report observed results versus inconclusive cases; then reset and verify all diagnostic switches and account fields. Update open TODOs only when their actual criteria are met.

## Combined dedicated-server diagnostic results

**Milestone:** The human ran the prepared combined session on Build 42.22.2 revision `3d39148846`. Two read-only researchers and an independent reviewer inspected the private server and client logs. The combined run and initial observer runtime check are complete; zero-progress cancellation, a matched non-default capacity lifecycle comparison and FE-007 remain open.

**Environment and conditions:** The human reports temporarily granting administrator access to add the Strong trait, then restoring normal-user access before the tests. Server command records confirm a transition to `user` for the same account before the synthetic-deadline, food and drink actions; they do not independently audit every permission or debug setting at each action. The initial capacity observations occurred before the recorded access changes and thus before the reported trait operation. The post-restart server sample reports `Stout=true`, `Strong=false`; this is the trait state observed by the probe, not proof of what was selected in the interface or why it changed. Installed `media/lua/shared/Translate/PTBR/UI.json:342-345` labels Stout as “Forte” and Strong as “Musculoso”; the actual UI language and selection are unverified. Raw logs remain local and ignored.

**Capacity:** Before the reported trait change, first and delayed observations were scalar 1, Strength 5, all four Strength-trait flags false, and effective capacity 8 then 12. After orderly server restart, first and delayed observations were scalar 1, Strength 5, Stout true and the other sampled Strength traits false, and effective capacity 8 then 12. The ten-second samples occurred about 10.0 seconds after their respective first samples. This verifies that the observer produced readings in this run, including trait flags; different trait state and a default scalar mean the observations are not a matched non-default before/after comparison. Early effective capacity differed from the later sample; its cause and the point at which initialization settled are unverified. No scalar-at-save, serialization, safe removal or production ownership conclusion follows.

**Synthetic deadline:** Server records show the same `started=19.1009655` and `expires=20.1009655` world-hour values before and after restart. The later check reported world age `19.7813358` and approximately `0.3196297` hours remaining. This observes persistence of one diagnostic record through this orderly restart; actual expiry was not observed in this test, and the portion of world-time advancement attributable to any particular phase cannot be inferred from these two samples. It says nothing about expiry while the server process is stopped or production records.

**Food:** Two quick cancellations produced nested server `eat` arguments approximately `0.041595` and `0.033621`, with `observed_change`; the sampled item's calories went 410 to approximately 392.9461 and then 379.1617. They are positive-progress observations, not zero-progress cases. A fresh quarter-portion control went from 410 to 307.5 item calories; within the logged call the player gained 102.5 calories, 2.75 carbohydrates, 6.5 lipids and 8.25 proteins. The diagnostic classifications cover only sampled fields and are not proof of trusted authority or absence of other vanilla callbacks.

**Cola:** Twenty-eight paired server `ISDrinkFluidAction.updateEat` observations on one action showed volume falling from approximately 0.30000001 to 0.22500001 L. Summed within-call nutrition changes were approximately +30.000122 calories and +7.799992 carbohydrates, with no lipid or protein change in those pairs. Player nutrition drifted between calls, so endpoint differences are not interchangeable with the summed immediate changes. The wrapper suppresses calls with unchanged known amount and ratio, so the result does not exclude nutrition-only changes on suppressed calls or establish packet attribution, fluid coverage, or a production hook.

**Evidence:** Private pre-restart server log `2026-11-27_19-13_DebugLog-server.txt`, subsequent server log `2026-11-27_19-21_DebugLog-server.txt`, and corresponding client log `2026-11-27_19-14_DebugLog.txt`. These filenames are local evidence references; raw logs and identifying details are not included. Independent reviewers examined the event ordering and paired calculations.

**Changed files:** `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua`, `TECHNICAL.md`, `TODO.md`, `HANDOFF.md`, and `CHANGELOG.md`. Temporary test switches and both account fields were reset; the normal test kit was restored. No gameplay implementation changed.

**Verification and limitations:** Server/client log inspection and independent review, plus configuration checks showing zero enabled boolean switches, unset account fields, and matching linked configuration. Processes already running must restart to load the reset. One character, one cola and selected food actions do not establish broader compatibility or authoritative provenance. No additional game test ran during analysis.

**Decisions required:** None for recording results. FE-007 and human approval still gate gameplay and compatibility choices.

**Next steps:** Continue research into safe capacity ownership, post-consumption authority and presentation; consider a matched traited baseline only when it answers a specific next decision and can be sampled after trait changes. Keep true zero-progress and other fluids open without requiring repeated human attempts as an end in itself.

## Focused first-slice feasibility review

**Milestone:** Reviewed the three FE-007 gates and their smallest evidenced next steps. Capacity ownership, authoritative consumption and presentation remain open; no production effect or new game test was performed.

**Consumption:** The narrowest runtime-observed candidate is the server return from an ordinary `ISEatFoodAction:complete` on a partially consumed item that survives in inventory. Installed `media/lua/shared/TimedActions/ISEatFoodAction.lua:173-175,193-199` returns success from the action while discarding the `Eat` return; cancellation can nest `eat` under `serverStop` (`:141-152`). Neither wrapper return nor process-local diagnostic action ID establishes a transaction. `Action.java:34-38,94-98` and `NetTimedAction.java:101-107,145-170` indicate server-time progress but reconstructed action arguments; the inspected `NetTimedActionPacket.java:63-87` and `ActionManager.java:74-111` chain does not establish independent validation of every item and amount. This is a trust gap, not an exploit finding. For a bounded future observation require server-side item and player identity, ownership including supported nested bags, finite inputs and a positive synchronous same-item decrement; this is only a candidate observation contract, not an approved validation policy. Full removal, duplicated observations, legitimate dynamic foods and nutrient provenance require separate evidence. A mocked zero-progress test of shipped Lua could establish propagation only, not real server behavior; `IsoGameCharacter.java:5402-5418,5447-5479` can adjust small remainders and proceed to other work at zero input, so a production rule cannot silently assume zero has no side effects.

**Effect surface:** In `IsoPlayer.java:2163-2206,6284-6287,6477`, the inspected remote-player path returns before `OnPlayerUpdate`; loaded dedicated-server players are marked remote in `ServerPlayerDB.java:242-245` and the subsequent load path. This narrows the earlier warning: the event is not a demonstrated dedicated-server update hook for that path. It does not exclude other execution paths or establish a reversible modifier. `getOnlinePlayers()` remains an observed diagnostic selection mechanism, not a source-owned calculation hook. The capacity scalar's ownership, save/removal lifecycle and vanilla interactions remain unresolved.

**Presentation:** A client-only synthetic text/countdown panel is a concrete alternative to unverified native moodle registration. Installed `media/lua/client/Chat/ISAlert.lua:30-61` and `ISUI/ISPanel.lua` show an overlay and drawing lifecycle; `Challenge/WinterIsComing.lua:8,13` uses world-age hours. `GameClient.java:942-957` dispatches server commands to Lua without a local-player argument, while `GameServer.java:3308-3317` sends to a connection: an MP diagnostic must bind server-derived identity to the correct local player and clear stale state. `SyncClockPacket.java:29-63` shows clock synchronization, not an accuracy guarantee. A display can estimate remaining time, but server authority, clock drift, refresh/clear, isolation, split-screen and reconnect require verification. A synthetic display route does not approve the production UI or gameplay design.

**First-slice direction:** Once gates are met, a possible proposal is one nutrition-derived effect using ordinary food and portions, including eligible nutrition-bearing third-party foods; capacity is a candidate only if its lifecycle passes review. Any choice of nutrient, stat, tuning, presentation, validation policy or deferral of fluid/legacy paths requires human approval. Full release compatibility testing is distinct from the focused evidence needed to establish feasibility.

**Diagnostic prototype:** Added separately gated client/server `FoodEffectsDiagnostics_Presentation.lua` files and `syntheticPresentation=false` in the shared configuration. A local menu requests a synthetic 15-world-minute countdown; in MP the server chooses the deadline and sends it to the requesting player's connection, and the client matches the reply to the pending request, online ID and current local character. SP uses a local synthetic deadline. The panel clears on its local countdown or lifecycle/viewport failure. This is one-shot: the server retains no record, and reconnect cannot restore the same deadline or establish authoritative expiry. Diagnostic logs omit account names and record synthetic clock/status information; underlying engine logs may still contain private identifiers. Some request errors, reply rejection and timeout paths are silent, so absence of a panel or client log may remain inconclusive.

**Changed files:** The two diagnostic presentation files, diagnostic `Config.lua`, `TECHNICAL.md`, `TODO.md`, `HANDOFF.md`, and `CHANGELOG.md`. No gameplay implementation changed.

**Verification and limits:** Independent source and project-evidence review. The installed Kahlua compiler and mocked runtime passed checks for disabled defaults, request matching, malformed or late replies, clock countdown, UI lifecycle, SP and split-screen positioning; one missing standalone global was removed before the passing run. Independent static review found no blocker for a limited one-shot display check and reviewed sanitized logging. No new game, real packet, capacity, clock, UI or persistence test ran. Actual rendering, pointer pass-through, targeting and clock behavior remain unverified. The listed Java paths refer to local decompilation of Build 42.22.2. No complete authoritative consumption path, owned modifier or presentation route is verified by this review alone.

**Decisions required:** None for diagnostics and research. FE-007 and human approval still gate production gameplay and compatibility trade-offs.

**Next steps:** When a focused presentation test is justified, enable and verify only the synthetic switch, restart participating processes, and check actual visibility, targeting, local countdown and cleanup; reset afterward. A later design must separately address server-held state, authoritative expiry and reconnect resynchronization. Trace one normal nutrition write through sender and server application, and continue capacity lifecycle research without repeating an unmatched default-scalar comparison.

**Pre-commit verification:** The installed game's Kahlua compiler accepted all 12 diagnostic Lua files. Shared configuration was checked on disk with all diagnostic switches off and both account fields unset. This was a compile and configuration check. The presentation runtime TODO and the capacity lifecycle comparison remain open.

## First standalone FoodEffects gameplay implementation

**Milestone.** Implemented the FE-012 domain and initial disposable single-player integration. The effect adds duration based on attributed protein, caps remaining duration, and writes the configured capacity scalar multiplier once across stacked portions. It restores the neutral scalar from an active session on expiry, death, or disable if readback still matches the written value. Detected external changes end the effect without overwriting them. Unverifiable ownership or a failed restoration halts new grants for the active Lua session.

**Evidence and scope.** Installed Build 42.22.2 `media/lua/shared/TimedActions/ISEatFoodAction.lua:141-175` separates the stop and completed action paths and calls vanilla `Eat` for completion. `IsoGameCharacter.java:5398-5479` adjusts the fraction, applies the burnt scaling and modifies or removes the item. The adapter samples the same direct-inventory item and player around the completed call, rejects item removal and ambiguous inputs, and uses the smaller of the item-derived and observed player protein changes. `ItemContainer.java:628-630` checks direct item membership. Added spices are checked separately because `EvolvedRecipe.java:327-349,450,539-567` can apply spices without adding an extra item. `IsoPlayer.java:7259-7264` declares float scalar accessors. `IngameState.java:964-1062` resets players and Lua before the menu callback in `MainScreenState.java:417`. The exit path at `IngameState.java:1397-1401` can also force a player save before `GameWindow.save`. Let the effect expire and confirm restoration before leaving the disposable session. The save/reload lifecycle remains unverified.

**Changed files.** Added `FoodEffects` mod metadata, Sandbox descriptors and English translations, the Lua effect calculation and SP adapter, and `tests/protein_capacity.lua`. Updated `DECISIONS.md`, `HANDOFF.md`, `TODO.md`, `CHANGELOG.md`, and this record. Diagnostic code and settings were untouched by this implementation.

**Verification.** The installed game's Kahlua compiler and interpreter ran the repository test suite with mocked game objects. Cases include disabled and multiplayer gates, default and edited values, duration cap and expiry, duplicates, unsupported food paths, burnt protein, external scalar changes, death, disable, and failed restoration. The installed `CustomSandboxOptions` file parser loaded all four descriptors, and static checks matched defaults and translation keys. `ServerSettingsScreen.lua:5136-5151` reads custom page names and translates them. Independent static review identified the late menu callback and the separate spice path. The code and tests were updated for both findings. No game client, server, or save was opened for this milestone.

**Open work and decisions.** FE-012 authorizes the experiment. Live Sandbox rendering, hook execution and scalar behavior in SP, actual save/reload, dedicated attribution and ownership, persistence, and presentation remain open. The next evidence is a disposable SP run with Sandbox loading, one ordinary food portion, stacking, and expiry while the session stays open. A mandatory presentation dependency still requires approval.

## Cooked salmon single-player observation

**Milestone and findings.** The human reported that eating one quarter of a cooked salmon raised displayed carrying capacity from 12 to 15. After speeding up time, capacity returned to 12. They then ate the remainder via Eat > Full and saw no capacity bonus. This completes one live SP application and restoration observation. Exact option values, game revision, elapsed world time, and protein delta were not independently captured.

**Source and log check.** Installed `media/lua/client/ISUI/ISInventoryPaneContextMenu.lua:508,516,3607` supplies fraction 1 for full and 0.25 for quarter, then passes the fraction into `ISEatFoodAction`. `FoodEffects/42/media/lua/client/FoodEffects_ProteinCapacity.lua:82,100` skips full requests and requires the same item to remain in inventory. The observed full-meal behavior matches the FE-012 scope. Standalone messages cover scalar conflicts and ownership, write or restoration failures. It emits no success traces for grant or expiry. A bounded local console and latest client debug log search found no matching capacity messages. Raw logs remain local and ignored.

**Changed files and next steps.** Updated `TECHNICAL.md`, `HANDOFF.md`, and `TODO.md`. Code and settings were unchanged. No additional game run was performed during review and no new decision is required. Actual Sandbox page rendering, exact deadline, and stacking before expiry remain open, along with save lifecycle and multiplayer. Full portions remain deferred under the approved slice.

## Bacon stacking report and live trace preparation

**Milestone and findings.** The human reported no visible duration extension after cooking bacon, cutting it into four, and eating repeated halves. The trace was absent during that run, so it cannot establish whether a bite extended, arrived after expiry, or was skipped. Installed `media/scripts/generated/recipes/recipes_cooking.txt:1021-1035` outputs four `Base.BaconRashers`; their item definition in `media/scripts/generated/items/food.txt:198-223` lists 2.5 protein and -4 hunger. A half of a fresh rasher could contribute about 1.25 world minutes at the default rate if completed and attributed. Subsequent halves can be smaller or can remove the item after the remaining-hunger threshold in `IsoGameCharacter.java:5412-5415`. Full consumption was deferred under FE-012 because the first adapter requires a surviving item to compare its nutrition after the action. Timing and the true action outcome remain unverified in the bacon run.

**Changed files.** `FoodEffects` exposes its existing decisions to an optional callback. The output formatter and temporary `proteinCapacityTrace` switch are in `FoodEffectsDiagnostics`. The sink emits food type, requested fraction, attributed protein, world time when measured, previous and updated deadline, and an outcome or skip reason. It omits character and item IDs. Tests and project handoffs were updated. No gameplay thresholds or balance decisions changed.

**Verification and next steps at preparation.** The installed Kahlua runtime passed mocked trace and gameplay assertions covering disabled tracing, application, real deadline extension, unchanged cap, full requests, item removal, and expiry restoration. The two local mod junctions were verified. The trace was enabled for one disposable SP capture with both mods and the experimental Sandbox switch enabled. The subsequent capture and reset are recorded below. Raw logs remain private.

## Salami duration stacking and reload observation

**Milestone and conditions.** The human tested ordinary salami in disposable SP after increasing the FoodEffects duration options. The console and latest local client debug log contained matching `[FoodEffectsDiagnostics]` traces for `Base.Salami`, requested fraction 0.25, and approximately 5.5 grams per bite. The first bite at world hour 2.12769413 received about 55 world minutes, and the trace recorded verified restoration after its deadline. A fresh bite received another 55 minutes. The next bite arrived with 53.121 minutes left and moved its deadline from 4.33598387 to 4.45063305 world hours, leaving exactly 60 minutes. This extends the previous deadline by about 6.88 world minutes. The observations are consistent with 10 world minutes per gram and a 60-minute cap. The human reported displayed capacity 15 during the stacked effect. The original bacon run remains unclassified.

**Reload evidence.** The trace recorded a fresh listener start after the stacked grant, with no intervening expiry message. The human observed no bonus after reloading. `FoodEffects_ProteinCapacity.lua` stores active deadlines in a local Lua table, so the current effect cannot resume when that session state is lost. The reload clock and scalar are absent from this capture. This does not prove whether the vanilla scalar itself is serialized. For the approved persistence milestone, verify a versioned deadline record first and only reapply remaining time after validating a clean capacity baseline. Keep expired and malformed records inert.

**Time scale and full portions.** `SandboxOptions.java:72,397-418` defines a configurable real-time length for a 24-world-hour day, and `GameTime.java:476` uses minutes per day and update speed. At a 60-real-minute day, a world minute is about 2.5 real seconds at normal speed. This test did not directly capture the active day-length setting. A pre-eat item snapshot supplies a candidate protein amount for a verified complete consumption. Item absence alone cannot distinguish consumption from removal or replacement, and `IsoGameCharacter.java:5398-5479` shows portion adjustment, burnt scaling, and the full-use path. A restricted full-portion candidate would corroborate the completed action and immediate player protein gain and use the adjusted pre-eat amount as an upper bound, accounting for clamping in `Nutrition.java:258-266`. This is a proposal and remains outside FE-012's initial supported scope.

**Changed files and next steps.** Updated `TODO.md`, `HANDOFF.md`, and this record. Reset `proteinCapacityTrace` in the diagnostic configuration, leaving all switches off. No gameplay code or balance defaults changed. Runtime stacking is complete for this case. Safe SP persistence and full-portion attribution remain open. Expanding the latter or changing shared defaults requires human approval. On returning to the game, restart the client to load the reset.

## Implementation backlog reconciliation

**Milestone.** Reconciled the active TODOs and limitations against the existing test records after the salami run. The previous backlog carried pre-FE-011 feasibility tasks alongside implementation work and repeated checks that already had case-specific results. The next milestones now name the feature to build, the evidence to reuse, and the validation needed for that feature.

| Area | Evidence to carry forward | Implementation and remaining validation |
| --- | --- | --- |
| Ordinary full portions | [SP nutrition observation](#milestone-4-sp-nutrition-observation-2026-11-26) and [hosted MP nutrition observation](#milestone-4-hosted-mp-nutrition-observation-2026-11-26) captured one beef jerky quarter, half and remainder sequence each. For each remainder the immediate player nutrition gains, including protein, matched the finite pre-removal values, while post-removal item values were non-finite. [Dedicated removal](#dedicated-food-observation-and-test-item-helper) independently confirmed post-removal values were unusable for that case. | The first adapter explicitly rejects full requests and requires the item to survive. FE-013 now approves the ordinary full-portion path for disposable SP. Use pre-eat protein as an upper bound, corroborate against the immediate player gain, account for burnt scaling and clamping, and keep the once-per-action check. Item absence by itself is ambiguous and the vanilla Lua wrapper discards the inner `Eat` result. Validate the actual grant on a fresh whole item and a final remainder, with one partial regression. The dedicated validation policy remains separate. |
| Save and reload | [SP main-menu reload](#sp-preflight-observation) and [full process restart](#sp-process-restart-persistence-observation) advanced the same diagnostic mod-data counter from 1 to 2 to 3. The [dedicated restart](#combined-dedicated-server-diagnostic-results) preserved a synthetic deadline, and a [separate disconnect run](#dedicated-server-synthetic-offline-expiry-observation) observed its deadline pass as the world advanced. The [salami trace](#salami-duration-stacking-and-reload-observation) demonstrated actual stacking and the human reported losing the effect on reload. | Use the same player mod-data storage proven by `Feasibility.lua`'s SP diagnostic record. Store a separate versioned deadline and reapply once only after the neutral scalar is verified. Skip unsafe or expired cases. Test the actual mod while leaving with time remaining, after reload, and after expiry. The evidence supports this implementation without repeating the counter test. It does not establish how the native scalar is reconstructed or what value was at serialization. Reopen low-level save research only if a concrete baseline or reload failure needs attribution. |
| Capacity and MP | [Dedicated capacity observation](#dedicated-server-capacity-diagnostic-observation) showed server mutation, client effective-capacity propagation, and restoration in one uninterrupted run. Dedicated ordinary partial consumption and selected recipes and fluids have their own observations. | Use these cases to construct a restricted MP slice after the SP work. Prove ownership, ordinary food attribution, isolation, and the real effect lifecycle. Broader action and food coverage remain release work. |

**Changed files and verification.** Updated `TODO.md`, `HANDOFF.md`, and `TECHNICAL.md`. Reviewed existing SP, hosted, and dedicated evidence and the current gameplay adapter and diagnostic storage code. This was a documentation and evidence review with no new game test. Historical observations remain in their original sections.

**Decisions and next steps.** SP persistence is already an approved milestone and is first in the implementation queue. The human subsequently approved ordinary full portions as FE-013. Shared Sandbox defaults remain a separate balance decision. Presentation and the smallest dedicated path follow. FE-007 continues to gate production.

## Full-portion approval and evidence handoff

**Milestone.** Recorded FE-013 approval and synchronized the decision register, design, handoff, technical evidence, and active TODO. The approved scope is completed ordinary full consumption in disposable SP. Implementation and in-game verification are pending. The prior single-player and hosted-remnant observations provide the starting evidence. See [the reconciliation](#implementation-backlog-reconciliation).

**Verification and next step.** Compared the five documents with the current adapter, which still skips full requests. No new game test was run during this documentation update. The [evidence handoff](HANDOFF.md#evidence-handoff) now ties each finding to the active task it enables and records the reason if a completed check needs to reopen. The active queue keeps SP reload first and FE-013 next. Balance tuning and any mandatory presentation dependency remain separate decisions.

## Experimental SP deadline persistence

**Milestone.** Implemented the approved SP reload path for FE-009 and FE-012. The adapter writes a versioned deadline and active multiplier in the player's `FoodEffects_ProteinCapacity` mod-data entry on grants and extensions. On game start it reapplies once for the remaining time when the record is valid and the observed vanilla scalar is 1. An invalid, expired, or unsupported record produces no scalar write. The saved strength is used so a Sandbox tuning change does not change the magnitude of an existing effect. When the active effect ends, its entry is cleared and the baseline is restored only if the adapter still owns the live value. The trace exposes the pre-write baseline and saved deadline.

**Evidence.** Reused the mod-data path from [the completed SP restart test](#sp-process-restart-persistence-observation). Installed Build 42.22.2 `IngameState.java:849` fires `OnGameStart`. `LuaManager.java:3450-3453,3648-3651` exposes the local player count and slots. `IsoObject.java:1139-1151` provides `getModData` and `hasModData`, and `IsoMovingObject.java:680-718` loads and saves the table. `IsoPlayer.java:7259-7264` provides the capacity scalar accessor used for the pre-write check. The fact that the startup hook fires does not prove the effective capacity or scalar have settled at that point in a live reload.

**Changed files and verification.** Updated `ProteinEffect.lua`, the SP adapter, the diagnostic trace and temporary `Config.lua` switch, `tests/protein_capacity.lua`, and the project status documentation. The installed Build 42 Kahlua runtime passed mocked assertions for deadline and multiplier persistence, simulated reload with only player mod-data, duplicate startup, disabled options, unsupported scalar, missing or malformed records, expiry restoration, and reload after expiry. No live client or dedicated server was launched in this iteration.

**Open item and next test.** Run one disposable SP round with both mods and Experimental Protein Capacity enabled. Start with a neutral character, eat one quarter of salami with the longer Sandbox test values, quit and reload while active, verify restoration at expiry, then reload once more. The trace logs a read-only baseline before any write, even if the record is missing or expired. Independent static review confirmed the startup and scalar guard sources and identified that a local player added after `OnGameStart` will miss the restore check. The current milestone covers the primary local character. A live reload result is needed to close the SP persistence TODO. Reset the trace after capture. FE-013 full-portion implementation is next. No new approval is required for the reload test.

## Ordinary full portions and salami reload retry

**Milestone and evidence.** The human reported no visible bonus on the first SP reload test attempt. The local console and latest client trace agree that the diagnostic listener started, the initial scalar was 1 with no saved record, and a `Base.Salami` quarter completed but was skipped with `item-or-player-no-longer-present`. The old check grouped item absence and player or inventory changes, so the trace does not establish the exact removal cause. An already partially eaten item can be finished by a quarter selection. No effect grant was recorded, so this run did not exercise active effect persistence.

**Implementation.** FE-013 now accepts ordinarily completed full portions and partial inputs that are expected to consume the remainder. The adapter uses `IsoGameCharacter.java:5402-5418` to account for vanilla's base-hunger fraction adjustment and final one-hunger cutoff. Independent static review identified a Java float versus Lua double boundary case. Near the cutoff the adapter requires extra margin before granting for a disappearing item. The full path requires the same player and inventory, expected full consumption, item absence from the original inventory, and an immediate positive protein gain. It uses the smaller of that gain and the finite pre-eat protein adjusted for burning. `IsoGameCharacter.java:5425-5436,5448-5460` and `Nutrition.java:258-266` supply the scaling, full-use and clamp evidence. Surviving portions still use measured item depletion. The diagnostic reports `consumption=full` or `consumption=partial` on qualifying actions.

**Changed files and verification.** Updated the SP adapter, diagnostic sink, regression tests, and release and status documentation. The installed Kahlua runtime passed mocked assertions for a fresh whole food, a final remainder, a quarter rounded to full, an ambiguous rounding boundary, an unexplained disappearance, duplicate processing, burnt food, clamped or zero gain, surviving partials, and the existing reload suite. No new live run occurred during the implementation.

**Next test and decisions.** The FE-013 scope is already approved. The SP reload and live full-portion TODOs remain open. Keep only the verified `proteinCapacityTrace` switch enabled for one combined retry. Restart the client with both mods enabled for the disposable save, and choose Eat > Full on a fresh ordinary item. Confirm capacity increases before quitting so the reload has an active record to restore. Check the saved deadline, expiry, and neutral capacity afterward. Reset the switch after the capture. Keep raw logs private.

## Single-player test item menu

**Milestone.** Added an opt-in SP world context-menu item under FoodEffects diagnostics to spawn one configured item in the selected living local character's main inventory. The callback checks the same occupied slot at click time and refuses multiplayer. It validates the full type through the script manager, adds the item locally without a command, and records success or failure. The installed `media/lua/client/DebugUIs/DebugContextMenu.lua:706` demonstrates local inventory insertion, `ScriptManager.java:1325-1329` declares `FindItem`, and `media/scripts/generated/items/food.txt:9349` defines `Base.Salami`. The existing MP fixture uses its separate configuration.

**Changed files and verification.** Updated the diagnostic client menu and configuration, `TODO.md`, `HANDOFF.md`, `CHANGELOG.md`, and this record. The installed Kahlua runtime passed menu mocks for success, disabled configuration, stale or dead player, client and server rejection, malformed and unknown item types, and inventory failure. No live client was launched. The two temporary switches supply the salami and capture reload evidence in the existing disposable test. Reset both after capture. No gameplay approval is required for this fixture.

**Related boundary finding.** Independent review of FE-013 used float32 arithmetic from `IsoGameCharacter.java:5402-5418` and the `Painauchocolat` definition in `media/scripts/generated/items/food.txt:2328-2342`. Two quarter requests can put the second bite just inside vanilla's full threshold while the current conservative Lua margin classifies it as uncertain. FE-013 has a separate rounding TODO. The fresh whole-salami reload fixture avoids that boundary case.

## Whole-salami reload result and full-portion rounding

**Live result.** The human reported the disposable SP test worked as expected. The console and latest client trace agree that the menu added one `Base.Salami`, **Eat > Full** attributed 22 g of protein and granted 60 world minutes, and the capacity scalar immediately before reload reapplication was 1. The effect resumed exactly once with the original world-hour deadline `4.80743027` and approximately 59.86 minutes remaining. The trace recorded restoration on expiry. It ends there, so a separate post-expiry reload is covered by the mock suite and remains a live regression check. This closes live whole-food, active-reload, and expiry verification for the tested save.

**Next implementation step completed.** Replaced the conservative Lua margin with the engine's float rounding at FE-013's hunger cutoff. The installed `IsoGameCharacter.java:5402-5415` uses float arithmetic for the requested fraction, hunger adjustment, and strict comparison to `-0.01f`. `LuaManager.java:1839` exposes `PZMath`, `KahluaNumberConverter.java:50-65,119` converts the float arguments and result, and `PZMath.java:117-119` implements the three-argument float `lerp`. Equal endpoints preserve the value after float conversion. Installed `media/lua/client/ISUI/ISUIElement.lua:917-920` uses the same Lua-exposed overload. The other FE-013 checks still apply after conversion.

**Changed files and verification.** Updated the SP adapter, regression tests, release and status documents, and reset `proteinCapacityTrace` and `spawnSinglePlayerTestItem`. Independent float32 calculations and the installed Kahlua runtime with mocked game objects passed the exact −1 hunger cutoff, the second quarter of a pain au chocolat that rounds to full, and the existing persistence and diagnostic tests. The live salami run predates the rounding correction. Live validation of the boundary and a post-expiry reload can share the presentation test. The next implementation task is the SP effect display. No new gameplay decision is required for the rounding correction.

## Live SP effect panel

**Milestone.** Implemented FE-014 using the countdown panel fallback. A small display centered at the top of each active local viewport shows the translated effect title and a minutes-and-seconds countdown in world time. It reads the active deadline from the SP gameplay adapter, so extensions and successfully resumed effects use the authoritative local deadline. The panel clears when the effect is no longer active, time reaches the deadline, or the player leaves the slot or dies. UI attaches only to a living local player with a fitting viewport. It requests mouse pass-through. The game resets Lua and initializes UI on world exit (`IngameState.java:1031-1040`).

**Evidence and dependency.** The implementation follows the [diagnostic panel](#focused-first-slice-feasibility-review) and uses installed `ISPanel.lua`, `ISUIElement.lua:1365-1379,1837-1843`, `ISOvenUI.lua:206-210` for local viewport coordinates, and `IngameState.java:1379` for the tick callback. The checked Steam library still had no installed Moodle Framework Workshop item. The experimental panel uses vanilla UI surfaces. Mandatory framework adoption remains a separate decision.

**Changed files and verification.** Added the client panel, English UI strings, and a display test. The gameplay adapter exposes the current deadline without returning its mutable state. The installed Build 42 Kahlua runtime ran the gameplay and display suites with mocked game objects. Checks include SP-only loading, no panel before an effect, countdown and stacking, per-viewport placement, small viewport removal, death, expired status, and resumed remaining time. Real rendering, mouse pass-through, and actual viewport behavior remain open. No game session was launched.

**Open item and next test.** The installed diagnostic configuration temporarily enables only the SP fixture and capacity trace. Restart the client with both mods enabled in the disposable save. Spawn one pain au chocolat and eat two quarters promptly using the longer tested Sandbox settings. The countdown should appear and extend, with `consumption=full` for the second bite when vanilla consumes the remainder. Reload while active to check the same countdown resumes. After expiry the panel should disappear and stay clear on a second reload. This combines the panel acceptance test with the two remaining SP regression checks. Reset the two switches and restore the salami fixture afterward. No new approval is required for this test.

## Moodle Framework presentation priority

**Milestone and findings.** The human clarified that Moodle Framework is the preferred display for FE-014. The standalone panel is the fallback. The registered Steam library inventory had two accessible libraries and two inaccessible paths. Neither accessible library had Workshop item `3396446795` installed or downloading. The available Project Zomboid Workshop manifest did not list the item. No Moodle Framework directory was found in the local mods folder. A primary-source search did not locate an authoritative downloadable source repository for this release.

**API and evidence.** The [Build 42 Workshop listing](https://steamcommunity.com/sharedfiles/filedetails/?id=3396446795) documents registering through `MF_ISMoodle` and updating a player slot through `MF.getMoodle` and `setValue`. The listed optional tooltip method and thresholds come from an [author discussion labeled Build 41](https://steamcommunity.com/workshop/filedetails/discussion/2859296947/3380536561724844838/). Build 42.22.2 behavior of the countdown tooltip is unverified. The public listing returned availability and compatibility banners in the fetch; the result does not establish what is available to the signed-in Steam client.

**Changed files, verification, and next step.** Updated the decision, design, handoff, TODO, and this technical record. Reset the unused temporary diagnostic switches and the salami fixture. This was a local availability and published API check. The active FE-014 item remains blocked on lawful acquisition of the Build 42 Workshop module. Once Steam has installed it, inspect the actual module and wire the client adapter to the existing deadline before setting up the combined in-game check. The framework is preferred for the experiment, and a mandatory release dependency remains an approval decision.

## Build 42 Moodle Framework integration

**Milestone and installed evidence.** Steam installed Workshop item `3396446795`. Its `common/mod.info` declares Moodle Framework 2.8 and the item includes versioned `42.0`, `42.13`, and `42.20` directories. Installed game `ZomboidFileSystem.java:454-467` selects the highest compatible directory. For Build 42.22.2 the relevant implementation is `42.20/media/lua/client/MF_ISMoodle.lua`. Lines 25-49 allocate and resolve moodles by player slot. Lines 83-134 cover visibility and level selection, lines 185-189 and 229-242 support dynamic descriptions, and lines 428-439 confirm icon fallback to the root UI texture. The user's [Build 42 Workshop discussion](https://steamcommunity.com/workshop/filedetails/discussion/3396446795/585056462065189470/) also describes JSON translations and icon layout. Mod detection uses the activated ID list exposed by `LuaManager.java:6027-6030`.

**Implementation.** Added a client-only optional FE-014 adapter, English `Moodles.json`, and an original transparent 30 × 30 icon for **Protein capacity**. The adapter uses the current FoodEffects deadline and updates the positive moodle's hover description as time changes. The displayed level stays fixed while active. It returns to neutral on expiry. Each local slot uses its own moodle. The standalone panel supplies an active countdown when the dependency is missing, its player moodle is unavailable, or its update cannot establish the expected positive level. Independent review identified that the installed framework silently ignores value updates on suspended objects, so the adapter reads back the sign and level before suppressing the panel. Errors from the framework's separate engine callbacks still require live verification. Installed third-party files were used read-only. The release dependency remains optional.

**Verification and next step.** The installed Build 42 Kahlua runtime passed the gameplay and presentation suites. A separate mock-world run executed the unchanged installed framework Lua and verified registration, the icon path, positive level, tooltip updates, slot isolation, neutral removal, and object recreation on player load. No real game window was launched. Live rendering, the hover tooltip, and appearance alongside vanilla moodles remain open. The diagnostics fixture and trace are enabled for one disposable SP run. Restart the client, activate Moodle Framework, FoodEffects, and FoodEffectsDiagnostics, then use two quarter portions of pain au chocolat with the longer test settings. Check the moodle and hover countdown through stacking, reload and expiry. Reset the diagnostic switches and fixture afterward.

## SP presentation live test configuration

**Milestone and findings.** The human reported that the earlier test displayed the top-center panel and that a new game produced no effect. The earlier Sandbox save's `mods.txt` lists FoodEffects and FoodEffectsDiagnostics but omits Moodle Framework. Its `map_sand.bin` has the experimental switch enabled, rate 10, and cap 60. The most recently written save is in Apocalypse mode. It lists all three mods and has the FoodEffects experimental switch disabled, rate 1, and cap 15. The latest client log confirms Moodle Framework and both FoodEffects mods loaded and the pastry was added. It contains no capacity grant, consistent with the newer save's disabled setting. The test did not establish moodle rendering with both prerequisites active.

**Evidence and verification.** Read the two saved mod lists and parsed the FoodEffects keys from the two most recent `map_sand.bin` files using the installed format in `SandboxOptions.java:451-485` and `GameWindow.java:1274-1305`. `ActiveModsFile.java:44-47` writes the saved mod IDs. Vanilla `media/lua/client/OptionScreens/LoadGameScreen.lua:178-183,322-331` provides the per-save mod selector. Verified the linked diagnostics config hash and that only the pastry fixture and capacity trace are enabled. No save, game file, or code was edited during the review. Raw logs and save identifiers stay local.

**Changed files and next step.** Updated `TODO.md`, `HANDOFF.md`, and this record. Reuse the earlier disposable Sandbox save that already has the experimental switch and longer duration settings. Enable Moodle Framework through its per-save selector and reload that save. Add and eat the pastry, then look for the capacity icon and hover countdown. If all three mods and the experimental switch are active in the same save and the panel still falls back, inspect that run for an actual framework integration failure. The live FE-014 item remains open and no new gameplay approval is needed.

## Moodle rendering and default-on approval

**Live findings.** The human confirmed the moodle worked and supplied a Build 42.22.2 screenshot showing the **Protein capacity** backpack icon in the moodle column, a hover countdown of `51:20` in-game time left, and carrying capacity 15. The console and latest client log agree the pastry fixture added one item, **Eat > Half** granted 34.5 world minutes from 3.45 g, and **Eat > Full** on the remainder extended the effect from about 31.96 to 60 world minutes. The trace records scalar restoration at expiry. There was no separate image or trace of visual removal or a reload in this run. The second action had requested fraction 1, so the small partial request rounded to full remains an in-game regression check.

**Approved change.** FE-015 sets `FoodEffects.ExperimentalProteinCapacity` to `true` by default. The engine's custom boolean registration reads the configured default, and `SandboxOptions.java:467-485` applies any stored option value on load. The existing multiplier, duration options and SP scope still govern the experiment. Earlier saved values remain authoritative. The backpack graphic is an original 30 × 30 transparent PNG made for FoodEffects. Moodle Framework supplies the surrounding moodle frame.

**Changed files, verification, and next work.** Updated the Sandbox descriptor, both mod metadata files, project decisions and status documents, and the working agreement's exception reference. Reset the two diagnostic switches and the fixture to salami. Verified the configured defaults and reset on disk. No save files were edited or new game sessions started. Live icon and tooltip acceptance is complete. The smallest dedicated multiplayer path is next, with the remaining SP checks retained in `TODO.md`.

## Dedicated partial food attribution review

**Milestone.** Reviewed the next `TODO.md` item against Build 42.22.2 source and two archived disposable dedicated-server runs. The question was whether one ordinary partial bite supplies both a measurable server-side change and an identity suitable for deduplication.

**Verified runtime evidence.** The November 26 dedicated consumption run and the November 27 combined dedicated-server run each show one top-level `ISEatFoodAction.complete` before/after pair for a fresh quarter bite. In both cases the same item stayed in the player's main inventory, its protein fell from 33 g to 24.75 g, the player gained about 8.25 g of protein, and item hunger moved from about −0.20 to −0.15. Cancellations went through `serverStop` with nested `eat` calls. A full bite in the earlier run removed the item and left non-finite item readings. Those cases fall outside the proposed partial completion path. The observation numbers in `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Consumption.lua:15,79-126` are process-local labels for Lua action tables. Raw server logs remain local.

**Verified source evidence.** Vanilla `media/lua/shared/TimedActions/ISEatFoodAction.lua:23-34,141-175,294-302` implements inventory validation, cancellation, completion, and constructor inputs as separate operations. The inspected server scheduling path, `zombie/core/ActionManager.java:74-111` and `zombie/core/NetTimedAction.java:120-137`, calls Lua `complete` without calling the Lua action's `isValid` there. Vanilla completion returns true after calling `Eat` irrespective of the inner result. `ItemContainer.java:628-630` provides a direct inventory membership check. `LuaManager.java:3855-3863` and `GameServer.java:3320-3335` expose membership in the server player list through `getOnlinePlayers()`. `NetTimedAction.java:145-170` reconstructs a fresh Lua table from incoming arguments. `Action.java:19-23,40-49,62-69` uses a wrapping byte ID with no public ID accessor in the inspected action classes. A Lua table guard can suppress repeat observation of that table. It provides no durable identity across reconstructed tables. The paired deltas verify a change in server state. They share the same nutrition source because `IsoGameCharacter.java:5425-5436,5458-5479` credits nutrition from the food before reducing its fields. `zombie/network/packets/ItemStatsPacket.java:525-539` shows that item synchronization can write protein into that food state, so provenance remains open.

**Proposed first experiment and stop conditions.** With human approval, add a separate default-off dedicated-server experiment for a disposable server and characters. Observe completion on the server and require a live player, the same ordinary food in that player's main inventory before and after, a finite fraction strictly between zero and one, an increase in item hunger toward zero, a decrease in item protein and an increase in player protein. Bound the credit by the smaller corroborated protein delta, accounting for vanilla scaling. Observe each server action object once. In a mocked check, repeat the same observation and confirm there is one grant. In one uninterrupted dedicated run, have one client complete two bites of the same item and cancel another eat action. Select existing Sandbox values that keep the expected two grants below the cap. Confirm activation, one extension, no grant from cancellation, and expiry restoration from a neutral baseline. A second client should observe their own unchanged capacity throughout. Require readback on application and restoration, stop on ambiguous ownership or failed restoration, and retire the disposable save after such a failure. Reconnect, server restart, and expanded food paths follow only after the uninterrupted run passes. A repeat of the archived single-client bite would leave the two-client and transaction-identity questions open.

**Changed files and verification.** Updated `TECHNICAL.md`, `TODO.md`, and `HANDOFF.md`. Reviewed the installed Lua, local decompiled Java, archived log fields, and independent source review. No new game session ran. The experiment, its runtime isolation, and its restoration behavior remain unverified.

**Decision required.** FE-012 and FE-015 cover the current SP experiment. Approve the separate default-off dedicated experiment under FE-011 before adding multiplayer capacity writes. FE-007 continues to require evidence of production authority, including nutrition provenance and how duplicate reconstructed actions are handled.

## Interrupted ordinary bites in single-player

**Milestone and decision.** FE-016 extends the SP experiment to attributable consumption from interrupted eating. A cancellation earns time for the protein actually consumed. A cancellation with no verified gain earns no time. The completed and interrupted paths share the same per-action observation guard.

**Source evidence and implementation.** In installed Build 42.22.2 `media/lua/shared/TimedActions/ISEatFoodAction.lua:126-153`, SP `stop` delegates to `serverStop`, which conditionally calls `eat` with action progress. At lines 193-199, `eat` multiplies the requested portion by progress, treating progress above 0.95 as complete. The SP adapter observes the inner `eat` call and preserves vanilla's original arguments. It uses the effective fraction for the existing full-remainder check. Immediate food and player snapshots determine the grant. Progress by itself is insufficient. The trace includes the observed boundary.

**Changed files and verification.** Updated the SP adapter, the opt-in capacity trace, `tests/protein_capacity.lua`, and the project decision, design, changelog, TODO and handoff. The installed game's Kahlua compiler and interpreter passed mocked gameplay and presentation suites. New assertions cover a cancelled partial bite, repeated observations including a later completion on the same object, stacking from a separate action, zero gain, a vanilla stop that skips eating, and a high-progress cancellation that consumes the remainder. No new in-game run was performed.

**Next steps and decisions required.** Confirm a positive-progress cancellation and a no-consumption cancellation in the next disposable SP regression. The proposed dedicated experiment still requires approval. Its cancellation acceptance should follow the same consumption rule once the server path can reliably attribute a cancellation, replacing the earlier blanket no-grant proposal for interruptions.

## November 30 single-player regression

**Milestone and evidence.** The human reports that partial eating, full eating, reload, and interrupted eating all appeared to work in a live SP run. The report establishes a smoke-test result for those four paths. It did not specify the food, progress, measured protein or duration, reload boundary, or which presentation was observed.

**Scope and remaining checks.** Live single-grant and no-consumption cancellation behavior, the rounded remainder, moodle lifecycle, and reload after expiry remain open. `FoodEffects/42/media/lua/client/FoodEffects_ProteinCapacity.lua:2` returns immediately in multiplayer. The current standalone build therefore has no MP capacity effect to exercise.

**Changed files and next steps.** Updated `TODO.md`, `HANDOFF.md`, and this record. This milestone records the human's observation and a static check of the mode guard. The dedicated experiment still requires a separate default-off implementation and approval under FE-011.

## Shared protein capacity and server experiment

**Milestone and decision.** FE-017 approves developing multiplayer parity and makes enabled-by-default gameplay with Sandbox tuning and opt-out the policy for implemented effects. The existing protein capacity enable default is true. The separate `FoodEffects.DedicatedProteinCapacityExperiment` option defaults false while the server implementation is being validated under FE-011. An existing saved opt-out remains authoritative. The calorie and fatigue example supplied the policy for future effects. Its nutrient mapping and gameplay remain open.

**Implementation and evidence.** The shared `FoodEffects/ProteinCapacityRuntime.lua` applies the same ordinary-food checks, per-action guard, duration calculation, and scalar ownership checks to SP and the server. The server checks the exact live player object before and after the bite and requires usable player mod-data before granting a new effect. It retains the existing versioned absolute world deadline and saved strength. A returning neutral player can resume a valid unexpired record. The client requests read-only display state with a per-character request token. The server resolves the request's player from the engine callback, ignores client-provided target and effect data, and sends capacity state to that player's connection. The client filters by local character, online ID, and server revision. It retries the initial request and clears display on disconnect. The same display code uses Moodle Framework when available, with the panel fallback.

**Source references and limitations.** Installed Build 42.22.2 `LuaManager.java:3486,3855-3863,7190-7221` exposes online players and Lua commands. Prior dedicated observers verified `OnTick` and effective capacity propagation. `GameServer.java:3308-3317` targets the player's connection. The reused client command packet is reliable without ordered delivery in `PacketTypes.java:491` and `RakNetPeerInterface.java:44-48`. `ConnectCoopPacket.java:91-102` can reuse online IDs on replacement. The request handshake and revisions address those conditions in mocks. `GameServer.java:2852-2858` saves before removing the disconnecting player, so the subsequent tick's scalar restoration cannot be treated as a pre-save cleanup. Direct serialization of the scalar was absent in previously inspected methods. Real reconnect, restart, hosted mode, native transport, and safe removal remain unverified. If an offline record exists when a server is restarted with the effect disabled, the adapter leaves it dormant and can resume it after re-enabling within its absolute deadline. Distinct reconstructed action identity and food nutrition provenance remain open under FE-007.

**Changed files and verification.** Added shared runtime, server authority and MP client projection, adjusted the client display and Moodle adapter, and updated Sandbox definitions and both mod descriptors. The optional trace now loads in SP or on the server under `FoodEffectsDiagnostics`. Build 42 Kahlua compiled the Lua and passed both mocked suites. The cases include SP regressions, server test opt-in, two-player isolation, partial/full/interrupted bites, same-action repeats, missing mod-data, deadline preservation in simulated reconnect and restart, expiry and disable restoration, targeted state, retry, ordering, replacement identity, and invalid-clock clear. Independent review found transport and lifecycle limitations and the transport defects were corrected with regression checks. No game process, save, or server profile was changed or run.

**First live test and diagnostics.** The linked diagnostics build has only `proteinCapacityTrace` enabled for the pending disposable dedicated run. Load FoodEffects and FoodEffectsDiagnostics with the same mod version on the server and clients. Set `FoodEffects.DedicatedProteinCapacityExperiment = true` in that disposable server's Sandbox settings and keep the effect enabled. Restart the server and both clients. With two neutral test characters, have one eat a quarter portion of ordinary protein food and verify one grant, a countdown, and that the other character's capacity stays at baseline. Let the effect expire in the same session and confirm restoration. The focused trace records the actual attributed grams and deadline. If that passes, exercise full and cancelled bites, then reconnect and orderly restart separately. Reset the trace after capture. The SP spawn and MP fixture request toggles are independent and remain off.

## Dedicated test profile and food fixture

**Milestone and findings.** The human reported a no-Steam dedicated attempt with both FoodEffects mods, no capacity effect, and no diagnostic item-spawn menu. The two recent local dedicated logs each show both mods loading and the capacity trace reaching `outcome=listening`. Neither includes a grant or a skip from the capacity adapter. The matching server profile saved `ExperimentalProteinCapacity = true` and `DedicatedProteinCapacityExperiment = false`. The server path in `FoodEffects/42/media/lua/shared/FoodEffects/ProteinCapacityRuntime.lua` requires both. The independent MP fixture option `giveTestItems` was also false, which hides its world context entry in `FoodEffectsDiagnostics/42/media/lua/client/FoodEffectsDiagnostics_Client.lua:28-46`. Moodle Framework is optional and the client panel is the fallback when an active server deadline arrives.

**Changes and verification.** With approval and the server stopped, set `DedicatedProteinCapacityExperiment = true` in the active `Zomboid/Server/<profile>_SandboxVars.lua` and verified it on disk. No other profile values were edited. In the repository diagnostics config, retained the capacity trace and enabled `giveTestItems` using the existing three-item `Base.BeefJerky` fixture. The current switch set disables unrelated probes. The prior kit contained a bowl, tomato and lettuce. Installed Build 42 `GameServer.java:1448-1460` reads the server profile, writes the resolved configuration and publishes it to Lua. The missing effect is explained by the recorded configuration. The retry has yet to verify runtime behavior with both flags enabled.

**Next step.** Restart the server and connected clients to pick up the profile and linked mod configuration. Use the world context menu **FoodEffects diagnostics → Request configured test items**, then have one character eat a quarter portion while the other remains at baseline. Verify the countdown, exactly one server grant, and baseline restoration at expiry. Reset `proteinCapacityTrace` and `giveTestItems` and restore the previous diagnostic kit after the capture. The live multiplayer TODO remains open.

**Hosted smoke-test option.** Installed Build 42 `media/lua/client/OptionScreens/CoopOptionsScreen.lua:325-338,501-535` passes the selected server profile to the in-game Host launcher. `CoopMaster.java:77-118` launches the same `GameServer` class with `-coop`, the selected profile, and the client's Steam mode. The FoodEffects server entry checks `isServer()`, which exposes the GameServer flag in `LuaManager.java:3811-3814`. Host can therefore run the same adapter with both mods and the same FoodEffects Sandbox settings. A hosted smoke test can check the menu, countdown, and one player's expiry. Two-player isolation requires a second client, and standalone dedicated lifecycle remains a separate check. This is source verification of the launch path. No new game session ran.

## Hosted jerky bite without a capacity grant

**Milestone and findings.** The hosted Build 42 run loaded both FoodEffects mods with both Sandbox flags enabled. The server effect trace reached the player's initial baseline of 1 with no saved record. The client sent the test-item request, the server added and dispatched three beef jerky items, and the human confirmed receiving and eating some. The server logged no capacity grant or skip for that bite. The server also logged Moodle Framework as unavailable even though the profile requested it. That finding concerns the optional display dependency. The missing server grant occurred before display could be evaluated.

**Changes and source evidence.** Moved the server food-hook binding to `OnServerStarted` so it wraps the action methods after initialization. Installed `GameServer.java:1438-1463,1496` loads Lua and publishes Sandbox values before the event. The runtime now traces the bound setting state and entry into the bite callback, including whether the guard skips it. With the capacity trace enabled, `FoodEffectsDiagnostics/Consumption.lua` also records server-only vanilla food observations. Legacy bottle and fluid observations still require the separate consumption switch. The two traces distinguish a missing callback from a vanilla action failure or an attribution skip.

**Verification and next step.** The installed Kahlua runtime passed both mocked suites. Tests cover late action-class binding, disabled and duplicate callback traces, and installation of only the food observers for the focused trace. The exact cause of the original missed grant remains unverified. No new game process ran. Both Sandbox flags remain on in the disposable profile. Only the capacity trace and item fixture switches are on. Restart the game and its hosted server process, then complete one quarter bite and review the new trace before asking for broader tests. No gameplay decision is pending.

## Build 42.23 Mod Storage and hosted capacity

**Milestone and live findings.** On Build 42.23.0 in Host mode, the server bound the food hook with the test enabled. One completed quarter bite produced a matching 8.25 g protein gain and one grant of 8.25 world minutes. The successful grant implies the server scalar setter passed its readback check. The human saw the active effect and reported the inventory carry limit stayed the same. The hosted process began disconnecting about 11 real seconds after the grant. The log contains no effective-capacity or God Mode samples for that grant and no confirmed restoration. It establishes bite attribution and client display in this run. It leaves the effective-capacity discrepancy and expiry open.

**Storage compatibility.** Neither mod calls `getModStorage()` or the legacy Lua file readers or writers. Both mod IDs use only ASCII letters. FoodEffects keeps the versioned deadline and multiplier in the existing player mod-data entry through `player:getModData()`, separate from per-mod file storage. Installed Build 42.23 `ModStorage.java:43-49` resolves a folder only for file-storage callers. The current path needs no rename or migration. Existing-save behavior across the Build update still requires its own regression check. [The Indie Stone's 42.23.0 RC1 patch notes](https://theindiestone.com/forums/topic/103575-42230-rc1-patch-notes/)

**Capacity source check.** Installed Build 42.23 `BodyDamage.java:1733-1787,1811-1851` still calculates effective carry capacity from the vanilla values and scalar. Living multiplayer clients and God Mode bypass that body-damage update. The server timer in `NetworkPlayerManager.java:13,23-34` still schedules periodic damage sync. `PlayerDamagePacket.java:33-51` still sends and applies the effective integer, and installed `media/lua/client/ISUI/ISInventoryPage.lua:637` displays the client's effective capacity. Those inspected paths match the prior capacity mechanism. The missing change could be on the server before sync or on the client after sync. God Mode on the test character was unverified.

**Changed files, verification, and next step.** Added a read-only diagnostics sampler behind the existing `proteinCapacityTrace` switch. Server and client emit the carry scalar, effective capacity, and God Mode initially, on changes, and once after three seconds of stable readings. The client also reports the projected deadline. Installed 42.23 Kahlua passed both mocked suites, including independent scalar/effective changes, delayed samples, expiry projection, and client disconnect reset. No gameplay or save code changed for this milestone. With only the capacity and item-fixture diagnostics active, restart the game and hosted process, eat one quarter bite, and remain connected through expiry. Compare the samples to distinguish server calculation from display propagation before changing gameplay code. No new approval is needed for this read-only check.

## Build 42.23 hosted capacity and expiry verification

**Live findings.** In the Build 42.23.0 hosted run, God Mode was false in both traces. One quarter bite credited 8.25 g and 8.25 world minutes. The server scalar and effective carry limit rose from 1 and 12 to 1.25 and 15, then returned to 1 and 12 on expiry. The owning client's effective limit independently read 12, 15, then 12. Its local scalar stayed at 1, consistent with the packet carrying the calculated limit. The first client sample with the deadline still carried 12, and the sample 1.5 seconds later carried 15. The first sample after the deadline disappeared still carried 15, and the sample half a second later carried 12. These are observed sample intervals, with packet arrival bounded by the sampling cadence.

**Display evidence.** The logs confirm Moodle Framework loaded and the human reported seeing its moodle. The human also reported that the visible carry limit appeared unchanged. Installed `media/lua/client/ISUI/ISInventoryPage.lua:629-648` renders the character's effective limit as the denominator only for the main inventory. Backpack and other container tabs show their own capacity. No screenshot or selected tab was captured, so the cause of the visible discrepancy is unverified even though the client value changed.

**Changed files and remaining checks.** Updated the evidence, backlog, and handoff. Reset `proteinCapacityTrace` and `giveTestItems` and restored the earlier bowl, tomato, and lettuce kit. This milestone used existing live logs and source review. No gameplay or server profile changes were made. The hosted partial-grant capacity and expiry check is complete. Standalone dedicated isolation, full and interrupted bites, reconnect, restart, and removal remain open. If the main-inventory denominator still appears unchanged on a future active run, capture that tab and the moodle to investigate rendering separately.

**Hosted display rerun.** At the human's request, re-enabled the capacity trace and three-jerky fixture in the linked diagnostics config. The narrow question is whether the main inventory visibly reports the effective value already confirmed in the previous client trace. Use the same disposable hosted profile with all three mods, complete a quarter bite, and compare the denominator before the bite, a few seconds into the effect, and after expiry. If the result differs from the trace, a screenshot with the main inventory selected and the moodle active will identify the display being compared. Reset the two switches and restore the prior fixture after capture.

**Rerun result and next milestone.** The human confirmed the visible carry limit increased to 15. The matching server and client traces independently report 12 before the bite, 15 during the effect, and one server grant for 8.25 g. The rerun trace ends with the effect still active. The previous uninterrupted hosted run supplies the expiry and restoration evidence. The visible-limit check is complete. Reset the trace and fixture switches and restored the prior kit. The dedicated two-client check is next. One neutral character eats a quarter portion and sees exactly one grant, the countdown, and capacity restoration at expiry. The other character remains at their own baseline throughout. No gameplay or server-profile changes were made.

## Multiplayer test configuration between runs

FE-018 keeps the capacity trace and MP food fixture enabled for the current disposable test series. The linked shared configuration enables only `proteinCapacityTrace` and `giveTestItems`. The fixture supplies three packs of beef jerky and the SP spawn switch remains off. Copy this configuration with both mod folders to the server and clients and restart participating processes to load it. The two-client test remains open. Reset the switches and restore the earlier diagnostic kit when the series ends.

## Two-player hosted consumption and reconnect on Build 42.23

**Milestone and test conditions.** Reviewed the local Build 42.23.0 Host server trace, host client trace, and the human's report of both clients' timers and moodles. Both participants were sampled with God Mode false. The recent Host and client logs contain the test. The standalone dedicated console belongs to an earlier run. Independent raw logs from the guest client were unavailable.

**Consumption and isolation.** Nine server observations produced nine grants or extensions. The test covered quarters of about 8.25 g, whole portions of about 33 g, full remainders, and two interruptions that credited about 0.797 g and 1.661 g. While the host was active at capacity 15, the second player was at 12 until their own bite. During the overlap the host's deadline was 27.9415825 world hours and the second player's was extended to 28.5099311. The host's server and client capacity returned to 12 at the earlier expiry. The human observed independent timers on both clients. These are checks on the observed actions and characters. Broader transaction deduplication and provenance remain open.

**Reconnect and expiry.** The guest disconnected with 30.68 in-game minutes remaining. World time advanced 24.68 in-game minutes before they rejoined. The server reapplied the effect from the saved deadline with 6.00 in-game minutes left. It sampled capacity 15 after resume and logged expiry and restoration to 12 at the original deadline, about 22.6 real seconds after the resume event. The human's brief post-reconnect moodle is consistent with that expiry. The guest client removal timestamp was unavailable. A later full bite started another bonus before the test ended, with no subsequent startup captured.

**Changes and verification.** Updated the TODO, handoff, and this evidence record after reviewing action traces, per-player capacity and deadlines, and disconnect and reconnect timing. No gameplay, diagnostics settings, or server profiles changed. The hosted path is complete for this test scope, and the temporary probes stay enabled under FE-018. Standalone dedicated coverage and an active effect through orderly server restart remain open. No new approval is needed for those checks.

## Readiness for the next effect

The two-player hosted protein evidence is enough to begin designing a second effect while dedicated and restart checks continue. Reuse the ordinary-food observation boundary, world-time duration rules, and targeted countdown where the new effect needs them. Keep the second effect's actual stat behavior and limits subject to its own feasibility review and approval.

The calorie-to-tiredness example in FE-017 is a candidate. Build 42.23 `IsoGameCharacter.java:5436-5449` distinguishes vanilla's food-specific fatigue and endurance changes from calorie credit. Its awake update at lines 9319-9337 accumulates tiredness as `CharacterStat.FATIGUE` and uses endurance as an input. The multiplier getter at lines 12892-12897 reads the thermoregulator result. These paths establish the distinction between tiredness and stamina and support studying the awake accumulation rate. They leave a reversible, mod-owned fatigue rate and its multiplayer authority unverified. An immediate fatigue reduction is a separate design choice from slowing future accumulation.

The next decision is which effect to pursue and how it should feel. A focused feasibility pass should verify the relevant update and sync path before proposing a disposable experiment. This was local source review only. No new runtime test or gameplay change ran, and the dedicated protein TODO remains open.

## Carbohydrate resting recovery feasibility

**Milestone and decision.** The human selected the temporary carbohydrate recovery effect in FE-019. The initial question was whether Build 42.23 exposes a per-character recovery-rate control that works in SP and multiplayer. The approved behavior is faster stamina recovery while resting, with fixed strength and capped duration stacking. Identifying eligible rest and tuning the effect are still open.

**Installed Build 42.23 source.** `IsoPlayer.java:2171-2196,2374,2994-3018` calls vanilla endurance recovery in the server remote-player path and local SP path. `updateEndurance()` returns for a multiplayer client and uses its sitting recovery branch when either `isSitting()` or `isResting()` is true. `IsoGameCharacter.java:12274-12288` includes ground and furniture sitting in that check. Vanilla also has separate vehicle and immobile recovery paths. `IsoGameCharacter.java:4359-4419` computes `getRecoveryMod()` from Fitness, traits and nutrition. This is a computed value with no verified per-player setter. `Stats.java:76-88` exposes clamped current-resource changes. `Stats.java:163-165` returns false unconditionally from `isEnduranceRecharging()` in this build. Vanilla `media/lua/shared/TimedActions/ISRestAction.lua:41-65,71-85,100-135` observes endurance during rest. The local start sets the resting flag and the server start sets furniture state. Confirm how those paths appear in the server's actual posture samples.

**Multiplayer authority and candidate.** `NetworkPlayerManager.java:13-37` schedules its owning-client stat sync at a one-second interval. `NetworkPlayerAI.java:643-648` sends `PlayerStatsPacket` to a fully connected player, and `PlayerStatsPacket.java:31-55` sends and loads the full stats record. This supports a single authoritative SP or server recovery write as a candidate. The client can continue to receive the normal stat sync. A bounded supplement during confirmed rest could change the recoverable stamina resource without changing Fitness, nutrition, or global Sandbox recovery values. Before implementing it, confirm that server posture and endurance samples describe the same rest interval the client observes. If considering an increase proportional to observed recovery, account for unrelated endurance gains such as the food effects at `IsoGameCharacter.java:5436,5536`. `IsoGameCharacter.java:9285-9302` and the installed Lua hook dispatcher show that registering a `CalculateStats` callback bypasses vanilla stat updates, so that hook is unsuitable here.

**Changed files and verification.** Updated the decision, design, backlog, handoff and changelog. Added `FoodEffectsDiagnostics_EnduranceRecovery.lua` and the default-off `enduranceRecoveryTrace` switch. The observer captures the initial posture, posture transitions, and up to ten periodic resting samples per player object. It records endurance, fatigue, movement, God Mode and world time with process-local player labels. Installed Kahlua passed the two repository suites and a focused mock covering the disabled switch, sample interval, rest sample limit, exit and client disconnect reset. Independent source review verified the SP and server call paths and the sync candidate. No live session ran and no stats are changed by the probe. The existing protein fixture and trace settings remain enabled under FE-018.

**Next step and remaining decision.** Establish one measured vanilla recovery interval from a partially depleted stamina baseline, at normal game speed, first in disposable SP and then in Host. The read-only run can establish the rest predicate, time progression and client sync. It cannot prove that a mod write is safe or distinguish every other source of endurance changes. If the evidence supports a bounded supplement, review the rate model and setting values before enabling the experiment.

**Live capture setup.** Enabled only `enduranceRecoveryTrace` in `FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua`. The FE-018 protein trace and fixture are temporarily paused for this test. Verified the switches on disk and confirmed that the local mod junction points at the repository copy. Restart the Project Zomboid client and stop and relaunch the hosted server process. Use a disposable character at normal game speed with God Mode off. Once stamina is partially depleted, sit or use furniture Rest for about ten real seconds, then stand. Avoid food, drinks, and sleeping during the interval. Compare `experiment=endurance-recovery` entries in the SP client log and in both Host server and owning client logs. In Host, use the same posture and increasing endurance during the same interval as the acceptance check. No game process was started during setup. After collecting the results, disable the endurance trace and restore the protein switches when the FE-018 series resumes. The recovery method and tuning still require review and approval.

**Single-player result, December 1.** Build 42.23.0-RC1 client debug log lines 622–634, corroborated by `Zomboid/console.txt` lines 623–635, cover the two attempts identified by the tester. Both were awake with God Mode off. On the ground (`sitting=true`, `resting=false`), endurance rose from 0.70493 to 0.77289 over 8.03 real seconds in stationary samples, then reached 0.78016 at the first sample after standing. On the chair, the two recorded samples were 1.016 seconds apart. Endurance rose from 0.25261 to 0.26069 while `sitting=true` in both samples and `resting` changed from true to false. The sampler's ten-sample allowance is per player object. Ground sitting had already used it, so the chair run logged posture transitions only. This confirms an observed SP gain for both attempts, with a sustained trace for ground sitting. The chair samples are too short for a rate comparison or to establish how long the rest flag persisted.

**Hosted result, December 1.** The Build 42.23.0-RC1 Host server debug log lines 2149–2160 and owning client debug log lines 1545–1555 cover one chair Rest interval. Both recorded an awake player with God Mode off. Stationary seated samples rose from 0.75878 to 0.82393 over 7.30 real seconds on the server and from 0.74325 to 0.80965 over 8.02 real seconds on the client. These sample ranges overlap in world time. Both logged `sitting=true` during recovery and `sitting=false` after standing. The server recorded `resting=false` throughout, while the client recorded `resting=true` until standing. A server check that requires `isResting()` would miss this chair case. The observed gain on both sides is consistent with the vanilla stat sync identified above. The samples are asynchronous and cover one hosted character. Standalone dedicated behavior, other postures in MP, and propagation of a mod-written stamina increment remain unverified. Raw logs remain local.

**Completion and remaining decision.** Closed the vanilla observation check in `TODO.md` and added the recovery experiment design item. Updated `HANDOFF.md` and `CHANGELOG.md`, and reset `enduranceRecoveryTrace` in the shared diagnostics config. The protein trace and fixture stay off until the FE-018 series resumes. The reset loads on the next client and Host process start. The next review is whether to use an authoritative, bounded supplement during confirmed sitting in SP and on the server, and which strength, duration per gram, and cap values to approve. No gameplay code or save state was changed.

### Proposed carbohydrate recovery experiment

**Approval scope.** FE-019 establishes the gameplay direction. This proposal seeks FE-011 approval for a default-off, disposable SP and Host experiment. Enable the server option only in the disposable Host profile. Build 42.23 `LuaManager.java:3915–3917,7441–7443` exposes server state and a client-side `isCoopHost()` check. The test scope relies on explicit profile opt-in. FE-007 remains the production gate. Standalone dedicated validation follows the hosted experiment.

| Setting | Proposed default | Meaning |
|---|---:|---|
| Experimental carbohydrate recovery | Off | Explicitly enable it in a disposable save or Host profile. |
| Extra endurance per world hour | 0.50 | Flat added recovery on the normalized 0–1 endurance scale while eligible. |
| Duration per attributed gram | 1 world minute | A verified 5 g bite adds 5 in-game minutes. |
| Remaining duration cap | 15 world minutes | Additional bites extend the active deadline up to 15 minutes from the current world time. |

Proposed experimental bounds are 0.10–1.00 extra endurance per world hour, 0.10–5.00 world minutes per gram, and a 1–60 world minute duration cap. Invalid or missing settings disable the experiment for that session.

**Eligible rest.** Apply while the player is alive, awake, seated on the ground or on furniture, stationary, outside a vehicle, and out of God Mode. Require `isSitting()` because it was true on both sides of the hosted chair test. The server's `isResting()` was false throughout that interval. Require `isPlayerMoving()` to return false because posture samples during transitions showed sitting and moving at the same time. Build 42.23 `IsoGameCharacter.java:10378,12274–12288` exposes the vehicle getter and the combined sitting check. Unknown eligibility fails closed. Standing, sleeping, or leaving the seat stops the extra recovery. The deadline continues to run, including while disconnected when world time advances under FE-009.

**Recovery and persistence.** SP and the server own the write. Add a positive amount through `Stats:add(CharacterStat.ENDURANCE, amount)`, capped by the distance to full stamina. Build 42.23 `Stats.java:76–88` shows that `add` delegates to the clamped setter and reports whether the value changed. Vanilla `media/lua/shared/RadioCom/ISRadioInteractions.lua:25` uses `Stats:add` and `media/lua/shared/Foraging/forageSystem.lua:2204` uses the endurance setter. Compute the amount from elapsed world time between consecutive eligible observations of the same active character. Start sampling on entry and discard paused, reversed, invalid, or greater-than-one-world-minute intervals to prevent bursts after gaps. Drop the sampling baseline on exit, full stamina, reconnect, or reload. Keep the active rate and absolute deadline in a separate versioned player mod-data record. Resume only a valid unexpired record. Stop writes on expiry, disablement, death, or a stat access error. A false return can indicate a rounded or clamped no-op. Disable the experiment and restart participating processes to abort a disposable run. Previously gained stamina is ordinary, saveable resource state (`IsoGameCharacter.java:4950,5075`) and remains available to spend normally. At the world speed in the observed Host samples, 0.50 per world hour would add about 0.0022 endurance per real second, about 25% of the measured baseline for that character. The supplement is flat and its relative effect varies with vanilla recovery conditions.

**Attribution.** Use the same vanilla ordinary-food observation boundary and portion rules as `FoodEffects/42/media/lua/shared/FoodEffects/ProteinCapacityRuntime.lua:176–260`, with item and player carbohydrate getters. Evaluate carbohydrates independently so a qualifying bite with zero protein can still grant time. Credit a surviving partial portion from the item decrease, corroborated and bounded by the immediate player gain. Require the expected vanilla full-consumption result and a positive player gain for a removed item, with the scaled pre-bite nutrients as the upper bound. Apply the vanilla burnt-food factor from `IsoGameCharacter.java:5441–5451` and include verified portions from interrupted bites. Preserve one original action call and one grant per observed action for each qualifying effect. Store the rate on activation and extend only the deadline on later grants. Dynamic food provenance and deduplication across distinct reconstructed actions remain FE-007 concerns.

**Acceptance and stopping conditions.** Before live use, mock partially and fully consumed food, interrupted and zero-progress cases, duplicate observations, capped stacking, invalid settings and records, posture and lifecycle transitions, full stamina, clock gaps, and a failed stat read or write. In disposable SP and then Host, compare matched seated intervals with the bonus enabled and disabled, observe the deadline across two bites and expiry, and check that bonus writes stop on standing and at expiry. In Host verify that the server applies the increase and the owning client sees it through vanilla synchronization. Use a reload or reconnect with time remaining to check the saved deadline. Stop if a write occurs outside eligible rest, an increment exceeds its bound, the bonus continues after expiry, or the Host client repeatedly fails to see the server gain. Review the result before widening coverage.

**Proposal handoff.** Updated the design, technical record, backlog and handoff. Independently reviewed the local Build 42.23 source, the ordinary-food adapter and the recorded SP and Host samples. This phase ran no game or implementation tests. Write behavior in the proposed loop, authoritative propagation of the bonus, and balance remain unverified. Approval is needed for eligibility, the write method, and the trial settings before implementation.

### Carbohydrate recovery experiment implementation

**Milestone.** FE-020 records approval for the bounded, default-off disposable SP and Host experiment. `CarbohydrateRecovery.lua` owns the separate versioned deadline and fixed activation rate. `ProteinCapacityRuntime.lua` now observes both nutrients at the same ordinary-food boundary and calls vanilla once. Invalid or nonpositive evidence for one nutrient leaves qualifying evidence for the other usable. The Sandbox descriptor and English translation expose the four carb settings. The diagnostics sampler resets its periodic allowance after leaving rest and can also log the authority's grant, recovery start, first write, pause, resume, and expiry.

**Failure behavior and persistence.** A failed stat operation stops that player's bonus and blocks further grants on the same connected player object. An unexpected recovery runtime error disables carbohydrate recovery in that process. The shared entry point contains that failure so the protein path and vanilla action result can continue. Disabling an active effect clears its loaded deadline. A saved record first encountered while the experiment is disabled stays dormant and may resume if re-enabled before the original deadline. Unsupported record versions remain untouched. Disconnect and reload reset elapsed seating time. Vanilla retains already recovered current endurance.

**Verification.** The installed Build 42 Kahlua compiler loaded the mod Lua and both repository mock suites passed. The ordinary-food suite adds carbohydrate-only attribution, partial and full bites, duplicate observation, burnt interrupted and zero-progress bites, capped stacking with rate locked at activation, standing and moving guards, skipped long intervals, full-stamina cap, reload, expiry, stat-write failure, two server players, reconnect, disablement, death cleanup, dormant and future-version records, and rejection of client-side grants. Independent static review identified failure isolation and saved-record edge cases that were addressed before handoff. Live Sandbox rendering, actual SP recovery, Host replication of a mod write, and standalone dedicated behavior remain unverified.

**Default-on follow-up.** FE-021 changes the effect default to on. Explicitly saved opt-outs continue to use their saved value under the `SandboxOptions.java:467–485` loading path. The new **Server Carbohydrate Recovery Test** option defaults off and applies only on the server. The mocks exercise a server bite with the test switch absent, a successful grant after opt-in, disablement through the server switch, and an effect opt-out with the server switch on. The gameplay defaults and the server test default were checked in the Sandbox descriptor. No game process ran for this follow-up.

**Live checks.** `enduranceRecoveryTrace` is the only diagnostic enabled. Start or restart the Project Zomboid client and the Host server process so both load the same mod copy. With FoodEffects and FoodEffects Diagnostics active, use the effect default in a new disposable SP save. For the disposable Host profile, enable **Server Carbohydrate Recovery Test**. At normal speed with God Mode off, capture a stationary chair interval before eating, stand, then eat a quarter portion of ordinary fresh bread and repeat the chair interval at a similar starting endurance. In Build 42.23 `media/scripts/generated/items/food.txt:2102–2121` defines bread with 99 g of carbohydrates. A fresh quarter can reach the 15-minute cap. Stand again and let the world clock reach expiry. Compare `experiment=endurance-recovery` samples and `experiment=carbohydrate-recovery` events. For the stacking and reload checks, use smaller verified portions that leave room below the cap. In Host, compare the authority's trace with the owning client's endurance samples. Reset the probe after the capture. FE-007 remains open for production.

#### Single-player carbohydrate effect and test fixture

**SP result, December 1.** Build 42.23.0-RC1 client debug log lines 629–644 in the copy after the Host test, corroborated by the original `Zomboid/console.txt` capture at lines 622–637, record three attributed amounts of about 19.39 g. Each grant set the deadline exactly 15 world minutes ahead. The second and third grants advanced the active deadline at the cap. The probe logged a successful first supplemental write of 0.00003719 endurance. That matches 0.50 endurance per world hour multiplied by the elapsed world time since recovery started. The seated, stationary trace rose from 0.27672 to 0.36147 over about nine real seconds with God Mode off. This interval contains both vanilla and supplemental recovery. A later recovery pause occurred about five world minutes before the last deadline. This trace has no matched untreated interval, explicit standing transition at that pause, expiry event, or reload. The consumed item and the saved Sandbox opt-out value were not captured in this trace.

**Fixture for the remaining test.** Enabled `spawnSinglePlayerTestItem` and `giveTestItems` alongside `enduranceRecoveryTrace`. Right-click a tile in the world and open **FoodEffects diagnostics**. Choose **Spawn configured test item (SP)** in single-player or **Request configured test items** on Host. Both add one `Base.BreadSlices` per selection. Build 42.23 `media/scripts/generated/items/food.txt:2123–2145` defines 33 g of carbohydrates, so a fresh quarter is nominally 8.25 g and leaves headroom below the 15-minute cap. Start with the existing bonus expired before checking below-cap stacking. Restart the client and Host server process to load the shared config. Enable **Server Carbohydrate Recovery Test** in the disposable Host profile for the server effect. Compare the server's grant and first-write events with the owning client's seated endurance samples, then capture expiry or reconnect as applicable. After capture, reset both item helper switches and the trace, restore the SP fixture to salami, and clear the MP kit override.

**Handoff.** Reviewed live SP logs, the menu handlers and the installed item definition. Updated `TODO.md`, `HANDOFF.md` and the diagnostics config. The loaded-game recovery and cap refresh check are complete in SP. Expiry, reload, below-cap stacking, and Host synchronization remain open. The new fixture configuration was verified on disk and awaits its first use in-game. Raw logs remain local.

#### Hosted carbohydrate recovery and endurance moodle

**Host result, December 1.** Build 42.23.0-RC1 Host debug log lines 2107–2151 and owning client log lines 1712–1719 cover one character with God Mode off. The server fulfilled three bread-slices requests, adding one item per request. The saved test profile confirmed the effect and server test opt-in were enabled with **1.0** extra endurance per world hour, **5.0** world minutes per gram, and a **60-minute** cap. The first server grant credited 8.25 g for 41.25 in-game minutes. A 5.97 g grant extended the active deadline to the 60-minute cap. Later 18.78 g and 33.00 g grants refreshed the cap. The traces record amounts and deadlines. They do not identify every consumed portion or prove deduplication across reconstructed actions.

**Recovery and moodle.** The server recorded a first supplemental write of 0.0004425 endurance, consistent with rate 1.0 and the logged world-time delta between start and write. As the character sat, stationary endurance rose from 0.74806 to 0.77525 over 2.20 real seconds on the server and from 0.74574 to 0.76634 over 2.00 real seconds on the owning client. The server paused recovery before its standing sample. The two sides' samples are staggered. The owning client rose during the same recovery interval, consistent with vanilla stat synchronization, with neither a matched untreated interval nor packet-level evidence isolating the bonus. Installed Build 42.23 `Moodle.java:100–102` and `MoodleStat.java:12` clear the native endurance moodle above 0.75, and `media/lua/shared/Translate/EN/Moodles.json:2` labels its first level **Out of Breath**. The client crossed 0.75 within about one second of its first seated sample while the server deadline still had roughly 57 in-game minutes remaining. That crossing explains the brief moodle and shows why it cannot time the carb effect.

**Handoff.** Updated the technical record, TODO and handoff using both live logs, the saved test settings, and the installed source for the native moodle. No gameplay code, diagnostic settings, or server profile changed during this review. The Host grant, capped stacking, seated write, and concurrent client gain were observed. Live expiry and reload or reconnect remain open. A later matched measurement should use the approved tuning and logged endurance rather than the native threshold. No repeat is needed just to observe the moodle clear. Raw logs remain local.

#### Single-player carbohydrate deadline after reload

**Reload result, December 1.** Build 42.23.0-RC1 SP debug log lines 621–623 and 1099 in the completed capture, corroborated by `Zomboid/console.txt` lines 622–624 and 1100, show the prior deadline of 5.338868 world hours resuming on load. The bread-slices fixture added one item. A subsequent 33 g grant, equivalent to the fixture's total carbohydrate content, set a deadline of 5.57157039642334 world hours at the 15-minute cap. The next load resumed that exact deadline with about 14.75 in-game minutes remaining. The captured session ended without an `expired` event. The logs establish deadline persistence and leave expiry open.

**Quit-time follow-up.** The tester reported that the effect appeared to expire before quitting. The game-thread exit record and latest SP save share the same save timestamp. Read the save's `map_t.bin` using the installed Build 42.23 `GameTime.java:1003–1013` serialization order. The file records zero nights survived and 12.504257202 as the time of day, which gives 5.504257202 world hours under `GameTime.java:818–821`. That is about 4.04 in-game minutes before the logged deadline. The saved clock and trace therefore leave expiry unverified for this run. The observation that the effect appeared to end remains a tester report.

**Handoff.** Updated the technical record, TODO, handoff, and diagnostics config during the reload review. Both item helpers and the bread-slices override are off. Only the endurance trace remains enabled. No gameplay or server profile changed. To capture expiry, open the same disposable SP save and let the existing deadline pass without eating. About 20 unpaused real seconds at the observed normal world speed should cover the saved interval. Expect an `expired` event for the saved deadline. Reset the trace after capture.

#### Single-player carbohydrate expiry confirmed

**Final result, December 1.** Build 42.23.0-RC1 SP debug log lines 643–645, corroborated by `Zomboid/console.txt` lines 636–638, show that the earlier effect resumed on load at the original deadline of 5.57157039642334 world hours. About 4.03 in-game minutes remained on load. Endurance was 0.92554 and the player was standing. The effect expired around 15 real seconds later at 5.571581840515137 world hours, about 0.04 in-game seconds past the deadline. The tester reported that the effect appeared inactive on load and later described a six-minute bonus. The next traced grant at debug log line 646 credited 19.39 g and set a 15-minute deadline. That later grant had no matching expiry event in the capture. The earlier effect independently supplies the evidence for both persistence and expiry.

**Handoff.** Closed the disposable carbohydrate lifecycle item in `TODO.md`, updated the handoff and reset the endurance trace. The item helpers had already been switched off because the expiry check was intended to reuse the saved deadline. Verified all diagnostic switches are off on disk in the installed local copy. No gameplay, save, or server profile changed. Effective settings refresh at next process start. Production verification under FE-007 remains open, including broader attribution and dedicated behavior. Raw logs remain local.

#### Carbohydrate presentation gap

**Finding.** The tester reported that no bonus appeared after loading, then recalled a six-minute countdown after eating. `FoodEffects/42/media/lua/client/FoodEffects_ProteinCapacityDisplay.lua:85–87` reads `ProteinEffect.getActiveDeadline` for the protein moodle and panel. `FoodEffects_ProteinCapacityServer.lua:13–21` sends only the protein deadline. The carb runtime keeps a separate record and emits diagnostic events on the authority. There is currently no carb countdown. The vanilla endurance moodle follows current stamina. On the disputed reload the character was standing with 0.92554 endurance, above the 0.75 threshold for clearing the native moodle and outside the carb write condition. The available logs do not identify the six-minute display the tester saw.

**Timing evidence.** In the final SP console, lines 636–638 show the initial standing sample and carb resume at frame 1 and expiry at frame 895. `CarbohydrateRecovery.lua:53–65` installs the active record before reporting resume, and lines 45–50 remove it before reporting expiry. The diagnostic observer prints the event with the supplied world time during those calls. Both deadlines match the prior grant. The recorded gap is consistent with four in-game minutes elapsing after load, with no indication that these event lines refer to an earlier session.

**Next decision.** Propose a separate **Carbohydrate recovery** countdown that shows the active deadline while standing or resting. Reuse the protein presentation pattern where suitable and keep the labels and deadlines distinct. Verify grant, stacking, SP reload and expiry in the display. For Host coverage, project the carb deadline to its owning client and verify reconnect and expiry there. The code and log review changed only documentation. No new gameplay test is required to diagnose the current visibility gap. Approval is required for the presentation slice and Host projection scope.

#### Shared FoodEffects moodle

**Milestone.** FE-022 approves one moodle for all active FoodEffects bonuses in single-player and multiplayer. The display shows the **FoodEffects** icon with a separate tooltip row and in-game countdown per active effect. The icon remains visible while either timer is active, including when the character stands between rest intervals. The same rows appear in one fallback panel when Moodle Framework is unavailable. The original protein and carb records retain their respective deadlines and effect settings.

**Implementation.** `FoodEffects_Display.lua` and `FoodEffects/EffectsMoodle.lua` replace the protein-only view. The FoodEffects utensil icon is a 30 × 30 RGBA PNG. The installed Moodle Framework 2.8 `42.20/media/lua/client/MF_ISMoodle.lua:385–403,427–437` measures and renders the multiline tooltip and locates `media/ui/FoodEffects.png`. Vanilla `AngelCodeFont.java:215–244,269–289,483–487` measures and draws literal newlines. The SP adapter reads each runtime's deadline directly. The server extends the existing targeted, revisioned snapshot with an optional carbohydrate deadline and publishes on relevant state changes. The owning client applies both deadlines together and retains a newer update that arrives before its character's handshake reply. No client writes gameplay stats. The earlier test identifiers and existing saved settings remain compatible.

**Verification and limits.** Both installed Build 42 Kahlua suites passed, including mixed and isolated effects, independent expiry, one icon, fallback sizing, per-slot display isolation, targeted server snapshots, reordered handshake packets, reconnect and disconnect. The installed Moodle Framework source review was independent and read-only. Actual combined tooltip rendering and Host client visibility still need a live check. The same approved server opt-ins control the two effects in the disposable multiplayer test. Production remains under FE-007.

**Live setup.** Only the item helpers are enabled, both with `Base.BreadSlices`. Restart the client and the Host server process to load the new view and shared config. For the moodle, enable Moodle Framework with FoodEffects and FoodEffects Diagnostics. In a disposable save using standard protein and carb settings, spawn or request Bread Slices from the world context menu and eat the whole item. The installed item definition gives 5.9 g protein and 33 g carbs, yielding about 5.9 and 15 in-game minutes respectively under the approved defaults. Hover the icon while both are active. Check that the protein row clears first and the icon clears when carbs expire. In Host, enable both server experiment switches and use matching defaults when checking these timer lengths. One SP reload or Host reconnect while the effect is active checks display restoration. Reset both item helpers after the live check.

**SP result, December 1.** The tester confirmed that the shared moodle rendered, both timers extended, the display survived reload, and the rows expired independently. The SP debug log shows Moodle Framework loading before the test and after returning to the save (lines 198, 674) and two successful Bread Slices fixture spawns (628–629). The tester's report supplies the visible behavior. This configuration did not trace deadline values. Updated the TODO and handoff. The fixture stays enabled for Host, and the combined fallback panel still needs its live check. No gameplay or configuration changed in this review.

**Host result, December 1.** The tester confirmed that the owning client showed both effects under the shared moodle, each on its own line with its own timer. The protein row expired while the carb row remained. The Host server log shows Moodle Framework loading and the Bread Slices fixture being added and sent (lines 122, 2101–2102). The client log shows the framework loading and the fixture request (1192, 2031). Visible behavior comes from the tester's report. This configuration did not trace timer values, and Host reconnect and the combined fallback panel have mock coverage only.

**Handoff.** Closed the SP and Host moodle check in the TODO and kept the fallback panel's live check open. Updated the handoff and reset both temporary item helpers and their fixture overrides. Verified all diagnostics switches are off on disk in the installed copy. The reset takes effect when the client and Host process restart. No gameplay or server profile changed during the review. Raw logs remain local.
