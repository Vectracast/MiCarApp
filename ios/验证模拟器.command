#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
swiftc RoadLyrics/Timing.swift RoadLyrics/Wire.swift RoadLyrics/VehicleState.swift RoadLyrics/VehicleControl.swift Tests/main.swift -o build/check
build/check
swiftc RoadLyrics/GitHubReleases.swift Tests/ReleaseChecks.swift -o build/release-checks
build/release-checks
SIM=$(xcrun simctl list devices available -j | python3 -c 'import json,sys
devices=json.load(sys.stdin)["devices"]
print(next((p["udid"] for k,items in devices.items() for p in items if "iOS" in k and p["name"]=="车载歌词 • iPhone Duo"),""))')
if [[ -z "$SIM" ]];then
  SIM=$(xcrun simctl create '车载歌词 • iPhone Duo' com.apple.CoreSimulator.SimDeviceType.iPhone-Duo)
fi
xcrun simctl bootstatus "$SIM" -b
xcodebuild -quiet -project RoadLyrics.xcodeproj -scheme RoadLyrics -configuration Debug \
  -destination "platform=iOS Simulator,id=$SIM" -derivedDataPath build CODE_SIGNING_ALLOWED=NO build
APP_PATH=build/Build/Products/Debug-iphonesimulator/RoadLyrics.app
APP_ID=$(plutil -extract CFBundleIdentifier raw "$APP_PATH/Info.plist")
xcrun simctl install "$SIM" "$APP_PATH"
echo "请在 Device Hub 中查看 车载歌词 • iPhone Duo"
case "$*" in
 --mock|--check)
  exec node Tests/simulate.mjs "$SIM" "$1" "$APP_ID"
  ;;
 "")
  xcrun simctl launch --terminate-running-process "$SIM" "$APP_ID" -previewLyrics
  ;;
 *) echo "可选参数 --mock 或 --check"; exit 2;;
esac
