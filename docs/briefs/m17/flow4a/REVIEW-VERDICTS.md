e1a footer showed Back to games while the last stop was pending (driver hand-fix, trivial; test added in e3). The wave 1 review job wrote no report (84-byte log); nothing else to verdict. e1a/e1b reports lack a Summary block: WARN only.
wave1 review (13 findings):
- must footer Back to games (scoreboard:179) - fixed by hand fd75e4ba, test added in e3
- must untested commitStop for a last stop that cannot run (city_stop_provider:118) - f1
- must e1a-report self-check missing - invalid (report prose only; noted in REPORT.md)
- must e1b-report self-check lines 2-6 missing - invalid (same)
- should e1b tests not run on base - minor (base fails by compile error; the behavior is covered by the passing tests)
- should _askToEnd Yes clears the night - invalid (explicit "End the party night?" confirm, host's choice)
- should comments over 120 columns - f1
- could save doc says night over cleared - f1
- could cityRushGames placement, lastRound boolean name, base-failure note, phone-size crown test - minor, docs/code-health.md
- could Quick-night guard test passes on base - invalid (intended)
Decisions confirmed: no-stop City night goes final (intended, otherwise the night never ends); read vs watch of cityNightProvider in the flow provider is correct (the city save loads first); PartyNight reading cityNightProvider is intended.
