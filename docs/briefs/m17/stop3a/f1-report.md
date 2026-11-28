# f1 report

## Files
- night_scoreboard_screen.dart: footer is empty while cityStopProvider is non-null; class doc sentence added.
- city_stop_provider.dart: run() loses `lastRound`; listens to partyNightProvider (null or isEndedEarly) and races the result and the reveal hold against it, so ending the night cancels the stop without commit or save; dispose also completes that wait; nullable `sub` in onRound; _revealDone/_revealTimer cleared in finally; doc line wrapped.
- night_flow_provider.dart: caller of run() updated (the hook keeps its `(int, bool)` signature, bool unused as `_`); long line left to dart format.
- city_stop_mount_test.dart: existing calls updated; new tests for (a) footer and ScoreRows hidden during a stop and back after, driven by nightFlowControllerProvider, (b) night end cancels, (c) default rounds null for a MemoryGameHost and for local/simulated-only roster, (d) container dispose completes run.

## Checks
tools/mine.sh: OK, 60 tests, format and analyze clean.

## Computed values
None computed; expectations are states (null, idle, counts of 1 round built, no scheduler ask).

## Questions
1. Tests are in the existing city_stop_mount_test.dart as the brief says, not a new file; they were written with the code, not seen failing first.
2. Test (a) asserts ScoreRow findsWidgets using the harness's sample roster.
3. tools/review.sh not run (brief step 5); only mine.sh as instructed.

## Commit message
stop3a f1: no footer during a stop, night end cancels it

The scoreboard footer is hidden while a City Rush stop runs.
Ending the party night cancels the stop without saving the cleared
night; disposing the container completes run() too.
run() loses its unused lastRound parameter, onRound uses a nullable
subscription, and the reveal state is cleared in finally.

## Status row
stop3a f1: footer hidden during a stop, night end/dispose cancel the stop, tests added; tools/review.sh not run.

## Delete
- none
