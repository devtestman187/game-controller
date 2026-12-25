#!/usr/bin/env bash
# Where a race's step time goes, OLD against NEW, the two taking turns (A B A B ...) so that load on the PC hits both
# alike. OLD is newgame/ of a commit, taken out into <work dir>; NEW is this folder as it stands. Both run
# tests/measure_rally_step.gd; a side without the measuring files of its own gets NEW's. Prints mean (lowest to
# highest) microseconds of each row over the rounds, and whether both ran the same races.
#   GODOT=<console exe> bash newgame/tools/measure-step.sh <old commit> <work dir> <log dir> [rounds]
# <work dir> and <log dir> are folders outside the repository, given as absolute paths.
set -euo pipefail
old_sha=${1:?old commit}
work=${2:?work dir}
logs=${3:?log dir}
rounds=${4:-3}
godot=${GODOT:?set GODOT to the Godot console executable}
new=$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)
short=$(git -C "$new" rev-parse --short "$old_sha")
old="$work/old-$short/newgame"
mkdir -p "$logs"
if [ ! -d "$old" ]; then
	mkdir -p "$work/old-$short"
	git -C "$new/.." archive "$old_sha" newgame | tar -x -C "$work/old-$short"
fi
if [ ! -f "$old/tests/rally/measure_session.gd" ]; then
	cp "$new/tests/measure_rally_step.gd" "$old/tests/"
	for file in measure_step measure_session step_split_probe timed_session timed_track timed_car_items \
			timed_car_edges timed_bump; do
		cp "$new/tests/rally/$file.gd" "$old/tests/rally/"
	done
fi
for dir in "$old" "$new"; do
	# The copy of a commit never changes, so it is imported once; this folder may have new files.
	[ "$dir" = "$old" ] && [ -d "$dir/.godot" ] && continue
	timeout 90 "$godot" --headless --path "$dir" --log-file "$logs/import.log" --import >/dev/null 2>&1
done
outputs=()
for round in $(seq 1 "$rounds"); do
	for side in old new; do
		dir=$old
		[ "$side" = new ] && dir=$new
		log="$logs/$side-$round.log"
		timeout 90 "$godot" --headless --path "$dir" --log-file "$log" \
				--script res://tests/measure_rally_step.gd >/dev/null 2>&1 || { echo "FAILED: $log"; exit 1; }
		if grep -q "SCRIPT ERROR" "$log"; then
			echo "SCRIPT ERROR in $log"
			exit 1
		fi
		outputs+=("$log")
	done
done
echo "OLD $short  NEW $(git -C "$new" rev-parse --short HEAD) + working tree  rounds $rounds  (microseconds)"
awk '
	{ sub(/\r$/, "") }
	FNR == 1 { side = FILENAME; sub(/.*\//, "", side); sub(/-.*/, "", side) }
	$1 == "MEASURE" {
		row = $2; key = side SUBSEP row; value = $3 + 0
		if (!(row in seen)) { seen[row] = 1; order[++count] = row }
		if (!(key in runs) || value < low[key]) low[key] = value
		if (!(key in runs) || value > high[key]) high[key] = value
		sum[key] += value; runs[key]++
	}
	$1 == "RACE" { if (!($2 in race)) race[$2] = $3; else if (race[$2] != $3) differs[$2] = 1 }
	function cell(side, row,    key) {
		key = side SUBSEP row
		if (!(key in runs)) return "-"
		return sprintf("%.1f (%.1f-%.1f)", sum[key] / runs[key], low[key], high[key])
	}
	END {
		printf "%-38s %24s %24s\n", "row", "OLD", "NEW"
		for (i = 1; i <= count; i++)
			printf "%-38s %24s %24s\n", order[i], cell("old", order[i]), cell("new", order[i])
		for (name in differs) other = other " " name
		print (other == "" ? "the same races in every run" : "RACES DIFFER (rules changed, or STEPS):" other)
	}
' "${outputs[@]}"
