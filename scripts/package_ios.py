#!/usr/bin/env python3
"""Package an unsigned iPhoneOS app for signing with Sideloadly or AltStore."""
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile


def package(app, output):
    app, output = app.resolve(), output.resolve()
    if app.suffix != '.app' or output.suffix != '.ipa':
        raise ValueError('Expected an app bundle and an .ipa output path')
    info = plistlib.loads((app / 'Info.plist').read_bytes())
    if info.get('DTPlatformName') != 'iphoneos' or 'iPhoneOS' not in info.get('CFBundleSupportedPlatforms', []):
        raise ValueError('An IPA requires a device build; simulator apps are tested separately')
    if (app / '_CodeSignature').exists() or (app / 'embedded.mobileprovision').exists():
        raise ValueError('Expected an unsigned app built with --no-codesign')
    executable = info.get('CFBundleExecutable', '')
    if not executable or Path(executable).name != executable or not (app / executable).is_file():
        raise ValueError('App bundle has no valid executable')
    if output.is_relative_to(app):
        raise ValueError('IPA output must be outside the app bundle')
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='fileinfra-ipa-', dir=output.parent) as tmp:
        root = Path(tmp)
        shutil.copytree(app, root / 'Payload' / app.name, symlinks=True)
        archive_path = root / 'unsigned.ipa'
        subprocess.run(['zip', '-q', '-r', '-y', str(archive_path), 'Payload'], cwd=root, check=True)
        with zipfile.ZipFile(archive_path) as archive:
            if archive.testzip() is not None:
                raise ValueError('IPA archive failed its integrity check')
            packaged = plistlib.loads(archive.read('Payload/' + app.name + '/Info.plist'))
            if packaged != info:
                raise ValueError('IPA metadata differs from the input app')
        os.replace(archive_path, output)
    print('Unsigned IPA created:', output)


if __name__ == '__main__':
    try:
        if len(sys.argv) != 3:
            raise ValueError('Usage: package_ios.py /path/to/Runner.app /path/to/output.ipa')
        package(Path(sys.argv[1]), Path(sys.argv[2]))
    except (OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile) as error:
        print('ERROR:', error, file=sys.stderr)
        sys.exit(1)
