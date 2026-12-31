#!/bin/bash
# Runs a command against a simulator made for this run alone, and deletes it afterwards, pass or fail.
#
#   with-temp-simulator.sh <label> <command> [args...]
#
# Environment: SIM (device name, default "iPhone 17") and SIM_RUNTIME (the exact runtime identifier the snapshot
# baselines are recorded on, set by the Makefile). The script fails if that runtime is not installed.
#
# The device is called usool-test-<label>-<pid>. The command sees its UDID in $USOOL_SIM_UDID. On exit the script
# shuts down and deletes that device by UDID, and the "Clone N of <name>" devices xcodebuild's parallel testing made
# from it. xcodebuild keeps those clones in its own device set ("testing", ~/Library/Developer/XCTestDevices), not in
# the default one. INT and TERM are passed on to the command (its whole process group), the script waits for it,
# cleans up, and exits 130 or 143. Otherwise the exit status is the command's.
#
# Memory guard (this Mac has 16 GB and has crashed under pressure). Free memory comes from `memory_pressure`, or from
# USOOL_MEM_FREE_CMD (a command that prints a whole percentage; tests feed it low values). Before it starts, below
# USOOL_MEM_START_MIN percent free (default 40) it refuses (exit 75) and lists the 5 processes using the most memory. While the command runs, a
# watcher checks every USOOL_MEM_INTERVAL seconds (default 15); below USOOL_MEM_STOP_MIN percent (default 10) twice in a row it stops the run:
# TERM to the command, KILL after USOOL_MEM_GRACE seconds (default 30), the usual cleanup, a list of the 10 biggest
# processes, exit 75. USOOL_MEM_GUARD=off turns both checks off. CI sets lower thresholds (7 GB runners); the defaults are for the 16 GB Mac. The watcher is stopped on every way out.
#
# Before it creates a device it deletes usool-test-* devices (and their clones) whose recorded pid, the number at the
# end of the name, is no longer running: the leftovers of a run killed with SIGKILL or a crash. A device whose pid is
# alive belongs to another live run and is never touched.
set -u
label=$1; shift
sim=${SIM:-iPhone 17}
runtime=${SIM_RUNTIME:-}
name="usool-test-$label-$$"
sets=(default testing)

# simctl against a device set: "default" is the stock one, "testing" is where parallel-testing clones live.
sc() {
    local set=$1; shift
    if [ "$set" = testing ]; then xcrun simctl --set testing "$@" 2>/dev/null; else xcrun simctl "$@" 2>/dev/null; fi
}

# Prints "<set> <udid> <name>" for every device whose name matches the regular expression $1.
devices_matching() {
    local set
    for set in "${sets[@]}"; do
        sc "$set" list -j devices | python3 -I -c '
import json, re, sys
pattern, set_name = re.compile(sys.argv[1]), sys.argv[2]
listing = sys.stdin.read().strip()  # empty when the device set does not exist yet, as on a fresh CI runner
for devices in (json.loads(listing)["devices"].values() if listing else []):
    for d in devices:
        if pattern.search(d["name"]):
            print(set_name, d["udid"], d["name"])' "$1" "$set"
    done
}

remove_device() {  # <set> <udid>
    sc "$1" shutdown "$2" >/dev/null
    sc "$1" delete "$2" >/dev/null
}

