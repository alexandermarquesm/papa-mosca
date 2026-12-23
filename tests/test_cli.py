import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

BINARY = Path(__file__).resolve().parents[1] / 'build/papa-mosca'

class CliTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        self.bin = self.home / 'bin'
        self.bin.mkdir()
        chromium = self.bin / 'chromium'
        chromium.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$HOME/args"\n')
        chromium.chmod(0o755)
        self.env = dict(os.environ, HOME=str(self.home), PATH=str(self.bin) + ':' + os.environ['PATH'])

    def tearDown(self):
        self.tmp.cleanup()

    def call(self, *args):
        return subprocess.run([str(BINARY), *args], env=self.env, text=True, capture_output=True)

    def test_create_launch_and_remove(self):
        result = self.call('--create', 'Example', 'https://example.org/path?x=1&y=2', '--icon', 'web-browser')
        self.assertEqual(result.returncode, 0, result.stderr)
        desktop = self.home / '.local/share/applications/papa-mosca-example.desktop'
        self.assertIn('Icon=web-browser', desktop.read_text())
        result = self.call('--run', 'Example')
        self.assertEqual(result.returncode, 0, result.stderr)
        args = (self.home / 'args').read_text().splitlines()
        self.assertIn('--app=https://example.org/path?x=1&y=2', args)
        self.assertFalse(any('disable-extensions' in arg for arg in args))
        self.assertEqual(self.call('--remove', 'Example').returncode, 0)
        self.assertFalse(desktop.exists())
        self.assertTrue((self.home / '.config/papa-mosca/profiles/example').exists())

    def test_edit_and_delete_profile(self):
        self.assertEqual(self.call('--create', 'Example', 'https://example.org', '--icon', 'web-browser').returncode, 0)
        self.assertEqual(self.call('--run', 'Example').returncode, 0)
        result = self.call('--edit', 'Example', '--name', 'New Name', '--url', 'https://example.com', '--width', '900')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.config/papa-mosca/profiles/new name').exists())
        self.assertFalse((self.home / '.local/share/applications/papa-mosca-example.desktop').exists())
        self.assertTrue((self.home / '.local/share/applications/papa-mosca-new-name.desktop').exists())
        self.assertEqual(self.call('--remove', 'New Name', '--delete-data').returncode, 0)
        self.assertFalse((self.home / '.config/papa-mosca/profiles/new name').exists())

    def test_gui_create_flow(self):
        zenity = self.bin / 'zenity'
        zenity.write_text("#!/bin/sh\nstate=\"$HOME/gui-step\"\nn=$(cat \"$state\" 2>/dev/null || echo 0)\nn=$((n+1))\necho $n > \"$state\"\ncase $n in 1) echo 'Criar aplicativo';; 2) echo 'GuiApp|https://example.org|web-browser';; 3) :;; *) exit 1;; esac\n")
        zenity.chmod(0o755)
        result = self.call('--gui')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.local/share/applications/papa-mosca-guiapp.desktop').exists())

    def test_invalid_input_and_collision(self):
        self.assertNotEqual(self.call('--create', '../bad', 'https://example.org').returncode, 0)
        self.assertNotEqual(self.call('--create', 'Bad', 'file:///etc/passwd').returncode, 0)
        self.assertEqual(self.call('--create', 'My App', 'https://example.org', '--icon', 'test').returncode, 0)
        self.assertNotEqual(self.call('--create', 'my-app', 'https://example.org', '--icon', 'test').returncode, 0)

if __name__ == '__main__':
    unittest.main()
