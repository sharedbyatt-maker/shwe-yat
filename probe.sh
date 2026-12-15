set -eu
adb install -r build/app/outputs/flutter-apk/app-debug.apk
for trial in 0 1 2; do
  adb logcat -c
  adb shell am force-stop com.sharedbyatt.shwe_yat
  adb shell am start -n com.sharedbyatt.shwe_yat/.MainActivity
  for i in $(seq 1 40); do
    sleep 2
    adb logcat -d > run.log
    if grep -Eq 'PROBE (shown|done|consent=false)|FATAL EXCEPTION' run.log; then break; fi
  done
  grep -E 'PROBE|FATAL EXCEPTION|Unhandled Exception|E/flutter|Failed to load ad' run.log | head -50 || true
  if grep -q 'PROBE consent=false' run.log; then break; fi
done