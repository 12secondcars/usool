#!/bin/bash
# Tests for ios/Scripts/sim-lock.sh. No simulator: the "command" is a shell snippet. Run: ios/Scripts/tests/test-sim-lock.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
lock_script="$here/../sim-lock.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fails=0
check() {  # <name> <expected> <actual>
    if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected $2, got $3"; fails=$((fails + 1)); fi
}
run() { BUILD="$work/b" "$lock_script" "$@" >/dev/null 2>&1; echo $?; }
reset() { rm -rf "$work/b"; mkdir -p "$work/b"; }

# 1. Free lock: the command runs and its status comes back; the lock is released.
reset
check "free lock runs the command" 7 "$(run t1 bash -c 'exit 7')"
check "lock released afterwards" "no" "$([ -e "$work/b/.sim-run.lock" ] && echo yes || echo no)"

# 2. A live owner: the second run fails fast with 73.
reset
BUILD="$work/b" "$lock_script" holder sleep 5 >/dev/null 2>&1 &
holder=$!
for _ in $(seq 1 50); do [ -s "$work/b/.sim-run.lock/started" ] && break; sleep 0.1; done
check "a live owner makes the second run exit 73" 73 "$(run t2 true)"
kill "$holder" 2>/dev/null; wait "$holder" 2>/dev/null

# 3. The race: a lock directory just made by another run, whose pid is not written yet, is held, not stale.
reset
mkdir "$work/b/.sim-run.lock"
check "a fresh lock directory with no pid yet is held (exit 73)" 73 "$(run t3 true)"
check "and it was not removed" "yes" "$([ -d "$work/b/.sim-run.lock" ] && echo yes || echo no)"

# 4. An old lock directory with no pid is stale and is taken over.
reset
mkdir "$work/b/.sim-run.lock"
touch -t 202001010000 "$work/b/.sim-run.lock"
check "an old lock directory with no pid is taken over" 0 "$(run t4 true)"

# 5. A dead owner is stale and is taken over.
reset
mkdir "$work/b/.sim-run.lock"
echo 999999 > "$work/b/.sim-run.lock/pid"; echo "Thu Jan  1 00:00:00 1970" > "$work/b/.sim-run.lock/started"
check "a dead owner's lock is taken over" 0 "$(run t5 true)"

[ "$fails" -eq 0 ] && echo "test-sim-lock: all passed" || { echo "test-sim-lock: $fails failed"; exit 1; }
