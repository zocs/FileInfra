import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

import yaml

REPO = Path(__file__).resolve().parents[2]


def package_names(version):
    names = {'checksums.txt'}
    for abi in ('universal', 'arm64', 'armv7', 'x86_64'):
        names.add(f'fileinfra-{version}-android-{abi}.apk')
    for arch in ('x86_64', 'aarch64'):
        for extension in ('AppImage', 'deb', 'rpm', 'tar.gz'):
            names.add(f'fileinfra-{version}-linux-{arch}.{extension}')
    for extension in ('AppImage', 'deb', 'tar.gz'):
        names.add(f'fileinfra-{version}-compat-linux-x86_64.{extension}')
    names.update({f'fileinfra-{version}-windows-x64.zip',
                  f'fileinfra-{version}-windows-x64-setup.exe',
                  f'FileInfra-{version}-macos-arm64.zip',
                  f'FileInfra-{version}-macos-x64.zip',
                  f'FileInfra-{version}-ios-arm64.zip'})
    names.add(f'FileInfra-{version}-ios-arm64.ipa')
    return names


class ReleaseNotesTest(unittest.TestCase):
    def test_workflow_links_every_package_for_current_and_future_releases(self):
        workflow = yaml.safe_load((REPO / '.github/workflows/build.yml').read_text())
        command = next(step['run'] for step in workflow['jobs']['release']['steps']
                       if step.get('name') == 'Build release notes')
        for version, repository in (('0.5.17', 'zocs/FileInfra'), ('1.2.3', 'example/FileInfra')):
            with self.subTest(version=version), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                (root / '.github/release_notes').mkdir(parents=True)
                shutil.copy2(REPO / '.github/release_body_footer.md', root / '.github/release_body_footer.md')
                shutil.copy2(REPO / '.github/release_notes/v0.5.17.md', root / '.github/release_notes/v0.5.17.md')
                (root / 'CHANGELOG.md').write_text(f'## [v{version}](https://example.invalid)\n\nRelease changes.\n')
                result = subprocess.run(['bash', '-eu', '-c', command], cwd=root,
                                        env=dict(os.environ, VERSION_TAG=f'v{version}', GITHUB_REPOSITORY=repository),
                                        text=True, capture_output=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                body = (root / 'release_body.md').read_text()
                links = re.findall(r'\]\((https://github\.com/[^)]+/releases/download/[^)]+)\)', body)
                expected = {f'https://github.com/{repository}/releases/download/v{version}/{name}'
                            for name in package_names(version)}
                self.assertEqual(set(links), expected)
                self.assertEqual(len(links), 44)
                self.assertNotIn('{version}', body)
                self.assertNotIn('{download}', body)
                self.assertIn('## 安装说明', body)
                self.assertIn('## Installation', body)


if __name__ == '__main__':
    unittest.main()
