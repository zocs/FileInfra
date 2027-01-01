import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[2]


class MacosNativeTest(unittest.TestCase):
    def run_native(self, passed):
        with tempfile.TemporaryDirectory(prefix='fileinfra-native-tests-') as tmp:
            root = Path(tmp)
            binary = root / 'bin'
            binary.mkdir()
            xcode = binary / 'xcodebuild'
            xcode.write_text('''#!/usr/bin/env python3
import json, os, pathlib, sys
args = sys.argv[1:]
if args[0] != 'test' or args[args.index('-configuration') + 1] != 'Debug': sys.exit(21)
if any(a.startswith('-skip-testing') for a in args): sys.exit(22)
marker = pathlib.Path('compiler-ran')
if marker.exists(): sys.exit(23)
marker.write_text('one complete test build')
path = pathlib.Path(args[args.index('-resultBundlePath') + 1])
path.mkdir(parents=True)
(path / 'summary.json').write_text(json.dumps({'passedTests': int(os.environ['FI_NATIVE_PASSED']), 'failedTests': 0}))
''')
            xcode.chmod(0o755)
            xcrun = binary / 'xcrun'
            xcrun.write_text('''#!/usr/bin/env python3
import pathlib, sys
args = sys.argv[1:]
print((pathlib.Path(args[args.index('--path') + 1]) / 'summary.json').read_text())
''')
            xcrun.chmod(0o755)
            result = subprocess.run(['bash', str(REPO / 'scripts/verify_macos_native.sh')], cwd=root,
                                    env=dict(os.environ, PATH=str(binary) + ':' + os.environ['PATH'], FI_NATIVE_PASSED=str(passed)),
                                    text=True, capture_output=True)
            return result

    def test_six_native_cases_share_one_debug_build(self):
        result = self.run_native(6)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_missing_or_zero_native_cases_fail(self):
        for count in (0, 5):
            with self.subTest(count=count):
                self.assertNotEqual(self.run_native(count).returncode, 0)


if __name__ == '__main__':
    unittest.main()
