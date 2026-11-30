# cityS1 wave 1 verdicts (review 3df7355b of rig 1fcdaf69)
- rig-report Summary missing - minor - code-health, report format only
- rig-report part A lines - invalid - test-only batch; TV host, vote and restart paths are the later jobs' scenarios
- CityRig.open 9 parameters - minor - SPEC-fixed signature for test helper; later jobs depend on it, kept
- remote_stop_pick_test.dart:65 over 120 columns - invalid - dart format check run by the driver (see run.log), no change
- `!` on provider reads - minor - test code, a null fails the test anyway
- two mutations named - invalid - the driver runs the mutation proof at the end
- hand-count of stop Bolts from the app reveal (could) - minor - the tests also pin builds/saved; scenario tests add hand counts
- reason "panel not used" claim (could) - trivial - left, covered by pickCard remote path
- dartdoc line length (could) - trivial - left

# cityS1 wave 2 verdicts (review of s1phone, s2tv, s4next)
- phone_host_night_test.dart:23 _wireLimit 60 s - must - f1 (the cause is the harness settle, proven Nov 30; the window goes away)
- phone_host_night_test.dart:59 125-column comment - must - f1
- s4next-report.md no part-A self-check - must - f1 (report-only)
- WS vote/pick loss (the BUG skips) - harness, not app: proven by a real-time test (picks arrive in 2 ms) and by 3 settle alternations making 3 votes count - f1
- other findings (9 should, 8 could) - minor - code-health unless f1 touches them
