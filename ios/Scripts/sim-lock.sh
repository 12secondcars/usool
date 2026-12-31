#!/bin/bash
# One simulator run at a time per checkout: every target that uses build/DerivedData or build/test-ios takes this lock.
#
#   sim-lock.sh <label> <command> [args...]
#
# The lock is the directory $BUILD/.sim-run.lock (mkdir is atomic) holding the owner's pid, its start time and label.
# If another live run holds it, this one FAILS FAST (exit 73) and names the owner, so two runs never overwrite each
# other's build products or results. (It does not wait: a full audit takes two hours.) A lock whose owner has died,
# or whose pid now belongs to a different process, is stale and is taken over. INT and TERM go to the command and
# the lock is released on every way out. Exit status: the command's, 130 or 143 after a signal.
set -u
label=$1; shift
build=${BUILD:-build}
lock="$build/.sim-run.lock"
mkdir -p "$build"

started() { ps -o lstart= -p "$1" 2>/dev/null; }

take() {
    mkdir "$lock" 2>/dev/null || return 1
    echo $$ > "$lock/pid"; started $$ > "$lock/started"; echo "$label" > "$lock/label"
}

# A lock directory with no pid yet is one another run has just made with mkdir and not yet filled in (take() is two
# steps). It is held, not stale, while it is younger than a few seconds.
is_fresh() { [ $(( $(date +%s) - $(stat -f %m "$lock" 2>/dev/null || echo 0) )) -lt 10 ]; }

if ! take; then
    owner=$(cat "$lock/pid" 2>/dev/null)
    if [ -z "$owner" ] && [ -d "$lock" ] && is_fresh; then
        echo "sim-lock: another run is taking the lock just now; '$label' did not start." >&2
        exit 73
    fi
    if [ -n "$owner" ] && kill -0 "$owner" 2>/dev/null && [ "$(started "$owner")" = "$(cat "$lock/started" 2>/dev/null)" ]; then
        echo "sim-lock: '$(cat "$lock/label" 2>/dev/null)' (pid $owner) is already running a simulator job on $build/." >&2
        echo "Wait for it to finish, or stop it. This run ('$label') did not start." >&2
        exit 73
    fi
    echo "sim-lock: taking over a stale lock (owner pid ${owner:-unknown} is gone)" >&2
    rm -rf "$lock"
    take || { echo "sim-lock: another run took the lock first; '$label' did not start." >&2; exit 73; }
fi

child=
release() { trap - EXIT INT TERM; [ "$(cat "$lock/pid" 2>/dev/null)" = "$$" ] && rm -rf "$lock"; }
on_signal() {
    trap '' INT TERM
    [ -n "$child" ] && { kill -TERM -- "-$child" 2>/dev/null; wait "$child" 2>/dev/null; }
    exit "$1"
}
trap release EXIT
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
set -m
"$@" &
child=$!
wait "$child"
status=$?
child=
exit "$status"
