"""Run the production Kotlin DSL release guard through a real Gradle task graph.
Set FILEINFRA_TEST_GRADLE and JAVA_HOME to existing or temporary tools.
The fixture writes an artifact only after package prerequisites succeed.
"""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

REPO = Path(os.environ.get('FILEINFRA_TEST_REPO', str(Path(__file__).resolve().parents[2])))
SOURCE = REPO / 'android/app/build.gradle.kts'

def block(source, marker):
    start = source.index(marker)
    opening = source.index('{', start)
    depth = 0
    for position in range(opening, len(source)):
        if source[position] == '{': depth += 1
        if source[position] == '}':
            depth -= 1
            if depth == 0: return source[start:position + 1]
    raise AssertionError('Unterminated guard block')

def guard_source(source):
    declarations = '\n'.join(line for line in source.splitlines()
                             if line.startswith('val fileinfraReleaseKeystore') or line.startswith('val fileinfraUnsignedRelease'))
    if not declarations:
        raise AssertionError('Expected production top-level release variables')
    return (declarations + '\n' + SIGNING + '\n' + block(source, 'release {') +
            '\n' + block(source, 'tasks.configureEach'))

SIGNING = '''
class SigningConfigs { fun getByName(name: String) = name }
class ReleaseConfiguration {
    var signingConfig: String? = "debug"
    val signingConfigs = SigningConfigs()
}
val releaseConfiguration = ReleaseConfiguration()
fun release(configure: ReleaseConfiguration.() -> Unit) { releaseConfiguration.configure() }
'''

TASKS = '''
tasks.register("preReleaseBuild")
tasks.register("packageRelease") {
    dependsOn("preReleaseBuild")
    doLast { file("release-artifact").writeText(releaseConfiguration.signingConfig ?: "unsigned") }
}
tasks.register("assembleRelease") { dependsOn("packageRelease") }
tasks.register("assembleDebug") { doLast { file("debug-artifact").writeText("debug") } }
tasks.register("assemble") { dependsOn("assembleRelease", "assembleDebug") }
tasks.register("build") { dependsOn("assemble") }
'''

@unittest.skipUnless(os.environ.get('FILEINFRA_TEST_GRADLE') or shutil.which('gradle'),
                     'Set FILEINFRA_TEST_GRADLE to run real Gradle task graph checks')
class AndroidReleaseGuardTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix='fi-gradle-release-')
        cls.root = Path(cls.temporary.name)
        cls.project = cls.root / 'project'
        cls.project.mkdir()
        (cls.project / 'settings.gradle.kts').write_text('rootProject.name = "release-guard-test"\n')
        (cls.project / 'build.gradle.kts').write_text(guard_source(SOURCE.read_text()) + '\n' + TASKS)
        cls.gradle = os.environ.get('FILEINFRA_TEST_GRADLE') or shutil.which('gradle')
        cls.env = dict(os.environ, GRADLE_USER_HOME=str(cls.root / 'gradle-home'))
        for key in ('KEYSTORE_FILE', 'KEYSTORE_PASSWORD', 'KEY_ALIAS', 'KEY_PASSWORD', 'FILEINFRA_UNSIGNED_RELEASE'):
            cls.env.pop(key, None)
    @classmethod
    def tearDownClass(cls):
        subprocess.run([cls.gradle, '--stop', '--console=plain'], env=cls.env,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30)
        # Gradle's daemon can finish writing its log just after --stop returns.
        for attempt in range(20):
            try:
                cls.temporary.cleanup()
                break
            except OSError:
                if attempt == 19:
                    raise
                time.sleep(0.05)
    def run_gradle(self, task, **overrides):
        for name in ('release-artifact', 'debug-artifact'):
            (self.project / name).unlink(missing_ok=True)
        result = subprocess.run([self.gradle, task, '--console=plain', '--max-workers=1', '--rerun-tasks'],
                                cwd=self.project, env=dict(self.env, **overrides), text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
        return result, (self.project / 'release-artifact').exists()
    def test_aggregate_and_abbreviated_release_tasks_require_signing_authorization(self):
        for task in ('assembleRelease', 'assemble', 'build', 'aR'):
            with self.subTest(task=task):
                result, produced = self.run_gradle(task)
                self.assertNotEqual(result.returncode, 0, result.stdout)
                self.assertIn('KEYSTORE_FILE', result.stdout)
                self.assertFalse(produced, result.stdout)
    def test_explicit_unsigned_option_allows_release_task_graphs(self):
        for task in ('assemble', 'build', 'aR'):
            with self.subTest(task=task):
                result, produced = self.run_gradle(task, FILEINFRA_UNSIGNED_RELEASE='1')
                self.assertEqual(result.returncode, 0, result.stdout)
                self.assertTrue(produced, result.stdout)
                self.assertEqual((self.project / 'release-artifact').read_text(), 'unsigned')
    def test_keystore_configuration_allows_release_task_graphs(self):
        keystore = self.root / 'release.jks'
        keystore.write_bytes(b'fixture boundary: AGP validates actual keystore separately')
        for task in ('assemble', 'build', 'aR'):
            with self.subTest(task=task):
                result, produced = self.run_gradle(task, KEYSTORE_FILE=str(keystore))
                self.assertEqual(result.returncode, 0, result.stdout)
                self.assertTrue(produced, result.stdout)
                self.assertEqual((self.project / 'release-artifact').read_text(), 'release')
    def test_debug_task_does_not_require_release_credentials(self):
        result, produced = self.run_gradle('assembleDebug')
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertFalse(produced, result.stdout)
        self.assertTrue((self.project / 'debug-artifact').exists())

if __name__ == '__main__': unittest.main()
