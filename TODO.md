# TODO

## Build next

- [ ] **Vanilla meal happiness and seasoning.** Live run deferred until the tester is available. The focused probe is off and the disposable SP matrices are saved. Capture recipe, seasoning, heat and portion deltas before reviewing changes to Spice or lipid amplification. [Research and reproduction](research/vanilla-meal-happiness.md)

- [ ] **Remaining SP regression checks (FE-009, FE-012, FE-013, FE-022).** In a future disposable regression run, reload after expiry and check that the display stays clear. Capture a small partial request that rounds to full. Active reload and independent visual expiry passed in the shared moodle test. [Shared moodle result](TECHNICAL.md#shared-foodeffects-moodle)
- [ ] **Interrupted ordinary bites in SP (FE-016).** The human reported a successful live cancellation in the November 30 SP run. Exact grant amount, one-grant behavior, and a cancellation with no observed consumption remain unverified in that run. [Live report](TECHNICAL.md#november-30-single-player-regression)
- [ ] **Smallest dedicated MP slice (FE-007, FE-009, FE-011, FE-017).** Two-player Host verified ordinary partial, full and interrupted bites, separate timers, expiry restoration, and reconnect with the original deadline. Standalone dedicated validation and an active effect through orderly server restart remain open. [Two-player hosted evidence](TECHNICAL.md#two-player-hosted-consumption-and-reconnect-on-build-4223)

- [ ] **FoodEffects fallback panel (FE-022).** Verify that the combined panel shows both timers and removes each row independently in-game without Moodle Framework. [Mock and live evidence](TECHNICAL.md#shared-foodeffects-moodle)

## Work without a live game session

- [ ] **Review approved gameplay and presentation coverage.** Run the existing mock suites, then compare their coverage with the saved-state, attribution, and presentation release checks. Add a focused regression only when the review identifies a specific gap. [Scope and evidence limits](HANDOFF.md#work-without-a-live-game-session)

## Evidence already available

- [x] **Verify the shared FoodEffects moodle in SP and Host (FE-022).** SP showed both timers, extension, reload, and independent expiry. The owning Host client showed both rows and kept the carb row after protein expired. [Host result](TECHNICAL.md#shared-foodeffects-moodle)
- [x] **Observe vanilla resting endurance recovery (FE-019).** Disposable SP showed gains on the ground and during a brief chair sample. A hosted chair run showed gains on the server and owning client over the same interval, with `sitting=true` on both. The endurance trace was reset after capture. [Live evidence](TECHNICAL.md#carbohydrate-resting-recovery-feasibility)
- [x] **Approve and implement the carbohydrate recovery experiment (FE-020, FE-021).** SP defaults on and Host retains a separate server opt-in. Sandbox settings and ordinary-food attribution passed mocked runtime tests. [Implementation](TECHNICAL.md#carbohydrate-recovery-experiment-implementation)
- [x] **Verify the disposable carbohydrate experiment lifecycle (FE-019 through FE-021).** SP and Host verified grants and seated recovery writes. Host verified stacking to the configured cap and a client endurance rise during the server's recovery interval. SP preserved the original deadline across reload and expired at that deadline. [SP expiry evidence](TECHNICAL.md#single-player-carbohydrate-expiry-confirmed)

- [x] Standalone experimental SP gameplay, adjustable Sandbox settings, and domain tests. The Build 42 parser loaded the descriptors. The salami run exercised adjusted settings. Actual page rendering remains an optional UI check if setup causes trouble.
- [x] Apply and expire once in SP. Cooked salmon raised displayed capacity from 12 to 15, then returned to 12. This observation predates full-portion support.
- [x] Stack in SP. The salami trace extended 53.12 world minutes remaining to the 60-minute cap, with the reported capacity at 15. The temporary trace was reset. The earlier bacon behavior remains unclassified.
- [x] Observe full remainder consumption in SP and hosted MP. The immediate player nutrition gains matched the finite pre-removal remainder in the tested sequences. A standalone dedicated-server run separately observed missing or non-finite post-item readings after removal.
- [x] Verify diagnostic player mod-data through SP main-menu reload and full process restart. On dedicated MP, a synthetic deadline survived orderly restart and a separate synthetic deadline expired as the world advanced during a disconnect.
- [x] Verify the SP fixture, full bite, active reload and expiry. A spawned whole salami granted 22 g and 60 world minutes, restored the same deadline with about 59.86 minutes left, and restored the scalar at expiry. Both temporary switches were reset. [Live test record](TECHNICAL.md#whole-salami-reload-result-and-full-portion-rounding)
- [x] Match FE-013's full cutoff to vanilla float arithmetic. Both the exact cutoff and a pain au chocolat remainder just inside it pass the automated regression suite. [Rounding evidence](TECHNICAL.md#whole-salami-reload-result-and-full-portion-rounding)
- [x] Record the human's November 30 SP smoke test of partial consumption, full consumption, reload, and cancellation. All four appeared to work. [Live report](TECHNICAL.md#november-30-single-player-regression)
- [x] Check Build 42.23 Mod Storage against current code and identifiers. FoodEffects uses player mod-data for persistence and needs no storage migration. [Compatibility review](TECHNICAL.md#build-4223-mod-storage-and-hosted-capacity)
- [x] Verify a complete hosted partial-bite bonus and expiry on Build 42.23 in server and client capacity samples. The player reported seeing the Moodle Framework icon. [Hosted result](TECHNICAL.md#build-4223-hosted-capacity-and-expiry-verification)
- [x] Verify hosted two-player timer separation, full and interrupted bites, and expiry at the saved deadline after an active reconnect. [Two-player hosted evidence](TECHNICAL.md#two-player-hosted-consumption-and-reconnect-on-build-4223)
- [x] Connect the live SP panel to the actual effect deadline and verify mocked activation, stacking, expiry, reload, and local viewport placement. [Panel evidence](TECHNICAL.md#live-sp-effect-panel)
- [x] Inspect the installed Build 42 Moodle Framework API and connect its SP moodle to the active FoodEffects deadline with mocked coverage for fallback and slot isolation. [Framework evidence](TECHNICAL.md#build-42-moodle-framework-integration)
- [x] Observe the live FE-014 icon and countdown tooltip, and verify the effect extends and expires in logs. Reset the diagnostic switches after capture. [Live result](TECHNICAL.md#moodle-rendering-and-default-on-approval)
- [x] Change the Experimental Protein Capacity Sandbox default to on (FE-015). Inspect the saved-value override path and retain the option to disable the effect. [Decision](DECISIONS.md)
- [x] Observe server capacity change, client effective-capacity replication, and restoration in one uninterrupted dedicated run. Dedicated partial food, salad, and one quarter cola also have runtime evidence.
- [x] Preserve the technical history in `TECHNICAL.md`, including source inspection, test conditions, and failed or inconclusive probes.

## Deferred and release checks

- [ ] **Capacity lifecycle and compatibility.** Verify vanilla trait changes, interruption, existing saves, removal/reinstall, and recovery beyond the supported experimental cases before release. Disclose the competing capacity-mod limitation under FE-010. Reopen serializer internals, trait initialization, JVM debugging, or the manual capability probe only for a concrete failure the implementation cannot resolve.
- [ ] **Food and drink coverage.** Verify interrupted and true zero-progress actions beyond the SP experiment, unusual full-use or replacement behavior, nested inventory, legacy bottles, fluids, evolved meals, and representative third-party foods, including Vanilla Foods Expanded if available. Review dynamic nutrition provenance against a concrete validation requirement. Keep the one observed salad/cola case as evidence for those cases.
- [ ] **Persistence and presentation beyond the slice.** Verify malformed and old records, remaining save paths, removal, and relevant multiplayer lifecycle. Evaluate the optional offline-expiry mode separately from the FE-009 default. Keep native moodle internals and local harness development deferred until needed.
- [ ] **Duration tuning.** Review shared Sandbox defaults after the live countdown and reload path is available. The longer salami settings worked for a stacking test. Shared balance changes require approval.
- [ ] **Additional mechanics.** Calories affecting tiredness remain a candidate with an initial Build 42.23 source check. Continue variety, Cooking, meal quality, seasoning, and the proposed cook-happiness effect only through approved feature work. Food preferences, food fatigue, freshness bonuses, overeating, and food poisoning remain postponed. [Next-effect readiness](TECHNICAL.md#readiness-for-the-next-effect)
- [ ] **Repository privacy.** Historical exposure of old log extracts remains unverified. Keep raw logs and local tools excluded. Review any remote cleanup or history rewrite separately.

FE-011 through FE-017 govern the disposable experiment. FE-007 remains the production gate. Follow the [evidence handoff](HANDOFF.md#evidence-handoff) when closing or reopening an item.
