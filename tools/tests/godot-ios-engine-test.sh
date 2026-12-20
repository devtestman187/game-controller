#!/usr/bin/env bash
# Tests tools/godot-ios-engine.py (the iOS engine package tool of the Godot trial) with tiny made-up
# Mach-O objects in BSD ar archives and a fake .tpz. Cases: _main removed and the symbol table rebuilt;
# _main defined exactly once; a reference left only to the removed object fails (from the same archive,
# or from MoltenVK); _main left in AccessKit fails; zip shape, ios-arm64 only, 1980 timestamps, identical
# bytes twice; private externs listed in the table, undefined and non-external symbols left out; a non-Mach-O
# member named in the error; --split-dir writes one zip per xcframework with the same bytes; every rebuilt
# member header starts at 0 mod 8; the 50 MiB warning and 100 MiB error (limits settable in the test).
# Runs tools/tests/godot_ios_engine_test.py with python3 if present, else python. The Python file prints
# PASS <case> / FAIL <case> per case and the exit code is 1 on any fail.
#
#   bash tools/tests/godot-ios-engine-test.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
if python3 -c 'import sys' >/dev/null 2>&1; then py=python3; else py=python; fi
"$py" tools/tests/godot_ios_engine_test.py
exit $?
