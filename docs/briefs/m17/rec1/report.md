job: rec1 report — write docs/briefs/m17/rec1/REPORT.md from the numbers below; keep the three owner: lines verbatim at the top
stop: only REPORT.md and this job's report; no other file; run no test
read: docs/briefs/templates/COMMON.md (read every file with the Read tool, one path per call; never cd, find, cat or chain commands) · docs/briefs/m17/rec1/REPORT.md (the three owner: lines now there) · docs/driver-kit.md:140-151 (what a report holds) · docs/briefs/m17/rec1/HANDBACK.md (the stage sections: owner decisions Q30-Q46, flip table, proofs)
owner: Q44 A: "The report brief quotes the three owner: lines verbatim and tells the job to keep them at the top" (owner, Dec 3)
changes: REPORT.md (rewritten; owner lines kept)
tests-first: exempt docs
do:
1 REPORT.md starts with these three lines, verbatim, each on its own line, before anything else:
owner: wave1 git ls-tree refusal accepted as a refused read (recorded, not a stop); the worker's git show --summary was a workaround and is recorded as a breach; if wave-1 REVIEW.md relied on it, that part is re-derived without it.
owner: f1 killed row — the worker stopped on its pre-Q36 120 s brief line; accepted, result applied by Q37 A.
owner: wave4 git check-ignore refusal accepted as a refused read (recorded, not a stop); its item stays 'not read'.
2 Then `# rec1 report` and sections, with these figures (batch-report.sh): runner starts 11 (restarts 10); STOPPED lines 8, 3 of them pauses; HAND-FIX-EVENT 1 (f1, apply-job.sh, Q37/Q38; run-base-test.sh copied whole once, Q38); jobs 10; Sonnet 0 of 10. Jobs (turns/min, all haiku, ladder 1, result 0): c1 13/3 · c2 21/5 · c3 47/8 (over cap 35, accepted) · c4 20/1 · c5 20/1 · f1 killed as hung, result applied by hand (class brief/gate) · f2 19/7 · f3 39/4 (over cap 35, accepted) · f4 22/2 · f5 11/1. Failure classes: c3-c5 combined check (missing fixture stubs): brief; f1: brief/gate. First start 10:13:51, last log line 15:33:46 (wall about 5 h 20 min). Reviews: wave1 6, wave2 7, wave3 6, wave4 10, wave5 2, wave6 2, wave7 2 findings; run review 5 must (all fixed: f3, f4, f5; old-code proofs in HANDBACK.md), 7 should, 8 could; minors on docs/code-health.md. Refusals: wave1 and wave4 review reads (STOP rows, owner lines above); f1 killed row. Full selftest: 70/70 PASS, 601 s, at 1ca541f5. check.sh: added by batch-close (full check line in run.log). Fixed, unverified: none (tools only). Proposed lessons: 0. Costs: not in this file (owner rule: dollar costs only in usage-review/).
3 Add a 5-line improvement analysis (wall over 1 hour; proposals only), and the line `no background command of mine is still running` last.
4 No Dart files: say dart analyze has nothing to check.
allow: docs/briefs/m17/rec1/REPORT.md · docs/briefs/m17/rec1/report-report.md
check: format
turns: 35
expected-min: 25
report: docs/briefs/m17/rec1/report-report.md
