#!/bin/bash
# Runs every tests/*.sh, several at once, and prints each file's output together at the end.
# Run: .github/run-tests.sh [how many at once]   (default: one for each CPU core)
cd "$(dirname "$0")/.." || exit 1
LOGS=$(mktemp -d); trap 'rm -rf "$LOGS"' EXIT
export LOGS
# Largest file first: the largest ones take longest, and one started last would run alone at the end.
ls -S tests/*.sh | xargs -P "${1:-$(getconf _NPROCESSORS_ONLN)}" -n 1 bash -c '
  name=$(basename "$1"); result=ok
  bash "$1" > "$LOGS/$name" 2>&1 || { result=FAIL; touch "$LOGS/$name.failed"; }
  echo "$result $1 (${SECONDS}s)"' _
ran=$(ls "$LOGS" | grep -c "\.sh$") all=$(ls tests/*.sh | wc -l)
for t in tests/*.sh; do echo; echo "== $t"; cat "$LOGS/$(basename "$t")"; done
echo
[ "$ran" -eq "$all" ] || { echo "only $ran of $((all)) test files ran"; exit 1; }
failed=$(cd "$LOGS" && ls | sed -n 's|\(.*\)\.failed$|tests/\1|p')
[ -z "$failed" ] || { echo "failed:"; echo "$failed"; exit 1; }
echo "all $ran test files passed"
