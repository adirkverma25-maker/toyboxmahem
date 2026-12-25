#!/bin/sh
# Keep live profiles and campaign rewards untouched.
set -eu
cd "$(dirname "$0")/.."
GD=${GODOT:-godot}
scratch=$(mktemp -d)
export XDG_DATA_HOME="$scratch/story-test"
echo "Test logs in $scratch"
run_check() {
    name=$1
    marker=$2
    shift 2
    log="$scratch/$name.log"
    if ! timeout 300 "$GD" --headless --fixed-fps 30 "$@" >"$log" 2>&1 ||
       grep -qE 'SCRIPT ERROR|^FAIL' "$log" || ! grep -Fq "$marker" "$log"; then
        grep -E 'SCRIPT ERROR|^FAIL|^\[story' "$log" || true
        echo "Check $name failed. See $log" >&2
        exit 1
    fi
    echo "$name passed"
}
run_check saves '[story-save] failures=0' res://tools/test_story_save.tscn
for index in 0 1 2 3 4 5 6 7 8 9 10 11 12 13; do
    run_check "chapter-$index" '[story] failures=0' -- --screen=story:"$index"
done
# Each test boots one chapter. Chapter 2 reports elapsed time through binding.
awk '
/^\[campaign-clock\]/ {
    chapters++
    total += $3
    if ($2 < 2) scroll += $3
    if ($2 == 2) scroll += $4
}
/^\[pace\]/ { stages[$2, $3] = 1 }
END {
    for (key in stages) count++
    printf "%d chapters, %d stages, simulated seconds to Scroll %.1f and ending %.1f\n", chapters, count, scroll, total
    if (chapters != 14 || count != 46) exit 1  # chapters 0-1 and 5-7 missions + set pieces (chapters 2-4 and 8-13 are journeys)
}' "$scratch"/chapter-*.log
