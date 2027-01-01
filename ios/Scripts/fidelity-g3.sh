#!/bin/bash
# G3-26: the screen side-by-sides for Josh. Runs FidelityCaptureTests on the iPhone 17 and the iPhone SE (3rd
# generation), at the default size and AX3, each on a temporary simulator under this checkout's lock, then writes
#   build/fidelity-g3/frames/<Frame>.png          the whole prototype frame, drawn from prototype/<Frame>.dc.html
#   docs/fidelity/g3/frames/<Frame>_top.png      its first screenful (390 by 844 pt)
#   docs/fidelity/g3/app/<Frame>_<phone>_<size>.png  the app's screenshot of the same screen
# The review page (docs/fidelity/g3/README.md) is written by hand from these. Needs Google Chrome for the frames.
# usage (repo root): ios/Scripts/fidelity-g3.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
export PATH=/opt/homebrew/bin:$PATH SIM_RUNTIME=${SIM_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-26-5} BUILD=build
OUT=docs/fidelity/g3
WORK=build/fidelity-g3
mkdir -p "$OUT/frames" "$OUT/app" "$WORK/frames"

# Every frame the capture class names: keep("Frame", ...) and the lesson list's ("Frame", "id") pairs.
for frame in $(grep -oE '(keep\(|\()"[A-Z][A-Za-z0-9]*"' ios/UsoolUITests/FidelityCaptureTests.swift | grep -oE '[A-Z][A-Za-z0-9]*' | sort -u); do
    [ -f "prototype/$frame.dc.html" ] || continue
    # Tour.dc.html only imports TourBody, which the renderer draws on its own.
    source=$frame; [ "$frame" = Tour ] && source=TourBody
    python3 ios/Packages/UsoolUI/Scripts/generate_g2_fidelity_images.py --whole "$source.dc.html" "$WORK/frames/$frame.png" >/dev/null
    # The first screenful (390 by 844 pt at 2x), to sit beside the app's screenshot.
    swift ios/Scripts/crop-top.swift "$WORK/frames/$frame.png" "$OUT/frames/${frame}_top.png" 1688
done

run() {  # phone-name suffix size
    local sim=$1 suffix=$2 size=$3
    local bundle="$WORK/capture_${suffix}_${size}.xcresult"
    rm -rf "$bundle" "$WORK/att_${suffix}_${size}"
    SIM="$sim" ios/Scripts/sim-lock.sh ui ios/Scripts/with-temp-simulator.sh ui bash -c 'set -o pipefail;
        TEST_RUNNER_FIDELITY_TEXT_SIZE="$1" xcodebuild test -project ios/Usool.xcodeproj -scheme UsoolUITests \
            -testPlan UsoolUITests -destination "platform=iOS Simulator,id=$USOOL_SIM_UDID" \
            -derivedDataPath build/DerivedData -resultBundlePath "$2" -parallel-testing-enabled NO \
            -only-testing:UsoolUITests/FidelityCaptureTests 2>&1 | xcbeautify --quieter' _ "$size" "$bundle" || true
    xcrun xcresulttool export attachments --path "$bundle" --output-path "$WORK/att_${suffix}_${size}" >/dev/null
    python3 - "$WORK/att_${suffix}_${size}" "$OUT/app" "$suffix" "$size" <<'PY'
import json, shutil, sys
from pathlib import Path
src, out, suffix, size = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], sys.argv[4]
for test in json.loads((src / "manifest.json").read_text()):
    for a in test["attachments"]:
        name = a.get("suggestedHumanReadableName", "")
        if name.startswith("fidelity"):
            frame = name.rsplit(".", 1)[1]
            shutil.copy(src / a["exportedFileName"], out / f"{frame}_{suffix}_{size}.png")
PY
}

run "iPhone 17" 17 default
run "iPhone 17" 17 ax3
run "iPhone SE (3rd generation)" se default
run "iPhone SE (3rd generation)" se ax3
ls "$OUT/app" | wc -l
