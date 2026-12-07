# guards1 mutations (each rule broken on the committed code, the test must fail; file restored with git checkout)

  mutation: s/turns <= _resumedMaxTurns \&\& durationMs > _resumedRunMs/false/ in tools/refusals.dart
  caught by tools/tests/refusals-test.sh: FAIL short-long-run (rc 0, last: refusals: 0 stop 0 counted 0)
  mutation: s/: word == '\/dev\/null';/: true;/ in tools/refusals_parse.dart
  caught by tools/tests/refusals-test.sh: FAIL k1 (rc 1, last: refusals: 12 stop 4 counted 8)
FAIL k5 (rc 1, last: refusals: 13 stop 3 counted 10)
FAIL k6 (rc 1, last: refusals: 13 stop 10 counted 3)
  mutation: s/git (apply|add/git (add/ in tools/brief-check-workers.sh
  caught by tools/tests/brief-check-workers-test.sh: FAIL git-apply (rc 0)

## Mutations by main at 3de2a6ac (stage 3, g2e) and 8b24af48 (g2f), in scratch copies of HEAD, output in the scoping folder/evidence-main/
| mutation | test | result |
|---|---|---|
| 1 STOP not parking | run-wave-refusals-test.sh | caught (3 of 4 cases) |
| 2a result 4 turns a STOP into ok | run-wave-refusals-test.sh | caught (1) |
| 2b turn cap turns a STOP into ok | run-wave-refusals-test.sh | caught (2) |
| 3 sibling not committed | run-wave-refusals-test.sh | caught (1) |
| 4 leftover stops the wave | run-wave-refusals2-test.sh | caught (1) |
| 5 verify-batch passes a missing row | verify-batch-test.sh | caught (1) |
| E1 a review STOP does not end the run STOPPED; E2 the run review is not scanned | run-wave-refusals2-test.sh | caught (1 each) |
| E3 a wave review is not scanned | run-wave-refusals2-test.sh survived; run-wave-refusals3-test.sh (g2f) | caught (1) |
| E4 leftover parks every job | run-wave-refusals2-test.sh | caught (1) (first written version was ineffective) |
| E5 UNKNOWN row accepted, E6 STOP row without an owner line accepted | verify-batch-test.sh | caught |
| E7 a leftover no job allows does not stop the wave | run-wave-refusals2-test.sh | caught |
| A no stop at the start | run-refusals-test.sh, run-wave-refusals3-test.sh | caught (3 of 27; 1 of 2) |
| B told count ignored | same | caught (3; 2 of 2) |
| F the start's own stop not marked told | run-refusals-test.sh survived; run-wave-refusals3-test.sh | caught (1 of 2) |
| C suffix not marked told, D end not marked told | run-refusals-test.sh | caught (1 each) |
| G files never removed, H told file kept | run-refusals-test.sh, run-wave-refusals3-test.sh | caught (G 2 of 27 and 2 of 2; H 1 of 27) |
