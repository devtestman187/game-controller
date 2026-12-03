# kit1 k2: the kit lines, exact text and where each goes (owner decisions of Dec 2)

Insert each line once, as one bullet (`- `) at the end of the named section, text exactly as quoted (the key phrase is what the check greps). Sections are those of docs/driver-kit.md (`## 2.` ... `## 12.`); "agent file" is .claude/agents/thumb-batch.md.

## docs/driver-kit.md
- K4, end of `## 2.` — `allow: and read: cover every file a job's tests run through and every file the change must touch.` Key: `tests run through`
- K6, end of `## 2.` — `Workers run tests only via `bash tools/tests/sim-test.sh` (or the job's named runner) and format via `bash tools/fmt.sh`; they never use `dart run` or plain `dart format` (brief-check rule worker-cmd).` Key: `never use `dart run``
- K9, end of `## 2.` — `A brief that asks for "the red run" names the runner allowed to produce it.` Key: `names the runner allowed`
- K10, end of `## 2.` — `The allow: line counts as brief content: a wrong allow: is a brief fault.` Key: `a wrong allow: is a brief fault`
- K13, end of `## 2.` — `Spec and mockup runs are 50 turns or fewer; split them if longer.` Key: `Spec and mockup runs`
- K15, end of `## 2.` — ``dirty: <paths>` names every file in allow: that a job of an earlier wave also has in allow:; without it brief-check WARNs `dirty-target`.` Key: `dirty-target`
- K2, end of `## 7.` — `A stop caused by a wrong brief: main and Fable agree the cause and the fix, correct the brief, continue and tell the owner after; the owner decides only on disagreement or high risk.` Key: `stop caused by a wrong brief`
- K5, end of `## 7.` — `A hand fix on a file the job already changed (a dirty target) is named in the brief with how it lands: an exact in-place edit plus the HAND-FIX lines of section 6, never a `--force` whole-file copy and no chained writes; main and Fable agree the route and the owner is notified.` Key: `dirty target`
- K8, end of `## 12.` — `A batch REPORT.md is written by a runner job from a brief that holds the numbers, never by the driver or main.` Key: `written by a runner job`

## .claude/agents/thumb-batch.md (agent file)
- K0, end of the `## Never` section — `A refused READ is recorded and never stops a job; after each batch the hand-back lists every refusal with what the worker was attempting and an instruction fix.` Key: `refused READ is recorded`
- K1, end of the `## Never` section — `A refused write to a temp file: main and Fable judge it; low risk: handle it and tell the owner after; no safe path: the owner.` Key: `refused write to a temp file`
- K3, end of the `## Never` section — `Drivers never clear or restore job files by hand.` Key: `never clear or restore job files by hand`
- K7, end of the `## Steps` section — `Driver notes are written with the Edit tool only, with no echo, redirect or `bash -c`.` Key: `Edit tool only`
- K11, end of the `## Never` section — `A permission prompt in a batch means stop and report, never a re-run.` Key: `permission prompt in a batch`
- K12, end of the `## Steps` section — `The 100k hand-off is a hard stop.` Key: `100k hand-off is a hard stop`
- K14, end of the `## Report and hand-back` section — `Batch-session mode: when the batch runs as its own app session, the hand-back is a file `<batch>/HANDBACK.md` plus a note to main of 6 lines or fewer, sent with SendMessage; the session never pushes, tags, builds or spawns thumb-verify.` Key: `Batch-session mode`
