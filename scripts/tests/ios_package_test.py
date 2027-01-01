import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import unittest
import zipfile

REPO = Path(__file__).resolve().parents[2]


class IosPackageTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix='fileinfra-ipa-')
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.app = self.root / 'source with spaces' / 'Runner.app'
        self.app.mkdir(parents=True)
        self.info = {'CFBundleIdentifier': 'cc.merr.fileinfra', 'CFBundleExecutable': 'Runner',
                     'CFBundleShortVersionString': '0.5.17', 'CFBundleVersion': '62',
                     'DTPlatformName': 'iphoneos', 'CFBundleSupportedPlatforms': ['iPhoneOS']}
        self.write_info()
        (self.app / 'Runner').write_bytes(b'device executable fixture')
        self.output = self.root / 'output' / 'FileInfra-0.5.17-ios-arm64.ipa'

    def write_info(self):
        (self.app / 'Info.plist').write_bytes(plistlib.dumps(self.info))

    def package(self):
        return subprocess.run([sys.executable, str(REPO / 'scripts/package_ios.py'),
                               str(self.app), str(self.output)], text=True, capture_output=True)

    def test_unsigned_device_app_is_packaged_under_payload(self):
        result = self.package()
        self.assertEqual(result.returncode, 0, result.stderr)
        with zipfile.ZipFile(self.output) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual(archive.read('Payload/Runner.app/Runner'), b'device executable fixture')
            info = plistlib.loads(archive.read('Payload/Runner.app/Info.plist'))
            self.assertEqual((info['CFBundleShortVersionString'], info['CFBundleVersion']), ('0.5.17', '62'))
            self.assertFalse(any('_CodeSignature' in name for name in archive.namelist()))

    def test_simulator_app_is_rejected_without_replacing_existing_output(self):
        self.info.update(DTPlatformName='iphonesimulator', CFBundleSupportedPlatforms=['iPhoneSimulator'])
        self.write_info()
        self.output.parent.mkdir()
        self.output.write_bytes(b'previous valid output')
        result = self.package()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('device', result.stderr.lower())
        self.assertEqual(self.output.read_bytes(), b'previous valid output')

    def test_framework_symlinks_survive_the_ipa_archive(self):
        framework = self.app / 'Frameworks' / 'Example.framework'
        (framework / 'Versions/A').mkdir(parents=True)
        (framework / 'Versions/A/Example').write_bytes(b'framework fixture')
        os.symlink('A', framework / 'Versions/Current')
        os.symlink('Versions/Current/Example', framework / 'Example')
        result = self.package()
        self.assertEqual(result.returncode, 0, result.stderr)
        with zipfile.ZipFile(self.output) as archive:
            entry = archive.getinfo('Payload/Runner.app/Frameworks/Example.framework/Example')
            self.assertEqual(entry.external_attr >> 16 & 0o170000, 0o120000)
            self.assertEqual(archive.read(entry).decode(), 'Versions/Current/Example')

    def test_signed_app_is_rejected_as_an_unsigned_release(self):
        (self.app / '_CodeSignature').mkdir()
        (self.app / '_CodeSignature/CodeResources').write_bytes(b'signature fixture')
        result = self.package()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('unsigned', result.stderr.lower())
        self.assertFalse(self.output.exists())


if __name__ == '__main__':
    unittest.main()
