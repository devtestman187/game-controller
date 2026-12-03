# kit1 review verdicts

## Wave 2 (k5)
- brief-check-test.sh:149-152 case 12 passes on the old code - invalid - negative control of the pair; dirty-missing (case 11) is the red case and fails on the old code, and the spec's red-first pair is exactly this (fixture dirty-named: no line). No fix job.
- brief-check-imports.sh:54-70 dirty_check is a second rule in the imports file - minor - the spec allowed the same file while it stays under 80 lines (70 lines); code-health.
- brief-check-imports.sh:1-2 header sentence breaks mid-clause - minor - code-health.
- brief-check-imports.sh:5-6 header list omits warn, jobs, job_wave - minor - code-health.
- brief-check-imports.sh:62,67 flag name hit - minor - code-health.
- k5-report.md:63 "Nothing is staged or committed" is stale - invalid - worker report, a record of what the worker saw.
- k5-report.md:29 line count 69 vs 70 - invalid - worker report.
- Decision: folder allow vs file inside it is not flagged (exact match, as briefed) - noted, owner call, not fixed in kit1.