sweep_dead_runs() {
    local set udid dname pid
    devices_matching '^(Clone [0-9]+ of )?usool-test-.+-[0-9]+$' | while read -r set udid dname; do
        pid=${dname##*-}
        if ! kill -0 "$pid" 2>/dev/null; then
            echo "with-temp-simulator: deleting '$dname' left by a run that is gone (pid $pid)" >&2
            remove_device "$set" "$udid"
        fi
    done
}

[ -n "$runtime" ] || { echo "with-temp-simulator: SIM_RUNTIME is not set (the Makefile sets it)" >&2; exit 2; }
installed=$(xcrun simctl list -j runtimes | python3 -I -c '
import json, sys
print("yes" if any(r["identifier"] == sys.argv[1] and r.get("isAvailable", True)
                   for r in json.load(sys.stdin)["runtimes"]) else "no")' "$runtime")
if [ "$installed" != yes ]; then
    echo "with-temp-simulator: runtime $runtime is not installed. The snapshot baselines are recorded on it;" \
         "install it in Xcode > Settings > Components, or change SIM_RUNTIME in the Makefile with the baselines." >&2
    exit 2
fi
devtype=$(xcrun simctl list -j devicetypes | python3 -I -c '
import json, sys
for t in json.load(sys.stdin)["devicetypes"]:
    if t["name"] == sys.argv[1]:
        print(t["identifier"]); break' "$sim")
[ -n "$devtype" ] || { echo "with-temp-simulator: no device type named '$sim'" >&2; exit 2; }

free_percent() {
    if [ -n "${USOOL_MEM_FREE_CMD:-}" ]; then bash -c "$USOOL_MEM_FREE_CMD"
    else memory_pressure 2>/dev/null | awk '/free percentage/ { gsub("%", "", $NF); print $NF; exit }'; fi
}
top_processes() {  # <count>
    ps -Ao rss=,pid=,comm= | sort -rn | head -n "$1" | awk '{ n = split($3, p, "/"); printf "  %6.0f MB  pid %s  %s\n", $1 / 1024, $2, p[n] }'
}
guard=${USOOL_MEM_GUARD:-on}
start_min=${USOOL_MEM_START_MIN:-40}
stop_min=${USOOL_MEM_STOP_MIN:-10}
if [ "$guard" != off ]; then
    free=$(free_percent)
    if [ -n "$free" ] && [ "$free" -lt "$start_min" ]; then
        echo "with-temp-simulator: only $free% of memory is free (needs $start_min%), so the run does not start." >&2
        echo "Close something and try again, or set USOOL_MEM_GUARD=off. The 5 processes using the most memory:" >&2
        top_processes 5 >&2
        exit 75
    fi
fi

sweep_dead_runs

udid=$(xcrun simctl create "$name" "$devtype" "$runtime") || { echo "with-temp-simulator: create failed" >&2; exit 2; }
child=
watcher=
reason=

stop_watcher() {
    if [ -n "$watcher" ]; then kill -TERM -- "-$watcher" 2>/dev/null; wait "$watcher" 2>/dev/null; watcher=; fi
}

cleanup() {
    trap - EXIT INT TERM USR1
    stop_watcher
    remove_device default "$udid"
    # Clones xcodebuild made from this device: in the testing set, and (never seen, but harmless) in the default one.
    devices_matching "^Clone [0-9]+ of $name\$" | while read -r set clone _; do remove_device "$set" "$clone"; done
}

# Pass a signal to the command's whole process group, wait for it, then exit with the conventional status.
on_signal() {  # <exit status>
    local status=$1 waited=0
    trap '' INT TERM USR1
    stop_watcher
    if [ -n "$child" ]; then
        kill -TERM -- "-$child" 2>/dev/null
        while kill -0 "$child" 2>/dev/null && [ "$waited" -lt "${USOOL_MEM_GRACE:-30}" ]; do sleep 1; waited=$((waited + 1)); done
        kill -KILL -- "-$child" 2>/dev/null
        wait "$child" 2>/dev/null
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
# The watcher's way of ending the run: the same path as TERM, with the memory report and status 75.
trap 'echo "with-temp-simulator: free memory stayed below $stop_min% for two checks; stopping the run. Biggest processes:" >&2; top_processes 10 >&2; on_signal 75' USR1

echo "with-temp-simulator: $name $udid"
export USOOL_SIM_UDID=$udid
# Job control gives the command its own process group, so a signal reaches xcodebuild and what it started, and a
# background job keeps its signals (a non-interactive shell would make it ignore INT).
set -m
"$@" &
child=$!
if [ "$guard" != off ]; then
    parent=$$
    (
        low=0
        while kill -0 "$parent" 2>/dev/null; do
            sleep "${USOOL_MEM_INTERVAL:-15}"
            free=$(free_percent)
            if [ -n "$free" ] && [ "$free" -lt "$stop_min" ]; then low=$((low + 1)); else low=0; fi
            [ "$low" -ge 2 ] && { kill -USR1 "$parent" 2>/dev/null; exit 0; }
        done
    ) &
    watcher=$!
fi
wait "$child"
status=$?
child=
exit "$status"
