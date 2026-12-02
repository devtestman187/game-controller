# tools6 refusal lessons (Dec 1)

Owner, Dec 1: a refused read is recorded, never a stop; "try to ascertain what the worker was attempting to do and try to provide better instructions". Every refusal of tools6 so far came from the three review workers; no coding job was refused. Sources: the `permission_denials` of each raw log (listed by a helper), tools/flash.sh:486-495, docs/briefs/templates/job-review.md, run-review.md.

| log | refused call (cut) | what the worker was attempting | cause |
|---|---|---|---|
| wave2 try 1 (flash-20261201-204829) | Bash `grep -n ... tools/run-stop.sh; echo ---; grep -n ... | head -n 4` | find the line-cap code in run-stop.sh and where run-wave.sh sources the guard | plain `grep` and `echo` are not on the worker allow list (git grep is); the chain made it worse to read |
| wave2 try 1 | Read `E:\AI\game-controller-m17-jobs-flash-20261201-204829-2990188\tools\run-stop.sh` (twice) | read run-stop.sh whole after the grep was refused | absolute path, mistyped: the job tree is `...-m17-jobs\flash-<stamp>` (flash.sh:486-488, cwd at :495); the worker most likely flattened `\` to `-` (inference). No script or template writes that form; the folder never existed |
| wave2 try 2 (flash-20261201-210944) | Bash `cd docs/briefs/m17/tools6 && cat k6.md k1.md k5.md && ... cat k1-report.md` | read the three briefs and two reports in one call | `cat` is not on the allow list (`cd` is); the Read tool was the allowed way |
| wave2 try 2 | Bash `cd docs/briefs/m17/tools6 && cat k5-report.md && ... run-findings.md | tail -60` | the same for the rest | the same (`cat`) |
| run review (flash-20261201-213533) | Bash `git diff <base>..<tip> -- tools/tests/ > "$TEMP/tdiff.txt"; wc -l ...` | size the tests part of the diff before reading it (a redirect to a temp file, then count lines) | `>` redirect outside the tree; the only refused WRITE (owner "Yes", Dec 1) |
| run review | Grep x6 under `E:\AI\game-controller-m17-jobs-flash-20261201-213533-3077293\...` (run-stop.sh, selftest.sh, driver-kit.md, refusals-rules.md, dev-tools.md, the tools6 folder) | search those files for named constants and wording to check report claims | the same flattened absolute path as try 1 |

## What the workers had and lacked
- The review templates named every file repo-relative and said nothing about how to read: no "use Read/Grep", no allowed-command list, no working folder. COMMON.md (with "no absolute paths") reaches coding jobs only; run-review.sh:22 and :112 build review prompts from job-review.md and run-review.md alone (Fable's helpers, two searches).
- The Read tool takes a full path, so the worker must build one; it built it from its working folder and got it wrong in the same way in two separate runs. Nothing told it the folder. That it mangled its own folder is an inference: no script or template writes the hyphen form, and the folder never existed.
- The raw logs keep only the final result record, so a refused read leaves no trace of whether the file was later read some allowed way.

## Instruction fixes (hand commit 2, Dec 1, before stage B; Fable reviewed)
1. tools/flash.sh standing prompt: "Your working folder (this job's copy of the repository) is <exact Windows path>. Name files by their repo-relative path; when a tool needs a full path, use exactly this folder plus the relative path and build no other absolute path." (flash-prompt-test: 2 cases; mutation red.)
2. job-review.md and run-review.md `rules:`: read with the Read tool, search with the Grep tool or git grep (plain grep, cat and echo are not allowed); the folder rule; one command per Bash call, no `;`/`&&` chains, no `>` redirect (`git diff --stat` to size a diff); a refused call is not retried in another form: `not read: <file>` under "Could not check".
3. COMMON.md Read line: the same folder rule for coding jobs.
4. driver-kit.md: the read policy, and the learning step (this table's shape in every hand-back); a review with `not read:` for a file of its change is incomplete.
5. Checker (stage B k14): refused Read/Glob/Grep (any path, `~` and `$HOME` included) and read-only Bash with an outside path are COUNTED.

## What is not a prompt problem
- The refused redirect was the reviewer wanting a count; `git diff --stat` gives it without a file (fix 2).
- No sign of a worked-around refusal: every refused call is a read except the one redirect, and nothing outside the tree was written. The raw logs keep only the final result record, so the order of the later, allowed calls is not visible (wave 2 try 1's report does cite run-stop.sh:9-14, so the file was read some allowed way).
- Under the read policy (k14), the run review's row would be stop 1 (the redirect), counted 6; wave 2 try 1 would be stop 0.
