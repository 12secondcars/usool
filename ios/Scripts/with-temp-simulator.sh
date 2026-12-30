#!/bin/bash
# Runs a command against a simulator made for this run alone, and deletes it afterwards, pass or fail.
#
#   with-temp-simulator.sh <label> <command> [args...]
#
# The device is created from the same device type and runtime as the stock simulator named by $SIM (default
# "iPhone 17"), so snapshots render the same. It is called usool-test-<label>-<pid>. The command sees its UDID in
# $USOOL_SIM_UDID. On exit (also on INT and TERM) the script shuts down and deletes that device by UDID, and any
# "Clone N of <name>" device xcodebuild's parallel testing left behind. It never touches another device.
# The exit status is the command's.
set -u
label=$1; shift
sim=${SIM:-iPhone 17}
name="usool-test-$label-$$"

# The first available stock device named $sim: its type and runtime are copied.
read -r devtype runtime < <(xcrun simctl list -j devices available | python3 -I -c '
import json, sys
sim = sys.argv[1]
data = json.load(sys.stdin)["devices"]
for runtime, devices in data.items():
    for d in devices:
        if d["name"] == sim and d.get("isAvailable", True):
            print(d["deviceTypeIdentifier"], runtime)
            sys.exit(0)
sys.exit(1)' "$sim") || { echo "with-temp-simulator: no available simulator named '$sim'" >&2; exit 2; }

udid=$(xcrun simctl create "$name" "$devtype" "$runtime") || { echo "with-temp-simulator: create failed" >&2; exit 2; }

cleanup() {
    trap - EXIT INT TERM
    xcrun simctl shutdown "$udid" >/dev/null 2>&1
    xcrun simctl delete "$udid" >/dev/null 2>&1
    # Clones xcodebuild made from this device, by UDID. Matching on our unique name, so no other run's are touched.
    xcrun simctl list -j devices | python3 -I -c '
import json, sys
name = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for d in devices:
        if d["name"].startswith("Clone ") and d["name"].endswith(" of " + name):
            print(d["udid"])' "$name" | while read -r clone; do
        xcrun simctl shutdown "$clone" >/dev/null 2>&1
        xcrun simctl delete "$clone" >/dev/null 2>&1
    done
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

echo "with-temp-simulator: $name $udid"
export USOOL_SIM_UDID=$udid
"$@"
