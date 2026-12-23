import os
from pathlib import Path
import subprocess
import shutil
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class InstallerTests(unittest.TestCase):
    def test_nim_version_check(self):
        with tempfile.TemporaryDirectory() as temp:
            nim = Path(temp) / 'nim'
            env = dict(os.environ, PATH=temp + ':/usr/bin:/bin')
            for version, expected in [('1.6.20', 1), ('2.0.0', 0), ('10.0.1', 0), ('unknown', 1)]:
                nim.write_text('#!/bin/sh\necho "Nim Compiler Version ' + version + ' [Linux: amd64]"\n')
                nim.chmod(0o755)
                result = subprocess.run(['bash', str(ROOT / 'scripts/check-nim.sh')], env=env, capture_output=True, text=True)
                self.assertEqual(result.returncode, expected, result.stdout + result.stderr)

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name) / 'home space'
        self.home.mkdir()
        self.bin = Path(self.temp.name) / 'commands'
        self.bin.mkdir()
        for cmd in ['bash', 'dirname', 'sed', 'mkdir', 'mktemp', 'cp', 'rm', 'mv', 'install']:
            (self.bin / cmd).symlink_to(shutil.which(cmd))
        self.command('nim', 'echo "Nim Compiler Version 2.4.0"')
        self.command('chromium', 'exit 0')
        self.command('quickshell', 'exit 0')
        self.command('make', 'exit "${FAKE_BUILD_EXIT:-0}"')
        self.env = dict(os.environ, HOME=str(self.home), PATH=str(self.bin), SHELL='/bin/bash')

    def command(self, name, body):
        path = self.bin / name
        path.write_text('#!/bin/bash\n' + body + '\n')
        path.chmod(0o755)

    def install(self, *args, env=None):
        return subprocess.run(['/bin/bash', str(ROOT / 'install.sh'), *args], cwd='/tmp', env=env or self.env, capture_output=True, text=True)

    def test_missing_gui_requires_explicit_cli_mode(self):
        (self.bin / 'quickshell').unlink()
        result = self.install()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Quickshell', result.stderr)
        self.assertFalse((self.home / '.local/bin/papa-mosca').exists())
        result = self.install('--cli-only')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.local/bin/papa-mosca').exists())
        self.assertFalse((self.home / '.local/share/applications/papa-mosca-manager.desktop').exists())

    def test_missing_chromium_does_not_install(self):
        (self.bin / 'chromium').unlink()
        result = self.install()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Chromium', result.stderr)
        self.assertFalse((self.home / '.local/bin/papa-mosca').exists())

    def test_unsupported_nim_does_not_install(self):
        self.command('nim', 'echo "Nim Compiler Version 1.6.20"')
        result = self.install()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Nim', result.stderr)
        self.assertFalse((self.home / '.local/bin/papa-mosca').exists())

    def test_install_and_reinstall_without_changing_shell(self):
        rc = self.home / '.bashrc'
        rc.write_text('# user config\n')
        result = self.install()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(rc.read_text(), '# user config\n')
        desktop = self.home / '.local/share/applications/papa-mosca-manager.desktop'
        self.assertIn('Exec="' + str(self.home / '.local/bin/papa-mosca') + '" --gui', desktop.read_text())
        icon = self.home / '.local/share/icons/hicolor/512x512/apps/papa-mosca.png'
        self.assertIn('Icon=' + str(icon), desktop.read_text())
        self.assertEqual(icon.read_bytes(), (ROOT / 'assets/papa-mosca.png').read_bytes())
        self.assertEqual(self.install().returncode, 0)

    def test_build_failure_preserves_existing_installation(self):
        bin_target = self.home / '.local/bin/papa-mosca'
        bin_target.parent.mkdir(parents=True)
        bin_target.write_text('old binary')
        result = self.install(env=dict(self.env, FAKE_BUILD_EXIT='1'))
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(bin_target.read_text(), 'old binary')

    def test_failed_replacement_restores_existing_files(self):
        bin_target = self.home / '.local/bin/papa-mosca'
        desktop = self.home / '.local/share/applications/papa-mosca-manager.desktop'
        bin_target.parent.mkdir(parents=True)
        desktop.parent.mkdir(parents=True)
        bin_target.write_text('old binary')
        desktop.write_text('old desktop')
        icon = self.home / '.local/share/icons/hicolor/512x512/apps/papa-mosca.png'
        icon.parent.mkdir(parents=True)
        icon.write_bytes(b'old icon')
        (self.bin / 'mv').unlink()
        self.command('mv', 'case "$*" in *manager.desktop*) exit 1;; *) exec /usr/bin/mv "$@";; esac')
        result = self.install()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(bin_target.read_text(), 'old binary')
        self.assertEqual(desktop.read_text(), 'old desktop')
        self.assertEqual(icon.read_bytes(), b'old icon')


    def test_uninstall_preserves_profiles_and_app_shortcuts(self):
        self.assertEqual(self.install().returncode, 0)
        app_dir = self.home / '.local/share/applications'
        shortcut = app_dir / 'papa-mosca-example.desktop'
        shortcut.write_text('example')
        profile = self.home / '.config/papa-mosca/profiles/example'
        profile.mkdir(parents=True)
        (profile / 'session').write_text('data')
        result = subprocess.run(['/bin/bash', str(ROOT / 'scripts/uninstall.sh')], env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse((app_dir / 'papa-mosca-manager.desktop').exists())
        self.assertFalse((self.home / '.local/bin/papa-mosca').exists())
        self.assertFalse((self.home / '.local/share/icons/hicolor/512x512/apps/papa-mosca.png').exists())
        self.assertTrue(shortcut.exists())
        self.assertEqual((profile / 'session').read_text(), 'data')
        self.assertIn('reinstalação', result.stdout)

    def test_purge_removes_only_project_data(self):
        self.assertEqual(self.install().returncode, 0)
        app_dir = self.home / '.local/share/applications'
        (app_dir / 'papa-mosca-example.desktop').write_text('example')
        other = app_dir / 'other.desktop'
        other.write_text('other')
        result = subprocess.run(['/bin/bash', str(ROOT / 'scripts/uninstall.sh'), '--purge'], env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse((self.home / '.config/papa-mosca').exists())
        self.assertFalse((app_dir / 'papa-mosca-example.desktop').exists())
        self.assertTrue(other.exists())


if __name__ == '__main__': unittest.main()
