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

# cityS1 wave 3 verdicts (review of f1)
- tv_host_night_test.dart:95 TV test un-skipped without a shown cause - must - answered: driver runs the systest folder 3 times at the end (flake runs); the settle cause is proven for votes and picks, an intermittent failure there turns the skip back to UNPROVEN
- systest_support.dart:135 dartdoc claim of three - must - fixed by hand (doc now gives the measured numbers)
- systest_support.dart:126 five rounds widen real time - should - minor, code-health (clock limit unchanged; real time only)
- _socketRounds=5 tuned, cause unknown - should - minor, REPORT.md open item
- phone_host_night_test.dart:32 limit gone - should - minor; the run passes in 10 s of clock
- systestWidgets(skip:) unused - should - minor, kept as the brief asked
- no base-run failure record - should - minor; the BUG skips are the base failures (s1phone/s2tv/s4next reports)
- next_start_vote_test.dart:72 test 2 order - could - minor, listed as an owner question
- s4next-report.md:52 item 4 wording - could - trivial, left
