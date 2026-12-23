#!/usr/bin/env bash
# Records the app preview from the running app (App Review only accepts real screen captures).
# Usage: bash Tools/ci/record_preview.sh <simulator udid> <language> <out dir>
# Result: <out>/preview-<language>.mp4 at 886x1920, 30 fps, H.264 with a silent stereo track.
set -euo pipefail
UDID="$1"; LANGUAGE="$2"; OUT="$3"
SIGNAL=/tmp/emergencycard-preview
rm -rf "$SIGNAL" && mkdir -p "$SIGNAL" "$OUT"

TEST_RUNNER_SCREENSHOT_LANGUAGE="$LANGUAGE" TEST_RUNNER_PREVIEW_SIGNAL="$SIGNAL" \
  xcodebuild test-without-building -project EmergencyCard.xcodeproj -scheme Screenshots \
  -destination "id=$UDID" -derivedDataPath build/dd -parallel-testing-enabled NO \
  -only-testing:EmergencyCardUITests/ScreenshotTests/testPreviewTour > "$OUT/preview-test.log" 2>&1 &
TEST=$!

wait_for() {  # wait_for <file>: until the test signals it, or the test ends
  until [ -e "$SIGNAL/$1" ]; do
    kill -0 "$TEST" 2>/dev/null || { tail -40 "$OUT/preview-test.log"; exit 1; }
    sleep 0.5
  done
}

wait_for ready
xcrun simctl io "$UDID" recordVideo --codec h264 --force "$OUT/raw.mov" &
RECORDER=$!
wait_for done
kill -INT "$RECORDER" && wait "$RECORDER" || true
wait "$TEST"

ffmpeg -y -loglevel error -i "$OUT/raw.mov" -f lavfi -i anullsrc=r=44100:cl=stereo \
  -vf "scale=886:1920:force_original_aspect_ratio=increase,crop=886:1920,fps=30" -t 29.5 -shortest \
  -c:v libx264 -profile:v high -level:v 4.0 -pix_fmt yuv420p -b:v 10M -maxrate 12M -bufsize 20M \
  -c:a aac -b:a 256k -movflags +faststart "$OUT/preview-$LANGUAGE.mp4"
echo "Wrote $OUT/preview-$LANGUAGE.mp4"
