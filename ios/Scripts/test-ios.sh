#!/bin/bash
# make test-ios: the unit and snapshot tests of the app and every package, on WORKERS simulators at once.
#
# xcodebuild's own parallel testing shares out XCTest classes, but runs a Swift Testing target (UsoolUIComponentTests,
# about 2,100 tests, mostly @MainActor) in one process on one simulator. So this script shares that target out itself:
#
#   shard 0      the whole plan except the suites given to the other shards (so a new suite or target is never lost)
#   shards 1..   named suites of UsoolUIComponentTests, balanced by their number of @Test functions
#
# Each shard is its own xcodebuild on its own temporary simulator (ios/Scripts/with-temp-simulator.sh) with its own
# result bundle. The bundles are merged (coverage with them) into build/TestResults.xcresult, and the test counts of
# the shards are added up and checked against the merged bundle.
#
# Environment: WORKERS (default 1), SIM, XCPRETTY (a filter command, default cat). Run from the repository root.
set -uo pipefail
WORKERS=${WORKERS:-1}
BUILD=${BUILD:-build}
PROJECT=${PROJECT:-ios/Usool.xcodeproj}
XCPRETTY=${XCPRETTY:-cat}
SUITES_DIR=ios/Packages/UsoolUI/Tests/UsoolUIComponentTests
OTHER_WEIGHT=${OTHER_WEIGHT:-0}   # @Test-equivalents of work shard 0 already has from the other targets
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$BUILD/test-ios"
rm -rf "$BUILD"/test-ios/* "$BUILD/TestResults.xcresult"

common=(-project "$PROJECT" -scheme Usool -testPlan Usool -derivedDataPath "$BUILD/DerivedData" -enableCodeCoverage YES)

# 1. Build once, on a temporary simulator, so the shards do not each compile.
echo "test-ios: building for testing"
"$here/with-temp-simulator.sh" build bash -c 'xcodebuild build-for-testing "$@" -destination "platform=iOS Simulator,id=$USOOL_SIM_UDID" 2>&1' _ \
    "${common[@]}" > "$BUILD/test-ios/build.log" || { tail -40 "$BUILD/test-ios/build.log"; echo "test-ios: build failed"; exit 1; }

# 2. Share out the suites.
python3 -I - "$SUITES_DIR" "$WORKERS" "$OTHER_WEIGHT" "$BUILD/test-ios" <<'PY'
import re, sys, pathlib
root, workers, other, out = pathlib.Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), pathlib.Path(sys.argv[4])
decl = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:final|public|private|fileprivate)\s+)*(?:struct|class|enum|extension)\s+(\w+)")
weights: dict[str, int] = {}
for path in sorted(root.glob("*.swift")):
    current = None
    for line in path.read_text(encoding="utf-8").splitlines():
        m = decl.match(line)
        if m:
            current = m.group(1)
        elif current and re.match(r"\s*@Test\b", line):
            weights[current] = weights.get(current, 0) + 1
loads = [other] + [0] * (workers - 1)
shards: list[list[str]] = [[] for _ in range(workers)]
if workers > 1:
    for name, w in sorted(weights.items(), key=lambda kv: (-kv[1], kv[0])):
        k = loads.index(min(loads))
        loads[k] += w
        shards[k].append(name)
for k, names in enumerate(shards):
    (out / f"shard{k}.suites").write_text("\n".join(names) + ("\n" if names else ""), encoding="utf-8")
print("test-ios: suites per shard (and @Test functions): " + ", ".join(f"{len(n)} ({loads[k]})" for k, n in enumerate(shards)))
PY

# 3. One xcodebuild per shard, all at once.
shard() {
    k=$1; log="$BUILD/test-ios/shard$k.log"; args=("${common[@]}" -resultBundlePath "$BUILD/test-ios/shard$k.xcresult")
    if [ "$k" = 0 ]; then
        while read -r s; do [ -n "$s" ] && args+=("-skip-testing:UsoolUIComponentTests/$s"); done < "$BUILD/test-ios/shard0.suites.all"
    else
        while read -r s; do [ -n "$s" ] && args+=("-only-testing:UsoolUIComponentTests/$s"); done < "$BUILD/test-ios/shard$k.suites"
    fi
    # One shard is the whole plan: let xcodebuild share its XCTest classes. Several shards: one worker each.
    if [ "$WORKERS" -gt 1 ]; then args+=(-parallel-testing-enabled NO); else args+=(-parallel-testing-enabled YES -parallel-testing-worker-count 1 -maximum-parallel-testing-workers 1); fi
    "$here/with-temp-simulator.sh" "shard$k" bash -c 'xcodebuild test-without-building "$@" -destination "platform=iOS Simulator,id=$USOOL_SIM_UDID" 2>&1' _ "${args[@]}" > "$log"
}
cat "$BUILD"/test-ios/shard[1-9]*.suites 2>/dev/null > "$BUILD/test-ios/shard0.suites.all" || true
pids=(); for ((k = 0; k < WORKERS; k++)); do shard "$k" & pids+=($!); done
status=0; for p in "${pids[@]}"; do wait "$p" || status=1; done

# 4. Show each shard's result, merge the bundles, add up the counts.
for ((k = 0; k < WORKERS; k++)); do
    echo "---- shard $k ----"; $XCPRETTY < "$BUILD/test-ios/shard$k.log" 2>/dev/null | tail -25
done
bundles=(); for ((k = 0; k < WORKERS; k++)); do [ -d "$BUILD/test-ios/shard$k.xcresult" ] && bundles+=("$BUILD/test-ios/shard$k.xcresult"); done
if [ "${#bundles[@]}" -ne "$WORKERS" ]; then echo "test-ios: a shard left no result bundle"; exit 1; fi
# Each shard ran the suites it was given (and the first shard none of the others'): the counts below cannot tell.
if [ "$WORKERS" -gt 1 ]; then
    for ((k = 0; k < WORKERS; k++)); do
        xcrun xcresulttool get test-results tests --path "$BUILD/test-ios/shard$k.xcresult" > "$BUILD/test-ios/shard$k.tests.json" || exit 1
        if [ "$k" = 0 ]; then mode=absent; list="$BUILD/test-ios/shard0.suites.all"; else mode=present; list="$BUILD/test-ios/shard$k.suites"; fi
        python3 -I "$here/check-shard-suites.py" "$mode" "$list" "$BUILD/test-ios/shard$k.tests.json" || { echo "test-ios: shard $k ran the wrong suites"; exit 1; }
    done
fi
if [ "$WORKERS" -eq 1 ]; then mv "${bundles[0]}" "$BUILD/TestResults.xcresult"
else xcrun xcresulttool merge "${bundles[@]}" --output-path "$BUILD/TestResults.xcresult" || exit 1; fi
python3 -I - "$BUILD" "$WORKERS" <<'PY'
import json, subprocess, sys
build, workers = sys.argv[1], int(sys.argv[2])
def counts(path):
    s = json.loads(subprocess.check_output(["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", path]))
    return {k: s.get(k, 0) for k in ("passedTests", "failedTests", "skippedTests", "expectedFailures")}
merged = counts(f"{build}/TestResults.xcresult")
print("test-ios: merged bundle:", merged, "total", sum(merged.values()))
if workers > 1:
    parts = [counts(f"{build}/test-ios/shard{k}.xcresult") for k in range(workers)]
    added = {k: sum(p[k] for p in parts) for k in merged}
    print("test-ios: shards added up:", added, "total", sum(added.values()))
    if added != merged:
        sys.exit("test-ios: the merged bundle does not hold what the shards ran")
sys.exit(1 if merged["failedTests"] else 0)
PY
rc=$?
[ $rc -ne 0 ] && status=1
exit $status
