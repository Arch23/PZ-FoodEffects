# Vanilla meal happiness and seasoning

## Milestone

The disposable single-player capture is prepared for T01–T12 and C01–C05. The live run is deferred until the tester is available. The `mealHappiness` switch is off while the run is deferred. The installed Build 42 sources establish the test fixtures and expected behavior.

The installed Steam build is `27032869` on the `pre-release` branch. The prior local client launch reports Project Zomboid **42.23.0-RC1**, revision `1abdfefce2`. Record the version and revision printed at startup for the actual test run. Use a new disposable single-player Sandbox save with only FoodEffectsDiagnostics enabled. Earlier live observations of [salad construction and partial consumption](../TECHNICAL.md#dedicated-server-salad-observation) measured nutrient transfer and provide no happiness measurements for this matrix.

## Reproduction

1. Before the run, set only `mealHappiness = true` in [the shared diagnostic config](../FoodEffectsDiagnostics/42/media/lua/shared/FoodEffectsDiagnostics/Config.lua) and verify the game uses that copy. Fully exit the Project Zomboid client, add `-debug` to its Steam launch options, and relaunch. Create the disposable save with FoodEffectsDiagnostics as its only enabled mod. Keep God Mode and instant actions off. Use normal speed during eating, a safe kitchen with a working conventional oven, and a character with Cooking 0 and no Cooking XP bonuses. Confirm Cooking stays at 0 during the recipe additions. Use fresh, unfrozen, unburnt ingredients. Keep bowls, forks, and spoons out of the character's bags and main inventory so utensil selection cannot vary between portions.
2. Use **Debug → Items List** to add seven Frying Pans (`Base.Pan`), eleven Tomatoes (`Base.Tomato`), six Cabbages (`Base.Cabbage`), two Salt (`Base.Salt`), one Pepper (`Base.Pepper`), two Butter (`Base.Butter`), one Vegetable Oil (`Base.OilVegetable`), one fresh Apple (`Base.Apple`), one Carrot (`Base.Carrots`), and one Onion (`Base.Onion`). One butter is for C04. Spawn ingredients in batches if needed and keep unused copies away from the oven. Use fresh whole copies for each addition.
3. Right-click a single pan or food and select **Log meal test snapshot** for manual readings. Expand a stack and select one item row when necessary. For T01 log the empty pan. For T02 choose **Create Stir-fry → Tomato** on that pan. For T03 choose **Stir-fry → Cabbage** on the result. The two vegetable mappings each use 12 hunger units, so the second addition can be compared with the second tomato in T04 at the same recipe portion size. For T04 start a fresh pan and add four whole tomatoes, one at a time. The add action automatically logs both sides of each operation.
4. Build five more matching Tomato + Cabbage stir-fries. Set one aside for C02. On four separate copies choose **Stir-fry** and add the entry marked **as Seasoning** for Salt, Pepper, Butter, or Vegetable Oil respectively. These are T05–T08. Keep the salt copy for C05. For T09, with a fresh second Salt still available, reopen that meal's menu and check whether salt can be added again. Record what the menu offers and take another snapshot of the same meal. If the menu exposes Salt, attempt it and capture the resulting state.
5. After the isolated T06 comparison, use the pepper copy to check the ingredient limit. Add Carrot and Onion as ordinary third and fourth ingredients. Check whether the menu still offers any ordinary addition with an eligible fresh item available. Spawn an extra tomato for this menu check if needed and reserve the original spare tomato for T12. Then check whether the menu offers Salt. Add Salt if offered. Log the meal at the limit and record menu availability. This checks the cap in both directions with an existing seasoning.
6. For T10 use the unseasoned T03 meal, the unseasoned C02 copy, and the T05 Salt meal. Before heating, log T03 as the raw reference. Put all three in a conventional oven and remove each as soon as it switches to cooked. Log T03 while hot in inventory or the oven's loot pane. Turn off the oven and let the meals cool below logged `heat=1.3` for T11. Log T03 again. Reserve those three cooled meals for C01, C02, and C05. Avoid burning or refrigeration during these comparisons.
7. For T12, use the spare fresh Tomato as standalone food. Log it raw, then cook it in the conventional oven until cooked. The item definition gives 10 in-game cooking minutes and 30 to burn. Log it cooked and hot above `heat=1.3`, then let it cool below 1.3 and log it again. It provides three readings across cooking and temperature on the same item.
8. Before **each** C01–C05 bite, use **Debug → General → Body** to set **Unhappiness** to about 50 and **Boredom** near zero. If the previous bite left the character too full to eat, set **Eaten Food Timer** to 0 in the same panel. Close the panel. Use **Eat → All** or **Eat → 1/4** as listed below and let the action finish. Stay idle at normal speed and avoid other actions or mood-changing items during the measurement. The wrapper records the stat immediately around the completed vanilla action, excluding changes earlier in its animation. Record any deviation from the recipe, condition, order, or menu labels.
9. After the run exit the client and identify the session using its startup version and the `experiment=meal-happiness` lines in `Zomboid/console.txt` or the client debug log. Keep the log local and provide the test order and menu observations for T09 and the cap check. If the snapshot entry or paired lines are missing, stop after the first affected operation and retain that evidence. After capture, reset `mealHappiness = false` in the shared diagnostics config and restart the client. The test used disposable save state for the debug stat setup.

## Item matrix

All live before, after, and delta cells await capture. The values here are source predictions for fresh samples at Cooking 0. `U` is the signed item value from `getUnhappyChange()`. A negative change in U increases the item's potential happiness benefit.

| Test | Before and after to capture | Expected item result |
| --- | --- | --- |
| T01 | Empty Frying Pan | Food getters unavailable. |
| T02 | Empty pan → one Tomato | Result U = −5. Food baseline starts at zero during creation. |
| T03 | One Tomato → Tomato + Cabbage | U −5 → −10, Δ −5. |
| T04 | Fresh pan → four consecutive Tomatoes | Result U after each addition −5, −5, 0, +15. Deltas between food states 0, +5, +15. |
| T05 | Tomato + Cabbage → add Salt | Δ U and boredom −2. |
| T06 | Tomato + Cabbage → add Pepper | Δ U and boredom −2. |
| T07 | Tomato + Cabbage → add Butter | Δ U and boredom −8, lipids approximately +58.67 g. |
| T08 | Tomato + Cabbage → add Vegetable Oil | Δ U and boredom −4, lipids approximately +8.67 g. |
| T09 | Salted copy before and after the duplicate attempt | Same seasoning full type blocked. Existing composition unchanged. |
| Cap | Peppered copy → four regular ingredients → Salt | Four ordinary entries plus Pepper and Salt. An eligible fifth ordinary addition is blocked. |
| T10 | Raw T03 meal → cooked hot | Cooked flag changes. Stored and effective U stay equal if fresh and unburnt. |
| T11 | Cooked hot T03 meal → cooked below 1.3 | Heat falls. U stays equal under the same conditions. |
| T12 | Standalone Tomato raw → cooked hot → cooked cool | U 0 → −2 → 0. Stored U stays at 0. |

## Consumption matrix

The predicted signed character delta is the immediate **after − before** for `CharacterStat.UNHAPPINESS`. The table assumes fresh, cooled meals, no utensil, no clipping, and a true quarter in C02. Each live stat and item measurement is pending.

| Test | Fixture and action | Expected signed character delta |
| --- | --- | --- |
| C01 | T03 cooled unseasoned stir-fry, **All** | −10 |
| C02 | Independently prepared and equally cooled unseasoned stir-fry, **1/4** | −2.5 if effective fraction is 0.25 |
| C03 | Fresh Apple, **All** | 0 |
| C04 | Plain Butter, **All** | +20 |
| C05 | T05 cooled Salt stir-fry, **All** | −12 |

For live analysis, retain both raw snapshots and calculate after minus before for unhappiness, unmodified unhappiness, boredom, calories, lipids, proteins, carbohydrates, hunger, and heat. Record flag and composition changes explicitly. `unhappy` and `unhappyUnmodified` are both signed food values. Character happiness gained is `max(0, -Δ playerUnhappy)`. Leave missing readings unavailable, including the after-item values when a full bite removes the meal. For C02 compare the requested fraction with `1 - remainingLipids / beforeLipids` when both readings are finite and the pre-bite amount is positive. Cross-check that fraction against calories and the vanilla hunger calculation. Compare `before unhappy × effective fraction` with the observed character delta. A utensil or clamping at a stat limit requires a separate interpretation. For T09 and the cap check, record the menu observation alongside the snapshots, since blocked options produce no add callback.

## Answers supported by the installed code

| Question | Source finding and remaining runtime check |
| --- | --- |
| 1. Does thermal cooking independently provide happiness? | The effective food getter conditionally rewards cooked `GoodHot` food above heat 1.3 and penalizes cooked `BadCold` food below 1.3. Stir-fry lacks both flags. Match T10–T12 against stored and effective values to check the isolated heat effect in these fixtures. |
| 2. Do distinct ingredients add happiness? | Vanilla applies a per-addition calculation to the stored value using existing ingredient entries and Cooking level. At Cooking 0 the first two distinct additions are predicted to reduce U by 5 each. The late-addition term changes the marginal bonus. T02–T03 check the simplest case. |
| 3. How does repetition affect happiness? | Prior occurrences increase the deduction from the base bonus. T04 is predicted to progress from a smaller marginal benefit to an unhappiness penalty. Compare T03 against the second addition in T04 before evaluating the rest of the series. |
| 4. Do spices independently reduce unhappiness? | The spice path reduces stored unhappiness and boredom while recording the spice separately. T05–T08 use matching baselines for independent deltas. |
| 5. Are spice contributions fixed? | In the fresh-food branch the delta is −200 times the mapped recipe hunger amount in internal units. Salt and pepper match each other for this recipe, while butter and oil have different mapped amounts. The source item's standalone unhappiness is independent of the seasoning delta. |
| 6. Do fatty seasonings also add lipids? | The spice path transfers a portion of the ingredient's lipids with a Cooking multiplier. T07–T08 check the paired lipid and unhappiness deltas. |
| 7. Do spices count toward the ordinary limit? | Eligibility checks the ordinary `extraItems` count and checks spices against a separate full-type list. Verify the menu and recorded composition at the cap and with a duplicate Salt. |
| 8. Does partial consumption proportionally apply the benefit? | `Eat` derives and may round the effective fraction. `JustAteFood` multiplies the current getter by that effective fraction and applies a conditional utensil modifier. C01–C02 measure the control and true quarter. |
| 9. Is the getter reliable for lipid amplification? | It is a source-supported input for the current item's effective signed unhappiness. The proposed portion-level amplification needs the applied fraction, any utensil modifier, and observed stat headroom or the immediate attributable change. C01–C05 provide the required comparison for the selected foods. |

No live results are available for these questions. The forecasts apply to the selected recipes, freshness, and Cooking level. They leave third-party foods, other recipes, higher cooking levels, and multiplayer outside this capture.

## Evidence references

- Installed `media/scripts/generated/evolvedrecipes.txt:135–143` defines `Base.Pan` → `Base.PanFriedVegetables`, a cookable recipe with four ordinary slots. `media/scripts/generated/items/food.txt:91–115,145–169,4535–4550,5845–5866,8658,13334–13349,13469–13503,14151,14510` supplies the fixture definitions and amounts.
- Installed `media/lua/client/ISUI/ISInventoryPaneContextMenu.lua:4215–4274` builds the evolved recipe menu. `media/lua/shared/TimedActions/ISAddItemInRecipe.lua:68–95` calls the game method, replaces the action's base item, and averages its heat with the ingredient. `media/lua/client/ISUI/ISInventoryPane.lua:915` resolves the selected item rows for the manual snapshot.
- Installed `projectzomboid.jar`, targeted decompilations: `zombie/scripting/objects/EvolvedRecipe.java:214–227,314–315,380–402,537–563,677` handles eligibility, state initialization, usual additions, and spice additions. `zombie/inventory/types/Food.java:1477–1524,1585,1619,1671,1826` provides the effective food values and relevant accessors. `zombie/inventory/InventoryItem.java:2385,2407,2454,3001` supplies age, cookable and burnt flags, and ingredient entries.
- Installed `media/lua/shared/TimedActions/ISEatFoodAction.lua:173–176,308–314` shows the completed eat call and utensil selection. Local Build 42.23 `zombie/characters/IsoGameCharacter.java:5420–5433,5465–5477` shows fraction adjustment and item removal or scaling. Installed jar `zombie/characters/BodyDamage/BodyDamage.java:566–577` shows boredom and unhappiness application. `zombie/characters/CharacterStat.java:34` defines the unhappiness range. `media/lua/client/DebugUIs/DebugMenu/General/ISStatsAndBody.lua:67–70` exposes the native debug sliders used for setup.

## Design implications and handoff

- **Lipid amplification.** If the portion comparison agrees with the immediate character delta, use that evidence to review an amplification rule for actual positive benefit. Fatty seasonings may raise both the available benefit and the lipid input. The matrix measures both effects for review.
- **Spice.** Vanilla already has source-supported seasoning rewards and duplicate handling. The isolated tests determine whether the installed game delivers those rewards and whether the evidence justifies a proposal to remove the dedicated mod mechanic.
- **Variety.** The source supports a recipe-level distinction between repetition and distinct items. Dietary variety over time remains a separate design question.
- **Proficiency.** Cooking enters vanilla repetition and nutrition calculations. This test holds the level fixed. A Cooking-level comparison requires a new test only if a proposed proficiency effect needs it.

**Changed files.** Extended the existing diagnostic snapshot helpers, evolved recipe and consumption observers, and client inventory menu. Added this report and updated the technical index, TODO, handoff, and changelog. The temporary SP switch in `Config.lua` was verified for setup and returned to off while the run is deferred.

**Verified functionality.** Targeted installed Lua and jar inspection, plus a mock in the installed Kahlua interpreter. The mock verified SP and disabled/MP gating, base replacement visibility, composition serialization, unavailable fields, a single-row inventory snapshot, paired full and partial traces, and preservation of vanilla returns. Its fixture values are synthetic. No game or save was opened for this milestone.

**Decisions and next steps.** When the tester is available, re-enable and verify the focused config, restart the client, and execute the reproduction. Reconcile the measured values and menu observations and reset the capture switch. Review lipid amplification and any change to Spice after the empirical results. [Work that can proceed during the wait](../HANDOFF.md#work-without-a-live-game-session)
