# FoodEffects design

## Objective

Make cooking immediately useful for survival instead of relying exclusively on opaque, long-term nutritional mechanics.

## Agreed initial direction

- Derive temporary gameplay effects from existing nutritional values. The initial research scope is protein, carbohydrates, calories, seasonings/happiness or meal quality, dietary variety, and Cooking proficiency. Lipids are experimental. Vitamins and illness-resistance effects are postponed until a reliable data source and implementation path are verified.
- Effects use duration stacking: a later qualifying consumption adds its nutrition-derived duration to that effect's remaining duration, clamped to that effect's configurable cap. It does not increase effect strength. Illustrative one-hour contributions and a 12-hour cap are examples only, not approved balance values.
- Recognize seasonings, herbs, and special ingredients. Prefer existing item tags/properties to item-ID lists, with compatibility definitions for third-party food mods.
- Reward dietary variety over time rather than by simply counting similar items or ingredients in one meal. Meal-level ingredient variety is a possible later complement only if provenance survives recipe construction.
- Let Cooking proficiency influence meal quality, which may later influence duration or effectiveness if the consuming and recipe paths prove safe. It must not create an unrelated permanent character bonus.
- Effects expire. Players must be able to discover effects in-game, preferably with native moodlets, tooltips, consumption notifications, numeric descriptions, and remaining duration.

## Experimental protein-to-capacity effect

FE-017 sets the default for implemented gameplay effects to on in supported modes. Sandbox provides an opt-out and exposes effect values such as duration per nutrient unit and the remaining-duration cap. The multiplayer server experiment has a separate temporary opt-in while its Build 42 behavior is validated.

Under FE-011, FE-012 and FE-016, verified protein from an ordinary food portion can grant a temporary carrying-capacity bonus in disposable single-player saves, including when vanilla consumes part of the food on cancellation. Qualifying protein adds duration and the bonus strength stays fixed while the effect is active. FE-015 sets the experimental Sandbox switch to on by default. The other defaults are one world minute per attributed gram, a 15-world-minute cap, and a ×1.25 capacity scalar multiplier.

FE-013 adds attributable full portions, including the last bite of an item. The adapter checks the expected vanilla outcome and the player's immediate protein gain before counting the food's pre-bite protein. Surviving partial portions still use the item decrement. A spawned whole salami granted the effect in a live SP test. The rounded remainder path has mocked coverage and awaits a live check.

The experimental SP implementation stores a versioned world-time deadline and the active multiplier in player mod-data. A live test confirmed that the whole-salami bonus resumed from the same deadline on a neutral scalar, then expired and restored capacity. FE-014 uses Moodle Framework when active to show **Protein capacity** and the remaining in-game time on hover. The standalone panel is the fallback. Both read the active gameplay deadline. See [the implementation queue](TODO.md#build-next) for live verification status.

## Carbohydrates and stamina recovery

FE-019 selects carbohydrates for faster stamina recovery while resting. Under FE-020 and FE-021, the effect starts from verified ordinary-food carbohydrates and defaults on in SP, with a Sandbox opt-out. Disposable Host testing requires a separate server opt-in. The SP process or Host server adds stamina during stationary, awake sitting on the ground or on furniture. Extra portions extend the world-time deadline while the strength stays fixed for that activation. The Sandbox defaults are 0.50 endurance per world hour, one world minute per attributed gram, and a 15-world-minute remaining duration cap. The disposable lifecycle has live SP and Host evidence. FE-022 shows active carb and protein bonuses together in one FoodEffects moodle, with a separate timer for each. The same client view is used in SP and MP. [Shared presentation](TECHNICAL.md#shared-foodeffects-moodle)

## Explicitly postponed

Food preferences, food fatigue, freshness bonuses, overeating, and food poisoning require explicit approval before work begins.

## Future proposal: cook's satisfaction

The human proposes a happiness benefit for the cook when they finish preparing an elaborate, good meal, potentially recognized through multiple meaningful ingredients and spices. The recipient is the cook at completion, independently of any later effects on the eater. Qualification, effect magnitude and duration, repeat-prevention, technical feasibility, and implementation remain undecided; this is not authorization to implement the mechanic.

## Principles

1. Benefits should matter without making cooking mandatory.
2. Prevent excessive buff stacking through per-effect additive-duration caps, not unlimited strength stacking.
3. Encourage dietary diversity and elaborate cooking.
4. Keep behavior intuitive and discoverable.
5. Prefer native interfaces to intrusive custom UI.

## Compatibility baseline

Build 42; single-player and multiplayer; installation into existing saves; safe removal/reinstallation; compatible third-party foods with usable nutrition; no vanilla edits; no permanent stat changes; defensive custom-data handling.

Interoperability with other mods that alter carrying capacity is not required; disclose the limitation. Food mods that provide usable nutrition remain in scope, including the human's example of Vanilla Foods Expanded (not yet verified or tested).
