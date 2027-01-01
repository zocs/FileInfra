#!/bin/bash
# All six native cases share one test-host build; packaged Release is audited separately.
set -euo pipefail
HOST_ARCH="$(uname -m)"
RESULT=build/macos/native-tests.xcresult
rm -rf "$RESULT"
xcodebuild test -workspace macos/Runner.xcworkspace -scheme Runner \
  -configuration Debug -destination "platform=macOS,arch=$HOST_ARCH" \
  -derivedDataPath build/macos/native-tests -resultBundlePath "$RESULT" \
  -parallel-testing-enabled NO -only-testing:RunnerTests \
  "ARCHS=$HOST_ARCH" ONLY_ACTIVE_ARCH=YES
xcrun xcresulttool get test-results summary --path "$RESULT" > build/macos/native-tests-summary.json
python3 - << 'PY'
import json
result = json.load(open('build/macos/native-tests-summary.json'))
assert result['passedTests'] == 6 and result['failedTests'] == 0, result
print('Six macOS native tests passed, including all support products and a repeat purchase')
PY
