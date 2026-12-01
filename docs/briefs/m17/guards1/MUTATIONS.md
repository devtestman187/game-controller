# guards1 mutations (each rule broken on the committed code, the test must fail; file restored with git checkout)

  mutation: s/turns <= _resumedMaxTurns \&\& durationMs > _resumedRunMs/false/ in tools/refusals.dart
  caught by tools/tests/refusals-test.sh: FAIL short-long-run (rc 0, last: refusals: 0 stop 0 counted 0)
  mutation: s/: word == '\/dev\/null';/: true;/ in tools/refusals_parse.dart
  caught by tools/tests/refusals-test.sh: FAIL k1 (rc 1, last: refusals: 12 stop 4 counted 8)
FAIL k5 (rc 1, last: refusals: 13 stop 3 counted 10)
FAIL k6 (rc 1, last: refusals: 13 stop 10 counted 3)
  mutation: s/git (apply|add/git (add/ in tools/brief-check-workers.sh
  caught by tools/tests/brief-check-workers-test.sh: FAIL git-apply (rc 0)
