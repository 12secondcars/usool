#!/bin/bash
# Tests for ios/Scripts/test-all.sh with a fake xcodebuild and xcrun on PATH. No simulator. Run: ios/Scripts/tests/test-test-all.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../test-all.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fails=0
check() {  # <name> <expected> <actual>
    if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected $2, got $3"; fails=$((fails + 1)); fi
}
mkdir -p "$work/bin"
# A build that fails; xcrun would make a coverage report from whatever bundle it is given.
cat > "$work/bin/xcodebuild" <<'FAKE'
#!/bin/bash
echo "fake xcodebuild $*"; exit 65
FAKE
cat > "$work/bin/xcrun" <<'FAKE'
#!/bin/bash
echo '{"fake":"coverage"}'
FAKE
chmod +x "$work/bin/xcodebuild" "$work/bin/xcrun"

# An old bundle from an earlier run, and an old coverage report, with the ios build failing now.
b="$work/build"
mkdir -p "$b/TestResults.xcresult" "$b/UITestResults.xcresult" "$b/coverage"
echo old > "$b/TestResults.xcresult/Info.plist"; echo '{"old":true}' > "$b/coverage/coverage.json"
PATH="$work/bin:$PATH" BUILD="$b" USOOL_SIM_UDID=FAKE SUITES=ios "$script" >"$work/out" 2>&1
check "a failed build exits 1" 1 "$?"
check "the old ios bundle is gone" "no" "$([ -e "$b/TestResults.xcresult" ] && echo yes || echo no)"
check "no coverage report is written from it" "no" "$([ -e "$b/coverage/coverage.json" ] && echo yes || echo no)"
check "a suite that was not selected keeps its bundle" "yes" "$([ -e "$b/UITestResults.xcresult" ] && echo yes || echo no)"

[ "$fails" -eq 0 ] && echo "test-test-all: all passed" || { echo "test-test-all: $fails failed"; tail -20 "$work/out"; exit 1; }
