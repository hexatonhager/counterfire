#!/bin/bash
## Run the Counterfire timing suites one after the other, never together.
##
## Room rule: this box has 2 shared cores. Two Godot processes that measure time
## run side by side, both hit their time limit, and both pass when run alone. So
## the timing suites go in order, and the numbers from a run that shared the box
## mean nothing.
##
## This runner holds a lock while it works, so a second copy waits for the first
## one to finish instead of starting a suite beside it. The lock also covers a
## hand-started suite only if that suite is started through this script.
##
## Each suite gets a fresh XDG_DATA_HOME, so no Godot cache from another run is
## shared. The size cost suite does not rewrite docs/cf-size-cost.md here: the
## runner leaves the tree clean (CF_NO_DOC_WRITE=1).
##
## Exit 0 only when every suite passed. A suite that exits 0 but prints a failed
## check still fails the run, because the frame budget suite has had that bug.
##
## Run: tools/run_cf_timing_suites.sh
## One suite only: tools/run_cf_timing_suites.sh run_cf_frame_budget_tests

set -u

GODOT="${GODOT:-/mnt/archil/buffy/home/tools/Godot_v4.7.2-stable_linux.x86_64}"
if [ ! -x "$GODOT" ]; then
	GODOT="$(command -v godot4 || command -v godot || true)"
fi
if [ -z "$GODOT" ] || [ ! -x "$GODOT" ]; then
	echo "TIMING SUITES: no Godot binary found. Set GODOT=/path/to/godot"
	exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOCK="${TMPDIR:-/tmp}/cf-timing-suites.lock"
OUT_DIR="${TMPDIR:-/tmp}"

exec 9>"$LOCK"
if ! flock -w 1200 9; then
	echo "TIMING SUITES: another run held the lock for 20 minutes. Nothing ran."
	exit 2
fi

STATUS=0

run_suite() {
	local name="$1"
	local out="$OUT_DIR/cf-$name.log"
	local data
	data="$(mktemp -d)"
	echo "=== $name (alone, in order) ==="
	XDG_DATA_HOME="$data" CF_NO_DOC_WRITE=1 timeout 280 "$GODOT" --headless --path "$ROOT" -s "res://tests/$name.gd" 2>&1 | tee "$out"
	local rc="${PIPESTATUS[0]}"
	rm -rf "$data"
	if [ "$rc" -ne 0 ]; then
		echo "TIMING SUITE FAILED: $name (exit $rc)"
		STATUS=1
	elif grep -qE "FAILED: |FAILURES: [1-9]" "$out"; then
		echo "TIMING SUITE FAILED: $name (log reports a failed check)"
		STATUS=1
	else
		echo "TIMING SUITE PASSED: $name"
	fi
}

if [ "$#" -gt 0 ]; then
	for s in "$@"; do
		run_suite "$s"
	done
else
	# Order matters: the smaller battle first, then the 384 stress runs, so the
	# box is idle for each measurement.
	run_suite run_cf_frame_budget_tests
	run_suite run_cf_size_cost_tests
fi

if [ "$STATUS" -eq 0 ]; then
	echo "TIMING SUITES: ALL PASS"
else
	echo "TIMING SUITES: FAILED"
fi
exit "$STATUS"
