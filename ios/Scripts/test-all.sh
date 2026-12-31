#!/bin/bash
# make test-all: build once, run every simulator suite on that build, collect every failure, report once.
#
#   SUITES="ios ui a11y"   which suites to run, in this order (default all three)
#   ONLY="<list>"          rerun only these, separated by spaces or commas. A word that is a suite name (ios, ui, a11y)
#                          selects that whole suite; any other word is a test class (or Target/Class) and restricts the
#                          suite it belongs to to that class. With ONLY set, a suite with no word of its own is not run.
#
# Run it under ios/Scripts/sim-lock.sh and ios/Scripts/with-temp-simulator.sh (the Makefile does), so there is one
# lock, one temporary simulator and the memory guard. $USOOL_SIM_UDID is that simulator. Every suite runs on it, one
# after the other, and a failing suite does not stop the next. Exit status: 0 if every suite passed, 1 if any failed or
# could not run. Results: build/TestResults.xcresult (ios, plus build/coverage/coverage.json), build/UITestResults.xcresult
# (ui), build/A11yResults.xcresult (a11y), the summary in build/test-all-summary.txt.
set -uo pipefail
BUILD=${BUILD:-build}
PROJECT=${PROJECT:-ios/Usool.xcodeproj}
SUITES=${SUITES:-ios ui a11y}
ONLY=${ONLY:-}
IOS_WORKERS=${IOS_WORKERS:-1}
UI_WORKERS=${UI_WORKERS:-1}
XCPRETTY=${XCPRETTY:-cat}
here=$(cd "$(dirname "$0")" && pwd)
dest="platform=iOS Simulator,id=${USOOL_SIM_UDID:?run test-all.sh under with-temp-simulator.sh}"
out="$BUILD/test-all"
mkdir -p "$out" "$BUILD/coverage"
rm -f "$out"/*.log "$out"/results.tsv "$out"/plan.json

# Which suites run, and which classes each is limited to.
python3 -I "$here/test-all-plan.py" "$SUITES" "$ONLY" > "$out/plan.json" || exit 2
selected() { python3 -I -c 'import json,sys; p=json.load(open(sys.argv[1])); print(" ".join(p["suites"]))' "$out/plan.json"; }
only_args() {  # <suite>: -only-testing:... for the classes this suite is limited to
    python3 -I -c 'import json,sys; [print("-only-testing:" + c) for c in json.load(open(sys.argv[1]))["classes"].get(sys.argv[2], [])]' "$out/plan.json" "$1"
}
run_suites=$(selected)
echo "test-all: suites to run: ${run_suites:-none}"
[ -n "$run_suites" ] || { echo "test-all: nothing selected"; exit 2; }

now() { date +%s; }
record() {  # <suite> <status> <seconds> <bundle>
    printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >> "$out/results.tsv"
}
failed=0
has() { case " $run_suites " in *" $1 "*) return 0 ;; esac; return 1; }

# Old results of the suites about to run go first, so a build that fails cannot leave a bundle (or a coverage report
# made from it) that looks like this run's.
has ios && rm -rf "$BUILD/TestResults.xcresult" "$BUILD/coverage/coverage.json"
has ui && rm -rf "$BUILD/UITestResults.xcresult"
has a11y && rm -rf "$BUILD/A11yResults.xcresult"

# 1. Build once per scheme the selected suites need.
build_ok=()
build() {  # <name> <scheme> <plan> [extra args]
    local name=$1 scheme=$2 plan=$3; shift 3
    echo "test-all: building $name ($scheme, plan $plan)"
    local t0; t0=$(now)
    if xcodebuild build-for-testing -project "$PROJECT" -scheme "$scheme" -testPlan "$plan" -destination "$dest" \
         -derivedDataPath "$BUILD/DerivedData" "$@" > "$out/build-$name.log" 2>&1; then
        echo "test-all: built $name in $(( $(now) - t0 )) s"; return 0
    fi
    tail -40 "$out/build-$name.log"; echo "test-all: build of $name FAILED"; return 1
}
if has ios; then build ios Usool Usool -enableCodeCoverage YES && build_ok+=(ios) || { record ios "build failed" 0 ""; failed=1; }; fi
if has ui; then build ui UsoolUITests UsoolUITests && build_ok+=(ui) || { record ui "build failed" 0 ""; failed=1; }; fi
# The audit plan is in the same scheme and the same sources; this build only writes its test run file.
if has a11y; then build a11y UsoolUITests UsoolA11y && build_ok+=(a11y) || { record a11y "build failed" 0 ""; failed=1; }; fi
built() { local s; for s in "${build_ok[@]:-}"; do [ "$s" = "$1" ] && return 0; done; return 1; }

# 2. Run each built suite, one after the other, on the one simulator.
run() {  # <name> <scheme> <plan> <bundle> <parallel workers> [extra args]
    local name=$1 scheme=$2 plan=$3 bundle=$4 workers=$5; shift 5
    built "$name" || return 0
    local only=(); while IFS= read -r a; do [ -n "$a" ] && only+=("$a"); done < <(only_args "$name")
    rm -rf "$bundle"
    echo "test-all: running $name${only[*]:+ (only ${only[*]#-only-testing:})}"
    local t0; t0=$(now)
    xcodebuild test-without-building -project "$PROJECT" -scheme "$scheme" -testPlan "$plan" -destination "$dest" \
        -derivedDataPath "$BUILD/DerivedData" -resultBundlePath "$bundle" \
        -parallel-testing-enabled YES -parallel-testing-worker-count "$workers" -maximum-parallel-testing-workers "$workers" \
        ${only[@]+"${only[@]}"} "$@" > "$out/$name.log" 2>&1
    local rc=$? secs=$(( $(now) - t0 ))
    $XCPRETTY < "$out/$name.log" 2>/dev/null | tail -15
    record "$name" "exit $rc" "$secs" "$bundle"
    [ $rc -eq 0 ] || failed=1
    echo "test-all: $name finished in $secs s (exit $rc)"
}
run ios Usool Usool "$BUILD/TestResults.xcresult" "$IOS_WORKERS"
# Coverage: produced the way make test-ios does, from the merged bundle, for tools/verify/coverage.py.
if has ios && built ios && [ -d "$BUILD/TestResults.xcresult" ]; then
    xcrun xccov view --report --json "$BUILD/TestResults.xcresult" > "$BUILD/coverage/coverage.json" \
        && echo "test-all: wrote $BUILD/coverage/coverage.json" || { echo "test-all: coverage report failed"; failed=1; }
fi
run ui UsoolUITests UsoolUITests "$BUILD/UITestResults.xcresult" "$UI_WORKERS"
run a11y UsoolUITests UsoolA11y "$BUILD/A11yResults.xcresult" "$UI_WORKERS"

# 3. One summary, printed and saved.
python3 -I "$here/test-all-summary.py" "$out/results.tsv" "$out/plan.json" "$BUILD/test-all-summary.txt" || failed=1
exit "$failed"
