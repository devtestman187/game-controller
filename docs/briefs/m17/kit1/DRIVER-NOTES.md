# kit1 driver notes
- start: base a5bdfaf1; K-d before: brief-check-workers-test.sh serial 59 s (under 100 s).
- briefs: k1 k3 k4 | k2 k5 kr | ka k6 (kr and ka split K-c/K-a/K-b by file: run-refusals+tests vs check.sh+driver-kit; spec said one job, 7+ test files made it too big). Draft text for k1 is the committed file fable-review-draft.md (the worker cannot read outside the worktree).
- brief-check ok, dry-run ok. briefs committed 7f1311c7, runner started (epoch 1796262117).
- wave 1: k3 committed 903c2c6e, k4 committed e7645647 (43 turns, over cap, accepted by runner). k1 PARKED: refused Write and Edit on .claude/agents/fable-review.md in the job worktree (REFUSAL STOP). class: environment (worker permissions refuse writes under .claude/). k2 (thumb-batch.md) and k6 (.claude/agents, .claude/skills) will hit the same refusal.
- STOP per rules: a refused write is not re-run or worked around; handed back to main for the owner. k1 patch saved in the runner work dir (parked-k1.patch). No restart done.
