job: stop3b t1a — RoundResult carries an explicit per-round team flag; the puzzle sets it for split (versus) rounds
stop: no change to the City night code (job t1b reads the flag later); no wire or save change (RoundResult is not serialized); no change to arena.dart or arena_bumper.dart (their default is solo).
read: docs/briefs/templates/COMMON.md · packages/game_kit/lib/src/round_result.dart:60-150 (RoundResult: ctor, fields, ==, hashCode, toString) · packages/puzzle_game/lib/src/match.dart:296-330 (RoundResult built in statsOf area; draw: format.split && winner == null) · packages/game_kit/test/round_result_test.dart · packages/puzzle_game/test/match_round_test.dart · owner Nov 28: "Add an explicit per-round team flag to RoundResult. Team rounds set it. Puzzle can be team or solo per round (match.dart:317, format.split). Bumper is solo."
changes: RoundResult.isTeam (new named ctor param, default false, final field, in == and hashCode) · puzzle RoundResult(isTeam: format.split)
turns: 35
expected-min: 20
tests-first: exempt the new flag has no earlier behaviour; the new tests are written and run first
do:
1 Tests: in round_result_test.dart add: isTeam defaults to false; isTeam: true is kept; two results equal except isTeam are not equal and their hashCodes differ. In match_round_test.dart add: a split match (1v1 or 2v2) result has round.isTeam true; a solo match and a one-board `team` format match have round.isTeam false. Write and run them first.
2 round_result.dart: add `this.isTeam = false` to the constructor, a documented `final bool isTeam` ("true when the players play as two sides and the winners' side wins together; false for a solo round, ranked by place or points"), and include it in == and hashCode.
3 match.dart: pass `isTeam: format.split` to the RoundResult next to `draw:`.
4 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/game_kit/lib/src/round_result.dart · packages/puzzle_game/lib/src/match.dart · packages/game_kit/test/round_result_test.dart · packages/puzzle_game/test/match_round_test.dart
check: format analyze
report: docs/briefs/m17/stop3b/t1a-report.md
