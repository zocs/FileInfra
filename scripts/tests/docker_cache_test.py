"""Exercise host staging and compiler-volume contracts without Docker."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[2]
DOCKER = r'''#!/usr/bin/env python3
import json, os, pathlib, sys
args = sys.argv[1:]
if args[0] != 'run' or 'bash' not in args or '-lc' not in args:
    sys.exit(0)
command = args[args.index('-lc') + 1]
if 'flutter' not in command:
    sys.exit(0)
mounts, env = {}, {}
for i, arg in enumerate(args[:-1]):
    if arg == '-v':
        host, target = args[i + 1].split(':')[:2]
        mounts[target] = pathlib.Path(host)
    if arg == '-e' and '=' in args[i + 1]:
        key, value = args[i + 1].split('=', 1)
        env[key] = value
work = mounts['/work']
rust = mounts.get(env.get('CARGO_TARGET_DIR'), work / '.ephemeral-native')
flutter = mounts.get('/work/build', work / 'build')
package = mounts.get('/work/.dart_tool', work / '.dart_tool')
paths = [rust / 'compiled-object', flutter / 'compiled-object', package / 'package_config.json']
record = {'warm': [p.exists() for p in paths], 'source': (work / 'source.txt').read_text(),
          'unsigned_release': env.get('FILEINFRA_UNSIGNED_RELEASE')}
for p in paths:
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text('compiler artifact')
with open(os.environ['FI_DOCKER_LOG'], 'a') as out:
    out.write(json.dumps(record) + '\n')
'''


class DockerCacheTest(unittest.TestCase):
    def test_android_forwards_explicit_unsigned_release_and_defaults_to_signed(self):
        for unsigned in (None, '1'):
            with self.subTest(unsigned=unsigned), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                project = root / 'project'
                (project / 'scripts').mkdir(parents=True)
                (project / 'docker').mkdir()
                script = project / 'scripts/docker_build_android.sh'
                shutil.copy2(REPO / 'scripts' / script.name, script)
                shutil.copy2(REPO / 'docker/android.Dockerfile', project / 'docker/android.Dockerfile')
                (project / 'source.txt').write_text('source')
                binary = root / 'bin'
                binary.mkdir()
                (binary / 'docker').write_text(DOCKER)
                (binary / 'docker').chmod(0o755)
                log = root / 'docker.jsonl'
                env = dict(os.environ, PATH=f'{binary}:{os.environ["PATH"]}',
                           FI_DOCKER_LOG=str(log), DOCKER_BUILD_ROOT=str(root / 'build'))
                env.pop('KEYSTORE_FILE', None)
                env.pop('FILEINFRA_UNSIGNED_RELEASE', None)
                if unsigned is not None:
                    env['FILEINFRA_UNSIGNED_RELEASE'] = unsigned
                result = subprocess.run(['bash', str(script)], cwd=project, env=env,
                                        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                self.assertEqual(result.returncode, 0, result.stdout)
                run = json.loads(log.read_text())
                self.assertEqual(run['unsigned_release'], unsigned or '0')

    def test_repeated_builds_reuse_compilation_and_refresh_source(self):
        for platform in ('linux', 'android'):
            with self.subTest(platform=platform), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                project = root / 'project'
                (project / 'scripts').mkdir(parents=True)
                (project / 'docker').mkdir()
                script = project / 'scripts' / f'docker_build_{platform}.sh'
                shutil.copy2(REPO / 'scripts' / script.name, script)
                shutil.copy2(REPO / 'docker' / f'{platform}.Dockerfile', project / 'docker' / f'{platform}.Dockerfile')
                (project / 'source.txt').write_text('first source')
                binary = root / 'bin'
                binary.mkdir()
                (binary / 'docker').write_text(DOCKER)
                (binary / 'docker').chmod(0o755)
                log = root / 'docker.jsonl'
                env = dict(os.environ, PATH=f'{binary}:{os.environ["PATH"]}', FI_DOCKER_LOG=str(log),
                           DOCKER_BUILD_ROOT=str(root / 'build cache'))
                env.pop('KEYSTORE_FILE', None)
                for source in ('first source', 'updated source'):
                    (project / 'source.txt').write_text(source)
                    result = subprocess.run(['bash', str(script)], cwd=project, env=env,
                                            text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                    self.assertEqual(result.returncode, 0, result.stdout)
                runs = [json.loads(line) for line in log.read_text().splitlines()]
                self.assertEqual(runs[0]['warm'], [False, False, False])
                self.assertEqual(runs[1]['warm'], [True, True, True])
                self.assertEqual(runs[1]['source'], 'updated source')


if __name__ == '__main__':
    unittest.main()
