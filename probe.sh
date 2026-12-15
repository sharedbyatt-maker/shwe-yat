set -u
pkg=com.sharedbyatt.shwe_yat
adb wait-for-device
adb install -r build/app/outputs/flutter-apk/app-debug.apk || exit 1
sleep 12
for trial in 0 1 2; do
  echo "Demo run $trial"
  adb shell am force-stop "$pkg" || true
  sleep 2
  adb logcat -c || true
  adb shell am start -W -n "$pkg/.MainActivity" || adb shell monkey -p "$pkg" 1 || true
  for i in $(seq 1 45); do
    sleep 2
    adb logcat -d -s flutter AndroidRuntime Ads > run.log || true
    if grep -Eq 'PROBE (shown|done|consent=false)|FATAL EXCEPTION' run.log; then break; fi
  done
  sleep 2
  adb logcat -d -s flutter AndroidRuntime Ads > last.log || true
  grep -E 'PROBE|FATAL EXCEPTION|Unhandled Exception|E/flutter|Failed to load ad' last.log | head -45 || true
  adb shell dumpsys activity activities | grep -m1 'mResumedActivity\|topResumedActivity' || true
  if grep -q 'PROBE consent=false' last.log; then break; fi
done
exit 0