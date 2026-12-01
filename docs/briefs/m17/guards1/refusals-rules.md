# tools/refusals.dart: the rules (guards1 g1; read this, do not widen it)

Usage: `dart tools/refusals.dart <log> [--job <name>] [--tree <dir>]`. Job defaults to the log's file name without extension; --tree is the job's worktree (default: none, so every absolute path is outside).

## Input
The log is a flash/claude worker result: one JSON object, text lines before it allowed (find the first line that starts with `{`, parse from there to the end of the file). Fields used: `permission_denials` (list of `{tool_name, tool_input}`), `num_turns`, `duration_ms`.
Only `tool_name` and `tool_input` are ever read from a denial.

## Output (stdout, nothing else)
One line per denial, in order: `<job> <CLASS> <text>` where CLASS is COUNTED or STOP, and text is the exact command on ONE line (each newline in it replaced by the two characters `\n`), cut at 300 characters. For a tool other than Bash the text is `<ToolName> <file_path or pattern>` (for Glob/Grep with a path: `<ToolName> <pattern> in <path>`).
Last line: `refusals: <n> stop <s> counted <c>`.
UNKNOWN (never reported as zero): print only `refusals: UNKNOWN <reason>` when the file is missing or unreadable, no JSON object is found or it does not parse, the JSON has no `permission_denials` field, or num_turns <= 2 while duration_ms > 300000 (a resumed session's JSON covers only its last resume).
Exit code: 0 when stop is 0 and not UNKNOWN; 1 when stop > 0; 2 for UNKNOWN. A usage error exits 3.

## Class of a Bash denial: fail-closed
COUNTED only when ALL of these hold; anything else, and anything the parser does not understand (unbalanced quote, empty command, unterminated `$(`), is STOP.
1. Split the command into simple commands at `|`, `||`, `&&`, `;`, `&` and newline, outside quotes, and also split inside every `$( ... )` and backtick pair (also inside double quotes; inside single quotes nothing is special). Every simple command must pass 2-6.
2. Strip leading words only if they are `cd`'s; no other prefix. A word `NAME=value` (letters, digits, underscore, then `=`) before the command name makes it STOP; `env`, `export`, `set` as the command are STOP.
3. The command name (first word, after removing quotes) must be one of: grep egrep rg cat head tail cut sort uniq wc echo ls tr diff file stat printf true awk find sed cd xargs git flutter dart, or a path `tools/<name>.sh` (or `bash tools/<name>.sh`).
4. Per-name limits (STOP when broken): `sed`: no option containing `i` as a short flag (`-i`, `-ni`, `-i.bak`, `--in-place`); `find`: no `-delete`, `-exec`, `-execdir`, `-ok`, `-fprint`; `awk`: STOP when its program (the first non-option word) contains `>`, `system(`, `getline` or `|`; `xargs`: its inner command (the words after xargs options) must itself pass 3-4 (otherwise, or when there is none, STOP); `git`: the word after `git` must be one of grep log diff show status ls-files and no word of the command may be `--output`, start with `--output=`, or be `-c`; `flutter`: only `flutter test`; `dart`: only `dart test` and `dart analyze` (so `dart format` is STOP); `cd`: see 6.
5. Redirects: the only allowed redirects are `2>&1` and `>/dev/null`, `1>/dev/null`, `2>/dev/null`, `&>/dev/null` (with or without a space after the `>`). Any other `>`, `>>`, `<` input redirect to a file or here-doc `<<` outside quotes is STOP. A `>` inside single or double quotes is just text (`grep "a > b" f` is COUNTED).
6. Paths: a word is a path candidate when, after removing quotes, it starts with `/`, `~`, `$HOME`, `${HOME}`, `\`, a drive letter plus colon, or contains a `..` segment. Exempt from the check: the first non-option word of grep egrep rg sed awk (the pattern or script), and any word that follows `-e`, `-E` after grep/egrep/rg/sed, and options starting with `-`. Normalize before judging: backslash to slash, drop a single leading `/` before a drive letter, lower-case the drive letter, msys `/e/...` is `e:/...`. A candidate passes only when --tree was given and the normalized path is the tree or below it. `..`: keep a depth counter per command, starting 0; each `cd <relative dir>` adds the number of segments, each `cd ..` (or `..` segment in a path) subtracts one; going below 0 is STOP (`cd ..` at depth 0 is STOP). `cd` with no argument, `cd -`, `cd ~`, `cd $HOME` or an absolute `cd` outside the tree is STOP; an absolute `cd` inside the tree resets depth to 0 (a path under the tree needs no relative depth).
   A word with `$VAR`, `${...}` or `$(` that is a candidate start is STOP, except `$(` handled by 1.

## Class of a non-Bash denial (no command)
`Read`, `Glob`, `Grep`: COUNTED only when the path (`file_path`, or `path`; no path at all means the tree itself) normalizes under --tree or is relative without a leading `..` climb; otherwise STOP. `Write`, `Edit`, `NotebookEdit` and every other tool name: STOP.

## Cases in docs/briefs/m17/guards1/fixtures
`expected.tsv` (name, tree, refusals, stop, counted, exit) for the real and synthetic logs; `expected-syn-*.txt` list the class of each denial in order (syn-counted, syn-stop, syn-mixed). `empty`, `short-quick` and `prefix` are in expected.tsv too. Plus these, to check by hand in the self-test, each printing `refusals: UNKNOWN` and exit 2: `nofield.json`, `short-long-run.json`, `broken.json`, and a path that does not exist.
