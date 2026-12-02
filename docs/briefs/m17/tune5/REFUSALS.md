| job | kind | worker log | total | counted | stop |
|---|---|---|---|---|---|
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t4 | job | /tmp/flash-20261202-071743-3240.log | 0 | 0 | 0 |
| t1a | job | /tmp/flash-20261202-071717-2990.log | 1 | 0 | 1 |
| wave1 | review | /tmp/flash-20261202-072823-10763.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0 | job | /tmp/flash-20261202-074222-2684.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0 | job | /tmp/flash-20261202-081216-1786.log | 3 | 0 | 3 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t0b | job | /tmp/flash-20261202-082642-1917.log | 0 | 0 | 0 |
| t0 | job | /tmp/flash-20261202-082908-5023.log | 0 | 0 | 0 |
| wave1-t0b | review | /tmp/flash-20261202-082846-4731.log | 1 | 0 | 1 || t1a | job | /tmp/flash-20261202-083911-38139.log | 0 | 0 | 0 |
| wave2 | review | /tmp/flash-20261202-083850-37760.log | 0 | 0 | 0 |
| t1b | job | /tmp/flash-20261202-085318-107840.log | 0 | 0 | 0 |
| wave3 | review | /tmp/flash-20261202-085257-107523.log | 0 | 0 | 0 |
| t2a | job | /tmp/flash-20261202-090838-177892.log | 0 | 0 | 0 |
| wave4 | review | /tmp/flash-20261202-090715-177174.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2b | job | /tmp/flash-20261202-104416-72401.log | 0 | 0 | 0 |
| wave5 | review | /tmp/flash-20261202-104354-72064.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2c | job | /tmp/flash-20261202-112710-71556.log | 1 | 0 | 1 |
| wave6 | review | /tmp/flash-20261202-112649-71229.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| t2c | job | /tmp/flash-20261202-113818-3359.log | 0 | 0 | 0 |
| t3a | job | /tmp/flash-20261202-115419-75134.log | 0 | 0 | 0 |
| wave7 | review | /tmp/flash-20261202-115358-74762.log | 0 | 0 | 0 |
| t3b | job | /tmp/flash-20261202-121148-149023.log | 1 | 1 | 0 |
| wave8 | review | /tmp/flash-20261202-121126-148590.log | 0 | 0 | 0 |
| wave9 | review | /tmp/flash-20261202-122755-222178.log | 0 | 0 | 0 |
| run-review | review | /tmp/flash-20261202-123028-223524.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| f1 | job | /tmp/flash-20261202-130140-3069.log | 1 | 1 | 0 |
| f2 | job | /tmp/flash-20261202-131515-71617.log | 0 | 0 | 0 |
| f3 | job | /tmp/flash-20261202-131637-72405.log | 0 | 0 | 0 |
| wave10 | review | /tmp/flash-20261202-131454-71289.log | 0 | 0 | 0 |
| wave11 | review | /tmp/flash-20261202-133205-143580.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r1 | job | /tmp/flash-20261202-135544-4238.log | 0 | 0 | 0 |
| wave12 | review | /tmp/flash-20261202-135831-6128.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r2 | job | /tmp/flash-20261202-140623-3929.log | 0 | 0 | 0 |
| r3 | job | /tmp/flash-20261202-140938-6165.log | 0 | 0 | 0 |
| wave13 | review | /tmp/flash-20261202-140755-5267.log | 0 | 0 | 0 |
| wave14 | review | /tmp/flash-20261202-141119-7608.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r4 | job | /tmp/flash-20261202-141739-4875.log | 0 | 0 | 0 |
| wave15 | review | /tmp/flash-20261202-141906-6164.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| r5 | job | /tmp/flash-20261202-142706-5138.log | 0 | 0 | 0 |
| wave16 | review | /tmp/flash-20261202-142838-6451.log | 0 | 0 | 0 |
| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |
| f4 | job | /tmp/flash-20261202-144126-3884.log | 0 | 0 | 0 |
| r6 | job | /tmp/flash-20261202-145427-71468.log | 0 | 0 | 0 |
| wave17 | review | /tmp/flash-20261202-145406-71178.log | 0 | 0 | 0 |
| wave18 | review | /tmp/flash-20261202-145612-72992.log | 0 | 0 | 0 |

owner: wave1-t0b STOP row (a review worker ran a command with a `SELFTEST_ONLY=x-test.sh` prefix). Cause: the t0b brief, step 2 (commit f959cb2d, line 9 of t0b.md), said "first run `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` on the old file (the case must FAIL) ... then run it again the same way". Brief fixed in f40f9969 (no env prefix). Standing owner rule Dec 2: "For issues caused by an incorrect driver brief, you may correct and continue without my intervention. Only stop and ask if you cannot come to an agreement with fable or if you both deem the risk to be high", applied by main + Fable, owner told after.
