# kit1 driver notes
- start: base a5bdfaf1; K-d before: brief-check-workers-test.sh serial 59 s (under 100 s).
- briefs: k1 k3 k4 | k2 k5 kr | ka k6 (kr and ka split K-c/K-a/K-b by file: run-refusals+tests vs check.sh+driver-kit; spec said one job, 7+ test files made it too big). Draft text for k1 is the committed file fable-review-draft.md (the worker cannot read outside the worktree).
- brief-check ok, dry-run ok. next: commit briefs, start runner with RUN_PAUSE_AFTER_WAVE=1.
