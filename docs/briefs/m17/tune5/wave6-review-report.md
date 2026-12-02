# Review of wave6 (t2b): sim study variants and the save rule

## Summary

Verdict: small fixes.
Counts: 1 must, 4 should, 2 could.
Top three:
1. t2b-report.md:26 says stop_app.dart is outside `allow:`, so the save rule is not wired into the app stop. The brief's allow (t2b.md:14) lists it, and commit 363d32e7 changes it. The report's STATUS, Blocked and commit-draft lines are false.
2. stop_app.dart:12 and variants.dart:77 make doc claims that the code no longer matches (save bonus "always"; "compile error" for any added field).
3. stop_app.dart:13-84 is 72 lines and the job added to it; the save choice should move to a helper.

## Findings

- **must** docs/briefs/m17/tune5/t2b-report.md:26 The report says `tools/sim/stop_app.dart` is not in `allow:` and stops the job; t2b.md:14 lists it, and commit 363d32e7 changes `stop_app.dart:72-78`. The same false claim sits in the Summary (:5-6), Hand-over (:37), the commit draft (:96-97) and the status row (:101) → rewrite those lines to say stop_app.dart was changed under its allow, and that the V2/B app-stop checks are expected to pass but were not re-run after the change.
- **should** tools/sim/stop_app.dart:72 The comment is over 120 columns (the job added it) → wrap it onto two `//` lines.
- **should** tools/sim/stop_app.dart:12 The doc says a player who chooses Save "gets the save bonus", which is no longer true: the gain depends on `rules.saveRule` (`SaveRule.everyone` is the only case that matches the sentence) → reword to "gets the save bonus under its save rule (SaveRule)".
- **should** tools/sim/variants.dart:77 The `_cityCopy` doc says a field added to `CityRules` later is "a compile error here". That holds only for required fields; `kidsPreset` is optional (packages/party_host/lib/src/city/rules.dart:49, `this.kidsPreset = false`), so a new optional field is copied silently → reword to say only a required field is a compile error, and an optional one must be added here by hand.
- **should** tools/sim/stop_app.dart:13-84 `stopApp` is 72 lines against the ~40-line guideline, and the job added the save switch (:72-78) to it → move the switch into a helper such as `bool _savesBonus(SimRules rules, List<int> bolts, int player, int last)`, four parameters.
- **could** tools/sim/variants_test.dart:1 The header comment is over 120 columns → wrap it.
- **could** tools/sim/variants_test.dart:199 and :209 The V0 and V1 app-stop checks pass on the pre-job `stop_app.dart` (the `everyone` path). Only :219 (V2) and :230 (B) fail without the new switch, so those two are the real discriminators. No fix needed; the report should say so.

Checked and clean: the variant field checks (a) to (f) compare every field through `ruleFields`, so each fails if a variant changes a second field; `variantRules` uses the constructor with every field of `CityRules` (rules.dart:34-50 matches `_cityCopy`, variants.dart:78-98); no `print`, `TODO`, `dynamic` or `!` in the changed files; `copyWith` keeps `saveRule` (sim_rules.dart diff); `night_sim.dart` is not edited.

## Decisions to confirm

- The study has to run under `StopModel.app`. Under the default `v3` stop, the save bonus goes to last place only (night_sim.dart:389), so B (lastOnly) equals V0 there, and V2 changes nothing but the save rule is ignored. The job's check (h) confirms the save rule is ignored under v3; it does not say the study is run under app.
- V1 is read as `saveBonus - 1` (2 becomes 1), as the brief's item (b) says. The name "Save +1" reads like an increase; the owner should confirm.
- Test (g) calls `stopApp` directly with fixed Bolts and an all-saver table, not a whole night under `StopModel.app` as the brief's item (g) asks. The worker listed this as a decision; it is a deviation from the brief's wording.
- V5 changes both `tileCost` and `tileCostLargeNight` by +1. The brief names `tileCost` only; the job's reason (a re-priced copy stays consistent) holds, so this is low risk.

## Could not check

- Tests and analyze were not run (this is a read-only review). The V2 and B app-stop values were computed by hand: seat 1 holds 3 Bolts and can build, and the `saver` profile saves when it can (bots.dart:86-87, saveChance 1); seats 0 and 2 hold 0 and cannot build, so they save (bots.dart:86); roadworksChance 0 means no Roadworks. That gives 2,3,2,5 (V2) and 0,3,0,7 (B), matching the test lines :219 and :230. The worker's red lines were from before the stop_app change.
- night_sim.dart:357-370 was checked by grep only (the `stopApp` call at :358, the v3 save at :389); the whole block was not read.
- Column widths were checked by grep (lines over 120 characters in tools/sim), not by dart format.
